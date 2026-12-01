## Why

现有端到端用例只覆盖项目与知识的增删改查，没有覆盖 AI 副驾这条最容易出问题的链路。用户实际遇到的缺陷（DSML 标记被当成正文显示）只会在真实对话界面里暴露，单元测试和 widget 测试都碰不到「流式文本 → 确认卡 → 执行 → 落库」这一整串。

## What Changes

- 新增一条真实 UI 的 AI 对话端到端用例：本地 SSE 假网关分片返回带 DSML 的响应，界面必须出现确认卡、正文不得出现标记，点「同意并执行」后知识落库。
- 抽出可复用的端到端夹具（临时目录、依赖装配、窗口尺寸、清理），项目/知识用例与新对话用例共用，避免复制粘贴。
- 断言确认卡摘要使用人类可读名称而不是内部 ID，并核对审计状态为 completed。

## Impact

- 仅测试与夹具代码，不改生产行为。
- 新增 `integration_test/support/e2e_harness.dart`、`integration_test/chat_flow_test.dart`，调整 `integration_test/app_flow_test.dart`。
- 仍由 `flutter test integration_test -d windows` 一条命令运行，CI 的 `e2e` job 自动覆盖。
