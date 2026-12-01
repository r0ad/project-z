## 1. 平台可运行

- [x] 1.1 夹具按平台选择可写目录（桌面 `build/e2e`、移动端应用临时目录）。验证：Android 模拟器跑 `app_flow_test.dart` 不再报只读文件系统。
- [x] 1.2 保存/进入类点击先 `ensureVisible`，保存后断言数据落库。验证：Android 与桌面两条命令均通过。
- [x] 1.3 `AGENTS.md` 记录 Android 模拟器命令。验证：文档含 `emulator-5554` 命令。

## 2. 收尾

- [x] 2.1 桌面与 Android 各跑一遍 `integration_test` 并记录输出。
- [x] 2.2 提交并归档变更。
