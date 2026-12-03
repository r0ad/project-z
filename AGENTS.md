# AGENTS.md — 点点（Project Z）

> 本文件是本仓库对 AI 编码代理的唯一权威约定。
> 与 `README.md`、`specs/` 冲突时以本文件为准；`specs/` 记录产品与架构决策，实现细节以源码为准。
> 事实优先级：**源码 > `specs/001-ai-native-rewrite/` > `README.md` > `docs/`**。

## 1. 项目是什么

- 产品名「点点」（Project Z，slogan「指日可待」）：AI 驱动的轻量项目管理应用。
- 核心闭环：**设定目标 → 记录执行 → AI 分析 → 沉淀知识库**，并由全局 AI 助手贯穿。
- 技术栈：**Flutter 3.50 + Dart 3.14**，Material 3（`material_ui` 包），目标平台 **Windows / Android / iOS**。
- 数据完全本地：SQLite（Drift），单用户，不上传云端；AI 请求直接由客户端发往用户配置的 OpenAI 兼容服务。
- 旧版 uni-app 源码保留在 `uniapp` 分支与工作树 `D:\ws-research\project-z-uniapp`，**仅供查参考，不再修改**；主分支已完全切换为 Flutter。

## 2. 目录结构

| 路径 | 内容 |
|---|---|
| `lib/main.dart` | 启动：桌面窗口、`AppDependencies.bootstrap()`、`MaterialApp.router` |
| `lib/app/` | DI（`app_dependencies.dart`）、`AppScope`、主题、路由、响应式 Shell |
| `lib/domain/` | 纯 Dart 模型与仓储接口，不依赖 Flutter/Drift |
| `lib/data/local/` | Drift schema、FTS5、建库/打开数据库 |
| `lib/data/repositories/` | Drift 仓储实现（项目/里程碑/日志/洞察/知识/聊天/配置/设置/统计/工具审计） |
| `lib/data/ai/` | 自研 OpenAI 兼容网关、SSE 解析、Prompt、Context Builder、`AiService`、供应商目录、AI 项目工具 |
| `lib/data/backup/` | 本地 JSON 备份、WebDAV、GitCode 备份服务 |
| `lib/data/update/` | GitHub Release / version.json 更新检查 |
| `lib/data/security/` | `FlutterSecureSecretStore`（生产）与 `FileSecretStore`（仅自动化测试） |
| `lib/features/<feature>/` | 页面 + Cubit，按功能分包 |
| `lib/core/` | 通用 UI、Markdown、日期格式化 |
| `specs/` | 宪法、spec、plan、data-model、tasks 与旧版审计报告 `_legacy/` |
| `docs/research/` | 外部调研（AI 供应商与模型） |
| `test/` | 单元、数据层、Widget、集成测试 |

## 3. 分层铁律

1. **UI 不碰 Drift**：`lib/features/**` 只能通过 `lib/domain/repositories.dart` 的接口访问数据；行类型（`ProjectRow` 等）不得出现在页面或 Cubit 中。
2. **领域层不依赖框架**：`lib/domain/` 只用 Dart 与 `equatable`，不 import Flutter、Drift、Dio。
3. **数据映射集中在 data 层**：Drift 行 → 领域对象在 `lib/data/mappers.dart` 或对应仓储内完成，页面拿到的是领域模型。
4. **依赖注入手动完成**：`AppDependencies.bootstrap()` 组装数据库、仓储、安全存储与 AI 服务；`AppScope.of(context)` 取用。**不要引入 get_it / provider / riverpod**。
5. **状态管理统一 flutter_bloc**：每个功能一个 Cubit + 不可变 State；页面用 `BlocBuilder`/`BlocListener`，不要 `setState` 管理业务状态。
6. **路由统一 go_router**：路由表在 `lib/app/router.dart`；Shell 内四个 tab 用 `StatefulShellRoute.indexedStack`；详情/编辑页是 Shell 外的根路由。新增页面必须同时加路由与入口。
7. **AI 调用统一走 `AiService`**：页面不得直接 `new OpenAiCompatibleGateway()`，不得自己拼 HTTP；Prompt 统一放 `lib/data/ai/prompts.dart`，并带 `PromptVersions` 版本号。

## 4. 数据库

### 4.1 表

Drift schema v1，14 张表：

`projects`、`milestones`、`project_logs`、`ai_insights`、`knowledge_entries`、`tags`、`knowledge_tag_links`、`project_knowledge_links`、`favorites`、`chat_conversations`、`chat_messages`、`ai_configs`、`settings`、`ai_tool_calls`。

关键语义：

- `projects.status` ∈ `active / completed / paused / cancelled`；`progress` 为 0–100。
- **进度由里程碑推导**：完成数 / 总数，四舍五入；全部完成自动 `completed` 并写 `completedAt`；取消勾选且原为 completed 时回到 `active` 并清空 `completedAt`。统一走 `MilestoneRepository.toggle` / `DriftMilestoneRepository`，页面不要另算。
- `project_logs` 三栏是 `progressText / problemText / planText`，另有 `rawText`、`logDate`、`milestoneId`。
- `ai_insights` 合并旧版 `ai_analyses` 与 `ai_summaries`，用 `kind` 区分 `projectAnalysis / weeklyReview`，带 `promptVersion`。
- 删除项目：清 favorites 与项目会话，再级联删里程碑/日志/洞察/关联；**知识条目保留**。删除知识：级联标签关联、项目关联、收藏。
- SQLite 时间用 UTC 毫秒（`createdAt`/`updatedAt`），业务日期用 `YYYY-MM-DD` 字符串（`logDate`）。

### 4.2 FTS

- `knowledge_fts(knowledge_id UNINDEXED, title, content)` 与 `project_logs_fts(log_id UNINDEXED, raw_text, progress_text, problem_text, plan_text)`。
- 由 `onCreate` 中的触发器保持同步；改表结构时必须同步改触发器，并补 FTS 测试。
- **`unicode61` 不切分中文**：整段汉字是一个 token，`MATCH '"关键词"'` 搜不到句子中间的词。知识列表的 `_ftsIds` 用 FTS ∪ `LIKE '%kw%'`（转义 `%`/`_`/`\`）兜底中文子串，不要改成只走 FTS；新增中文检索能力时照此处理。

### 4.3 迁移

- Drift `schemaVersion` 当前为 1。改表必须：升 `schemaVersion`、写 `MigrationStrategy`、补 `test/data/app_database_test.dart`，并更新 `specs/001-ai-native-rewrite/data-model.md`。
- **不做旧 uni-app SQLite 迁移**：这是产品决策，用户全新安装。
- `openAppDatabase()` 优先读环境变量 `DIANDIAN_DATA_DIR`（仅自动化/沙箱用），否则写系统 Application Support；不要把它当正式功能。

## 5. 页面与 UI

- 主题：`lib/app/theme.dart`。深色为主，seed `#06B6D4`，背景 `#070B10`，卡片 `#10161E`，描边 `#2A3644`，正文灰 `#93A4B8`；成功 `#34D399`、警告 `#FBBF24`、危险 `#F87171`。
- **Flutter 3.50 起 Material 已拆包**：业务代码统一 `import 'package:material_ui/material_ui.dart';`，Cupertino 用 `package:cupertino_ui/cupertino_ui.dart`；不要再 import `package:flutter/material.dart`（已 deprecated）。
- 常用组件在 `lib/core/ui.dart`：`SurfaceCard`、`SectionTitle`、`EmptyState`、`StatTile`、`Pill`、`AiHint`、`showSnack`、`PagePad`；优先复用。
- 响应式断点：600 / 1024（Shell 侧栏 900/1180）。页面内容用 `PagePad(maxWidth: 1040)` 限制宽度。
- Markdown 统一 `AiMarkdown` / `AiMarkdownMuted`（`lib/core/markdown.dart`，基于 `gpt_markdown`）。
- 知识库标签筛选统一用 `lib/features/knowledge/widgets/tag_filter_bar.dart`：默认折叠单行（断点 3/4/6/8），超出收进「更多」面板，选中标签始终可见；不要再把标签全量平铺 `Wrap`。
- 中文 UI 文案；日期用 `lib/core/formatters.dart`，不要在各页面手写格式。

## 6. AI 能力

### 6.1 调用链

`页面/Cubit → AiService → AiGateway(OpenAiCompatibleGateway) → dio SSE → 供应商`

- `AiService` 负责：读激活配置、从 `SecretStore` 取 Key、拼 system/user 消息、JSON 模式与容错解析、落 `ai_insights`。
- `AiService.planProject`（拆目标/里程碑）、`structureLog`（三栏）、`analyzeProject`（四段分析）、`weeklyReview`（周复盘）、`chatMessages` / `stream`（对话）。
- 缺配置或 Key 时抛 `AiException`，`userMessage` 是可直接展示的中文。
- 流式事件：`AiTextDelta / AiReasoningDelta / AiUsageEvent / AiFinished / AiFailure`。
- 流式结束状态必须可区分：只有收到 `[DONE]` 或非空 `finish_reason` 才算完整结束；EOF 时若两者都没有，`gateway` 产出 `AiFinished(finishReason: 'incomplete')`，`ChatCubit` 保留并落库已生成文本，同时提示「连接中断，回答可能不完整」。不要把这种情况冒充 `stop`。

### 6.2 供应商

`lib/data/ai/catalog.dart` 内置 2026-11 目录：DeepSeek、OpenAI、Kimi、Qwen、SiliconFlow、智谱、MiniMax、OpenRouter、Custom。默认模型名以目录为准（如 `deepseek-flash`、`deepseek-v4-pro`）。

- 新增供应商：改 `catalog.dart` 的 `providerPresets`，不需要改设置页表单（预设会自动填充）。
- `AiConfig` 存数据库；**API Key 只存系统安全存储**，storage key 为 `ai_key_<configId>`。
- 禁止把任何 Key、token、base_url 硬编码进源码或提交。发现泄露立即轮换。
- **配置分享码**：`lib/data/ai/share_code.dart` 负责编码/解码，格式 `DD1-<base64url(CRC32 || deflate(JSON))>`；设置页「分享」与「导入」在 `lib/features/settings/share_code_dialogs.dart`。分享码**包含 API Key**（否则导入后仍要手填，失去一键配置的意义），因此必须在生成面板明确警告「发给信任的人，停用请到供应商后台撤销 Key」。压缩 + base64 **不是加密**，不要宣传成加密；有效期只靠客户端时钟判断，无法远程撤回。新增字段或换版本时改前缀（`DD2-`），旧版本要给出「不支持这个版本」而不是「损坏」。解码必须限制码长与解压后大小，防压缩炸弹。

### 6.3 测试钩子

`DIANDIAN_SECRETS_FILE` 指向一个 JSON 文件时，`AppDependencies` 会用 `FileSecretStore` 代替系统安全存储。**仅用于 CI / 沙箱自动化**，生产不设置该变量；不要在文档里教用户用它存真实 Key。

### 6.4 安卓网络

- **Release 主清单必须保留** `android/app/src/main/AndroidManifest.xml` 里的 `<uses-permission android:name="android.permission.INTERNET"/>`。Flutter 模板只在 debug/profile 清单里加 INTERNET，release 漏掉会表现为所有 AI 请求「网络不可用」。改清单后必须重新构建 APK，热重载不会生效。
- 模拟器遇到 DNS fake-IP / 无法直连时，可在「我的 → 网络 → HTTP 代理」填 `127.0.0.1:10808`，并先执行 `adb reverse tcp:10808 tcp:10808`。该配置存 `settings.network_proxy`，只影响 AI 请求，默认空表示直连；真实设备直连时不要填。

### 6.5 AI 工具调用

- 工具定义与执行集中在 `lib/data/ai/project_tools.dart`，覆盖项目、里程碑、执行日志、AI 分析、知识库（含标签、关联项目、收藏）与工作区概览，共 23 个。`list_*` / `get_*` 为只读；`create_*` / `update_*` / `set_*` / `delete_*` / `toggle_*` 为写操作。
- 聊天链路：`ChatCubit.send` → `AiService.stream(tools: ProjectTools.definitions)` → 模型返回 tool_calls；只读工具立即执行并把结果回传模型，循环最多 4 轮；写操作先落 `ai_tool_calls`（pending）并在聊天页展示确认卡，用户点「同意并执行」后才执行。
- 确认卡摘要由 `ProjectTools.summarize` 异步解析成名称（项目名、里程碑名、日志所属项目+日期、知识标题），**不得把内部 ID 展示给用户**；ID 只用于工具参数与执行。
- 系统提示明确要求：用户已明确要求写操作时直接调用工具，确认由界面卡片负责，不要在正文里再用文字问一遍。
- 审计统一走 `ToolAuditRepository`，状态 `pending / completed / failed / rejected`；不要绕过审计直接调仓储改项目。
- 工具参数、系统提示与确认文案都在 `prompts.dart` / `project_tools.dart`；新增工具必须同时补 `test/data/project_tools_test.dart`，并保持写操作需要确认。
- **原生 tool_calls 优先，DSML 只做回退**：部分 DeepSeek 服务端不解析 V4 原生标记，会把 `<|DSML| calls>` 文本混进 `content`。统一由 `lib/data/ai/dsml.dart` 的 `parseDsml` / `DsmlStreamFilter` 解析（兼容 ASCII `|` 与全角 `｜`、单双竖线、`calls/tool_calls/toolcalls/tool`、并行 invoke、`string=true/false`），`lib/data/ai/tool_call_merge.dart` 负责去重与未知工具报错。DSML 解析结果与原生调用走同一套审计与确认流程，**绝不把标记展示给用户**，也不新增数据库列。
- `AiConfig.supportsTools=false` 时 `AiService.stream` 不发送 tools，聊天提示供应商未开启工具调用；`AiMessage.reasoning` 只在 assistant 消息携带工具调用时以 `reasoning_content` 回传，不持久化。

### 6.6 AI 副驾会话

- 会话按 `scope_type`/`scope_id` 区分全局与项目，持久化在 `chat_conversations` / `chat_messages`。
- `ChatCubit` 维护 `conversations`，提供 `loadConversations` / `openConversation` / `newConversation` / `deleteConversation`；`copyWith(resetConversation: true)` 是唯一能清空 `conversationId` 的方式。
- 聊天页历史入口是底部弹层（切换、新建、删除），列表使用 `reverse: true`，默认贴底；只有用户接近底部时才自动跟随新消息。
- 最后一轮回答因连接中断未完成时，`ChatState.interrupted` 为真，对话页显示「重新生成」：`ChatCubit.retryInterrupted()` 删除该轮半截助手消息（`ChatRepository.deleteMessage`）并重发同一条用户消息，用户消息不重复；发送、切换会话、重新生成开始时清零。
- 新建对话（顶部按钮或弹层里）后要把焦点交还输入框（`FocusNode` + 弹层关闭后下一帧 `requestFocus`）；切换旧会话不改变焦点状态，避免移动端键盘突然弹起。
- 生成中发送按钮切换为「停止生成」：`ChatCubit.stop()` 只置标记并唤醒等待者，本轮保留已生成文本、提示「已停止生成，回答可能不完整。」并给出「重新生成」；停止后不执行工具。**不要 `await subscription.cancel()`**——供应商保持连接时会一直不返回，界面会卡在「生成中」，用 `unawaited(...cancel().catchError(...))`。

### 6.7 备份与更新

- 本地备份：`BackupService.exportJson()` / `importJson()`，14 表、格式 `diandian-backup`、版本 1、**不导出 API Key**；导入在事务内完成，失败回滚。
- 恢复有两种模式（`BackupRestoreMode`）：`overwrite` 清空后写入（默认，旧行为），`merge` 保留本地、只 `INSERT OR IGNORE` 补缺失主键并按父表→子表顺序写入。界面对话框三选一（取消/合并恢复/覆盖恢复），三条入口（本地文件、WebDAV、GitCode）共用；合并的 `counts` 只统计真正新增的行。
- WebDAV：`WebDavService`，`settings` 键 `webdav_url/webdav_username`，密码在 `SecretStore` 的 `webdav_password`，固定文件名 `diandian-backup.json`。
- GitCode：`GitCodeService`，OpenAPI v5 默认 `https://gitcode.com/api/v5`（构造函数 `apiBaseUrl` 可注入，`AppDependencies.bootstrap(gitcodeApiBase:)` 仅供自动化/自托管），`settings` 键 `gitcode_repo/gitcode_branch/gitcode_path`，token 在 `SecretStore` 的 `gitcode_token`；上传先查 sha，再 POST/PUT contents。**4xx 必须显式检查**：Dio 的 `validateStatus` 放行 <500 响应，`upload()`/`_remoteSha()` 不判状态码会让 Token 失效静默成功；404 表示远端无文件，其余 4xx 抛 `BackupRemoteException`。
- 更新：`UpdateService` 默认读 Release 静态清单 `https://github.com/r0ad/project-z/releases/latest/download/version.json`（避免 GitHub API 匿名限流），也兼容 GitHub API 与旧 `version.json`（对象或数组）；`settings.update_manifest_url` 可覆盖。下载按平台选 Windows 安装包/便携 zip、Android APK、iOS 页面。
- 以上服务都不在页面里直接拼 HTTP；UI 在 `features/backup/` 与 `features/settings/`。

## 7. 测试与命令

```bash
# 静态检查
flutter analyze

# 单元 / 数据层 / Widget（不需要设备）
flutter test

# 端到端（真实 AppRoot + 真实 Drift，Windows 桌面）
# 必须 --concurrency=1：并行跑会并发构建同一插件目录，MSBuild 报文件占用（MSB3374）
flutter test integration_test -d windows --concurrency=1

# 端到端（Android 模拟器，先 adb devices 确认 emulator-5554 在线）
flutter test integration_test -d emulator-5554 --concurrency=1

# 窄屏布局端到端（390×844：底部导航、标签折叠、更多面板）
flutter test integration_test/mobile_layout_test.dart -d windows

# 项目与知识生命周期端到端（状态筛选、删除项目留知识、知识编辑与删除）
flutter test integration_test/lifecycle_flow_test.dart -d windows

# 里程碑进度与项目状态端到端（勾选驱动进度、自动完成、暂停恢复、删除里程碑）
flutter test integration_test/milestone_flow_test.dart -d windows

# AI 写回端到端（结构化日志三栏与里程碑关联、项目分析落库与沉淀）
flutter test integration_test/ai_writeback_flow_test.dart -d windows

# AI 规划端到端（新建项目 AI 拆解里程碑并保存、统计页生成周复盘并落库）
flutter test integration_test/ai_planning_review_test.dart -d windows

# 统计页空数据端到端（零值指标、空图表、未配置 AI 的复盘提示）
flutter test integration_test/stats_empty_flow_test.dart -d windows

# 统计页有数据端到端（本周记录、活跃项目、完成里程碑、知识条目取自真实仓储）
flutter test integration_test/stats_data_flow_test.dart -d windows

# AI 鉴权与限流端到端（401 提示改 Key、429 提示稍后再试，均不重试）
flutter test integration_test/ai_error_branches_test.dart -d windows

# AI 失败与空结果端到端（未配置 AI、服务端 5xx 的提示，搜索无结果空态）
flutter test integration_test/ai_failure_empty_test.dart -d windows

# AI 供应商配置端到端（设置页表单保存、Key 边界、配置后对话可用）
flutter test integration_test/ai_settings_flow_test.dart -d windows

# 检查更新端到端（清单注入、发现新版本、已是最新、404 提示）
flutter test integration_test/update_check_flow_test.dart -d windows

# 流式中断端到端（半截回答保留、提示可能不完整、重新生成替换、生成中主动停止）
flutter test integration_test/chat_stream_interrupt_test.dart -d windows

# 执行日志编辑端到端（灌值、改三栏、改关联里程碑）
flutter test integration_test/log_editing_flow_test.dart -d windows

# AI 副驾多会话端到端（切换回填、新对话隔离、删除会话）
flutter test integration_test/chat_conversations_flow_test.dart -d windows

# 知识收藏与筛选组合端到端（收藏、按收藏筛选、叠加标签、取消收藏为空）
flutter test integration_test/knowledge_favorites_flow_test.dart -d windows

# 知识中文搜索端到端（搜索子串、叠加标签与收藏、清空关键词）
flutter test integration_test/knowledge_search_flow_test.dart -d windows

# 知识元数据编辑端到端（新增标签、关联项目、保存后可按新标签筛选）
flutter test integration_test/knowledge_edit_meta_flow_test.dart -d windows

# 落盘与重启端到端（建项目 → 关库重开 → 数据仍在）
flutter test integration_test/persistence_flow_test.dart -d windows

# GitCode 备份端到端（注入假 API、上传、删库恢复、Token 失效不写远端）
flutter test integration_test/gitcode_backup_flow_test.dart -d windows

# 配置分享码端到端（生成 → 删除配置 → 导入 → 设为当前 → 用导入的 Key 对话；含过期拒绝与冲突覆盖/新建）
flutter test integration_test/share_code_flow_test.dart -d windows

# 真实 DeepSeek 联调（需要环境变量）
flutter test test/integration/deepseek_live_test.dart

# 运行（Windows）
flutter run -d windows

# 构建
flutter build windows --release
flutter build apk --release
flutter build ios --no-codesign   # 只能在 macOS 上跑
```

- Windows 构建依赖 Visual Studio 2022 + C++ 工具 + ATL。`windows/CMakeLists.txt` 已自动探测 `vswhere` 与 `atlmfc`，不要把本机绝对路径写死。
- 安装前缀已改为 `${CMAKE_BINARY_DIR}/runner/${BUILD_TYPE}`，不要恢复 Flutter 模板的生成式写法。
- `flutter test` 里 `sqlite3.openInMemory()` 使用原生资产；**不要加 `sqlite3_flutter_libs`**（已 EOL）。
- 涉及数据库或 UI 的改动，至少跑 `flutter analyze` + `flutter test`；关键路径还要启动 Windows 版走一遍。
- 沙箱环境如果无法写 AppData：`DIANDIAN_DATA_DIR` 覆盖数据库目录；`DIANDIAN_SECRETS_FILE` 覆盖 Key 存储（见 §6.3）。
- 端到端测试通过 `AppDependencies.bootstrap(dataDir:, secretsFile:)` 注入临时目录，不读写用户真实数据；这两个参数**只给自动化用**，生产入口不传，测试结束由用例清理目录。
- **移动端端到端先收键盘再点按钮**：Android 模拟器（尤其 CI 的软件渲染、无硬键盘环境）里 `enterText` 后软键盘会把按钮顶出视口，`tap` 按坐标点空，表现为“保存没生效/对话框没提交”。输入后一律 `await harness.hideKeyboard(tester)`，再 `ensureVisible` + 点击；断言等真实结果（`pumpUntil` / `pumpUntilGone`），不要用固定 `pump` 或立即 `expect`。桌面端没有这个约束，但同一套用例要在两端都跑，所以按移动端写。

## 8. 构建与 CI

- CI（`.github/workflows/ci.yml`）六类 job：`quality`（analyze+`flutter test`）、`windows`（Release 构建）、`e2e`（Windows 桌面端到端）、`e2e-android`（ubuntu-latest + API 34 模拟器，`reactivecircus/android-emulator-runner`，跑同一套 integration）、`android`（APK）、`ios`（`--no-codesign`）。
- `e2e-android` 依赖 KVM：job 内放行 `/dev/kvm`、`-no-snapshot`、`disable-animations: true`，超时 90 分钟；不要改成 macOS/Windows runner（启动慢得多）。
- Android：`ANDROID_HOME=D:\Programs\Android\SDK`，platform 37.2 / build-tools 37.0.0；本机 JDK 为 Android Studio JBR 21。
- **Android 发布签名必须固定**：`android/app/build.gradle.kts` 在存在 `android/key.properties` 时使用 `diandian-release.jks`（alias `diandian`）签名，否则回落 debug。CI 的 `release.yml` 从 secrets 还原 keystore：`ANDROID_KEYSTORE_BASE64` / `ANDROID_STORE_PASSWORD` / `ANDROID_KEY_ALIAS` / `ANDROID_KEY_PASSWORD`，缺失直接失败。**不要用 debug 签名发布**——每次 runner 重新生成的调试密钥都不同，覆盖安装会报「签名不一致」，用户只能卸载并丢本地数据。keystore 与密码不进仓库，离线备份；换密钥等于强制用户再卸载一次。
- Windows 安装包当前未做代码签名（无证书），SmartScreen 提示「未知发布者」属预期；有证书后可在 CI 里用 `signtool` 签 `diandian.exe` 与安装包。
- iOS：工程已生成（`ios/`），但本机 Windows 无法构建；以 macOS CI 为准，签名走 secrets，不提交证书。
- 发布：tag `v*` 触发 `.github/workflows/release.yml`，产出 Android APK、Windows 便携 zip、Windows 安装包（Inno Setup）与 iOS 未签名 zip，并发布到 GitHub Release；本地构建产物在 `build/`。
- Windows 安装包脚本 `installer/diandian.iss`，默认按用户安装、向导可改路径；`installer/ChineseSimplified.isl` 必须随仓库提交，CI 不应依赖系统语言文件。
- 不把 `build/`、`.dart_tool/`、APK、证书、`local.properties`、`vc_redist.x64.exe` 提交进仓库。

## 9. 提交规范

- 每完成一个可验证单元立即提交；一个 commit 只做一件事。
- Conventional Commits + 中文描述：
  `feat(project): 项目详情支持生成 AI 分析`
  `fix(ai): 修复 SSE 半包解析`
  `test(data): 补充知识库 FTS 用例`
  `docs: 重写 Flutter 架构说明`
- 提交前：有 OpenSpec 变更时先 `openspec validate <change> --strict` 通过；`flutter analyze` 无 error、相关 `flutter test` 通过；不要提交调试脚本、临时数据、真实 Key。
- 默认只提交本地；需要推送时先确认分支与用户意图，禁止对共享分支 force push。

## 10. 开发流程（OpenSpec + Superpowers）

> 本节是仓库唯一的开发流程约定；与 `.agents/skills/` 或历史文档冲突时以本节为准。OpenSpec 的 `proposal` / `specs` / `tasks` 是唯一计划源，Superpowers 技能只提供执行纪律，不另起一套计划。

### 10.1 什么时候必须提案

- **必须**：新增或改变用户可见行为、接口、数据模型、跨文件结构，或任何需要多步实施的改动。
- **可跳过**：单文件、无行为变化的修复（错别字、格式化、注释、纯文档纠错）；提交说明必须写明跳过提案的理由。
- 拿不准时按「必须」处理。

流程：`openspec propose` → 用户批准 → `openspec apply` → 验证 → `openspec archive`。**批准前不改实现代码。**

### 10.2 产物

- `openspec/changes/<change>/proposal.md`：为什么、改什么、影响面。
- `specs/<capability>/spec.md`：行为契约，使用 `### Requirement:` 与 `#### Scenario:`（WHEN/THEN）。
- `design.md`：有技术取舍时写，写清决策与替代方案。
- `tasks.md`：可勾选任务，每条自带验证方式。
- 产物用中文；结构标题与 SHALL/MUST 保留英文。提交前 `openspec validate <change> --strict` 必须通过。

### 10.3 Superpowers 使用点

| 技能 | 用在哪 | 边界 |
|---|---|---|
| `brainstorming` | 提案前澄清需求与范围 | 不产出第二份 proposal |
| `writing-plans` | `tasks.md` 需要再拆到小时级时 | 计划仍以 `tasks.md` 为准 |
| `test-driven-development` | 实施行为改动 | 先写失败测试 |
| `verification-before-completion` | 声称完成前 | 必须贴命令与结果 |
| `requesting-code-review` | 提交或合并前自检 | 结论回写任务备注 |

### 10.4 实施与验证

- 按 `tasks.md` 顺序推进；每完成一个可验证单元提交一次。
- 提交前：`openspec validate <change> --strict`、`flutter analyze`、相关 `flutter test`。
- 声称完成前必须运行验证命令并记录输出；失败就保持任务未完成。

### 10.5 归档

- 全部任务完成且验证通过后运行 `openspec archive <change>`；归档说明记录验证结果。
- 未完成或未验证的变更不得归档。

### 10.6 与历史文档的关系

- `specs/001-ai-native-rewrite/` 保留为历史决策记录，只读参考，不再更新。
- 事实优先级不变：源码 > `specs/001-ai-native-rewrite/` > `README.md` > `docs/`。

## 11. 当前边界（不要假装已实现）

- 已落地：首启 onboarding、本地备份/恢复、WebDAV/GitCode 远端备份、检查更新、AI 副驾全量数据工具（23 个，只读自动执行 + 写操作确认 + 名称摘要 + 审计）、多会话历史。
- WebDAV/GitCode 目前有服务层单元测试（本地 HTTP 假服务），尚无真实凭据的端到端验证；Windows 安装包在本机沙箱内只能验证文件复制，注册表/开始菜单写入需在非沙箱用户态运行一次。
- 聊天支持「停止生成」：已生成内容保留并提示可能不完整；流式失败也会保留已生成的部分文本。服务端未发结束标记就断开时，文本保留并提示「连接中断，回答可能不完整」；没有任何文本时只提示重试。
- 统计页的周复盘是手动触发；没有自动定时生成。
- 语音输入/播报未接入（已从依赖中移除 `speech_to_text` / `flutter_tts`）。
- 全局搜索只覆盖项目名/目标与知识库 FTS，不含日志全文的跨项目搜索 UI。
- iOS 只提供未签名构建，无真机签名/商店分发。
- 旧版分享卡、推广码、APK 自动更新均已明确不做；GitCode 备份已按新设计重做。
- 不要为了「和旧版一样」恢复已删除的死页面、死链或双份 schema。
