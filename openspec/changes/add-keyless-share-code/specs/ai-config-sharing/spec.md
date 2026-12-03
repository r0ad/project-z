# ai-config-sharing 增量

## ADDED Requirements

### Requirement: 分享码可以不含 API Key

系统 SHALL 支持生成不含 API Key 的第二代分享码，前缀为 `DD2-`；其载荷 MUST NOT 包含 `apiKey` 字段，其余字段与 `DD1-` 一致。

#### Scenario: 生成不含 Key 的分享码

- **WHEN** 用户在分享面板选择「不包含 API Key」并生成
- **THEN** 得到的码以 `DD2-` 开头，解码后没有 `apiKey` 字段
- **AND** 面板提示「对方导入后需要自己填写 API Key」

#### Scenario: 解码同时接受两代格式

- **WHEN** 用户导入以 `DD1-` 或 `DD2-` 开头的码
- **THEN** 两者都能解析；未知前缀仍报「不支持这个版本」

### Requirement: 不含 Key 的分享码导入后要求填写 API Key

系统 SHALL 在导入不含 Key 的分享码时创建配置但不设为当前使用，并引导用户填写 API Key；用户保存 Key 后才把该配置设为当前使用。

#### Scenario: 导入后填 Key

- **WHEN** 用户导入一个 `DD2-` 码并确认
- **THEN** 配置出现在列表中，状态为未启用（不是「使用中」）
- **AND** 界面打开编辑表单要求填写 API Key
- **AND** 保存 Key 后该配置被设为当前使用

#### Scenario: 关闭表单不启用

- **WHEN** 用户在填写 Key 的表单里取消
- **THEN** 配置保留但不设为当前，聊天继续使用原有配置

### Requirement: 不含 Key 的分享码不覆盖本机配置

系统 SHALL 对不含 Key 的分享码禁用「覆盖」选项，只允许新建，避免把本机已保存的 API Key 清空。

#### Scenario: 与本机配置冲突

- **WHEN** 导入的不含 Key 的码与本机配置同 Base URL 且同模型
- **THEN** 界面只提供「新建一份」，不提供「覆盖」
