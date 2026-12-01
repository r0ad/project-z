## ADDED Requirements

### Requirement: 端到端用例覆盖检查更新

端到端用例 SHALL 通过 `settings.update_manifest_url` 注入本地清单地址，在真实设置页触发检查更新，并验证三种结果。

#### Scenario: 有新版本时弹窗

- **WHEN** 清单返回比当前应用更高的版本
- **THEN** 页面弹出「发现新版本 <版本号>」
- **AND** 对话框展示清单里的更新说明
- **AND** 点「稍后」后对话框关闭

#### Scenario: 无新版本时提示

- **WHEN** 清单返回的版本不高于当前应用
- **THEN** 页面提示「已经是最新版本」
- **AND** 不弹出更新对话框

#### Scenario: 清单地址不存在时提示

- **WHEN** 清单地址返回 404
- **THEN** 页面提示「更新地址不存在」
