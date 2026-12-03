import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diandian/domain/models.dart';

import 'support/e2e_harness.dart';

/// 知识编辑端到端：新增标签与关联项目后保存，筛选与仓储都要同步。
///
/// 运行：`flutter test integration_test/knowledge_edit_meta_flow_test.dart -d windows`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('编辑知识时新增标签并关联项目', (tester) async {
    final harness = await E2eHarness.create();
    final deps = harness.deps;
    final project = await deps.projects.create(
      const ProjectDraft(title: '关联项目', goal: '让知识能被项目找到'),
    );
    final entry = await deps.knowledge.create(
      const KnowledgeDraft(title: '元数据知识', content: '这条知识一开始没有标签'),
    );

    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('知识').last);
    await harness.pumpUntil(tester, find.text('元数据知识'));

    await tester.tap(find.text('元数据知识'));
    await harness.pumpUntil(tester, find.byTooltip('编辑'));
    await tester.tap(find.byTooltip('编辑'));
    await harness.pumpUntil(tester, find.text('编辑知识'));
    await tester.pumpAndSettle();

    // 第三个输入框是「新标签」，点 + 加入。
    await tester.enterText(find.byType(TextField).at(2), '复盘');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add).last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilterChip, '复盘'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, '关联项目'));
    await tester.pumpAndSettle();

    await harness.hideKeyboard(tester);
    final save = find.widgetWithText(FilledButton, '保存');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await harness.pumpUntilGone(tester, find.text('编辑知识'));
    await tester.pumpAndSettle();

    final saved = await deps.knowledge.getById(entry.id);
    expect(saved, isNotNull);
    expect(saved!.tags.map((t) => t.name), contains('复盘'));
    expect(saved.projectIds, contains(project.id));

    // 回到列表用新标签筛选：能筛到，且标签栏出现「复盘」。
    await tester.tap(find.byIcon(Icons.arrow_back).first);
    await tester.pumpAndSettle();
    await harness.pumpUntil(tester, find.widgetWithText(FilterChip, '复盘'));
    await tester.tap(find.widgetWithText(FilterChip, '复盘'));
    await tester.pumpAndSettle();
    expect(find.text('元数据知识'), findsOneWidget);
  });
}
