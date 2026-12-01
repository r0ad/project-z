# 修复中文关键词搜不到知识

## Why

知识库的搜索框写着「搜索标题或内容」，但底层 FTS5 用 `unicode61` 分词，中文没有空格，一整句会被当成一个 token。用户搜「接口」时，正文里「接口超时的排查流程」根本不会命中——只有把整句一字不差贴进去才有结果。这等于中文用户的知识库没有搜索。

## What Changes

- 知识列表的关键词查询改为 **FTS 与 LIKE 子串取并集**：FTS 保留英文单词与 `rank` 排序能力，LIKE 兜底中文子串；结果按 `updatedAt` 再排序。
- LIKE 对 `%`、`_`、`\` 做转义，避免用户输入被当通配符。
- 补数据层用例：中文子串（标题、正文、句中）可搜到；英文关键词仍走 FTS；不存在的词返回空。

## Impact

- 修改：`lib/data/repositories/content_repositories.dart` 的 `_ftsIds`。
- 新增：`openspec/specs/knowledge-search/spec.md`。
- 测试：`test/data/repositories_test.dart` 增中文搜索用例。
