# Tasks

## 1. 新增端到端用例

- [x] 1.1 新建 `integration_test/knowledge_favorites_flow_test.dart`，仓储预置两条不同标签的知识。
  验证：用例可在桌面启动。
- [x] 1.2 收藏 → 返回 → 「收藏」筛选只剩收藏项；未收藏项不可见。
  验证：断言通过。
- [x] 1.3 收藏 + 标签叠加；取消收藏后「收藏」筛选为空。
  验证：断言通过。

## 2. 回归

- [x] 2.1 桌面全量 integration。
  验证：`flutter test integration_test -d windows` 全过。
- [x] 2.2 Android 模拟器。
  验证：`-d emulator-5554` 通过。
- [x] 2.3 单元与静态检查。
  验证：`flutter test`、`flutter analyze` 无新增问题。

## 3. 文档与归档

- [x] 3.1 `AGENTS.md` §7 增加命令。
- [x] 3.2 勾选任务、validate、归档、提交。
  验证：`openspec status --change` 全完成。
