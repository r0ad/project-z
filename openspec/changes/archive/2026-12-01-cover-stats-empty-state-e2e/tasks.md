## 1. 用例

- [x] 1.1 新建 `integration_test/stats_empty_flow_test.dart`：空库进入统计页，断言四个 `StatTile` 为 0、图表与周复盘区块存在、无「统计读取失败」
- [x] 1.2 空库点「生成复盘」（未配置 AI）→ 内联提示、`insights.listWeekly()` 为空、页面不崩

## 2. 验证与归档

- [x] 2.1 `flutter test integration_test/stats_empty_flow_test.dart -d windows` 与 `-d emulator-5554` 通过
- [x] 2.2 全量 `flutter test integration_test -d windows`、`flutter test`、`flutter analyze` 通过
- [x] 2.3 `openspec validate cover-stats-empty-state-e2e --strict`，归档并提交
