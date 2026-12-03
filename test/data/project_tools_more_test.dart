import 'dart:convert';

import 'package:diandian/data/ai/project_tools.dart';
import 'package:diandian/data/ai/types.dart';
import 'package:diandian/data/local/app_database.dart';
import 'package:diandian/data/repositories/content_repositories.dart';
import 'package:diandian/data/repositories/project_repositories.dart';
import 'package:diandian/domain/models.dart' hide AiToolCall;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftProjectRepository projects;
  late DriftMilestoneRepository milestones;
  late DriftLogRepository logs;
  late DriftInsightRepository insights;
  late DriftKnowledgeRepository knowledge;
  late ProjectTools tools;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    projects = DriftProjectRepository(db);
    milestones = DriftMilestoneRepository(db);
    logs = DriftLogRepository(db);
    insights = DriftInsightRepository(db);
    knowledge = DriftKnowledgeRepository(db);
    tools = ProjectTools(
      projects: projects,
      milestones: milestones,
      logs: logs,
      insights: insights,
      knowledge: knowledge,
    );
  });

  tearDown(() async => db.close());

  AiToolCall call(String name, Map<String, dynamic> arguments) =>
      AiToolCall(id: 'call-1', name: name, arguments: jsonEncode(arguments));

  Map<String, dynamic> decode(String raw) =>
      jsonDecode(raw) as Map<String, dynamic>;

  Future<String> createProject() async {
    final raw = decode(
      await tools.execute(
        call(ProjectTools.createProject, {'title': '工具项目', 'goal': '验证工具'}),
      ),
    );
    return ((raw['result'] as Map)['id']) as String;
  }

  test('lists milestones, logs and insights for a project', () async {
    final projectId = await createProject();

    final milestoneRaw = decode(
      await tools.execute(
        call(ProjectTools.createMilestone, {
          'projectId': projectId,
          'title': '第一个里程碑',
        }),
      ),
    );
    expect(milestoneRaw['ok'], isTrue);

    final logRaw = decode(
      await tools.execute(
        call(ProjectTools.createLog, {
          'projectId': projectId,
          'progress': '完成了一半',
        }),
      ),
    );
    expect(logRaw['ok'], isTrue);

    await insights.save(
      AiInsight(
        id: 'ins-project',
        kind: InsightKind.projectAnalysis,
        title: '项目分析',
        content: '进展不错',
        projectId: projectId,
        createdAt: DateTime.utc(2026, 12, 1).millisecondsSinceEpoch,
        updatedAt: DateTime.utc(2026, 12, 1).millisecondsSinceEpoch,
      ),
    );
    await insights.save(
      AiInsight(
        id: 'ins-weekly',
        kind: InsightKind.weeklyReview,
        title: '周复盘',
        content: '本周回顾',
        createdAt: DateTime.utc(2026, 12, 2).millisecondsSinceEpoch,
        updatedAt: DateTime.utc(2026, 12, 2).millisecondsSinceEpoch,
      ),
    );

    final milestoneList = decode(
      await tools.execute(
        call(ProjectTools.listMilestones, {'projectId': projectId}),
      ),
    );
    expect(milestoneList['ok'], isTrue);
    expect((milestoneList['result'] as Map)['count'], 1);
    expect(
      ((milestoneList['result'] as Map)['milestones'] as List).single['title'],
      '第一个里程碑',
    );

    final logList = decode(
      await tools.execute(
        call(ProjectTools.listLogs, {'projectId': projectId}),
      ),
    );
    expect((logList['result'] as Map)['count'], 1);
    expect(
      ((logList['result'] as Map)['logs'] as List).single['progress'],
      '完成了一半',
    );

    final projectInsights = decode(
      await tools.execute(
        call(ProjectTools.listInsights, {'projectId': projectId}),
      ),
    );
    expect((projectInsights['result'] as Map)['count'], 1);
    expect(
      ((projectInsights['result'] as Map)['insights'] as List).single['title'],
      '项目分析',
    );

    final weekly = decode(
      await tools.execute(call(ProjectTools.listInsights, {})),
    );
    expect((weekly['result'] as Map)['count'], 1);
    expect(
      ((weekly['result'] as Map)['insights'] as List).single['kind'],
      InsightKind.weeklyReview.dbValue,
    );
  });

  test('reads one knowledge entry with tags and linked projects', () async {
    final projectId = await createProject();
    final created = decode(
      await tools.execute(
        call(ProjectTools.createKnowledge, {
          'title': '工具知识',
          'content': '通过 AI 创建的内容',
          'tags': ['测试'],
          'projectIds': [projectId],
        }),
      ),
    );
    final knowledgeId = ((created['result'] as Map)['id']) as String;

    final result = decode(
      await tools.execute(
        call(ProjectTools.getKnowledge, {'knowledgeId': knowledgeId}),
      ),
    );
    expect(result['ok'], isTrue);
    final entry = result['result'] as Map;
    expect(entry['content'], '通过 AI 创建的内容');
    expect(entry['tags'], ['测试']);
    expect(entry['projects'], ['工具项目']);
    expect(entry['favorite'], isFalse);
  });

  test('updates a milestone and deletes an insight', () async {
    final projectId = await createProject();
    final milestoneRaw = decode(
      await tools.execute(
        call(ProjectTools.createMilestone, {
          'projectId': projectId,
          'title': '旧标题',
          'description': '旧说明',
        }),
      ),
    );
    final milestoneId = ((milestoneRaw['result'] as Map)['id']) as String;

    final updated = decode(
      await tools.execute(
        call(ProjectTools.updateMilestone, {
          'milestoneId': milestoneId,
          'title': '新标题',
          'description': '新说明',
          'dueDate': '2026-12-20',
        }),
      ),
    );
    expect(updated['ok'], isTrue);
    final savedMilestone = await milestones.getById(milestoneId);
    expect(savedMilestone!.title, '新标题');
    expect(savedMilestone.description, '新说明');
    expect(savedMilestone.dueDate, '2026-12-20');

    await insights.save(
      AiInsight(
        id: 'ins-delete',
        kind: InsightKind.projectAnalysis,
        title: '待删除分析',
        content: '内容',
        projectId: projectId,
        createdAt: DateTime.utc(2026, 12, 1).millisecondsSinceEpoch,
        updatedAt: DateTime.utc(2026, 12, 1).millisecondsSinceEpoch,
      ),
    );
    final deleted = decode(
      await tools.execute(
        call(ProjectTools.deleteInsight, {'insightId': 'ins-delete'}),
      ),
    );
    expect(deleted['ok'], isTrue);
    expect(await insights.getById('ins-delete'), isNull);
  });

  test('clamps logs limit and rejects unknown ids', () async {
    final projectId = await createProject();
    await tools.execute(
      call(ProjectTools.createLog, {
        'projectId': projectId,
        'progress': '第一条',
      }),
    );
    await tools.execute(
      call(ProjectTools.createLog, {
        'projectId': projectId,
        'progress': '第二条',
      }),
    );

    final limited = decode(
      await tools.execute(
        call(ProjectTools.listLogs, {'projectId': projectId, 'limit': 1}),
      ),
    );
    expect((limited['result'] as Map)['count'], 1);

    final missing = decode(
      await tools.execute(
        call(ProjectTools.listMilestones, {'projectId': 'missing'}),
      ),
    );
    expect(missing['ok'], isFalse);
    expect(missing['error'], contains('项目不存在'));
  });
}
