import 'package:flutter_test/flutter_test.dart';
import 'package:diandian/data/ai/dsml.dart';

const _asciiBlock = '''
<||DSML|| calls>
<||DSML|| invoke name="create_knowledge">
<||DSML|| parameter name="projectId" string="true">p-1</||DSML|| parameter>
<||DSML|| parameter name="title" string="true">账号定位三问</||DSML|| parameter>
<||DSML|| parameter name="content" string="true">## 核心
用一个句式把定位说清楚。</||DSML|| parameter>
</||DSML|| invoke>
</||DSML|| calls>''';

void main() {
  group('parseDsml', () {
    test('单 invoke：ASCII 双竖线与全角中文值', () {
      final result = parseDsml('好的。\n$_asciiBlock\n完成。');

      expect(result.calls, hasLength(1));
      final call = result.calls.single;
      expect(call.name, 'create_knowledge');
      expect(call.arguments['projectId'], 'p-1');
      expect(call.arguments['title'], '账号定位三问');
      expect(call.arguments['content'], contains('## 核心'));
      expect(result.errors, isEmpty);
      expect(result.visibleText, isNot(contains('DSML')));
      expect(result.visibleText, contains('好的。'));
      expect(result.visibleText, contains('完成。'));
    });

    test('全角单竖线、toolcalls 变体与带斜杠闭合标签', () {
      const raw = '''
<｜DSML｜toolcalls>
<｜DSML｜invoke name='update_knowledge'>
<｜DSML｜parameter name='id' string='true'>k1</｜DSML｜parameter>
</｜DSML｜invoke>
</｜DSML｜toolcalls>''';
      final result = parseDsml(raw);

      expect(result.calls, hasLength(1));
      expect(result.calls.single.name, 'update_knowledge');
      expect(result.calls.single.arguments['id'], 'k1');
      expect(result.visibleText, isEmpty);
    });

    test('参数类型：数字、布尔、对象、缺省 string 回退字符串', () {
      const raw = '''
<||DSML|| calls>
<||DSML|| invoke name="demo">
<||DSML|| parameter name="count" string="false">3</||DSML|| parameter>
<||DSML|| parameter name="enabled" string="false">true</||DSML|| parameter>
<||DSML|| parameter name="filter" string="false">{"tag":"ai"}</||DSML|| parameter>
<||DSML|| parameter name="note">纯文本</||DSML|| parameter>
<||DSML|| parameter name="maybe">{"x":1}</||DSML|| parameter>
</||DSML|| invoke>
</||DSML|| calls>''';
      final args = parseDsml(raw).calls.single.arguments;

      expect(args['count'], 3);
      expect(args['enabled'], true);
      expect(args['filter'], {'tag': 'ai'});
      expect(args['note'], '纯文本');
      expect(args['maybe'], {'x': 1});
    });

    test('并行 invoke 与重复参数后者覆盖', () {
      const raw = '''
<||DSML|| calls>
<||DSML|| invoke name="a">
<||DSML|| parameter name="x" string="true">1</||DSML|| parameter>
<||DSML|| parameter name="x" string="true">2</||DSML|| parameter>
</||DSML|| invoke>
<||DSML|| invoke name="b">
<||DSML|| parameter name="y" string="true">ok</||DSML|| parameter>
</||DSML|| invoke>
</||DSML|| calls>''';
      final calls = parseDsml(raw).calls;

      expect(calls.map((c) => c.name), ['a', 'b']);
      expect(calls.first.arguments['x'], '2');
      expect(calls.last.arguments['y'], 'ok');
    });

    test('缺 name 与未闭合块记入 errors，且不泄漏标记', () {
      const noName = '''
<||DSML|| calls>
<||DSML|| invoke>
<||DSML|| parameter name="x" string="true">1</||DSML|| parameter>
</||DSML|| invoke>
</||DSML|| calls>''';
      final bad = parseDsml(noName);
      expect(bad.calls, isEmpty);
      expect(bad.errors, isNotEmpty);
      expect(bad.visibleText, isNot(contains('<')));

      const unclosed = '前文\n<||DSML|| calls>\n<||DSML|| invoke name="x">\n后文';
      final partial = parseDsml(unclosed);
      expect(partial.errors, isNotEmpty);
      expect(partial.visibleText, isNot(contains('DSML')));
      expect(partial.visibleText, contains('前文'));
    });

    test('普通尖括号文本原样保留', () {
      const raw = '你好 <b>加粗</b> 与 a < b，不是标记。';
      expect(parseDsml(raw).visibleText, raw);
      expect(parseDsml(raw).calls, isEmpty);
      expect(parseDsml(raw).errors, isEmpty);
    });
  });

  group('DsmlStreamFilter', () {
    test('按 3 字符切片喂入，流式输出不闪现标记', () {
      final filter = DsmlStreamFilter();
      final shown = StringBuffer();
      for (var i = 0; i < _asciiBlock.length; i += 3) {
        shown.write(
          filter.feed(
            _asciiBlock.substring(i, (i + 3).clamp(0, _asciiBlock.length)),
          ),
        );
      }
      final tail = filter.finish();
      shown.write(tail.visibleText);

      final text = shown.toString();
      expect(text, isNot(contains('DSML')));
      expect(text, isNot(contains('<｜')));
      expect(text, isNot(contains('||')));
      expect(tail.calls, hasLength(1));
      expect(tail.calls.single.name, 'create_knowledge');
    });

    test('普通 < 文本不被吞', () {
      final filter = DsmlStreamFilter();
      final shown = StringBuffer()
        ..write(filter.feed('比较 a < b 与 c'))
        ..write(filter.feed(' <b>粗</b>'));
      final tail = filter.finish();
      shown.write(tail.visibleText);

      expect(shown.toString(), '比较 a < b 与 c <b>粗</b>');
      expect(tail.calls, isEmpty);
    });

    test('无闭合块超过 8KB 上限按文本放行', () {
      final filter = DsmlStreamFilter();
      final shown = StringBuffer()..write(filter.feed('<||DSML|| calls>'));
      shown.write(filter.feed('x' * 9000));
      final tail = filter.finish();
      shown.write(tail.visibleText);

      expect(shown.toString(), contains('x' * 9000));
      expect(tail.errors, isNotEmpty);
    });
  });
}
