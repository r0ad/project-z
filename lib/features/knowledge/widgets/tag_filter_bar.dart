import 'package:diandian/app/theme.dart';
import 'package:diandian/domain/models.dart';
import 'package:material_ui/material_ui.dart';

/// 知识库标签筛选条：默认只占一行，超出部分收进「更多」面板。
///
/// 纯展示组件：不读 Cubit，选择结果通过回调上抛。
class TagFilterBar extends StatelessWidget {
  const TagFilterBar({
    required this.tags,
    required this.selectedTagId,
    required this.favoritesOnly,
    required this.onSelectTag,
    required this.onToggleFavorites,
    super.key,
  });

  final List<Tag> tags;
  final String? selectedTagId;
  final bool favoritesOnly;
  final ValueChanged<String?> onSelectTag;
  final VoidCallback onToggleFavorites;

  static int limitFor(double width) {
    if (width < 380) return 3;
    if (width < 600) return 4;
    if (width < 900) return 6;
    return 8;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final limit = limitFor(constraints.maxWidth);
        Tag? selected;
        for (final tag in tags) {
          if (tag.id == selectedTagId) {
            selected = tag;
            break;
          }
        }
        var shown = tags.take(limit).toList();
        if (selected != null) {
          final selectedId = selected.id;
          if (!shown.any((tag) => tag.id == selectedId)) {
            shown = [...shown.take(limit - 1), selected];
          } else if (shown.last.id != selectedId) {
            shown = [...shown.where((tag) => tag.id != selectedId), selected];
          }
        }
        final hidden = tags.length - shown.length;

        return SizedBox(
          height: 48,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('全部'),
                  selected: !favoritesOnly && selectedTagId == null,
                  onSelected: (_) {
                    if (favoritesOnly) onToggleFavorites();
                    if (selectedTagId != null) onSelectTag(null);
                  },
                  showCheckmark: false,
                ),
                const SizedBox(width: 8),
                FilterChip(
                  avatar: const Icon(Icons.star, size: 16),
                  label: const Text('收藏'),
                  selected: favoritesOnly,
                  onSelected: (_) => onToggleFavorites(),
                  showCheckmark: false,
                ),
                for (final tag in shown) ...[
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(tag.name),
                    selected: tag.id == selectedTagId,
                    onSelected: (_) =>
                        onSelectTag(tag.id == selectedTagId ? null : tag.id),
                    showCheckmark: false,
                  ),
                ],
                if (hidden > 0) ...[
                  const SizedBox(width: 8),
                  Semantics(
                    label: '更多标签，还有 $hidden 个',
                    button: true,
                    child: ActionChip(
                      avatar: const Icon(Icons.expand_more, size: 16),
                      label: Text('更多 +$hidden'),
                      onPressed: () => _openPicker(context, hidden),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openPicker(BuildContext context, int hidden) {
    final narrow = MediaQuery.sizeOf(context).width < 700;
    if (narrow) {
      return showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: TagPickerPanel(
            tags: tags,
            selectedTagId: selectedTagId,
            hiddenCount: hidden,
            onSelect: onSelectTag,
            onClear: () {
              if (favoritesOnly) onToggleFavorites();
              onSelectTag(null);
            },
          ),
        ),
      );
    }
    return showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 520),
          child: TagPickerPanel(
            tags: tags,
            selectedTagId: selectedTagId,
            hiddenCount: hidden,
            onSelect: onSelectTag,
            onClear: () {
              if (favoritesOnly) onToggleFavorites();
              onSelectTag(null);
            },
          ),
        ),
      ),
    );
  }
}

/// 完整标签面板：搜索 + 全量标签 + 清除筛选。
class TagPickerPanel extends StatefulWidget {
  const TagPickerPanel({
    required this.tags,
    required this.selectedTagId,
    required this.hiddenCount,
    required this.onSelect,
    required this.onClear,
    super.key,
  });

  final List<Tag> tags;
  final String? selectedTagId;
  final int hiddenCount;
  final ValueChanged<String?> onSelect;
  final VoidCallback onClear;

  @override
  State<TagPickerPanel> createState() => _TagPickerPanelState();
}

class _TagPickerPanelState extends State<TagPickerPanel> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyword = _query.trim().toLowerCase();
    final filtered = keyword.isEmpty
        ? widget.tags
        : widget.tags
              .where((tag) => tag.name.toLowerCase().contains(keyword))
              .toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '筛选标签',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              if (widget.hiddenCount > 0)
                Text(
                  '还有 ${widget.hiddenCount} 个未展开',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: false,
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              hintText: '搜索标签',
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: SingleChildScrollView(
              child: filtered.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        '没有匹配的标签',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    )
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final tag in filtered)
                          FilterChip(
                            label: Text(tag.name),
                            selected: tag.id == widget.selectedTagId,
                            showCheckmark: false,
                            onSelected: (_) {
                              widget.onSelect(
                                tag.id == widget.selectedTagId ? null : tag.id,
                              );
                              Navigator.of(context).pop();
                            },
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              TextButton(
                onPressed: () {
                  widget.onClear();
                  Navigator.of(context).pop();
                },
                child: const Text('清除筛选'),
              ),
              const Spacer(),
              FilledButton.tonal(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('完成'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
