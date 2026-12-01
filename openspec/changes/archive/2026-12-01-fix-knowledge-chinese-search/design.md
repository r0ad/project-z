## Context

`knowledge_fts` 用 FTS5 `unicode61`，知识标题/内容通过触发器同步。中文没有词边界，`unicode61` 把连续汉字整段当作一个 token，`MATCH '"接口"'` 无法命中「接口超时的排查流程」。项目日志的 `project_logs_fts` 有同样问题，但本次只修知识库，日志检索另立变更。

## Decisions

### D1：FTS ∪ LIKE，而不是换 tokenizer

换 `trigram` 需要 `schemaVersion` 升级、重建虚表与迁移测试，且两字查询（中文最常见）仍不满足 `trigram` 的最短长度。LIKE 兜底在单用户本地库（上限 200 条）成本可忽略，且不动 schema。

### D2：并集而不是「FTS 为空才 LIKE」

FTS 可能只命中一部分（英文单词命中、中文句子不命中），只在空结果时兜底会漏掉混合场景。并集保证不漏，重复由 `Set` 去掉。

### D3：LIKE 转义与上限

`%`、`_`、`\` 依次转义并声明 `ESCAPE '\'`；上限 200 与 FTS 查询一致，避免全表扫描失控。最终列表仍由 `list()` 按 `updatedAt` 排序。
