import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'package:diandian/app/app_dependencies.dart';
import 'package:diandian/domain/models.dart';
import 'package:diandian/main.dart';

/// 真实启动 App 的端到端冒烟测试：
/// 首次引导 → 创建项目 → 沉淀知识 → 标签折叠。
///
/// 运行：`flutter test integration_test/app_flow_test.dart -d windows`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('首次引导到建项目、建知识、标签折叠', (tester) async {
    // 沙箱/CI 下系统临时目录可能不可写，统一落在仓库 build/ 下。
    final tempDir = Directory(
      p.join(
        Directory.current.path,
        'build',
        'e2e',
        'run_${DateTime.now().microsecondsSinceEpoch}',
      ),
    )..createSync(recursive: true);
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    final deps = await AppDependencies.bootstrap(
      dataDir: tempDir.path,
      secretsFile: p.join(tempDir.path, 'secrets.json'),
    );
    addTearDown(deps.database.close);

    // 预置 10 个标签：宽屏折叠阈值 8 → 「更多 +2」；窄屏阈值 4 → 「更多 +6」。
    await deps.knowledge.create(
      KnowledgeDraft(
        title: '标签折叠预置数据',
        content: '用于验证知识库标签折叠。',
        tagNames: List.generate(10, (i) => '标签$i'),
      ),
    );

    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      AppRoot(dependencies: deps, showWelcome: true),
    );
    await tester.pumpAndSettle();

    // 1. 首次引导进入主界面。
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    expect(find.text('项目'), findsWidgets);
    expect(find.text('知识'), findsWidgets);

    // 2. 创建项目，详情页与列表都能看到名称。
    await tester.tap(find.text('项目').last);
    await tester.pumpAndSettle();
    final createEntry = find.text('创建第一个项目');
    await tester.tap(
      createEntry.evaluate().isNotEmpty
          ? createEntry
          : find.text('新建项目').first,
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '端到端验证项目');
    await tester.tap(find.widgetWithText(FilledButton, '创建项目'));
    await tester.pumpAndSettle();
    expect(find.text('端到端验证项目'), findsWidgets);

    // 详情页是根路由，用 AppBar 返回按钮回列表（pageBack 无法 pop）。
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('端到端验证项目'), findsWidgets);

    // 3. 知识库：标签不再全量平铺。
    await tester.tap(find.text('知识').last);
    await tester.pumpAndSettle();
    expect(find.text('更多 +2'), findsOneWidget);
    expect(find.text('标签9'), findsNothing);

    // 4. 沉淀一条知识。
    await tester.tap(find.text('沉淀一条'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '端到端知识');
    await tester.enterText(find.byType(TextField).at(1), '端到端测试写入的正文。');
    await tester.tap(find.widgetWithText(FilledButton, '保存'));
    await tester.pumpAndSettle();
    expect(find.text('端到端知识'), findsWidgets);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
