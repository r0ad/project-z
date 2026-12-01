import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diandian/domain/models.dart';

import 'support/e2e_harness.dart';

/// 手机视口（390×844）下的真实布局旅程：
/// 底部导航 → 建项目 → 标签折叠只留 4 个 → 更多面板搜索并选中。
///
/// 运行：`flutter test integration_test/mobile_layout_test.dart -d windows`
/// 也可在 Android 模拟器上跑：`-d emulator-5554`。
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const phone = Size(390, 844);

  testWidgets('窄屏底部导航、建项目与标签折叠', (tester) async {
    final harness = await E2eHarness.create();

    // 10 个标签：390 宽阈值 4 → 折叠行只留 4 个，其余进「更多 +6」。
    await harness.seedKnowledge(
      KnowledgeDraft(
        title: '窄屏标签预置数据',
        content: '用于验证窄屏标签折叠。',
        tagNames: List.generate(10, (i) => '标签$i'),
      ),
    );
    await harness.pumpApp(tester, size: phone);

    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 1. 手机宽度走底部导航，不出现桌面侧栏。
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    // 2. 窄屏建项目，返回列表仍能看到名称。
    await tester.tap(find.text('项目').last);
    await tester.pumpAndSettle();
    final createEntry = find.text('创建第一个项目');
    await tester.tap(
      createEntry.evaluate().isNotEmpty
          ? createEntry
          : find.text('新建项目').first,
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '窄屏验证项目');
    final createButton = find.widgetWithText(FilledButton, '创建项目');
    await tester.ensureVisible(createButton);
    await tester.pumpAndSettle();
    await tester.tap(createButton);
    await tester.pumpAndSettle();
    expect(find.text('窄屏验证项目'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('窄屏验证项目'), findsWidgets);

    // 3. 知识库：窄屏只折叠出 4 个标签 + 更多入口。
    await tester.tap(find.text('知识').last);
    await tester.pumpAndSettle();
    // 页面左右各 16 内边距 → 标签条实际宽 358，命中 <380 档：只留 3 个。
    expect(find.text('更多 +7'), findsOneWidget);
    expect(find.text('标签9'), findsNothing);
    // 知识卡也会展示前 3 个标签，断言要限定在筛选 chip 上。
    expect(find.widgetWithText(FilterChip, '标签0'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, '标签2'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, '标签3'), findsNothing);
    expect(tester.takeException(), isNull);

    // 4. 更多面板：搜索第 9 个标签并选中，返回折叠行后它必须可见且选中。
    await tester.ensureVisible(find.text('更多 +7'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('更多 +7'));
    await tester.pumpAndSettle();
    expect(find.text('筛选标签'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '标签9');
    await tester.pumpAndSettle();
    final target = find.widgetWithText(FilterChip, '标签9');
    expect(target, findsOneWidget);
    await tester.tap(target);
    await tester.pumpAndSettle();

    // 面板关闭，选中的标签进入折叠行且为选中态。
    expect(find.text('筛选标签'), findsNothing);
    expect(find.text('标签9'), findsOneWidget);
    final selected = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, '标签9'),
    );
    expect(selected.selected, isTrue);
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
