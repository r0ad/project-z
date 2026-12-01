# 备份恢复支持覆盖与合并两种模式

## Why

现在恢复只有一种行为：清空 14 张表再写入备份。用户在多设备或误删部分数据时，只想把缺的补回来，不想丢掉本地较新的记录；直接覆盖还会把本地改过的标题、状态、标签关联一起回滚。恢复前必须让用户明确选择「覆盖」还是「合并」。

## What Changes

- `BackupService.importJson` 增加 `BackupRestoreMode`（`overwrite` / `merge`），默认 `overwrite` 保持旧行为。
- 合并模式：不清表，逐表 `INSERT OR IGNORE`，只补备份里本地没有的主键；本地已有记录保持原样。按父表→子表顺序写入，避免外键失败；`counts` 只统计真正新增的行。
- 恢复确认对话框改为三选一：取消 / 合并恢复 / 覆盖恢复，并说明两种模式的区别。本地文件、WebDAV、GitCode 三条入口共用。
- 提示语区分「已恢复 N 条记录」与「已合并 N 条新记录」。

## 影响面

- `lib/data/backup/backup_service.dart`、`lib/features/backup/backup_page.dart`。
- 单测 `test/data/backup_service_test.dart`；端到端 `integration_test/backup_flow_test.dart`。
- 不新增数据库列，不改备份文件格式（旧备份仍可导入）。

## 不做

- 不做字段级合并（同一条记录两边都改过时，合并保留本地，不比较 `updatedAt`）。
- 不做冲突预览或逐条选择。
