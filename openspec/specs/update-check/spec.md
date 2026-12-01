# update-check Specification

## Purpose

约束「检查更新」在清单不可用时给出可行动的中文提示，而不是把网络层或解析层的原始错误直接暴露给用户；清单来源仍由 `settings.update_manifest_url` 决定，默认走 Release 静态清单。

## Requirements

### Requirement: 更新清单不可用时给出可行动提示

检查更新 MUST 在清单地址返回 404 时提示「更新地址不存在」，不得落到 JSON 解析失败或网络错误的模糊文案。

#### Scenario: 清单路径 404

- **WHEN** 配置的更新清单地址返回 404
- **THEN** `UpdateService.check` 抛出 `UpdateException`
- **AND** 消息为「更新地址不存在」
- **AND** 设置页以错误提示展示该消息
