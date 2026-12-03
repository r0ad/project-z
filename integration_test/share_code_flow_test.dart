import 'dart:convert';
import 'dart:io';

import 'package:diandian/data/ai/share_code.dart';
import 'package:diandian/domain/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/e2e_harness.dart';

/// 分享码端到端：生成 → 删除配置 → 导入 → 设为当前 → 真发一次请求验证 Key。
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late E2eHarness harness;
  late HttpServer server;
  final authHeaders = <String?>[];

  setUp(() async {
    harness = await E2eHarness.create();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      await request.drain<void>();
      authHeaders.add(request.headers.value(HttpHeaders.authorizationHeader));
      request.response.headers.contentType = ContentType(
        'text',
        'event-stream',
        charset: 'utf-8',
      );
      request.response.add(
        utf8.encode(
          'data: {"choices":[{"delta":{"content":"导入的配置可用。"}}]}\n\n',
        ),
      );
      request.response.add(utf8.encode('data: [DONE]\n\n'));
      await request.response.close();
    });
  });

  tearDown(() async {
    await harness.dispose();
    await server.close(force: true);
  });

  testWidgets('分享码生成、导入后可以直接对话', (tester) async {
    final deps = harness.deps;
    await deps.aiConfigs.save(
      AiConfig(
        id: 'share-source',
        name: '分享用配置',
        providerKey: 'custom',
        baseUrl: 'http://127.0.0.1:${server.port}/v1',
        model: 'share-model',
        temperature: 0.5,
        maxTokens: 2048,
        timeoutSeconds: 60,
        isActive: true,
        supportsTools: false,
        supportsStream: true,
        createdAt: 1,
        updatedAt: 1,
      ),
      apiKey: 'sk-e2e-share-9876',
    );

    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();

    // 生成分享码。
    await harness.pumpUntil(tester, find.text('分享用配置'));
    await tester.scrollUntilVisible(
      find.widgetWithText(TextButton, '分享'),
      200,
    );
    await tester.tap(find.widgetWithText(TextButton, '分享'));
    await harness.pumpUntil(
      tester,
      find.textContaining('包含这套配置的 API Key'),
    );
    await harness.pumpUntil(tester, find.byType(SelectableText));
    final code = tester
        .widget<SelectableText>(find.byType(SelectableText))
        .data!;
    expect(code.startsWith('DD1-'), isTrue);
    await tester.tap(find.widgetWithText(FilledButton, '复制'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, '关闭'));
    await tester.pumpAndSettle();

    // 删除本机配置，回到空态。
    await tester.tap(find.widgetWithText(TextButton, '删除'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '删除'));
    await tester.pumpAndSettle();
    expect(find.text('还没有 AI 配置'), findsOneWidget);

    // 导入刚才的分享码。
    await tester.tap(find.text('用分享码导入'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), code);
    await harness.hideKeyboard(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, '导入'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('导入这套配置？'), findsOneWidget);
    expect(find.text('模型：share-model'), findsOneWidget);
    expect(find.textContaining('••••9876'), findsOneWidget);
    await tester.tap(find.text('导入并设为当前'));
    await harness.pumpUntilGone(tester, find.text('导入这套配置？'));
    await tester.pumpAndSettle();
    expect(find.text('分享用配置'), findsOneWidget);
    expect(find.text('使用中'), findsOneWidget);

    // 导入的 Key 真的能发请求。
    await tester.tap(find.text('今日'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('问问点点'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '你好');
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await harness.pumpUntil(tester, find.text('导入的配置可用。'));

    expect(authHeaders, contains('Bearer sk-e2e-share-9876'));
    final configs = await deps.aiConfigs.list();
    expect(configs, hasLength(1));
    expect(configs.single.isActive, isTrue);
    expect(await deps.aiConfigs.readApiKey(configs.single.id), 'sk-e2e-share-9876');
  });

  testWidgets('过期分享码给出日期且不写入配置', (tester) async {
    final now = DateTime.now().toUtc();
    final code = encodeShareCode(
      ShareCodePayload(
        name: '过期配置',
        providerKey: 'custom',
        baseUrl: 'https://example.com/v1',
        model: 'expired-model',
        temperature: 0.7,
        maxTokens: 1024,
        timeoutSeconds: 30,
        supportsTools: true,
        supportsStream: true,
        apiKey: 'sk-expired',
        issuedAt: now.subtract(const Duration(days: 3)),
        expiresAt: now.subtract(const Duration(days: 1)),
      ),
    );

    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('用分享码导入'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), code);
    await harness.hideKeyboard(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, '导入'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('分享码已于'), findsOneWidget);
    expect(await harness.deps.aiConfigs.list(), isEmpty);
  });

  testWidgets('导入冲突时选择新建会保留本机配置', (tester) async {
    final deps = harness.deps;
    final baseUrl = 'http://127.0.0.1:${server.port}/v1';
    await deps.aiConfigs.save(
      AiConfig(
        id: 'existing',
        name: '本机已有',
        providerKey: 'custom',
        baseUrl: baseUrl,
        model: 'share-model',
        temperature: 0.5,
        maxTokens: 2048,
        timeoutSeconds: 60,
        isActive: true,
        supportsTools: true,
        supportsStream: true,
        createdAt: 1,
        updatedAt: 1,
      ),
      apiKey: 'sk-existing',
    );
    final code = encodeShareCode(
      ShareCodePayload(
        name: '朋友的同名配置',
        providerKey: 'custom',
        baseUrl: baseUrl,
        model: 'share-model',
        temperature: 0.9,
        maxTokens: 4096,
        timeoutSeconds: 90,
        supportsTools: false,
        supportsStream: true,
        apiKey: 'sk-imported',
        issuedAt: DateTime.now().toUtc(),
        expiresAt: null,
      ),
    );

    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的'));
    await harness.pumpUntil(tester, find.text('本机已有'));

    await tester.tap(find.widgetWithText(TextButton, '导入').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), code);
    await harness.hideKeyboard(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, '导入'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('已经有这套配置'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, '新建一份'));
    await tester.pumpAndSettle();
    expect(find.text('导入这套配置？'), findsOneWidget);
    await tester.tap(find.text('导入并设为当前'));
    await harness.pumpUntilGone(tester, find.text('导入这套配置？'));
    await tester.pumpAndSettle();

    final configs = await deps.aiConfigs.list();
    expect(configs, hasLength(2));
    expect(configs.where((c) => c.id == 'existing'), hasLength(1));
    final imported = configs.firstWhere((c) => c.id != 'existing');
    expect(imported.temperature, 0.9);
    expect(await deps.aiConfigs.readApiKey(imported.id), 'sk-imported');
  });

  testWidgets('导入冲突时选择覆盖会保留本机配置并替换 Key', (tester) async {
    final deps = harness.deps;
    final baseUrl = 'http://127.0.0.1:${server.port}/v1';
    await deps.aiConfigs.save(
      AiConfig(
        id: 'existing',
        name: '本机已有',
        providerKey: 'custom',
        baseUrl: baseUrl,
        model: 'share-model',
        temperature: 0.5,
        maxTokens: 2048,
        timeoutSeconds: 60,
        isActive: true,
        supportsTools: true,
        supportsStream: true,
        createdAt: 1,
        updatedAt: 1,
      ),
      apiKey: 'sk-existing',
    );
    final code = encodeShareCode(
      ShareCodePayload(
        name: '朋友的配置',
        providerKey: 'custom',
        baseUrl: baseUrl,
        model: 'share-model',
        temperature: 0.9,
        maxTokens: 4096,
        timeoutSeconds: 90,
        supportsTools: false,
        supportsStream: true,
        apiKey: 'sk-imported',
        issuedAt: DateTime.now().toUtc(),
        expiresAt: null,
      ),
    );

    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的'));
    await harness.pumpUntil(tester, find.text('本机已有'));

    await tester.tap(find.widgetWithText(TextButton, '导入').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), code);
    await harness.hideKeyboard(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, '导入'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '覆盖'));
    await tester.pumpAndSettle();

    expect(find.text('导入这套配置？'), findsOneWidget);
    await tester.tap(find.text('导入并设为当前'));
    await harness.pumpUntilGone(tester, find.text('导入这套配置？'));
    await tester.pumpAndSettle();

    final configs = await deps.aiConfigs.list();
    expect(configs, hasLength(1));
    final config = configs.single;
    expect(config.id, 'existing');
    expect(config.name, '本机已有');
    expect(config.createdAt, 1);
    expect(config.temperature, 0.9);
    expect(config.maxTokens, 4096);
    expect(await deps.aiConfigs.readApiKey('existing'), 'sk-imported');
  });

  testWidgets('分享码可以选永久有效期', (tester) async {
    final deps = harness.deps;
    await deps.aiConfigs.save(
      AiConfig(
        id: 'forever',
        name: '永久分享',
        providerKey: 'custom',
        baseUrl: 'https://example.com/v1',
        model: 'forever-model',
        temperature: 0.7,
        maxTokens: 1024,
        timeoutSeconds: 30,
        isActive: true,
        supportsTools: true,
        supportsStream: true,
        createdAt: 1,
        updatedAt: 1,
      ),
      apiKey: 'sk-forever',
    );

    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的'));
    await harness.pumpUntil(tester, find.text('永久分享'));

    await tester.tap(find.widgetWithText(TextButton, '分享').first);
    await harness.pumpUntil(tester, find.byType(SelectableText));

    await tester.tap(find.byType(DropdownButtonFormField<ShareTtl>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('永久').last);
    await tester.pumpAndSettle();
    await harness.pumpUntil(tester, find.byType(SelectableText));

    final code = tester.widget<SelectableText>(find.byType(SelectableText)).data!;
    expect(code, startsWith('DD1-'));
    final payload = decodeShareCode(code);
    expect(payload.expiresAt, isNull);
    expect(payload.apiKey, 'sk-forever');
  });

  testWidgets('没有 API Key 的配置不能生成分享码', (tester) async {
    final deps = harness.deps;
    await deps.aiConfigs.save(
      AiConfig(
        id: 'missing-key',
        name: '缺 Key 配置',
        providerKey: 'custom',
        baseUrl: 'https://example.com/v1',
        model: 'missing-model',
        temperature: 0.7,
        maxTokens: 1024,
        timeoutSeconds: 30,
        isActive: true,
        supportsTools: true,
        supportsStream: true,
        createdAt: 1,
        updatedAt: 1,
      ),
      apiKey: 'sk-will-be-removed',
    );
    await deps.secrets.delete('ai_key_missing-key');

    await harness.pumpApp(tester);
    await tester.tap(find.text('进入点点'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的'));
    await harness.pumpUntil(tester, find.text('缺 Key 配置'));

    await tester.tap(find.widgetWithText(TextButton, '分享').first);
    await tester.pumpAndSettle();

    expect(find.textContaining('没有保存 API Key'), findsOneWidget);
    expect(find.byType(SelectableText), findsNothing);
  });
}
