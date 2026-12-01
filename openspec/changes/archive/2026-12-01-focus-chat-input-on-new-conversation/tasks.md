# Tasks

## 1. 实现

- [x] 1.1 聊天页输入框加 `FocusNode`，`dispose` 释放。
  验证：`flutter analyze lib/features/chat` 无新增问题。
- [x] 1.2 顶部「新对话」与历史弹层「新对话」都在关闭后请求焦点；切换会话路径不请求。
  验证：桌面手动新建对话后可直接输入。

## 2. 端到端

- [x] 2.1 在 `chat_conversations_flow_test.dart` 里断言历史弹层新建对话后输入框 `hasFocus`，且无需先点输入框即可发送。
  验证：`flutter test integration_test/chat_conversations_flow_test.dart -d windows` 通过。
- [x] 2.2 Android 模拟器复跑。
  验证：`-d emulator-5554` 通过。
- [x] 2.3 全量回归。
  验证：`flutter test integration_test -d windows`、`flutter test`、`flutter analyze`。

## 3. 文档与归档

- [x] 3.1 `AGENTS.md` §6.6 记录焦点约定。
  验证：条目可执行、无歧义。
- [x] 3.2 勾选任务、validate、归档、提交。
  验证：`openspec status --change` 全完成，归档目录存在。
