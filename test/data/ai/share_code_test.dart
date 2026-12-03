import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:diandian/data/ai/share_code.dart';

ShareCodePayload _payload({
  DateTime? issuedAt,
  DateTime? expiresAt,
  String apiKey = 'sk-e2e-share-key-1234',
  bool permanent = false,
}) {
  return ShareCodePayload(
    name: 'DeepSeek 共享',
    providerKey: 'deepseek',
    baseUrl: 'https://api.deepseek.com/v1',
    model: 'deepseek-chat',
    temperature: 0.7,
    maxTokens: 4096,
    timeoutSeconds: 90,
    supportsTools: true,
    supportsStream: true,
    apiKey: apiKey,
    issuedAt: issuedAt ?? DateTime.utc(2026, 12, 3, 7, 0),
    expiresAt: permanent ? null : (expiresAt ?? DateTime.utc(2026, 12, 10, 7, 0)),
  );
}

Matcher throwsShareCode(Object messageMatcher) => throwsA(
  isA<ShareCodeException>().having(
    (e) => e.message,
    'message',
    messageMatcher,
  ),
);

void main() {
  group('编码格式', () {
    test('以 DD1- 开头且不含 base64 填充与加号斜杠', () {
      final code = encodeShareCode(_payload());
      expect(code.startsWith('DD1-'), isTrue);
      expect(code.contains('+'), isFalse);
      expect(code.contains('/'), isFalse);
      expect(code.contains('='), isFalse);
    });

    test('同一配置编码后短于 400 字符', () {
      final code = encodeShareCode(_payload());
      expect(code.length, lessThan(400));
    });

    test('往返后字段完全一致', () {
      final original = _payload();
      final decoded = decodeShareCode(
        encodeShareCode(original),
        now: DateTime.utc(2026, 12, 4),
      );
      expect(decoded.name, original.name);
      expect(decoded.providerKey, original.providerKey);
      expect(decoded.baseUrl, original.baseUrl);
      expect(decoded.model, original.model);
      expect(decoded.temperature, original.temperature);
      expect(decoded.maxTokens, original.maxTokens);
      expect(decoded.timeoutSeconds, original.timeoutSeconds);
      expect(decoded.supportsTools, original.supportsTools);
      expect(decoded.supportsStream, original.supportsStream);
      expect(decoded.apiKey, original.apiKey);
      expect(decoded.issuedAt, original.issuedAt);
      expect(decoded.expiresAt, original.expiresAt);
    });

    test('允许首尾空白与换行', () {
      final code = encodeShareCode(_payload());
      expect(
        decodeShareCode('\n  $code  \n', now: DateTime.utc(2026, 12, 4)).model,
        'deepseek-chat',
      );
    });

    test('永久有效以 null 表示', () {
      final code = encodeShareCode(_payload(permanent: true));
      final decoded = decodeShareCode(code, now: DateTime.utc(2030, 1, 1));
      expect(decoded.expiresAt, isNull);
    });
  });

  group('校验', () {
    test('篡改一个字符报损坏', () {
      final code = encodeShareCode(_payload());
      final index = code.length ~/ 2;
      final mutated =
          code.substring(0, index) +
          (code[index] == 'A' ? 'B' : 'A') +
          code.substring(index + 1);
      expect(
        () => decodeShareCode(mutated, now: DateTime.utc(2026, 12, 4)),
        throwsShareCode(contains('不完整或已损坏')),
      );
    });

    test('未知版本的提示', () {
      final code = encodeShareCode(_payload());
      final bumped = 'DD2-${code.substring(4)}';
      expect(
        () => decodeShareCode(bumped, now: DateTime.utc(2026, 12, 4)),
        throwsShareCode(contains('版本')),
      );
    });

    test('已过期给到期日', () {
      final code = encodeShareCode(
        _payload(expiresAt: DateTime.utc(2026, 12, 5)),
      );
      expect(
        () => decodeShareCode(code, now: DateTime.utc(2026, 12, 6)),
        throwsShareCode(allOf(contains('过期'), contains('2026'))),
      );
    });

    test('到期时刻本身即视为过期', () {
      final expiresAt = DateTime.utc(2026, 12, 5, 7);
      final code = encodeShareCode(_payload(expiresAt: expiresAt));
      expect(
        () => decodeShareCode(code, now: expiresAt),
        throwsA(isA<ShareCodeException>()),
      );
    });

    test('普通文本不是分享码', () {
      expect(
        () => decodeShareCode('你好，这不是分享码', now: DateTime.utc(2026)),
        throwsA(isA<ShareCodeException>()),
      );
    });

    test('超长输入直接拒绝', () {
      expect(
        () => decodeShareCode('DD1-${'A' * 9000}'),
        throwsShareCode(contains('过长')),
      );
    });

    test('CRC32 已知向量', () {
      expect(crc32Of(utf8.encode('123456789')), 0xCBF43926);
    });

    test('压缩炸弹被长度上限拦住', () {
      final big = encodeShareCode(_payload());
      // 解压后超过 16KB 的合法 BO 数据：构造一个超大 JSON 再压。
      final huge = jsonEncode({
        'v': 1,
        'name': 'x' * 40000,
        'providerKey': 'custom',
        'baseUrl': 'https://example.com',
        'model': 'm',
        'temperature': 0.7,
        'maxTokens': 1,
        'timeoutSeconds': 1,
        'supportsTools': true,
        'supportsStream': true,
        'apiKey': 'k',
        'issuedAt': 0,
        'expiresAt': 0,
      });
      final bytes = utf8.encode(huge);
      final deflated = ZLibCodec(level: 9).encode(bytes);
      final crc = crc32Of(deflated);
      final packed = <int>[
        (crc >> 24) & 0xFF,
        (crc >> 16) & 0xFF,
        (crc >> 8) & 0xFF,
        crc & 0xFF,
        ...deflated,
      ];
      final code = 'DD1-${base64Url.encode(packed).replaceAll('=', '')}';
      expect(code.length, lessThan(8000));
      expect(
        () => decodeShareCode(code, now: DateTime.utc(2026)),
        throwsShareCode(contains('过大')),
      );
      expect(big, isNotEmpty);
    });
  });
}
