import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diandian/domain/models.dart';

import 'support/e2e_harness.dart';

/// 知识收藏与筛选组合端到端。
///
/// 运行：`flutter test integration_test/knowledge_favorites_flow_test.dart -d windows`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('收藏、按收藏筛选、叠加标签、取消收藏后为空', (tester) async {
    final harness = await E2eHarness.create();
    await harness.deps.knowledge.create(
      const KnowledgeDraft(
        title: '收藏甲',
        content: '这条会被收藏。',
        tagNames: ['标签甲'],
      ),
    );
    await harness.deps.knowledge.create(
      const KnowledgeDraft(
        title: '普通乙',
        content: '这条不收藏。',
        tagNames: ['标签乙'],
      ),
    );
    await harness.deps.knowledge.create(
      const KnowledgeDraft(
        title: '普通丙',
        content: '和收藏项同标签，但没收藏。',
        tagNames: ['标签甲'],
      ),
    );

    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('知识'));
    await tester.pumpAndSettle();
    expect(find.text('收藏甲'), findsWidgets);
    expect(find.text('普通乙'), findsWidgets);

    // 详情里收藏。
    await tester.tap(find.text('收藏甲').first);
    await tester.pumpAndSettle();
    await harness.pumpUntil(tester, find.byTooltip('收藏'));
    await tester.tap(find.byTooltip('收藏'));
    await harness.pumpUntil(tester, find.byTooltip('取消收藏'));

    // 返回列表，按收藏筛选。
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, '收藏'));
    await harness.pumpUntil(tester, find.text('收藏甲'));
    expect(find.text('普通乙'), findsNothing);

    // 再叠加标签，仍只有收藏项；同标签的普通丙也被收藏条件挡住。
    await tester.tap(find.widgetWithText(FilterChip, '标签甲'));
    await harness.pumpUntil(tester, find.text('收藏甲'));
    expect(find.text('普通乙'), findsNothing);
    expect(find.text('普通丙'), findsNothing);

    // 只保留标签条件：同标签的两条都回来，说明两个条件是叠加而不是覆盖。
    await tester.tap(find.widgetWithText(FilterChip, '收藏'));
    await harness.pumpUntil(tester, find.text('普通丙'));
    expect(find.text('收藏甲'), findsWidgets);
    expect(find.text('普通乙'), findsNothing);

    // 取消收藏后，收藏筛选为空。
    await tester.tap(find.text('收藏甲').first);
    await tester.pumpAndSettle();
    await harness.pumpUntil(tester, find.byTooltip('取消收藏'));
    await tester.tap(find.byTooltip('取消收藏'));
    await harness.pumpUntil(tester, find.byTooltip('收藏'));

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    // 返回后仍在「收藏 + 标签甲」筛选下，取消标签再看纯收藏筛选。
    await tester.tap(find.widgetWithText(FilterChip, '全部'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, '收藏'));
    await tester.pumpAndSettle();
    expect(find.text('没有匹配的知识'), findsOneWidget);
    expect(find.text('收藏甲'), findsNothing);
    expect(find.text('普通乙'), findsNothing);
    expect(find.text('普通丙'), findsNothing);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
