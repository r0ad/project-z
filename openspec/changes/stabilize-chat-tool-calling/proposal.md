# Proposal

## Why

截图显示 DeepSeek V4 的 DSML 工具标记（`<｜｜DSML｜｜ calls>`、`invoke`、`parameter`）被当作正文直接显示；同时模型的原生 `tool_calls` 没有被稳定利用，`AiConfig.supportsTools` 存了却从不参与判定，多轮回传也缺少 `reasoning_content`。结果是「说要建知识库，却没有真正调用工具」。

## What Changes

- 新增 DSML 兼容解析：从 assistant `content` 中识别 DeepSeek V4 的 DSML 工具块，规范化为 `AiToolCall`（name + JSON arguments），并从可见文本中剥离。
- 兼容变体：ASCII `|` 与全角 `｜`(U+FF5C)、单/双竖线、`calls`/`tool_calls`/`toolcalls`/`tool`、`invoke` 与 `parameter` 闭合标签、`string="true"`/`string="false"`、并行多个 `invoke`、中文值、半包/残缺块。
- 原生 `tool_calls` 优先；同一轮同时出现原生调用与 DSML 时按 `name + arguments` 去重，只执行一次。
- 流式输出不把未闭合的 DSML 片段展示给用户；回合结束时统一解析，解析失败回退为可读错误，绝不显示原始标记。
- 仅当 `AiConfig.supportsTools == true` 时发送 `tools`；为 false 时明确提示「当前供应商未开启工具调用」，不静默失败。
- 多轮工具调用：`AiMessage` 增加 `reasoning`，回传 assistant `tool_calls` 时带上 `reasoning_content`；只影响当前请求链，不改数据库。
- 工具名未知、arguments 非法 JSON：不执行，给出可读错误并记录审计。
- DSML 兼容解析不绕过写操作确认，沿用现有审计字段，不新增数据库列。
- 测试覆盖：DSML 解析单测（全部变体 + 中文 + 半包）、聊天轮次测试（原生 / DSML / 重复 / 未知工具）。

## Capabilities

### New Capabilities

- `chat-tool-calling`: 对话中工具调用的请求、解析、去重、展示与审计行为，覆盖原生 `tool_calls` 与 DSML 文本兼容。

### Modified Capabilities

（无）

## Impact

- `lib/data/ai/sse.dart`、`lib/data/ai/types.dart`、`lib/data/ai/service.dart`、`lib/data/ai/gateway.dart`
- `lib/features/chat/chat_cubit.dart`
- `lib/domain/models.dart`（`AiConfig.supportsTools` 真正生效）
- `lib/features/settings/`（能力提示）
- `test/data/ai/`、`test/features/chat/`
- 不改 Drift schema、不加依赖。
