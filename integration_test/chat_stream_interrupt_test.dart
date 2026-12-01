import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diandian/domain/models.dart' show ChatRole;

import 'support/e2e_harness.dart';

/// 假网关：只发一段文本就断开，既没有 `[DONE]`，也没有 `finish_reason`。
class _InterruptingGateway {
  _InterruptingGateway._(this._server);

  final HttpServer _server;
  int requestCount = 0;

  static Future<_InterruptingGateway> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final gateway = _InterruptingGateway._(server);
    server.listen(gateway._handle);
    addTearDown(() => server.close(force: true));
    return gateway;
  }

  String get baseUrl => 'http://127.0.0.1:${_server.port}/v1';

  Future<void> _handle(HttpRequest request) async {
    requestCount++;
    await utf8.decoder.bind(request).join();
    final response = request.response
      ..statusCode = HttpStatus.ok
      ..headers.contentType = ContentType(
        'text',
        'event-stream',
        charset: 'utf-8',
      );
    response.write(
      'data: ${jsonEncode({
        'id': 'e2e',
        'object': 'chat.completion.chunk',
        'choices': [
          {
            'index': 0,
            'delta': {'content': '我正在整理这份记录'},
            'finish_reason': null,
          },
        ],
      })}\n\n',
    );
    await response.flush();
    // 直接 close：模拟网页端/代理在回答中途把连接掐掉。
    await response.close();
  }
}

/// 假网关：第一次回答中途断开，第二次返回完整回答。
class _RetryingGateway {
  _RetryingGateway._(this._server);

  final HttpServer _server;
  int requestCount = 0;

  static Future<_RetryingGateway> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final gateway = _RetryingGateway._(server);
    server.listen(gateway._handle);
    addTearDown(() => server.close(force: true));
    return gateway;
  }

  String get baseUrl => 'http://127.0.0.1:${_server.port}/v1';

  Future<void> _handle(HttpRequest request) async {
    requestCount++;
    await request.drain<void>();
    final response = request.response
      ..statusCode = HttpStatus.ok
      ..headers.contentType = ContentType(
        'text',
        'event-stream',
        charset: 'utf-8',
      );
    String frame(String text, {String? finish}) =>
        'data: ${jsonEncode({
          'id': 'e2e',
          'object': 'chat.completion.chunk',
          'choices': [
            {
              'index': 0,
              'delta': {'content': text},
              'finish_reason': finish,
            },
          ],
        })}\n\n';
    if (requestCount == 1) {
      response.add(utf8.encode(frame('我正在整理这份记录')));
      await response.flush();
      await response.close();
      return;
    }
    response.add(utf8.encode(frame('整理好了：')));
    response.add(utf8.encode(frame('先接通接口。', finish: 'stop')));
    response.add(utf8.encode('data: [DONE]\n\n'));
    await response.close();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('流式中断时保留已生成文本并提示', (tester) async {
    final gateway = await _InterruptingGateway.start();
    final harness = await E2eHarness.create();
    await harness.useLocalAi(gateway.baseUrl);
    await harness.pumpApp(tester);

    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    final ask = find.widgetWithText(OutlinedButton, '问问点点');
    await tester.ensureVisible(ask);
    await tester.pumpAndSettle();
    await tester.tap(ask);
    await tester.pumpAndSettle();
    expect(find.text('AI 副驾'), findsWidgets);

    await tester.enterText(find.byType(TextField).last, '帮我整理今天的记录');
    await tester.tap(find.byIcon(Icons.arrow_upward));

    await harness.pumpUntil(
      tester,
      find.textContaining('我正在整理这份记录'),
      reason: '等待半截回答出现在气泡里',
    );
    expect(
      find.textContaining('连接中断，回答可能不完整'),
      findsOneWidget,
      reason: '用户必须知道回答被截断',
    );

    final conversations = await harness.deps.chats.conversations();
    final messages = await harness.deps.chats.messages(conversations.single.id);
    final assistant = messages
        .where((m) => m.role == ChatRole.assistant)
        .toList();
    expect(assistant, hasLength(1));
    expect(assistant.single.content, '我正在整理这份记录');
    expect(gateway.requestCount, 1);
  }, timeout: const Timeout(Duration(minutes: 6)));

  testWidgets('中断后点重新生成会替换半截回答', (tester) async {
    final gateway = await _RetryingGateway.start();
    final harness = await E2eHarness.create();
    await harness.useLocalAi(gateway.baseUrl);
    await harness.pumpApp(tester);

    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    final ask = find.widgetWithText(OutlinedButton, '问问点点');
    await tester.ensureVisible(ask);
    await tester.pumpAndSettle();
    await tester.tap(ask);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, '帮我整理今天的记录');
    await tester.tap(find.byIcon(Icons.arrow_upward));
    await harness.pumpUntil(
      tester,
      find.textContaining('我正在整理这份记录'),
      reason: '等待半截回答',
    );

    final retry = find.widgetWithText(TextButton, '重新生成');
    await tester.ensureVisible(retry);
    await tester.pumpAndSettle();
    await tester.tap(retry);
    await harness.pumpUntil(
      tester,
      find.textContaining('先接通接口'),
      reason: '等待完整回答',
    );

    expect(find.textContaining('我正在整理这份记录'), findsNothing);
    // 中断时的 SnackBar 默认停留 4 秒，等它消失再断言提示不存在。
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.textContaining('连接中断'), findsNothing);

    final conversations = await harness.deps.chats.conversations();
    final messages = await harness.deps.chats.messages(conversations.single.id);
    final users = messages.where((m) => m.role == ChatRole.user).toList();
    final assistants = messages
        .where((m) => m.role == ChatRole.assistant)
        .toList();
    expect(users, hasLength(1));
    expect(assistants, hasLength(1));
    expect(assistants.single.content, contains('先接通接口'));
    expect(gateway.requestCount, 2);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
