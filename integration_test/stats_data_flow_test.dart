import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diandian/core/formatters.dart';
import 'package:diandian/core/ui.dart';
import 'package:diandian/domain/models.dart';

import 'support/e2e_harness.dart';

/// 统计页有数据端到端：四个指标取自真实仓储，而不是写死。
///
/// 运行：`flutter test integration_test/stats_data_flow_test.dart -d windows`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<E2eHarness> seed(WidgetTester tester) async {
    final harness = await E2eHarness.create();
    final deps = harness.deps;

    final active = await deps.projects.create(
      const ProjectDraft(title: '进行中的项目', goal: '统计验证'),
    );
    final done = await deps.milestones.create(
      MilestoneDraft(projectId: active.id, title: '已完成的里程碑'),
    );
    await deps.milestones.create(
      MilestoneDraft(projectId: active.id, title: '未完成的里程碑'),
    );
    await deps.milestones.toggle(done.id, true);

    final finished = await deps.projects.create(
      const ProjectDraft(title: '已完成的项目', goal: '统计验证'),
    );
    final only = await deps.milestones.create(
      MilestoneDraft(projectId: finished.id, title: '唯一里程碑'),
    );
    await deps.milestones.toggle(only.id, true);

    final today = dateKey(DateTime.now());
    for (var i = 0; i < 3; i++) {
      await deps.logs.create(
        LogDraft(
          projectId: active.id,
          logDate: today,
          progressText: '进展 $i',
          problemText: '问题 $i',
          planText: '计划 $i',
          rawInput: '原始记录 $i',
        ),
      );
    }

    for (var i = 0; i < 4; i++) {
      await deps.knowledge.create(
        KnowledgeDraft(title: '知识 $i', content: '内容 $i'),
      );
    }
    return harness;
  }

  void expectStat(String label, String value) {
    final tile = find.widgetWithText(StatTile, label);
    expect(tile, findsOneWidget);
    expect(
      find.descendant(of: tile, matching: find.text(value)),
      findsOneWidget,
    );
  }

  testWidgets('统计页展示真实记录、项目、里程碑与知识数量', (tester) async {
    final harness = await seed(tester);
    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('项目').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, '统计'));
    await harness.pumpUntil(tester, find.textContaining('每日记录'));

    expectStat('本周记录', '3');
    expectStat('活跃项目', '1');
    expectStat('完成里程碑', '2');
    expectStat('知识条目', '4');

    final stats = await harness.deps.stats.weekly();
    expect(stats.totalLogs, 3);
    expect(stats.activeProjects, 1);
    expect(stats.completedMilestones, 2);
    expect(stats.totalKnowledge, 4);
    expect(stats.totalProjects, 2);
  });
}
