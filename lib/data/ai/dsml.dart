import 'dart:convert';

/// 一条从 DSML 文本中解析出的工具调用。
class DsmlCall {
  const DsmlCall({required this.name, required this.arguments});

  final String name;
  final Map<String, dynamic> arguments;

  String get argumentsJson => jsonEncode(arguments);
}

/// 整段文本的 DSML 解析结果。
class DsmlParseResult {
  const DsmlParseResult({
    required this.calls,
    required this.errors,
    required this.visibleText,
  });

  final List<DsmlCall> calls;
  final List<String> errors;
  final String visibleText;
}

/// 流式结束时剩余可展示文本与解析出的调用。
class DsmlFinish {
  const DsmlFinish({
    required this.visibleText,
    required this.calls,
    required this.errors,
  });

  final String visibleText;
  final List<DsmlCall> calls;
  final List<String> errors;
}

const _bars = r'[|｜]';
const _blockKinds = r'(calls|tool_calls|toolcalls|tool)';
const _caseInsensitive = true;

final _blockStartRe = RegExp(
  r'<\s*' + _bars + r'{1,2}\s*DSML\s*' + _bars + r'{1,2}\s*' + _blockKinds + r'\s*>',
  caseSensitive: !_caseInsensitive,
);

final _blockCloseRe = RegExp(
  r'<\s*/\s*' + _bars + r'{1,2}\s*DSML\s*' + _bars + r'{1,2}\s*' + _blockKinds + r'\s*>',
  caseSensitive: !_caseInsensitive,
);

final _invokeRe = RegExp(
  r'<\s*' +
      _bars +
      r'{1,2}\s*DSML\s*' +
      _bars +
      r'{1,2}\s*invoke\b([^>]*)>([\s\S]*?)<\s*/\s*' +
      _bars +
      r'{1,2}\s*DSML\s*' +
      _bars +
      r'{1,2}\s*invoke\s*>',
  caseSensitive: !_caseInsensitive,
);

final _parameterRe = RegExp(
  r'<\s*' +
      _bars +
      r'{1,2}\s*DSML\s*' +
      _bars +
      r'{1,2}\s*parameter\b([^>]*)>([\s\S]*?)<\s*/\s*' +
      _bars +
      r'{1,2}\s*DSML\s*' +
      _bars +
      r'{1,2}\s*parameter\s*>',
  caseSensitive: !_caseInsensitive,
);

final _attrRe = RegExp(
  r'''([A-Za-z_][\w-]*)\s*=\s*(?:"([^"]*)"|'([^']*)')''',
);

const _partialMarkerRe =
    r'^<\s*/?\s*[|｜]{0,2}\s*D?(?:S(?:M(?:L)?)?)?\s*[|｜]{0,2}\s*'
    r'(?:c(?:a(?:l(?:l(?:s)?)?)?)?|t(?:o(?:o(?:l(?:_?c(?:a(?:l(?:l(?:s)?)?)?)?)?)?)?)?)?\s*$';

/// 解析一段完整文本：提取 DSML 调用，返回不含标记的可展示正文。
DsmlParseResult parseDsml(String input) {
  final calls = <DsmlCall>[];
  final errors = <String>[];
  final ranges = <({int start, int end})>[];

  var cursor = 0;
  while (true) {
    final start = _blockStartRe.firstMatch(input.substring(cursor));
    if (start == null) break;
    final startAt = cursor + start.start;
    final contentStart = cursor + start.end;
    final close = _blockCloseRe.firstMatch(input.substring(contentStart));
    if (close == null) {
      ranges.add((start: startAt, end: input.length));
      errors.add('DSML 调用块未闭合，已忽略其后的标记');
      _parseBlock(
        input.substring(contentStart),
        calls: calls,
        errors: errors,
      );
      cursor = input.length;
      break;
    }
    final closeAt = contentStart + close.start;
    ranges.add((start: startAt, end: contentStart + close.end));
    _parseBlock(
      input.substring(contentStart, closeAt),
      calls: calls,
      errors: errors,
    );
    cursor = contentStart + close.end;
  }

  final visible = StringBuffer();
  var last = 0;
  for (final range in ranges) {
    visible.write(input.substring(last, range.start));
    last = range.end;
  }
  visible.write(input.substring(last));
  final text = visible
      .toString()
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();

  return DsmlParseResult(
    calls: calls,
    errors: errors,
    visibleText: text,
  );
}

void _parseBlock(
  String content, {
  required List<DsmlCall> calls,
  required List<String> errors,
}) {
  final invokes = _invokeRe.allMatches(content).toList();
  if (invokes.isEmpty) {
    if (content.toLowerCase().contains('invoke')) {
      errors.add('DSML invoke 块不完整，已忽略');
    } else {
      errors.add('DSML 调用块中没有 invoke');
    }
    return;
  }

  for (final invoke in invokes) {
    final attrs = _attributes(invoke.group(1) ?? '');
    final name = (attrs['name'] ?? '').trim();
    if (name.isEmpty) {
      errors.add('DSML invoke 缺少工具名，已忽略');
      continue;
    }
    final arguments = <String, dynamic>{};
    for (final param in _parameterRe.allMatches(invoke.group(2) ?? '')) {
      final paramAttrs = _attributes(param.group(1) ?? '');
      final key = (paramAttrs['name'] ?? '').trim();
      if (key.isEmpty) {
        errors.add('DSML 参数缺少 name，已忽略该参数');
        continue;
      }
      arguments[key] = _typedValue(
        param.group(2) ?? '',
        paramAttrs['string'],
      );
    }
    calls.add(DsmlCall(name: name, arguments: arguments));
  }
}

Map<String, String> _attributes(String raw) {
  final result = <String, String>{};
  for (final match in _attrRe.allMatches(raw)) {
    final key = match.group(1)!.toLowerCase();
    result[key] = match.group(2) ?? match.group(3) ?? '';
  }
  return result;
}

Object? _typedValue(String rawValue, String? stringFlag) {
  final text = rawValue.trim();
  if (stringFlag == 'true') return text;
  if (stringFlag == 'false') {
    return _tryJson(text) ?? text;
  }
  return _tryJson(text) ?? text;
}

Object? _tryJson(String text) {
  try {
    return jsonDecode(text);
  } on FormatException {
    return null;
  }
}

/// 有状态流式过滤器：把 DSML 标记从可见文本里实时摘掉。
///
/// [feed] 返回此刻可以安全展示的增量文本；[finish] 返回剩余文本与调用。
/// 尾部可能是标记前缀时先扣留，避免半包闪出 `<｜｜DSM`。
class DsmlStreamFilter {
  static const _maxHold = 8192;

  final StringBuffer _raw = StringBuffer();
  final StringBuffer _buffer = StringBuffer();
  bool _inBlock = false;
  bool _finished = false;

  String feed(String delta) {
    if (_finished) return delta;
    _raw.write(delta);
    _buffer.write(delta);
    final out = StringBuffer();

    while (true) {
      final text = _buffer.toString();
      if (_inBlock) {
        final close = _blockCloseRe.firstMatch(text);
        if (close == null) {
          if (text.length > _maxHold) {
            out.write(text);
            _buffer.clear();
            _inBlock = false;
          }
          break;
        }
        _buffer
          ..clear()
          ..write(text.substring(close.end));
        _inBlock = false;
        continue;
      }

      final start = _blockStartRe.firstMatch(text);
      if (start != null) {
        out.write(text.substring(0, start.start));
        _buffer
          ..clear()
          ..write(text.substring(start.end));
        _inBlock = true;
        continue;
      }

      final hold = _partialStart(text);
      if (hold != null) {
        out.write(text.substring(0, hold));
        _buffer
          ..clear()
          ..write(text.substring(hold));
        break;
      }

      out.write(text);
      _buffer.clear();
      break;
    }

    return out.toString();
  }

  DsmlFinish finish() {
    if (_finished) {
      return const DsmlFinish(visibleText: '', calls: [], errors: []);
    }
    _finished = true;
    final parsed = parseDsml(_raw.toString());
    final tail = _inBlock ? '' : _buffer.toString();
    _buffer.clear();
    _inBlock = false;
    return DsmlFinish(
      visibleText: tail,
      calls: parsed.calls,
      errors: parsed.errors,
    );
  }

  /// 返回需要扣留的下标；没有可疑前缀时返回 null。
  int? _partialStart(String text) {
    var index = text.lastIndexOf('<');
    while (index >= 0) {
      final suffix = text.substring(index);
      if (suffix.length <= 32 &&
          RegExp(_partialMarkerRe, caseSensitive: false).hasMatch(suffix)) {
        return index;
      }
      if (index == 0) return null;
      index = text.lastIndexOf('<', index - 1);
    }
    return null;
  }
}
