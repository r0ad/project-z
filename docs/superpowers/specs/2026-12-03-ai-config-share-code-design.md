# AI 模型配置分享码 · 设计

日期：2026-12-03
状态：待批准

## 1. 目标

让用户把一套 AI 模型配置（供应商、Base URL、模型、参数、API Key）打包成一段文本「分享码」，对方粘贴后一键写入本机配置并直接可用；分享码可设有效期，默认 7 天；编码经过压缩，尽量短。

## 2. 非目标

- 不做二维码（用户选择纯文本码）。
- 不做服务端、不做远程撤回：应用是纯本地单用户，过期只能由客户端按本机时钟判断，改系统时间可以绕过。
- 不做加密：压缩与 base64 不是加密。码里带 Key 就等于把密钥原文交给对方；拿到码的人可以解出来长期使用，直到你在供应商侧轮换 Key。生成面板必须把这句话显式展示。
- 不新增数据库列，不改 Drift schema。

## 3. 约束

- Flutter 3.50 / Dart 3.14，目标平台 Windows / Android / iOS，无 Web。
- 不引入新依赖：压缩用 `dart:io` 的 `ZLibCodec`，校验用自写 CRC32。
- 复用现有 `AiConfig` 与 `SecretStore`：Key 仍只存 `ai_key_<configId>`，不进数据库。
- 分层：分享码编解码放 `lib/data/ai/share_code.dart`（纯 Dart，可单测）；UI 在 `lib/features/settings/`。

## 4. 编码格式

```
DD1-<base64url(crc32(4B, big-endian) || deflate(utf8(json)))>
```

- `DD1-` 为版本前缀；大小写敏感，导入时允许两侧空白与换行。
- base64url（`-`/`_`，去掉 `=`），复制粘贴不会被转义。
- CRC32 覆盖压缩后的字节；校验失败报「分享码不完整或已损坏」。
- JSON 载荷：

```json
{
  "v": 1,
  "name": "DeepSeek 共享",
  "providerKey": "deepseek",
  "baseUrl": "https://api.deepseek.com/v1",
  "model": "deepseek-chat",
  "temperature": 0.7,
  "maxTokens": 4096,
  "timeoutSeconds": 90,
  "supportsTools": true,
  "supportsStream": true,
  "apiKey": "sk-...",
  "issuedAt": 1764740000000,
  "expiresAt": 1765344800000
}
```

- `expiresAt` 为 0 表示永久；否则是 UTC 毫秒。导入时 `now > expiresAt` 直接拒绝。
- 解码严格校验：版本、必填字段、字段类型、URL scheme（http/https）、长度上限（码长 ≤ 8KB，解压后 JSON ≤ 16KB，防压缩炸弹）。

## 5. 交互

### 生成

设置 → AI 供应商 → 配置卡片新增「分享」按钮 → 底部面板（桌面为对话框）：

- 有效期选择：1 天 / 7 天（默认）/ 30 天 / 永久。
- 「生成分享码」后显示等宽、可滚动、可全选的码，附「复制」按钮与复制成功提示。
- 固定警告：「这段码包含 API Key，等同于把密钥交给对方；请只分享给信任的人，并在不需要时到供应商后台轮换密钥。」
- 读取 Key 失败（未配置）时提示「这套配置没有保存 API Key，无法分享」。

### 导入

「AI 供应商」标题旁新增「导入」；空态新增「导入分享码」。

- 粘贴框（多行）→「解析」→ 预览卡：名称、供应商、模型、Base URL、有效期（剩余天数或「永久」）、Key 仅显示后 4 位。
- 冲突处理：若已存在同 `baseUrl + model` 的配置，询问「覆盖现有配置（沿用其 id 与本地名称）/ 新建一份」；默认新建。
- 「保存并设为当前」→ 写入 `AiConfig` 与 SecretStore，刷新列表并提示「已导入，可以直接对话」。
- 失败分支给中文原因：格式不对、版本不支持、已过期（附到期日）、数据损坏、缺少字段。

## 6. 代码改动

| 文件 | 改动 |
|---|---|
| `lib/data/ai/share_code.dart` | 新增：`ShareCodePayload`、`encodeShareCode`、`decodeShareCode`、CRC32、过期判断、错误类型 |
| `lib/features/settings/settings_cubit.dart` | 新增 `createShareCode(configId, ttl)`、`importShareCode(text, {overwrite})`；`saveConfig` 不动 |
| `lib/features/settings/settings_page.dart` | 配置卡片加「分享」；标题旁与空态加「导入」；新增两个弹层 |
| `lib/features/settings/share_code_sheet.dart` | 新增：生成面板与导入面板（纯展示 + 回调） |
| `test/data/ai/share_code_test.dart` | 新增：往返、压缩率、过期、CRC 损坏、未知版本、字段缺失、超长 |
| `test/features/settings/settings_cubit_test.dart` | 新增：导入写入配置与 Key、覆盖分支、过期不落库 |
| `integration_test/share_code_flow_test.dart` | 新增：生成 → 复制（读剪贴板）→ 导入 → 对话可用（假 SSE） |
| `AGENTS.md` §6.2 | 补分享码约定（含「不是加密」与有效期语义） |

## 7. 测试计划

- 单测：编解码往返、压缩后长度、`expiresAt` 边界（等于当前时间视为过期）、CRC 篡改、版本前缀、截断。
- Widget：生成面板选择有效期后码出现；导入面板解析失败给原因；Key 打码。
- E2E：真实设置页生成 → 读取剪贴板 → 清空配置 → 导入 → 「使用中」→ 发消息得到假 SSE 回复。
- 回归：`flutter test`、`flutter analyze`、`flutter test integration_test -d windows --concurrency=1`、Android 模拟器跑该用例。

## 8. 风险

- 用户把含 Key 的码发到公开群 → 只能靠警告与短有效期降低损失；文档明确建议轮换。
- 有效期依赖本机时钟 → 明确写在面板说明里，不承诺强制失效。
- 剪贴板在 Android 13+ 有系统提示，属预期。

## 9. 开放问题

- 无。若批准，直接进入 OpenSpec 变更与实现。
