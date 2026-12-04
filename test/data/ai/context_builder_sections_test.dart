import 'package:flutter_test/flutter_test.dart';

import 'package:diandian/data/ai/context_builder.dart';
import 'package:diandian/domain/models.dart';

void main() {
  const builder = ContextBuilder();
  const now = 1760000000000;

  Project project({
    String id = 'p1',
    String title = '上线点点',
    ProjectStatus status = ProjectStatus.active,
    int progress = 40,
    String goal = '把点点发出去',
    String description = '',
    String? dueDate,
  }) => Project(
    id: id,
    title: title,
    status: status,
    progress: progress,
    goal: goal,
    description: description,
    dueDate: dueDate,
    createdAt: now,
    updatedAt: now,
  );

  Milestone milestone({
    String id = 'm1',
    String title = '接通接口',
    bool done = false,
    String? dueDate,
  }) => Milestone(
    id: id,
    projectId: 'p1',
    title: title,
    isCompleted: done,
    dueDate: dueDate,
    createdAt: now,
    updatedAt: now,
  );

  ProjectLog log({
    String id = 'l1',
    String date = '2026-11-19',
    String progress = '',
    String problem = '',
    String plan = '',
    String projectId = 'p1',
  }) => ProjectLog(
    id: id,
    projectId: projectId,
    logDate: date,
    progressText: progress,
    problemText: problem,
    planText: plan,
    createdAt: now,
    updatedAt: now,
  );

  KnowledgeEntry entry({String id = 'k1', String content = '内容'}) =>
      KnowledgeEntry(
        id: id,
        title: '标题',
        content: content,
        createdAt: now,
        updatedAt: now,
      );

  group('project', () {
    test('包含状态、进度、目标与里程碑勾选', () {
      final text = builder.project(
        ProjectDetail(
          project: project(dueDate: '2026-12-01'),
          milestones: [
            milestone(done: true, dueDate: '2026-11-30'),
            milestone(id: 'm2', title: '写文档'),
          ],
          logs: const [],
          insights: const [],
        ),
      );

      expect(text, contains('项目：上线点点'));
      expect(text, contains('状态：${ProjectStatus.active.label}，进度：40%'));
      expect(text, contains('目标：把点点发出去'));
      expect(text, contains('截止：2026-12-01'));
      expect(text, contains('- [x] 接通接口（2026-11-30）'));
      expect(text, contains('- [ ] 写文档'));
    });

    test('没填目标时给占位，没里程碑时明确说明', () {
      final text = builder.project(
        ProjectDetail(
          project: project(goal: ''),
          milestones: const [],
          logs: const [],
          insights: const [],
        ),
      );
      expect(text, contains('目标：（未填写）'));
      expect(text, contains('里程碑：（暂无）'));
      expect(text, isNot(contains('描述：')));
    });

    test('有描述时带上描述', () {
      final text = builder.project(
        ProjectDetail(
          project: project(description: '面向独立开发者'),
          milestones: const [],
          logs: const [],
          insights: const [],
        ),
      );
      expect(text, contains('描述：面向独立开发者'));
    });
  });

  group('logs', () {
    test('空日志给占位', () {
      expect(builder.logs(const []), '最近日志：（暂无）');
    });

    test('按日期分组列出三栏，空栏省略', () {
      final text = builder.logs([
        log(progress: '完成登录页', problem: '接口未通'),
        log(id: 'l2', date: '2026-11-18', plan: '明天接通'),
      ]);
      expect(text, contains('2026-11-19：'));
      expect(text, contains('- 进展：完成登录页'));
      expect(text, contains('- 问题：接口未通'));
      expect(text, isNot(contains('- 计划：\n')));
      expect(text, contains('- 计划：明天接通'));
    });

    test('超过 limit 的日志被截掉', () {
      final many = List.generate(
        20,
        (i) => log(id: 'l$i', date: '2026-11-${i + 1}'),
      );
      final text = builder.logs(many, limit: 5);
      expect(text, contains('2026-11-5：'));
      expect(text, isNot(contains('2026-11-6：')));
    });
  });

  group('knowledge', () {
    test('空知识给占位', () {
      expect(builder.knowledge(const []), '相关知识：（暂无）');
    });

    test('长内容压成一行并截断到 120 字加省略号', () {
      final long = 'a' * 200;
      final text = builder.knowledge([entry(content: long)]);
      expect(text, contains('${'a' * 120}…'));
      expect(text, isNot(contains('a' * 121)));
    });

    test('换行与连续空白被压成单个空格', () {
      final text = builder.knowledge([entry(content: '第一行\n\n  第二行\t第三行')]);
      expect(text, contains('第一行 第二行 第三行'));
    });
  });

  group('workspace 上限', () {
    test('活跃项目最多 6 个、日志最多 8 条', () {
      final text = builder.workspace(
        projects: List.generate(9, (i) => project(id: 'p$i', title: '项目$i')),
        logs: List.generate(
          12,
          (i) => log(id: 'l$i', date: '2026-11-${i + 1}', progress: '进展$i'),
        ),
        knowledge: const [],
      );
      expect(text, contains('项目5'));
      expect(text, isNot(contains('项目6')));
      expect(text, contains('2026-11-8'));
      expect(text, isNot(contains('2026-11-9')));
    });

    test('日志所属项目缺失时标为未知项目', () {
      final text = builder.workspace(
        projects: const [],
        logs: [log(projectId: 'missing', progress: '孤儿日志')],
        knowledge: const [],
      );
      expect(text, contains('未知项目：孤儿日志'));
    });
  });
}
