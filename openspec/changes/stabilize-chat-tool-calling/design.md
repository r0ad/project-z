# Design

## Context

见 `proposal.md`。当前链路：`ChatCubit.send` → `AiService.stream(tools: ProjectTools.definitions)` → `OpenAiCompatibleGateway.stream` → SSE。`parseOpenAiChunk` 只认 `delta.content` / `reasoning_content` / `tool_calls`；`ChatCubit._streamRound` 把 `AiTextDelta` 原样累积并展示，回合结束把 `result.text` 当正文落库。`AiConfig.supportsTools` 已有字段但从未参与判定；`AiMessage` 没有 reasoning 字段；`AiService.chatMessages` 重建历史时只保留 user / assistant 文本。

DeepSeek V4 在部分 OpenAI 兼容网关会把原生工具调用以 DSML 文本写进 `content`（`<｜｜DSML｜｜ calls>` / `invoke` / `parameter`），vLLM 解析器与公开报告都记录了该方言；网关不解析时客户端就会看到原文。

## Goals / Non-Goals

**Goals**
- 原生 `tool_calls` 继续作为主路径，行为不变。
- DSML 作为兼容回退：能解析、能执行、绝不显示。
- 不新增依赖、不改 Drift schema。
- 解析器可单测，流式半包不闪标记。

**Non-Goals**
- 不实现 vLLM 的完整状态机与增量参数扩展；客户端只需在回合结束时得到完整调用。
- 不做供应商能力自动探测或自动切换模型。
- 不把 reasoning 持久化到数据库。
- 不改 23 个工具的名称、参数与写操作确认语义。

## Decisions

### D1 解析放在数据层，不放在 gateway

新增 `lib/data/ai/dsml.dart`（纯函数 + 有状态流过滤器），由 `ChatCubit` 调用。gateway 保持「传输与协议解析」职责；DSML 是模型输出方言，放在业务回合层更容易与去重、确认、审计联动。替代方案是在 gateway 里改写成 `AiToolDelta`，放弃，因为 gateway 拿不到工具白名单，也难做去重。

### D2 原生优先，DSML 仅回退

`_streamRound` 已有 `toolCalls`；若非空，直接使用，正文只做标记剥离，不做调用提取；若为空，才用 DSML 解析器提取。两者同时存在时按 `name + canonicalJson(arguments)` 去重。替代方案是合并两路，放弃，会让同一调用执行两次。

### D3 流式「扣留前缀」而不是逐字猜测

`DsmlStreamFilter.feed(delta)` 返回可展示文本：当缓冲区尾部可能是标记开头（`<`、`</`、可选空白、`|` / `｜`）时扣留，直到能判定不是标记或标记闭合；`finish()` 返回剩余可见文本与完整 DSML 块。这样半包不会闪现 `<｜｜DSM`。替代方案是正则逐个替换，放弃，半包会漏。

实现上按标记边界切块；对超长无闭合块设上限（8KB），超出则按普通文本放行并记一次解析失败，避免无限扣留。

### D4 方言兼容规则

标记分隔符用 `[|｜]{1,2}\s*DSML\s*[|｜]{0,2}`，大小写不敏感，允许空格。块起始接受 `calls` / `tool_calls` / `toolcalls` / `tool`；`invoke name="..."`；`parameter name="..." string="true|false"`；闭合标签可带 `/` 前缀。参数值：`string="true"` 原样；`string="false"` 先 `jsonDecode`，失败回退字符串；缺省 `string` 时先尝试 JSON 再回退。参数名重复时后者覆盖。多个 `invoke` 产出多个调用；`name` 为空或参数闭合缺失记为坏调用。

### D5 坏调用按条失败，不整轮执行

解析结果分 `calls` / `errors` / `visibleText`。工具名不在白名单、arguments 不是 JSON 对象、缺 `name`：该条丢弃并生成可读错误；其余合法调用继续走既有流程。若全部失败，回合以错误结束，不落原始标记。替代方案是整轮 fail closed，放弃，单个坏参数会拖垮并行的合法调用。

### D6 supportsTools 真正生效

`AiService` 增加只读能力查询（或在 `stream` 内部按 `config.supportsTools` 过滤 tools）。`ChatCubit.send` 在发请求前读取；为 false 时不传 tools，并追加一条 assistant 提示「当前供应商未开启工具调用，点点只能回答问题」。替代方案是静默丢弃 tools，放弃，用户会以为模型坏了。

### D7 reasoning 只在当前请求链回传

`AiMessage` 增加 `reasoning` 字段，`toJson` 仅在 assistant 且带 `toolCalls` 时输出 `reasoning_content`；`_RoundResult` 带上本轮 reasoning，构造 assistant 消息时填入。不写 `chat_messages`，不改 schema。理由：DeepSeek 多轮 function call 要求回传完整 `response_message`；历史轮不重放工具调用，无需持久化。

### D8 审计与确认不新增字段

沿用 `ai_tool_calls` 现有字段；DSML 解析出的写工具仍走 pending 确认。若需排查兼容层是否生效，在聊天错误或诊断提示里体现一次，不落库、不加列。

## Risks / Trade-offs

- [扣留策略导致正常 `<` 文本延迟] → 只在尾部匹配标记前缀时扣留，且 `finish()` 一定放行；单测覆盖普通 `<` 文本。
- [方言变体继续演化] → 解析器用可扩展的分隔符与起始词表，新增变体只改一张表。
- [误把正文里的示例标记当调用] → 仅当块内含 `invoke` 且工具名在白名单内才执行，否则按文本或错误处理。
- [reasoning 体积增大] → 只在有 `tool_calls` 的 assistant 消息里回传，且不持久化。

## Migration Plan

1. 先落解析器与单测（纯函数，无行为变化）。
2. 再接 `ChatCubit` 的回合层与 `supportsTools` 判定。
3. 最后补 `AiMessage.reasoning` 与聊天错误文案。
4. 回滚：删除解析器调用即回到现状；无数据迁移。

## Open Questions

- 是否需要在设置页显示「上次使用 DSML 兼容」诊断？可在不改 specs 的前提下后续补。
