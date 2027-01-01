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

  String _appBarTitle() {
    if (study.isFrontMatter) return study.title;
    return 'Bible Study ${study.number}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasPassage = study.scriptureReference.trim().isNotEmpty;
    final hasPsalm = (study.psalm ?? '').trim().isNotEmpty;
    final hasHymn = (study.hymn ?? '').trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(_appBarTitle()),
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
            // Title
            Text(
              study.title,
              style: theme.textTheme.headlineMedium,
            ),

            // Bible Passage, Psalm, and Church Hymn Book (CHB) header block
            if (hasPassage || hasPsalm || hasHymn) ...[
              const SizedBox(height: AppSpacing.sm),
              Card(
                color: AppColors.surfaceSubtle,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (hasPassage)
                        _HeaderMetaRow(
                          label: 'Bible Passage',
                          value: study.scriptureReference.trim(),
                        ),
                      if (hasPsalm) ...[
                        if (hasPassage) const SizedBox(height: 6),
                        _HeaderMetaRow(
                          label: 'Psalm',
                          value: study.psalm!.trim(),
                        ),
                      ],
                      if (hasHymn) ...[
                        if (hasPassage || hasPsalm) const SizedBox(height: 6),
                        _HeaderMetaRow(
                          label: 'Church Hymn Book (CHB)',
                          value: study.hymn!.trim(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],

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
                                child: Text(
                                  obj,
                                  style: theme.textTheme.bodyMedium,
                                ),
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

            // Clean editorial sections (fallback to fullText if sections is empty)
            if (study.sections.isNotEmpty)
              ...study.sections.map(
                (section) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (section.heading.trim().isNotEmpty) ...[
                            Text(
                              section.heading.trim(),
                              style: theme.textTheme.titleLarge,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                          ...List.generate(section.paragraphs.length, (i) {
                            return Padding(
                              padding: EdgeInsets.only(
                                bottom: i < section.paragraphs.length - 1
                                    ? AppSpacing.sm
                                    : 0,
                              ),
                              child: SelectableText(
                                section.paragraphs[i],
                                style: theme.textTheme.bodyLarge,
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            else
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
              const SizedBox(height: AppSpacing.xs),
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
              label: const Text('Open Chapter Quiz Pack'),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}

class _HeaderMetaRow extends StatelessWidget {
  final String label;
  final String value;

  const _HeaderMetaRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ',
          style: theme.textTheme.titleSmall?.copyWith(
            color: AppColors.crimson,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
