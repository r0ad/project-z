import 'package:diandian/data/ai/types.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const call = AiToolCall(
    id: 't1',
    name: 'create_knowledge',
    arguments: '{"title":"x"}',
  );

  test('assistant 带 toolCalls 时回传 reasoning_content', () {
    const message = AiMessage(
      role: AiRole.assistant,
      reasoning: '先确认项目',
      toolCalls: [call],
    );
    final json = message.toJson();

    expect(json['reasoning_content'], '先确认项目');
    expect(json['tool_calls'], hasLength(1));
  });

  test('assistant 无 toolCalls 时不输出 reasoning_content', () {
    const message = AiMessage(
      role: AiRole.assistant,
      content: '直接回答',
      reasoning: '内部推理',
    );

    expect(message.toJson().containsKey('reasoning_content'), isFalse);
  });

  test('user 消息即使带 reasoning 也不输出', () {
    const message = AiMessage(role: AiRole.user, content: '你好', reasoning: 'x');

    expect(message.toJson().containsKey('reasoning_content'), isFalse);
  });

  test('tool 消息保留 tool_call_id', () {
    const message = AiMessage(
      role: AiRole.tool,
      content: '{"ok":true}',
      toolCallId: 't1',
    );
    final json = message.toJson();

    expect(json['tool_call_id'], 't1');
    expect(json.containsKey('reasoning_content'), isFalse);
  });
}
