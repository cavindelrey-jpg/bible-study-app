import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../models/quiz_attempt.dart';

class DatabaseService {
  static const String _dbName = 'bible_study_app.db';
  static const int _dbVersion = 2;

  final DatabaseFactory? _customFactory;
  final String? _customPath;
  final Uuid _uuid;

  Database? _db;

  DatabaseService({
    DatabaseFactory? databaseFactory,
    String? customPath,
    Uuid? uuid,
  })  : _customFactory = databaseFactory,
        _customPath = customPath,
        _uuid = uuid ?? const Uuid();

  bool get isOpen => _db != null && _db!.isOpen;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    await init();
    return _db!;
  }

  Future<void> init() async {
    if (_db != null && _db!.isOpen) return;

    final factory = _customFactory ?? databaseFactory;
    final dbPath = _customPath ?? p.join(await factory.getDatabasesPath(), _dbName);

    _db = await factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.transaction((txn) async {
      await txn.execute('''
        CREATE TABLE user_profile (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          display_name TEXT NOT NULL DEFAULT '',
          onboarding_completed INTEGER NOT NULL DEFAULT 0,
          device_id TEXT NOT NULL,
          last_synced_at TEXT,
          voucher_code TEXT,
          primary_study_id TEXT,
          family TEXT,
          member_role TEXT
        )
      ''');

      await txn.execute('''
        CREATE TABLE quiz_attempts (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          client_attempt_id TEXT NOT NULL UNIQUE,
          study_id TEXT NOT NULL,
          quiz_id TEXT,
          quiz_category TEXT NOT NULL,
          score INTEGER NOT NULL,
          max_score INTEGER NOT NULL,
          accuracy_pct REAL NOT NULL,
          duration_seconds INTEGER,
          completed_at TEXT NOT NULL,
          is_synced INTEGER NOT NULL DEFAULT 0,
          synced_at TEXT
        )
      ''');

      await txn.execute('''
        CREATE INDEX idx_quiz_attempts_study_cat
        ON quiz_attempts (study_id, quiz_category)
      ''');

      await txn.execute('''
        CREATE TABLE daily_completions (
          activity_id TEXT PRIMARY KEY,
          study_id TEXT NOT NULL,
          day_number INTEGER NOT NULL,
          calendar_date TEXT NOT NULL,
          score INTEGER NOT NULL,
          max_score INTEGER NOT NULL,
          completed_at TEXT NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE INDEX idx_daily_completions_date
        ON daily_completions (calendar_date)
      ''');

      await txn.execute('''
        CREATE TABLE daily_meta (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE TABLE sync_queue (
          client_attempt_id TEXT PRIMARY KEY,
          payload_json TEXT NOT NULL,
          retry_count INTEGER NOT NULL DEFAULT 0,
          last_error TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');

      await txn.insert('user_profile', {
        'id': 1,
        'display_name': '',
        'onboarding_completed': 0,
        'device_id': _uuid.v4(),
        'last_synced_at': null,
      });
    });
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.transaction((txn) async {
        await txn.execute('ALTER TABLE user_profile ADD COLUMN voucher_code TEXT');
        await txn.execute('ALTER TABLE user_profile ADD COLUMN primary_study_id TEXT');
        await txn.execute('ALTER TABLE user_profile ADD COLUMN family TEXT');
        await txn.execute('ALTER TABLE user_profile ADD COLUMN member_role TEXT');
      });
    }
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
  }

  // ---------------------------------------------------------------------------
  // User Profile
  // ---------------------------------------------------------------------------

  Future<UserProfile> getUserProfile() async {
    final db = await database;
    final rows = await db.query('user_profile', where: 'id = 1', limit: 1);
    if (rows.isEmpty) {
      final deviceId = _uuid.v4();
      await db.insert('user_profile', {
        'id': 1,
        'display_name': '',
        'onboarding_completed': 0,
        'device_id': deviceId,
        'last_synced_at': null,
      });
      return UserProfile(
        displayName: '',
        onboardingCompleted: false,
        deviceId: deviceId,
      );
    }
    final row = rows.first;
    return UserProfile(
      displayName: row['display_name'] as String? ?? '',
      onboardingCompleted: (row['onboarding_completed'] as int? ?? 0) == 1,
      deviceId: row['device_id'] as String? ?? _uuid.v4(),
      lastSyncedAt: row['last_synced_at'] != null
          ? DateTime.parse(row['last_synced_at'] as String).toLocal()
          : null,
      voucherCode: row['voucher_code'] as String?,
      primaryStudyId: row['primary_study_id'] as String?,
      family: MemberFamily.fromDbValue(row['family'] as String?),
      memberRole: MemberRole.fromDbValue(row['member_role'] as String?),
    );
  }

  Future<void> saveUserProfile({
    required String displayName,
    required bool onboardingCompleted,
    String? voucherCode,
    String? primaryStudyId,
    MemberFamily? family,
    MemberRole? memberRole,
  }) async {
    final db = await database;
    final updates = <String, Object?>{
      'display_name': displayName.trim(),
      'onboarding_completed': onboardingCompleted ? 1 : 0,
    };
    if (voucherCode != null) updates['voucher_code'] = voucherCode;
    if (primaryStudyId != null) updates['primary_study_id'] = primaryStudyId;
    if (family != null) updates['family'] = family.dbValue;
    if (memberRole != null) updates['member_role'] = memberRole.dbValue;

    await db.update(
      'user_profile',
      updates,
      where: 'id = 1',
    );
  }

  Future<void> updateLastSyncedAt(DateTime syncedAt) async {
    final db = await database;
    await db.update(
      'user_profile',
      {'last_synced_at': syncedAt.toUtc().toIso8601String()},
      where: 'id = 1',
    );
  }

  // ---------------------------------------------------------------------------
  // Quiz Attempts & Sync Queue
  // ---------------------------------------------------------------------------

  /// Saves a quiz attempt locally and enqueues it for background Supabase sync
  /// inside a single SQLite transaction.
  Future<QuizAttempt> recordQuizAttempt({
    required String studyId,
    String? quizId,
    required QuizCategory category,
    required int score,
    required int maxScore,
    int? durationSeconds,
    DateTime? completedAt,
  }) async {
    final db = await database;
    final now = completedAt ?? DateTime.now();
    final safeMax = maxScore > 0 ? maxScore : 1;
    final safeScore = score.clamp(0, safeMax);
    final accuracyPct = double.parse(
      ((safeScore / safeMax) * 100.0).toStringAsFixed(2),
    );
    final attempt = QuizAttempt(
      clientAttemptId: _uuid.v4(),
      studyId: studyId,
      quizId: quizId,
      category: category,
      score: safeScore,
      maxScore: safeMax,
      accuracyPct: accuracyPct,
      durationSeconds: durationSeconds,
      completedAt: now,
      isSynced: false,
    );

    final insertedId = await db.transaction<int>((txn) async {
      final id = await txn.insert('quiz_attempts', attempt.toMap());
      final payload = jsonEncode({
        'client_attempt_id': attempt.clientAttemptId,
        'study_id': attempt.studyId,
        'quiz_id': attempt.quizId,
        'quiz_category': attempt.category.dbValue,
        'score': attempt.score,
        'max_score': attempt.maxScore,
        'duration_seconds': attempt.durationSeconds,
        'completed_at': attempt.completedAt.toUtc().toIso8601String(),
      });
      final isoNow = DateTime.now().toUtc().toIso8601String();
      await txn.insert(
        'sync_queue',
        {
          'client_attempt_id': attempt.clientAttemptId,
          'payload_json': payload,
          'retry_count': 0,
          'last_error': null,
          'created_at': isoNow,
          'updated_at': isoNow,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return id;
    });

    return QuizAttempt(
      localId: insertedId,
      clientAttemptId: attempt.clientAttemptId,
      studyId: attempt.studyId,
      quizId: attempt.quizId,
      category: attempt.category,
      score: attempt.score,
      maxScore: attempt.maxScore,
      accuracyPct: attempt.accuracyPct,
      durationSeconds: attempt.durationSeconds,
      completedAt: attempt.completedAt,
      isSynced: false,
    );
  }

  Future<List<QuizAttempt>> getAttemptsForStudy(String studyId) async {
    final db = await database;
    final rows = await db.query(
      'quiz_attempts',
      where: 'study_id = ?',
      whereArgs: [studyId],
      orderBy: 'completed_at DESC',
    );
    return rows.map(QuizAttempt.fromMap).toList(growable: false);
  }

  Future<List<QuizAttempt>> getAllAttempts({int? limit}) async {
    final db = await database;
    final rows = await db.query(
      'quiz_attempts',
      orderBy: 'completed_at DESC',
      limit: limit,
    );
    return rows.map(QuizAttempt.fromMap).toList(growable: false);
  }

  Future<StudyProgress> getStudyProgress(
    String studyId, {
    int mcqMaxScore = 20,
    int structuralMaxScore = 20,
    int essayMaxScore = 20,
    int dailyTotalCount = 15,
  }) async {
    final db = await database;
    final attempts = await getAttemptsForStudy(studyId);
    final dailyRows = await db.query(
      'daily_completions',
      where: 'study_id = ?',
      whereArgs: [studyId],
    );

    var mcqCompleted = false;
    var mcqBest = 0;
    var structCompleted = false;
    var structBest = 0;
    var essayCompleted = false;
    var essayBest = 0;

    for (final a in attempts) {
      if (a.category == QuizCategory.mcq) {
        mcqCompleted = true;
        if (a.score > mcqBest) mcqBest = a.score;
      } else if (a.category == QuizCategory.structural) {
        structCompleted = true;
        if (a.score > structBest) structBest = a.score;
      } else if (a.category == QuizCategory.essay) {
        essayCompleted = true;
        if (a.score > essayBest) essayBest = a.score;
      }
    }

    return StudyProgress(
      studyId: studyId,
      mcqCompleted: mcqCompleted,
      mcqBestScore: mcqBest,
      mcqMaxScore: mcqMaxScore,
      structuralCompleted: structCompleted,
      structuralBestScore: structBest,
      structuralMaxScore: structuralMaxScore,
      essayCompleted: essayCompleted,
      essayBestScore: essayBest,
      essayMaxScore: essayMaxScore,
      dailyCompletedCount: dailyRows.length,
      dailyTotalCount: dailyTotalCount,
      totalAttempts: attempts.length,
    );
  }

  // ---------------------------------------------------------------------------
  // Sync Queue Management
  // ---------------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> getPendingSyncItems({int limit = 25}) async {
    final db = await database;
    final rows = await db.query(
      'sync_queue',
      orderBy: 'created_at ASC',
      limit: limit,
    );
    return rows.map((row) {
      final decoded =
          jsonDecode(row['payload_json'] as String) as Map<String, dynamic>;
      decoded['retry_count'] = row['retry_count'];
      return decoded;
    }).toList(growable: false);
  }

  Future<int> getPendingSyncCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) AS cnt FROM sync_queue');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> markAttemptSynced(
    String clientAttemptId,
    DateTime syncedAt,
  ) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'quiz_attempts',
        {
          'is_synced': 1,
          'synced_at': syncedAt.toUtc().toIso8601String(),
        },
        where: 'client_attempt_id = ?',
        whereArgs: [clientAttemptId],
      );
      await txn.delete(
        'sync_queue',
        where: 'client_attempt_id = ?',
        whereArgs: [clientAttemptId],
      );
    });
  }

  Future<void> recordSyncFailure(String clientAttemptId, String error) async {
    final db = await database;
    await db.rawUpdate(
      '''
      UPDATE sync_queue
      SET retry_count = retry_count + 1,
          last_error = ?,
          updated_at = ?
      WHERE client_attempt_id = ?
      ''',
      [error, DateTime.now().toUtc().toIso8601String(), clientAttemptId],
    );
  }

  // ---------------------------------------------------------------------------
  // Daily Completions & Metadata
  // ---------------------------------------------------------------------------

  Future<void> saveDailyCompletion(DailyCompletionRecord record) async {
    final db = await database;
    await db.insert(
      'daily_completions',
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<DailyCompletionRecord>> getDailyCompletionsForStudy(
    String studyId,
  ) async {
    final db = await database;
    final rows = await db.query(
      'daily_completions',
      where: 'study_id = ?',
      whereArgs: [studyId],
      orderBy: 'day_number ASC',
    );
    return rows.map(DailyCompletionRecord.fromMap).toList(growable: false);
  }

  Future<int> getDailyCompletionCountForDate(String calendarDate) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM daily_completions WHERE calendar_date = ?',
      [calendarDate],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<bool> isDailyActivityCompleted(String activityId) async {
    final db = await database;
    final rows = await db.query(
      'daily_completions',
      columns: ['activity_id'],
      where: 'activity_id = ?',
      whereArgs: [activityId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<String?> getDailyMeta(String key) async {
    final db = await database;
    final rows = await db.query(
      'daily_meta',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setDailyMeta(String key, String value) async {
    final db = await database;
    await db.insert(
      'daily_meta',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
