import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/study_progress_bar.dart';
import 'quiz_pack_screen.dart';
import 'study_reader_screen.dart';

class StudiesScreen extends StatelessWidget {
  final AppState appState;

  const StudiesScreen({
    super.key,
    required this.appState,
  });

  String _chapterLabel(BibleStudy study) {
    if (study.isFrontMatter) return 'Chapter · Front Matter';
    return 'Bible Study ${study.number}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studies = appState.studies;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bible Studies'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (studies.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Text(
                appState.contentError ?? 'No Bible studies loaded.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.muted,
                ),
              ),
            )
          else
            ...studies.map((study) {
              final progress = appState.progressForStudy(study.id);
              final ratio = progress.overallCompletionRatio;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _chapterLabel(study),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: AppColors.crimson,
                              ),
                            ),
                            Text(
                              '${(ratio * 100).round()}%',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: ratio >= 0.999
                                    ? AppColors.sage
                                    : AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          study.title,
                          style: theme.textTheme.titleMedium,
                        ),
                        if (study.scriptureReference.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            study.scriptureReference,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        StudyProgressBar(progress: ratio),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => StudyReaderScreen(
                                        appState: appState,
                                        study: study,
                                      ),
                                    ),
                                  );
                                },
                                child: const Text('Read Study'),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: FilledButton(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => QuizPackScreen(
                                        appState: appState,
                                        study: study,
                                      ),
                                    ),
                                  );
                                },
                                child: const Text('Quiz Pack'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
