## Why

端到端用例之前只能在桌面跑：夹具把工作目录硬编码成仓库 `build/e2e`，在 Android 上当前目录是只读的 `/`，用例直接抛 `Read-only file system`。桌面通过不代表移动端通过——布局断点、安全存储、键盘遮挡都只有真机/模拟器才暴露，本轮就发现了「保存按钮被顶出屏幕、断言只命中输入框文字」的假通过。

## What Changes

- 夹具按平台选择可写目录：桌面用仓库 `build/e2e`，Android/iOS 用应用临时目录。
- 项目/知识旅程的保存按钮先 `ensureVisible` 再点击，保存后断言编辑器关闭且数据真的落库，不再只匹配输入框里的文字。
- 对话旅程通过「快速开始」按钮进入副驾，先滚动到可见再点击，避免首页在矮屏上把按钮顶出视口。
- `AGENTS.md` 记录 Android 模拟器运行命令与平台差异。

## Impact

- 仅测试夹具、测试用例与文档，不改生产代码。
- 桌面与 Android 两条命令都能跑通：`flutter test integration_test -d windows`、`flutter test integration_test -d emulator-5554`。
