import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/diff_result_view.dart';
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
  TextComparisonResult? _result;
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
    final res = widget.appState.evaluateMemorisation(
      expectedText: question.expectedText,
      actualText: _answerController.text,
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
        appBar: AppBar(title: const Text('Verbatim Memorisation')),
        body: const Center(child: Text('No memorisation passages available.')),
      );
    }

    if (_finished) {
      final pct = (_passedCount / _questions.length) * 100.0;
      return Scaffold(
        appBar: AppBar(
          title: Text('Study ${widget.study.number} · Memorisation'),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  pct >= 75 ? Icons.verified_outlined : Icons.edit_note,
                  size: 56,
                  color: pct >= 75 ? AppColors.sage : AppColors.crimson,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Memorisation Session Complete',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '$_passedCount of ${_questions.length} passages passed (${pct.toStringAsFixed(0)}%)',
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

    return Scaffold(
      appBar: AppBar(
        title: Text('Memorisation · ${_index + 1} of ${_questions.length}'),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (question.context.isNotEmpty) ...[
                        Text(
                          question.context,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: AppColors.crimson,
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      Text(
                        question.prompt,
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _answerController,
                minLines: 4,
                maxLines: 8,
                enabled: _result == null,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Type the passage verbatim',
                  hintText: 'Write the exact wording from the study…',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (_result == null)
                FilledButton(
                  onPressed: _checkAnswer,
                  child: const Text('Check Verbatim Accuracy'),
                )
              else ...[
                DiffResultView(result: _result!),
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
                              ? 'Next Passage'
                              : 'Finish Session',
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
