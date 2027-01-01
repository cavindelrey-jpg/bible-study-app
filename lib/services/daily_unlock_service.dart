import '../models/quiz_attempt.dart';
import '../models/study_content.dart';
import 'database_service.dart';

typedef ClockProvider = DateTime Function();

class DailyUnlockService {
  static const int maxExamsPerDay = 3;
  static const int questionsPerDailyExam = 15;
  static const int maxActivitiesPerDay = maxExamsPerDay * questionsPerDailyExam; // 45
  static const String _highestSeenDateKey = 'highest_seen_calendar_date';

  final DatabaseService _db;
  final ClockProvider _clock;

  DailyUnlockService(
    this._db, {
    ClockProvider? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Formats a [DateTime] as local calendar date `YYYY-MM-DD`.
  static String formatCalendarDate(DateTime dt) {
    final local = dt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Resolves the effective calendar date while protecting against local clock
  /// rollbacks. If the device clock is set backwards, we retain the highest
  /// seen date so the daily 3-activity cap cannot be bypassed, while previously
  /// unlocked/completed activities remain accessible.
  Future<({String effectiveDate, bool rollbackDetected})>
      _resolveEffectiveDate() async {
    final deviceDate = formatCalendarDate(_clock());
    final highestSeen = await _db.getDailyMeta(_highestSeenDateKey);

    if (highestSeen == null) {
      await _db.setDailyMeta(_highestSeenDateKey, deviceDate);
      return (effectiveDate: deviceDate, rollbackDetected: false);
    }

    if (deviceDate.compareTo(highestSeen) < 0) {
      return (effectiveDate: highestSeen, rollbackDetected: true);
    }

    if (deviceDate.compareTo(highestSeen) > 0) {
      await _db.setDailyMeta(_highestSeenDateKey, deviceDate);
    }

    return (effectiveDate: deviceDate, rollbackDetected: false);
  }

  /// Computes the current [DailyUnlockState] for a given [BibleStudy].
  ///
  /// Rules:
  /// - Previously completed activities are ALWAYS unlocked for revisiting.
  /// - Up to [maxActivitiesPerDay] (3) new activities can be unlocked/completed
  ///   per calendar day globally across the app.
  Future<DailyUnlockState> getUnlockState(BibleStudy study) async {
    final dateInfo = await _resolveEffectiveDate();
    final completions = await _db.getDailyCompletionsForStudy(study.id);
    final completedIds = completions.map((c) => c.activityId).toSet();
    final completedTodayGlobal =
        await _db.getDailyCompletionCountForDate(dateInfo.effectiveDate);

    final remainingToday =
        (maxActivitiesPerDay - completedTodayGlobal).clamp(0, maxActivitiesPerDay);

    final unlockedIds = <String>{...completedIds};
    var newlyUnlocked = 0;
    for (final activity in study.dailyQuizzes) {
      if (completedIds.contains(activity.id)) continue;
      if (newlyUnlocked < remainingToday) {
        unlockedIds.add(activity.id);
        newlyUnlocked++;
      } else {
        break;
      }
    }

    return DailyUnlockState(
      studyId: study.id,
      unlockedActivityIds: unlockedIds,
      completedActivityIds: completedIds,
      completedTodayGlobal: completedTodayGlobal,
      maxPerDay: maxActivitiesPerDay,
      effectiveCalendarDate: dateInfo.effectiveDate,
      clockRollbackDetected: dateInfo.rollbackDetected,
    );
  }

  /// Records completion of a daily activity.
  ///
  /// - Revisiting an already completed activity is always allowed and does NOT
  ///   consume today's daily quota.
  /// - Completing a new activity requires remaining daily quota (> 0).
  /// Returns `true` if recorded, or `false` if blocked by the daily limit.
  Future<bool> completeDailyActivity({
    required BibleStudy study,
    required DailyActivity activity,
    required int score,
    required int maxScore,
  }) async {
    final alreadyCompleted = await _db.isDailyActivityCompleted(activity.id);
    final dateInfo = await _resolveEffectiveDate();

    if (!alreadyCompleted) {
      final completedToday =
          await _db.getDailyCompletionCountForDate(dateInfo.effectiveDate);
      if (completedToday >= maxActivitiesPerDay) {
        return false;
      }
      await _db.saveDailyCompletion(
        DailyCompletionRecord(
          studyId: study.id,
          activityId: activity.id,
          dayNumber: activity.day,
          calendarDate: dateInfo.effectiveDate,
          score: score,
          maxScore: maxScore,
          completedAt: _clock(),
        ),
      );
    }
    return true;
  }

  /// Records completion of a full 15-question daily exam for a chapter.
  /// Returns `true` if allowed and saved, or `false` if today's daily quota
  /// (45 questions / 3 full daily exams) would be exceeded for brand-new items.
  Future<bool> completeDailyExam({
    required BibleStudy study,
    required Map<String, int> scoresByActivityId,
  }) async {
    final dateInfo = await _resolveEffectiveDate();
    final completedToday =
        await _db.getDailyCompletionCountForDate(dateInfo.effectiveDate);

    var newCount = 0;
    for (final activity in study.dailyQuizzes) {
      final done = await _db.isDailyActivityCompleted(activity.id);
      if (!done) newCount++;
    }

    if (newCount > 0 && completedToday + newCount > maxActivitiesPerDay) {
      return false;
    }

    for (final activity in study.dailyQuizzes) {
      final alreadyCompleted = await _db.isDailyActivityCompleted(activity.id);
      if (!alreadyCompleted) {
        await _db.saveDailyCompletion(
          DailyCompletionRecord(
            studyId: study.id,
            activityId: activity.id,
            dayNumber: activity.day,
            calendarDate: dateInfo.effectiveDate,
            score: scoresByActivityId[activity.id] ?? 0,
            maxScore: 1,
            completedAt: _clock(),
          ),
        );
      }
    }
    return true;
  }
}
