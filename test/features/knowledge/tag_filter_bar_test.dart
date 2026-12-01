import 'package:diandian/domain/models.dart';
import 'package:diandian/features/knowledge/widgets/tag_filter_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

List<Tag> _tags(int count) => [
  for (var i = 1; i <= count; i++)
    Tag(id: 't$i', name: '标签$i', createdAt: 0),
];

Widget _host({
  required List<Tag> tags,
  String? selectedTagId,
  bool favoritesOnly = false,
  ValueChanged<String?>? onSelectTag,
  VoidCallback? onToggleFavorites,
}) {
  return MaterialApp(
    home: Scaffold(
      body: TagFilterBar(
        tags: tags,
        selectedTagId: selectedTagId,
        favoritesOnly: favoritesOnly,
        onSelectTag: onSelectTag ?? (_) {},
        onToggleFavorites: onToggleFavorites ?? () {},
      ),
    ),
  );
}

Future<void> _pumpAt(WidgetTester tester, Widget widget, double width) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(widget);
}

void main() {
  testWidgets('390 宽 13 个标签：一行 + 更多 +9', (tester) async {
    await _pumpAt(tester, _host(tags: _tags(13)), 390);

    expect(find.text('更多 +9'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      ),
      findsOneWidget,
    );
    expect(find.text('标签1'), findsOneWidget);
    expect(find.text('标签4'), findsOneWidget);
    expect(find.text('标签5'), findsNothing);
    expect(tester.getSize(find.byType(TagFilterBar)).height, 48);
  });

  testWidgets('选中的标签固定可见且高亮', (tester) async {
    await _pumpAt(
      tester,
      _host(tags: _tags(13), selectedTagId: 't12'),
      390,
    );

    expect(find.text('标签12'), findsOneWidget);
    final chip = tester.widget<FilterChip>(
      find.ancestor(
        of: find.text('标签12'),
        matching: find.byType(FilterChip),
      ),
    );
    expect(chip.selected, isTrue);
    expect(find.text('更多 +9'), findsOneWidget);
  });

  testWidgets('标签不满一屏时不出现更多', (tester) async {
    await _pumpAt(tester, _host(tags: _tags(3)), 390);

    expect(find.textContaining('更多'), findsNothing);
    expect(find.text('标签3'), findsOneWidget);
  });

  testWidgets('无标签时只保留全部与收藏', (tester) async {
    await _pumpAt(tester, _host(tags: const []), 390);

    expect(find.text('全部'), findsOneWidget);
    expect(find.text('收藏'), findsOneWidget);
    expect(find.textContaining('更多'), findsNothing);
  });

  testWidgets('320 宽仍为单行且可横向滚动', (tester) async {
    await _pumpAt(tester, _host(tags: _tags(13)), 320);

    expect(find.text('更多 +10'), findsOneWidget);
    expect(tester.getSize(find.byType(TagFilterBar)).height, 48);
  });

  testWidgets('点更多打开完整面板，搜索并选择标签', (tester) async {
    String? selected;
    await _pumpAt(
      tester,
      _host(tags: _tags(13), onSelectTag: (id) => selected = id),
      390,
    );

    await tester.ensureVisible(find.text('更多 +9'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('更多 +9'));
    await tester.pumpAndSettle();

    expect(find.text('筛选标签'), findsOneWidget);
    expect(find.text('标签13'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '标签12');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilterChip, '标签12'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, '标签13'), findsNothing);

    await tester.tap(find.widgetWithText(FilterChip, '标签12'));
    await tester.pumpAndSettle();
    expect(selected, 't12');
    expect(find.text('筛选标签'), findsNothing);
  });

  testWidgets('面板清除筛选回调并关闭', (tester) async {
    var cleared = false;
    await _pumpAt(
      tester,
      _host(
        tags: _tags(13),
        selectedTagId: 't1',
        onToggleFavorites: () => cleared = true,
        onSelectTag: (_) {},
      ),
      390,
    );

    await tester.ensureVisible(find.text('更多 +9'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('更多 +9'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('清除筛选'));
    await tester.pumpAndSettle();

    expect(cleared, isFalse);
    expect(find.text('筛选标签'), findsNothing);
  });

  testWidgets('更多按钮带语义标签', (tester) async {
    await _pumpAt(tester, _host(tags: _tags(13)), 390);

    expect(find.bySemanticsLabel('更多标签，还有 9 个'), findsOneWidget);
  });
}
