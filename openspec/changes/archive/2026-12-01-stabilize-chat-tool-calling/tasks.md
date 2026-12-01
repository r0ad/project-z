# Tasks

## 1. DSML 解析器（纯函数）

- [x] 1.1 新建 `lib/data/ai/dsml.dart`，定义解析结果（calls / errors / visibleText）与 `parseDsml(String)`；校验：新增 `test/data/ai/dsml_test.dart`，单 invoke 用例通过。
- [x] 1.2 支持分隔符与标签变体：ASCII `|` 与全角 `｜`、单/双竖线、`calls`/`tool_calls`/`toolcalls`/`tool`、闭合标签带 `/`；校验：表驱动用例全部通过。
- [x] 1.3 支持参数类型规则：`string="true"` 原样、`string="false"` 先 JSON 解析失败回退字符串、缺省 `string` 先试 JSON；校验：数字、布尔、对象、中文各一例。
- [x] 1.4 支持并行 `invoke`、重复参数后者覆盖；缺 `name` 或闭合缺失记入 errors 且 visibleText 不含标记；校验：坏块用例 calls 为空、errors 非空。

## 2. 流式过滤器

- [x] 2.1 实现 `DsmlStreamFilter.feed/finish`：尾部可能是标记前缀时扣留，`finish` 必须放行；校验：把一段 DSML 按 3 字符切片喂入，拼接结果不含 `<｜`，`finish` 得到完整调用。
- [x] 2.2 保证普通 `<` 文本不被吞、无闭合块超过 8KB 上限时按文本放行；校验：两个单测分别断言文本完整与超限放行。

## 3. 集成到聊天回合

- [x] 3.1 `AiMessage` 增加 `reasoning` 字段，`toJson` 仅在 assistant 且带 `toolCalls` 时输出 `reasoning_content`；校验：`test/data/ai/types_test.dart` 覆盖有/无 toolCalls 两种序列化。
- [x] 3.2 `AiService` 暴露 `supportsTools()` 读取激活配置；校验：`test/data/ai/service_test.dart` 用假配置断言 true/false 两例。
- [x] 3.3 `ChatCubit._streamRound` 的文本经 `DsmlStreamFilter` 展示，回合结束原生优先、DSML 回退、按 `name + canonicalJson(arguments)` 去重；校验：新增 `test/features/chat/chat_tool_round_test.dart` 覆盖原生、DSML、重复三条。
- [x] 3.4 非法参数、未知工具按条丢弃并给可读错误，全部失败时不落原文；校验：测试断言错误文案，且消息内容不含 `<｜`。
- [x] 3.5 `supportsTools=false` 时不传 tools，并追加「当前供应商未开启工具调用」提示；校验：假 gateway 收到 tools 为 null，聊天出现该提示。
- [x] 3.6 DSML 解析出的写操作仍生成 pending 确认卡；校验：cubit 测试断言 `ai_tool_calls` 产生 pending 记录且未自动执行。

## 4. 回归与文档

- [x] 4.1 运行 `flutter test test/data/ai test/features/chat`；校验：命令 exit 0。
- [x] 4.2 运行 `flutter analyze`；校验：无新增 error。
- [x] 4.3 更新 `AGENTS.md` §6.5，补充 DSML 兼容层与「原生优先、文本回退」规则；校验：该节出现 DSML 与原生优先。
- [x] 4.4 端到端验证：以本地 SSE 模拟网关跑 `test/features/chat/chat_dsml_e2e_test.dart`（真实 Dio/SSE 网关 + Drift 落库），DSML 不可见、写操作弹确认卡、确认后知识落库；校验：测试通过。原计划的 Windows 手工走查受限于当前环境无桌面自动化，改由该用例覆盖同一链路。

## Workflow follow-up

- 用户批准后运行 `openspec archive stabilize-chat-tool-calling`。
- 归档后确认 `openspec/specs/chat-tool-calling/spec.md` 已生成。
