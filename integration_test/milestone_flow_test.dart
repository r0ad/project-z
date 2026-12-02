import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diandian/core/ui.dart';
import 'package:diandian/domain/models.dart';

import 'support/e2e_harness.dart';

/// 里程碑进度与项目状态端到端：
/// 勾选驱动完成数/百分比、全部完成自动完成、取消勾选回退、暂停与恢复、删除里程碑重算。
///
/// 运行：`flutter test integration_test/milestone_flow_test.dart -d windows`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<E2eHarness> start(WidgetTester tester) async {
    final harness = await E2eHarness.create();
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
    expect(find.text('添加里程碑'), findsOneWidget);
    // 详情页本身也有 TextField，必须限定在对话框内取输入框与按钮，
    // 否则整包跑时会偶发写进背景页的输入框。
    final dialog = find.byType(AlertDialog);
    await tester.enterText(
      find.descendant(of: dialog, matching: find.byType(TextField)).first,
      title,
    );
    await tester.tap(
      find.descendant(
        of: dialog,
        matching: find.widgetWithText(FilledButton, '添加'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(title), findsOneWidget);
  }

  Finder milestoneCard(String title) =>
      find.ancestor(of: find.text(title), matching: find.byType(SurfaceCard));

  Future<void> toggleMilestone(WidgetTester tester, String title) async {
    final card = milestoneCard(title);
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: card, matching: find.byType(Checkbox)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> setStatus(WidgetTester tester, ProjectStatus status) async {
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('标记为${status.label}'));
    await tester.pumpAndSettle();
  }

  Future<Project> onlyProject(E2eHarness harness) async =>
      (await harness.deps.projects.list()).single;

  testWidgets('勾选里程碑驱动进度并自动完成项目', (tester) async {
    final harness = await start(tester);
    await createProject(tester, '进度验证项目');
    await addMilestone(tester, harness, '搭建骨架');
    await addMilestone(tester, harness, '补完测试');

    expect(find.text('0/2 已完成'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);

    await toggleMilestone(tester, '搭建骨架');
    expect(find.text('1/2 已完成'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect((await onlyProject(harness)).progress, 50);

    await toggleMilestone(tester, '补完测试');
    expect(find.text('2/2 已完成'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    final project = await onlyProject(harness);
    expect(project.progress, 100);
    expect(project.status, ProjectStatus.completed);
    expect(find.text('已完成'), findsOneWidget);

    await toggleMilestone(tester, '补完测试');
    expect(find.text('1/2 已完成'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    final reopened = await onlyProject(harness);
    expect(reopened.progress, 50);
    expect(reopened.status, ProjectStatus.active);
  });

  testWidgets('暂停项目后列表筛选与仓储状态一致', (tester) async {
    final harness = await start(tester);
    await createProject(tester, '暂停验证项目');

    await setStatus(tester, ProjectStatus.paused);
    expect(find.text('已暂停'), findsOneWidget);
    expect((await onlyProject(harness)).status, ProjectStatus.paused);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, '已暂停'));
    await tester.pumpAndSettle();
    expect(find.text('暂停验证项目'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, '进行中'));
    await tester.pumpAndSettle();
    expect(find.text('暂停验证项目'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, '全部'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('暂停验证项目'));
    await tester.pumpAndSettle();
    await setStatus(tester, ProjectStatus.active);
    expect(find.text('进行中'), findsOneWidget);
    expect((await onlyProject(harness)).status, ProjectStatus.active);
  });

  testWidgets('删除里程碑后重新计算完成数与进度', (tester) async {
    final harness = await start(tester);
    await createProject(tester, '删除里程碑项目');
    await addMilestone(tester, harness, '已完成项');
    await addMilestone(tester, harness, '待办项');
    await toggleMilestone(tester, '已完成项');
    expect(find.text('1/2 已完成'), findsOneWidget);

    final card = milestoneCard('已完成项');
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: card, matching: find.byTooltip('删除里程碑')),
    );
    await harness.pumpUntilGone(tester, find.text('已完成项'));
    expect(find.text('0/1 已完成'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
    expect((await onlyProject(harness)).progress, 0);
  });
}
