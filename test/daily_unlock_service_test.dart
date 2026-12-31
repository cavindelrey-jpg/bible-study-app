import 'package:bible_study_app/models/study_content.dart';
import 'package:bible_study_app/services/daily_unlock_service.dart';
import 'package:bible_study_app/services/database_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

BibleStudy _buildSampleStudy() {
  return BibleStudy(
    id: 'study-2',
    number: 2,
    title: "Answer God's Call",
    scriptureReference: 'Joshua 1:10-18',
    psalm: 'Psalm 95:1-9',
    hymn: 'CHB 409',
    pages: '18-22',
    objectives: const ['Obj 1'],
    bibleReferences: const ['Joshua 1:10-18'],
    discussionQuestions: const ['Q1'],
    fullText: 'Full text',
    mcqQuizzes: const [],
    structuralQuizzes: const [],
    dailyQuizzes: [
      for (var day = 1; day <= 10; day++)
        DailyActivity(
          id: 'study-2-daily-$day',
          day: day,
          type: DailyActivityType.mcq,
          question: 'Question $day',
          options: const ['A', 'B'],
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
  final study = _buildSampleStudy();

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

  test('unlocks max 3 activities on day 1 and blocks 4th until next day',
      () async {
    final initial = await service.getUnlockState(study);
    expect(initial.unlockedActivityIds.length, 3);
    expect(initial.remainingToday, 3);

    for (var i = 0; i < 3; i++) {
      final ok = await service.completeDailyActivity(
        study: study,
        activity: study.dailyQuizzes[i],
        score: 1,
        maxScore: 1,
      );
      expect(ok, isTrue);
    }

    final afterThree = await service.getUnlockState(study);
    expect(afterThree.remainingToday, 0);
    expect(afterThree.canCompleteNewToday, isFalse);

    // 4th new activity on the same day must be blocked.
    final fourth = await service.completeDailyActivity(
      study: study,
      activity: study.dailyQuizzes[3],
      score: 1,
      maxScore: 1,
    );
    expect(fourth, isFalse);

    // Revisiting an already completed activity is always allowed.
    final revisit = await service.completeDailyActivity(
      study: study,
      activity: study.dailyQuizzes[0],
      score: 1,
      maxScore: 1,
    );
    expect(revisit, isTrue);

    // Advance calendar day by 1 -> 3 more unlock.
    fakeNow = DateTime(2026, 4, 2, 8, 0);
    final nextDay = await service.getUnlockState(study);
    expect(nextDay.remainingToday, 3);
    expect(nextDay.isUnlocked('study-2-daily-4'), isTrue);
    expect(nextDay.isUnlocked('study-2-daily-1'), isTrue);
  });

  test('clock rollback cannot bypass daily 3-activity cap', () async {
    for (var i = 0; i < 3; i++) {
      await service.completeDailyActivity(
        study: study,
        activity: study.dailyQuizzes[i],
        score: 1,
        maxScore: 1,
      );
    }

    // User rolls device clock back by 2 days.
    fakeNow = DateTime(2026, 3, 30, 10, 0);
    final rolledBack = await service.getUnlockState(study);
    expect(rolledBack.clockRollbackDetected, isTrue);
    expect(rolledBack.remainingToday, 0);

    final blocked = await service.completeDailyActivity(
      study: study,
      activity: study.dailyQuizzes[3],
      score: 1,
      maxScore: 1,
    );
    expect(blocked, isFalse);
  });
}
