import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diandian/domain/models.dart';

import 'support/e2e_harness.dart';

/// 知识库搜索与筛选组合端到端：关键词 × 标签 × 收藏。
///
/// 运行：`flutter test integration_test/knowledge_search_flow_test.dart -d windows`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('关键词叠加标签与收藏后取交集', (tester) async {
    final harness = await E2eHarness.create();

    // 「复盘甲」命中关键词且带标签甲；「复盘乙」命中关键词但带标签乙；
    // 「周报丙」只在正文写了「排版」，标题里没有。
    await harness.deps.knowledge.create(
      const KnowledgeDraft(
        title: '复盘甲',
        content: '接口超时的排查流程与结论。',
        tagNames: ['标签甲'],
      ),
    );
    final entryB = await harness.deps.knowledge.create(
      const KnowledgeDraft(
        title: '复盘乙',
        content: '接口重试策略。',
        tagNames: ['标签乙'],
      ),
    );
    await harness.deps.knowledge.create(
      const KnowledgeDraft(
        title: '周报丙',
        content: '这次汇报的排版对齐问题。',
        tagNames: ['标签甲'],
      ),
    );
    await harness.deps.knowledge.toggleFavorite(entryB.id);

    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('知识'));
    await tester.pumpAndSettle();

    final searchField = find.widgetWithText(TextField, '搜索标题或内容');
    await tester.enterText(searchField, '接口');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('复盘甲'), findsOneWidget);
    expect(find.text('复盘乙'), findsOneWidget);
    expect(find.text('周报丙'), findsNothing);

    // 叠加标签甲：只剩复盘甲。
    await tester.tap(find.widgetWithText(FilterChip, '标签甲'));
    await tester.pumpAndSettle();
    expect(find.text('复盘甲'), findsOneWidget);
    expect(find.text('复盘乙'), findsNothing);

    // 叠加收藏：收藏的是复盘乙，三条件交集为空。
    await tester.tap(find.widgetWithText(FilterChip, '收藏'));
    await tester.pumpAndSettle();
    expect(find.text('没有匹配的知识'), findsOneWidget);
    expect(find.text('复盘甲'), findsNothing);

    // 取消收藏：复盘甲回来。
    await tester.tap(find.widgetWithText(FilterChip, '收藏'));
    await tester.pumpAndSettle();
    expect(find.text('复盘甲'), findsOneWidget);

    // 正文命中：标题不含「排版」，仍应搜到周报丙。
    // 点筛选 chip 后输入框失焦，先点回来再输入，否则文本不会触发 onChanged。
    await tester.tap(searchField);
    await tester.pumpAndSettle();
    await tester.enterText(searchField, '排版');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('周报丙'), findsOneWidget);
    expect(find.text('复盘甲'), findsNothing);

    // 清空关键词：只按标签甲过滤，留下复盘甲与周报丙。
    await tester.enterText(searchField, '');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('复盘甲'), findsOneWidget);
    expect(find.text('周报丙'), findsOneWidget);
    expect(find.text('复盘乙'), findsNothing);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
