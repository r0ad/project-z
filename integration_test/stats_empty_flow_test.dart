import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diandian/core/ui.dart';

import 'support/e2e_harness.dart';

/// 统计页空数据端到端：零值指标、空图表、未配置 AI 时的复盘提示。
///
/// 运行：`flutter test integration_test/stats_empty_flow_test.dart -d windows`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<E2eHarness> openStats(WidgetTester tester) async {
    final harness = await E2eHarness.create();
    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('项目').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, '统计'));
    await harness.pumpUntil(tester, find.textContaining('每日记录'));
    return harness;
  }

  void expectZeroStat(String label) {
    final tile = find.widgetWithText(StatTile, label);
    expect(tile, findsOneWidget);
    expect(find.descendant(of: tile, matching: find.text('0')), findsOneWidget);
  }

  testWidgets('空库打开统计页展示零值与空图表', (tester) async {
    final harness = await openStats(tester);

    expectZeroStat('本周记录');
    expectZeroStat('活跃项目');
    expectZeroStat('完成里程碑');
    expectZeroStat('知识条目');

    expect(find.textContaining('每日记录 ·'), findsOneWidget);
    expect(find.text('本周复盘'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '生成复盘'), findsOneWidget);
    expect(find.text('统计读取失败'), findsNothing);

    expect(await harness.deps.stats.weekly(), isNotNull);
  });

  testWidgets('空库生成复盘但未配置 AI 时给出内联提示', (tester) async {
    final harness = await openStats(tester);

    final generate = find.widgetWithText(FilledButton, '生成复盘');
    await tester.ensureVisible(generate);
    await tester.pumpAndSettle();
    await tester.tap(generate);
    await harness.pumpUntil(tester, find.textContaining('还没有可用的 AI 配置'));

    expect(await harness.deps.insights.listWeekly(), isEmpty);
    expect(find.text('统计读取失败'), findsNothing);
  });
}
