## Context

两处 AI 入口都是「非流式 complete + JSON/Markdown 解析」，与已覆盖的结构化日志同族，但落库目标是项目/里程碑与 `ai_insights`。

## Decisions

### D1：一个测试文件覆盖两条链路

两者共用「本地假网关按 system 提示分流」的模式，放在同一文件可复用 server 与 start 辅助，减少集成测试启动开销。

### D2：项目拆解走真实 UI

从项目列表 FAB 进入新建页，点「AI 帮我拆目标」后断言输入框与建议卡片，再点保存按钮进入详情断言里程碑。这样能覆盖编辑器与保存时 `MilestoneDraft` 的组装。

### D3：周复盘用仓储预置数据

本周统计依赖日志与项目，直接调 `projects.create` / `logs.create` 预置比走完整 UI 更快，也避免把「记录今天」的链路重复测一遍；断言用 `insights.listWeekly()` 与页面文案双重校验。

### D4：请求计数按用例取差值

每个用例开头记录 `requestCount`，结尾断言只增加预期次数，避免用例顺序耦合。
