import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/e2e_harness.dart';

/// AI 鉴权与限流错误端到端：401 提示改 Key，429 提示稍后再试，都不重试。
///
/// 运行：`flutter test integration_test/ai_error_branches_test.dart -d windows`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('API Key 无效时提示改 Key 且不创建项目', (tester) async {
    await _expectError(
      tester,
      status: HttpStatus.unauthorized,
      message: 'API Key 无效或已过期，请到设置中检查',
    );
  });

  testWidgets('请求被限流时提示稍后再试且不创建项目', (tester) async {
    await _expectError(
      tester,
      status: HttpStatus.tooManyRequests,
      message: '请求过于频繁或额度不足，请稍后再试',
    );
  });
}

Future<void> _expectError(
  WidgetTester tester, {
  required int status,
  required String message,
}) async {
  final server = await _StatusServer.start(status);
  final harness = await E2eHarness.create();
  await harness.useLocalAi(server.uri.toString());
  addTearDown(server.close);
  await harness.pumpApp(tester);
  await tester.tap(find.text('进入点点'));
  await tester.pumpAndSettle();

  await tester.tap(find.text('项目').last);
  await tester.pumpAndSettle();
  final create = find.text('创建第一个项目');
  if (create.evaluate().isNotEmpty) {
    await tester.tap(create);
  } else {
    await tester.tap(find.widgetWithText(FloatingActionButton, '新建项目'));
  }
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, '错误分支项目');

  await harness.pumpUntil(tester, find.text('AI 帮我拆目标'));
  final generate = find.text('AI 帮我拆目标');
  await tester.ensureVisible(generate);
  await tester.pumpAndSettle();
  await tester.tap(generate);
  await harness.pumpUntil(tester, find.textContaining(message));

  expect(server.requests, 1);
  expect(await harness.deps.projects.list(), isEmpty);
}

/// 固定返回某个错误状态码的假网关。
class _StatusServer {
  _StatusServer._(this._server, this.status);

  final HttpServer _server;
  final int status;
  int requests = 0;

  Uri get uri => Uri.parse('http://127.0.0.1:${_server.port}/v1');

  static Future<_StatusServer> start(int status) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final fake = _StatusServer._(server, status);
    server.listen((request) async {
      await utf8.decoder.bind(request).join();
      fake.requests += 1;
      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..add(utf8.encode('{"error":{"message":"e2e"}}'));
      await request.response.close();
    });
    return fake;
  }

  Future<void> close() => _server.close(force: true);
}
