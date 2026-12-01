# Proposal

## Why

仓库目前没有强制的提案、评审、归档轨道：AI 功能改动直接落到代码，跨会话后只能靠 git 历史回溯；`openspec` 与 Superpowers 技能已在机器上可用，但仓库没有把它们写成约定。接下来要动聊天工具调用主链路，先把流程固定下来，避免同类改动再次失控。

## What Changes

- 在仓库根建立并固定 OpenSpec 根目录（`openspec/config.yaml`、`openspec/specs/`、`openspec/changes/`），作为唯一提案与规格来源。
- 在 `AGENTS.md` 增加「开发流程」章节：非琐碎改动必须 `openspec propose` → 用户批准 → `openspec apply`（TDD）→ 验证 → `openspec archive`；单文件、无行为变化的小修可跳过，但要在提交说明里写明理由。
- 明确 Superpowers 技能使用点：`brainstorming`（需求澄清）、`writing-plans`（多步实施计划）、`test-driven-development`、`verification-before-completion`、`requesting-code-review`。
- 把仓库关键约束写进 `openspec/config.yaml` 的 `context`（Flutter/Dart 技术栈、分层铁律、AI 调用链、测试命令、提交规范），让每个变更自动继承。
- 约定变更产物规则：`proposal.md` / `specs/<capability>/spec.md` / `design.md`（有技术取舍时）/ `tasks.md`；产物中文，结构标题与 SHALL/MUST 保留英文。
- **不** 迁移 `specs/001-ai-native-rewrite/` 历史文档，也不改运行时行为。

## Capabilities

### New Capabilities

- `development-workflow`: 仓库级变更流程，规定何时必须提案、产物形态、批准与归档门槛、Superpowers 技能使用点。

### Modified Capabilities

（无）

## Impact

- 文档与配置：`AGENTS.md`、`openspec/config.yaml`、`openspec/specs/`、`.agents/skills/`。
- 不影响 `lib/`、数据库、依赖与构建产物。
