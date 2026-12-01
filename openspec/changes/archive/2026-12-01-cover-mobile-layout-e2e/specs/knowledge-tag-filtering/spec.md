# knowledge-tag-filtering 变更规格

## ADDED Requirements

### Requirement: 标签筛选状态跨加载保持

系统 SHALL 在知识列表重新加载时保留当前选中的标签，除非用户显式清除。

#### Scenario: 选中标签后刷新列表

- **WHEN** 用户选中某个标签导致列表重新加载
- **THEN** 该标签 SHALL 保持选中
- **AND** 列表 SHALL 只展示带该标签的条目

#### Scenario: 显式清除标签

- **WHEN** 用户选择「全部」或清除筛选
- **THEN** 标签筛选 SHALL 被清空
- **AND** 列表 SHALL 恢复未按标签过滤的结果

#### Scenario: 收藏与搜索不丢失标签

- **WHEN** 已选中标签后再切换「收藏」或输入搜索词
- **THEN** 标签筛选 SHALL 仍然生效
