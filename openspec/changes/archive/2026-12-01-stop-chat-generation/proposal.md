## Why

流式回答可能要几十秒，目前一旦发出就无法中止：模型答偏了、或者用户不想等了，只能看着它继续写。AGENTS 的「当前边界」也一直记着「聊天暂无停止生成按钮」。

## What Changes

- 发送按钮在生成中变为「停止生成」，点击后本轮立即结束。
- 已经生成的部分文本保留并落库，同时提示「已停止生成，回答可能不完整。」，并提供「重新生成」入口。
- 停止是协作式的：取消订阅但不阻塞等待连接断开（服务端可能长时间不关闭连接）。
- 停止后不执行任何已解析出的工具调用，避免半截参数产生副作用。

## Impact

- 影响 `lib/features/chat/chat_cubit.dart`、`lib/features/chat/chat_page.dart`。
- 不新增数据库列、不改网关协议；`chat-streaming` 能力新增一条要求。
- 端到端用例：`integration_test/chat_stream_interrupt_test.dart` 新增「生成中点停止」。
