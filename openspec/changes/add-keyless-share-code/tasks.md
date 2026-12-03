# 任务

## 1. 载荷与编解码

- [ ] 1.1 `ShareCodePayload.apiKey` 改为可空，`encodeShareCode` 按是否有 Key 输出 `DD1-`/`DD2-`；验证：单测覆盖两种前缀与「DD1 缺 Key 视为损坏」。
- [ ] 1.2 解码接受两种前缀，其余校验不变；验证：`flutter test test/data/ai/share_code_test.dart`。

## 2. Cubit 与界面

- [ ] 2.1 `createShareCode` 增加 `withKey` 参数；无 Key 的配置不允许选「包含 Key」；验证：Cubit 单测。
- [ ] 2.2 分享面板增加两个选项与对应提示；验证：widget 测试断言警告文案随选项变化。
- [ ] 2.3 导入预览标注是否带 Key；`DD2-` 冲突只给「新建一份」；导入后不设为当前并打开编辑表单，保存 Key 后设为当前；验证：widget 测试 + `flutter test`。

## 3. 端到端

- [ ] 3.1 分享码端到端新增 keyless 分支：生成 DD2 → 删除配置 → 导入 → 断言未启用、填写 Key → 设为当前并发消息；验证：`flutter test integration_test/share_code_flow_test.dart -d windows`。
- [ ] 3.2 跑全量 `flutter test`、`flutter analyze`、`flutter test integration_test -d windows --concurrency=1`；更新 AGENTS §6.2 与 §7 命令注释；验证：输出贴进归档说明。
