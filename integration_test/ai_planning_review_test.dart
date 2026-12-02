import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diandian/domain/models.dart';

import 'support/e2e_harness.dart';

/// AI 规划端到端：新建项目时拆解里程碑、统计页生成本周复盘。
///
/// 运行：`flutter test integration_test/ai_planning_review_test.dart -d windows`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const plan = {
    'goal': '把模糊想法变成可验证的里程碑',
    'milestones': [
      {'title': '梳理需求边界', 'description': '写清做什么、不做什么'},
      {'title': '跑通第一个闭环', 'description': '从记录到复盘跑一遍'},
    ],
  };
  const reviewMarkdown =
      '## 本周做成了什么\n\n骨架完成。\n\n## 卡在哪里\n\n接口未通。\n\n## 下周建议\n\n先接通接口。';

  late HttpServer server;
  late int requestCount;

  setUpAll(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    requestCount = 0;
    server.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      requestCount++;
      final content = body.contains('周复盘教练')
          ? reviewMarkdown
          : jsonEncode(plan);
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

  testWidgets('AI 拆解目标与里程碑并随项目保存', (tester) async {
    final before = requestCount;
    final harness = await start(tester);

    await tester.tap(find.text('项目').last);
    await tester.pumpAndSettle();
    final entry = find.text('创建第一个项目');
    await tester.tap(
      entry.evaluate().isNotEmpty ? entry : find.text('新建项目').first,
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'AI 规划项目');
    await tester.tap(find.widgetWithText(FilledButton, 'AI 帮我拆目标'));
    await harness.pumpUntil(tester, find.text('AI 生成的里程碑'));

    expect(find.text('把模糊想法变成可验证的里程碑'), findsOneWidget);
    expect(find.text('梳理需求边界'), findsOneWidget);
    expect(find.text('跑通第一个闭环'), findsOneWidget);
    expect(find.text('2 个，保存后可继续调整'), findsOneWidget);

    final save = find.widgetWithText(FilledButton, '创建项目并保存里程碑');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    // 不能等项目标题：编辑页的输入框里本来就有这串文字，会提前命中。
    await harness.pumpUntil(tester, find.textContaining('执行记录'));

    final project = (await harness.deps.projects.list()).single;
    final milestones = await harness.deps.milestones.listByProject(project.id);
    expect(milestones.map((m) => m.title), containsAll(['梳理需求边界', '跑通第一个闭环']));
    expect(requestCount, before + 1);
  });

  testWidgets('统计页生成周复盘并落库', (tester) async {
    final before = requestCount;
    final harness = await start(tester);

    final project = await harness.deps.projects.create(
      const ProjectDraft(title: '复盘项目', goal: '跑通闭环'),
    );
    final today = DateTime.now();
    final todayKey =
        '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
    await harness.deps.logs.create(
      LogDraft(
        projectId: project.id,
        logDate: todayKey,
        progressText: '搭好骨架',
        problemText: '接口没通',
        planText: '接通接口',
      ),
    );

    await tester.tap(find.text('项目').last);
    await tester.pumpAndSettle();
    expect(await harness.deps.insights.listWeekly(), isEmpty);

    await tester.tap(find.widgetWithText(OutlinedButton, '统计'));
    await harness.pumpUntil(tester, find.text('本周记录'));
    final generate = find.widgetWithText(FilledButton, '生成复盘');
    await tester.ensureVisible(generate);
    await tester.pumpAndSettle();
    await tester.tap(generate);
    await harness.pumpUntil(tester, find.textContaining('先接通接口'));

    final reviews = await harness.deps.insights.listWeekly();
    expect(reviews, hasLength(1));
    expect(reviews.single.kind, InsightKind.weeklyReview);
    expect(reviews.single.content, contains('先接通接口'));
    expect(requestCount, before + 1);
  });
}
