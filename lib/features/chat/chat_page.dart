import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../core/formatters.dart';
import '../../core/markdown.dart';
import '../../core/ui.dart';
import '../../domain/models.dart';
import 'chat_cubit.dart';

class ChatPage extends StatelessWidget {
  const ChatPage({super.key, this.projectId, this.draft = ''});

  final String? projectId;
  final String draft;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return BlocProvider(
      create: (_) => ChatCubit(deps, projectId: projectId),
      child: _ChatView(draft: draft),
    );
  }
}

class _ChatView extends StatefulWidget {
  const _ChatView({required this.draft});
  final String draft;

  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  final _input = TextEditingController();
  final _inputFocus = FocusNode();
  final _scroll = ScrollController();
  bool _booted = false;
  bool _draftSent = false;
  int _lastMessageCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ChatCubit>().load();
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _inputFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      // 列表 reverse:true，底部就是 offset 0；只有用户本来就在底部时才跟随，
      // 避免打断向上翻历史记录的用户。
      if (_scroll.position.pixels > 96) return;
      if (animate) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      } else {
        _scroll.jumpTo(0);
      }
    });
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    context.read<ChatCubit>().send(text);
  }

  void _newConversation() {
    context.read<ChatCubit>().newConversation();
    _focusInputSoon();
  }

  void _focusInputSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _inputFocus.requestFocus();
    });
  }

  Future<void> _openHistory(BuildContext context) async {
    final cubit = context.read<ChatCubit>();
    cubit.loadConversations();
    var startNew = false;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: _ConversationSheet(onNewConversation: () => startNew = true),
      ),
    );
    // 弹层里点「新对话」时，焦点要等弹层真正关闭后再交还输入框，
    // 否则会被已移除的路由吞掉。切换旧会话不抢焦点。
    if (startNew) _focusInputSoon();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ChatCubit, ChatState>(
      listener: (context, state) {
        if (state.error != null) {
          showSnack(context, state.error!, error: true);
          context.read<ChatCubit>().clearError();
        }
        if (!state.loading && !_booted) {
          _booted = true;
          if (widget.draft.trim().isNotEmpty && !_draftSent) {
            _draftSent = true;
            context.read<ChatCubit>().send(widget.draft);
          }
          _scrollToBottom(animate: false);
        }
        if (state.messages.length != _lastMessageCount) {
          _lastMessageCount = state.messages.length;
          _scrollToBottom();
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/'),
              icon: const Icon(Icons.arrow_back),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('AI 副驾'),
                if (state.projectTitle != null)
                  Text(
                    state.projectTitle!,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: '新对话',
                onPressed: state.sending ? null : _newConversation,
                icon: const Icon(Icons.add_comment_outlined),
              ),
              IconButton(
                tooltip: '历史对话',
                onPressed: () => _openHistory(context),
                icon: const Icon(Icons.history),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: state.loading
                    ? const Center(child: CircularProgressIndicator())
                    : state.messages.isEmpty && !state.sending
                    ? _EmptyChat(
                        onPick: (text) {
                          _input.text = text;
                          _send();
                        },
                      )
                    : ListView.builder(
                        controller: _scroll,
                        reverse: true,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        itemCount:
                            state.messages.length + (state.sending ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (state.sending && index == 0) {
                            return _Bubble(
                              role: ChatRole.assistant,
                              text: state.streamingText,
                              reasoning: state.streamingReasoning,
                              streaming: true,
                            );
                          }
                          final offset = state.sending ? index - 1 : index;
                          final message = state
                              .messages[state.messages.length - 1 - offset];
                          return _Bubble(
                            role: message.role,
                            text: message.content,
                          );
                        },
                      ),
              ),
              if (state.pendingTools.isNotEmpty)
                _PendingToolsCard(
                  pending: state.pendingTools,
                  busy: state.sending,
                  onConfirm: () => context.read<ChatCubit>().confirmPending(),
                  onReject: () => context.read<ChatCubit>().rejectPending(),
                ),
              if (state.interrupted && !state.sending)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () =>
                          context.read<ChatCubit>().retryInterrupted(),
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('重新生成'),
                    ),
                  ),
                ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _input,
                          focusNode: _inputFocus,
                          minLines: 1,
                          maxLines: 5,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: const InputDecoration(
                            hintText: '问点什么，或说说你现在的情况…',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton.filled(
                        onPressed:
                            state.sending || state.pendingTools.isNotEmpty
                            ? null
                            : _send,
                        icon: state.sending
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.arrow_upward),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.role,
    required this.text,
    this.reasoning = '',
    this.streaming = false,
  });

  final ChatRole role;
  final String text;
  final String reasoning;
  final bool streaming;

  @override
  Widget build(BuildContext context) {
    final user = role == ChatRole.user;
    final thinking = streaming && text.trim().isEmpty;
    final hasReasoning = reasoning.trim().isNotEmpty;
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 680),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: user
              ? AppColors.seed.withValues(alpha: 0.14)
              : AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(user ? 16 : 4),
            bottomRight: Radius.circular(user ? 4 : 16),
          ),
          border: Border.all(
            color: user
                ? AppColors.seed.withValues(alpha: 0.35)
                : AppColors.outline,
          ),
        ),
        child: user
            ? SelectableText(
                text,
                style: const TextStyle(fontSize: 14, height: 1.5),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (thinking) ...[
                    Row(
                      children: [
                        const SizedBox(
                          width: 10,
                          height: 10,
                          child: CircularProgressIndicator(strokeWidth: 1.5),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          hasReasoning ? '正在思考…' : '正在连接…',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    if (hasReasoning) ...[
                      const SizedBox(height: 8),
                      Text(
                        reasoning,
                        maxLines: 8,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ] else
                    SelectionArea(
                      child: AiMarkdown(text, isStreaming: streaming),
                    ),
                  if (streaming && !thinking) ...[
                    const SizedBox(height: 6),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 8,
                          height: 8,
                          child: CircularProgressIndicator(strokeWidth: 1.4),
                        ),
                        SizedBox(width: 6),
                        Text(
                          '生成中…',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _PendingToolsCard extends StatelessWidget {
  const _PendingToolsCard({
    required this.pending,
    required this.busy,
    required this.onConfirm,
    required this.onReject,
  });

  final List<PendingToolCall> pending;
  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome,
                size: 16,
                color: AppColors.warning,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  '点点想执行这些操作',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
              if (busy)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 1.6),
                ),
            ],
          ),
          const SizedBox(height: 10),
          for (final item in pending)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(
                    item.write ? Icons.edit_note : Icons.search,
                    size: 16,
                    color: item.write ? AppColors.warning : AppColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.summary,
                      style: const TextStyle(fontSize: 13, height: 1.4),
                    ),
                  ),
                  Text(
                    item.write ? '需确认' : '只读',
                    style: TextStyle(
                      fontSize: 10,
                      color: item.write
                          ? AppColors.warning
                          : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: busy ? null : onReject,
                child: const Text('先不改'),
              ),
              const SizedBox(width: 6),
              FilledButton(
                onPressed: busy ? null : onConfirm,
                child: const Text('同意并执行'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ConversationSheet extends StatelessWidget {
  const _ConversationSheet({this.onNewConversation});

  /// 通知外层「用户要开新对话」；焦点交还由聊天页在弹层关闭后处理。
  final VoidCallback? onNewConversation;

  Future<void> _delete(BuildContext context, ChatConversation item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('删除这段对话？'),
        content: Text('「${item.title}」和其中的消息会一并删除，无法恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<ChatCubit>().deleteConversation(item.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatCubit, ChatState>(
      builder: (context, state) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.62,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 12, 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '历史对话',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          onNewConversation?.call();
                          context.read<ChatCubit>().newConversation();
                          Navigator.of(context).pop();
                        },
                        icon: const Icon(Icons.add_comment_outlined, size: 18),
                        label: const Text('新对话'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: state.conversations.isEmpty
                      ? const Center(
                          child: Text(
                            '还没有历史对话',
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: state.conversations.length,
                          separatorBuilder: (_, _) => const Divider(
                            height: 1,
                            indent: 20,
                            endIndent: 20,
                          ),
                          itemBuilder: (context, index) {
                            final item = state.conversations[index];
                            final active = state.conversationId == item.id;
                            return ListTile(
                              leading: Icon(
                                active
                                    ? Icons.chat_bubble
                                    : Icons.chat_bubble_outline,
                                color: active
                                    ? AppColors.seed
                                    : AppColors.textMuted,
                                size: 20,
                              ),
                              title: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: active
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                              subtitle: Text(
                                relativeTime(item.updatedAt),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              trailing: IconButton(
                                tooltip: '删除对话',
                                onPressed: () => _delete(context, item),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                ),
                              ),
                              onTap: () {
                                context.read<ChatCubit>().openConversation(
                                  item.id,
                                );
                                Navigator.of(context).pop();
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat({required this.onPick});
  final ValueChanged<String> onPick;

  static const _suggestions = [
    '帮我看下这周该优先推进什么',
    '我卡在目标太大，帮我拆小一点',
    '把最近的经验整理成一条知识',
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      children: [
        Center(
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.seed.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: AppColors.seed,
                  size: 30,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                '我在这里，和你一起把事推进',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                '可以聊目标、拆解、复盘，也可以让我帮你整理记录。\n我不会替你拍板，但会尽量把事实和选择摆清楚。',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textMuted,
                  height: 1.6,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 28),
              for (final suggestion in _suggestions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ActionChip(
                    label: Text(suggestion),
                    onPressed: () => onPick(suggestion),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
