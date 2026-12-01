# Design

## Context

仓库已有 `AGENTS.md` 作为唯一权威约定，`specs/001-ai-native-rewrite/` 是历史决策记录；机器已安装 OpenSpec 2.1.1 与 Superpowers 技能。本次已执行 `openspec init --tools dsh --language zh-CN`，根目录与 6 个技能就位。约束：不改运行时，不迁移历史文档，不引入 CI 依赖。

## Goals / Non-Goals

**Goals**
- 让「提案 → 批准 → 实施 → 验证 → 归档」成为默认路径，产物能被 CLI 校验。
- 把稳定约束写进 config context，减少每个变更重复交代。
- 明确 OpenSpec 与 Superpowers 的主从关系，避免两套计划文档打架。

**Non-Goals**
- 不强制所有提交都走提案。
- 不迁移或重写 `specs/001-ai-native-rewrite/`。
- 不在本变更里接 CI 门禁，留给后续变更。

## Decisions

### D1 OpenSpec 作为唯一提案源

理由：CLI 提供依赖顺序、校验与归档；手写 proposal 无法校验，也没有状态。替代方案是继续在 `specs/` 手写，放弃，因为缺状态机与归档。

### D2 流程写进 `AGENTS.md`，机器约束写进 config context

`AGENTS.md` 是唯一权威，代理会自动读取；`openspec/config.yaml` 的 `context` 让每个变更自动继承技术栈与测试命令。替代方案是单独 `docs/workflow.md`，放弃，代理不会自动读。

### D3 强制范围按风险判定

以「行为 / 接口 / 数据 / 跨文件结构」为触发条件；单文件、无行为变化的修复豁免，但提交说明必须写明理由。替代方案是按行数阈值，放弃，行数与风险不相关。

### D4 Superpowers 是执行纪律，不产出第二套计划

`brainstorming` 只用于提案前澄清；`writing-plans` 仅在 tasks 需要再拆到小时级时使用；`test-driven-development` 与 `verification-before-completion` 是实施与收尾的必过关卡；`requesting-code-review` 用于提交前自检。OpenSpec 的 proposal / specs / tasks 是唯一计划源。

### D5 context 只放稳定事实

只写技术栈、分层铁律、AI 调用链、测试命令与提交规范，不写进行中的变更状态，避免过期信息误导后续变更。

## Risks / Trade-offs

- [流程变重，小修也被拖慢] → 明确豁免条款并在提交说明留痕；后续可加快速通道。
- [文档与实现漂移] → 归档前必须 validate 并跑测试；`AGENTS.md` 指向源码优先。
- [两套技能重复产出计划] → 在 `AGENTS.md` 写明 OpenSpec 产物为准，`writing-plans` 只在 tasks 粒度不足时使用。

## Migration Plan

1. apply 阶段更新 `AGENTS.md`，补齐 `openspec/config.yaml` 的 context。
2. 不回填历史变更；存量 `specs/` 保持只读参考。
3. 回滚：删除新增的 `AGENTS.md` 章节与 config context 即可，不影响代码与数据。

## Open Questions

- 是否把 `openspec validate` 接入 CI？不影响本变更的 specs 与任务拆分，可后续单独提案。
