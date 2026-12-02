import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/e2e_harness.dart';

/// 只做流式回显的本地假网关：取请求里最后一条用户消息，回「收到：<内容>」。
class EchoGateway {
  EchoGateway._(this._server);

  final HttpServer _server;

  static Future<EchoGateway> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final gateway = EchoGateway._(server);
    server.listen(gateway._handle);
    addTearDown(() => server.close(force: true));
    return gateway;
  }

  String get baseUrl => 'http://127.0.0.1:${_server.port}/v1';

  Future<void> _handle(HttpRequest request) async {
    final body = await utf8.decoder.bind(request).join();
    var echo = '';
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      final messages = (json['messages'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      for (final message in messages.reversed) {
        if (message['role'] == 'user') {
          echo = (message['content'] as String?) ?? '';
          break;
        }
      }
    } catch (_) {
      echo = '';
    }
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
            'delta': {'content': '收到：$echo'},
            'finish_reason': null,
          },
        ],
      })}\n\n',
    );
    response.write('data: [DONE]\n\n');
    await response.close();
  }
}

/// AI 副驾多会话端到端：切换回填、新建隔离、删除会话。
///
/// 运行：`flutter test integration_test/chat_conversations_flow_test.dart -d windows`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<E2eHarness> startChat(WidgetTester tester, EchoGateway gateway) async {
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
    return harness;
  }

  FocusNode? composerFocus(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField).last).focusNode;

  Future<void> ask(
    WidgetTester tester,
    String text, {
    bool tapFieldFirst = true,
  }) async {
    final field = find.byType(TextField).last;
    if (tapFieldFirst) {
      await tester.tap(field);
      await tester.pumpAndSettle();
    }
    await tester.enterText(field, text);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_upward));
    await tester.pump();
  }

  Future<void> openHistory(WidgetTester tester) async {
    await tester.tap(find.byTooltip('历史对话'));
    await tester.pumpAndSettle();
    expect(find.text('历史对话'), findsWidgets);
  }

  testWidgets('两个会话切换回填且不串台', (tester) async {
    final gateway = await EchoGateway.start();
    final harness = await startChat(tester, gateway);

    await ask(tester, '第一个问题');
    await harness.pumpUntil(tester, find.textContaining('收到：第一个问题'));

    await openHistory(tester);
    await tester.tap(find.text('新对话'));
    await tester.pumpAndSettle();
    // 焦点在弹层关闭后的下一帧才交还，整包跑时再等一拍避免时序抖动。
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('收到：第一个问题'), findsNothing);
    // 新建对话后输入框自动获得焦点，不需要先点一下。
    expect(composerFocus(tester)?.hasFocus, isTrue);

    // 新会话里再发一条，形成第二个会话。
    await ask(tester, '第二个问题', tapFieldFirst: false);
    await harness.pumpUntil(tester, find.textContaining('收到：第二个问题'));

    final conversations = await harness.deps.chats.conversations();
    expect(conversations, hasLength(2));

    final focusBeforeSwitch = composerFocus(tester)?.hasFocus;
    await openHistory(tester);
    await tester.tap(find.text('第一个问题').last);
    await tester.pumpAndSettle();
    await harness.pumpUntil(tester, find.textContaining('收到：第一个问题'));
    expect(find.textContaining('第二个问题'), findsNothing);
    // 切换旧会话不改变焦点状态。
    expect(composerFocus(tester)?.hasFocus, focusBeforeSwitch);

    // 顶部「新对话」同样交还焦点。
    await tester.tap(find.byTooltip('新对话'));
    await tester.pumpAndSettle();
    expect(composerFocus(tester)?.hasFocus, isTrue);
  }, timeout: const Timeout(Duration(minutes: 6)));

  testWidgets('删除当前会话后回到空态并落库删除', (tester) async {
    final gateway = await EchoGateway.start();
    final harness = await startChat(tester, gateway);

    await ask(tester, '待删除的对话');
    await harness.pumpUntil(tester, find.textContaining('收到：待删除的对话'));
    final before = await harness.deps.chats.conversations();
    expect(before, hasLength(1));

    await openHistory(tester);
    await tester.tap(find.byTooltip('删除对话').first);
    await tester.pumpAndSettle();
    expect(find.text('删除这段对话？'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, '删除'));
    await tester.pumpAndSettle();

    expect(find.text('还没有历史对话'), findsOneWidget);
    expect(find.text('待删除的对话'), findsNothing);
    expect(await harness.deps.chats.conversations(), isEmpty);
    expect(await harness.deps.chats.messages(before.single.id), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
