## 1. 夹具

- [x] 1.1 抽出 `E2eHarness`：临时目录、`AppDependencies.bootstrap`、窗口尺寸与清理集中管理。验证：项目/知识用例改为使用夹具后仍通过。
- [x] 1.2 夹具提供可选的 AI 配置注入（本地 baseUrl + 测试 Key）。验证：`deps.ai.supportsTools()` 返回 true。

## 2. 对话用例

- [x] 2.1 本地 SSE 假网关分片返回 DSML `create_knowledge`，首轮断言无标记泄漏且出现确认卡。验证：`flutter test integration_test/chat_flow_test.dart -d windows`。
- [x] 2.2 点「同意并执行」，断言知识落库、审计 completed、网关收到第二轮请求。验证：同上。
- [x] 2.3 点「先不改」，断言无新增知识、审计 rejected。验证：同上。

## 3. 收尾

- [ ] 3.1 `flutter analyze` 与 `flutter test` 全量通过。
- [x] 3.2 每步提交 Conventional Commits 中文 commit。
- [ ] 3.3 归档变更并同步主规格。
