# 新建对话后让输入框自动获得焦点

## Why

点「新对话」或历史弹层里的「新对话」后，聊天页会回到空态，但输入框没有焦点。移动端要多点一次输入框才能打字，桌面端回车也不会提交；上一轮端到端用例里甚至因为焦点停在已关闭的弹层上，`enterText` 写不进去。这是每次新建对话都会碰到的小摩擦。

## What Changes

- 聊天页给输入框加 `FocusNode`；从顶部按钮或历史弹层新建对话后，在下一帧把焦点交还输入框。
- 切换历史会话不抢焦点（用户可能只是想看记录）。
- 端到端用例断言新建对话后输入框已聚焦。

## Impact

- 修改：`lib/features/chat/chat_page.dart`。
- 新增：`integration_test/chat_conversations_flow_test.dart` 中的焦点断言。
- 规格：`chat-sessions` 增加「新建对话后输入框获得焦点」要求。
