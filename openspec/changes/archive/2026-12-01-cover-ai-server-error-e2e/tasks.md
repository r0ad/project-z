## 1. 假网关与用例

- [x] 1.1 在 `integration_test/ai_failure_empty_test.dart` 增加返回 HTTP 500 的假网关与 `useLocalAi`
- [x] 1.2 用例：新建项目「AI 帮我拆目标」遇 500 → 提示 + 无项目 + 请求计数 +1
- [x] 1.3 用例：项目详情「生成分析」遇 500 → 同一提示 + 无洞察 + 请求计数 +1

## 2. 验证与归档

- [x] 2.1 `flutter test integration_test/ai_failure_empty_test.dart -d windows` 通过
- [x] 2.2 全量 `flutter test integration_test -d windows`、`flutter test`、`flutter analyze` 通过
- [x] 2.3 `openspec validate cover-ai-server-error-e2e --strict`，归档并提交
