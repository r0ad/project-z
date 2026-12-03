import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diandian/data/local/app_database.dart';
import 'package:diandian/data/repositories/content_repositories.dart';

void main() {
  late AppDatabase db;
  late DriftKnowledgeRepository knowledge;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    knowledge = DriftKnowledgeRepository(db);
  });

  tearDown(() async => db.close());

  Future<void> seed(String id, int updatedAt) async {
    await db
        .into(db.knowledgeEntries)
        .insert(
          KnowledgeEntriesCompanion.insert(
            id: id,
            title: '标题$id',
            content: '正文$id',
            createdAt: updatedAt,
            updatedAt: updatedAt,
          ),
        );
  }

  test('列表按最近更新倒序', () async {
    await seed('old', 1000);
    await seed('newest', 3000);
    await seed('middle', 2000);

    final rows = await knowledge.list();
    expect(rows.map((e) => e.id).toList(), ['newest', 'middle', 'old']);
  });

  test('limit 只取最近的若干条', () async {
    await seed('a', 1000);
    await seed('b', 2000);
    await seed('c', 3000);

    final rows = await knowledge.list(limit: 2);
    expect(rows.map((e) => e.id).toList(), ['c', 'b']);
  });

  test('关键词无命中时直接返回空，不查库', () async {
    await seed('a', 1000);
    final rows = await knowledge.list(query: '完全不存在');
    expect(rows, isEmpty);
  });
}
