# backup-restore Specification

## Purpose

保证备份恢复可预期：用户可以选择清空覆盖或增量合并，合并不会覆盖本地已有记录，两条路径都按父表到子表顺序写入并在事务内完成。

## Requirements

### Requirement: 恢复前由用户选择覆盖或合并

系统 SHALL 在恢复任何备份前让用户明确选择恢复方式，并说明两种方式的后果。

#### Scenario: 选择覆盖
- **WHEN** 用户选择「覆盖恢复」并确认
- **THEN** 清空本地 14 张业务表后写入备份
- **AND** 提示「已恢复 N 条记录」

#### Scenario: 选择合并
- **WHEN** 用户选择「合并恢复」并确认
- **THEN** 保留本地已有记录，只插入备份中本地不存在的主键
- **AND** 提示「已合并 N 条新记录」，N 为真正新增的行数

#### Scenario: 取消
- **WHEN** 用户在对话框点「取消」
- **THEN** 不修改任何数据，提示已取消

### Requirement: 合并保持本地改动

合并恢复 SHALL NOT 覆盖本地已存在的记录，即使备份中同主键的记录字段不同。

#### Scenario: 本地改过标题
- **WHEN** 本地项目标题已修改，合并恢复同一项目的旧备份
- **THEN** 项目标题保持本地值
- **AND** 备份中本地已删除的其他记录被补回

### Requirement: 合并按父表到子表顺序写入

合并恢复 SHALL 按 `BackupService.tableNames` 顺序写入，父表先于子表，避免外键约束失败。

#### Scenario: 备份含项目与里程碑
- **WHEN** 本地缺项目、备份含该项目及其里程碑
- **THEN** 两者都成功写入，里程碑关联到新项目

### Requirement: GitCode 服务地址可注入

GitCode 备份服务 SHALL 允许注入 API 根地址，默认仍为 `https://gitcode.com/api/v5`，以便自托管与端到端测试。

#### Scenario: 注入地址后请求全部走该地址
- **WHEN** 通过 `AppDependencies.bootstrap(gitcodeApiBase: ...)` 启动应用
- **THEN** 上传、下载、测试连接都请求该地址，而不是官方域名

#### Scenario: 默认地址不变
- **WHEN** 生产入口不传该参数
- **THEN** 仍请求 `https://gitcode.com/api/v5`
