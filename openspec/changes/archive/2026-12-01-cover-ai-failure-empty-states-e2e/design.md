## Context

失败路径不需要假网关，反而需要「什么都不配」的干净环境；空态则要真实的搜索防抖与列表刷新。

## Decisions

### D1：不注入 AI 配置

`E2eHarness.create()` 默认没有任何 `ai_configs` 记录，正好就是「新装用户直接点 AI」的状态。用例不调用 `useLocalAi`，避免把失败路径伪装成成功路径。

### D2：断言仓储而非只断言 UI

提示是 UI 层，`chats.messages()` 与 `insights.listWeekly()` 是事实层：前者证明没有伪造助手回复，后者证明失败没有落半截洞察。

### D3：搜索空态等防抖

`KnowledgeCubit` 的搜索有 220ms 防抖，用例输入后调用 `pump` 推进时间而不是立刻断言，否则会读到旧列表。
