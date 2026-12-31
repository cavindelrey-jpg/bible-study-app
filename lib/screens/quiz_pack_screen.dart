import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/study_progress_bar.dart';
import 'mcq_quiz_screen.dart';
import 'structural_quiz_screen.dart';

class QuizPackScreen extends StatelessWidget {
  final AppState appState;
  final BibleStudy study;

  const QuizPackScreen({
    super.key,
    required this.appState,
    required this.study,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final progress = appState.progressForStudy(study.id);
        final studyAttempts = appState.recentAttempts
            .where((a) => a.studyId == study.id)
            .take(5)
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: Text('Study ${study.number} Quiz Pack'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(study.title, style: theme.textTheme.headlineSmall),
              if (study.scriptureReference.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(study.scriptureReference, style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: AppSpacing.md),

              // MCQ Quizzes card
              _QuizModeCard(
                icon: Icons.check_box_outlined,
                title: 'Multiple Choice Quizzes',
                subtitle:
                    '${study.mcqQuizzes.length} source-grounded questions with explanations',
                statusText: progress.mcqCompleted
                    ? 'Best: ${progress.mcqBestScore}/${progress.mcqMaxScore}'
                    : 'Not completed yet',
                completed: progress.mcqCompleted,
                progressRatio: progress.mcqMaxScore > 0
                    ? progress.mcqBestScore / progress.mcqMaxScore
                    : 0.0,
                buttonLabel:
                    progress.mcqCompleted ? 'Practice Again' : 'Start MCQ Quiz',
                onPressed: study.mcqQuizzes.isEmpty
                    ? null
                    : () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => McqQuizScreen(
                              appState: appState,
                              study: study,
                            ),
                          ),
                        );
                      },
              ),

              const SizedBox(height: AppSpacing.md),

              // Structural Memorisation card
              _QuizModeCard(
                icon: Icons.edit_note_outlined,
                title: 'Structural Memorisation',
                subtitle:
                    '${study.structuralQuizzes.length} verbatim passages with word-by-word diff checking',
                statusText: progress.structuralCompleted
                    ? 'Best: ${progress.structuralBestScore}/${progress.structuralMaxScore}'
                    : 'Not completed yet',
                completed: progress.structuralCompleted,
                progressRatio: progress.structuralMaxScore > 0
                    ? progress.structuralBestScore / progress.structuralMaxScore
                    : 0.0,
                buttonLabel: progress.structuralCompleted
                    ? 'Practice Again'
                    : 'Start Memorisation',
                onPressed: study.structuralQuizzes.isEmpty
                    ? null
                    : () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => StructuralQuizScreen(
                              appState: appState,
                              study: study,
                            ),
                          ),
                        );
                      },
              ),

              if (studyAttempts.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                Text('Recent Results', style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Card(
                  child: Column(
                    children: List.generate(studyAttempts.length, (i) {
                      final attempt = studyAttempts[i];
                      return Column(
                        children: [
                          ListTile(
                            title: Text(attempt.category.label),
                            subtitle: Text(
                              'Score: ${attempt.score}/${attempt.maxScore} (${attempt.accuracyPct.toStringAsFixed(0)}%)',
                            ),
                            trailing: Icon(
                              attempt.accuracyPct >= 75
                                  ? Icons.check_circle_outline
                                  : Icons.history,
                              color: attempt.accuracyPct >= 75
                                  ? AppColors.sage
                                  : AppColors.muted,
                            ),
                          ),
                          if (i < studyAttempts.length - 1) const Divider(),
                        ],
                      );
                    }),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _QuizModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String statusText;
  final bool completed;
  final double progressRatio;
  final String buttonLabel;
  final VoidCallback? onPressed;

  const _QuizModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.statusText,
    required this.completed,
    required this.progressRatio,
    required this.buttonLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.crimson),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
                Text(
                  statusText,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: completed ? AppColors.sage : AppColors.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(subtitle, style: theme.textTheme.bodySmall),
            const SizedBox(height: AppSpacing.sm),
            StudyProgressBar(progress: progressRatio),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onPressed,
                child: Text(buttonLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
