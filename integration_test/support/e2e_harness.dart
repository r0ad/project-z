import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'package:diandian/app/app_dependencies.dart';
import 'package:diandian/data/backup/remote_backup.dart';
import 'package:diandian/domain/models.dart';
import 'package:diandian/main.dart';

/// 端到端用例共用的启动夹具：临时数据目录、依赖装配、窗口尺寸与清理。
///
/// 桌面端落在仓库 `build/e2e/`（沙箱和 CI 里系统临时目录可能不可写）；
/// 移动端当前目录是只读的 `/`，改用应用自己的临时目录。
class E2eHarness {
  E2eHarness._(this.deps, this._dir);

  AppDependencies deps;
  final Directory _dir;
  bool _disposed = false;

  static Directory _workDir() {
    final name = 'e2e_run_${DateTime.now().microsecondsSinceEpoch}';
    if (Platform.isAndroid || Platform.isIOS) {
      return Directory(p.join(Directory.systemTemp.path, name));
    }
    return Directory(p.join(Directory.current.path, 'build', 'e2e', name));
  }

  static Future<E2eHarness> create({String? gitcodeApiBase}) async {
    final dir = _workDir()..createSync(recursive: true);
    final deps = await AppDependencies.bootstrap(
      dataDir: dir.path,
      secretsFile: p.join(dir.path, 'secrets.json'),
      gitcodeApiBase: gitcodeApiBase ?? GitCodeService.defaultApiBase,
    );
    final harness = E2eHarness._(deps, dir);
    addTearDown(harness.dispose);
    return harness;
  }

  /// 数据目录路径：需要验证「重启后仍在」时可直接复用。
  String get dataDir => _dir.path;

  /// 关库后用同一目录重新装配依赖，模拟应用重启。
  Future<void> restart() async {
    await deps.database.close();
    deps = await AppDependencies.bootstrap(
      dataDir: _dir.path,
      secretsFile: p.join(_dir.path, 'secrets.json'),
    );
  }

  /// 注入一条指向本地假网关的激活配置，密钥只写到临时 secrets 文件。
  Future<void> useLocalAi(String baseUrl) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await deps.aiConfigs.save(
      AiConfig(
        id: 'e2e-local',
        name: '本地假网关',
        providerKey: 'custom',
        baseUrl: baseUrl,
        model: 'e2e-model',
        isActive: true,
        supportsTools: true,
        createdAt: now,
        updatedAt: now,
      ),
      apiKey: 'e2e-key',
    );
  }

  Future<void> seedKnowledge(KnowledgeDraft draft) =>
      deps.knowledge.create(draft);

  Future<void> pumpApp(
    WidgetTester tester, {
    bool showWelcome = true,
    Size size = const Size(1280, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      AppRoot(dependencies: deps, showWelcome: showWelcome),
    );
    await tester.pumpAndSettle();
  }

  /// 轮询等待某个可见结果出现；比 `pumpAndSettle` 更适合真实网络/流式场景。
  Future<void> pumpUntil(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = const Duration(seconds: 25),
    String? reason,
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isNotEmpty) return;
    }
    fail(reason ?? '等待超时，未出现：$finder');
  }

  /// 轮询等待某个结果消失（例如对话框、编辑器关闭）。
  Future<void> pumpUntilGone(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = const Duration(seconds: 25),
    String? reason,
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isEmpty) return;
    }
    fail(reason ?? '等待超时，仍然存在：$finder');
  }

  /// 收起软键盘：移动端输入后按钮常被 IME 顶出视口，直接 tap 会打空。
  Future<void> hideKeyboard(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await deps.database.close();
    if (_dir.existsSync()) _dir.deleteSync(recursive: true);
  }
}
