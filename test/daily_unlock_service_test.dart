import 'package:bible_study_app/models/study_content.dart';
import 'package:bible_study_app/services/daily_unlock_service.dart';
import 'package:bible_study_app/services/database_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

BibleStudy _buildSampleStudy(String id, int number) {
  return BibleStudy(
    id: id,
    number: number,
    category: 'bible-study',
    title: 'Sample Study $number',
    scriptureReference: 'Joshua 1:1-9',
    psalm: 'Psalm 27',
    hymn: 'CHB 352',
    objectives: const ['Obj 1'],
    bibleReferences: const ['Joshua 1:1-9'],
    discussionQuestions: const ['Q1'],
    sections: const [
      StudySection(heading: 'Intro', paragraphs: ['Paragraph 1']),
    ],
    fullText: 'Paragraph 1',
    mcqQuizzes: const [],
    structuralQuizzes: const [],
    essayQuizzes: const [],
    dailyQuizzes: [
      for (var day = 1; day <= 15; day++)
        DailyActivity(
          id: '$id-daily-$day',
          day: day,
          type: day <= 6
              ? DailyActivityType.mcq
              : (day <= 12
                  ? DailyActivityType.structural
                  : DailyActivityType.essay),
          question: 'Question $day',
          options: const ['A', 'B', 'C', 'D'],
          correctIndex: 0,
          explanation: 'Exp',
        ),
    ],
  );
}

void main() {
  sqfliteFfiInit();

  late DatabaseService db;
  late DateTime fakeNow;
  late DailyUnlockService service;
  final studies = [
    _buildSampleStudy('study-1', 1),
    _buildSampleStudy('study-2', 2),
    _buildSampleStudy('study-3', 3),
    _buildSampleStudy('study-4', 4),
  ];

  setUp(() async {
    fakeNow = DateTime(2026, 4, 1, 9, 0);
    db = DatabaseService(
      databaseFactory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    await db.init();
    service = DailyUnlockService(db, clock: () => fakeNow);
  });

  tearDown(() async {
    await db.close();
  });

  test('allows up to 3 full 15-question daily exams (45 questions) per day',
      () async {
    for (var i = 0; i < 3; i++) {
      final study = studies[i];
      final ok = await service.completeDailyExam(
        study: study,
        scoresByActivityId: {
          for (final q in study.dailyQuizzes) q.id: 1,
        },
      );
      expect(ok, isTrue);
    }

    final stateAfterThree = await service.getUnlockState(studies[3]);
    expect(stateAfterThree.remainingToday, 0);
    expect(stateAfterThree.canCompleteNewToday, isFalse);

    // 4th new 15-question exam on the same day must be blocked.
    final fourth = await service.completeDailyExam(
      study: studies[3],
      scoresByActivityId: {
        for (final q in studies[3].dailyQuizzes) q.id: 1,
      },
    );
    expect(fourth, isFalse);

    // Revisiting an already completed exam is always allowed.
    final revisit = await service.completeDailyExam(
      study: studies[0],
      scoresByActivityId: {
        for (final q in studies[0].dailyQuizzes) q.id: 1,
      },
    );
    expect(revisit, isTrue);

    // Advance calendar day by 1 -> 4th exam unlocks.
    fakeNow = DateTime(2026, 4, 2, 8, 0);
    final nextDayState = await service.getUnlockState(studies[3]);
    expect(nextDayState.remainingToday, DailyUnlockService.maxActivitiesPerDay);
    expect(nextDayState.canCompleteNewToday, isTrue);
  });

  test('clock rollback cannot bypass daily 45-question / 3-exam cap', () async {
    for (var i = 0; i < 3; i++) {
      await service.completeDailyExam(
        study: studies[i],
        scoresByActivityId: {
          for (final q in studies[i].dailyQuizzes) q.id: 1,
        },
      );
    }

    fakeNow = DateTime(2026, 3, 30, 10, 0);
    final rolledBack = await service.getUnlockState(studies[3]);
    expect(rolledBack.clockRollbackDetected, isTrue);
    expect(rolledBack.remainingToday, 0);

    final blocked = await service.completeDailyExam(
      study: studies[3],
      scoresByActivityId: {
        for (final q in studies[3].dailyQuizzes) q.id: 1,
      },
    );
    expect(blocked, isFalse);
  });
}
