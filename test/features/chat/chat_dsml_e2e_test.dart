import 'dart:convert';
import 'dart:io';

import 'package:diandian/app/app_dependencies.dart';
import 'package:diandian/data/ai/gateway.dart';
import 'package:diandian/data/ai/project_tools.dart';
import 'package:diandian/data/ai/service.dart';
import 'package:diandian/data/backup/backup_service.dart';
import 'package:diandian/data/backup/remote_backup.dart';
import 'package:diandian/data/local/app_database.dart';
import 'package:diandian/data/repositories/content_repositories.dart';
import 'package:diandian/data/repositories/project_repositories.dart';
import 'package:diandian/data/update/update_service.dart';
import 'package:diandian/domain/models.dart';
import 'package:diandian/domain/repositories.dart';
import 'package:diandian/features/chat/chat_cubit.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _Configs implements AiConfigRepository {
  _Configs(this.config);
  final AiConfig config;

  @override
  Future<AiConfig?> active() async => config;
  @override
  Future<List<AiConfig>> list() async => [config];
  @override
  Future<AiConfig> save(AiConfig config, {String? apiKey}) async => config;
  @override
  Future<void> setActive(String id) async {}
  @override
  Future<void> delete(String id) async {}
  @override
  Future<String?> readApiKey(String configId) async => 'sk-test';
}

class _Settings implements SettingsRepository {
  @override
  Future<String?> get(String key) async => null;
  @override
  Future<void> set(String key, String value) async {}
  @override
  Future<bool> getBool(String key, {bool defaultValue = false}) async =>
      defaultValue;
  @override
  Future<void> setBool(String key, bool value) async {}
}

class _Secrets implements SecretStore {
  @override
  Future<String?> read(String key) async => 'sk-test';
  @override
  Future<void> write(String key, String value) async {}
  @override
  Future<void> delete(String key) async {}
}

void main() {
  late HttpServer server;
  late AppDatabase db;
  late ChatCubit cubit;
  late DriftKnowledgeRepository knowledge;
  var requestCount = 0;

  setUpAll(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      requestCount++;
      await request.drain<void>();
      request.response.headers.contentType = ContentType(
        'text',
        'event-stream',
        charset: 'utf-8',
      );
      if (requestCount == 1) {
        const dsml =
            '好的，我来建。\n'
            '<||DSML|| calls>\n'
            '<||DSML|| invoke name="create_knowledge">\n'
            '<||DSML|| parameter name="title" string="true">账号定位</||DSML|| parameter>\n'
            '<||DSML|| parameter name="content" string="true">用一句话说清为谁解决什么</||DSML|| parameter>\n'
            '</||DSML|| invoke>\n'
            '</||DSML|| calls>';
        _writeChunk(request.response, {
          'choices': [
            {
              'delta': {'content': dsml},
            },
          ],
        });
      } else {
        _writeChunk(request.response, {
          'choices': [
            {
              'delta': {'content': '已经记下了。'},
            },
          ],
        });
      }
      request.response.write('data: [DONE]\n\n');
      await request.response.close();
    });
  });

  tearDownAll(() async {
    await server.close(force: true);
  });

  setUp(() async {
    requestCount = 0;
    db = AppDatabase(NativeDatabase.memory());
    final secrets = _Secrets();
    final settings = _Settings();
    final config = AiConfig(
      id: 'c1',
      name: 'local',
      providerKey: 'custom',
      baseUrl: 'http://127.0.0.1:${server.port}/v1',
      model: 'deepseek-flash',
      isActive: true,
      supportsTools: true,
      createdAt: 0,
      updatedAt: 0,
    );
    final ai = AiService(
      gateway: OpenAiCompatibleGateway(),
      configs: _Configs(config),
      secrets: secrets,
      settings: settings,
    );
    final projects = DriftProjectRepository(db);
    knowledge = DriftKnowledgeRepository(db);
    final deps = AppDependencies(
      database: db,
      projects: projects,
      milestones: DriftMilestoneRepository(db),
      logs: DriftLogRepository(db),
      insights: DriftInsightRepository(db),
      knowledge: knowledge,
      chats: DriftChatRepository(db),
      aiConfigs: _Configs(config),
      settings: settings,
      stats: DriftStatsRepository(db),
      toolCalls: DriftToolAuditRepository(db),
      secrets: secrets,
      ai: ai,
      projectTools: ProjectTools(
        projects: projects,
        milestones: DriftMilestoneRepository(db),
        logs: DriftLogRepository(db),
        insights: DriftInsightRepository(db),
        knowledge: knowledge,
      ),
      backup: BackupService(db),
      webdav: WebDavService(settings: settings, secrets: secrets),
      gitcode: GitCodeService(settings: settings, secrets: secrets),
      updates: UpdateService(settings: settings),
    );
    cubit = ChatCubit(deps);
  });

  tearDown(() async {
    await cubit.close();
    await db.close();
  });

  test('真实 SSE 链路上 DSML 建知识：确认卡 → 执行 → 落库', () async {
    await cubit.send('帮我建一条账号定位知识');

    expect(cubit.state.pendingTools, hasLength(1));
    expect(cubit.state.pendingTools.single.summary, contains('账号定位'));
    final visible = [
      ...cubit.state.messages.map((m) => m.content),
      if (cubit.state.streamingText.isNotEmpty) cubit.state.streamingText,
    ].join('\n');
    expect(visible, isNot(contains('DSML')));
    expect(visible, isNot(contains('<||')));
    expect(requestCount, 1);

    await cubit.confirmPending();

    expect(requestCount, 2);
    final entries = await knowledge.list();
    expect(entries, hasLength(1));
    expect(entries.single.title, '账号定位');
    final text = cubit.state.messages.map((m) => m.content).join('\n');
    expect(text, contains('已经记下了。'));

    final audits = await db.select(db.aiToolCalls).get();
    expect(audits.single.status, 'completed');
  });
}

void _writeChunk(HttpResponse response, Map<String, dynamic> payload) {
  response.write('data: ${jsonEncode(payload)}\n\n');
}
