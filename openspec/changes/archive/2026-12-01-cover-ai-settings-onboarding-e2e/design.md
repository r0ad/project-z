## Context

配置表单藏在底部弹层的 `_AiConfigSheet` 里，预设会预填 Base URL 与模型；对话链路读的是激活配置 + 安全存储里的 Key。要验证「配了就能用」，必须同时跨 UI、数据库与安全存储三处。

## Decisions

### D1：用本地 HTTP 假服务当 Base URL

表单的 Base URL 直接填 `http://127.0.0.1:<port>/v1/chat/completions`，不 mock 网关。这样保存后发消息会真的走 `OpenAiCompatibleGateway` → 假服务，能同时验证地址、鉴权头与模型名。

### D2：Key 只从安全存储读，不从配置记录读

`E2eHarness` 使用测试注入的 `secretsFile`；保存后用 `deps.secrets.read(config.storageKey)` 断言等于表单输入值，并确认 `AiConfig` 上没有 Key 字段。这直接对应「Key 不进数据库/备份」的产品承诺。

### D3：必填校验用清空模型触发

预设会预填 Base URL 与模型，直接点保存不会触发校验。用例先清空模型输入框再保存，才能稳定命中「名称、Base URL、模型都要填」。

### D4：假服务返回 SSE 分片

对话走流式接口，假服务用 `text/event-stream` + `utf8.encode` 写两个 delta 帧与 `[DONE]`，避免 `HttpResponse.write` 的 latin1 编码问题，也顺带覆盖 SSE 解析。
