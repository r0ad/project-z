# app-e2e-testing 增量

## ADDED Requirements

### Requirement: 端到端覆盖备份上传与恢复链路

系统 SHALL 提供一条端到端用例，从真实界面走完 WebDAV 备份的上传与恢复，并验证恢复后的数据与界面状态。

#### Scenario: 上传备份
- **WHEN** 用户在「备份与恢复」页填入可用 WebDAV 地址、用户名、密码并点「保存配置」「上传备份」
- **THEN** 服务端收到一份完整 JSON 备份，且包含当前所有项目数据
- **AND** 页面提示「已上传到 WebDAV」

#### Scenario: 数据被删后从 WebDAV 恢复
- **WHEN** 用户删除本地项目后点「下载并恢复」并确认
- **THEN** 页面提示「已从 WebDAV 恢复 N 条记录」
- **AND** 被删项目重新出现在项目列表

#### Scenario: WebDAV 认证失败可读
- **WHEN** 用户名或密码错误
- **THEN** 页面提示「WebDAV 认证失败，请检查用户名和密码」，且不做任何数据替换
