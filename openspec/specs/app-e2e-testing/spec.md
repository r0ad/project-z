# app-e2e-testing Specification

## Purpose

TBD - created by archiving change add-app-e2e-tests. Update Purpose after archive.

## Requirements

### Requirement: 端到端测试必须使用隔离的数据目录

应用依赖装配 SHALL 支持由调用方传入数据目录与密钥文件路径；端到端测试 MUST 使用临时目录，不得读写用户真实数据库或系统安全存储。生产入口不传这些参数时，行为 MUST 与变更前一致。

#### Scenario: 测试注入临时目录

- **WHEN** 端到端测试以临时目录调用依赖装配
- **THEN** 数据库文件创建在该临时目录内
- **AND** 系统安全存储不被读写

#### Scenario: 生产启动保持原行为

- **WHEN** 应用正常启动且未传数据目录参数
- **THEN** 数据库仍按 `DIANDIAN_DATA_DIR` 或系统 Application Support 解析

### Requirement: 核心用户旅程必须有自动化端到端覆盖

端到端测试 SHALL 真实启动 `AppRoot`（真实路由、真实 Cubit、真实 Drift），至少覆盖：首次引导进入主界面、创建项目并出现在项目列表、创建知识并出现在知识库。测试 MUST 断言用户可见结果，而不只是调用仓储。

#### Scenario: 首次启动到创建项目

- **WHEN** 测试从欢迎页点击「进入点点」并创建名为「端到端验证项目」的项目
- **THEN** 项目列表出现该项目名称

#### Scenario: 创建知识并验证标签折叠

- **WHEN** 测试在知识库沉淀一条带标签的知识，且标签数量超过折叠阈值
- **THEN** 知识库出现该标题
- **AND** 标签区显示「更多」入口而不是全量平铺

### Requirement: 端到端测试可一条命令复现

端到端测试 SHALL 能通过 `flutter test integration_test -d windows` 在本机运行，并在失败时输出可定位的断言信息。

#### Scenario: 本机运行

- **WHEN** 开发者执行上述命令
- **THEN** 测试自行创建与清理临时数据目录
- **AND** 退出码反映真实结果
