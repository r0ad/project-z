## Context

已有 34 条端到端用例，桌面靠 `e2e` job，Android 只有本地手工跑。仓库的测试已经在 Android 上通过，说明只差 CI 编排。

## Decisions

### D1 用 `reactivecircus/android-emulator-runner`

- 选择：成熟 action，负责 AVD 创建、启动、脚本执行与清理；脚本即 `flutter test integration_test -d emulator-5554`。
- 替代：手写 `sdkmanager` + `emulator` + `adb wait-for-device`——步骤多、容易漏 KVM 与动画。

### D2 ubuntu-latest + KVM

- 理由：GitHub 的 Linux runner 支持嵌套虚拟化，x86_64 镜像启动快；macOS/Windows runner 启动 Android 模拟器明显更慢。
- 代价：需要显式放行 `/dev/kvm` 权限。

### D3 只跑完整套件，不分片

- 理由：34 条用例串行约 10–15 分钟，分片会引入多个模拟器与设备竞争。
- 触发条件：用例数超过 ~60 再拆分。

## Risks

- 模拟器偶发冷启动失败或 adb 掉线；`disable-animations` + `-no-snapshot` 降低抖动，失败可重跑。
- 云端 runner 的 CPU 较慢，超时设为 90 分钟留足余量。
