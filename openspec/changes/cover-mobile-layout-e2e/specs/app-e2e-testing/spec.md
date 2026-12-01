# app-e2e-testing 变更规格

## ADDED Requirements

### Requirement: 端到端用例覆盖窄屏布局

系统 SHALL 提供在手机视口下运行的端到端用例，验证响应式布局的关键分支。

#### Scenario: 窄屏使用底部导航

- **WHEN** 用例以 390×844 视口启动应用
- **THEN** 主界面 SHALL 渲染底部 `NavigationBar`
- **AND** SHALL NOT 渲染桌面侧栏 `NavigationRail`

#### Scenario: 窄屏标签折叠到四个

- **WHEN** 知识库存在 10 个标签且视口宽度为 390
- **THEN** 标签区 SHALL 只显示 4 个标签与「更多 +6」
- **AND** 第 9 个标签 SHALL NOT 直接出现在折叠行

#### Scenario: 更多面板在窄屏可完成选择

- **WHEN** 用户点击「更多」并搜索目标标签
- **THEN** 面板 SHALL 展示匹配标签
- **AND** 选择后面板关闭、该标签 SHALL 成为选中态并出现在折叠行

#### Scenario: 窄屏创建项目

- **WHEN** 用户在窄屏创建项目并返回列表
- **THEN** 列表 SHALL 显示该项目名称
- **AND** 全程 SHALL NOT 出现布局溢出异常
