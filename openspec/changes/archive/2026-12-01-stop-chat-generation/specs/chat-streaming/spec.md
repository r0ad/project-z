## ADDED Requirements

### Requirement: 用户可以停止正在进行的生成

聊天 SHALL 允许用户在流式生成过程中主动停止，并保留已经生成的内容。

#### Scenario: 生成中点击停止

- **WHEN** 助手正在流式输出，用户点击「停止生成」
- **THEN** 本轮 SHALL 立即结束，不再把后续内容写进气泡
- **AND** 已生成的部分文本 SHALL 保留并作为一条助手消息落库
- **AND** 界面 SHALL 提示「已停止生成，回答可能不完整。」，并允许「重新生成」

#### Scenario: 停止不会执行工具

- **WHEN** 用户在模型已经输出部分工具参数时点击停止
- **THEN** 本轮 SHALL NOT 执行任何工具调用，也不 SHALL 生成待确认卡片

#### Scenario: 服务端迟迟不关闭连接

- **WHEN** 供应商在停止后仍保持连接
- **THEN** 客户端 SHALL NOT 等待连接关闭才结束本轮，界面 SHALL 立即回到可输入状态
