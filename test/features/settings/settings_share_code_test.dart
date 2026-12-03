import 'package:diandian/data/ai/share_code.dart';
import 'package:diandian/features/settings/settings_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  test('生成分享码会读取 Key 并带上有效期', () async {
    final configs = FakeConfigs([seedConfig()])
      ..keys['ai_key_local'] = 'sk-local-secret';
    final cubit = SettingsCubit(FakeDeps(configs));
    await cubit.load();

    final code = await cubit.createShareCode('local', ShareTtl.day7);
    expect(code.startsWith('DD1-'), isTrue);

    final payload = decodeShareCode(code);
    expect(payload.model, 'deepseek-chat');
    expect(payload.apiKey, 'sk-local-secret');
    expect(payload.temperature, 0.5);
    expect(payload.maxTokens, 2048);
    expect(payload.expiresAt, isNotNull);
    expect(
      payload.expiresAt!.difference(payload.issuedAt).inDays,
      ShareTtl.day7.duration!.inDays,
    );
  });

  test('没有保存 Key 时拒绝生成', () async {
    final cubit = SettingsCubit(FakeDeps(FakeConfigs([seedConfig()])));
    await cubit.load();
    expect(
      () => cubit.createShareCode('local', ShareTtl.day1),
      throwsA(
        isA<ShareCodeException>().having(
          (e) => e.message,
          'message',
          contains('没有保存 API Key'),
        ),
      ),
    );
  });

  test('导入会写入配置、设为当前并保存 Key', () async {
    final configs = FakeConfigs();
    final cubit = SettingsCubit(FakeDeps(configs));
    await cubit.load();

    final code = encodeShareCode(
      ShareCodePayload(
        name: '朋友的配置',
        providerKey: 'custom',
        baseUrl: 'https://example.com/v1',
        model: 'shared-model',
        temperature: 1.1,
        maxTokens: 1024,
        timeoutSeconds: 30,
        supportsTools: false,
        supportsStream: true,
        apiKey: 'sk-shared-9999',
        issuedAt: DateTime.now().toUtc(),
        expiresAt: DateTime.now().toUtc().add(const Duration(days: 3)),
      ),
    );
    final preview = cubit.previewShareCode(code);
    expect(preview.conflict, isNull);

    final saved = await cubit.importShareCode(preview);
    expect(saved.name, '朋友的配置');
    expect(saved.isActive, isTrue);
    expect(saved.supportsTools, isFalse);
    expect(configs.keys[saved.storageKey], 'sk-shared-9999');
    expect(cubit.state.configs.single.id, saved.id);
  });

  test('冲突时覆盖沿用原 id 与本地名称', () async {
    final existing = seedConfig(id: 'existing', name: '本机名字');
    final configs = FakeConfigs([existing])..keys['ai_key_existing'] = 'old';
    final cubit = SettingsCubit(FakeDeps(configs));
    await cubit.load();

    final code = encodeShareCode(
      ShareCodePayload(
        name: '分享者的名字',
        providerKey: 'deepseek',
        baseUrl: existing.baseUrl,
        model: existing.model,
        temperature: 0.2,
        maxTokens: 4096,
        timeoutSeconds: 90,
        supportsTools: true,
        supportsStream: true,
        apiKey: 'sk-new-key',
        issuedAt: DateTime.now().toUtc(),
        expiresAt: null,
      ),
    );
    final preview = cubit.previewShareCode(code);
    expect(preview.conflict?.id, 'existing');

    final saved = await cubit.importShareCode(preview, overwrite: true);
    expect(saved.id, 'existing');
    expect(saved.name, '本机名字');
    expect(saved.temperature, 0.2);
    expect(configs.keys['ai_key_existing'], 'sk-new-key');
    expect(configs.configs, hasLength(1));
  });

  test('同名同模型但选择新建会生成第二份配置', () async {
    final existing = seedConfig(id: 'existing');
    final configs = FakeConfigs([existing]);
    final cubit = SettingsCubit(FakeDeps(configs));
    await cubit.load();

    final code = encodeShareCode(
      ShareCodePayload(
        name: '副本',
        providerKey: 'deepseek',
        baseUrl: existing.baseUrl,
        model: existing.model,
        temperature: 0.7,
        maxTokens: 2048,
        timeoutSeconds: 60,
        supportsTools: true,
        supportsStream: true,
        apiKey: 'sk-copy',
        issuedAt: DateTime.now().toUtc(),
        expiresAt: null,
      ),
    );
    final saved = await cubit.importShareCode(cubit.previewShareCode(code));
    expect(saved.id, isNot('existing'));
    expect(configs.configs, hasLength(2));
    expect(saved.isActive, isTrue);
  });

  test('过期码在解析阶段就被拒绝', () async {
    final cubit = SettingsCubit(FakeDeps(FakeConfigs()));
    await cubit.load();
    final code = encodeShareCode(
      ShareCodePayload(
        name: '过期',
        providerKey: 'custom',
        baseUrl: 'https://example.com',
        model: 'm',
        temperature: 0.7,
        maxTokens: 10,
        timeoutSeconds: 10,
        supportsTools: true,
        supportsStream: true,
        apiKey: 'k',
        issuedAt: DateTime.utc(2020),
        expiresAt: DateTime.utc(2020, 1, 2),
      ),
    );
    expect(
      () => cubit.previewShareCode(code),
      throwsA(isA<ShareCodeException>()),
    );
  });
}
