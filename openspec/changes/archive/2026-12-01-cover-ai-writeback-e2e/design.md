# 设计：AI 写回端到端用例

## 目标

用真实 `AppRoot`、真实 `AiService` 与本地假网关，验证 AI 输出被解析并落进本地数据的两条链路：结构化日志与项目分析。

## 假网关

`_FakeCompletionGateway` 监听回环端口，按请求体里的 system 提示分流：

- 含「记录整理助手」→ 返回结构化 JSON（`progressText` / `problemText` / `planText` / `milestoneTitle`）。
- 其余 → 返回一段 Markdown 分析。

响应体是标准非流式补全 `choices[0].message.content`，与真实供应商同形；`AiService` 的 JSON 容错与 Markdown 落库因此都走真实代码。

## 里程碑匹配

结构化返回的 `milestoneTitle` 与项目里预先添加的里程碑同名，验证页面把标题映射成 `milestoneId` 的逻辑；断言直接读仓储里的 `milestoneId`，避免只看界面。

## 断言分层

1. 界面：三栏文本、日志条目的进展、分析卡片、知识库条目。
2. 仓储：`project_logs` 的字段与 `milestoneId`、`ai_insights` 的记录数、知识库条目。

## 风险

- 表单灌值有异步延迟：先 `pumpUntil` 等三栏文本出现，再点保存。
- 页面滚动：点击「生成分析」与「沉淀为知识」前先 `ensureVisible`。
