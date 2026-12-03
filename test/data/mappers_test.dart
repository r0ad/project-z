import 'package:flutter_test/flutter_test.dart';

import 'package:diandian/data/local/app_database.dart';
import 'package:diandian/data/mappers.dart';
import 'package:diandian/domain/models.dart';

void main() {
  const ts = 1760000000000;

  group('日期键', () {
    test('dateKey 与 parseDateKey 往返一致', () {
      final date = DateTime(2026, 3, 9);
      expect(dateKey(date), '2026-03-09');
      expect(parseDateKey('2026-03-09'), date);
    });

    test('单位数月日补零', () {
      expect(dateKey(DateTime(2026, 1, 5)), '2026-01-05');
      expect(parseDateKey('2026-01-05'), DateTime(2026, 1, 5));
    });
  });

  test('projectFromRow 透传字段并映射状态', () {
    final row = ProjectRow(
      id: 'p1',
      title: '点点',
      description: '本地优先',
      goal: '三端可用',
      status: 'completed',
      progress: 100,
      color: '#06B6D4',
      startDate: '2026-01-01',
      dueDate: '2026-02-01',
      completedAt: ts,
      sortOrder: 2,
      createdAt: ts,
      updatedAt: ts + 1,
    );

    final project = projectFromRow(row);
    expect(project.id, 'p1');
    expect(project.title, '点点');
    expect(project.description, '本地优先');
    expect(project.status, ProjectStatus.completed);
    expect(project.progress, 100);
    expect(project.color, '#06B6D4');
    expect(project.dueDate, '2026-02-01');
    expect(project.completedAt, ts);
    expect(project.sortOrder, 2);
  });

  test('未知状态回落到进行中，不抛错', () {
    final project = projectFromRow(
      ProjectRow(
        id: 'p1',
        title: '旧数据',
        description: '',
        goal: '',
        status: 'archived',
        progress: 0,
        sortOrder: 0,
        createdAt: ts,
        updatedAt: ts,
      ),
    );
    expect(project.status, ProjectStatus.active);
  });

  test('milestoneFromRow 保留完成时间与排序', () {
    final milestone = milestoneFromRow(
      MilestoneRow(
        id: 'm1',
        projectId: 'p1',
        title: '接通接口',
        description: '先跑通',
        dueDate: '2026-12-01',
        isCompleted: true,
        completedAt: ts,
        sortOrder: 3,
        createdAt: ts,
        updatedAt: ts,
      ),
    );
    expect(milestone.isCompleted, isTrue);
    expect(milestone.completedAt, ts);
    expect(milestone.dueDate, '2026-12-01');
    expect(milestone.sortOrder, 3);
  });

  test('logFromRow 保留三栏原始输入与里程碑关联', () {
    final log = logFromRow(
      ProjectLogRow(
        id: 'l1',
        projectId: 'p1',
        logDate: '2026-12-02',
        progressText: '做完',
        problemText: '卡住',
        planText: '明天继续',
        rawInput: '原始记录',
        milestoneId: 'm1',
        createdAt: ts,
        updatedAt: ts,
      ),
    );
    expect(log.progressText, '做完');
    expect(log.problemText, '卡住');
    expect(log.planText, '明天继续');
    expect(log.rawInput, '原始记录');
    expect(log.milestoneId, 'm1');
    expect(log.logDate, '2026-12-02');
  });

  test('insightFromRow 映射类型与来源引用', () {
    final insight = insightFromRow(
      AiInsightRow(
        id: 'i1',
        projectId: 'p1',
        kind: 'weekly_review',
        title: '本周复盘',
        content: '先接通接口',
        model: 'deepseek-flash',
        promptVersion: 'v3',
        periodStart: '2026-11-30',
        periodEnd: '2026-12-06',
        sourceRefs: '["l1","l2"]',
        createdAt: ts,
        updatedAt: ts,
      ),
    );
    expect(insight.kind, InsightKind.weeklyReview);
    expect(insight.model, 'deepseek-flash');
    expect(insight.promptVersion, 'v3');
    expect(insight.periodStart, '2026-11-30');
    expect(insight.sourceRefs, '["l1","l2"]');
  });

  test('knowledgeFromRow 映射来源与阅读统计', () {
    final entry = knowledgeFromRow(
      KnowledgeRow(
        id: 'k1',
        title: '标题',
        content: '正文',
        sourceType: 'log',
        sourceId: 'l1',
        viewCount: 4,
        lastViewedAt: ts,
        createdAt: ts,
        updatedAt: ts,
      ),
    );
    expect(entry.sourceType, KnowledgeSource.log);
    expect(entry.sourceId, 'l1');
    expect(entry.viewCount, 4);
    expect(entry.lastViewedAt, ts);
  });

  test('tagFromRow 与 conversationFromRow 透传基础字段', () {
    final tag = tagFromRow(
      TagRow(id: 't1', name: '复盘', color: '#fff', createdAt: ts),
    );
    expect(tag.name, '复盘');
    expect(tag.color, '#fff');

    final conversation = conversationFromRow(
      ChatConversationRow(
        id: 'c1',
        title: '新对话',
        scopeType: 'project',
        scopeId: 'p1',
        createdAt: ts,
        updatedAt: ts,
        archivedAt: null,
      ),
    );
    expect(conversation.scopeType, 'project');
    expect(conversation.scopeId, 'p1');
    expect(conversation.archivedAt, isNull);
  });

  test('messageFromRow 映射角色与工具负载', () {
    final message = messageFromRow(
      ChatMessageRow(
        id: 'msg1',
        conversationId: 'c1',
        role: 'tool',
        content: '{"ok":true}',
        reasoningContent: '思考',
        toolCallsJson: '[]',
        toolCallId: 'call_1',
        tokenUsageJson: '{"total_tokens":3}',
        createdAt: ts,
      ),
    );
    expect(message.role, ChatRole.tool);
    expect(message.reasoningContent, '思考');
    expect(message.toolCallId, 'call_1');
    expect(message.tokenUsageJson, '{"total_tokens":3}');
  });

  test('configFromRow 透传生成参数与能力开关', () {
    final config = configFromRow(
      AiConfigRow(
        id: 'cfg1',
        name: 'DeepSeek',
        providerKey: 'deepseek',
        baseUrl: 'https://api.deepseek.com',
        model: 'deepseek-flash',
        temperature: 0.2,
        maxTokens: 4096,
        timeoutSeconds: 90,
        isActive: true,
        supportsTools: false,
        supportsStream: true,
        createdAt: ts,
        updatedAt: ts,
      ),
    );
    expect(config.temperature, 0.2);
    expect(config.maxTokens, 4096);
    expect(config.timeoutSeconds, 90);
    expect(config.isActive, isTrue);
    expect(config.supportsTools, isFalse);
    expect(config.storageKey, 'ai_key_cfg1');
  });

  test('toolCallFromRow 映射状态与耗时', () {
    final call = toolCallFromRow(
      AiToolCallRow(
        id: 'tc1',
        conversationId: 'c1',
        messageId: 'msg1',
        toolName: 'create_project',
        argumentsJson: '{"title":"新项目"}',
        resultSummary: '已创建「新项目」',
        status: 'completed',
        durationMs: 120,
        createdAt: ts,
        confirmedAt: ts + 5,
      ),
    );
    expect(call.toolName, 'create_project');
    expect(call.status, ToolCallStatus.completed);
    expect(call.durationMs, 120);
    expect(call.confirmedAt, ts + 5);
  });
}
