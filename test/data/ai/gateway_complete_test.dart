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
  model: 'fake-model',
  temperature: 0.3,
  maxTokens: 512,
  createdAt: 0,
  updatedAt: 0,
);

typedef _Handler = Future<void> Function(HttpRequest request);

class _Server {
  _Server(this._handler);
  final _Handler _handler;
  late HttpServer _server;
  final List<String> paths = [];
  final List<Map<String, dynamic>> bodies = [];

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen((request) async {
      paths.add(request.uri.path);
      final raw = await utf8.decoder.bind(request).join();
      if (raw.isNotEmpty) {
        bodies.add(jsonDecode(raw) as Map<String, dynamic>);
      }
      await _handler(request);
      await request.response.close();
    });
  }

  String get baseUrl => 'http://127.0.0.1:${_server.port}/v1';
  Future<void> close() => _server.close(force: true);
}

void _json(HttpRequest request, Object data, {int status = 200}) {
  request.response
    ..statusCode = status
    ..headers.contentType = ContentType.json
    ..write(jsonEncode(data));
}

void main() {
  test('complete 解析内容、工具调用与用量', () async {
    final server = _Server((request) async {
      _json(request, {
        'choices': [
          {
            'message': {
              'content': '想好了',
              'reasoning_content': '先看数据',
              'tool_calls': [
                {
                  'id': 'call_1',
                  'type': 'function',
                  'function': {
                    'name': 'create_project',
                    'arguments': '{"title":"新项目"}',
                  },
                },
              ],
            },
            'finish_reason': 'tool_calls',
          },
        ],
        'usage': {
          'prompt_tokens': 11,
          'completion_tokens': 7,
          'total_tokens': 18,
        },
      });
    });
    await server.start();
    addTearDown(server.close);

    final gateway = OpenAiCompatibleGateway();
    final result = await gateway.complete(
      config: _config(server.baseUrl),
      apiKey: 'sk-test',
      messages: const [AiMessage(role: AiRole.user, content: '帮我建项目')],
      tools: const [
        AiToolDefinition(
          name: 'create_project',
          description: '创建项目',
          parameters: {'type': 'object'},
        ),
      ],
      jsonMode: true,
    );

    expect(result.content, '想好了');
    expect(result.reasoning, '先看数据');
    expect(result.finishReason, 'tool_calls');
    expect(result.toolCalls.single.name, 'create_project');
    expect(result.toolCalls.single.arguments, '{"title":"新项目"}');
    expect(result.usage?.totalTokens, 18);

    expect(server.paths.single, '/v1/chat/completions');
    final body = server.bodies.single;
    expect(body['model'], 'fake-model');
    expect(body['temperature'], 0.3);
    expect(body['max_tokens'], 512);
    expect(body['response_format'], {'type': 'json_object'});
    expect(
      (body['tools'] as List).single['function']['name'],
      'create_project',
    );
    expect(body.containsKey('stream'), isFalse);
  });

  test('baseUrl 末尾斜杠与已含路径都能拼对端点', () async {
    final server = _Server((request) async {
      _json(request, {
        'choices': [
          {
            'message': {'content': 'ok'},
          },
        ],
      });
    });
    await server.start();
    addTearDown(server.close);

    final gateway = OpenAiCompatibleGateway();
    await gateway.complete(
      config: _config('${server.baseUrl}/'),
      apiKey: 'k',
      messages: const [AiMessage(role: AiRole.user, content: 'hi')],
    );
    await gateway.complete(
      config: _config('${server.baseUrl}/chat/completions'),
      apiKey: 'k',
      messages: const [AiMessage(role: AiRole.user, content: 'hi')],
    );

    expect(server.paths, ['/v1/chat/completions', '/v1/chat/completions']);
  });

  test('401 映射成鉴权错误并取 error.message', () async {
    final server = _Server((request) async {
      _json(request, {
        'error': {'message': 'Incorrect API key'},
      }, status: 401);
    });
    await server.start();
    addTearDown(server.close);

    final gateway = OpenAiCompatibleGateway();
    try {
      await gateway.complete(
        config: _config(server.baseUrl),
        apiKey: 'bad',
        messages: const [AiMessage(role: AiRole.user, content: 'hi')],
      );
      fail('应当抛出 AiException');
    } on AiException catch (error) {
      expect(error.kind, AiErrorKind.unauthorized);
      expect(error.statusCode, 401);
      expect(error.userMessage, 'API Key 无效或已过期，请到设置中检查');
      expect(error.message, 'Incorrect API key');
    }
  });

  test('500 的纯文本错误会被截断到 400 字', () async {
    final server = _Server((request) async {
      request.response
        ..statusCode = 500
        ..headers.contentType = ContentType.text
        ..write('x' * 600);
    });
    await server.start();
    addTearDown(server.close);

    final gateway = OpenAiCompatibleGateway();
    try {
      await gateway.complete(
        config: _config(server.baseUrl),
        apiKey: 'k',
        messages: const [AiMessage(role: AiRole.user, content: 'hi')],
      );
      fail('应当抛出 AiException');
    } on AiException catch (error) {
      expect(error.kind, AiErrorKind.server);
      expect(error.userMessage, 'AI 服务暂时不可用，请稍后再试');
      expect(error.message.length, 400);
    }
  });

  test('testConnection 走一次普通补全', () async {
    final server = _Server((request) async {
      _json(request, {
        'choices': [
          {
            'message': {'content': 'OK'},
          },
        ],
      });
    });
    await server.start();
    addTearDown(server.close);

    final gateway = OpenAiCompatibleGateway();
    await gateway.testConnection(config: _config(server.baseUrl), apiKey: 'k');

    expect(server.bodies.single['max_tokens'], 512);
    final messages = server.bodies.single['messages'] as List;
    expect(messages.single['content'], '只回复 OK');
  });

  test('流式请求遇到 500 产出可读失败事件', () async {
    final server = _Server((request) async {
      request.response
        ..statusCode = 500
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode({
            'error': {'message': '上游炸了'},
          }),
        );
    });
    await server.start();
    addTearDown(server.close);

    final gateway = OpenAiCompatibleGateway();
    final events = await gateway
        .stream(
          config: _config(server.baseUrl),
          apiKey: 'k',
          messages: const [AiMessage(role: AiRole.user, content: 'hi')],
        )
        .toList();

    final failure = events.whereType<AiFailure>().single;
    expect(failure.message, 'AI 服务暂时不可用，请稍后再试');
    expect(failure.statusCode, 500);
    expect(server.bodies.single['stream'], isTrue);
  });
}
