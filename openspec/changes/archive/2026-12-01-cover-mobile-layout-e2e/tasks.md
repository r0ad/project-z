# 任务

## 1. 用例

- [x] 1.1 新增 `integration_test/mobile_layout_test.dart`，390×844 视口完成引导、底部导航与建项目；验证：`flutter test integration_test/mobile_layout_test.dart -d windows`。
- [x] 1.2 覆盖标签折叠「更多 +6」、更多面板搜索与选中；验证：同一命令，断言选中标签回到折叠行。
- [x] 1.3 每个阶段后断言 `tester.takeException()` 为空，捕获布局溢出；验证：用例内断言。

## 2. 文档与验证

- [x] 2.1 `AGENTS.md` §7 注明窄屏用例的运行命令；验证：阅读确认。
- [x] 2.2 跑 `flutter analyze`、`flutter test`、`flutter test integration_test -d windows`；验证：三条命令输出。
