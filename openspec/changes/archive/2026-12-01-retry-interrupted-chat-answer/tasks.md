## 1. 仓储与状态

- [x] 1.1 `lib/domain/repositories.dart` 的 `ChatRepository` 增加 `Future<void> deleteMessage(String id)`；`DriftChatRepository` 实现按 id 删除单行。验证：`flutter analyze` 通过。
- [x] 1.2 `ChatState` 增加 `interrupted`（默认 false）并进入 `copyWith`/`props`；`send()`、切换会话时清零，`incomplete` 时置真。验证：`flutter test test/features/chat`。

## 2. 重新生成

- [x] 2.1 `ChatCubit.retryInterrupted()`：仅在 `interrupted && !sending` 时执行；删除最后一条助手消息、清空错误、复用 `_lastBaseMessages`（为空则按历史重建）重发。验证：单元测试断言助手消息只剩一条、用户消息不重复。
- [x] 2.2 对话页在 `state.interrupted && !state.sending` 时于输入框上方显示「重新生成」按钮，点击调用 `retryInterrupted()`。验证：Widget/端到端可见且可点。

## 3. 测试与文档

- [x] 3.1 单元测试：假网关首轮中断、重发成功，断言会话消息数、半截回答被替换。
- [x] 3.2 端到端：`chat_stream_interrupt_test.dart` 增加「中断后点重新生成得到完整回答」，桌面与 Android 均通过。
- [x] 3.3 `AGENTS.md` §6.6 记录「重新生成」语义与 `interrupted` 状态；§7 增加命令（已有文件，补注释）。
- [x] 3.4 全量验证：`openspec validate retry-interrupted-chat-answer --strict`、`flutter analyze`、`flutter test`、`flutter test integration_test -d windows --concurrency=1`。
