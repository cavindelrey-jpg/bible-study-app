import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/study_progress_bar.dart';

class ProgressScreen extends StatelessWidget {
  final AppState appState;

  const ProgressScreen({
    super.key,
    required this.appState,
  });

  String _chapterLabel(BibleStudy study) {
    if (study.isFrontMatter) return study.title;
    return 'Study ${study.number}: ${study.title}';
  }

  Future<void> _editDisplayName(BuildContext context) async {
    final controller = TextEditingController(text: appState.displayName);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Display Name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Display name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated != null && updated.length >= 2) {
      await appState.updateDisplayName(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final completionPct = appState.overallCompletionPercentage;
    final dateFmt = DateFormat('MMM d, HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Progress'),
        actions: [
          IconButton(
            tooltip: 'Edit display name',
            icon: const Icon(Icons.person_outline),
            onPressed: () => _editDisplayName(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Overall mastery card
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
                        appState.displayName.isNotEmpty
                            ? appState.displayName
                            : 'Student',
                        style: theme.textTheme.titleLarge,
                      ),
                      Text(
                        '${completionPct.toStringAsFixed(1)}%',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: AppColors.crimson,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  StudyProgressBar(progress: completionPct / 100.0, height: 8),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Overall mastery across ${appState.studies.length} chapters · ${appState.totalCompletedQuizzes} milestones completed',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.lg),
          Text('Per-Chapter Breakdown', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),

          ...appState.studies.map((study) {
            final p = appState.progressForStudy(study.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _chapterLabel(study),
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      StudyProgressBar(progress: p.overallCompletionRatio),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          Text(
                            'MCQ: ${p.mcqCompleted ? '${p.mcqBestScore}/${p.mcqMaxScore}' : '—'}',
                            style: theme.textTheme.bodySmall,
                          ),
                          Text(
                            'Structural: ${p.structuralCompleted ? '${p.structuralBestScore}/${p.structuralMaxScore}' : '—'}',
                            style: theme.textTheme.bodySmall,
                          ),
                          Text(
                            'Essay: ${p.essayCompleted ? '${p.essayBestScore}/${p.essayMaxScore}' : '—'}',
                            style: theme.textTheme.bodySmall,
                          ),
                          Text(
                            'Daily: ${p.dailyCompletedCount}/${p.dailyTotalCount}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),

          if (appState.recentAttempts.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text('Recent Attempts', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Card(
              child: Column(
                children: List.generate(
                  appState.recentAttempts.take(15).length,
                  (i) {
                    final a = appState.recentAttempts[i];
                    final study = appState.findStudyById(a.studyId);
                    final label = study != null
                        ? (study.isFrontMatter
                            ? study.title
                            : 'Study ${study.number}')
                        : a.studyId;
                    return Column(
                      children: [
                        ListTile(
                          title: Text(
                            '$label · ${a.category.label}',
                            style: theme.textTheme.titleSmall,
                          ),
                          subtitle: Text(
                            dateFmt.format(a.completedAt),
                            style: theme.textTheme.bodySmall,
                          ),
                          trailing: Text(
                            '${a.score}/${a.maxScore}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: a.accuracyPct >= 75
                                  ? AppColors.sage
                                  : AppColors.ink,
                            ),
                          ),
                        ),
                        if (i < appState.recentAttempts.take(15).length - 1)
                          const Divider(),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
