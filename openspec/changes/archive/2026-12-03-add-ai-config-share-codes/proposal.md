## Why

AI 供应商配置目前只能在本机手填：供应商、Base URL、模型、参数、API Key 五项，换设备或帮朋友配置一次要重复一遍，容易填错。用户希望把一套配置压成一段可复制的「分享码」，对方粘贴即用，并可用有效期限制分享窗口。

## What Changes

- 新增分享码编解码：`DD1-` 前缀 + CRC32 + deflate + base64url，载荷为 AI 配置 JSON（含 API Key）与签发/到期时间。
- 设置页「AI 供应商」：每个配置卡片增加「分享」，面板可选 1 天 / 7 天 / 30 天 / 永久，显示码、复制按钮与「含 Key 等同交付密钥」警告。
- 「AI 供应商」标题旁与空态增加「导入分享码」：粘贴 → 预览（Key 只显示后 4 位）→ 保存并设为当前；同 Base URL + 模型冲突时询问覆盖或新建。
- 过期、损坏、版本不支持的码直接拒绝并给中文原因，不写入任何数据。
- 编码不是加密，也不新增数据库列；Key 仍只进 `SecretStore`。

## Impact

- 新增：`lib/data/ai/share_code.dart`、`lib/features/settings/share_code_sheet.dart`。
- 修改：`lib/features/settings/settings_cubit.dart`、`settings_page.dart`、`AGENTS.md`。
- 测试：`test/data/ai/share_code_test.dart`、设置 Cubit 单测、`integration_test/share_code_flow_test.dart`。
- 无数据库迁移、无新增依赖。
