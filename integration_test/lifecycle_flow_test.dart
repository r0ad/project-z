import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diandian/domain/models.dart';

import 'support/e2e_harness.dart';

/// 项目与知识生命周期端到端：
/// 状态变更与筛选、删除项目保留知识、编辑知识、删除知识。
///
/// 运行：`flutter test integration_test/lifecycle_flow_test.dart -d windows`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<E2eHarness> start(
    WidgetTester tester, {
    List<KnowledgeDraft> knowledge = const [],
  }) async {
    final harness = await E2eHarness.create();
    for (final draft in knowledge) {
      await harness.seedKnowledge(draft);
    }
    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    return harness;
  }

  Future<void> openProjects(WidgetTester tester) async {
    await tester.tap(find.text('项目').last);
    await tester.pumpAndSettle();
  }

  Future<void> createProject(WidgetTester tester, String title) async {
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

  Future<void> backToProjects(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
  }

  Future<void> openKnowledge(WidgetTester tester) async {
    await tester.tap(find.text('知识').last);
    await tester.pumpAndSettle();
  }

  testWidgets('项目标记完成后按状态筛选', (tester) async {
    final harness = await start(tester);
    await openProjects(tester);
    await createProject(tester, '状态验证项目');

    // 详情页右上角菜单：标记为已完成。
    // 等详情真正渲染完再点菜单，避免整包跑时的一次性时序抖动。
    await harness.pumpUntil(tester, find.textContaining('执行记录'));
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('标记为已完成'));
    await tester.pumpAndSettle();
    expect(find.text('已完成'), findsOneWidget);

    await backToProjects(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, '已完成'));
    await tester.pumpAndSettle();
    expect(find.text('状态验证项目'), findsWidgets);

    await tester.tap(find.widgetWithText(ChoiceChip, '进行中'));
    await tester.pumpAndSettle();
    expect(find.text('状态验证项目'), findsNothing);

    final saved = (await harness.deps.projects.list()).single;
    expect(saved.status, ProjectStatus.completed);
  }, timeout: const Timeout(Duration(minutes: 6)));

  testWidgets('删除项目后知识保留', (tester) async {
    final harness = await start(
      tester,
      knowledge: const [
        KnowledgeDraft(title: '项目删除后留下的知识', content: '正文'),
      ],
    );
    await openProjects(tester);
    await createProject(tester, '待删除项目');

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除项目'));
    await tester.pumpAndSettle();
    expect(find.text('删除项目？'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, '删除'));
    await tester.pumpAndSettle();

    expect(find.text('待删除项目'), findsNothing);
    expect(await harness.deps.projects.list(), isEmpty);
    final titles = (await harness.deps.knowledge.list()).map((e) => e.title);
    expect(titles, contains('项目删除后留下的知识'));
  }, timeout: const Timeout(Duration(minutes: 6)));

  testWidgets('编辑知识标题后详情与列表同步', (tester) async {
    final harness = await start(
      tester,
      knowledge: const [
        KnowledgeDraft(title: '可编辑知识', content: '原始正文', tagNames: ['复盘']),
      ],
    );
    await openKnowledge(tester);
    await tester.tap(find.text('可编辑知识').first);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('编辑'));
    await tester.pumpAndSettle();
    expect(find.text('编辑知识'), findsOneWidget);
    // 等编辑器把原条目灌进输入框（标签区出现即 load 完成），再改标题，
    // 否则灌值会覆盖刚输入的内容。
    await harness.pumpUntil(tester, find.text('复盘'));

    await tester.enterText(find.byType(TextField).first, '改过的标题');
    final save = find.widgetWithText(TextButton, '保存');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    final savedTitles = (await harness.deps.knowledge.list()).map((e) => e.title);
    expect(savedTitles, contains('改过的标题'));
    // 保存后回到详情页会异步重载，等新标题真正渲染出来。
    await harness.pumpUntil(tester, find.text('改过的标题'));
    expect(find.text('改过的标题'), findsWidgets);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('改过的标题'), findsWidgets);

    final titles = (await harness.deps.knowledge.list()).map((e) => e.title);
    expect(titles, contains('改过的标题'));
  }, timeout: const Timeout(Duration(minutes: 6)));

  testWidgets('删除知识只影响目标条目', (tester) async {
    final harness = await start(
      tester,
      knowledge: const [
        KnowledgeDraft(title: '待删除知识', content: '正文一'),
        KnowledgeDraft(title: '保留知识', content: '正文二'),
      ],
    );
    await openKnowledge(tester);
    await tester.tap(find.text('待删除知识').first);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();
    expect(find.text('删除这条知识？'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, '删除'));
    await tester.pumpAndSettle();

    expect(find.text('待删除知识'), findsNothing);
    expect(find.text('保留知识'), findsWidgets);

    final titles = (await harness.deps.knowledge.list()).map((e) => e.title);
    expect(titles, ['保留知识']);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
