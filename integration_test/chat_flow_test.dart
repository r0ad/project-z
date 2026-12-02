import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diandian/domain/models.dart';

import 'support/e2e_harness.dart';

/// 本地假网关：按 OpenAI 兼容的 SSE 协议分片返回内容。
///
/// 第一条回复故意把 DSML 标记切断在多个 chunk 里，用来验证流式过滤器
/// 不会把半截标记漏给界面；第二条回复模拟工具结果回传后的自然语言收尾。
class FakeChatGateway {
  FakeChatGateway._(this._server);

  final HttpServer _server;
  int requestCount = 0;

  static Future<FakeChatGateway> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final gateway = FakeChatGateway._(server);
    server.listen(gateway._handle);
    addTearDown(() => server.close(force: true));
    return gateway;
  }

  String get baseUrl => 'http://127.0.0.1:${_server.port}/v1';

  static const _dsml =
      '好的，我来记下来。\n'
      '<||DSML|| calls>\n'
      '<||DSML|| invoke name="create_knowledge">\n'
      '<||DSML|| parameter name="title" string="true">账号定位</||DSML|| parameter>\n'
      '<||DSML|| parameter name="content" string="true">## 核心\n'
      '用一个句式把定位说清楚：我帮【谁】解决【什么】。</||DSML|| parameter>\n'
      '</||DSML|| invoke>\n'
      '</||DSML|| calls>';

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

    if (requestCount == 1) {
      // 在标记内部切开，制造真实的半包。
      for (final chunk in _split(_dsml)) {
        response.write('data: ${jsonEncode(_delta(chunk))}\n\n');
        await response.flush();
        await Future<void>.delayed(const Duration(milliseconds: 15));
      }
    } else {
      response.write('data: ${jsonEncode(_delta('已经记下了。'))}\n\n');
      await response.flush();
    }
    response.write('data: [DONE]\n\n');
    await response.close();
  }

  static List<String> _split(String text) {
    final cuts = <String>[];
    const size = 17;
    for (var i = 0; i < text.length; i += size) {
      cuts.add(
        text.substring(i, i + size > text.length ? text.length : i + size),
      );
    }
    return cuts;
  }

  static Map<String, Object?> _delta(String content) => {
    'id': 'e2e',
    'object': 'chat.completion.chunk',
    'choices': [
      {
        'index': 0,
        'delta': {'content': content},
        'finish_reason': null,
      },
    ],
  };
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('DSML 对话经确认卡落库且不泄漏标记', (tester) async {
    final gateway = await FakeChatGateway.start();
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

    await tester.enterText(find.byType(TextField).last, '把账号定位记到知识库');
    await tester.tap(find.byIcon(Icons.arrow_upward));

    // 确认卡出现，摘要用人类可读标题；正文里不能有标记。
    await harness.pumpUntil(tester, find.text('点点想执行这些操作'), reason: '等待确认卡出现');
    expect(find.textContaining('账号定位'), findsWidgets);
    expect(find.textContaining('DSML'), findsNothing);
    expect(find.text('需确认'), findsOneWidget);
    expect(find.textContaining('e2e-local'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, '同意并执行'));

    await harness.pumpUntil(
      tester,
      find.textContaining('已经记下了。'),
      reason: '等待工具结果回传后的收尾回复',
    );
    expect(find.textContaining('DSML'), findsNothing);

    final entries = await harness.deps.knowledge.list();
    expect(entries.map((e) => e.title), contains('账号定位'));

    final audits = await harness.deps.toolCalls.recent();
    expect(audits.single.status, ToolCallStatus.completed);
    expect(gateway.requestCount, 2);
  }, timeout: const Timeout(Duration(minutes: 6)));

  testWidgets('拒绝确认不写入知识且审计为 rejected', (tester) async {
    final gateway = await FakeChatGateway.start();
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

    await tester.enterText(find.byType(TextField).last, '把账号定位记到知识库');
    await tester.tap(find.byIcon(Icons.arrow_upward));

    await harness.pumpUntil(tester, find.text('点点想执行这些操作'));
    await tester.tap(find.widgetWithText(TextButton, '先不改'));

    await harness.pumpUntil(
      tester,
      find.textContaining('这次先不改动'),
      reason: '等待拒绝后的回复',
    );

    expect(await harness.deps.knowledge.list(), isEmpty);
    final audits = await harness.deps.toolCalls.recent();
    expect(audits.single.status, ToolCallStatus.rejected);
    expect(gateway.requestCount, 1);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
