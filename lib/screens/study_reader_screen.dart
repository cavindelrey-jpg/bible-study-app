import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'quiz_pack_screen.dart';

class StudyReaderScreen extends StatelessWidget {
  final AppState appState;
  final BibleStudy study;

  const StudyReaderScreen({
    super.key,
    required this.appState,
    required this.study,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('Bible Study ${study.number}'),
        actions: [
          TextButton(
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
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            // Title & metadata block
            Text(
              study.title,
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (study.scriptureReference.isNotEmpty)
                  Chip(label: Text(study.scriptureReference)),
                if (study.psalm.isNotEmpty)
                  Chip(label: Text('Psalm: ${study.psalm}')),
                if (study.hymn.isNotEmpty)
                  Chip(label: Text('Hymn: ${study.hymn}')),
              ],
            ),

            if (study.objectives.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Card(
                color: AppColors.surfaceSubtle,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Study Objectives',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      ...study.objectives.map(
                        (obj) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('•  '),
                              Expanded(
                                child: Text(obj, style: theme.textTheme.bodyMedium),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: AppSpacing.md),

            // Full original study text
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: SelectableText(
                  study.fullText,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            ),

            if (study.discussionQuestions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Discussion Questions',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ...List.generate(study.discussionQuestions.length, (i) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            '${i + 1}. ${study.discussionQuestions[i]}',
                            style: theme.textTheme.bodyMedium,
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: AppSpacing.lg),

            FilledButton.icon(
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
              icon: const Icon(Icons.quiz_outlined),
              label: const Text('Open Study Quiz Pack'),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}
