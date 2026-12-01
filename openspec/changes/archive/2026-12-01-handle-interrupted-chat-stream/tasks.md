# 任务

## 1. 先写失败测试

- [x] 1.1 `test/data/ai/gateway_test.dart`：本地 SSE 在发送一段文本后直接断开（无 `[DONE]`、无 `finish_reason`），断言最后事件是 `AiFinished(finishReason: 'incomplete')`。验证：该用例先红后绿。
- [x] 1.2 同文件：正常 `[DONE]` 结束时 `finishReason` 不是 `incomplete`。验证：用例通过。

## 2. 实现判定

- [x] 2.1 `lib/data/ai/gateway.dart` EOF 分支改为 `incomplete`。验证：1.1、1.2 通过。

## 3. 上层保留文本

- [x] 3.1 `ChatCubit._RoundResult` 增加 `incomplete`，`_respond` 无工具分支按设计处理。验证：新增 `test/features/chat/chat_stream_interrupt_test.dart`（假 gateway 抛 incomplete）断言消息已落库且 `error` 含「连接中断」。

## 4. 端到端

- [x] 4.1 `integration_test/chat_stream_interrupt_test.dart`：假 SSE 发「我正在整理」后断开 → 断言该文本可见、提示「连接中断，回答可能不完整」、`chats.messages()` 里助手消息内容一致。验证：桌面与 Android 模拟器各跑一遍。

## 5. 文档与归档

- [x] 5.1 `AGENTS.md` §6.1/§11 补充不完整流的行为说明。验证：文字与实现一致。
- [x] 5.2 `openspec validate handle-interrupted-chat-stream --strict`、`flutter analyze`、`flutter test`、全量 integration 通过后归档。验证：命令输出。
