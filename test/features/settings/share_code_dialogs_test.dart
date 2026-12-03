import 'package:diandian/data/ai/share_code.dart';
import 'package:diandian/features/settings/settings_cubit.dart';
import 'package:diandian/features/settings/share_code_dialogs.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

void main() {
  testWidgets('分享面板显示警告与生成的分享码', (tester) async {
    final configs = FakeConfigs([seedConfig()])
      ..keys['ai_key_local'] = 'sk-local-secret';
    final cubit = SettingsCubit(FakeDeps(configs));
    await cubit.load();

    await tester.pumpWidget(
      BlocProvider<SettingsCubit>.value(
        value: cubit,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () =>
                    showShareCodeDialog(context, cubit.state.configs.single),
                child: const Text('分享'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('分享'));
    await tester.pumpAndSettle();

    expect(find.textContaining('包含这套配置的 API Key'), findsOneWidget);
    expect(find.textContaining('DD1-'), findsOneWidget);
    expect(find.textContaining('有效期 7 天'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '复制'), findsOneWidget);
  });

  testWidgets('导入面板对非法分享码给出可读错误', (tester) async {
    final cubit = SettingsCubit(FakeDeps(FakeConfigs()));
    await cubit.load();

    await tester.pumpWidget(
      BlocProvider<SettingsCubit>.value(
        value: cubit,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => showImportShareCodeDialog(context),
                child: const Text('导入'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('导入'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '这不是分享码');
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, '导入'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('这不是有效的分享码'), findsOneWidget);
  });

  testWidgets('导入面板预览后写入配置并设为当前', (tester) async {
    final configs = FakeConfigs();
    final cubit = SettingsCubit(FakeDeps(configs));
    await cubit.load();
    final code = encodeShareCode(
      ShareCodePayload(
        name: '朋友的配置',
        providerKey: 'custom',
        baseUrl: 'https://example.com/v1',
        model: 'shared-model',
        temperature: 0.8,
        maxTokens: 2048,
        timeoutSeconds: 60,
        supportsTools: true,
        supportsStream: true,
        apiKey: 'sk-shared-1234',
        issuedAt: DateTime.now().toUtc(),
        expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
      ),
    );

    await tester.pumpWidget(
      BlocProvider<SettingsCubit>.value(
        value: cubit,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => showImportShareCodeDialog(context),
                child: const Text('导入'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('导入'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), code);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, '导入'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('导入这套配置？'), findsOneWidget);
    expect(find.text('模型：shared-model'), findsOneWidget);
    expect(find.textContaining('••••1234'), findsOneWidget);

    await tester.tap(find.text('导入并设为当前'));
    await tester.pumpAndSettle();

    expect(configs.configs, hasLength(1));
    expect(configs.configs.single.name, '朋友的配置');
    expect(configs.configs.single.isActive, isTrue);
    expect(configs.keys[configs.configs.single.storageKey], 'sk-shared-1234');
  });
}
