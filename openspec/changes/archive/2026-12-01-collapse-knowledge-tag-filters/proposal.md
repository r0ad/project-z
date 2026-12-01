# Proposal

## Why

知识库标签用 `Wrap` 全量平铺：标签到十几个就占三四行，手机首屏被筛选区吃掉，列表被往下挤；被选中的标签还可能被挤出视线。

## What Changes

- 标签筛选区默认折叠为一行：`全部` / `收藏` + 前 N 个标签 + `更多 +M`。
- N 按可用宽度计算（3–8），当前选中标签始终固定在折叠行内可见。
- `更多` 打开完整标签面板：移动端底部弹层、宽屏对话框；面板展示全部标签，支持搜索、清除筛选，点选后立即生效并关闭。
- 折叠行在极窄宽度下可横向滚动，不换行、不增高。
- 标签数不超过可展示数量时不出现 `更多`；无标签时只显示 `全部` / `收藏`。
- 现有筛选、搜索、空状态逻辑不变。
- 抽出可复用组件并补 Widget 测试（折叠、展开、选中可见、清除）。

## Capabilities

### New Capabilities

- `knowledge-tag-filtering`: 知识库标签筛选的折叠、展开、选中保持与可访问性行为。

### Modified Capabilities

（无）

## Impact

- `lib/features/knowledge/knowledge_page.dart`
- 新增 `lib/features/knowledge/widgets/tag_filter_bar.dart`（或同等组件）
- `test/features/knowledge/`（新增 Widget 测试）
- `KnowledgeCubit` 的筛选状态与仓储接口不变。
