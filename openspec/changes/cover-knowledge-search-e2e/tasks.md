# Tasks

## 1. 新增端到端用例

- [x] 1.1 新建 `integration_test/knowledge_search_flow_test.dart`，预置三条知识并给「普通乙」点收藏。
  验证：`flutter test integration_test/knowledge_search_flow_test.dart -d windows` 可启动。
- [x] 1.2 关键词 → 叠加标签 → 叠加收藏为空 → 取消收藏恢复。
  验证：该用例通过。
- [x] 1.3 只出现在正文的词命中；清空关键词后只剩标签过滤。
  验证：该用例通过。

## 2. 两端与回归

- [x] 2.1 桌面全量 integration 回归。
  验证：`flutter test integration_test -d windows` 全过。
- [x] 2.2 Android 模拟器运行新用例。
  验证：`-d emulator-5554` 通过。
- [x] 2.3 单元与静态检查回归。
  验证：`flutter test` 通过（live 跳过）、`flutter analyze` 仅既有 info。

## 3. 文档与归档

- [x] 3.1 `AGENTS.md` §7 增加该用例命令。
  验证：命令可直接复制执行。
- [x] 3.2 勾选任务、`openspec validate cover-knowledge-search-e2e --strict`、归档并提交。
  验证：`openspec status --change` 全部完成，归档目录存在。
