import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/content_loader.dart';
import '../services/daily_unlock_service.dart';
import '../services/database_service.dart';
import '../services/scripture_hymn_loader.dart';
import '../services/supabase_sync_service.dart';
import '../services/text_comparison_engine.dart';
import '../services/voucher_service.dart';

class AppState extends ChangeNotifier {
  final ContentLoader contentLoader;
  final ScriptureHymnLoader scriptureHymnLoader;
  final DatabaseService databaseService;
  final DailyUnlockService dailyUnlockService;
  final SupabaseSyncService syncService;
  final TextComparisonEngine textComparisonEngine;
  final Connectivity _connectivity;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  bool _isInitialized = false;
  bool _isLoading = true;
  String? _contentError;

  StudyContentBundle? _contentBundle;
  Map<String, StudyScriptureHymn> _scriptureHymns = const {};
  UserProfile _userProfile = const UserProfile(
    displayName: '',
    onboardingCompleted: false,
    deviceId: '',
  );

  final Map<String, StudyProgress> _studyProgress = {};
  final Map<String, DailyUnlockState> _dailyUnlockStates = {};
  List<QuizAttempt> _recentAttempts = const [];
  List<LeaderboardEntry> _leaderboard = const [];

  SyncStatus _syncStatus = SyncStatus.localContentAvailable;
  SyncStatus _contentStatus = SyncStatus.localContentMissing;
  bool _isOnline = false;
  int _pendingSyncCount = 0;
  String? _lastSyncError;

  factory AppState({
    ContentLoader? contentLoader,
    ScriptureHymnLoader? scriptureHymnLoader,
    DatabaseService? databaseService,
    DailyUnlockService? dailyUnlockService,
    SupabaseSyncService? syncService,
    TextComparisonEngine? textComparisonEngine,
    Connectivity? connectivity,
  }) {
    final db = databaseService ?? DatabaseService();
    return AppState._(
      contentLoader: contentLoader ?? const ContentLoader(),
      scriptureHymnLoader: scriptureHymnLoader ?? const ScriptureHymnLoader(),
      databaseService: db,
      dailyUnlockService: dailyUnlockService ?? DailyUnlockService(db),
      syncService: syncService ?? SupabaseSyncService(db),
      textComparisonEngine:
          textComparisonEngine ?? const TextComparisonEngine(),
      connectivity: connectivity ?? Connectivity(),
    );
  }

  AppState._({
    required this.contentLoader,
    required this.scriptureHymnLoader,
    required this.databaseService,
    required this.dailyUnlockService,
    required this.syncService,
    required this.textComparisonEngine,
    required Connectivity connectivity,
  }) : _connectivity = connectivity;

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  String? get contentError => _contentError;

  StudyContentBundle? get contentBundle => _contentBundle;
  BookMetadata? get metadata => _contentBundle?.metadata;
  List<BibleStudy> get studies => _contentBundle?.studies ?? const [];

  UserProfile get userProfile => _userProfile;
  bool get onboardingCompleted => _userProfile.onboardingCompleted;
  bool get isRegistered => _userProfile.isRegistered;
  String get displayName => _userProfile.displayName;
  String? get voucherCode => _userProfile.voucherCode;
  MemberFamily? get family => _userProfile.family;
  MemberRole? get memberRole => _userProfile.memberRole;
  BibleStudy? get primaryStudy => _userProfile.primaryStudyId != null
      ? findStudyById(_userProfile.primaryStudyId!)
      : null;

  StudyScriptureHymn? scriptureHymnForStudy(String studyId) {
    return _scriptureHymns[studyId];
  }

  SyncStatus get syncStatus => _syncStatus;
  SyncStatus get contentStatus => _contentStatus;
  bool get isOnline => _isOnline;
  bool get isBackendConfigured => syncService.isConfigured;
  int get pendingSyncCount => _pendingSyncCount;
  String? get lastSyncError => _lastSyncError;

  List<QuizAttempt> get recentAttempts => _recentAttempts;
  List<LeaderboardEntry> get leaderboard => _leaderboard;

  StudyProgress progressForStudy(String studyId) {
    return _studyProgress[studyId] ?? StudyProgress(studyId: studyId);
  }

  DailyUnlockState? dailyUnlockForStudy(String studyId) {
    return _dailyUnlockStates[studyId];
  }

  BibleStudy? findStudyById(String studyId) {
    return _contentBundle?.findStudyById(studyId);
  }

  double get overallCompletionPercentage {
    if (studies.isEmpty) return 0.0;
    var sum = 0.0;
    for (final study in studies) {
      sum += progressForStudy(study.id).overallCompletionRatio;
    }
    return double.parse(((sum / studies.length) * 100.0).toStringAsFixed(1));
  }

  int get totalCompletedQuizzes {
    var count = 0;
    for (final p in _studyProgress.values) {
      if (p.mcqCompleted) count++;
      if (p.structuralCompleted) count++;
      if (p.essayCompleted) count++;
      count += p.dailyCompletedCount;
    }
    return count;
  }

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  Future<void> initialize() async {
    if (_isInitialized) return;
    _isLoading = true;
    notifyListeners();

    try {
      await databaseService.init();
      _userProfile = await databaseService.getUserProfile();
      _pendingSyncCount = await databaseService.getPendingSyncCount();
    } catch (e) {
      _lastSyncError = 'Local database init error: $e';
    }

    try {
      _contentBundle = await contentLoader.loadFromAssets();
      _contentStatus = SyncStatus.localContentAvailable;
      _contentError = null;
    } catch (e) {
      _contentStatus = SyncStatus.localContentMissing;
      _contentError = e.toString();
    }

    _scriptureHymns = await scriptureHymnLoader.loadFromAssets();

    await refreshProgressAndUnlocks();

    // Check connectivity and start listener without blocking offline startup.
    try {
      final results = await _connectivity.checkConnectivity();
      _isOnline = results.any((r) => r != ConnectivityResult.none);
      _connectivitySub = _connectivity.onConnectivityChanged.listen(
        _handleConnectivityChange,
      );
    } catch (_) {
      _isOnline = false;
    }

    if (!syncService.isConfigured) {
      _syncStatus = SyncStatus.backendUnavailable;
    } else if (!_isOnline) {
      _syncStatus = SyncStatus.offline;
    } else {
      await syncService.init();
      _syncStatus = SyncStatus.online;
    }

    _isInitialized = true;
    _isLoading = false;
    notifyListeners();

    // Opportunistic background sync if online and configured.
    if (_isOnline && syncService.isConfigured && _pendingSyncCount > 0) {
      unawaited(syncNow());
    }
  }

  void _handleConnectivityChange(List<ConnectivityResult> results) {
    final nowOnline = results.any((r) => r != ConnectivityResult.none);
    if (nowOnline == _isOnline) return;
    _isOnline = nowOnline;

    if (!syncService.isConfigured) {
      _syncStatus = SyncStatus.backendUnavailable;
    } else if (!_isOnline) {
      _syncStatus = SyncStatus.offline;
    } else {
      _syncStatus = SyncStatus.online;
      if (_pendingSyncCount > 0) {
        unawaited(syncNow());
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // User Profile & Onboarding
  // ---------------------------------------------------------------------------

  Future<bool> completeOnboarding({
    required String name,
    required String voucherCode,
    required String primaryStudyId,
    required MemberFamily family,
    required MemberRole memberRole,
  }) async {
    final trimmed = name.trim();
    if (trimmed.length < 2) return false;
    if (!VoucherService.isValid(voucherCode)) return false;
    final normalizedVoucher = VoucherService.normalize(voucherCode);

    await databaseService.saveUserProfile(
      displayName: trimmed,
      onboardingCompleted: true,
      voucherCode: normalizedVoucher,
      primaryStudyId: primaryStudyId,
      family: family,
      memberRole: memberRole,
    );
    _userProfile = _userProfile.copyWith(
      displayName: trimmed,
      onboardingCompleted: true,
      voucherCode: normalizedVoucher,
      primaryStudyId: primaryStudyId,
      family: family,
      memberRole: memberRole,
    );
    notifyListeners();
    return true;
  }

  Future<void> updateDisplayName(String name) async {
    final trimmed = name.trim();
    if (trimmed.length < 2) return;
    await databaseService.saveUserProfile(
      displayName: trimmed,
      onboardingCompleted: _userProfile.onboardingCompleted,
    );
    _userProfile = _userProfile.copyWith(displayName: trimmed);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Progress, Quizzes, Daily Unlocks
  // ---------------------------------------------------------------------------

  Future<void> refreshProgressAndUnlocks() async {
    for (final study in studies) {
      _studyProgress[study.id] = await databaseService.getStudyProgress(
        study.id,
        mcqMaxScore: study.mcqQuizzes.length,
        structuralMaxScore: study.structuralQuizzes.length,
        essayMaxScore: study.essayQuizzes.length,
        dailyTotalCount: study.dailyQuizzes.length,
      );
      _dailyUnlockStates[study.id] =
          await dailyUnlockService.getUnlockState(study);
    }
    _recentAttempts = await databaseService.getAllAttempts(limit: 50);
    _pendingSyncCount = await databaseService.getPendingSyncCount();
    notifyListeners();
  }

  Future<QuizAttempt> submitQuizAttempt({
    required String studyId,
    String? quizId,
    required QuizCategory category,
    required int score,
    required int maxScore,
    int? durationSeconds,
  }) async {
    final attempt = await databaseService.recordQuizAttempt(
      studyId: studyId,
      quizId: quizId,
      category: category,
      score: score,
      maxScore: maxScore,
      durationSeconds: durationSeconds,
    );

    await refreshProgressAndUnlocks();

    if (_isOnline && syncService.isConfigured) {
      unawaited(syncNow());
    }
    return attempt;
  }

  Future<bool> completeDailyActivity({
    required BibleStudy study,
    required DailyActivity activity,
    required int score,
    required int maxScore,
    int? durationSeconds,
  }) async {
    final allowed = await dailyUnlockService.completeDailyActivity(
      study: study,
      activity: activity,
      score: score,
      maxScore: maxScore,
    );
    if (!allowed) return false;

    await submitQuizAttempt(
      studyId: study.id,
      quizId: activity.id,
      category: QuizCategory.daily,
      score: score,
      maxScore: maxScore,
      durationSeconds: durationSeconds,
    );
    return true;
  }

  Future<bool> completeDailyExam({
    required BibleStudy study,
    required Map<String, int> scoresByActivityId,
    required int totalScore,
    required int maxScore,
    int? durationSeconds,
  }) async {
    final allowed = await dailyUnlockService.completeDailyExam(
      study: study,
      scoresByActivityId: scoresByActivityId,
    );
    if (!allowed) return false;

    await submitQuizAttempt(
      studyId: study.id,
      quizId: '${study.id}-daily-exam',
      category: QuizCategory.daily,
      score: totalScore,
      maxScore: maxScore,
      durationSeconds: durationSeconds,
    );
    return true;
  }

  TextComparisonResult evaluateEssay({
    required String expectedText,
    required String actualText,
    double passThreshold = TextComparisonEngine.defaultPassThreshold,
  }) {
    return textComparisonEngine.compare(
      expectedText: expectedText,
      actualText: actualText,
      passThreshold: passThreshold,
    );
  }

  TextComparisonResult evaluateMemorisation({
    required String expectedText,
    required String actualText,
    double passThreshold = TextComparisonEngine.defaultPassThreshold,
  }) {
    return evaluateEssay(
      expectedText: expectedText,
      actualText: actualText,
      passThreshold: passThreshold,
    );
  }

  StructuralEvaluationResult evaluateStructuralAnswer({
    required String expectedAnswer,
    required List<String> keyPoints,
    required String actualAnswer,
    double passThreshold = 60.0,
  }) {
    return textComparisonEngine.evaluateStructuralAnswer(
      expectedAnswer: expectedAnswer,
      keyPoints: keyPoints,
      actualAnswer: actualAnswer,
      passThreshold: passThreshold,
    );
  }

  // ---------------------------------------------------------------------------
  // Sync & Leaderboard
  // ---------------------------------------------------------------------------

  Future<SyncRunResult> syncNow() async {
    if (!syncService.isConfigured) {
      _syncStatus = SyncStatus.backendUnavailable;
      notifyListeners();
      return const SyncRunResult(status: SyncStatus.backendUnavailable);
    }
    if (!_isOnline) {
      _syncStatus = SyncStatus.offline;
      notifyListeners();
      return const SyncRunResult(status: SyncStatus.offline);
    }

    _syncStatus = SyncStatus.synchronising;
    _lastSyncError = null;
    notifyListeners();

    final result = await syncService.syncPendingAttempts();
    _syncStatus = result.status;
    _lastSyncError = result.errorMessage;
    _pendingSyncCount = await databaseService.getPendingSyncCount();
    _userProfile = await databaseService.getUserProfile();
    notifyListeners();
    return result;
  }

  Future<void> refreshLeaderboard({
    LeaderboardScope scope = LeaderboardScope.general,
    String? studyId,
    QuizCategory? category,
    MemberFamily? family,
    MemberRole? role,
  }) async {
    List<LeaderboardEntry> entries = const [];

    if (syncService.isConfigured && _isOnline) {
      entries = await syncService.fetchLeaderboard(
        studyId: scope == LeaderboardScope.study ? studyId : null,
        category: category,
      );
    }

    if (entries.isEmpty) {
      entries = _buildLocalLeaderboardPreview(
        scope: scope,
        studyId: studyId,
        category: category,
        family: family,
        role: role,
      );
    } else {
      entries = entries.where((e) {
        if (scope == LeaderboardScope.study &&
            studyId != null &&
            e.studyId != studyId) {
          return false;
        }
        if (scope == LeaderboardScope.family &&
            family != null &&
            e.family != family) {
          return false;
        }
        if (scope == LeaderboardScope.role &&
            role != null &&
            e.memberRole != role) {
          return false;
        }
        return true;
      }).toList(growable: false);
    }

    _leaderboard = entries;
    notifyListeners();
  }

  List<LeaderboardEntry> _buildLocalLeaderboardPreview({
    required LeaderboardScope scope,
    String? studyId,
    QuizCategory? category,
    MemberFamily? family,
    MemberRole? role,
  }) {
    if (scope == LeaderboardScope.family &&
        family != null &&
        _userProfile.family != family) {
      return const [];
    }
    if (scope == LeaderboardScope.role &&
        role != null &&
        _userProfile.memberRole != role) {
      return const [];
    }

    final bestByKey = <String, QuizAttempt>{};
    for (final attempt in _recentAttempts) {
      if (scope == LeaderboardScope.study &&
          studyId != null &&
          attempt.studyId != studyId) {
        continue;
      }
      if (category != null && attempt.category != category) {
        continue;
      }
      final key = '${attempt.studyId}|${attempt.category.dbValue}';
      final existing = bestByKey[key];
      if (existing == null || attempt.score > existing.score) {
        bestByKey[key] = attempt;
      }
    }

    final sorted = bestByKey.values.toList()
      ..sort((a, b) {
        final cmpScore = b.score.compareTo(a.score);
        if (cmpScore != 0) return cmpScore;
        return b.accuracyPct.compareTo(a.accuracyPct);
      });

    final name = _userProfile.displayName.isNotEmpty
        ? _userProfile.displayName
        : 'You';

    return [
      for (var i = 0; i < sorted.length; i++)
        LeaderboardEntry(
          studyId: sorted[i].studyId,
          studyTitle: findStudyById(sorted[i].studyId)?.title ?? sorted[i].studyId,
          quizCategory: sorted[i].category,
          displayName: name,
          score: sorted[i].score,
          maxScore: sorted[i].maxScore,
          accuracyPct: sorted[i].accuracyPct,
          durationSeconds: sorted[i].durationSeconds,
          achievedAt: sorted[i].completedAt,
          rank: i + 1,
          family: _userProfile.family,
          memberRole: _userProfile.memberRole,
        ),
    ];
  }
}
