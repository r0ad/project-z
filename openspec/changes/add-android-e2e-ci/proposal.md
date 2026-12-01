# 把 Android 端到端接进 CI

## Why

端到端用例已经覆盖桌面与 Android 两种形态，但 CI 的 `e2e` job 只在 Windows 上跑。Android 侧完全依赖本地 `emulator-5554` 手动执行：Android 特有的路径（`Directory.systemTemp` 可写性、软键盘遮挡、小屏布局）一旦回归，只有跑过本机的人知道。CI 的 `quality` job 跑的是 `flutter test`，不会启动任何设备。

## What Changes

- `.github/workflows/ci.yml` 新增 `e2e-android` job：ubuntu-latest + `reactivecircus/android-emulator-runner@v2`，API 34 / x86_64 / google_apis，开启 KVM、关闭动画，跑 `flutter test integration_test -d emulator-5554`。
- 超时 90 分钟（模拟器冷启动 + 34 条用例），与现有 job 互不阻塞。

## 影响面

- 仅 CI 配置；不改 `lib/` 与测试代码。
- PR 会多一个耗时较长的检查；失败时可直接下载日志定位。

## 不做

- 不上 iOS 模拟器（macOS runner 成本高、当前无 iOS 专属逻辑）。
- 不做分片并行；34 条用例串行即可，后续变多再拆。
