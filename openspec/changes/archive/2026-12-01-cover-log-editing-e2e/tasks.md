# Tasks

## 1. 新增端到端用例

- [x] 1.1 新建 `integration_test/log_editing_flow_test.dart`，用 `E2eHarness` 起应用，仓储预置项目、里程碑与日志。
  验证：`flutter test integration_test/log_editing_flow_test.dart -d windows` 可启动。
- [x] 1.2 修改日志内容：进详情 → 点执行记录 → 标题「编辑记录」、三栏灌值 → 改进展/下一步 → 保存 → 详情显示新值、仓储同步、数量不变。
  验证：该用例通过。
- [x] 1.3 改关联里程碑：从 A 改为 B → 保存 → 仓储 `milestoneId == B`，重新进入下拉显示 B。
  验证：该用例通过。

## 2. 两端与回归

- [x] 2.1 桌面全量 integration 回归。
  验证：`flutter test integration_test -d windows` 全过。
- [x] 2.2 Android 模拟器运行新用例。
  验证：`-d emulator-5554` 两条全过。
- [x] 2.3 单元与静态检查回归。
  验证：`flutter test` 通过（live 跳过）、`flutter analyze` 仅既有 info。

## 3. 文档与归档

- [x] 3.1 `AGENTS.md` §7 增加该用例命令。
  验证：命令可直接复制执行。
- [x] 3.2 勾选任务、`openspec validate cover-log-editing-e2e --strict`、归档并提交。
  验证：`openspec status --change` 全部完成，归档目录存在。
