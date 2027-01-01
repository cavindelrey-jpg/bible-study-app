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
  LeaderboardScope _scope = LeaderboardScope.general;
  String? _selectedStudyId;
  QuizCategory? _selectedCategory;
  MemberFamily? _selectedFamily;
  MemberRole? _selectedRole;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _selectedFamily = widget.appState.family;
    _selectedRole = widget.appState.memberRole;
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      await widget.appState.refreshLeaderboard(
        scope: _scope,
        studyId: _scope == LeaderboardScope.study ? _selectedStudyId : null,
        category: _selectedCategory,
        family: _scope == LeaderboardScope.family ? _selectedFamily : null,
        role: _scope == LeaderboardScope.role ? _selectedRole : null,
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
          // 4-scope selector
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: LeaderboardScope.values.map((scope) {
              return ChoiceChip(
                label: Text(scope.label),
                selected: _scope == scope,
                onSelected: (_) {
                  setState(() => _scope = scope);
                  _refresh();
                },
              );
            }).toList(),
          ),

          const SizedBox(height: AppSpacing.sm),

          // Context-specific filter row
          Row(
            children: [
              if (_scope == LeaderboardScope.study) ...[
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
              ],
              if (_scope == LeaderboardScope.family) ...[
                Expanded(
                  child: DropdownButtonFormField<MemberFamily?>(
                    initialValue: _selectedFamily,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Family'),
                    items: [
                      const DropdownMenuItem<MemberFamily?>(
                        value: null,
                        child: Text('All Families'),
                      ),
                      ...MemberFamily.values.map(
                        (f) => DropdownMenuItem<MemberFamily?>(
                          value: f,
                          child: Text(f.label),
                        ),
                      ),
                    ],
                    onChanged: (v) {
                      setState(() => _selectedFamily = v);
                      _refresh();
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              if (_scope == LeaderboardScope.role) ...[
                Expanded(
                  child: DropdownButtonFormField<MemberRole?>(
                    initialValue: _selectedRole,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Brother / Sister'),
                    items: [
                      const DropdownMenuItem<MemberRole?>(
                        value: null,
                        child: Text('All'),
                      ),
                      ...MemberRole.values.map(
                        (r) => DropdownMenuItem<MemberRole?>(
                          value: r,
                          child: Text(r.label),
                        ),
                      ),
                    ],
                    onChanged: (v) {
                      setState(() => _selectedRole = v);
                      _refresh();
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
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
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Card(
                color: AppColors.surfaceSubtle,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    children: [
                      Icon(
                        configured
                            ? Icons.wifi_off_outlined
                            : Icons.offline_pin_outlined,
                        size: 18,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          configured
                              ? 'Offline — showing your local standing. Global rankings sync when online.'
                              : 'Offline mode — showing your local standing.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (entries.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  'No leaderboard entries yet for this filter. Complete a quiz to record your score!',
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
                  final badges = [
                    if (e.family != null) e.family!.label,
                    if (e.memberRole != null) e.memberRole!.label,
                  ].join(' · ');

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
                          [
                            if (badges.isNotEmpty) badges,
                            '${e.studyTitle} · ${e.quizCategory.label}',
                          ].join(' · '),
                          maxLines: 2,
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
