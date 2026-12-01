## 1. 可注入地址

- [x] 1.1 `GitCodeService` 增加 `apiBaseUrl`（默认官方地址），`AppDependencies.bootstrap` 透传 `gitcodeApiBase`。
  - 验证：`flutter analyze lib/data/backup/remote_backup.dart lib/app/app_dependencies.dart` 无问题。
- [x] 1.2 `E2eHarness.create({String? gitcodeApiBase})` 透传参数。
  - 验证：`flutter analyze integration_test/support/e2e_harness.dart` 无问题。

## 2. 状态码修正

- [x] 2.1 `upload()` 检查响应码，4xx 抛可读错误；`_remoteSha()` 404 返回 null、其余 4xx 抛错。
  - 验证：`flutter test test/data/remote_backup_test.dart` 全过。
- [x] 2.2 服务层补「Token 无效时上传给出可读错误」用例。
  - 验证：该用例在修复前失败、修复后通过。

## 3. 端到端用例

- [x] 3.1 新增 `integration_test/gitcode_backup_flow_test.dart`：假 GitCode + 上传 + 删库 + 覆盖恢复。
  - 验证：`flutter test integration_test/gitcode_backup_flow_test.dart -d windows` 通过。
- [x] 3.2 同一文件补「Token 无效不写远端」用例。
  - 验证：同上命令 2 条全过。

## 4. 收尾

- [x] 4.1 `flutter test`、`flutter test integration_test -d windows`、`flutter analyze` 全绿。
  - 验证：贴命令与结果。
- [x] 4.2 `AGENTS.md` §7 增加该用例命令，§6.7 记录 4xx 处理。
  - 验证：`openspec validate cover-gitcode-backup-e2e --strict` 通过。
