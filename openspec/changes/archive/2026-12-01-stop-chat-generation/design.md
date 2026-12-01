## 决策

### D1：协作式停止，不改网关接口

`ChatCubit` 内部维护 `_stopRequested` 与 `_stopWaiter`（Completer）。`stop()` 只做两件事：置标记、唤醒等待者；`_streamRound` 用「监听流 + 等待 done/stop/50ms」的循环消费事件，看到标记就结束本轮。

理由：改 `AiGateway` 接口要透传取消令牌到网关与 Dio，影响面大；而停止只需要「不再消费并结束本轮」，协作式足够。Dio 退订后底层请求自然被丢弃。

### D2：不等待 `subscription.cancel()` 完成

实测：供应商保持连接时，`await subscription.cancel()` 一直不返回，本轮永远卡在「生成中」。因此改为 `unawaited(subscription.cancel().catchError(...))`，先结束本轮、把界面还给用户。

这也是端到端用例能覆盖真实场景的关键——假网关故意挂着连接。

### D3：停止按「不完整」处理

停止后复用中断语义：保留已生成文本、`interrupted=true`、提示「已停止生成，回答可能不完整。」，用户可以点「重新生成」。这比静默保留半截回答更诚实，也不需要新增状态字段。

### D4：停止后不执行工具

半截参数执行会产生副作用（例如建了一条字段错误的记录）。因此 `stopped` 分支在工具合并与确认之前直接返回。

## 替代方案

- **改网关接口加 cancelToken**：更彻底，但要动 `AiGateway` / `OpenAiCompatibleGateway` / `AiService` 三层，且各供应商取消语义不一致；当前只需 UI 立即响应，暂不采用。
- **停止后删除半截回答**：用户会丢失已经看到的内容；保留 + 提示更符合预期。
