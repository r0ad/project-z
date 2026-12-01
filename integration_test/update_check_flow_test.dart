import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/e2e_harness.dart';

/// 覆盖「设置 → 检查更新」：清单可注入、有更新时弹对话框、无更新时给提示、地址失效时给可读错误。
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('清单有新版本时弹出更新说明', (tester) async {
    final server = await _FakeManifest.start(
      status: 200,
      body: jsonEncode({
        'version': '9.9.9',
        'notes': '## 端到端更新说明\n\n- 修复了一个只有真实路由才暴露的问题',
        'pageUrl': 'https://example.com/release',
        'downloads': {'windowsSetup': 'https://example.com/setup.exe'},
      }),
    );
    final harness = await E2eHarness.create();
    addTearDown(() async {
      await harness.dispose();
      await server.close();
    });
    await harness.deps.settings.set('update_manifest_url', server.url);

    await _openSettings(tester, harness);
    await _tapCheckUpdate(tester);

    await harness.pumpUntil(tester, find.text('发现新版本 9.9.9'));
    expect(find.textContaining('只有真实路由才暴露的问题'), findsOneWidget);
    expect(find.text('前往下载'), findsOneWidget);

    await tester.tap(find.text('稍后'));
    await tester.pumpAndSettle();
    expect(find.text('发现新版本 9.9.9'), findsNothing);
    expect(server.requestCount, 1);
  });

  testWidgets('清单版本更旧时提示已是最新', (tester) async {
    final server = await _FakeManifest.start(
      status: 200,
      body: jsonEncode({'version': '0.0.1', 'notes': '旧版本'}),
    );
    final harness = await E2eHarness.create();
    addTearDown(() async {
      await harness.dispose();
      await server.close();
    });
    await harness.deps.settings.set('update_manifest_url', server.url);

    await _openSettings(tester, harness);
    await _tapCheckUpdate(tester);

    await harness.pumpUntil(tester, find.text('已经是最新版本'));
    expect(find.text('发现新版本 0.0.1'), findsNothing);
  });

  testWidgets('清单地址 404 时给可读错误', (tester) async {
    final server = await _FakeManifest.start(
      status: 404,
      body: jsonEncode({'message': 'not found'}),
    );
    final harness = await E2eHarness.create();
    addTearDown(() async {
      await harness.dispose();
      await server.close();
    });
    await harness.deps.settings.set('update_manifest_url', server.url);

    await _openSettings(tester, harness);
    await _tapCheckUpdate(tester);

    await harness.pumpUntil(tester, find.text('更新地址不存在'));
  });
}

Future<void> _openSettings(WidgetTester tester, E2eHarness harness) async {
  await harness.pumpApp(tester);
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('进入点点'));
  await tester.tap(find.text('进入点点'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('我的'));
  await tester.pumpAndSettle();
}

Future<void> _tapCheckUpdate(WidgetTester tester) async {
  final tile = find.text('检查更新');
  await tester.scrollUntilVisible(tile, 250);
  await tester.pumpAndSettle();
  await tester.tap(tile);
  await tester.pump();
}

class _FakeManifest {
  _FakeManifest._(this._server, this.status, this.body)
    : url = 'http://127.0.0.1:${_server.port}/version.json';

  final HttpServer _server;
  final int status;
  final String body;
  final String url;
  int requestCount = 0;

  static Future<_FakeManifest> start({
    required int status,
    required String body,
  }) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final fake = _FakeManifest._(server, status, body);
    fake._listen();
    return fake;
  }

  void _listen() {
    _server.listen((request) async {
      requestCount++;
      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..add(utf8.encode(body));
      await request.response.close();
    });
  }

  Future<void> close() => _server.close(force: true);
}
