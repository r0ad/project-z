# 任务：项目与知识生命周期端到端覆盖

## 1. 端到端用例

- [x] 1.1 新增 `integration_test/lifecycle_flow_test.dart`，复用 `E2eHarness`，提供创建项目与打开项目/知识列表的小工具函数。
  - 验证：`flutter test integration_test/lifecycle_flow_test.dart -d windows` 能启动并失败于未实现断言。
- [x] 1.2 覆盖项目状态变更与筛选：标记「已完成」→ 详情展示 → 列表「已完成」可见、「进行中」不可见。
  - 验证：该用例通过，并断言仓储 `projects.get` 的 `status == ProjectStatus.completed`。
- [x] 1.3 覆盖删除项目：确认删除 → 回列表且名称消失 → 知识库原条目仍在。
  - 验证：该用例通过，`projects.list()` 不含该项目、`knowledge.list()` 仍含原知识。
- [x] 1.4 覆盖知识编辑：详情 → 编辑 → 改标题 → 保存 → 详情/列表/仓储三处一致。
  - 验证：该用例通过，仓储 `knowledge.list()` 中标题为新值。
- [x] 1.5 覆盖知识删除：详情 → 确认删除 → 回列表且条目消失 → 其他知识保留。
  - 验证：该用例通过，`knowledge.list()` 只剩另一条。

## 2. 缺陷修复（按需）

- [x] 2.1 若上述用例暴露真实缺陷，先补最小回归用例再修，提交说明写清根因。
  - 验证：修复后同一用例通过，且相关单元测试不回归。

## 3. 验证、文档与归档

- [x] 3.1 `flutter test` 全量通过（75 条通过、1 条跳过）。
  - 验证：输出 `+75 ~1`，退出码 0。
- [x] 3.2 `flutter analyze` 无新增问题（仅允许 `tool/*` 既有 `avoid_print` info）。
  - 验证：`5 issues found` 且全部为既有 info。
- [x] 3.3 `flutter test integration_test -d windows` 全部通过（11 条）。
  - 验证：输出 `All tests passed!`，退出码 0。
- [x] 3.4 `AGENTS.md` §7 补记新用例的单独运行命令。
  - 验证：命令与文件名一致，可直接复制执行。
- [x] 3.5 `openspec validate cover-project-knowledge-lifecycle-e2e --strict` 通过后归档。
  - 验证：`valid`，归档目录出现 `2026-12-01-cover-project-knowledge-lifecycle-e2e`。
