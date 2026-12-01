# 变更：流式中断时保留不完整回答并提示

## Why

服务端在回答中途断开（网络抖动、代理超时、供应商主动掐断）时，`OpenAiCompatibleGateway.stream` 在 EOF 处合成 `AiFinished(finishReason: 'stop')`，上层于是把半截文本当成完整回答落库并展示。用户既看不出被打断，也拿不回已生成的内容；`AGENTS.md` §11 写的「流式失败会保留已生成的部分文本」与实际行为不符。

## What Changes

- `gateway.dart` 记录本轮是否收到显式结束信号（`[DONE]` 或非空 `finish_reason`）；EOF 时产出 `AiFinished(finishReason: 'incomplete')`，不再冒充 `stop`。
- `ChatCubit` 收到 `incomplete` 时保留并持久化已生成文本，同时把「连接中断，回答可能不完整」作为错误提示展示；没有文本时提示重试。
- 端到端覆盖：假网关发送半截 SSE 后直接断开，断言部分回答可见、提示出现、数据库里的内容就是那半截。

## Impact

- 规格：`chat-streaming`（新增）
- 代码：`lib/data/ai/gateway.dart`、`lib/features/chat/chat_cubit.dart`
- 测试：`test/data/ai/gateway_test.dart`、`integration_test/chat_stream_interrupt_test.dart`
