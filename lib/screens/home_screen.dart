import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/logo_badge.dart';
import '../widgets/study_progress_bar.dart';
import '../widgets/sync_status_banner.dart';
import 'quiz_pack_screen.dart';
import 'study_reader_screen.dart';

class HomeScreen extends StatelessWidget {
  final AppState appState;
  final ValueChanged<int> onNavigateTab;

  const HomeScreen({
    super.key,
    required this.appState,
    required this.onNavigateTab,
  });

  BibleStudy? _recommendedStudy() {
    final studies = appState.studies;
    if (studies.isEmpty) return null;

    // Prefer the most recently attempted study if available.
    if (appState.recentAttempts.isNotEmpty) {
      final latestId = appState.recentAttempts.first.studyId;
      final found = appState.findStudyById(latestId);
      if (found != null) return found;
    }

    // Otherwise, first incomplete study.
    for (final study in studies) {
      if (appState.progressForStudy(study.id).overallCompletionRatio < 1.0) {
        return study;
      }
    }
    return studies.first;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final recommended = _recommendedStudy();
    final completionPct = appState.overallCompletionPercentage;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            // Calm personal greeting header
            Row(
              children: [
                const LogoBadge(size: 48),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome back, ${appState.displayName.isNotEmpty ? appState.displayName : 'Student'}',
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        appState.metadata?.theme.isNotEmpty == true
                            ? appState.metadata!.theme
                            : 'The Book of Joshua',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.md),

            // Restrained sync status banner (auto-hides when online & synced)
            SyncStatusBanner(appState: appState, compact: true),

            const SizedBox(height: AppSpacing.md),

            // Concise overall progress card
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
                          'Study Progress',
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          '${completionPct.toStringAsFixed(0)}%',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppColors.crimson,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    StudyProgressBar(progress: completionPct / 100.0),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${appState.studies.length} studies available · ${appState.totalCompletedQuizzes} quiz milestones completed',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // Continue Studying card
            if (recommended != null) ...[
              Text(
                'Continue Studying',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bible Study ${recommended.number}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.crimson,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        recommended.title,
                        style: theme.textTheme.titleLarge,
                      ),
                      if (recommended.scriptureReference.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          recommended.scriptureReference,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => StudyReaderScreen(
                                      appState: appState,
                                      study: recommended,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.menu_book_outlined, size: 18),
                              label: const Text('Read Study'),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => QuizPackScreen(
                                      appState: appState,
                                      study: recommended,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.quiz_outlined, size: 18),
                              label: const Text('Quiz Pack'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],

            // Direct shortcuts
            Text(
              'Quick Access',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            _ShortcutTile(
              icon: Icons.menu_book_outlined,
              title: 'Bible Studies',
              subtitle:
                  'Read all ${appState.studies.length} studies and book introduction',
              onTap: () => onNavigateTab(1),
            ),
            const SizedBox(height: AppSpacing.xs),
            if (recommended != null) ...[
              _ShortcutTile(
                icon: Icons.fact_check_outlined,
                title: 'Quiz Packs',
                subtitle: 'MCQ & verbatim memorisation for each study',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => QuizPackScreen(
                        appState: appState,
                        study: recommended,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            _ShortcutTile(
              icon: Icons.today_outlined,
              title: 'Daily Quiz',
              subtitle: 'Up to 3 daily activities unlocked per day',
              onTap: () => onNavigateTab(2),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ShortcutTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 14,
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.crimson, size: 22),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(subtitle, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
