import 'package:diandian/app/app_dependencies.dart';
import 'package:diandian/domain/models.dart';
import 'package:diandian/domain/repositories.dart';

class FakeConfigs implements AiConfigRepository {
  FakeConfigs([List<AiConfig>? initial]) : configs = [...?initial];

  final List<AiConfig> configs;
  final Map<String, String> keys = {};
  String? activated;

  @override
  Future<List<AiConfig>> list() async => List.unmodifiable(configs);

  @override
  Future<AiConfig?> active() async =>
      configs.where((c) => c.isActive).firstOrNull;

  @override
  Future<AiConfig> save(AiConfig config, {String? apiKey}) async {
    if (config.isActive) {
      for (var i = 0; i < configs.length; i++) {
        configs[i] = configs[i].copyWith(isActive: false);
      }
    }
    final index = configs.indexWhere((c) => c.id == config.id);
    if (index >= 0) {
      configs[index] = config;
    } else {
      configs.add(config);
    }
    if (apiKey != null && apiKey.isNotEmpty) {
      keys[config.storageKey] = apiKey;
    }
    return config;
  }

  @override
  Future<void> setActive(String id) async {
    activated = id;
  }

  @override
  Future<void> delete(String id) async {
    configs.removeWhere((c) => c.id == id);
  }

  @override
  Future<String?> readApiKey(String configId) async => keys['ai_key_$configId'];
}

class FakeSettings implements SettingsRepository {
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

class FakeDeps implements AppDependencies {
  FakeDeps(this.aiConfigs);

  @override
  final AiConfigRepository aiConfigs;

  @override
  final SettingsRepository settings = FakeSettings();

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
    'not used in settings share-code tests: ${invocation.memberName}',
  );
}



AiConfig seedConfig({String id = 'local', String name = '本机配置'}) => AiConfig(
  id: id,
  name: name,
  providerKey: 'deepseek',
  baseUrl: 'https://api.deepseek.com/v1',
  model: 'deepseek-chat',
  temperature: 0.5,
  maxTokens: 2048,
  timeoutSeconds: 60,
  isActive: true,
  supportsTools: true,
  supportsStream: true,
  createdAt: 1000,
  updatedAt: 1000,
);
