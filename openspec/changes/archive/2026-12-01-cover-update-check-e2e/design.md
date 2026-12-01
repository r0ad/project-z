## Context

`UpdateService.check` 先按 `settings.update_manifest_url` 取地址，再用 Dio 拉清单并与 `PackageInfo.fromPlatform()` 的版本比较。端到端要绕开真实 GitHub，只能走这个设置键。

## Decisions

### D1：用设置键注入本地清单，不改产品入口

设置页没有暴露清单地址输入框，但 `UpdateService.manifestKey` 本来就读 `settings`，测试直接 `settings.set('update_manifest_url', ...)` 即可，无需为测试加 UI。

### D2：假清单必须返回合法 JSON

Dio 的默认 JSON transformer 会在 404 的非法 JSON 上先抛转换异常，`response` 变空，用户看到的是「网络错误」。因此假服务即使 404 也返回 `{"message":"not found"}`，让 `UpdateService` 的 404 分支真正被执行。真实 GitHub 的 404 也是 JSON，场景一致。

### D3：404 在解析前判断

原先只有 `DioException` 分支处理 404，而 `validateStatus` 放行 `<500` 后 404 不会变成 `DioException`，于是落进 `FormatException` →「更新清单不是合法 JSON」。改为拿到响应先判状态码，提示才准确。

### D4：只断言弹窗与 SnackBar，不点「前往下载」

下载按钮会调 `url_launcher` 打开外部浏览器，CI 上不可预期。用例只验证弹窗内容与关闭路径。
