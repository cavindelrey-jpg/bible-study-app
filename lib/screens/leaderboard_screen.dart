import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class LeaderboardScreen extends StatefulWidget {
  final AppState appState;

  const LeaderboardScreen({
    super.key,
    required this.appState,
  });

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  String? _selectedStudyId;
  QuizCategory? _selectedCategory;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    if (!widget.appState.isBackendConfigured || !widget.appState.isOnline) {
      return;
    }
    setState(() => _loading = true);
    try {
      await widget.appState.refreshLeaderboard(
        studyId: _selectedStudyId,
        category: _selectedCategory,
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _chapterShortLabel(BibleStudy s) {
    if (s.isFrontMatter) return s.title;
    return 'Study ${s.number}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final configured = widget.appState.isBackendConfigured;
    final online = widget.appState.isOnline;
    final entries = widget.appState.leaderboard;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leaderboard'),
        actions: [
          if (configured && online)
            IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh),
              onPressed: _loading ? null : _refresh,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String?>(
                  initialValue: _selectedStudyId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Chapter'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text(
                        'All Chapters',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ...widget.appState.studies.map(
                      (s) => DropdownMenuItem<String?>(
                        value: s.id,
                        child: Text(
                          _chapterShortLabel(s),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    setState(() => _selectedStudyId = v);
                    _refresh();
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: DropdownButtonFormField<QuizCategory?>(
                  initialValue: _selectedCategory,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    const DropdownMenuItem<QuizCategory?>(
                      value: null,
                      child: Text('All', overflow: TextOverflow.ellipsis),
                    ),
                    ...QuizCategory.values.map(
                      (c) => DropdownMenuItem<QuizCategory?>(
                        value: c,
                        child: Text(c.label, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    setState(() => _selectedCategory = v);
                    _refresh();
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),

          if (!configured || !online)
            Card(
              color: AppColors.surfaceSubtle,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    Icon(
                      configured
                          ? Icons.wifi_off_outlined
                          : Icons.cloud_outlined,
                      size: 40,
                      color: AppColors.muted,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      configured
                          ? 'Leaderboard Unavailable Offline'
                          : 'Online Leaderboard Not Configured',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'All Bible studies, MCQ, Structural, Essay, and Daily Exams remain fully available offline on your device.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            )
          else if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (entries.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  'No leaderboard entries yet for this filter.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: List.generate(entries.length, (i) {
                  final e = entries[i];
                  return Column(
                    children: [
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: e.rank <= 3
                              ? AppColors.crimsonSoft
                              : AppColors.surfaceSubtle,
                          child: Text(
                            '#${e.rank}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: e.rank <= 3
                                  ? AppColors.crimson
                                  : AppColors.ink,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        title: Text(e.displayName),
                        subtitle: Text(
                          '${e.studyTitle} · ${e.quizCategory.label}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Text(
                          '${e.score}/${e.maxScore} (${e.accuracyPct.toStringAsFixed(0)}%)',
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                      if (i < entries.length - 1) const Divider(),
                    ],
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}
