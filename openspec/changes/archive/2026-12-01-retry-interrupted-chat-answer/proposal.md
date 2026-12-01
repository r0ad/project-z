## Why

流式回答被服务端提前断开时，客户端现在会保留半截文本并提示「连接中断，回答可能不完整」，但用户只能自己重新输入一次问题；重新发送还会追加一条新的用户消息，历史里留下「半截回答 + 重复提问」。

## What Changes

- 对话页在「最后一轮回答被中断」时显示「重新生成」入口，点击后删除该轮半截回答并重发同一条用户消息。
- `ChatCubit` 记录「本轮是否被中断」，重发时复用上一轮的基础消息，避免重复追加用户消息。
- `ChatRepository` 增加按 id 删除单条消息的能力，用于清掉被替换的半截回答。

## Impact

- 影响能力：`chat-streaming`、`chat-sessions`。
- 影响代码：`lib/features/chat/chat_cubit.dart`、`lib/features/chat/chat_page.dart`、`lib/domain/repositories.dart`、`lib/data/repositories/content_repositories.dart`。
- 不涉及数据库结构变更，不新增表或列。
