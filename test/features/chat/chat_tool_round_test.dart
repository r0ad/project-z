import 'package:diandian/app/app_dependencies.dart';
import 'package:diandian/data/ai/gateway.dart';
import 'package:diandian/data/ai/project_tools.dart';
import 'package:diandian/data/ai/service.dart';
import 'package:diandian/data/ai/types.dart';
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

class _Gateway implements AiGateway {
  _Gateway(this.rounds);

  final List<List<AiStreamEvent>> rounds;
  int calls = 0;
  List<AiToolDefinition>? lastTools;
  List<AiMessage> lastMessages = const [];

  @override
  Future<AiCompletion> complete({
    required AiConfig config,
    required String apiKey,
    required List<AiMessage> messages,
    List<AiToolDefinition>? tools,
    bool jsonMode = false,
    dynamic cancelToken,
  }) async => throw UnimplementedError();

  @override
  Stream<AiStreamEvent> stream({
    required AiConfig config,
    required String apiKey,
    required List<AiMessage> messages,
    List<AiToolDefinition>? tools,
  }) {
    lastTools = tools;
    lastMessages = messages;
    final events = rounds[calls++];
    return Stream<AiStreamEvent>.fromIterable(events);
  }

  @override
  Future<void> testConnection({
    required AiConfig config,
    required String apiKey,
  }) async {}
}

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

AiConfig _config({bool supportsTools = true}) => AiConfig(
  id: 'c1',
  name: 'test',
  providerKey: 'deepseek',
  baseUrl: 'https://example.com/v1',
  model: 'deepseek-flash',
  isActive: true,
  supportsTools: supportsTools,
  createdAt: 0,
  updatedAt: 0,
);

String _dsmlBlock(String name, Map<String, dynamic> args) {
  final buffer = StringBuffer('<||DSML|| calls>\n')
    ..writeln('<||DSML|| invoke name="$name">');
  args.forEach((key, value) {
    final isString = value is String;
    buffer.writeln(
      '<||DSML|| parameter name="$key" string="$isString">$value'
      '</||DSML|| parameter>',
    );
  });
  buffer
    ..writeln('</||DSML|| invoke>')
    ..writeln('</||DSML|| calls>');
  return buffer.toString();
}

void main() {
  late AppDatabase db;
  late _Gateway gateway;
  late ChatCubit cubit;
  late DriftChatRepository chatsRepo;

  Future<void> build(List<List<AiStreamEvent>> rounds, {bool supportsTools = true}) async {
    db = AppDatabase(NativeDatabase.memory());
    gateway = _Gateway(rounds);
    final secrets = _Secrets();
    final settings = _Settings();
    final configs = _Configs(_config(supportsTools: supportsTools));
    final ai = AiService(
      gateway: gateway,
      configs: configs,
      secrets: secrets,
      settings: settings,
    );
    chatsRepo = DriftChatRepository(db);
    final projects = DriftProjectRepository(db);
    final tools = ProjectTools(
      projects: projects,
      milestones: DriftMilestoneRepository(db),
      logs: DriftLogRepository(db),
      insights: DriftInsightRepository(db),
      knowledge: DriftKnowledgeRepository(db),
    );
    final deps = AppDependencies(
      database: db,
      projects: projects,
      milestones: DriftMilestoneRepository(db),
      logs: DriftLogRepository(db),
      insights: DriftInsightRepository(db),
      knowledge: DriftKnowledgeRepository(db),
      chats: chatsRepo,
      aiConfigs: configs,
      settings: settings,
      stats: DriftStatsRepository(db),
      toolCalls: DriftToolAuditRepository(db),
      secrets: secrets,
      ai: ai,
      projectTools: tools,
      backup: BackupService(db),
      webdav: WebDavService(settings: settings, secrets: secrets),
      gitcode: GitCodeService(settings: settings, secrets: secrets),
      updates: UpdateService(settings: settings),
    );
    cubit = ChatCubit(deps);
  }

  tearDown(() async {
    await cubit.close();
    await db.close();
  });

  test('流式中断时保留已生成文本并提示', () async {
    await build([
      [
        const AiTextDelta('我正在整理'),
        const AiFinished(finishReason: 'incomplete'),
      ],
    ]);

    await cubit.send('整理一下');

    final text = cubit.state.messages.map((m) => m.content).join('\n');
    expect(text, contains('我正在整理'));
    expect(cubit.state.error, contains('连接中断'));
    expect(cubit.state.sending, isFalse);
  });

  test('重新生成替换半截回答且不重复用户消息', () async {
    await build([
      [
        const AiTextDelta('我正在整理'),
        const AiFinished(finishReason: 'incomplete'),
      ],
      [
        const AiTextDelta('整理好了。'),
        const AiFinished(finishReason: 'stop'),
      ],
    ]);

    await cubit.send('整理一下');
    expect(cubit.state.interrupted, isTrue);

    await cubit.retryInterrupted();

    expect(cubit.state.interrupted, isFalse);
    expect(cubit.state.error, isNull);
    expect(
      cubit.state.messages.map((m) => m.content).toList(),
      ['整理一下', '整理好了。'],
    );
    final stored = await chatsRepo.messages(cubit.state.conversationId!);
    expect(stored.map((m) => m.content).toList(), ['整理一下', '整理好了。']);
    expect(gateway.calls, 2);
  });

  test('DSML 回退执行只读工具，标记不进正文', () async {
    await build([
      [
        AiTextDelta(
          '我先看看项目。\n${_dsmlBlock('list_projects', {'limit': 5})}',
        ),
      ],
      [const AiTextDelta('你有 0 个项目。')],
    ]);

    await cubit.send('看看我的项目');

    final text = cubit.state.messages.map((m) => m.content).join('\n');
    expect(text, contains('你有 0 个项目。'));
    expect(text, isNot(contains('DSML')));
    expect(text, isNot(contains('<||')));
    expect(gateway.calls, 2);
    expect(
      gateway.lastMessages.any((m) => (m.toolCalls ?? const []).isNotEmpty),
      isTrue,
    );

    final audits = await db.select(db.aiToolCalls).get();
    expect(audits, hasLength(1));
    expect(audits.single.status, 'completed');
  });

  test('原生调用与 DSML 重复时只保留原生一条并生成待确认', () async {
    await build([
      [
        AiTextDelta(_dsmlBlock('create_knowledge', {'title': '账号定位'})),
        const AiToolDelta(
          index: 0,
          id: 'call_1',
          name: 'create_knowledge',
          arguments: '{"title":"账号定位"}',
        ),
      ],
    ]);

    await cubit.send('建一条知识');

    expect(gateway.calls, 1);
    expect(cubit.state.pendingTools, hasLength(1));
    expect(cubit.state.pendingTools.single.call.id, 'call_1');
    final text = cubit.state.messages.map((m) => m.content).join('\n');
    expect(text, isNot(contains('DSML')));

    final audits = await db.select(db.aiToolCalls).get();
    expect(audits, hasLength(1));
    expect(audits.single.status, 'pending');
  });

  test('未知 DSML 工具按条丢弃并给可读错误，不落原文', () async {
    await build([
      [
        AiTextDelta(
          _dsmlBlock('drop_table', {'name': 'projects'}),
        ),
      ],
    ]);

    await cubit.send('删表');

    expect(cubit.state.pendingTools, isEmpty);
    expect(cubit.state.error, contains('不支持的工具：drop_table'));
    final text = cubit.state.messages.map((m) => m.content).join('\n');
    expect(text, isNot(contains('<||')));
    expect(text, isNot(contains('DSML')));
  });

  test('supportsTools=false 时不发送工具并提示', () async {
    await build(
      [
        [const AiTextDelta('你好，我是点点。')],
      ],
      supportsTools: false,
    );

    await cubit.send('你好');

    expect(gateway.lastTools, isNull);
    final text = cubit.state.messages.map((m) => m.content).join('\n');
    expect(text, contains('当前供应商未开启工具调用'));
  });
}
