import 'package:flutter_test/flutter_test.dart';

import 'package:diandian/core/formatters.dart';

void main() {
  group('dateKey', () {
    test('补零到 yyyy-MM-dd', () {
      expect(dateKey(DateTime(2026, 1, 5)), '2026-01-05');
      expect(dateKey(DateTime(2026, 12, 31)), '2026-12-31');
    });
  });

  group('formatDate', () {
    test('空值返回空串', () {
      expect(formatDate(null), '');
      expect(formatDate(''), '');
    });

    test('可解析日期输出月日', () {
      expect(formatDate('2026-03-09'), '3月9日');
      expect(formatDate('2026-12-31'), '12月31日');
    });

    test('解析不了的原样返回', () {
      expect(formatDate('不是日期'), '不是日期');
    });
  });

  group('formatFullDate', () {
    test('空值给未设置', () {
      expect(formatFullDate(null), '未设置');
      expect(formatFullDate(''), '未设置');
    });

    test('输出年月日', () {
      expect(formatFullDate('2026-03-09'), '2026年3月9日');
    });

    test('解析不了的原样返回', () {
      expect(formatFullDate('2026/13/40'), '2026/13/40');
    });
  });

  group('relativeTime', () {
    int ago(Duration d) =>
        DateTime.now().subtract(d).toUtc().millisecondsSinceEpoch;

    test('一分钟内是刚刚', () {
      expect(relativeTime(ago(const Duration(seconds: 20))), '刚刚');
    });

    test('分钟/小时/天按区间切换', () {
      expect(relativeTime(ago(const Duration(minutes: 5))), '5 分钟前');
      expect(relativeTime(ago(const Duration(hours: 3))), '3 小时前');
      expect(relativeTime(ago(const Duration(days: 2))), '2 天前');
    });

    test('超过一周显示具体月日', () {
      final value = relativeTime(ago(const Duration(days: 10)));
      expect(value, isNot(contains('天前')));
      expect(value, contains('月'));
    });
  });

  group('greetingFor', () {
    test('按时段取问候', () {
      expect(greetingFor(DateTime(2026, 1, 1, 3)), '夜深了');
      expect(greetingFor(DateTime(2026, 1, 1, 9)), '早上好');
      expect(greetingFor(DateTime(2026, 1, 1, 13)), '中午好');
      expect(greetingFor(DateTime(2026, 1, 1, 15)), '下午好');
      expect(greetingFor(DateTime(2026, 1, 1, 20)), '晚上好');
    });
  });

  group('weekLabel', () {
    test('从周一到周日', () {
      expect(weekLabel(DateTime(2026, 12, 2)), '11月30日 - 12月6日');
    });

    test('周日归到本周', () {
      expect(weekLabel(DateTime(2026, 12, 6)), '11月30日 - 12月6日');
    });
  });
}
