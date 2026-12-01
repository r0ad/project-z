import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:diandian/data/ai/gateway.dart';
import 'package:diandian/data/ai/types.dart';
import 'package:diandian/domain/models.dart';

AiConfig _config(String baseUrl) => AiConfig(
  id: 'cfg',
  name: '本地假网关',
  providerKey: 'custom',
  baseUrl: baseUrl,
  model: 'fake',
  createdAt: 0,
  updatedAt: 0,
);

Future<HttpServer> _serve(
  Future<void> Function(HttpResponse response) write,
) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    await request.drain<void>();
    request.response.headers.contentType = ContentType('text', 'event-stream');
    await write(request.response);
    await request.response.close();
  });
  return server;
}

void _sse(HttpResponse response, Map<String, dynamic> chunk) {
  response.add(utf8.encode('data: ${jsonEncode(chunk)}\n\n'));
}

void main() {
  test('流在没有结束标记时结束时标记为 incomplete', () async {
    final server = await _serve((response) async {
      _sse(response, {
        'choices': [
          {
            'delta': {'content': '我正在'},
          },
        ],
      });
      await response.flush();
      // 直接断开：不写 [DONE]，也不给 finish_reason。
    });
    addTearDown(() => server.close(force: true));

    final gateway = OpenAiCompatibleGateway();
    final events = await gateway
        .stream(
          config: _config('http://127.0.0.1:${server.port}/v1'),
          apiKey: 'k',
          messages: const [AiMessage(role: AiRole.user, content: '你好')],
        )
        .toList();

    expect(events.whereType<AiTextDelta>().map((e) => e.text).join(), '我正在');
    final finished = events.whereType<AiFinished>().toList();
    expect(finished, hasLength(1));
    expect(finished.single.finishReason, 'incomplete');
  });

  test('收到 [DONE] 时不是 incomplete', () async {
    final server = await _serve((response) async {
      _sse(response, {
        'choices': [
          {
            'delta': {'content': '完整回答'},
          },
        ],
      });
      response.add(utf8.encode('data: [DONE]\n\n'));
      await response.flush();
    });
    addTearDown(() => server.close(force: true));

    final gateway = OpenAiCompatibleGateway();
    final events = await gateway
        .stream(
          config: _config('http://127.0.0.1:${server.port}/v1'),
          apiKey: 'k',
          messages: const [AiMessage(role: AiRole.user, content: '你好')],
        )
        .toList();

    final finished = events.whereType<AiFinished>().toList();
    expect(finished.single.finishReason, isNot('incomplete'));
  });
}
