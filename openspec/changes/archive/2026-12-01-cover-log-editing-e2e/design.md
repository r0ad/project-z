## Context

日志编辑走 `/projects/:id/logs/:logId` → `LogEditorPage`。页面在 `initState` 的 post-frame 调 `LogEditorCubit.load()`，拿到 `state.log` 后由 `BlocConsumer` 的 listener 调 `_hydrate` 灌入四个控制器，`_initialized` 保证只灌一次。保存后 `context.go('/projects/<id>')` 重建详情页并重新 `load()`。

## Decisions

### D1：用仓储预置日志，不重复走新建路径

新建日志的「AI 整理成三栏」已由 `ai_writeback_flow_test.dart` 覆盖。这里只关心编辑，直接用 `LogDraft` 写一条日志再进详情，用例更短、失败点更清晰。

### D2：先等灌值完成再输入

`_hydrate` 发生在异步 `load()` 之后的下一帧。直接 `enterText` 会被随后的灌值覆盖。用例先 `pumpUntil(find.text('编辑记录'))`，再断言三栏里已有原值，之后才输入。

### D3：保存按钮用 AppBar 的「保存」，不用页面底部「保存记录」

两者都调 `_save`。AppBar 的按钮始终在视口内，不依赖滚动位置，用例更稳；底部按钮在窄屏可能被键盘顶出视口。

### D4：里程碑用下拉框切换，断言仓储值

下拉框是 `DropdownButtonFormField<String?>`，选项文案就是里程碑标题。用例点开下拉、点标题文本，保存后读 `deps.logs.listByProject` 校验 `milestoneId`，避免只看 UI 文案。
