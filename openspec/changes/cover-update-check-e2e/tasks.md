# Tasks

## 1. 修正 404 提示

- [x] 1.1 `UpdateService.check` 在解析前判断 404 并抛「更新地址不存在」。
  验证：`flutter test test/data/update_service_test.dart` 新增用例通过。
- [x] 1.2 单测覆盖 404 清单路径。
  验证：该用例断言消息等于「更新地址不存在」。

## 2. 新增端到端用例

- [x] 2.1 新建 `integration_test/update_check_flow_test.dart`，假清单服务可配置状态码与 body。
  验证：`flutter test integration_test/update_check_flow_test.dart -d windows` 可启动。
- [x] 2.2 有新版本：弹「发现新版本 9.9.9」并展示说明，点「稍后」关闭。
  验证：该用例通过。
- [x] 2.3 无新版本：提示「已经是最新版本」且不弹窗。
  验证：该用例通过。
- [x] 2.4 404：提示「更新地址不存在」。
  验证：该用例通过。

## 3. 两端与回归

- [x] 3.1 桌面全量 integration 回归。
  验证：`flutter test integration_test -d windows` 全过。
- [x] 3.2 Android 模拟器运行新用例。
  验证：`-d emulator-5554` 三条全过。
- [x] 3.3 单元与静态检查回归。
  验证：`flutter test` 通过（live 跳过）、`flutter analyze` 仅既有 info。

## 4. 文档与归档

- [x] 4.1 `AGENTS.md` §7 增加该用例命令。
  验证：命令可直接复制执行。
- [x] 4.2 勾选任务、`openspec validate cover-update-check-e2e --strict`、归档并提交。
  验证：`openspec status --change` 全部完成，归档目录存在。
