# 任务

## 1. 用例实现

- [x] 1.1 新建 `integration_test/ai_writeback_flow_test.dart`，实现本地假补全网关与建项目/加里程碑辅助；验证：`flutter analyze integration_test/ai_writeback_flow_test.dart` 无问题。
- [x] 1.2 用例「AI 整理成三栏并保存」：输入原始记录、点「AI 整理成三栏」，断言三栏文本与里程碑选中，保存后断言详情文本、仓储字段与 `milestoneId`；验证：桌面运行通过。
- [x] 1.3 用例「生成分析并沉淀为知识」：点「生成分析」，断言分析卡片与 `ai_insights` 一条；点「沉淀为知识」，断言知识库新增；验证：桌面运行通过。

## 2. 跨平台与文档

- [x] 2.1 在 Android 模拟器运行该用例；验证：全部通过。
- [x] 2.2 `AGENTS.md` §7 增加用例命令；验证：命令与文件路径一致。
- [x] 2.3 全量回归：`flutter test`、`flutter test integration_test -d windows`、`flutter analyze`；验证：无新增失败，analyze 只剩既有 `tool/*` info。

## 3. 规格与归档

- [x] 3.1 `openspec validate cover-ai-writeback-e2e --strict`；验证：输出 valid。
- [x] 3.2 归档并同步主规格；验证：`openspec validate app-e2e-testing --type spec --strict` 为 valid。
