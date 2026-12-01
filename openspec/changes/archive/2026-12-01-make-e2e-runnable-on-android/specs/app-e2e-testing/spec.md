## ADDED Requirements

### Requirement: 端到端测试必须能在桌面与 Android 上运行

端到端夹具 SHALL 按运行平台选择可写的数据目录，不得依赖仓库相对路径在移动端可写；测试在点击可能被键盘或滚动顶出视口的按钮前 MUST 先滚动到可见，并在保存类操作后断言数据真正落库，而不是只匹配输入框中的文字。

#### Scenario: Android 模拟器运行

- **WHEN** 开发者执行 `flutter test integration_test -d emulator-5554`
- **THEN** 测试在应用临时目录创建隔离数据库并完成全部旅程
- **AND** 不出现只读文件系统错误

#### Scenario: 保存操作不被键盘遮挡

- **WHEN** 表单在矮屏上被键盘压缩，保存按钮落到视口之外
- **THEN** 测试先滚动到按钮可见再点击
- **AND** 断言编辑器关闭且仓储中能查到新数据
