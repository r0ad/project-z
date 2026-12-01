import 'package:diandian/domain/models.dart';
import 'package:diandian/domain/repositories.dart';
import 'package:diandian/features/knowledge/knowledge_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeKnowledge implements KnowledgeRepository {
  _FakeKnowledge(this.entries, this.tags);

  final List<KnowledgeEntry> entries;
  final List<Tag> tags;
  String? lastTagId;
  bool lastFavoritesOnly = false;

  @override
  Future<List<KnowledgeEntry>> list({
    String query = '',
    String? tagId,
    bool favoritesOnly = false,
    int limit = 200,
  }) async {
    lastTagId = tagId;
    lastFavoritesOnly = favoritesOnly;
    return entries
        .where((e) => tagId == null || e.tags.any((t) => t.id == tagId))
        .toList();
  }

  @override
  Future<List<Tag>> allTags() async => tags;

  @override
  Future<KnowledgeEntry> create(KnowledgeDraft draft) =>
      throw UnimplementedError();
  @override
  Future<void> delete(String id) => throw UnimplementedError();
  @override
  Future<KnowledgeEntry?> getById(String id) => throw UnimplementedError();
  @override
  Future<void> recordView(String id) => throw UnimplementedError();
  @override
  Future<List<KnowledgeEntry>> related(String knowledgeId, {int limit = 5}) =>
      throw UnimplementedError();
  @override
  Future<void> toggleFavorite(String knowledgeId) => throw UnimplementedError();
  @override
  Future<KnowledgeEntry> updateEntry(
    KnowledgeEntry entry, {
    List<String>? tagNames,
    List<String>? projectIds,
  }) => throw UnimplementedError();
}

KnowledgeEntry _entry(String title, Tag tag) => KnowledgeEntry(
  id: 'k-$title',
  title: title,
  content: '正文',
  tags: [tag],
  isFavorite: false,
  createdAt: 0,
  updatedAt: 0,
);

void main() {
  final alpha = Tag(id: 't-a', name: '标签A', createdAt: 0);
  final beta = Tag(id: 't-b', name: '标签B', createdAt: 0);

  test('选中标签后加载不得把筛选清空', () async {
    final repo = _FakeKnowledge([
      _entry('A', alpha),
      _entry('B', beta),
    ], [alpha, beta]);
    final cubit = KnowledgeCubit(repo);
    await cubit.load();

    cubit.selectTag(alpha.id);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.tagId, alpha.id);
    expect(repo.lastTagId, alpha.id);
    expect(cubit.state.entries.map((e) => e.title), ['A']);
    await cubit.close();
  });

  test('切换收藏与搜索保留当前标签', () async {
    final repo = _FakeKnowledge([_entry('A', alpha)], [alpha, beta]);
    final cubit = KnowledgeCubit(repo);
    await cubit.load();

    cubit.selectTag(alpha.id);
    await Future<void>.delayed(Duration.zero);
    cubit.toggleFavoritesOnly();
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.tagId, alpha.id);
    expect(cubit.state.favoritesOnly, isTrue);
    expect(repo.lastFavoritesOnly, isTrue);
    await cubit.close();
  });

  test('传 null 可以清除标签筛选', () async {
    final repo = _FakeKnowledge([_entry('A', alpha)], [alpha]);
    final cubit = KnowledgeCubit(repo);
    await cubit.load();

    cubit.selectTag(alpha.id);
    await Future<void>.delayed(Duration.zero);
    cubit.selectTag(null);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.tagId, isNull);
    expect(repo.lastTagId, isNull);
    await cubit.close();
  });
}
