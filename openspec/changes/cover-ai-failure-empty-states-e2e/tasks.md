# Tasks

## 1. 新增端到端用例

- [x] 1.1 新建 `integration_test/ai_failure_empty_test.dart`，所有用例都不注入 AI 配置。
  验证：文件可编译，`flutter test integration_test/ai_failure_empty_test.dart -d windows` 能启动。
- [x] 1.2 副驾发消息：断言提示出现、会话只有用户消息。
  验证：该用例通过。
- [x] 1.3 项目详情生成分析：断言提示出现、洞察为空。
  验证：该用例通过。
- [x] 1.4 知识搜索无结果：输入不存在的关键词后断言「没有匹配的知识」。
  验证：该用例通过。

## 2. 两端与回归

- [x] 2.1 桌面全量 integration 回归。
  验证：`flutter test integration_test -d windows` 全过。
- [x] 2.2 Android 模拟器运行新用例。
  验证：`flutter test integration_test/ai_failure_empty_test.dart -d emulator-5554` 通过。
- [x] 2.3 单元与静态检查回归。
  验证：`flutter test` 通过（live 用例跳过）、`flutter analyze` 仅既有 info。

## 3. 文档与归档

- [x] 3.1 `AGENTS.md` §7 增加该用例运行命令。
  验证：命令可直接复制执行。
- [x] 3.2 勾选任务、`openspec validate cover-ai-failure-empty-states-e2e --strict`、归档并提交。
  验证：`openspec status --change` 全部完成，归档目录存在。
