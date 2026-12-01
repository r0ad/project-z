# 设计：流式中断

## 判定依据

`finished` 标志沿用 gateway 现有语义：只有 `[DONE]` 或 `finish_reason` 非空才置位。EOF 时若未置位，说明流是被动结束的。把它从 `stop` 改为 `incomplete` 是最小改动，且不引入超时猜测。

替代方案：给 SSE 加空闲超时。多数供应商会周期性发心跳，超时阈值难定，且会把慢模型误判为中断，不采用。

## 上层处理

`_streamRound` 记录 `AiFinished.finishReason`，`_RoundResult` 增加 `incomplete`。无工具调用的分支里：

1. 有文本：先 `_appendAssistant(answer)` 落库，再设置错误提示，保持 `sending=false`。
2. 无文本：直接给「连接中断，没有收到回答，请重试」。

有工具调用的分支不特殊处理：工具调用参数通常已在完整帧里，继续走既有确认流程。

## 兼容性

严格按标准实现的 OpenAI 兼容服务都会发 `finish_reason` 或 `[DONE]`，因此正常回答不会被误标；异常供应商可能永远标 `incomplete`，表现为每轮都提示「可能不完整」。这是可见的降级，比静默截断好，且可在后续按供应商加白名单。
