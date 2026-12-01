# 任务

## 1. 用例实现

- [x] 1.1 新建 `integration_test/milestone_flow_test.dart`，复用 `E2eHarness` 与建项目辅助；验证：`flutter analyze integration_test/milestone_flow_test.dart` 无问题。
- [x] 1.2 用例「勾选里程碑更新完成数与百分比」：添加两条里程碑、勾选一条，断言「1/2 已完成」、50% 与仓储进度 50；验证：桌面运行该用例通过。
- [x] 1.3 用例「全部完成自动完成项目」：勾选第二条，断言 100%、已完成为已完成、仓储 status=completed；验证：桌面运行该用例通过。
- [x] 1.4 用例「取消勾选回到进行中」：取消勾选，断言 50%、进行中、仓储 status=active；验证：桌面运行该用例通过。
- [x] 1.5 用例「暂停与恢复项目」：菜单标记已暂停，断言详情 Pill、列表「已暂停」可见、「进行中」不可见、仓储 paused；再恢复为进行中；验证：桌面运行该用例通过。
- [x] 1.6 用例「删除里程碑重算进度」：删除一条已完成里程碑，断言完成数与百分比回到 0/1、0%；验证：桌面运行该用例通过。

## 2. 跨平台与文档

- [x] 2.1 在 Android 模拟器运行 `flutter test integration_test/milestone_flow_test.dart -d emulator-5554`；验证：全部用例通过。
- [x] 2.2 `AGENTS.md` §7 增加里程碑用例命令；验证：命令与实际文件路径一致。
- [x] 2.3 全量回归：`flutter test`、`flutter test integration_test -d windows`、`flutter analyze`；验证：单元测试无新增失败，analyze 只剩既有 `tool/*` info。

## 3. 规格与归档

- [x] 3.1 `openspec validate cover-milestone-progress-e2e --strict`；验证：输出 valid。
- [x] 3.2 归档并把「里程碑进度与项目状态」要求同步进 `openspec/specs/app-e2e-testing/spec.md`；验证：`openspec validate app-e2e-testing --type spec --strict` 为 valid。
