# ai-config-sharing Specification

## Purpose

让用户用一段可复制的文本在设备之间转移整套 AI 供应商配置：生成时选择有效期，导入后一键设为当前使用；分享码经过压缩编码，包含 API Key，过期或损坏时拒绝导入且不落库。

## Requirements

### Requirement: 分享码编码格式

系统 SHALL 把一套 AI 配置编码为以 `DD1-` 开头的单行文本：`DD1-<base64url(CRC32 || deflate(JSON))>`，其中 CRC32 为 4 字节大端，base64url 去掉 `=`；JSON MUST 包含版本、名称、供应商、Base URL、模型、采样参数、API Key、签发时间与到期时间。

#### Scenario: 编码后可无损还原

- **WHEN** 用户对一套完整配置生成分享码，再把它导入
- **THEN** 供应商、Base URL、模型、temperature、maxTokens、timeoutSeconds、supportsTools、supportsStream、API Key 与本机原配置一致

#### Scenario: 码被改动一个字

- **WHEN** 导入的码与生成时相比有一个字符不同
- **THEN** 解码因 CRC32 不匹配而失败，界面提示「分享码不完整或已损坏」，且不写入任何配置

#### Scenario: 版本前缀不认识

- **WHEN** 导入的码以 `DD2-` 开头
- **THEN** 界面提示当前版本不支持该分享码，且不写入任何配置

### Requirement: 分享码有效期

生成分享码时用户 SHALL 能在 1 天、7 天、30 天、永久之间选择，默认 7 天；导入时系统 MUST 用本机当前时间与码内到期时间比较，已过期则拒绝导入并显示到期日。

#### Scenario: 默认七天

- **WHEN** 用户打开分享面板但不改有效期直接生成
- **THEN** 码内到期时间为签发后 7 天

#### Scenario: 已过期

- **WHEN** 导入的码 `expiresAt` 早于当前时间
- **THEN** 界面提示分享码已于某日过期，且不创建配置

#### Scenario: 永久有效

- **WHEN** 用户选择「永久」生成并导入
- **THEN** 导入成功，预览显示「永久有效」

### Requirement: 生成分享码的入口与警告

每个 AI 配置卡片 SHALL 提供「分享」入口；生成面板 MUST 显示有效期选择、生成的码、复制按钮，并明确提示该码包含 API Key、等同于把密钥交给对方。配置没有保存 API Key 时 MUST 拒绝生成并说明原因。

#### Scenario: 配置没有 Key

- **WHEN** 用户对一个未保存 API Key 的配置点「分享」
- **THEN** 面板提示「这套配置没有保存 API Key，无法分享」，且不生成码

#### Scenario: 复制成功

- **WHEN** 用户点「复制」
- **THEN** 码进入系统剪贴板并提示「已复制」

### Requirement: 导入分享码

系统 SHALL 在「AI 供应商」区域提供「导入」，空态也 MUST 提供入口；导入流程为粘贴、解析预览（名称、供应商、模型、Base URL、有效期、Key 后 4 位）、保存并设为当前。解析失败、字段缺失或超长 MUST 给中文原因且不落库。

#### Scenario: 导入后可直接对话

- **WHEN** 用户粘贴有效分享码并点「保存并设为当前」
- **THEN** 配置出现在列表且标记「使用中」，API Key 写入安全存储，随后发起对话能成功请求到该 Base URL

#### Scenario: 与现有配置重复

- **WHEN** 本机已有相同 Base URL 与模型的配置，用户导入另一份
- **THEN** 界面询问「覆盖现有配置」或「新建一份」，选择覆盖时沿用原配置 id 并更新其余字段

#### Scenario: 不是分享码

- **WHEN** 用户粘贴任意普通文本
- **THEN** 提示「这不是有效的分享码」，且不写入任何配置
