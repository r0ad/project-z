## Context

`OpenAiCompatibleGateway._mapError` 按状态码映射 `AiErrorKind`（401→unauthorized、429→rateLimited），`AiException.userMessage` 再给中文文案。`AiService._completeJson` 只在 `badResponse` 时重试，401/429 直接抛给页面。

## Decisions

### 一个可切换状态的假网关，两条用例各起一套

状态码在构造时传入，避免同一测试里改状态导致断言串味。每条用例独立 `E2eHarness`，结束后关服务。

### 请求计数断言 = 1

锁住「鉴权/限流不重试」这一行为；若未来有人把重试策略放宽到 401，这条会失败。

## Risks

- 文案由 `AiException.userMessage` 提供，若后续调整措辞需同步更新用例（这是有意的契约锁）。
