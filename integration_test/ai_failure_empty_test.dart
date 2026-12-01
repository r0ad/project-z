import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diandian/domain/models.dart';

import 'support/e2e_harness.dart';

/// AI 失败与空结果端到端：不配 AI、服务端 5xx 时的可执行提示，以及搜索无结果的空态。
///
/// 运行：`flutter test integration_test/ai_failure_empty_test.dart -d windows`

/// 固定返回 HTTP 500 的假网关，用于验证服务端错误映射。
class _FakeErrorServer {
  _FakeErrorServer._(this._server);

  final HttpServer _server;
  int requests = 0;

  Uri get uri => Uri.parse('http://127.0.0.1:${_server.port}/v1');

  static Future<_FakeErrorServer> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final fake = _FakeErrorServer._(server);
    server.listen((request) async {
      await utf8.decoder.bind(request).join();
      fake.requests += 1;
      request.response
        ..statusCode = HttpStatus.internalServerError
        ..headers.contentType = ContentType.json
        ..add(utf8.encode('{"error":{"message":"boom"}}'));
      await request.response.close();
    });
    return fake;
  }

  Future<void> close() => _server.close(force: true);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<E2eHarness> start(WidgetTester tester) async {
    final harness = await E2eHarness.create();
    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    return harness;
  }

  testWidgets('未配置 AI 时副驾给出可执行提示且不伪造回复', (tester) async {
    final harness = await start(tester);

    await tester.tap(find.text('问问点点'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '帮我梳理今天要做什么');
    await tester.tap(find.byIcon(Icons.arrow_upward));
    await harness.pumpUntil(tester, find.textContaining('还没有可用的 AI 配置'));

    final conversations = await harness.deps.chats.conversations();
    expect(conversations, hasLength(1));
    final messages = await harness.deps.chats.messages(conversations.single.id);
    expect(messages, hasLength(1));
    expect(messages.single.role, ChatRole.user);
  });

  testWidgets('未配置 AI 时生成分析给出提示且不落洞察', (tester) async {
    final harness = await start(tester);
    final project = await harness.deps.projects.create(
      const ProjectDraft(title: '未配置项目', goal: '先看看提示'),
    );

    await tester.tap(find.text('项目').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('未配置项目'));
    await tester.pumpAndSettle();

    final analyze = find.widgetWithText(FilledButton, '生成分析');
    await tester.ensureVisible(analyze);
    await tester.pumpAndSettle();
    await tester.tap(analyze);
    await harness.pumpUntil(tester, find.textContaining('还没有可用的 AI 配置'));

    expect(await harness.deps.insights.listByProject(project.id), isEmpty);
  });

  testWidgets('知识搜索无结果展示空态', (tester) async {
    final harness = await start(tester);

    await tester.tap(find.text('知识').last);
    await tester.pumpAndSettle();
    expect(find.text('知识库还是空的'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '不存在的关键词');
    await tester.pump(const Duration(milliseconds: 400));
    await harness.pumpUntil(tester, find.text('没有匹配的知识'));
  });

  testWidgets('AI 拆解遇到服务端 500 时给出可读错误且不创建项目', (tester) async {
    final harness = await E2eHarness.create();
    final server = await _FakeErrorServer.start();
    await harness.useLocalAi(server.uri.toString());
    addTearDown(server.close);
    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('项目').last);
    await tester.pumpAndSettle();
    final create = find.text('创建第一个项目');
    if (create.evaluate().isNotEmpty) {
      await tester.tap(create);
    } else {
      await tester.tap(find.widgetWithText(FloatingActionButton, '新建项目'));
    }
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '服务端错误项目');

    await harness.pumpUntil(tester, find.text('AI 帮我拆目标'));
    final generate = find.text('AI 帮我拆目标');
    await tester.ensureVisible(generate);
    await tester.pumpAndSettle();
    await tester.tap(generate);
    await harness.pumpUntil(tester, find.textContaining('AI 服务暂时不可用'));

    expect(server.requests, 1);
    expect(await harness.deps.projects.list(), isEmpty);
  });

  testWidgets('生成分析遇到服务端 500 时给出可读错误且不落洞察', (tester) async {
    final harness = await E2eHarness.create();
    final server = await _FakeErrorServer.start();
    await harness.useLocalAi(server.uri.toString());
    addTearDown(server.close);
    final project = await harness.deps.projects.create(
      const ProjectDraft(title: '服务端错误分析', goal: '验证错误映射'),
    );
    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('项目').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('服务端错误分析'));
    await tester.pumpAndSettle();

    final analyze = find.widgetWithText(FilledButton, '生成分析');
    await tester.ensureVisible(analyze);
    await tester.pumpAndSettle();
    await tester.tap(analyze);
    await harness.pumpUntil(tester, find.textContaining('AI 服务暂时不可用'));

    expect(server.requests, 1);
    expect(await harness.deps.insights.listByProject(project.id), isEmpty);
  });
}
