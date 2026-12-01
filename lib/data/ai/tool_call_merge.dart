import 'dart:convert';

import 'dsml.dart';
import 'types.dart';

class MergedToolCalls {
  const MergedToolCalls({required this.calls, required this.errors});

  final List<AiToolCall> calls;
  final List<String> errors;
}

/// 合并原生 tool_calls 与 DSML 回退调用。
///
/// 原生非空时忽略 DSML；两者按 `name + 规范化 arguments` 去重；
/// 未知工具逐条丢弃并返回可读错误。
MergedToolCalls mergeToolCalls({
  required List<AiToolCall> native,
  required List<DsmlCall> dsml,
  required Set<String> knownNames,
  required String Function() newId,
}) {
  final errors = <String>[];
  final seen = <String>{};
  final calls = <AiToolCall>[];

  void add(AiToolCall call) {
    if (!knownNames.contains(call.name)) {
      errors.add('模型调用了不支持的工具：${call.name}');
      return;
    }
    final key = '${call.name}\u0000${_canonical(call.arguments)}';
    if (!seen.add(key)) return;
    calls.add(call);
  }

  for (final call in native) {
    add(call);
  }
  if (native.isEmpty) {
    for (final call in dsml) {
      add(
        AiToolCall(
          id: newId(),
          name: call.name,
          arguments: call.argumentsJson,
        ),
      );
    }
  }

  return MergedToolCalls(calls: calls, errors: errors);
}

String _canonical(String arguments) {
  final text = arguments.trim();
  if (text.isEmpty) return '';
  try {
    return jsonEncode(_sort(jsonDecode(text)));
  } on FormatException {
    return text;
  }
}

Object? _sort(Object? value) {
  if (value is Map) {
    final keys = value.keys.map((e) => e.toString()).toList()..sort();
    return <String, Object?>{
      for (final key in keys) key: _sort(value[key]),
    };
  }
  if (value is List) return value.map(_sort).toList();
  return value;
}
