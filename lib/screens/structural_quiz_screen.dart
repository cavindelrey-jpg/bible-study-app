import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/study_progress_bar.dart';

class StructuralQuizScreen extends StatefulWidget {
  final AppState appState;
  final BibleStudy study;

  const StructuralQuizScreen({
    super.key,
    required this.appState,
    required this.study,
  });

  @override
  State<StructuralQuizScreen> createState() => _StructuralQuizScreenState();
}

class _StructuralQuizScreenState extends State<StructuralQuizScreen> {
  final _answerController = TextEditingController();
  int _index = 0;
  int _passedCount = 0;
  bool _finished = false;
  StructuralEvaluationResult? _result;
  late DateTime _startedAt;

  List<StructuralQuestion> get _questions => widget.study.structuralQuizzes;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
  }

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  void _checkAnswer() {
    final question = _questions[_index];
    final res = widget.appState.evaluateStructuralAnswer(
      expectedAnswer: question.expectedAnswer,
      keyPoints: question.keyPoints,
      actualAnswer: _answerController.text,
    );
    setState(() {
      _result = res;
    });
  }

  void _retryCurrent() {
    setState(() {
      _result = null;
    });
  }

  Future<void> _next() async {
    if (_result?.passed == true) {
      _passedCount++;
    }
    if (_index + 1 < _questions.length) {
      setState(() {
        _index++;
        _result = null;
        _answerController.clear();
      });
    } else {
      final duration = DateTime.now().difference(_startedAt).inSeconds;
      await widget.appState.submitQuizAttempt(
        studyId: widget.study.id,
        category: QuizCategory.structural,
        score: _passedCount,
        maxScore: _questions.length,
        durationSeconds: duration,
      );
      if (mounted) {
        setState(() => _finished = true);
      }
    }
  }

  void _restart() {
    setState(() {
      _index = 0;
      _passedCount = 0;
      _finished = false;
      _result = null;
      _answerController.clear();
      _startedAt = DateTime.now();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Structural Quiz')),
        body: const Center(child: Text('No structural questions available.')),
      );
    }

    if (_finished) {
      final pct = (_passedCount / _questions.length) * 100.0;
      return Scaffold(
        appBar: AppBar(
          title: Text('${widget.study.title} · Structural'),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  pct >= 75 ? Icons.verified_outlined : Icons.short_text,
                  size: 56,
                  color: pct >= 75 ? AppColors.sage : AppColors.crimson,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Structural Quiz Complete',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '$_passedCount of ${_questions.length} answers passed (${pct.toStringAsFixed(0)}%)',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: AppColors.crimson,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                FilledButton(
                  onPressed: _restart,
                  child: const Text('Practice Again'),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Back to Quiz Pack'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final question = _questions[_index];
    final res = _result;

    return Scaffold(
      appBar: AppBar(
        title: Text('Structural · ${_index + 1} of ${_questions.length}'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StudyProgressBar(progress: (_index + 1) / _questions.length),
              const SizedBox(height: AppSpacing.md),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Text(
                    question.prompt,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _answerController,
                minLines: 2,
                maxLines: 5,
                enabled: res == null,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Your short written answer',
                  hintText: 'Answer in your own words…',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (res == null)
                FilledButton(
                  onPressed: _checkAnswer,
                  child: const Text('Check Answer'),
                )
              else ...[
                _StructuralFeedbackCard(
                  result: res,
                  explanation: question.explanation,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _retryCurrent,
                        child: const Text('Try Again'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: FilledButton(
                        onPressed: _next,
                        child: Text(
                          _index + 1 < _questions.length
                              ? 'Next Question'
                              : 'Finish Quiz',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StructuralFeedbackCard extends StatelessWidget {
  final StructuralEvaluationResult result;
  final String explanation;

  const _StructuralFeedbackCard({
    required this.result,
    required this.explanation,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = result.passed ? AppColors.sage : AppColors.crimson;
    final statusBg = result.passed ? AppColors.sageSoft : AppColors.crimsonSoft;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: statusBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: statusColor.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Icon(
                result.passed ? Icons.check_circle_outline : Icons.info_outline,
                color: statusColor,
                size: 26,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${result.scorePercentage.toStringAsFixed(0)}% Match · ${result.passed ? 'Passed' : 'Needs Review'}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      result.feedback,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (result.matchedKeyPoints.isNotEmpty ||
            result.missedKeyPoints.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...result.matchedKeyPoints.map(
                (kp) => Chip(
                  backgroundColor: AppColors.sageSoft,
                  label: Text(
                    '✓ $kp',
                    style: const TextStyle(
                      color: AppColors.sage,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              ...result.missedKeyPoints.map(
                (kp) => Chip(
                  backgroundColor: AppColors.amberSoft,
                  label: Text(
                    '• $kp',
                    style: const TextStyle(
                      color: AppColors.amber,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        Card(
          color: AppColors.surfaceSubtle,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Model Answer',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  result.expectedAnswer,
                  style: theme.textTheme.bodyMedium,
                ),
                if (explanation.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Explanation',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(explanation, style: theme.textTheme.bodySmall),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
