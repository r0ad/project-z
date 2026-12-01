## 1. CI job

- [x] 1.1 在 `.github/workflows/ci.yml` 增加 `e2e-android` job（ubuntu-latest、Java 21、Flutter 3.50、KVM、API 34/x86_64）。
  - 验证：YAML 可解析，`jobs` 含 `e2e-android`。
- [x] 1.2 脚本执行 `flutter test integration_test -d emulator-5554 --reporter expanded`，超时 90 分钟。
  - 验证：本地同命令在 `emulator-5554` 上全绿。

## 2. 文档

- [x] 2.1 `AGENTS.md` §8 记录新增 job 与 Android 端到端命令。
  - 验证：`openspec validate add-android-e2e-ci --strict` 通过。
