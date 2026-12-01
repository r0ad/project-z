# Tasks

## 1. 修复查询

- [x] 1.1 先补数据层失败用例：中文子串（标题/正文/句中）搜得到，英文仍可搜，通配符按字面处理。
  验证：`flutter test test/data/repositories_test.dart` 在修复前失败。
- [x] 1.2 `_ftsIds` 改为 FTS ∪ LIKE，并对 LIKE 做转义。
  验证：上述用例通过，`flutter test test/data` 全过。

## 2. 端到端确认

- [x] 2.1 知识搜索端到端用例（`knowledge_search_flow_test.dart`）能搜到中文关键词。
  验证：`flutter test integration_test/knowledge_search_flow_test.dart -d windows` 通过。
- [x] 2.2 全量回归。
  验证：`flutter test integration_test -d windows`、`flutter test`、`flutter analyze` 均无新增问题。

## 3. 归档

- [x] 3.1 `openspec validate fix-knowledge-chinese-search --strict`、归档、提交。
  验证：`openspec status --change` 全部完成，归档目录存在。
