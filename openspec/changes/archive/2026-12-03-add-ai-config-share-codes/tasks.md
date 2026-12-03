# 任务

## 1. 编码器

- [x] 1.1 新增 `test/data/ai/share_code_test.dart`：往返、CRC 已知向量、篡改、未知版本、过期边界、超长输入（先失败）
- [x] 1.2 实现 `lib/data/ai/share_code.dart`：`ShareCodePayload`、`ShareTtl`、`ShareCodeException`、`encodeShareCode`、`decodeShareCode`、`ShareCodeError`，单测通过
- [x] 1.3 验证压缩效果：同配置编码长度 < 400 字符，写进测试断言

## 2. 设置 Cubit

- [x] 2.1 `SettingsCubit.createShareCode(configId, ttl)`：读 Key、无 Key 报错、返回码（单测）
- [x] 2.2 `SettingsCubit.importShareCode(text, {overwrite})`：解析、检查冲突、写配置与 Key、设为当前、刷新列表（单测覆盖覆盖/新建/过期）
- [x] 2.3 `flutter test test/features/settings` 通过

## 3. 界面

- [x] 3.1 配置卡片加「分享」按钮 → 生成面板（有效期 chips、码、复制、警告）
- [x] 3.2 标题旁与空态加「导入」→ 粘贴、解析预览、冲突询问、保存
- [x] 3.3 解析失败/过期/无 Key 的中文提示；Key 只显示后 4 位
- [x] 3.4 Widget 测试覆盖生成面板与导入面板的关键分支

## 4. 端到端与文档

- [x] 4.1 `integration_test/share_code_flow_test.dart`：生成 → 复制 → 清空配置 → 导入 → 设为当前 → 假 SSE 对话可用
- [x] 4.2 `flutter analyze`、`flutter test`、`flutter test integration_test -d windows --concurrency=1` 全过
- [x] 4.3 `AGENTS.md` §6.2 补分享码约定（编码格式、不是加密、有效期语义）
- [x] 4.4 `openspec validate add-ai-config-share-codes --strict` 通过
