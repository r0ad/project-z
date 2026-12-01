import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diandian/core/app_events.dart';
import 'package:diandian/domain/models.dart';

import 'support/e2e_harness.dart';

/// 最小 WebDAV：只实现备份需要的 PUT/GET，校验 Basic Auth。
class _FakeWebDav {
  _FakeWebDav._(this._server);

  final HttpServer _server;
  String? uploaded;
  int puts = 0;

  static const user = 'e2e';
  static const password = 'e2e-pass';

  static Future<_FakeWebDav> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final fake = _FakeWebDav._(server);
    server.listen(fake._handle);
    return fake;
  }

  String get baseUrl => 'http://127.0.0.1:${_server.port}/dav/';

  Future<void> _handle(HttpRequest request) async {
    final expected =
        'Basic ${base64Encode(utf8.encode('$user:$password'))}';
    if (request.headers.value(HttpHeaders.authorizationHeader) != expected) {
      request.response.statusCode = HttpStatus.unauthorized;
      await request.response.close();
      return;
    }
    switch (request.method) {
      case 'PUT':
        uploaded = await utf8.decoder.bind(request).join();
        puts++;
        request.response.statusCode = HttpStatus.created;
      case 'GET':
        final body = uploaded;
        if (body == null) {
          request.response.statusCode = HttpStatus.notFound;
        } else {
          request.response.headers.contentType = ContentType.json;
          request.response.write(body);
        }
      case 'PROPFIND':
        request.response.statusCode = 207;
      default:
        request.response.statusCode = HttpStatus.methodNotAllowed;
    }
    await request.response.close();
  }

  Future<void> close() => _server.close(force: true);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('上传 WebDAV 备份后删库，再从云端恢复', (tester) async {
    final harness = await E2eHarness.create();
    final server = await _FakeWebDav.start();
    addTearDown(server.close);
    await tester.runAsync(
      () => harness.deps.projects.create(const ProjectDraft(title: '备份验证项目')),
    );
    await harness.pumpApp(tester, showWelcome: false);

    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    final backupEntry = find.text('备份与恢复');
    await tester.ensureVisible(backupEntry);
    await tester.tap(backupEntry);
    await harness.pumpUntil(tester, find.text('WebDAV 地址'));

    await tester.enterText(find.byType(TextField).at(0), server.baseUrl);
    await tester.enterText(find.byType(TextField).at(1), _FakeWebDav.user);
    await tester.enterText(find.byType(TextField).at(2), _FakeWebDav.password);
    await tester.tap(find.widgetWithText(FilledButton, '保存配置').first);
    await harness.pumpUntil(tester, find.text('WebDAV 配置已保存'));

    await tester.tap(find.widgetWithText(OutlinedButton, '上传备份').first);
    await harness.pumpUntil(tester, find.text('已上传到 WebDAV'));
    expect(server.uploaded, contains('备份验证项目'));
    expect(server.puts, 1);

    final projects = await tester.runAsync(() => harness.deps.projects.list());
    expect(projects, isNotEmpty);
    await tester.runAsync(
      () => harness.deps.projects.delete(projects!.single.id),
    );
    AppEvents.bump();
    await tester.pumpAndSettle();
    expect(
      await tester.runAsync(() => harness.deps.projects.list()),
      isEmpty,
    );

    await tester.tap(find.widgetWithText(OutlinedButton, '下载并恢复').first);
    await harness.pumpUntil(tester, find.text('从 WebDAV 恢复？'));
    await tester.tap(find.widgetWithText(FilledButton, '恢复'));
    await harness.pumpUntil(
      tester,
      find.textContaining('已从 WebDAV 恢复'),
      reason: '未看到恢复完成提示',
    );

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('项目'));
    await tester.pumpAndSettle();
    expect(find.text('备份验证项目'), findsOneWidget);
  });

  testWidgets('WebDAV 密码错误时提示认证失败且不替换数据', (tester) async {
    final harness = await E2eHarness.create();
    final server = await _FakeWebDav.start();
    addTearDown(server.close);
    await tester.runAsync(
      () => harness.deps.projects.create(const ProjectDraft(title: '不能被覆盖')),
    );
    await harness.pumpApp(tester, showWelcome: false);

    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    final backupEntry = find.text('备份与恢复');
    await tester.ensureVisible(backupEntry);
    await tester.tap(backupEntry);
    await harness.pumpUntil(tester, find.text('WebDAV 地址'));

    await tester.enterText(find.byType(TextField).at(0), server.baseUrl);
    await tester.enterText(find.byType(TextField).at(1), _FakeWebDav.user);
    await tester.enterText(find.byType(TextField).at(2), 'wrong-password');
    await tester.tap(find.widgetWithText(FilledButton, '保存配置').first);
    await harness.pumpUntil(tester, find.text('WebDAV 配置已保存'));

    await tester.tap(find.widgetWithText(OutlinedButton, '上传备份').first);
    await harness.pumpUntil(
      tester,
      find.text('WebDAV 认证失败，请检查用户名和密码'),
    );
    expect(server.uploaded, isNull);
    final projects = await tester.runAsync(() => harness.deps.projects.list());
    expect(projects!.map((p) => p.title), contains('不能被覆盖'));
  });
}
