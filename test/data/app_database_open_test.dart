import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:diandian/data/local/app_database.dart';

void main() {
  late Directory root;

  setUp(() {
    root = Directory(
      p.join(
        Directory.current.path,
        'build',
        'test-db',
        'open_${DateTime.now().microsecondsSinceEpoch}',
      ),
    );
    if (!root.existsSync()) root.createSync(recursive: true);
  });

  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  test('数据目录不存在时会先建目录再打开', () async {
    final dir = p.join(root.path, 'nested', 'data');
    final db = AppDatabase(openAppDatabase(dataDir: dir));
    addTearDown(db.close);

    await db.customSelect('SELECT 1').get();

    expect(Directory(dir).existsSync(), isTrue);
    expect(File(p.join(dir, 'diandian.sqlite')).existsSync(), isTrue);
  });

  test('打开后 schema 版本是 1', () async {
    final db = AppDatabase(openAppDatabase(dataDir: root.path));
    addTearDown(db.close);

    final row = await db.customSelect('PRAGMA user_version').getSingle();
    expect(row.data.values.first, 1);
  });

  test('关闭后用同一目录重开，数据仍在', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final first = AppDatabase(openAppDatabase(dataDir: root.path));
    await first
        .into(first.projects)
        .insert(
          ProjectsCompanion.insert(
            id: 'p-open',
            title: '重开验证',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await first.close();

    final second = AppDatabase(openAppDatabase(dataDir: root.path));
    addTearDown(second.close);
    final rows = await second.select(second.projects).get();
    expect(rows.map((r) => r.title), contains('重开验证'));
  });
}
