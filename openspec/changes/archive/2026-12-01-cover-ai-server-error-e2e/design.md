## Context

`AiException.userMessage` 已把 `AiErrorKind.server` 映射为「AI 服务暂时不可用，请稍后再试」；`ProjectEditorCubit.generate` 与 `ProjectDetailCubit.analyze` 都捕获 `AiException` 并写入 `state.error`，页面监听后用 SnackBar 展示。缺的只是端到端证据。

## Decisions

### 复用同一个假网关文件里的 500 分支

在 `ai_failure_empty_test.dart` 内新增 `_FakeServer`（返回 500 + 合法 JSON `{"error":{"message":"boom"}}`），不改 `E2eHarness`。理由：Harness 的职责是启动，不应内建失败剧本；测试文件局部假服务更易读。

### 断言「请求发生」而非只看提示

只断言 SnackBar 会把「没有发请求」的假通过也放过。假服务记录 `requestCount`，用例断言 `before + 1`。

## Risks

- SnackBar 有持续时间，必须在 `pumpUntil` 之后立即断言；超时时间沿用 25s 默认值。
