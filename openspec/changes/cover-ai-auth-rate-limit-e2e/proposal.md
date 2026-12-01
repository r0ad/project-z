## Why

`AiException.userMessage` 有 8 个错误分支，端到端目前只锁住「没有配置」和「服务端 5xx」。**401（Key 失效）和 429（限流/额度不足）是用户最常遇到的两类**，且都不可重试——如果页面把它们显示成通用「请求失败」，用户不知道该改 Key 还是等一会儿。

## What Changes

- 新增 `integration_test/ai_error_branches_test.dart`：可切换状态码的假网关，分别返回 401 与 429，走「新建项目 → AI 帮我拆目标」入口。
- 断言两条可读文案、不创建项目、请求只发一次（不重试）。

## Impact

- 仅测试；产品代码不改。
