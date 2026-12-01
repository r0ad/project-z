## Context

上一轮 `handle-interrupted-chat-stream` 已让网关在 EOF 时产出 `finishReason: 'incomplete'`，`ChatCubit` 保留半截文本并提示。剩余体验缺口：用户只能手动重发，历史中留下重复提问。

## Decisions

### D1 用「删除并重发」而不是「继续生成」

继续生成需要把半截回答作为 assistant 前缀再请求，主流 OpenAI 兼容服务并不都支持 assistant 预填，容易再产生一份重复文本。删除半截回答 + 重发同一轮，实现简单、行为可预期。

### D2 在状态里显式标记 `interrupted`

不靠「最后一条消息是不是助手消息」猜测：工具调用轮次也可能以助手消息结尾。`ChatState.interrupted` 只在本轮以 `incomplete` 结束时置真，发送、切换会话、重新生成开始时清零。

### D3 重发生成复用 `_lastBaseMessages`

`send()` 已把本轮的基础消息缓存在 `_lastBaseMessages`；重新生成直接复用，避免把用户消息再追加一次。页面重建后缓存为空时，从当前历史重建（跳过最后一条半截助手消息）。

### D4 单条消息删除走仓储

`ChatRepository.deleteMessage(id)` 只删一行；不引入「清空会话」之类的宽接口。Drift 直接 `delete(chatMessages)..where(id)`，不触碰会话的 `updatedAt`。

## Risks

- 重新生成期间用户切走页面：与普通发送一致，Cubit 关闭后 emit 会被 `isClosed` 保护。
- 删除失败：捕获后提示「重新生成失败，请重试」，不清空本地消息。
