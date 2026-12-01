# chat-tool-calling Specification

## Purpose

定义点点对话中工具调用的请求、解析、去重、展示与审计行为，确保模型无论返回原生 tool_calls 还是 DSML 文本标记，都能稳定执行且不把协议标记暴露给用户。

## Requirements

### Requirement: 工具声明按供应商能力发送

对话请求 SHALL 仅当当前激活配置的 `supportsTools` 为 true 时携带 tools；为 false 时 MUST NOT 发送 tools，并在对话中给出可读提示。

#### Scenario: 供应商支持工具

- **WHEN** 激活配置的 `supportsTools` 为 true
- **THEN** 请求体包含项目工具定义，模型可返回原生 `tool_calls`

#### Scenario: 供应商未开启工具

- **WHEN** 激活配置的 `supportsTools` 为 false
- **THEN** 请求体不含 tools，界面提示「当前供应商未开启工具调用」

### Requirement: 原生工具调用优先

系统 SHALL 解析非流式的 `message.tool_calls` 与流式的 `delta.tool_calls`；同一轮只要出现原生调用，MUST 以原生调用为准，不再从正文推断。

#### Scenario: 模型返回原生调用

- **WHEN** 响应包含 `tool_calls`
- **THEN** 直接进入工具执行或写操作确认流程，正文中的同类标记被忽略

### Requirement: DSML 文本标记必须被兼容解析

当 assistant 正文包含 DeepSeek V4 的 DSML 工具块时，系统 SHALL 将其解析为等价的工具名与 JSON 参数，并 MUST NOT 把标记作为正文展示。解析 MUST 兼容 ASCII `|` 与全角 `｜`、单/双竖线、`calls`/`tool_calls`/`toolcalls`/`tool`、并行多个 `invoke`、`string="true"`/`string="false"` 与中文参数值。

#### Scenario: 截图中的双 invoke

- **WHEN** 正文含两个 `invoke`（`create_knowledge` 与中文标题、内容）
- **THEN** 得到两个工具调用，可见正文为空或仅保留非标记文字

#### Scenario: 非字符串参数

- **WHEN** 参数声明 `string="false"` 且值为数字或布尔
- **THEN** 解析结果使用对应 JSON 类型而不是字符串

#### Scenario: 流式半包

- **WHEN** DSML 块被拆分到多个流式分片
- **THEN** 回合结束仍得到完整调用，中间过程不闪现半截标记

### Requirement: 同一轮工具调用去重

原生调用与 DSML 调用同时出现时，系统 SHALL 按工具名与规范化参数去重，每个调用 MUST 只执行一次。

#### Scenario: 原生与文本重复

- **WHEN** 同一个 `create_knowledge` 同时出现在 `tool_calls` 与正文标记中
- **THEN** 只产生一个待确认项，只记录一条审计

### Requirement: 无法解析的工具标记回退为可读错误

标记残缺、工具名未知或参数不是合法 JSON 时，系统 MUST NOT 执行该调用，并 SHALL 提示具体原因；MUST NOT 把原始标记展示给用户。

#### Scenario: 缺少闭合标签

- **WHEN** `invoke` 没有闭合标签且无法恢复
- **THEN** 显示「模型返回了无法识别的工具调用」，不显示原始标记

#### Scenario: 未知工具名

- **WHEN** 解析出的工具名不在项目工具白名单内
- **THEN** 显示不支持的工具名，且不执行任何写操作

### Requirement: 多轮工具调用保留推理上下文

回传 assistant 的工具调用消息时，系统 SHALL 带上该轮的 `reasoning_content`；该字段仅用于当前请求链，不要求写入数据库。

#### Scenario: 只读工具后的续轮

- **WHEN** 执行完只读工具并继续请求模型
- **THEN** assistant 消息同时包含 `tool_calls` 与该轮 `reasoning_content`

### Requirement: 兼容解析不得绕过审计与确认

每次工具调用仍 SHALL 写入既有审计并记录工具名、参数、状态与耗时；DSML 解析 MUST NOT 绕过写操作确认，也 MUST NOT 要求新增数据库列。

#### Scenario: DSML 解析出写工具

- **WHEN** DSML 解析结果包含 `create_knowledge`
- **THEN** 仍生成 pending 确认卡，用户确认后才执行

#### Scenario: 确认后更新审计

- **WHEN** 用户点击「同意并执行」
- **THEN** 审计状态从 `pending` 变为 `completed`，且不因兼容解析新增字段
