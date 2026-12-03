# 设计：AI 配置分享码

## 上下文

AI 配置在 `AiConfig`（14 个字段，含 temperature/maxTokens/timeoutSeconds/supportsTools/supportsStream），API Key 单独存 `SecretStore` 的 `ai_key_<id>`。`SettingsCubit.saveConfig` 只接收 name/providerKey/baseUrl/model/apiKey，导入要保留全部参数，因此分享码路径直接构造 `AiConfig` 调 `_deps.aiConfigs.save(config, apiKey: ...)`，不改 `saveConfig` 的既有签名。

## 决策

### D1 编码：CRC32 + deflate + base64url，前缀 DD1-

JSON 最长约 400 字节，deflate 后通常 200 上下，base64url 约 270–300 字符，手机一屏能放下。`dart:io` 的 `ZLibCodec` 三端可用；不引入 `archive`/`crypto`。CRC32 自写 20 行（多项式 0xEDB88320），覆盖压缩字节，用于发现截断与手误。

### D2 解码做边界校验，防压缩炸弹

码长 ≤ 8KB；解压后 JSON ≤ 16KB；必填字段逐项校验类型与范围；`baseUrl` 只接受 http/https；`providerKey` 不在目录里也允许（自定义供应商）。

### D3 有效期是客户端判断

纯本地应用没有服务端，`expiresAt` 只能与本机时钟比较，无法远程撤回；Windows/Android 用户改系统时间即可绕过。这一点在生成面板与设计文档中明说，不实现「伪强制」。`expiresAt == 0` 表示永久。

### D4 冲突处理

同 `baseUrl + model` 视为同一套服务：默认「新建一份」；选覆盖时沿用现有 id（Key 覆盖写入原 `ai_key_<id>`），名称保留本地名字，避免把分享者的命名强加给接收者。

### D5 Key 只进 SecretStore

解码得到的 Key 只在内存里传给 `AiConfigRepository.save`，不写日志、不进 `AiConfig`、不进备份 JSON（备份本来也不导出 Key）。导入预览只显示后 4 位。

### D6 生成时无 Key 直接拒绝

`readApiKey` 为空则提示「这套配置没有保存 API Key，无法分享」——允许生成不含 Key 的码会与「一键可用」的承诺不符，不做。

## 风险

- 含 Key 的码可被转发，泄露只能靠短有效期与供应商侧轮换兜底；生成面板固定警告。
- 剪贴板在 Android 13+ 会弹系统提示，属预期。
- 自写 CRC32 若实现错误会误报损坏；用已知向量（`123456789` → `0xCBF43926`）做单测。
