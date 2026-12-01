# Tasks

## 1. 固化流程约定

- [x] 1.1 在 `AGENTS.md` 新增「开发流程」章节，写清「提案 → 用户批准 → 实施 → 验证 → 归档」五个阶段；校验：`grep -n "开发流程" AGENTS.md` 命中且章节含五个阶段名。
- [x] 1.2 在同一章节写明小修豁免条件（单文件、无行为变化）与提交说明要求；校验：章节同时出现「单文件」「无行为变化」与「提交说明」。
- [x] 1.3 写明 OpenSpec 与 Superpowers 的主从关系及技能使用点；校验：章节出现 `brainstorming`、`writing-plans`、`test-driven-development`、`verification-before-completion`、`requesting-code-review` 五个名称。
- [x] 1.4 更新 `openspec/config.yaml` 的 `context`，加入技术栈、分层铁律、AI 调用链、测试命令、提交规范；校验：`openspec validate --change adopt-openspec-superpowers-workflow` 通过，且 context 覆盖这五类内容。

## 2. 提交前检查清单

- [x] 2.1 在 `AGENTS.md` 增加提交前清单：`openspec validate`、`flutter analyze`、相关 `flutter test`、归档；校验：清单四项齐全且与现有命令一致。
- [x] 2.2 用本变更自检产物完整性；校验：`openspec status --change adopt-openspec-superpowers-workflow --json` 显示四个产物均为 done。

## 3. 集成验证

- [x] 3.1 运行 `openspec validate --change adopt-openspec-superpowers-workflow --strict`；校验：无 error（warning 记录在任务备注）。
- [x] 3.2 运行 `openspec list` 确认三个变更仍可见且本变更未误归档；校验：输出含三个变更名，本变更状态为 in-progress。

## Workflow follow-up

- 用户批准后运行 `openspec archive adopt-openspec-superpowers-workflow`。
- 归档后确认 `openspec/specs/development-workflow/spec.md` 已生成。
