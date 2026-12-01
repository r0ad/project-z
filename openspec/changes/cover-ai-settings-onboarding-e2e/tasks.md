# Tasks

## 1. 新增端到端用例

- [x] 1.1 新建 `integration_test/ai_settings_flow_test.dart`，假服务用本地 `HttpServer` 返回 SSE。
  验证：`flutter test integration_test/ai_settings_flow_test.dart -d windows` 能启动并通过。
- [x] 1.2 走完整表单保存，断言列表名称与「使用中」。
  验证：该用例通过。
- [x] 1.3 断言配置记录字段与安全存储 Key，且配置记录不含 Key。
  验证：该用例通过。
- [x] 1.4 保存后副驾发消息：断言命中新地址、带上 Key 与模型。
  验证：该用例通过。
- [x] 1.5 清空模型后保存被拦下，对话框保持且无配置。
  验证：第二个用例通过。

## 2. 两端与回归

- [x] 2.1 桌面运行新用例。
  验证：`-d windows` 两条全过，无 tap miss 警告。
- [x] 2.2 Android 模拟器运行新用例。
  验证：`-d emulator-5554` 两条全过。
- [x] 2.3 桌面全量 integration 回归。
  验证：`flutter test integration_test -d windows` 全过。
- [x] 2.4 单元与静态检查回归。
  验证：`flutter test` 通过（live 用例跳过）、`flutter analyze` 仅既有 info。

## 3. 文档与归档

- [x] 3.1 `AGENTS.md` §7 增加该用例命令。
  验证：命令可直接复制执行。
- [x] 3.2 勾选任务、`openspec validate cover-ai-settings-onboarding-e2e --strict`、归档并提交。
  验证：`openspec status --change` 全部完成，归档目录存在。
