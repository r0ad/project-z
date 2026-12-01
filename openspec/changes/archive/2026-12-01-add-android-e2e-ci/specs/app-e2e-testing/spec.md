# app-e2e-testing 增量

## ADDED Requirements

### Requirement: Android 端到端在 CI 运行

CI SHALL 在 Android 模拟器上执行完整端到端套件，且不依赖人工启动设备。

#### Scenario: PR 触发 Android 端到端
- **WHEN** 推送或提交 PR
- **THEN** `e2e-android` job 在 ubuntu-latest 上启动 API 34 模拟器并执行 `flutter test integration_test -d emulator-5554`
- **AND** 任一用例失败时 job 失败，保留 expanded 输出

#### Scenario: 模拟器为真机行为做准备
- **WHEN** job 启动模拟器
- **THEN** 开启 KVM 加速、关闭窗口与动画，并设置 90 分钟超时
