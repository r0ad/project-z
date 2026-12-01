# Design

## Context

见 `proposal.md`。当前 `lib/features/knowledge/knowledge_page.dart` 在 `Wrap` 里直接 `for (final tag in state.tags)` 渲染所有 `FilterChip`；`KnowledgeState.tags` 来自 `allTags()`（按名称排序，无计数）。移动端 390 宽下 13 个标签约占 4 行。`KnowledgeCubit.selectTag` / `toggleFavoritesOnly` 已能驱动筛选。

## Goals / Non-Goals

**Goals**
- 首屏筛选区固定一行，标签再多也不撑高页面。
- 选中标签始终可见。
- 展开后能看全、能搜、能清除。

**Non-Goals**
- 不改仓储接口，不加标签使用次数。
- 不改知识卡片上的标签展示（仍取前 3 个）。
- 不引入状态管理新依赖。

## Decisions

### D1 折叠行用「前缀 + 可横向滚动」

结构：`Row`：`全部`、`收藏`、选中标签（若有）、前 N-1 个未选标签、`更多 +M`。整行放进 `SingleChildScrollView(horizontal)`，高度固定 40。替代方案是 `Wrap` + `maxLines`，放弃，`Wrap` 没有 maxLines，靠裁剪会切字。

N 按断点：`<380 → 3`、`<600 → 4`、`<900 → 6`、否则 `8`。替代方案是 TextPainter 逐 chip 测量，放弃，收益小、测试脆。

### D2 选中标签优先

先算 `others = tags.where(id != selected)`；可见列表 = 选中标签（若有）+ `others.take(visibleSlots)`；`M = tags.length - 可见标签数`。这样无论选中第几个，都在折叠行最前面可见。替代方案是替换最后一个，放弃，顺序会跳。

### D3 完整面板按宽度选形态

`<700` 用 `showModalBottomSheet(isScrollControlled: true)`，内含搜索框、`Wrap` 的 `FilterChip` 与「清除筛选」；`>=700` 用 `showDialog`（宽 520）。两者共用 `TagPickerPanel`，回传选中的 tagId（`null` 表示清除）。选择后立即 `selectTag` 并关闭。替代方案是统一 bottom sheet，放弃，桌面端不自然。

### D4 抽出纯展示组件

新增 `lib/features/knowledge/widgets/tag_filter_bar.dart`：入参 `tags`、`selectedTagId`、`favoritesOnly`、`onSelectTag`、`onToggleFavorites`、`onClear`；内部只负责布局与「更多」入口。页面只做接线。这样 Widget 测试不需要 Cubit 或数据库。

### D5 无标签与边界

`tags.isEmpty` 时只渲染 `全部`、`收藏`；`M <= 0` 时不渲染「更多」。选中标签被删除时，`selectedTagId` 不在 `tags` 里则按未选中处理，高亮落在「全部」。

## Risks / Trade-offs

- [大字号或长标签导致一行放不下第 N 个] → 横向滚动兜底，N 按断点保守取值。
- [底部弹层在小屏被键盘遮挡] → `isScrollControlled` 加 `viewInsets` padding。
- [桌面端弹窗与移动端交互不一致] → 共用同一个选择回调与搜索逻辑，仅容器不同。

## Migration Plan

1. 先抽 `TagFilterBar` 并保持现有全量展示，补 Widget 测试。
2. 再接折叠与面板，替换页面里的 `Wrap`。
3. 回滚：恢复页面内 `Wrap` 即可；无数据迁移。

## Open Questions

- 是否需要按使用频次排序标签？当前无计数，且不影响本变更行为，可后续单独提案。
