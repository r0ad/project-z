# 任务

## 1. 前置

- [ ] 1.1 确认 `BackupPage` 的 WebDAV 字段与按钮文案（地址/用户名/密码、保存配置/上传备份/下载并恢复）
- [ ] 1.2 确认 `AppEvents.bump()` 会触发项目列表重载

## 2. 用例

- [ ] 2.1 写 `integration_test/backup_flow_test.dart` 的本地假 WebDAV（PUT 落盘、GET 读取、Basic Auth 校验、401 分支）
- [ ] 2.2 用例 A：填配置 → 上传 → 服务端 JSON 含种子项目 → 提示「已上传到 WebDAV」
- [ ] 2.3 用例 B：删除项目 → 下载并恢复 → 确认 → 项目回到列表，且恢复条数 > 0
- [ ] 2.4 用例 C：错误密码 → 上传提示认证失败，数据未被替换

## 3. 验证

- [ ] 3.1 `flutter test integration_test/backup_flow_test.dart -d windows` 通过
- [ ] 3.2 `flutter test integration_test -d windows` 全绿
- [ ] 3.3 `flutter analyze` 无新增问题
- [ ] 3.4 `flutter test` 全绿

## 4. 文档与归档

- [ ] 4.1 `AGENTS.md` §7 增补备份恢复端到端命令（如单独文件）
- [ ] 4.2 归档本变更并同步主规格
