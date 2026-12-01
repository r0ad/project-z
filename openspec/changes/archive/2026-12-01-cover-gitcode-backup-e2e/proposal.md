# 端到端覆盖 GitCode 备份与恢复

## Why

GitCode 是三条备份入口里唯一没有被端到端验证的一条：`GitCodeService` 直接把 `https://gitcode.com/api/v5` 写死在 `BaseOptions` 里，测试无法指向本地假服务，只能靠服务层单测加真实 token 手工试。上传前的 sha 查询、POST/PUT 分支、恢复后的页面刷新因此都没有证据。

顺带发现一个真实缺陷：`upload()` 只看 DioException，不检查响应状态码，而 Dio 的 `validateStatus` 放行所有 <500 的响应——**Token 失效时上传会静默「成功」**，用户以为备份好了。本轮一并修掉。

## What Changes

- `GitCodeService` 新增 `apiBaseUrl` 参数（默认官方地址），`AppDependencies.bootstrap` 透传 `gitcodeApiBase`（仅自动化用）。
- `upload()` 与 `_remoteSha()` 显式检查响应状态码：404 视为「远端还没有文件」，其余 4xx 抛可读 `BackupRemoteException`。
- 新增 `integration_test/gitcode_backup_flow_test.dart`：本地 `HttpServer` 实现最小 GitCode OpenAPI v5（contents GET/POST/PUT、branches GET、Bearer 校验）。
- 补齐服务层单测：Token 无效时上传给出可读错误。

## 影响面

- `lib/data/backup/remote_backup.dart`、`lib/app/app_dependencies.dart`、`integration_test/support/e2e_harness.dart`。
- 默认行为不变：不传 `apiBaseUrl` 仍走官方地址。

## 不做

- 不覆盖真实 GitCode 仓库（需要真实 token，留给人工验收）。
- 不改变上传的文件格式或路径规则。
