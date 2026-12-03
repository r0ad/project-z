# 提案：支持不含 API Key 的分享码（DD2-）

## Why

现在的分享码（`DD1-`）必须包含 API Key，否则导入后仍要手填，失去「一键配置」的意义。但这意味着分享者把密钥交给对方：对方可以用分享者的额度，分享者也只能去供应商后台撤销。很多场景（同事之间转一套模型参数、公开推荐某个中转站配置）只需要参数，不需要交出 Key。

## What Changes

- 新增第二代分享码 `DD2-`：与 `DD1-` 同样的压缩 + CRC32 + base64url 编码，但**不含 `apiKey` 字段**。
- 生成面板增加「包含 API Key（一键可用）」/「不包含 API Key（更安全）」两个选项，默认仍是包含（保持现状）。
- 解码同时接受 `DD1-` 与 `DD2-`；预览里明确标出是否带 Key，以及「导入后需要自己填写」。
- 导入不含 Key 的码：创建配置但**不设为当前使用**，弹出编辑表单让用户填 Key；填完并保存后才设为当前。
- 不含 Key 的码导入时不做「覆盖本机配置」——覆盖会把本机已有的 Key 一起替换成空，改为只允许「新建一份」。

## Impact

- 能力：`ai-config-sharing`（新增 3 条要求，不改旧要求）。
- 代码：`lib/data/ai/share_code.dart`（payload 可空 Key、前缀分支）、`lib/features/settings/share_code_dialogs.dart`（生成选项与导入后填 Key）、`settings_cubit.dart`（导入结果区分是否带 Key）。
- 测试：编码单测、Cubit 单测、对话框 widget 测试、分享码端到端新增 keyless 分支。
- 不新增数据库列、不引入依赖；`DD1-` 行为保持不变。
