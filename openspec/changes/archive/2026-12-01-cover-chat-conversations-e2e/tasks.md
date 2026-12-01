# Tasks

## 1. 新增端到端用例

- [x] 1.1 新建 `integration_test/chat_conversations_flow_test.dart`，本地假 SSE 网关按最后一条用户消息回显。
  验证：`flutter test integration_test/chat_conversations_flow_test.dart -d windows` 可启动。
- [x] 1.2 两个会话切换：发两轮 → 历史对话 → 新对话 → 切回旧会话，消息回填且不串台。
  验证：该用例通过。
- [x] 1.3 删除当前会话：历史对话 → 删除 → 确认 → 列表消失、回到空态、仓储删除。
  验证：该用例通过。

## 2. 两端与回归

- [x] 2.1 桌面全量 integration 回归。
  验证：`flutter test integration_test -d windows` 全过。
- [x] 2.2 Android 模拟器运行新用例。
  验证：`-d emulator-5554` 两条全过。
- [x] 2.3 单元与静态检查回归。
  验证：`flutter test` 通过（live 跳过）、`flutter analyze` 仅既有 info。

## 3. 文档与归档

- [x] 3.1 `AGENTS.md` §7 增加该用例命令。
  验证：命令可直接复制执行。
- [x] 3.2 勾选任务、`openspec validate cover-chat-conversations-e2e --strict`、归档并提交。
  验证：`openspec status --change` 全部完成，归档目录存在。
