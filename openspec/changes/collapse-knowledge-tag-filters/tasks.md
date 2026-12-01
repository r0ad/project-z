# Tasks

## 1. 组件抽取与基线测试

- [x] 1.1 新建 `lib/features/knowledge/widgets/tag_filter_bar.dart`，先按现有全量 `Wrap` 渲染，入参为 tags、selectedTagId、favoritesOnly 与三个回调；校验：`knowledge_page.dart` 改用它后 `flutter test test/features/knowledge` 通过。
- [x] 1.2 新增 `test/features/knowledge/tag_filter_bar_test.dart`：13 个标签、390 宽，断言筛选区只占一行且出现「更多 +9」；校验：测试通过（此时可先标记 skip，2.1 后转正）。

## 2. 折叠与选中

- [x] 2.1 按断点计算 N（`<380:3`、`<600:4`、`<900:6`、否则 8），折叠行改为横向 `SingleChildScrollView` + `Row`；校验：390 宽用例显示 全部/收藏 + 4 个标签 + 更多。
- [x] 2.2 选中标签优先：选中第 12 个时该 chip 固定显示且高亮，M 相应减少；校验：widget 测试断言选中 chip 存在且 `selected=true`。
- [x] 2.3 标签数不超过可展示数时不显示「更多」；无标签时只显示 全部/收藏；校验：两个边界用例通过。
- [x] 2.4 320 宽下折叠行高度不增加且可横向滚动；校验：测试断言存在横向 `SingleChildScrollView`，Row 高度不超过 48。

## 3. 完整标签面板

- [x] 3.1 实现 `TagPickerPanel`（搜索框 + `Wrap` 的 `FilterChip` + 清除筛选），窄屏 bottom sheet、宽屏 dialog；校验：点「更多」后面板出现并列出 13 个标签。
- [x] 3.2 面板内搜索过滤、点选后回调并关闭、清除后回到「全部」；校验：三个交互用例通过。
- [x] 3.3 「更多」按钮加 `Semantics(label: '更多标签，还有 M 个')`；校验：`find.bySemanticsLabel` 命中。

## 4. 页面接线与回归

- [x] 4.1 `knowledge_page.dart` 接入 `TagFilterBar` 并删除旧 `Wrap`；校验：`flutter analyze` 无 error。
- [x] 4.2 现有标签筛选、搜索、空状态不回归；校验：`flutter test test/features/knowledge` 全绿。
- [x] 4.3 390 宽下确认首屏筛选区为一行；校验：widget 测试高度断言或真机截图。
- [x] 4.4 更新 `AGENTS.md` §5 的知识库说明，记录折叠与「更多」入口；校验：该节出现「折叠」与「更多」。

## Workflow follow-up

- 用户批准后运行 `openspec archive collapse-knowledge-tag-filters`。
- 归档后确认 `openspec/specs/knowledge-tag-filtering/spec.md` 已生成。
