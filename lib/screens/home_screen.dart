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

  BibleStudy? _focusStudy() {
    if (appState.primaryStudy != null) return appState.primaryStudy;
    if (appState.studies.isNotEmpty) return appState.studies.first;
    return null;
  }

  String _chapterLabel(BibleStudy study) {
    if (study.isFrontMatter) return 'Front Matter';
    return 'Bible Study ${study.number}';
  }

  Future<void> _openAccountSheet(BuildContext context) async {
    final nameController = TextEditingController(text: appState.displayName);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        return Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            top: AppSpacing.lg,
            bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + AppSpacing.lg,
          ),
          child: SingleChildScrollView(
            child: ListenableBuilder(
              listenable: appState,
              builder: (ctx, _) {
                final primary = appState.primaryStudy;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: AppColors.crimsonSoft,
                          child: Icon(
                            Icons.person_outline,
                            color: AppColors.crimson,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Account', style: theme.textTheme.titleLarge),
                              Text(
                                appState.syncStatus.label,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Locked registration details summary
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _AccountInfoRow(
                            label: 'Voucher Code',
                            value: appState.voucherCode ?? '—',
                            locked: true,
                          ),
                          const SizedBox(height: 6),
                          _AccountInfoRow(
                            label: 'Primary Study',
                            value: primary != null ? primary.title : '—',
                            locked: true,
                          ),
                          const SizedBox(height: 6),
                          _AccountInfoRow(
                            label: 'Family',
                            value: appState.family?.label ?? '—',
                          ),
                          const SizedBox(height: 6),
                          _AccountInfoRow(
                            label: 'Role',
                            value: appState.memberRole?.label ?? '—',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Display name',
                        hintText: 'Enter your name',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    FilledButton(
                      onPressed: () async {
                        final trimmed = nameController.text.trim();
                        if (trimmed.length >= 2) {
                          await appState.updateDisplayName(trimmed);
                          if (sheetCtx.mounted) {
                            Navigator.of(sheetCtx).pop();
                          }
                        }
                      },
                      child: const Text('Save Display Name'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Divider(),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Online Sync Status',
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                appState.isBackendConfigured
                                    ? (appState.isOnline
                                        ? 'Online · ${appState.pendingSyncCount} pending'
                                        : 'Offline · ${appState.pendingSyncCount} queued locally')
                                    : 'Local offline mode · All studies & quizzes ready',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        if (appState.isBackendConfigured && appState.isOnline)
                          OutlinedButton(
                            onPressed: () => appState.syncNow(),
                            child: const Text('Sync Now'),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        onNavigateTab(4);
                      },
                      icon: const Icon(Icons.emoji_events_outlined, size: 18),
                      label: const Text('Compare on Leaderboard'),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
    nameController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final focusStudy = _focusStudy();
    final completionPct = appState.overallCompletionPercentage;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            // Calm personal greeting header with Account button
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
                        [
                          if (appState.family != null)
                            '${appState.family!.label} Family',
                          if (appState.memberRole != null)
                            appState.memberRole!.label,
                          if (appState.family == null &&
                              appState.memberRole == null)
                            appState.metadata?.theme.isNotEmpty == true
                                ? appState.metadata!.theme
                                : 'The Book of Joshua',
                        ].join(' · '),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Account',
                  onPressed: () => _openAccountSheet(context),
                  icon: const CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.surfaceSubtle,
                    child: Icon(
                      Icons.person_outline,
                      size: 20,
                      color: AppColors.crimson,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.md),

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
                      '${appState.studies.length} chapters available · ${appState.totalCompletedQuizzes} quiz milestones completed',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // Continue Studying card focused on primaryStudy
            if (focusStudy != null) ...[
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
                        _chapterLabel(focusStudy),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.crimson,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        focusStudy.title,
                        style: theme.textTheme.titleLarge,
                      ),
                      if (focusStudy.scriptureReference.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          focusStudy.scriptureReference,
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
                                      study: focusStudy,
                                    ),
                                  ),
                                );
                              },
                              icon:
                                  const Icon(Icons.menu_book_outlined, size: 18),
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
                                      study: focusStudy,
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
                  'Read all ${appState.studies.length} chapters & exam papers',
              onTap: () => onNavigateTab(1),
            ),
            const SizedBox(height: AppSpacing.xs),
            if (focusStudy != null) ...[
              _ShortcutTile(
                icon: Icons.fact_check_outlined,
                title: 'Quiz Packs',
                subtitle: 'MCQ, Structural, and Essay recall for each chapter',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => QuizPackScreen(
                        appState: appState,
                        study: focusStudy,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            _ShortcutTile(
              icon: Icons.today_outlined,
              title: 'Daily Exam',
              subtitle: '15-question mixed daily test per chapter',
              onTap: () => onNavigateTab(2),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool locked;

  const _AccountInfoRow({
    required this.label,
    required this.value,
    this.locked = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(
          '$label: ',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (locked)
          const Icon(Icons.lock_outline, size: 14, color: AppColors.muted),
      ],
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
