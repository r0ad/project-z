# 变更：建立 App 端到端测试基线

## Why

当前测试以单元、数据层和 Widget 测试为主，缺少真正启动应用、走完用户旅程的自动化验证。每次改动后只能靠手工点，回归成本高，且桌面端「启动 → 建项目 → 沉淀知识」这条主链路没有任何自动化护栏。

## What Changes

- 为 `AppDependencies.bootstrap` 与 `openAppDatabase` 增加**仅自动化使用**的数据目录 / 密钥文件参数，端到端测试可注入临时目录，不污染本机数据。
- 新增 `integration_test/` 端到端测试：真实启动 `AppRoot`、真实 Drift 数据库、真实路由与 Cubit，覆盖首次引导、创建项目、创建知识、标签折叠。
- 修复端到端测试暴露的真实缺陷：Shell 内项目页与知识页同时持有 FAB，默认 Hero 标签重复，任何从 Shell 打开子路由都会触发断言；改为显式 `heroTag`。
- 在 `AGENTS.md` 补充端到端测试的运行方式与边界。
- 不改变生产启动行为：不传参数时仍走 `DIANDIAN_DATA_DIR` / `DIANDIAN_SECRETS_FILE` / 系统安全存储。

## Impact

- 影响能力：`app-e2e-testing`（新增）。
- 影响代码：`lib/app/app_dependencies.dart`、`lib/data/local/app_database.dart`、`pubspec.yaml`（dev 依赖 `integration_test`）、`integration_test/`、`AGENTS.md`。
- 不影响数据库 schema、路由、AI 调用链与既有单元测试。
