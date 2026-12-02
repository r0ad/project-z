import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/e2e_harness.dart';

/// AI 写回端到端：结构化日志与项目分析。
///
/// 运行：`flutter test integration_test/ai_writeback_flow_test.dart -d windows`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const structured = {
    'progressText': '把登录页骨架搭好了',
    'problemText': '接口还没通',
    'planText': '明天接通接口',
    'milestoneTitle': '搭建骨架',
  };
  const analysisMarkdown = '## 进展\n\n骨架完成。\n\n## 风险\n\n接口未通。';

  late HttpServer server;
  late int requestCount;

  setUpAll(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    requestCount = 0;
    server.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      requestCount++;
      final isStructure = body.contains('记录整理助手');
      final content = isStructure ? jsonEncode(structured) : analysisMarkdown;
      request.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode({
            'id': 'e2e-$requestCount',
            'object': 'chat.completion',
            'choices': [
              {
                'index': 0,
                'message': {'role': 'assistant', 'content': content},
                'finish_reason': 'stop',
              },
            ],
            'usage': {
              'prompt_tokens': 10,
              'completion_tokens': 10,
              'total_tokens': 20,
            },
          }),
        );
      await request.response.close();
    });
  });

  tearDownAll(() async {
    await server.close(force: true);
  });

  Future<E2eHarness> start(WidgetTester tester) async {
    final harness = await E2eHarness.create();
    await harness.useLocalAi('http://127.0.0.1:${server.port}/v1/');
    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    return harness;
  }

  Future<void> createProject(WidgetTester tester, String title) async {
    await tester.tap(find.text('项目').last);
    await tester.pumpAndSettle();
    final entry = find.text('创建第一个项目');
    await tester.tap(
      entry.evaluate().isNotEmpty ? entry : find.text('新建项目').first,
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, title);
    final button = find.widgetWithText(FilledButton, '创建项目');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text(title), findsWidgets);
  }

  Future<void> addMilestone(
    WidgetTester tester,
    E2eHarness harness,
    String title,
  ) async {
    final add = find.widgetWithText(TextButton, '添加');
    await tester.ensureVisible(add);
    await tester.pumpAndSettle();
    await tester.tap(add);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, title);
    await harness.hideKeyboard(tester);
    final confirm = find.widgetWithText(FilledButton, '添加');
    await tester.ensureVisible(confirm);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await harness.pumpUntil(tester, find.text(title));
  }

  testWidgets('AI 整理成三栏并随日志保存', (tester) async {
    final before = requestCount;
    final harness = await start(tester);
    await createProject(tester, 'AI 日志项目');
    await addMilestone(tester, harness, '搭建骨架');

    final logButton = find.widgetWithText(FilledButton, '记录今天');
    await tester.ensureVisible(logButton);
    await tester.pumpAndSettle();
    await tester.tap(logButton);
    await tester.pumpAndSettle();
    expect(find.text('记录今天'), findsWidgets);

    await tester.enterText(
      find.byType(TextField).first,
      '今天把登录页骨架搭好了，但是接口还没通，明天接通。',
    );
    await harness.hideKeyboard(tester);
    final structureButton = find.text('AI 整理成三栏');
    await tester.ensureVisible(structureButton);
    await tester.pumpAndSettle();
    await tester.tap(structureButton);
    await harness.pumpUntil(tester, find.text('把登录页骨架搭好了'));

    expect(find.text('接口还没通'), findsOneWidget);
    expect(find.text('明天接通接口'), findsOneWidget);
    expect(find.text('搭建骨架'), findsWidgets);

    await harness.hideKeyboard(tester);
    final save = find.widgetWithText(FilledButton, '保存记录');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.text('把登录页骨架搭好了'), findsOneWidget);
    final project = (await harness.deps.projects.list()).single;
    final logs = await harness.deps.logs.listByProject(project.id);
    expect(logs, hasLength(1));
    expect(logs.single.progressText, '把登录页骨架搭好了');
    expect(logs.single.problemText, '接口还没通');
    expect(logs.single.planText, '明天接通接口');
    expect(logs.single.milestoneId, isNotNull);
    expect(requestCount, before + 1);
  });

  testWidgets('生成分析并沉淀为知识', (tester) async {
    final before = requestCount;
    final harness = await start(tester);
    await createProject(tester, '分析验证项目');

    final analyze = find.text('生成分析');
    await tester.ensureVisible(analyze);
    await tester.pumpAndSettle();
    await tester.tap(analyze);
    await harness.pumpUntil(tester, find.textContaining('骨架完成'));

    expect(find.textContaining('接口未通'), findsOneWidget);
    final project = (await harness.deps.projects.list()).single;
    final insights = await harness.deps.insights.listByProject(project.id);
    expect(insights, hasLength(1));
    expect(insights.single.kind.name, 'projectAnalysis');
    expect(insights.single.content, contains('骨架完成'));

    final save = find.text('沉淀为知识');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    final knowledge = await harness.deps.knowledge.list();
    expect(knowledge, hasLength(1));
    expect(knowledge.single.title, contains('项目分析'));
    expect(knowledge.single.content, contains('骨架完成'));
    expect(requestCount, before + 1);
  });
}
