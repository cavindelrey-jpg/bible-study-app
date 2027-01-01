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
    final scriptureHymn = appState.scriptureHymnForStudy(study.id);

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

            // Expandable Bible Passage, Psalm, and Church Hymn Book (CHB) cards
            if (hasPassage || hasPsalm || hasHymn) ...[
              const SizedBox(height: AppSpacing.sm),
              Card(
                color: AppColors.surfaceSubtle,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    if (hasPassage)
                      _ExpandableReadingTile(
                        icon: Icons.menu_book_outlined,
                        label: 'Bible Passage',
                        reference: study.scriptureReference.trim(),
                        subtitleNote: scriptureHymn?.bibleIsExcerpt == true
                            ? 'Key verses excerpt (KJV)'
                            : null,
                        bodyText: scriptureHymn?.bibleText,
                      ),
                    if (hasPsalm) ...[
                      if (hasPassage) const Divider(height: 1),
                      _ExpandableReadingTile(
                        icon: Icons.auto_stories_outlined,
                        label: 'Psalm',
                        reference: study.psalm!.trim(),
                        bodyText: scriptureHymn?.psalmText,
                      ),
                    ],
                    if (hasHymn) ...[
                      if (hasPassage || hasPsalm) const Divider(height: 1),
                      _ExpandableReadingTile(
                        icon: Icons.music_note_outlined,
                        label: 'Church Hymn Book (CHB)',
                        reference: study.hymn!.trim(),
                        subtitleNote: scriptureHymn?.hymnTitle,
                        bodyText: scriptureHymn?.hymnLyrics,
                      ),
                    ],
                  ],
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

class _ExpandableReadingTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String reference;
  final String? subtitleNote;
  final String? bodyText;

  const _ExpandableReadingTile({
    required this.icon,
    required this.label,
    required this.reference,
    this.subtitleNote,
    this.bodyText,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasBody = bodyText != null && bodyText!.trim().isNotEmpty;

    if (!hasBody) {
      return ListTile(
        leading: Icon(icon, color: AppColors.crimson, size: 20),
        title: Text(
          '$label: $reference',
          style: theme.textTheme.titleSmall,
        ),
        subtitle: subtitleNote != null ? Text(subtitleNote!) : null,
      );
    }

    return ExpansionTile(
      leading: Icon(icon, color: AppColors.crimson, size: 20),
      title: Text(
        '$label: $reference',
        style: theme.textTheme.titleSmall,
      ),
      subtitle: Text(
        subtitleNote?.isNotEmpty == true
            ? '$subtitleNote · Tap to read'
            : 'Tap to read offline',
        style: theme.textTheme.bodySmall,
      ),
      childrenPadding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: SelectableText(
            bodyText!.trim(),
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
          ),
        ),
      ],
    );
  }
}
