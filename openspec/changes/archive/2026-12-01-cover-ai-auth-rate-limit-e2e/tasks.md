## 1. 用例

- [x] 1.1 新建 `integration_test/ai_error_branches_test.dart`：可配状态码假网关 + 复用的「新建项目 → AI 拆解」流程
- [x] 1.2 401 → 「API Key 无效或已过期」、无项目、请求 1 次
- [x] 1.3 429 → 「请求过于频繁或额度不足」、无项目、请求 1 次

## 2. 验证与归档

- [x] 2.1 `flutter test integration_test/ai_error_branches_test.dart -d windows` 与 `-d emulator-5554` 通过
- [x] 2.2 全量 integration、`flutter test`、`flutter analyze` 通过
- [x] 2.3 validate、归档、提交
