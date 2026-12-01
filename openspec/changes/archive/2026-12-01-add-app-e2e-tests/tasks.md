# 任务

## 1. 测试注入点

- [x] 1.1 `openAppDatabase` 支持可选 `dataDir`，优先级为参数 > `DIANDIAN_DATA_DIR` > 系统目录。验证：`flutter analyze lib/data/local/app_database.dart`。
- [x] 1.2 `AppDependencies.bootstrap` 支持可选 `dataDir` / `secretsFile`，生产入口不传时行为不变。验证：`flutter analyze lib/app/app_dependencies.dart`。
- [x] 1.3 `pubspec.yaml` 增加 dev 依赖 `integration_test`（SDK）。验证：`flutter pub get` 成功。

## 2. 端到端用例

- [x] 2.1 新增 `integration_test/app_flow_test.dart`，用临时目录装配依赖并启动真实 `AppRoot`。验证：`flutter test integration_test/app_flow_test.dart -d windows` 编译通过。
- [x] 2.2 覆盖首次引导 → 主界面。验证：用例内断言底部导航「项目」「知识」可见。
- [x] 2.3 覆盖创建项目 → 项目列表出现名称。验证：用例断言列表文案。
- [x] 2.4 覆盖创建知识 → 知识库出现标题。验证：用例断言知识卡标题。
- [x] 2.5 覆盖标签折叠：预置超过阈值的标签后，宽屏断言「更多 +N」入口出现、全量标签不平铺；窄屏断点由既有 `tag_filter_bar_test.dart` 覆盖。验证：用例断言「更多」widget。
- [x] 2.6 测试结束清理临时目录。验证：用例 teardown 删除目录且不影响后续用例。
- [x] 2.7 修复端到端暴露的重复 Hero 标签：Shell 的 IndexedStack 同时持有项目/知识两个 FAB，默认 heroTag 冲突。验证：`flutter test integration_test/app_flow_test.dart -d windows` 不再抛「multiple heroes share the same tag」。

## 3. 文档与回归

- [x] 3.1 `AGENTS.md` 增加端到端测试命令与「仅自动化使用」的参数边界。验证：文档审阅。
- [x] 3.2 运行 `flutter analyze` 与 `flutter test`，确认既有测试不受影响。验证：analyze 仅 5 条既有 `tool/*` info；`flutter test` 70 过 1 跳过。
- [x] 3.3 每完成一个可验证单元提交一次 commit。验证：`git log --oneline`。
- [x] 3.4 CI 增加 Windows 桌面端到端 job。验证：`.github/workflows/ci.yml` 的 `e2e` job 与本地命令一致。
