## Context

`StatsPage` 在 `didChangeDependencies` 里加载 `stats.weekly()`；空库时 `WeeklyStats` 全 0，`_StatsBody` 用 `fold<int>(4, ...)` 保证 `maxY > 0`，图表不会除零。周复盘失败走 `_error` 内联文本（不是 SnackBar），因此在空库 + 无 AI 的组合下要断言的是页面内文本。

## Decisions

### 通过「统计」按钮进入，而不是直接推路由

`StatsPage` 由项目页头部 `OutlinedButton.icon('统计')` 进入，空库也在。走真实入口能同时验证按钮在空态可见。

### 用 `StatTile` 限定断言范围

页面里「0」可能出现多次，直接 `find.text('0')` 计数脆弱。用 `find.widgetWithText(StatTile, '本周记录')` 找到卡片，再在卡片内断言 `find.descendant(...)` 的值为 0。

## Risks

- 图表是 `fl_chart`，在测试环境可能异步布局；断言只要求图表存在与页面无错误文本，不对像素做判断。
