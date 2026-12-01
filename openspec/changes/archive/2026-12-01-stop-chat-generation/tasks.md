## 1. 停止能力

- [x] 1.1 `ChatCubit` 增加 `stop()`、`_stopRequested`、`_stopWaiter`，`send`/`retryInterrupted` 重置
- [x] 1.2 `_streamRound` 改为监听流 + 等待停止信号，停止时不等待连接关闭
- [x] 1.3 停止分支保留已生成文本、提示不完整、置 `interrupted`，且不执行工具
- [x] 1.4 聊天页生成中把发送按钮换成「停止生成」（`Icons.stop_rounded`）

验证：`flutter analyze lib/features/chat` 无问题。

## 2. 测试

- [x] 2.1 端到端「生成中点停止」：假网关发一段后挂起连接，点停止后文本保留、提示出现、仓储一条助手消息、请求数 1
- [x] 2.2 桌面运行 `flutter test integration_test/chat_stream_interrupt_test.dart -d windows --concurrency=1` → 3 过
- [x] 2.3 Android 模拟器运行同一用例 → 3 过
- [x] 2.4 `flutter test` → 81 过 1 跳过；`flutter analyze` 仅 5 条既有 `tool/*` avoid_print info

## 3. 文档与归档

- [x] 3.1 `AGENTS.md` 记录「停止生成」语义与「不要 await cancel」的原因
- [x] 3.2 `openspec validate stop-chat-generation --strict` 通过
- [x] 3.3 归档并同步 `openspec/specs/chat-streaming/spec.md`
