import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/e2e_harness.dart';

/// 复现「新用户第一次配置 AI 供应商」的完整路径：
/// 我的 → AI 供应商 → 添加 → 填表保存 → 对话真的打到配置的地址。
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('在设置页配置供应商后对话可用，Key 只进安全存储', (tester) async {
    final server = await _FakeOpenAi.start(reply: '配置成功，我在。');
    final harness = await E2eHarness.create();
    addTearDown(() async {
      await harness.dispose();
      await server.close();
    });

    await harness.pumpApp(tester);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('进入点点'));
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();

    await _openAiSettings(tester);
    await tester.tap(find.text('添加'));
    await tester.pumpAndSettle();
    expect(find.text('添加 AI 供应商'), findsOneWidget);

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(4));
    await tester.enterText(fields.at(0), 'E2E 本地模型');
    await tester.enterText(fields.at(1), server.baseUrl);
    await tester.enterText(fields.at(2), 'e2e-model');
    await tester.enterText(fields.at(3), 'e2e-key');

    await tester.ensureVisible(find.widgetWithText(FilledButton, '保存配置'));
    await tester.tap(find.widgetWithText(FilledButton, '保存配置'));
    await tester.pumpAndSettle();

    expect(find.text('E2E 本地模型'), findsOneWidget);
    expect(find.text('使用中'), findsOneWidget);

    final configs = await harness.deps.aiConfigs.list();
    expect(configs, hasLength(1));
    final config = configs.single;
    expect(config.name, 'E2E 本地模型');
    expect(config.model, 'e2e-model');
    expect(config.baseUrl, server.baseUrl);
    expect(config.isActive, isTrue);
    expect(config.supportsTools, isTrue);
    expect(await harness.deps.secrets.read(config.storageKey), 'e2e-key');

    await _askCompanion(tester, harness, '你好');
    await harness.pumpUntil(tester, find.text('配置成功，我在。'));
    // 等流式回复与收尾状态全部落地，避免用例结束时 Cubit 仍在 emit。
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(server.requestCount, 1);
    expect(server.lastBody, contains('e2e-model'));
    expect(server.lastAuthorization, contains('e2e-key'));
  });

  testWidgets('必填项为空时保存被拦下', (tester) async {
    final harness = await E2eHarness.create();
    addTearDown(harness.dispose);

    await harness.pumpApp(tester);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('进入点点'));
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();

    await _openAiSettings(tester);
    await tester.tap(find.text('添加'));
    await tester.pumpAndSettle();

    // 预设会预填 Base URL 与模型，这里清空模型名验证必填校验。
    await tester.enterText(find.byType(TextField).at(2), '');
    await tester.ensureVisible(find.widgetWithText(FilledButton, '保存配置'));
    await tester.tap(find.widgetWithText(FilledButton, '保存配置'));
    await tester.pumpAndSettle();

    expect(find.text('名称、Base URL、模型都要填'), findsOneWidget);
    expect(find.text('添加 AI 供应商'), findsOneWidget);
    expect(await harness.deps.aiConfigs.list(), isEmpty);
  });
}

/// 从底部/侧边导航进入「我的」，SettingsPage 就是我的 tab 的根页面。
Future<void> _openAiSettings(WidgetTester tester) async {
  await tester.tap(find.text('我的'));
  await tester.pumpAndSettle();
  expect(find.text('AI 供应商'), findsOneWidget);
}

Future<void> _askCompanion(
  WidgetTester tester,
  E2eHarness harness,
  String text,
) async {
  await harness.hideKeyboard(tester);
  await tester.tap(find.text('今日'));
  await tester.pumpAndSettle();
  final ask = find.text('问问点点');
  await tester.ensureVisible(ask);
  await tester.pumpAndSettle();
  await tester.tap(ask);
  // 移动端首次点击可能被键盘/过渡动画吃掉，重试一次再断言。
  await tester.pump(const Duration(seconds: 1));
  if (find.text('AI 副驾').evaluate().isEmpty) {
    await tester.tap(ask);
  }
  await harness.pumpUntil(tester, find.text('AI 副驾'));
  await tester.enterText(find.byType(TextField).first, text);
  await tester.tap(find.byIcon(Icons.arrow_upward));
  await tester.pump();
}

class _FakeOpenAi {
  _FakeOpenAi._(this._server, this.reply)
    : baseUrl =
          'http://${_server.address.address}:${_server.port}/v1/chat/completions';

  final HttpServer _server;
  final String reply;
  final String baseUrl;

  int requestCount = 0;
  String lastBody = '';
  String lastAuthorization = '';

  static Future<_FakeOpenAi> start({required String reply}) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final fake = _FakeOpenAi._(server, reply);
    fake._listen();
    return fake;
  }

  void _listen() {
    _server.listen((request) async {
      requestCount++;
      lastAuthorization =
          request.headers.value(HttpHeaders.authorizationHeader) ?? '';
      lastBody = await utf8.decoder.bind(request).join();
      request.response
        ..statusCode = 200
        ..headers.contentType = ContentType('text', 'event-stream');
      for (final chunk in [reply.substring(0, 2), reply.substring(2)]) {
        request.response.add(utf8.encode('data: ${_delta(chunk)}\n\n'));
      }
      request.response.add(utf8.encode('data: [DONE]\n\n'));
      await request.response.close();
    });
  }

  Future<void> close() => _server.close(force: true);

  String _delta(String content) => jsonEncode({
    'id': 'chatcmpl-e2e',
    'object': 'chat.completion.chunk',
    'choices': [
      {
        'index': 0,
        'delta': {'content': content},
        'finish_reason': null,
      },
    ],
  });
}
