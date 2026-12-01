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
