# chat-streaming Specification

## Purpose

约定聊天流式回答的结束语义：区分供应商显式结束与连接提前断开，保证被截断的回答不静默变成「完整回答」，已生成内容不丢失。

## Requirements

### Requirement: 流式结束状态可区分

客户端 SHALL 区分「供应商显式结束」与「连接提前断开」两种情况。

#### Scenario: 收到结束标记

- **WHEN** 本轮收到 `[DONE]` 或带非空 `finish_reason` 的结束块
- **THEN** 客户端 SHALL 以该结束原因产出完成事件

#### Scenario: 未收到结束标记就断开

- **WHEN** 响应流在未收到 `[DONE]`、也没有非空 `finish_reason` 的情况下结束
- **THEN** 客户端 SHALL 以 `finishReason: incomplete` 产出完成事件，而不是 `stop`

### Requirement: 不完整回答保留并提示

被判定为不完整的回答 SHALL 保留已生成文本，并明确告知用户可能被截断。

#### Scenario: 已有部分文本

- **WHEN** 一轮回答被判定为 `incomplete` 且已收到文本
- **THEN** 客户端 SHALL 持久化并展示该文本
- **AND** SHALL 展示「连接中断，回答可能不完整」的提示
- **AND** SHALL NOT 丢弃已生成的文本

#### Scenario: 没有收到任何文本

- **WHEN** 一轮回答被判定为 `incomplete` 且没有任何文本
- **THEN** 客户端 SHALL 提示用户连接中断并请其重试

### Requirement: 被中断的回答可以原地重新生成

客户端 SHALL 在最后一轮回答因连接中断而未完成时提供「重新生成」动作；执行该动作后，该轮半截回答 SHALL 被替换为新回答，用户消息 SHALL NOT 重复追加。

#### Scenario: 中断后重新生成成功

- **WHEN** 最后一轮助手回答以 `incomplete` 结束，用户点击「重新生成」
- **THEN** 客户端删除该轮半截回答并重发同一条用户消息
- **AND** 新回答正常写入会话，历史中该轮只保留一条助手消息和一条用户消息

#### Scenario: 没有可重试的轮次

- **WHEN** 最后一轮回答完整结束，或正在发送中
- **THEN** 客户端不显示「重新生成」入口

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
