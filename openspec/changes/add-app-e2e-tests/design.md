# 设计：建立 App 端到端测试基线

## 上下文

- 应用是单用户本地 Flutter 桌面/移动端，启动入口 `lib/main.dart` 调 `AppDependencies.bootstrap()`。
- 数据库位置由 `openAppDatabase()` 决定，已有环境变量 `DIANDIAN_DATA_DIR` 覆盖；密钥已有 `DIANDIAN_SECRETS_FILE`。
- 已有 `test/features/chat/chat_dsml_e2e_test.dart` 证明「真实 Gateway + 真实 Drift + 内存数据库」的组装方式可行，但它不启动 UI。

## 决策

### D1：通过参数注入临时目录，而不是只靠环境变量

`flutter test integration_test` 在同一进程内运行，Dart 无法修改 `Platform.environment`。因此给 `bootstrap` 与 `openAppDatabase` 增加可选参数，优先级：显式参数 > 环境变量 > 系统目录。参数只在自动化场景使用，注释与 `AGENTS.md` 明确边界。

替代方案是让测试设置进程环境后再启动子进程，但那会失去 `integration_test` 的断言与调试能力。

### D2：真实 `AppRoot`，不 mock 路由与 Cubit

测试 `pumpWidget(AppRoot(dependencies: deps, showWelcome: true))`，让 go_router、Shell、Cubit 全部走真实实现。只把「数据目录」和「AI 网关」隔离；AI 不在本轮旅程内，未配置时相关按钮会给出中文提示，不影响主线。

### D3：按用户可见文案定位

桌面端与移动端共用同一套中文文案，测试用 `find.text` / `find.widgetWithText(FilledButton, ...)` 定位，避免给生产组件加测试专用 Key。若文案后续调整，测试与 UI 同步改动，属于可接受成本。

### D4：窗口尺寸显式设置

标签折叠依赖宽度断点，测试固定 `1280x900`（宽屏）与一个窄屏用例（`420`）分别验证「更多」是否出现，避免受运行设备默认尺寸影响。

## 风险

- `PackageInfo.fromPlatform()` 在测试环境可用，但若插件未注册会抛异常；`integration_test` 会注册真实插件，Windows 桌面已具备。
- 首次启动欢迎页有动画，`pumpAndSettle` 需给足超时；若持续动画导致超时，改用固定 `pump(Duration)`。
- 端到端测试启动窗口会短暂弹窗，属于桌面测试正常现象。
