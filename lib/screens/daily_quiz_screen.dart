import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/diff_result_view.dart';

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studies = widget.appState.studies;
    if (studies.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Daily Quiz')),
        body: const Center(child: Text('No studies available.')),
      );
    }

    final activeStudy = (_selectedStudyId != null
            ? widget.appState.findStudyById(_selectedStudyId!)
            : null) ??
        studies.first;
    final unlockState = widget.appState.dailyUnlockForStudy(activeStudy.id);

    return Scaffold(
      appBar: AppBar(title: const Text('Daily Quiz')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Study selector
          DropdownButtonFormField<String>(
            initialValue: activeStudy.id,
            decoration: const InputDecoration(
              labelText: 'Select Bible Study',
            ),
            items: studies
                .map(
                  (s) => DropdownMenuItem<String>(
                    value: s.id,
                    child: Text(
                      'Study ${s.number}: ${s.title}',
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

          // Daily limit status card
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
                          ? 'You can complete up to ${unlockState.maxPerDay} new daily activities per day. Completed activities remain open to revisit anytime.'
                          : 'You have reached today’s limit of ${unlockState.maxPerDay} new daily activities. You can still revisit completed activities.',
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

          ...activeStudy.dailyQuizzes.map((activity) {
            final unlocked = unlockState?.isUnlocked(activity.id) ?? true;
            final completed = unlockState?.isCompleted(activity.id) ?? false;

            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 6,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: completed
                        ? AppColors.sageSoft
                        : unlocked
                            ? AppColors.crimsonSoft
                            : AppColors.surfaceSubtle,
                    child: Icon(
                      completed
                          ? Icons.check
                          : unlocked
                              ? (activity.isMcq
                                  ? Icons.quiz_outlined
                                  : Icons.edit_note_outlined)
                              : Icons.lock_outline,
                      size: 20,
                      color: completed
                          ? AppColors.sage
                          : unlocked
                              ? AppColors.crimson
                              : AppColors.muted,
                    ),
                  ),
                  title: Text(
                    'Day ${activity.day} · ${activity.isMcq ? 'Multiple Choice' : 'Verbatim Recall'}',
                    style: theme.textTheme.titleSmall,
                  ),
                  subtitle: Text(
                    completed
                        ? 'Completed · Tap to revisit'
                        : unlocked
                            ? 'Available today'
                            : 'Unlocks after previous daily activities',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: unlocked
                      ? () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => _DailyActivityRunnerScreen(
                                appState: widget.appState,
                                study: activeStudy,
                                activity: activity,
                                alreadyCompleted: completed,
                              ),
                            ),
                          );
                        }
                      : null,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _DailyActivityRunnerScreen extends StatefulWidget {
  final AppState appState;
  final BibleStudy study;
  final DailyActivity activity;
  final bool alreadyCompleted;

  const _DailyActivityRunnerScreen({
    required this.appState,
    required this.study,
    required this.activity,
    required this.alreadyCompleted,
  });

  @override
  State<_DailyActivityRunnerScreen> createState() =>
      _DailyActivityRunnerScreenState();
}

class _DailyActivityRunnerScreenState
    extends State<_DailyActivityRunnerScreen> {
  int? _selectedOption;
  final _textController = TextEditingController();
  TextComparisonResult? _diffResult;
  bool _saved = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _submitMcq(int index) async {
    if (_selectedOption != null) return;
    final correct = index == (widget.activity.correctIndex ?? 0);
    setState(() => _selectedOption = index);

    if (!widget.alreadyCompleted) {
      final ok = await widget.appState.completeDailyActivity(
        study: widget.study,
        activity: widget.activity,
        score: correct ? 1 : 0,
        maxScore: 1,
      );
      if (mounted) setState(() => _saved = ok);
    }
  }

  Future<void> _submitStructural() async {
    final expected = widget.activity.expectedText ?? '';
    final res = widget.appState.evaluateMemorisation(
      expectedText: expected,
      actualText: _textController.text,
    );
    setState(() => _diffResult = res);

    if (!widget.alreadyCompleted && !_saved) {
      final ok = await widget.appState.completeDailyActivity(
        study: widget.study,
        activity: widget.activity,
        score: res.passed ? 1 : 0,
        maxScore: 1,
      );
      if (mounted) setState(() => _saved = ok);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activity = widget.activity;

    return Scaffold(
      appBar: AppBar(
        title: Text('Study ${widget.study.number} · Day ${activity.day}'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: activity.isMcq
              ? _buildMcqBody(theme, activity)
              : _buildStructuralBody(theme, activity),
        ),
      ),
    );
  }

  Widget _buildMcqBody(ThemeData theme, DailyActivity activity) {
    final options = activity.options ?? const [];
    final answered = _selectedOption != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(
              activity.question ?? '',
              style: theme.textTheme.titleLarge,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ...List.generate(options.length, (i) {
          final isCorrect = i == (activity.correctIndex ?? 0);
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
        if (answered && (activity.explanation?.isNotEmpty ?? false)) ...[
          const SizedBox(height: AppSpacing.md),
          Card(
            color: AppColors.surfaceSubtle,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                activity.explanation!,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ),
        ],
        if (answered) ...[
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
      ],
    );
  }

  Widget _buildStructuralBody(ThemeData theme, DailyActivity activity) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (activity.context?.isNotEmpty == true) ...[
                  Text(
                    activity.context!,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.crimson,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  activity.prompt ?? '',
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _textController,
          minLines: 4,
          maxLines: 8,
          enabled: _diffResult == null,
          decoration: const InputDecoration(
            labelText: 'Type the passage verbatim',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (_diffResult == null)
          FilledButton(
            onPressed: _submitStructural,
            child: const Text('Check Verbatim Accuracy'),
          )
        else ...[
          DiffResultView(result: _diffResult!),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => _diffResult = null),
                  child: const Text('Try Again'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
