import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diandian/core/formatters.dart';
import 'package:diandian/domain/models.dart';

import 'support/e2e_harness.dart';

/// 执行日志编辑端到端：内容修改、里程碑改挂。
///
/// 运行：`flutter test integration_test/log_editing_flow_test.dart -d windows`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// 预置项目、两个里程碑与一条日志，再进入项目详情。
  Future<({E2eHarness harness, ProjectLog log})> start(
    WidgetTester tester, {
    String? milestoneTitle,
  }) async {
    final harness = await E2eHarness.create();
    final project = await harness.deps.projects.create(
      const ProjectDraft(title: '日志编辑项目', goal: '验证日志编辑'),
    );
    final a = await harness.deps.milestones.create(
      MilestoneDraft(projectId: project.id, title: '里程碑A'),
    );
    await harness.deps.milestones.create(
      MilestoneDraft(projectId: project.id, title: '里程碑B'),
    );
    final log = await harness.deps.logs.create(
      LogDraft(
        projectId: project.id,
        logDate: dateKey(DateTime.now()),
        progressText: '原始进展',
        problemText: '原始问题',
        planText: '原始下一步',
        rawInput: '原始记录',
        milestoneId: milestoneTitle == '里程碑A' ? a.id : null,
      ),
    );

    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('项目').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('日志编辑项目').first);
    await tester.pumpAndSettle();
    return (harness: harness, log: log);
  }

  Future<void> openLog(WidgetTester tester, String progress) async {
    await tester.tap(find.text(progress).first);
    await tester.pumpAndSettle();
    expect(find.text('编辑记录'), findsOneWidget);
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(TextButton, '保存'));
    await tester.pumpAndSettle();
  }

  testWidgets('修改日志内容后详情与仓储同步', (tester) async {
    final seeded = await start(tester);
    final harness = seeded.harness;

    await openLog(tester, '原始进展');
    // 灌值是异步的：先等三栏出现原值，再输入，避免被覆盖。
    await harness.pumpUntil(tester, find.text('原始下一步'));
    expect(find.text('原始问题'), findsWidgets);

    await tester.enterText(find.byType(TextField).at(1), '改后的进展');
    await tester.enterText(find.byType(TextField).at(2), '改后的问题');
    await tester.enterText(find.byType(TextField).at(3), '改后的下一步');
    await save(tester);

    expect(find.text('改后的进展'), findsWidgets);
    expect(find.text('问题：改后的问题'), findsOneWidget);

    final project = (await harness.deps.projects.list()).single;
    final logs = await harness.deps.logs.listByProject(project.id);
    expect(logs, hasLength(1));
    expect(logs.single.id, seeded.log.id);
    expect(logs.single.progressText, '改后的进展');
    expect(logs.single.problemText, '改后的问题');
    expect(logs.single.planText, '改后的下一步');
    expect(logs.single.rawInput, '原始记录');
  }, timeout: const Timeout(Duration(minutes: 6)));

  testWidgets('改关联里程碑后保存', (tester) async {
    final seeded = await start(tester, milestoneTitle: '里程碑A');
    final harness = seeded.harness;

    await openLog(tester, '原始进展');
    await harness.pumpUntil(tester, find.text('原始下一步'));

    await tester.tap(find.byType(DropdownButtonFormField<String?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('里程碑B').last);
    await tester.pumpAndSettle();
    await save(tester);

    final project = (await harness.deps.projects.list()).single;
    final milestones = await harness.deps.milestones.listByProject(project.id);
    final target = milestones.firstWhere((m) => m.title == '里程碑B');
    final saved = await harness.deps.logs.getById(seeded.log.id);
    expect(saved?.milestoneId, target.id);

    // 重新进入时下拉框应显示新里程碑。
    await openLog(tester, '原始进展');
    await harness.pumpUntil(tester, find.text('里程碑B'));
    expect(find.text('里程碑B'), findsWidgets);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
