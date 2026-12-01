# 任务

## 1. 服务层

- [x] 1.1 `BackupRestoreMode` 枚举与 `BackupImportResult.mode`
- [x] 1.2 `importJson(raw, {mode})`：覆盖保持旧行为，合并走 `INSERT OR IGNORE` 且只统计新增行
- [x] 1.3 `_insertRow` 返回受影响行数，父表→子表顺序不变
- [x] 1.4 单测：合并保留本地改名、补回被删知识、`counts` 只含新增
- [x] 1.5 单测：覆盖仍会回滚本地改名

## 2. 界面

- [x] 2.1 恢复对话框改为 取消 / 合并恢复 / 覆盖恢复，并解释两种模式
- [x] 2.2 本地文件、WebDAV、GitCode 三条入口共用
- [x] 2.3 提示语区分「已恢复」与「已合并」

## 3. 端到端

- [x] 3.1 覆盖恢复用例更新为点「覆盖恢复」
- [x] 3.2 新增合并用例：本地改名 + 删除知识 → 合并 → 标题保持、知识补回

## 4. 验证与归档

- [x] 4.1 `flutter test test/data/backup_service_test.dart` 通过
- [x] 4.2 `flutter test integration_test/backup_flow_test.dart -d windows` 通过
- [x] 4.3 `flutter analyze` 无新增问题
- [x] 4.4 `AGENTS.md` §6.7 记录两种恢复模式
- [x] 4.5 归档并同步主规格
