# Tasks

## 1. 新增端到端用例

- [x] 1.1 新建 `integration_test/ai_planning_review_test.dart`，起本地假网关，按 `严谨的项目教练` 与 `周复盘教练` 分流返回 JSON / Markdown。
  验证：`flutter test integration_test/ai_planning_review_test.dart -d windows` 能启动并执行。
- [x] 1.2 用例「AI 帮我拆目标」：填写标题、点击按钮、断言目标与两条里程碑建议、保存后详情出现里程碑且仓储数量一致。
  验证：该用例通过。
- [x] 1.3 用例「生成周复盘」：预置项目与本周日志，进入统计页点「生成复盘」，断言 Markdown 与 `insights.listWeekly()` 一条；未点击前断言无洞察。
  验证：该用例通过。

## 2. 跑通两端与回归

- [x] 2.1 桌面运行新用例与全量 integration。
  验证：`flutter test integration_test -d windows` 全过。
- [x] 2.2 Android 模拟器运行新用例。
  验证：`flutter test integration_test/ai_planning_review_test.dart -d emulator-5554` 通过。
- [x] 2.3 单元与静态检查回归。
  验证：`flutter test` 通过（live 用例跳过）、`flutter analyze` 仅既有 info。

## 3. 文档与归档

- [x] 3.1 `AGENTS.md` §7 增加该用例运行命令。
  验证：命令可直接复制执行。
- [x] 3.2 勾选任务、`openspec validate cover-ai-planning-and-review-e2e --strict`、归档并提交。
  验证：`openspec status --change` 显示任务全部完成，归档目录存在。
