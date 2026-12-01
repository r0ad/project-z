## Context

`GitCodeService` 在构造时把官方地址写进 `BaseOptions`，`AppDependencies` 也没有透传口子。端到端测试需要在本地起假服务，必须让 URL 可注入。同时 Dio 的 `validateStatus` 放行 4xx，`upload()` 不检查响应码，导致 Token 失效被当成成功。

## Decisions

### D1 在服务构造函数上加 `apiBaseUrl`，而不是读 settings

- 选择：`GitCodeService({String apiBaseUrl = defaultApiBase})`，`AppDependencies.bootstrap` 透传 `gitcodeApiBase`。
- 理由：地址是部署属性，不是用户配置；放 settings 会多一个用户可见但无意义的键，还要处理迁移。
- 代价：测试代码需要经过 `bootstrap` 传参；已在参数注释里写明「仅自动化」。

### D2 状态码检查放在服务层

- 选择：`upload()` 与 `_remoteSha()` 显式判断 `statusCode`；404 在 `_remoteSha` 里表示「远端没有文件」，其余 4xx 抛 `BackupRemoteException`。
- 理由：UI 只负责展示 `e.toString()`，状态码语义属于服务层；单测能覆盖，不依赖 UI。
- 替代：把 `validateStatus` 改成 `<400`，让 Dio 抛异常——但这会改变 WebDAV 与更新检查的行为，影响面更大。

## Risks

- 真实 GitCode 的 4xx 语义可能与假服务不同；本轮只以文档化的 401/403/404 为准。
- 注入口子若被误用会请求非官方地址；参数注释与测试边界说明已标注。
