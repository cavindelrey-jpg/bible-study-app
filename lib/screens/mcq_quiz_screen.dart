import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/study_progress_bar.dart';

class McqQuizScreen extends StatefulWidget {
  final AppState appState;
  final BibleStudy study;

  const McqQuizScreen({
    super.key,
    required this.appState,
    required this.study,
  });

  @override
  State<McqQuizScreen> createState() => _McqQuizScreenState();
}

class _McqQuizScreenState extends State<McqQuizScreen> {
  int _index = 0;
  int? _selectedOption;
  int _correctCount = 0;
  bool _finished = false;
  late DateTime _startedAt;

  List<McqQuestion> get _questions => widget.study.mcqQuizzes;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
  }

  void _selectOption(int optionIndex) {
    if (_selectedOption != null) return;
    final question = _questions[_index];
    setState(() {
      _selectedOption = optionIndex;
      if (optionIndex == question.correctIndex) {
        _correctCount++;
      }
    });
  }

  Future<void> _next() async {
    if (_index + 1 < _questions.length) {
      setState(() {
        _index++;
        _selectedOption = null;
      });
    } else {
      final duration = DateTime.now().difference(_startedAt).inSeconds;
      await widget.appState.submitQuizAttempt(
        studyId: widget.study.id,
        category: QuizCategory.mcq,
        score: _correctCount,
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
      _selectedOption = null;
      _correctCount = 0;
      _finished = false;
      _startedAt = DateTime.now();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Multiple Choice')),
        body: const Center(child: Text('No MCQ questions available.')),
      );
    }

    if (_finished) {
      final pct = (_correctCount / _questions.length) * 100.0;
      return Scaffold(
        appBar: AppBar(title: Text('Study ${widget.study.number} · Results')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  pct >= 75 ? Icons.check_circle_outline : Icons.school_outlined,
                  size: 56,
                  color: pct >= 75 ? AppColors.sage : AppColors.crimson,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Quiz Completed',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '$_correctCount of ${_questions.length} correct (${pct.toStringAsFixed(0)}%)',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: AppColors.crimson,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                FilledButton(
                  onPressed: _restart,
                  child: const Text('Repeat Quiz'),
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
    final answered = _selectedOption != null;

    return Scaffold(
      appBar: AppBar(
        title: Text('MCQ · ${_index + 1} of ${_questions.length}'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            StudyProgressBar(progress: (_index + 1) / _questions.length),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  question.question,
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ...List.generate(question.options.length, (i) {
              final isSelected = _selectedOption == i;
              final isCorrect = i == question.correctIndex;

              Color borderColor = AppColors.border;
              Color bgColor = AppColors.surface;
              if (answered) {
                if (isCorrect) {
                  borderColor = AppColors.sage;
                  bgColor = AppColors.sageSoft;
                } else if (isSelected) {
                  borderColor = AppColors.crimson;
                  bgColor = AppColors.crimsonSoft;
                }
              }

              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: answered ? null : () => _selectOption(i),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 54),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: borderColor,
                        width: answered && (isCorrect || isSelected) ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          '${String.fromCharCode(65 + i)}.',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            question.options[i],
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        if (answered && isCorrect)
                          const Icon(Icons.check_circle, color: AppColors.sage),
                        if (answered && isSelected && !isCorrect)
                          const Icon(Icons.cancel, color: AppColors.crimson),
                      ],
                    ),
                  ),
                ),
              );
            }),
            if (answered) ...[
              const SizedBox(height: AppSpacing.md),
              Card(
                color: AppColors.surfaceSubtle,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedOption == question.correctIndex
                            ? 'Correct'
                            : 'Explanation',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: _selectedOption == question.correctIndex
                              ? AppColors.sage
                              : AppColors.crimson,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        question.explanation,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: _next,
                child: Text(
                  _index + 1 < _questions.length
                      ? 'Next Question'
                      : 'Finish Quiz',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
