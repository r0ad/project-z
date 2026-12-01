# development-workflow Specification

## Purpose

规定仓库内从想法到归档的变更流程，让每次非琐碎改动都有可评审的提案、可验证的验收条件和可追溯的归档记录。

## Requirements

### Requirement: 非琐碎改动必须先有已批准的提案

涉及行为、接口、数据或跨文件结构的改动 SHALL 先通过 OpenSpec 提案并取得用户批准；批准前 MUST NOT 修改实现代码。单文件、无行为变化的修复 MAY 跳过提案，但提交说明 MUST 写明跳过理由。

#### Scenario: 未批准就动实现

- **WHEN** 开发者要新增或改变用户可见行为，且尚无已批准的提案
- **THEN** 实施被拒绝，并提示先运行 `openspec propose`

#### Scenario: 小修跳过提案

- **WHEN** 改动只涉及单个文件且不改变外部行为
- **THEN** 允许直接提交，提交说明包含跳过提案的理由

### Requirement: 提案产物必须完整且可校验

每个变更 SHALL 包含 `proposal.md`、至少一个 `specs/<capability>/spec.md` 与 `tasks.md`；存在技术取舍时 SHALL 包含 `design.md`。产物使用中文，结构标题与 SHALL/MUST 保留英文，且 `openspec validate` MUST 通过。

#### Scenario: 产物缺失

- **WHEN** 提案缺少 specs 或 tasks
- **THEN** `openspec validate` 失败，变更不得进入实施

#### Scenario: 产物齐全

- **WHEN** proposal、specs、tasks 均已写入且格式正确
- **THEN** `openspec validate` 通过，状态显示可进入实施

### Requirement: 实施遵循测试先行与完成前验证

实施 SHALL 按 `tasks.md` 顺序推进；行为改动 MUST 先写失败测试再实现。声称完成前 MUST 运行 `flutter analyze` 与相关 `flutter test`，并在任务或提交说明中记录结果。

#### Scenario: 行为改动缺少测试

- **WHEN** 某项任务改变了行为但没有新增或更新测试
- **THEN** 该任务不得标记为完成

#### Scenario: 验证失败

- **WHEN** `flutter analyze` 或相关测试失败
- **THEN** 任务保持未完成，并记录失败命令与关键输出

### Requirement: 变更完成必须归档

全部任务完成且验证通过后 SHALL 运行 `openspec archive`，把 delta 合并进主 specs，并在归档说明中记录验证结果。

#### Scenario: 仍有未完成任务

- **WHEN** 变更仍有未完成或未验证的任务
- **THEN** 归档被拒绝

#### Scenario: 完成并归档

- **WHEN** 全部任务完成且验证通过
- **THEN** 归档成功，`openspec/specs/` 出现该能力的最新规格
