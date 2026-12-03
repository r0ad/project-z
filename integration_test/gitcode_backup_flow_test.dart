import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diandian/core/app_events.dart';
import 'package:diandian/domain/models.dart';

import 'support/e2e_harness.dart';

/// 最小 GitCode OpenAPI v5：只实现备份用到的 contents 与 branches 两个接口。
class _FakeGitCode {
  _FakeGitCode._(this._server);

  final HttpServer _server;
  String? content;
  String? sha;
  int writes = 0;

  static const token = 'e2e-token';
  static const repo = 'e2e/repo';
  static const branch = 'main';
  static const path = 'diandian/backup.json';

  static Future<_FakeGitCode> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final fake = _FakeGitCode._(server);
    server.listen(fake._handle);
    return fake;
  }

  String get apiBase => 'http://127.0.0.1:${_server.port}/api/v5';

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    if (request.headers.value(HttpHeaders.authorizationHeader) !=
        'Bearer $token') {
      response.statusCode = HttpStatus.unauthorized;
      response.headers.contentType = ContentType.json;
      response.write('{"message":"Unauthorized"}');
      await response.close();
      return;
    }
    response.headers.contentType = ContentType.json;
    final route = request.uri.path;
    final contentsRoute = '/api/v5/repos/$repo/contents/$path';
    final branchRoute = '/api/v5/repos/$repo/branches/$branch';

    if (route == branchRoute && request.method == 'GET') {
      response.write('{"name":"$branch"}');
    } else if (route == contentsRoute && request.method == 'GET') {
      final body = content;
      if (body == null) {
        response.statusCode = HttpStatus.notFound;
        response.write('{"message":"not found"}');
      } else {
        response.write(
          jsonEncode({'content': base64Encode(utf8.encode(body)), 'sha': sha}),
        );
      }
    } else if (route == contentsRoute &&
        (request.method == 'PUT' || request.method == 'POST')) {
      final payload = jsonDecode(await utf8.decoder.bind(request).join());
      content = utf8.decode(base64Decode(payload['content'] as String));
      sha = 'sha-${++writes}';
      response.write(
        jsonEncode({
          'content': {'sha': sha},
        }),
      );
    } else {
      response.statusCode = HttpStatus.notFound;
      response.write('{"message":"not found"}');
    }
    await response.close();
  }

  Future<void> close() => _server.close(force: true);
}

Future<void> _openBackupPage(WidgetTester tester, E2eHarness harness) async {
  await harness.pumpApp(tester, showWelcome: false);
  await tester.tap(find.text('我的'));
  await tester.pumpAndSettle();
  final entry = find.text('备份与恢复');
  await tester.ensureVisible(entry);
  await tester.tap(entry);
  await harness.pumpUntil(tester, find.text('仓库'));
}

Future<void> _fillGitCode(WidgetTester tester, {required String token}) async {
  await tester.enterText(
    find.widgetWithText(TextField, '仓库'),
    _FakeGitCode.repo,
  );
  await tester.enterText(
    find.widgetWithText(TextField, '文件路径'),
    _FakeGitCode.path,
  );
  final tokenField = find.widgetWithText(TextField, 'Token');
  await tester.ensureVisible(tokenField);
  await tester.enterText(tokenField, token);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('上传 GitCode 备份后删库，再从云端恢复', (tester) async {
    final server = await _FakeGitCode.start();
    addTearDown(server.close);
    final harness = await E2eHarness.create(gitcodeApiBase: server.apiBase);
    await tester.runAsync(
      () => harness.deps.projects.create(
        const ProjectDraft(title: 'GitCode 备份项目'),
      ),
    );
    await _openBackupPage(tester, harness);

    await _fillGitCode(tester, token: _FakeGitCode.token);
    await harness.hideKeyboard(tester);
    await tester.tap(find.widgetWithText(FilledButton, '保存配置').last);
    await harness.pumpUntil(tester, find.text('GitCode 配置已保存'));

    // SnackBar 会盖住下方的按钮，等它消失再点，否则全量跑时容易点空。
    await harness.pumpUntilGone(tester, find.text('GitCode 配置已保存'));
    final testConn = find.widgetWithText(OutlinedButton, '测试连接').last;
    await tester.ensureVisible(testConn);
    await tester.pumpAndSettle();
    await tester.tap(testConn);
    await harness.pumpUntil(tester, find.text('GitCode 连接成功'));

    await harness.pumpUntilGone(tester, find.text('GitCode 连接成功'));
    final upload = find.widgetWithText(OutlinedButton, '上传备份').last;
    await tester.ensureVisible(upload);
    await tester.pumpAndSettle();
    await tester.tap(upload);
    await harness.pumpUntil(tester, find.text('已上传到 GitCode'));
    expect(server.content, contains('GitCode 备份项目'));
    expect(server.writes, 1);

    final projects = await tester.runAsync(() => harness.deps.projects.list());
    await tester.runAsync(
      () => harness.deps.projects.delete(projects!.single.id),
    );
    AppEvents.bump();
    await tester.pumpAndSettle();
    expect(await tester.runAsync(() => harness.deps.projects.list()), isEmpty);

    await tester.tap(find.widgetWithText(OutlinedButton, '下载并恢复').last);
    await harness.pumpUntil(tester, find.text('从 GitCode 恢复？'));
    await tester.tap(find.widgetWithText(FilledButton, '覆盖恢复'));
    await harness.pumpUntil(
      tester,
      find.textContaining('GitCode 已恢复'),
      reason: '未看到 GitCode 恢复完成提示',
    );

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('项目'));
    await tester.pumpAndSettle();
    expect(find.text('GitCode 备份项目'), findsOneWidget);
  });

  testWidgets('Token 无效时上传给出可读错误且不写远端', (tester) async {
    final server = await _FakeGitCode.start();
    addTearDown(server.close);
    final harness = await E2eHarness.create(gitcodeApiBase: server.apiBase);
    await tester.runAsync(
      () => harness.deps.projects.create(const ProjectDraft(title: '不会上传的项目')),
    );
    await _openBackupPage(tester, harness);

    await _fillGitCode(tester, token: 'bad-token');
    await harness.hideKeyboard(tester);
    await tester.tap(find.widgetWithText(FilledButton, '保存配置').last);
    await harness.pumpUntil(tester, find.text('GitCode 配置已保存'));

    await harness.pumpUntilGone(tester, find.text('GitCode 连接成功'));
    final upload = find.widgetWithText(OutlinedButton, '上传备份').last;
    await tester.ensureVisible(upload);
    await tester.pumpAndSettle();
    await tester.tap(upload);
    await harness.pumpUntil(
      tester,
      find.textContaining('GitCode Token 无效或已过期'),
    );
    expect(server.content, isNull);
    expect(server.writes, 0);
  });
}
