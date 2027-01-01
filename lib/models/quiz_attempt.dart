enum QuizCategory {
  mcq,
  structural,
  essay,
  daily;

  String get dbValue {
    switch (this) {
      case QuizCategory.mcq:
        return 'mcq';
      case QuizCategory.structural:
        return 'structural';
      case QuizCategory.essay:
        return 'essay';
      case QuizCategory.daily:
        return 'daily';
    }
  }

  String get label {
    switch (this) {
      case QuizCategory.mcq:
        return 'Multiple Choice';
      case QuizCategory.structural:
        return 'Structural';
      case QuizCategory.essay:
        return 'Essay';
      case QuizCategory.daily:
        return 'Daily';
    }
  }

  static QuizCategory fromDbValue(String value) {
    switch (value.toLowerCase().trim()) {
      case 'structural':
        return QuizCategory.structural;
      case 'essay':
        return QuizCategory.essay;
      case 'daily':
        return QuizCategory.daily;
      case 'mcq':
      default:
        return QuizCategory.mcq;
    }
  }
}

enum SyncStatus {
  online,
  offline,
  synchronising,
  syncFailed,
  backendUnavailable,
  localContentAvailable,
  localContentMissing;

  String get label {
    switch (this) {
      case SyncStatus.online:
        return 'Online';
      case SyncStatus.offline:
        return 'Offline';
      case SyncStatus.synchronising:
        return 'Synchronising';
      case SyncStatus.syncFailed:
        return 'Sync Failed';
      case SyncStatus.backendUnavailable:
        return 'Offline Mode';
      case SyncStatus.localContentAvailable:
        return 'Local Content Ready';
      case SyncStatus.localContentMissing:
        return 'Local Content Missing';
    }
  }
}

enum MemberFamily {
  faith,
  love,
  hope,
  peace,
  humility;

  String get label {
    switch (this) {
      case MemberFamily.faith:
        return 'Faith';
      case MemberFamily.love:
        return 'Love';
      case MemberFamily.hope:
        return 'Hope';
      case MemberFamily.peace:
        return 'Peace';
      case MemberFamily.humility:
        return 'Humility';
    }
  }

  String get dbValue => name;

  static MemberFamily? fromDbValue(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    switch (value.toLowerCase().trim()) {
      case 'faith':
        return MemberFamily.faith;
      case 'love':
        return MemberFamily.love;
      case 'hope':
        return MemberFamily.hope;
      case 'peace':
        return MemberFamily.peace;
      case 'humility':
        return MemberFamily.humility;
      default:
        return null;
    }
  }
}

enum MemberRole {
  brother,
  sister;

  String get label {
    switch (this) {
      case MemberRole.brother:
        return 'Brother';
      case MemberRole.sister:
        return 'Sister';
    }
  }

  String get dbValue => name;

  static MemberRole? fromDbValue(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    switch (value.toLowerCase().trim()) {
      case 'brother':
        return MemberRole.brother;
      case 'sister':
        return MemberRole.sister;
      default:
        return null;
    }
  }
}

enum LeaderboardScope {
  general,
  study,
  family,
  role;

  String get label {
    switch (this) {
      case LeaderboardScope.general:
        return 'General';
      case LeaderboardScope.study:
        return 'By Study';
      case LeaderboardScope.family:
        return 'By Family';
      case LeaderboardScope.role:
        return 'By Role';
    }
  }
}

class UserProfile {
  final String displayName;
  final bool onboardingCompleted;
  final String deviceId;
  final DateTime? lastSyncedAt;
  final String? voucherCode;
  final String? primaryStudyId;
  final MemberFamily? family;
  final MemberRole? memberRole;

  const UserProfile({
    required this.displayName,
    required this.onboardingCompleted,
    required this.deviceId,
    this.lastSyncedAt,
    this.voucherCode,
    this.primaryStudyId,
    this.family,
    this.memberRole,
  });

  bool get isRegistered =>
      onboardingCompleted && voucherCode != null && voucherCode!.isNotEmpty;

  UserProfile copyWith({
    String? displayName,
    bool? onboardingCompleted,
    String? deviceId,
    DateTime? lastSyncedAt,
    String? voucherCode,
    String? primaryStudyId,
    MemberFamily? family,
    MemberRole? memberRole,
  }) {
    return UserProfile(
      displayName: displayName ?? this.displayName,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      deviceId: deviceId ?? this.deviceId,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      voucherCode: voucherCode ?? this.voucherCode,
      primaryStudyId: primaryStudyId ?? this.primaryStudyId,
      family: family ?? this.family,
      memberRole: memberRole ?? this.memberRole,
    );
  }
}

class QuizAttempt {
  final int? localId;
  final String clientAttemptId;
  final String studyId;
  final String? quizId;
  final QuizCategory category;
  final int score;
  final int maxScore;
  final double accuracyPct;
  final int? durationSeconds;
  final DateTime completedAt;
  final bool isSynced;
  final DateTime? syncedAt;

  const QuizAttempt({
    this.localId,
    required this.clientAttemptId,
    required this.studyId,
    this.quizId,
    required this.category,
    required this.score,
    required this.maxScore,
    required this.accuracyPct,
    this.durationSeconds,
    required this.completedAt,
    this.isSynced = false,
    this.syncedAt,
  });

  Map<String, Object?> toMap() {
    return {
      if (localId != null) 'id': localId,
      'client_attempt_id': clientAttemptId,
      'study_id': studyId,
      'quiz_id': quizId,
      'quiz_category': category.dbValue,
      'score': score,
      'max_score': maxScore,
      'accuracy_pct': accuracyPct,
      'duration_seconds': durationSeconds,
      'completed_at': completedAt.toUtc().toIso8601String(),
      'is_synced': isSynced ? 1 : 0,
      'synced_at': syncedAt?.toUtc().toIso8601String(),
    };
  }

  factory QuizAttempt.fromMap(Map<String, Object?> map) {
    return QuizAttempt(
      localId: map['id'] as int?,
      clientAttemptId: map['client_attempt_id'] as String,
      studyId: map['study_id'] as String,
      quizId: map['quiz_id'] as String?,
      category: QuizCategory.fromDbValue(map['quiz_category'] as String),
      score: (map['score'] as num).toInt(),
      maxScore: (map['max_score'] as num).toInt(),
      accuracyPct: (map['accuracy_pct'] as num).toDouble(),
      durationSeconds: (map['duration_seconds'] as num?)?.toInt(),
      completedAt: DateTime.parse(map['completed_at'] as String).toLocal(),
      isSynced: (map['is_synced'] as int? ?? 0) == 1,
      syncedAt: map['synced_at'] != null
          ? DateTime.parse(map['synced_at'] as String).toLocal()
          : null,
    );
  }
}

class StudyProgress {
  final String studyId;
  final bool mcqCompleted;
  final int mcqBestScore;
  final int mcqMaxScore;
  final bool structuralCompleted;
  final int structuralBestScore;
  final int structuralMaxScore;
  final bool essayCompleted;
  final int essayBestScore;
  final int essayMaxScore;
  final int dailyCompletedCount;
  final int dailyTotalCount;
  final int totalAttempts;

  const StudyProgress({
    required this.studyId,
    this.mcqCompleted = false,
    this.mcqBestScore = 0,
    this.mcqMaxScore = 20,
    this.structuralCompleted = false,
    this.structuralBestScore = 0,
    this.structuralMaxScore = 20,
    this.essayCompleted = false,
    this.essayBestScore = 0,
    this.essayMaxScore = 20,
    this.dailyCompletedCount = 0,
    this.dailyTotalCount = 15,
    this.totalAttempts = 0,
  });

  double get overallCompletionRatio {
    final mcqPart = mcqCompleted ? 1.0 : 0.0;
    final structPart = structuralCompleted ? 1.0 : 0.0;
    final essayPart = essayCompleted ? 1.0 : 0.0;
    final dailyPart = dailyTotalCount > 0
        ? (dailyCompletedCount / dailyTotalCount).clamp(0.0, 1.0)
        : 0.0;
    return (mcqPart + structPart + essayPart + dailyPart) / 4.0;
  }
}

class DailyCompletionRecord {
  final String studyId;
  final String activityId;
  final int dayNumber;
  final String calendarDate; // YYYY-MM-DD in local time
  final int score;
  final int maxScore;
  final DateTime completedAt;

  const DailyCompletionRecord({
    required this.studyId,
    required this.activityId,
    required this.dayNumber,
    required this.calendarDate,
    required this.score,
    required this.maxScore,
    required this.completedAt,
  });

  Map<String, Object?> toMap() {
    return {
      'study_id': studyId,
      'activity_id': activityId,
      'day_number': dayNumber,
      'calendar_date': calendarDate,
      'score': score,
      'max_score': maxScore,
      'completed_at': completedAt.toUtc().toIso8601String(),
    };
  }

  factory DailyCompletionRecord.fromMap(Map<String, Object?> map) {
    return DailyCompletionRecord(
      studyId: map['study_id'] as String,
      activityId: map['activity_id'] as String,
      dayNumber: (map['day_number'] as num).toInt(),
      calendarDate: map['calendar_date'] as String,
      score: (map['score'] as num).toInt(),
      maxScore: (map['max_score'] as num).toInt(),
      completedAt: DateTime.parse(map['completed_at'] as String).toLocal(),
    );
  }
}

class DailyUnlockState {
  final String studyId;
  final Set<String> unlockedActivityIds;
  final Set<String> completedActivityIds;
  final int completedTodayGlobal;
  final int maxPerDay;
  final String effectiveCalendarDate;
  final bool clockRollbackDetected;

  const DailyUnlockState({
    required this.studyId,
    required this.unlockedActivityIds,
    required this.completedActivityIds,
    required this.completedTodayGlobal,
    required this.maxPerDay,
    required this.effectiveCalendarDate,
    this.clockRollbackDetected = false,
  });

  int get remainingToday =>
      (maxPerDay - completedTodayGlobal).clamp(0, maxPerDay);

  bool get canCompleteNewToday => remainingToday > 0;

  bool isUnlocked(String activityId) =>
      unlockedActivityIds.contains(activityId) ||
      completedActivityIds.contains(activityId);

  bool isCompleted(String activityId) =>
      completedActivityIds.contains(activityId);
}

class LeaderboardEntry {
  final String studyId;
  final String studyTitle;
  final QuizCategory quizCategory;
  final String displayName;
  final int score;
  final int maxScore;
  final double accuracyPct;
  final int? durationSeconds;
  final DateTime achievedAt;
  final int rank;
  final MemberFamily? family;
  final MemberRole? memberRole;

  const LeaderboardEntry({
    required this.studyId,
    required this.studyTitle,
    required this.quizCategory,
    required this.displayName,
    required this.score,
    required this.maxScore,
    required this.accuracyPct,
    this.durationSeconds,
    required this.achievedAt,
    required this.rank,
    this.family,
    this.memberRole,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      studyId: json['study_id'] as String? ?? '',
      studyTitle: json['study_title'] as String? ?? '',
      quizCategory:
          QuizCategory.fromDbValue(json['quiz_category'] as String? ?? 'mcq'),
      displayName: json['display_name'] as String? ?? 'Anonymous',
      score: (json['score'] as num?)?.toInt() ?? 0,
      maxScore: (json['max_score'] as num?)?.toInt() ?? 1,
      accuracyPct: (json['accuracy_pct'] as num?)?.toDouble() ?? 0.0,
      durationSeconds: (json['duration_seconds'] as num?)?.toInt(),
      achievedAt: json['achieved_at'] != null
          ? DateTime.parse(json['achieved_at'] as String).toLocal()
          : DateTime.now(),
      rank: (json['rank'] as num?)?.toInt() ?? 1,
      family: MemberFamily.fromDbValue(json['family'] as String?),
      memberRole: MemberRole.fromDbValue(json['member_role'] as String?),
    );
  }
}
