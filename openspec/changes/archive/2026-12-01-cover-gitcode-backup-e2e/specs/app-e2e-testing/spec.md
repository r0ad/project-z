# app-e2e-testing 增量

## ADDED Requirements

### Requirement: 端到端覆盖 GitCode 备份与恢复

系统 SHALL 提供一条端到端用例，用可注入的 GitCode API 地址从真实界面走完上传与恢复，并验证失败路径不写远端。

#### Scenario: 上传后删库再从 GitCode 恢复
- **WHEN** 用户在「备份与恢复」页填入仓库、文件路径与 Token 并点「保存配置」「测试连接」「上传备份」
- **THEN** 假 GitCode 服务收到包含当前项目数据的备份，且上传走的是 POST（远端尚无文件）
- **AND** 用户删除本地项目后点「下载并恢复」并选择覆盖恢复，项目重新出现在列表

#### Scenario: 二次上传带 sha 走 PUT
- **WHEN** 远端已有备份文件，用户再次上传
- **THEN** 请求体带上次返回的 `sha`

#### Scenario: Token 无效时上传不写远端
- **WHEN** Token 无效
- **THEN** 页面提示「GitCode Token 无效或已过期」，远端没有新内容
