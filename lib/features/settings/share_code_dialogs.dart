import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/theme.dart';
import '../../core/ui.dart';
import '../../data/ai/share_code.dart';
import '../../domain/models.dart';
import 'settings_cubit.dart';

/// 分享码面板：选有效期、生成、复制。生成失败（如没存 Key）就地显示原因。
Future<void> showShareCodeDialog(BuildContext context, AiConfig config) {
  // 对话框挂在根 Navigator 上，不在页面 BlocProvider 的子树里，必须显式带上。
  final cubit = context.read<SettingsCubit>();
  return showDialog<void>(
    context: context,
    builder: (_) => BlocProvider<SettingsCubit>.value(
      value: cubit,
      child: _ShareCodeDialog(config: config),
    ),
  );
}

class _ShareCodeDialog extends StatefulWidget {
  const _ShareCodeDialog({required this.config});

  final AiConfig config;

  @override
  State<_ShareCodeDialog> createState() => _ShareCodeDialogState();
}

class _ShareCodeDialogState extends State<_ShareCodeDialog> {
  ShareTtl _ttl = ShareTtl.day7;
  String? _code;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _generate();
  }

  Future<void> _generate() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final code = await context.read<SettingsCubit>().createShareCode(
        widget.config.id,
        _ttl,
      );
      if (!mounted) return;
      setState(() {
        _code = code;
        _busy = false;
      });
    } on ShareCodeException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = '生成分享码失败，请重试';
        _busy = false;
      });
    }
  }

  Future<void> _copy() async {
    final code = _code;
    if (code == null) return;
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    showSnack(context, '分享码已复制，发给对方粘贴导入');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('分享「${widget.config.name}」'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<ShareTtl>(
                initialValue: _ttl,
                decoration: const InputDecoration(labelText: '有效期'),
                items: [
                  for (final ttl in ShareTtl.values)
                    DropdownMenuItem(value: ttl, child: Text(ttl.label)),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _ttl = value;
                    _code = null;
                  });
                  _generate();
                },
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.35),
                  ),
                ),
                child: const Text(
                  '分享码里包含这套配置的 API Key，对方导入后即可用你的额度调用模型。'
                  '只发给信任的人；需要停用时请到供应商后台撤销这把 Key。',
                  style: TextStyle(fontSize: 12, height: 1.5),
                ),
              ),
              const SizedBox(height: 12),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                Text(
                  _error!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 12),
                )
              else if (_code != null) ...[
                SelectableText(
                  _code!,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_code!.length} 个字符 · 有效期 ${_ttl.label}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('关闭'),
        ),
        FilledButton.icon(
          onPressed: _code == null || _busy ? null : _copy,
          icon: const Icon(Icons.copy, size: 18),
          label: const Text('复制'),
        ),
      ],
    );
  }
}

/// 导入分享码：粘贴 → 预览 → 冲突时选择覆盖或新建 → 保存并设为当前。
Future<void> showImportShareCodeDialog(BuildContext context) {
  final cubit = context.read<SettingsCubit>();
  return showDialog<void>(
    context: context,
    builder: (_) => BlocProvider<SettingsCubit>.value(
      value: cubit,
      child: const _ImportShareCodeDialog(),
    ),
  );
}

class _ImportShareCodeDialog extends StatefulWidget {
  const _ImportShareCodeDialog();

  @override
  State<_ImportShareCodeDialog> createState() => _ImportShareCodeDialogState();
}

class _ImportShareCodeDialogState extends State<_ImportShareCodeDialog> {
  final _input = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  String _maskedKey(String key) {
    if (key.length <= 4) return '••••';
    return '••••${key.substring(key.length - 4)}';
  }

  Future<void> _import() async {
    final text = _input.text.trim();
    if (text.isEmpty) {
      setState(() => _error = '先粘贴分享码');
      return;
    }
    final cubit = context.read<SettingsCubit>();
    ShareImportPreview preview;
    try {
      preview = cubit.previewShareCode(text);
    } on ShareCodeException catch (error) {
      setState(() => _error = error.message);
      return;
    }
    setState(() => _error = null);

    var overwrite = false;
    final conflict = preview.conflict;
    if (conflict != null) {
      final choice = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('已经有这套配置'),
          content: Text(
            '本机已有「${conflict.name}」（${conflict.model}）。\n'
            '覆盖：沿用本机名称与原位置，换成分享码里的参数和 Key。\n'
            '新建：保留本机配置，另外添加一份。',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('新建一份'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('覆盖'),
            ),
          ],
        ),
      );
      if (choice == null) return;
      overwrite = choice;
    }

    final payload = preview.payload;
    if (!mounted) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('导入这套配置？'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('名称：${overwrite ? conflict!.name : payload.name}'),
            Text('模型：${payload.model}'),
            Text('地址：${payload.baseUrl}'),
            Text('API Key：${_maskedKey(payload.apiKey)}'),
            Text(
              payload.expiresAt == null
                  ? '有效期：永久'
                  : '有效期至：${_date(payload.expiresAt!)}',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('导入并设为当前'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _busy = true);
    try {
      final saved = await cubit.importShareCode(preview, overwrite: overwrite);
      if (!mounted) return;
      Navigator.pop(context);
      showSnack(context, '已导入「${saved.name}」并设为当前使用');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '导入失败，请重试';
      });
    }
  }

  String _date(DateTime value) {
    final local = value.toLocal();
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('导入分享码'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _input,
                maxLines: 5,
                minLines: 3,
                decoration: const InputDecoration(
                  labelText: '粘贴分享码',
                  hintText: 'DD1-...',
                  hintStyle: TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '导入后会写入本机 AI 配置并设为当前使用。分享码过期或损坏时不会保存任何内容。',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: _busy ? null : _import,
          child: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('导入'),
        ),
      ],
    );
  }
}
