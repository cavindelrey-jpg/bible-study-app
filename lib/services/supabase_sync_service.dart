import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/quiz_attempt.dart';
import 'database_service.dart';

class SyncRunResult {
  final SyncStatus status;
  final int syncedCount;
  final int failedCount;
  final String? errorMessage;

  const SyncRunResult({
    required this.status,
    this.syncedCount = 0,
    this.failedCount = 0,
    this.errorMessage,
  });
}

class SupabaseSyncService {
  static const String supabaseUrl =
      String.fromEnvironment('SUPABASE_URL', defaultValue: '');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');
  static const String appVersion = '1.0.0';

  final DatabaseService _db;
  bool _initialized = false;

  SupabaseSyncService(this._db);

  bool get isConfigured =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  bool get isReady => isConfigured && _initialized;

  /// Initializes Supabase if credentials were provided via `--dart-define`.
  /// Gracefully enters offline-only mode when unset.
  Future<bool> init() async {
    if (!isConfigured) {
      return false;
    }
    if (_initialized) return true;
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        anonKey: supabaseAnonKey,
      );
      _initialized = true;
      return true;
    } catch (_) {
      _initialized = false;
      return false;
    }
  }

  /// Ensures an anonymous Supabase auth session exists for identity continuity.
  Future<bool> ensureAnonymousSession() async {
    if (!isReady) return false;
    try {
      final auth = Supabase.instance.client.auth;
      if (auth.currentSession != null) return true;
      final response = await auth.signInAnonymously();
      return response.session != null;
    } catch (_) {
      return false;
    }
  }

  /// Syncs all pending queued quiz attempts to Supabase using the idempotent
  /// `submit_quiz_attempt` RPC. Never throws or blocks local usage.
  Future<SyncRunResult> syncPendingAttempts() async {
    if (!isConfigured) {
      return const SyncRunResult(status: SyncStatus.backendUnavailable);
    }
    if (!_initialized) {
      final ok = await init();
      if (!ok) {
        return const SyncRunResult(status: SyncStatus.backendUnavailable);
      }
    }

    final authed = await ensureAnonymousSession();
    if (!authed) {
      return const SyncRunResult(
        status: SyncStatus.syncFailed,
        errorMessage: 'Unable to establish anonymous session.',
      );
    }

    final profile = await _db.getUserProfile();
    final pending = await _db.getPendingSyncItems();
    if (pending.isEmpty) {
      return const SyncRunResult(status: SyncStatus.online, syncedCount: 0);
    }

    final client = Supabase.instance.client;
    var syncedCount = 0;
    var failedCount = 0;
    String? lastError;

    for (final item in pending) {
      final clientAttemptId = item['client_attempt_id'] as String;
      try {
        await client.rpc<dynamic>(
          'submit_quiz_attempt',
          params: {
            'p_client_attempt_id': clientAttemptId,
            'p_study_id': item['study_id'],
            'p_quiz_category': item['quiz_category'],
            'p_score': item['score'],
            'p_max_score': item['max_score'],
            'p_completed_at': item['completed_at'],
            'p_quiz_id': item['quiz_id'],
            'p_duration_seconds': item['duration_seconds'],
            'p_display_name':
                profile.displayName.length >= 2 ? profile.displayName : null,
            'p_device_id': profile.deviceId,
            'p_app_version': appVersion,
          },
        );
        final syncedAt = DateTime.now();
        await _db.markAttemptSynced(clientAttemptId, syncedAt);
        await _db.updateLastSyncedAt(syncedAt);
        syncedCount++;
      } catch (e) {
        failedCount++;
        lastError = e.toString();
        await _db.recordSyncFailure(clientAttemptId, lastError);
      }
    }

    return SyncRunResult(
      status: failedCount > 0 ? SyncStatus.syncFailed : SyncStatus.online,
      syncedCount: syncedCount,
      failedCount: failedCount,
      errorMessage: lastError,
    );
  }

  /// Fetches public leaderboard rankings from `leaderboard_view`.
  /// Returns an empty list gracefully when offline or unconfigured.
  Future<List<LeaderboardEntry>> fetchLeaderboard({
    String? studyId,
    QuizCategory? category,
    int limit = 50,
  }) async {
    if (!isReady) {
      if (isConfigured) {
        final ok = await init();
        if (!ok) return const [];
      } else {
        return const [];
      }
    }

    try {
      var query = Supabase.instance.client.from('leaderboard_view').select();
      if (studyId != null && studyId.isNotEmpty) {
        query = query.eq('study_id', studyId);
      }
      if (category != null) {
        query = query.eq('quiz_category', category.dbValue);
      }
      final rows = await query.order('rank', ascending: true).limit(limit);
      return rows
          .map((row) => LeaderboardEntry.fromJson(row))
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }
}
