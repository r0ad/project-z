import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diandian/core/formatters.dart';
import 'package:diandian/data/local/app_database.dart';
import 'package:diandian/data/repositories/project_repositories.dart';

void main() {
  late AppDatabase db;
  late DriftStatsRepository stats;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    stats = DriftStatsRepository(db);
  });

  tearDown(() async => db.close());

  Future<void> project(String id, String status) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db
        .into(db.projects)
        .insert(
          ProjectsCompanion.insert(
            id: id,
            title: '项目$id',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await (db.update(db.projects)..where((t) => t.id.equals(id))).write(
      ProjectsCompanion(status: Value(status)),
    );
  }

  Future<void> log(String id, DateTime day) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db
        .into(db.projectLogs)
        .insert(
          ProjectLogsCompanion.insert(
            id: id,
            projectId: 'p1',
            logDate: dateKey(day),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  test('周日属于本周，周起点跨月回溯', () async {
    final week = await stats.weekly(now: DateTime(2026, 12, 6));
    expect(week.weekStart, '2026-11-30');
    expect(week.logCounts, hasLength(7));
  });

  test('跨年那周的起点落在上一年', () async {
    // 2027-01-01 是周五，本周一为 2026-12-28。
    final week = await stats.weekly(now: DateTime(2027, 1, 1));
    expect(week.weekStart, '2026-12-28');
    expect(week.logCounts, hasLength(7));
  });

  test('按天统计本周日志，周外记录不计入', () async {
    await project('p1', 'active');
    await log('mon', DateTime(2026, 11, 30));
    await log('wed', DateTime(2026, 12, 2));
    await log('sun', DateTime(2026, 12, 6));
    await log('prev', DateTime(2026, 11, 29));
    await log('next', DateTime(2026, 12, 7));

    final week = await stats.weekly(now: DateTime(2026, 12, 3));
    expect(week.weekStart, '2026-11-30');
    expect(week.logCounts, [1, 0, 1, 0, 0, 0, 1]);
  });

  test('汇总只统计活跃项目与已完成里程碑', () async {
    await project('p1', 'active');
    await project('p2', 'active');
    await project('p3', 'completed');

    final now = DateTime.now().millisecondsSinceEpoch;
    await db
        .into(db.milestones)
        .insert(
          MilestonesCompanion.insert(
            id: 'm1',
            projectId: 'p1',
            title: '已完成',
            isCompleted: const Value(true),
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db
        .into(db.milestones)
        .insert(
          MilestonesCompanion.insert(
            id: 'm2',
            projectId: 'p1',
            title: '未完成',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db
        .into(db.knowledgeEntries)
        .insert(
          KnowledgeEntriesCompanion.insert(
            id: 'k1',
            title: '知识',
            content: '正文',
            createdAt: now,
            updatedAt: now,
          ),
        );

    final week = await stats.weekly(now: DateTime(2026, 12, 3));
    expect(week.activeProjects, 2);
    expect(week.totalProjects, 3);
    expect(week.completedMilestones, 1);
    expect(week.totalKnowledge, 1);
  });
}
