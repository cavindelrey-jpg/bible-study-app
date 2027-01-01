import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/diff_result_view.dart';
import '../widgets/study_progress_bar.dart';

class DailyQuizScreen extends StatefulWidget {
  final AppState appState;

  const DailyQuizScreen({
    super.key,
    required this.appState,
  });

  @override
  State<DailyQuizScreen> createState() => _DailyQuizScreenState();
}

class _DailyQuizScreenState extends State<DailyQuizScreen> {
  String? _selectedStudyId;

  String _chapterLabel(BibleStudy s) {
    if (s.isFrontMatter) return s.title;
    return 'Study ${s.number}: ${s.title}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studies = widget.appState.studies;
    if (studies.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Daily Exam')),
        body: const Center(child: Text('No chapters available.')),
      );
    }

    final primary = widget.appState.primaryStudy;
    final activeStudy = (_selectedStudyId != null
            ? widget.appState.findStudyById(_selectedStudyId!)
            : null) ??
        primary ??
        studies.first;

    final unlockState = widget.appState.dailyUnlockForStudy(activeStudy.id);
    final totalQuestions = activeStudy.dailyQuizzes.length;
    final completedCount = unlockState?.completedActivityIds.length ?? 0;
    final isExamCompleted =
        totalQuestions > 0 && completedCount >= totalQuestions;
    final canStart =
        isExamCompleted || (unlockState?.canCompleteNewToday ?? true);

    return Scaffold(
      appBar: AppBar(title: const Text('Daily Exam')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Locked primary study + Family + Role banner
          if (primary != null ||
              widget.appState.family != null ||
              widget.appState.memberRole != null) ...[
            Card(
              color: AppColors.surfaceSubtle,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (primary != null)
                      Chip(
                        avatar: const Icon(
                          Icons.lock_outline,
                          size: 16,
                          color: AppColors.crimson,
                        ),
                        label: Text(
                          'Primary: ${primary.isFrontMatter ? primary.title : 'Study ${primary.number}'}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    if (widget.appState.family != null)
                      Chip(
                        label: Text('${widget.appState.family!.label} Family'),
                      ),
                    if (widget.appState.memberRole != null)
                      Chip(
                        label: Text(widget.appState.memberRole!.label),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          DropdownButtonFormField<String>(
            initialValue: activeStudy.id,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Select Chapter',
            ),
            items: studies
                .map(
                  (s) => DropdownMenuItem<String>(
                    value: s.id,
                    child: Text(
                      _chapterLabel(s),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedStudyId = value);
              }
            },
          ),

          const SizedBox(height: AppSpacing.md),

          // Daily allowance status card
          if (unlockState != null)
            Card(
              color: AppColors.surfaceSubtle,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Today’s Daily Allowance',
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          '${unlockState.remainingToday} of ${unlockState.maxPerDay} left',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: unlockState.canCompleteNewToday
                                ? AppColors.sage
                                : AppColors.amber,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      unlockState.canCompleteNewToday
                          ? 'Each Daily Exam is a comprehensive $totalQuestions-question test mixing Multiple Choice, Structural, and Essay recall. Completed exams remain open to revisit anytime.'
                          : 'You have reached today’s daily limit. You can still revisit any completed daily exam.',
                      style: theme.textTheme.bodySmall,
                    ),
                    if (unlockState.clockRollbackDetected) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Device clock change detected — daily unlock schedule is preserved.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.amber,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

          const SizedBox(height: AppSpacing.md),

          // Chapter Daily Exam Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Daily Exam',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.crimson,
                        ),
                      ),
                      Chip(
                        backgroundColor: isExamCompleted
                            ? AppColors.sageSoft
                            : AppColors.crimsonSoft,
                        label: Text(
                          isExamCompleted
                              ? 'Completed ($completedCount/$totalQuestions)'
                              : '$totalQuestions Questions',
                          style: TextStyle(
                            color: isExamCompleted
                                ? AppColors.sage
                                : AppColors.crimson,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    activeStudy.title,
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Mixed format: Multiple Choice · Short Written Structural · Verbatim Essay Recall',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: totalQuestions > 0 && canStart
                          ? () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => _DailyExamRunnerScreen(
                                    appState: widget.appState,
                                    study: activeStudy,
                                    alreadyCompleted: isExamCompleted,
                                  ),
                                ),
                              );
                            }
                          : null,
                      icon: Icon(
                        isExamCompleted
                            ? Icons.replay_outlined
                            : Icons.play_arrow_outlined,
                      ),
                      label: Text(
                        isExamCompleted
                            ? 'Revisit Daily Exam ($totalQuestions Qs)'
                            : 'Start Daily Exam ($totalQuestions Qs)',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyExamRunnerScreen extends StatefulWidget {
  final AppState appState;
  final BibleStudy study;
  final bool alreadyCompleted;

  const _DailyExamRunnerScreen({
    required this.appState,
    required this.study,
    required this.alreadyCompleted,
  });

  @override
  State<_DailyExamRunnerScreen> createState() => _DailyExamRunnerScreenState();
}

class _DailyExamRunnerScreenState extends State<_DailyExamRunnerScreen> {
  final _textController = TextEditingController();
  final Map<String, int> _scoresByActivityId = {};

  int _index = 0;
  int? _selectedOption;
  StructuralEvaluationResult? _structuralResult;
  TextComparisonResult? _essayResult;
  bool _finished = false;
  late DateTime _startedAt;

  List<DailyActivity> get _questions => widget.study.dailyQuizzes;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  bool get _hasAnsweredCurrent {
    final q = _questions[_index];
    if (q.isMcq) return _selectedOption != null;
    if (q.isStructural) return _structuralResult != null;
    return _essayResult != null;
  }

  void _submitMcq(int optionIdx) {
    if (_selectedOption != null) return;
    final q = _questions[_index];
    final correct = optionIdx == (q.correctIndex ?? 0);
    setState(() {
      _selectedOption = optionIdx;
      _scoresByActivityId[q.id] = correct ? 1 : 0;
    });
  }

  void _submitStructural() {
    final q = _questions[_index];
    final res = widget.appState.evaluateStructuralAnswer(
      expectedAnswer: q.expectedAnswer ?? '',
      keyPoints: q.keyPoints ?? const [],
      actualAnswer: _textController.text,
    );
    setState(() {
      _structuralResult = res;
      _scoresByActivityId[q.id] = res.passed ? 1 : 0;
    });
  }

  void _submitEssay() {
    final q = _questions[_index];
    final res = widget.appState.evaluateEssay(
      expectedText: q.expectedText ?? '',
      actualText: _textController.text,
    );
    setState(() {
      _essayResult = res;
      _scoresByActivityId[q.id] = res.passed ? 1 : 0;
    });
  }

  Future<void> _next() async {
    if (_index + 1 < _questions.length) {
      setState(() {
        _index++;
        _selectedOption = null;
        _structuralResult = null;
        _essayResult = null;
        _textController.clear();
      });
    } else {
      final totalScore =
          _scoresByActivityId.values.fold<int>(0, (sum, v) => sum + v);
      final duration = DateTime.now().difference(_startedAt).inSeconds;
      await widget.appState.completeDailyExam(
        study: widget.study,
        scoresByActivityId: _scoresByActivityId,
        totalScore: totalScore,
        maxScore: _questions.length,
        durationSeconds: duration,
      );
      if (mounted) {
        setState(() => _finished = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_finished) {
      final totalScore =
          _scoresByActivityId.values.fold<int>(0, (sum, v) => sum + v);
      final pct =
          _questions.isEmpty ? 0.0 : (totalScore / _questions.length) * 100.0;
      return Scaffold(
        appBar: AppBar(title: const Text('Daily Exam Summary')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  pct >= 70 ? Icons.verified_outlined : Icons.school_outlined,
                  size: 56,
                  color: pct >= 70 ? AppColors.sage : AppColors.crimson,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Daily Exam Complete',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '$totalScore of ${_questions.length} passed (${pct.toStringAsFixed(0)}%)',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: AppColors.crimson,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Back to Daily Exam'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final q = _questions[_index];
    final typeLabel = q.isMcq
        ? 'Multiple Choice'
        : q.isStructural
            ? 'Structural'
            : 'Essay Recall';

    return Scaffold(
      appBar: AppBar(
        title: Text('Question ${_index + 1} of ${_questions.length}'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StudyProgressBar(progress: (_index + 1) / _questions.length),
              const SizedBox(height: AppSpacing.sm),
              Text(
                typeLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.crimson,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              if (q.isMcq) _buildMcq(theme, q),
              if (q.isStructural) _buildStructural(theme, q),
              if (q.isEssay) _buildEssay(theme, q),
              if (_hasAnsweredCurrent) ...[
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  onPressed: _next,
                  child: Text(
                    _index + 1 < _questions.length
                        ? 'Next Question'
                        : 'Finish Daily Exam',
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMcq(ThemeData theme, DailyActivity q) {
    final options = q.options ?? const [];
    final answered = _selectedOption != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(q.question ?? '', style: theme.textTheme.titleLarge),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ...List.generate(options.length, (i) {
          final isCorrect = i == (q.correctIndex ?? 0);
          final isSelected = _selectedOption == i;
          Color bg = AppColors.surface;
          Color border = AppColors.border;
          if (answered) {
            if (isCorrect) {
              bg = AppColors.sageSoft;
              border = AppColors.sage;
            } else if (isSelected) {
              bg = AppColors.crimsonSoft;
              border = AppColors.crimson;
            }
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: answered ? null : () => _submitMcq(i),
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border),
                ),
                child: Text(options[i], style: theme.textTheme.bodyMedium),
              ),
            ),
          );
        }),
        if (answered && (q.explanation?.isNotEmpty ?? false)) ...[
          const SizedBox(height: AppSpacing.sm),
          Card(
            color: AppColors.surfaceSubtle,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(q.explanation!, style: theme.textTheme.bodyMedium),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStructural(ThemeData theme, DailyActivity q) {
    final res = _structuralResult;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(q.prompt ?? '', style: theme.textTheme.titleLarge),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _textController,
          minLines: 2,
          maxLines: 5,
          enabled: res == null,
          decoration: const InputDecoration(
            labelText: 'Your short written answer',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (res == null)
          FilledButton(
            onPressed: _submitStructural,
            child: const Text('Check Answer'),
          )
        else
          Card(
            color: res.passed ? AppColors.sageSoft : AppColors.crimsonSoft,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${res.scorePercentage.toStringAsFixed(0)}% · ${res.passed ? 'Passed' : 'Needs Review'}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: res.passed ? AppColors.sage : AppColors.crimson,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(res.feedback, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 8),
                  Text(
                    'Model answer: ${res.expectedAnswer}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEssay(ThemeData theme, DailyActivity q) {
    final res = _essayResult;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (q.reference?.isNotEmpty == true) ...[
                  Text(
                    q.reference!,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.crimson,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(q.prompt ?? '', style: theme.textTheme.titleMedium),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _textController,
          minLines: 4,
          maxLines: 8,
          enabled: res == null,
          decoration: const InputDecoration(
            labelText: 'Type the passage verbatim',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (res == null)
          FilledButton(
            onPressed: _submitEssay,
            child: const Text('Check Verbatim Accuracy'),
          )
        else
          DiffResultView(result: res),
      ],
    );
  }
}
