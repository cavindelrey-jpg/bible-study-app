import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/voucher_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/logo_badge.dart';

class OnboardingScreen extends StatefulWidget {
  final AppState appState;

  const OnboardingScreen({
    super.key,
    required this.appState,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _voucherController = TextEditingController();
  final _nameController = TextEditingController();

  String? _selectedStudyId;
  MemberFamily _selectedFamily = MemberFamily.faith;
  MemberRole _selectedRole = MemberRole.brother;
  String? _submitError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.appState.studies.isNotEmpty) {
      _selectedStudyId = widget.appState.studies.first.id;
    }
  }

  @override
  void dispose() {
    _voucherController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  String _chapterLabel(BibleStudy s) {
    if (s.isFrontMatter) return s.title;
    return 'Study ${s.number}: ${s.title}';
  }

  Future<void> _submit() async {
    setState(() => _submitError = null);
    if (!_formKey.currentState!.validate() || _submitting) return;

    final studyId = _selectedStudyId ??
        (widget.appState.studies.isNotEmpty
            ? widget.appState.studies.first.id
            : 'study-1');

    setState(() => _submitting = true);
    try {
      final ok = await widget.appState.completeOnboarding(
        name: _nameController.text.trim(),
        voucherCode: _voucherController.text.trim(),
        primaryStudyId: studyId,
        family: _selectedFamily,
        memberRole: _selectedRole,
      );
      if (!ok && mounted) {
        setState(() {
          _submitError =
              'Invalid CYB voucher code. Please check your 9-character code and try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metadata = widget.appState.metadata;
    final studies = widget.appState.studies;
    final effectiveStudyId = _selectedStudyId ??
        (studies.isNotEmpty ? studies.first.id : null);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.lg,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: LogoBadge(size: 84)),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      metadata?.bookTitle.isNotEmpty == true
                          ? metadata!.bookTitle
                          : 'Youth Splash — The Book of Joshua',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      metadata?.theme.isNotEmpty == true
                          ? '${metadata!.theme} · ${metadata.themeScripture}'
                          : 'Bible Study & Exam Companion',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Member Registration',
                              style: theme.textTheme.titleLarge,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Enter your CYB voucher code and details to unlock your studies offline.',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: AppSpacing.md),

                            // Voucher Code
                            TextFormField(
                              controller: _voucherController,
                              textCapitalization: TextCapitalization.characters,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'CYB Voucher Code',
                                hintText: 'e.g. CYB117390',
                                prefixIcon: Icon(Icons.confirmation_num_outlined),
                              ),
                              validator: (value) {
                                final raw = value?.trim() ?? '';
                                if (raw.isEmpty) {
                                  return 'Please enter your CYB voucher code.';
                                }
                                if (!VoucherService.isValid(raw)) {
                                  return 'Invalid CYB voucher code (format: CYB + 6 digits).';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AppSpacing.md),

                            // Display Name
                            TextFormField(
                              controller: _nameController,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.name],
                              decoration: const InputDecoration(
                                labelText: 'Full Name / Display Name',
                                hintText: 'e.g. Samuel Mensah',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                              validator: (value) {
                                final trimmed = value?.trim() ?? '';
                                if (trimmed.length < 2) {
                                  return 'Please enter at least 2 characters.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AppSpacing.md),

                            // Primary Bible Study
                            if (studies.isNotEmpty) ...[
                              DropdownButtonFormField<String>(
                                initialValue: effectiveStudyId,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Primary Bible Study',
                                  helperText:
                                      'Locks your main study for Home & Daily Challenges',
                                ),
                                items: studies
                                    .map(
                                      (s) => DropdownMenuItem<String>(
                                        value: s.id,
                                        child: Text(
                                          _chapterLabel(s),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _selectedStudyId = v);
                                  }
                                },
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ],

                            // Family chips
                            Text('Family', style: theme.textTheme.titleSmall),
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: MemberFamily.values.map((fam) {
                                final selected = _selectedFamily == fam;
                                return ChoiceChip(
                                  label: Text(fam.label),
                                  selected: selected,
                                  onSelected: (_) {
                                    setState(() => _selectedFamily = fam);
                                  },
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: AppSpacing.md),

                            // Brother / Sister chips
                            Text(
                              'Brother / Sister',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: MemberRole.values.map((role) {
                                final selected = _selectedRole == role;
                                return ChoiceChip(
                                  label: Text(role.label),
                                  selected: selected,
                                  onSelected: (_) {
                                    setState(() => _selectedRole = role);
                                  },
                                );
                              }).toList(),
                            ),

                            if (_submitError != null) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                _submitError!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.crimson,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],

                            const SizedBox(height: AppSpacing.lg),
                            FilledButton(
                              onPressed: _submitting ? null : _submit,
                              child: _submitting
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('Unlock & Begin Studying'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
