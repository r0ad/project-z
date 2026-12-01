## ADDED Requirements

### Requirement: 端到端覆盖鉴权与限流错误

系统 SHALL 把 401 与 429 分别映射为「改 Key」与「稍后再试」两类可执行提示，且不重试。

#### Scenario: API Key 无效

- **WHEN** 假网关对拆解请求返回 HTTP 401
- **THEN** 页面展示「API Key 无效或已过期，请到设置中检查」
- **AND** 不创建项目，请求只发生一次

#### Scenario: 请求被限流

- **WHEN** 假网关返回 HTTP 429
- **THEN** 页面展示「请求过于频繁或额度不足，请稍后再试」
- **AND** 不创建项目，请求只发生一次
