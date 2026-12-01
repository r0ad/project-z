# backup-restore 增量

## ADDED Requirements

### Requirement: GitCode 服务地址可注入

GitCode 备份服务 SHALL 允许注入 API 根地址，默认仍为 `https://gitcode.com/api/v5`，以便自托管与端到端测试。

#### Scenario: 注入地址后请求全部走该地址
- **WHEN** 通过 `AppDependencies.bootstrap(gitcodeApiBase: ...)` 启动应用
- **THEN** 上传、下载、测试连接都请求该地址，而不是官方域名

#### Scenario: 默认地址不变
- **WHEN** 生产入口不传该参数
- **THEN** 仍请求 `https://gitcode.com/api/v5`
