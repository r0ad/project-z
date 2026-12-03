import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diandian/app/theme.dart';
import 'package:diandian/core/ui.dart';

Widget host(Widget child) => MaterialApp(
  theme: buildDarkTheme(),
  home: Scaffold(body: child),
);

void main() {
  testWidgets('SurfaceCard 渲染子节点', (tester) async {
    await tester.pumpWidget(host(const SurfaceCard(child: Text('卡片内容'))));
    expect(find.text('卡片内容'), findsOneWidget);
  });

  testWidgets('SectionTitle 同时渲染标题与操作区', (tester) async {
    await tester.pumpWidget(
      host(
        const SectionTitle(
          '本周记录',
          action: TextButton(onPressed: null, child: Text('全部')),
        ),
      ),
    );
    expect(find.text('本周记录'), findsOneWidget);
    expect(find.text('全部'), findsOneWidget);
  });

  testWidgets('EmptyState 显示标题、说明与操作', (tester) async {
    await tester.pumpWidget(
      host(
        EmptyState(
          icon: Icons.inbox_outlined,
          title: '还没有项目',
          message: '先定一个目标',
          action: FilledButton(onPressed: () {}, child: const Text('创建')),
        ),
      ),
    );
    expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
    expect(find.text('还没有项目'), findsOneWidget);
    expect(find.text('先定一个目标'), findsOneWidget);
    expect(find.text('创建'), findsOneWidget);
  });

  testWidgets('EmptyState 可以不带说明与操作', (tester) async {
    await tester.pumpWidget(
      host(const EmptyState(icon: Icons.search, title: '没有匹配')),
    );
    expect(find.text('没有匹配'), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('StatTile 显示数值与标签', (tester) async {
    await tester.pumpWidget(
      host(const StatTile(label: '活跃项目', value: '3')),
    );
    expect(find.text('3'), findsOneWidget);
    expect(find.text('活跃项目'), findsOneWidget);
  });

  testWidgets('StatTile 带图标时渲染图标', (tester) async {
    await tester.pumpWidget(
      host(
        const StatTile(
          label: '完成里程碑',
          value: '12',
          icon: Icons.flag_outlined,
        ),
      ),
    );
    expect(find.byIcon(Icons.flag_outlined), findsOneWidget);
  });

  testWidgets('Pill 渲染文本', (tester) async {
    await tester.pumpWidget(host(const Pill('已暂停')));
    expect(find.text('已暂停'), findsOneWidget);
  });

  testWidgets('AiHint 渲染提示文本', (tester) async {
    await tester.pumpWidget(host(const AiHint('AI 正在整理')));
    expect(find.text('AI 正在整理'), findsOneWidget);
  });

  testWidgets('PagePad 限制内容宽度', (tester) async {
    tester.view.physicalSize = const Size(2000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      host(const PagePad(child: SizedBox(width: double.infinity, height: 40))),
    );
    final box = tester.getSize(find.byType(PagePad));
    expect(box.width, lessThanOrEqualTo(2000));
    final inner = tester.getSize(
      find.descendant(
        of: find.byType(PagePad),
        matching: find.byType(ConstrainedBox),
      ).first,
    );
    expect(inner.width, 1040);
  });

  testWidgets('showSnack 显示消息', (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) {
            ctx = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    showSnack(ctx, '已保存');
    await tester.pump();
    expect(find.text('已保存'), findsOneWidget);
  });
}
