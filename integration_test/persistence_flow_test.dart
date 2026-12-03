import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/e2e_harness.dart';

/// 重启后数据仍在：用户写入落盘，而不是只活在内存里。
///
/// 运行：`flutter test integration_test/persistence_flow_test.dart -d windows`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('建项目后重启应用仍能看到', (tester) async {
    final harness = await E2eHarness.create();
    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('项目').last);
    await tester.pumpAndSettle();

    final create = find.text('创建第一个项目');
    if (create.evaluate().isNotEmpty) {
      await tester.tap(create);
    } else {
      await tester.tap(find.text('新建项目'));
    }
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '重启验证项目');
    await harness.hideKeyboard(tester);
    final submit = find.widgetWithText(FilledButton, '创建项目');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await harness.pumpUntil(tester, find.textContaining('执行记录'));

    // 卸载整棵树再关库，避免关闭后仍有 cubit 访问数据库。
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await harness.restart();

    await harness.pumpApp(tester, showWelcome: false);
    await tester.tap(find.text('项目').last);
    await harness.pumpUntil(tester, find.text('重启验证项目'));

    final projects = await harness.deps.projects.list();
    expect(projects.where((p) => p.title == '重启验证项目'), hasLength(1));
  });
}
