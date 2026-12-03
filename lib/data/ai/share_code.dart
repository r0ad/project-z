import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// 分享码的版本前缀。格式：`DD1-<base64url(crc32 || deflate(json))>`。
const shareCodePrefix = 'DD1-';

/// 单行码的长度上限，防止粘贴超大文本。
const shareCodeMaxLength = 8000;

/// 解压后 JSON 的字节上限，防压缩炸弹。
const shareCodeMaxJsonBytes = 16 * 1024;

/// 有效期选项。
enum ShareTtl {
  day1('1 天', Duration(days: 1)),
  day7('7 天', Duration(days: 7)),
  day30('30 天', Duration(days: 30)),
  forever('永久', null);

  const ShareTtl(this.label, this.duration);

  final String label;
  final Duration? duration;

  DateTime? expiresAtFrom(DateTime issuedAt) =>
      duration == null ? null : issuedAt.add(duration!);
}

/// 分享码里的完整配置。API Key 只随码传递，不落库到 `AiConfig`。
class ShareCodePayload {
  const ShareCodePayload({
    required this.name,
    required this.providerKey,
    required this.baseUrl,
    required this.model,
    required this.temperature,
    required this.maxTokens,
    required this.timeoutSeconds,
    required this.supportsTools,
    required this.supportsStream,
    required this.apiKey,
    required this.issuedAt,
    required this.expiresAt,
  });

  final String name;
  final String providerKey;
  final String baseUrl;
  final String model;
  final double temperature;
  final int maxTokens;
  final int timeoutSeconds;
  final bool supportsTools;
  final bool supportsStream;
  final String apiKey;
  final DateTime issuedAt;

  /// `null` 表示永久有效。
  final DateTime? expiresAt;

  bool get isPermanent => expiresAt == null;

  Map<String, Object?> toJson() => {
    'v': 1,
    'name': name,
    'providerKey': providerKey,
    'baseUrl': baseUrl,
    'model': model,
    'temperature': temperature,
    'maxTokens': maxTokens,
    'timeoutSeconds': timeoutSeconds,
    'supportsTools': supportsTools,
    'supportsStream': supportsStream,
    'apiKey': apiKey,
    'issuedAt': issuedAt.toUtc().millisecondsSinceEpoch,
    'expiresAt': expiresAt?.toUtc().millisecondsSinceEpoch ?? 0,
  };
}

/// 分享码错误，`message` 是可直接展示的中文。
class ShareCodeException implements Exception {
  ShareCodeException(this.message);

  final String message;

  @override
  String toString() => message;
}

String encodeShareCode(ShareCodePayload payload) {
  final jsonBytes = utf8.encode(jsonEncode(payload.toJson()));
  final deflated = ZLibCodec(level: 9).encode(jsonBytes);
  final crc = crc32Of(deflated);
  final bytes = Uint8List(4 + deflated.length);
  final view = ByteData.view(bytes.buffer);
  view.setUint32(0, crc, Endian.big);
  bytes.setRange(4, bytes.length, deflated);
  final encoded = base64Url.encode(bytes).replaceAll('=', '');
  return '$shareCodePrefix$encoded';
}

ShareCodePayload decodeShareCode(String text, {DateTime? now}) {
  final raw = text.trim().replaceAll(RegExp(r'\s+'), '');
  if (raw.isEmpty) {
    throw ShareCodeException('这不是有效的分享码');
  }
  if (raw.length > shareCodeMaxLength) {
    throw ShareCodeException('分享码过长，请确认粘贴的内容是否完整');
  }
  if (!raw.startsWith(shareCodePrefix)) {
    if (raw.startsWith('DD') && raw.contains('-')) {
      throw ShareCodeException('当前版本不支持这个分享码的版本');
    }
    throw ShareCodeException('这不是有效的分享码');
  }

  final body = raw.substring(shareCodePrefix.length);
  final Uint8List bytes;
  try {
    bytes = base64Url.decode(_padBase64(body));
  } on FormatException {
    throw ShareCodeException('分享码不完整或已损坏');
  }
  if (bytes.length < 8) {
    throw ShareCodeException('分享码不完整或已损坏');
  }

  final crc = ByteData.view(bytes.buffer).getUint32(0, Endian.big);
  final deflated = bytes.sublist(4);
  if (crc32Of(deflated) != crc) {
    throw ShareCodeException('分享码不完整或已损坏，请重新复制完整内容');
  }

  final List<int> jsonBytes;
  try {
    jsonBytes = ZLibCodec().decode(deflated);
  } on FormatException {
    throw ShareCodeException('分享码不完整或已损坏');
  }
  if (jsonBytes.length > shareCodeMaxJsonBytes) {
    throw ShareCodeException('分享码数据过大，已拒绝导入');
  }

  final Object? decoded;
  try {
    decoded = jsonDecode(utf8.decode(jsonBytes));
  } on FormatException {
    throw ShareCodeException('分享码不完整或已损坏');
  }
  if (decoded is! Map<String, Object?>) {
    throw ShareCodeException('分享码格式不正确');
  }
  return _payloadFromJson(decoded, now ?? DateTime.now().toUtc());
}

ShareCodePayload _payloadFromJson(Map<String, Object?> json, DateTime now) {
  final version = json['v'];
  if (version is! int) {
    throw ShareCodeException('分享码缺少版本信息');
  }
  if (version != 1) {
    throw ShareCodeException('当前版本不支持这个分享码的版本');
  }

  String str(String key) {
    final value = json[key];
    if (value is! String || value.trim().isEmpty) {
      throw ShareCodeException('分享码缺少字段：$key');
    }
    return value.trim();
  }

  int integer(String key, {int min = 0, int max = 1000000}) {
    final value = json[key];
    if (value is! int || value < min || value > max) {
      throw ShareCodeException('分享码字段不合法：$key');
    }
    return value;
  }

  bool boolean(String key) {
    final value = json[key];
    if (value is! bool) {
      throw ShareCodeException('分享码字段不合法：$key');
    }
    return value;
  }

  final baseUrl = str('baseUrl');
  final uri = Uri.tryParse(baseUrl);
  if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
    throw ShareCodeException('分享码里的 Base URL 不是 http/https 地址');
  }

  final issuedAt = DateTime.fromMillisecondsSinceEpoch(
    integer('issuedAt', max: 4102444800000),
    isUtc: true,
  );
  final expiresAtMs = integer('expiresAt', max: 4102444800000);
  final expiresAt = expiresAtMs == 0
      ? null
      : DateTime.fromMillisecondsSinceEpoch(expiresAtMs, isUtc: true);

  if (expiresAt != null && !now.isBefore(expiresAt)) {
    throw ShareCodeException('分享码已于 ${_formatDate(expiresAt)} 过期');
  }

  return ShareCodePayload(
    name: str('name'),
    providerKey: str('providerKey'),
    baseUrl: baseUrl,
    model: str('model'),
    temperature: (json['temperature'] as num?)?.toDouble() ?? 0.7,
    maxTokens: integer('maxTokens', min: 1),
    timeoutSeconds: integer('timeoutSeconds', min: 1, max: 600),
    supportsTools: boolean('supportsTools'),
    supportsStream: boolean('supportsStream'),
    apiKey: str('apiKey'),
    issuedAt: issuedAt,
    expiresAt: expiresAt,
  );
}

String _padBase64(String value) {
  final remainder = value.length % 4;
  if (remainder == 0) return value;
  return value + '=' * (4 - remainder);
}

String _formatDate(DateTime date) {
  final local = date.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}

/// 标准 CRC32（多项式 0xEDB88320），用于发现截断与手误。
int crc32Of(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final byte in bytes) {
    crc ^= byte & 0xFF;
    for (var i = 0; i < 8; i++) {
      crc = (crc & 1) == 1 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}
