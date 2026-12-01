## Why

现有端到端只覆盖「没有配置 AI」的失败路径（`ai_failure_empty_test.dart`）。真实用户更常遇到的是**配置了供应商、但服务端 5xx/限流**：此时如果 UI 没有可读提示，用户会以为操作成功或应用卡死。新建项目的「AI 帮我拆目标」和项目详情的「生成分析」是两条最容易踩到的入口，需要端到端锁住它们的失败表现。

## What Changes

- 在 `integration_test/ai_failure_empty_test.dart` 增加两条用例：假网关返回 HTTP 500 时，新建项目的 AI 拆解给出「AI 服务暂时不可用」提示且不产生项目；项目详情生成分析给出同一提示且不落洞察。
- 断言请求确实发出（假网关计数 +1），避免「根本没请求」也被当成通过。

## Impact

- 仅测试与规格；不改产品代码（错误映射已存在于 `AiException.userMessage` 的 `AiErrorKind.server`）。
