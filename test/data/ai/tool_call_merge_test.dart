import 'package:diandian/data/ai/dsml.dart';
import 'package:diandian/data/ai/tool_call_merge.dart';
import 'package:diandian/data/ai/types.dart';
import 'package:flutter_test/flutter_test.dart';

AiToolCall _native(String name, String arguments, {String id = 'n1'}) =>
    AiToolCall(id: id, name: name, arguments: arguments);

DsmlCall _dsml(String name, Map<String, dynamic> arguments) =>
    DsmlCall(name: name, arguments: arguments);

void main() {
  var seq = 0;
  String newId() => 'd${++seq}';

  setUp(() => seq = 0);

  test('原生调用优先，DSML 被忽略', () {
    final merged = mergeToolCalls(
      native: [_native('create_knowledge', '{"title":"a"}')],
      dsml: [
        _dsml('create_knowledge', {'title': 'b'}),
      ],
      knownNames: {'create_knowledge'},
      newId: newId,
    );

    expect(merged.calls, hasLength(1));
    expect(merged.calls.single.id, 'n1');
    expect(merged.calls.single.arguments, '{"title":"a"}');
    expect(merged.errors, isEmpty);
  });

  test('无原生调用时使用 DSML，并生成新 id', () {
    final merged = mergeToolCalls(
      native: const [],
      dsml: [
        _dsml('create_knowledge', {'title': '账号定位'}),
      ],
      knownNames: {'create_knowledge'},
      newId: newId,
    );

    expect(merged.calls, hasLength(1));
    expect(merged.calls.single.id, 'd1');
    expect(merged.calls.single.name, 'create_knowledge');
    expect(merged.calls.single.arguments, '{"title":"账号定位"}');
  });

  test('同轮重复调用按 name + 规范化参数去重', () {
    final merged = mergeToolCalls(
      native: [
        _native('create_knowledge', '{"a":1,"b":2}', id: 'n1'),
        _native('create_knowledge', '{"b":2,"a":1}', id: 'n2'),
      ],
      dsml: const [],
      knownNames: {'create_knowledge'},
      newId: newId,
    );

    expect(merged.calls, hasLength(1));
    expect(merged.calls.single.id, 'n1');
  });

  test('未知工具逐条丢弃并返回可读错误', () {
    final merged = mergeToolCalls(
      native: [
        _native('drop_table', '{}', id: 'n1'),
        _native('create_knowledge', '{}', id: 'n2'),
      ],
      dsml: const [],
      knownNames: {'create_knowledge'},
      newId: newId,
    );

    expect(merged.calls, hasLength(1));
    expect(merged.calls.single.id, 'n2');
    expect(merged.errors, contains('模型调用了不支持的工具：drop_table'));
  });

  test('参数不是合法 JSON 时按原文去重', () {
    final merged = mergeToolCalls(
      native: [
        _native('x', 'not-json', id: 'n1'),
        _native('x', 'not-json', id: 'n2'),
      ],
      dsml: const [],
      knownNames: {'x'},
      newId: newId,
    );

    expect(merged.calls, hasLength(1));
    expect(merged.errors, isEmpty);
  });
}
