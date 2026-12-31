import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

/// Displays a word-by-word diff visualization from [TextComparisonResult],
/// along with accuracy summary, categorized difference counts, and the
/// authoritative original passage for clear verification.
class DiffResultView extends StatelessWidget {
  final TextComparisonResult result;

  const DiffResultView({
    super.key,
    required this.result,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final passed = result.passed;
    final statusColor = passed ? AppColors.sage : AppColors.crimson;
    final statusBg = passed ? AppColors.sageSoft : AppColors.crimsonSoft;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Score & verdict header
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: statusBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: statusColor.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Icon(
                passed ? Icons.check_circle_outline : Icons.info_outline,
                color: statusColor,
                size: 26,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${result.accuracyPercentage.toStringAsFixed(1)}% Accuracy · ${passed ? 'Passed' : 'Needs Review'}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      result.summaryFeedback,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.md),

        // Legend & difference counts
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _DiffLegendChip(
              label: 'Correct',
              color: AppColors.sage,
              bg: AppColors.sageSoft,
            ),
            if (result.missingWords.isNotEmpty)
              _DiffLegendChip(
                label: 'Missing (${result.missingWords.length})',
                color: AppColors.crimson,
                bg: AppColors.crimsonSoft,
              ),
            if (result.extraWords.isNotEmpty)
              _DiffLegendChip(
                label: 'Extra (${result.extraWords.length})',
                color: AppColors.amber,
                bg: AppColors.amberSoft,
              ),
            if (result.replacedWords.isNotEmpty)
              _DiffLegendChip(
                label: 'Replaced (${result.replacedWords.length})',
                color: AppColors.crimson,
                bg: AppColors.crimsonSoft,
              ),
            if (result.misorderedWords.isNotEmpty)
              _DiffLegendChip(
                label: 'Order (${result.misorderedWords.length})',
                color: AppColors.amber,
                bg: AppColors.amberSoft,
              ),
            if (result.punctuationIssues.isNotEmpty)
              _DiffLegendChip(
                label: 'Punctuation (${result.punctuationIssues.length})',
                color: AppColors.amber,
                bg: AppColors.amberSoft,
              ),
          ],
        ),

        const SizedBox(height: AppSpacing.md),

        // Word-by-word diff panel
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Word-by-Word Comparison',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: 6,
                  runSpacing: 8,
                  children: result.tokens.map(_buildTokenChip).toList(),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: AppSpacing.md),

        // Authoritative original passage
        Card(
          color: AppColors.surfaceSubtle,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Authoritative Original Passage',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                SelectableText(
                  result.expectedText,
                  style: theme.textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTokenChip(DiffToken token) {
    switch (token.type) {
      case DiffTokenType.correct:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.sageSoft,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            token.actual ?? token.expected ?? '',
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.sage,
              fontWeight: FontWeight.w500,
            ),
          ),
        );

      case DiffTokenType.missing:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.crimsonSoft,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.crimson.withValues(alpha: 0.4)),
          ),
          child: Text(
            '[+ ${token.expected ?? ''}]',
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.crimson,
              fontWeight: FontWeight.w600,
            ),
          ),
        );

      case DiffTokenType.extra:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.amberSoft,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            token.actual ?? '',
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.amber,
              decoration: TextDecoration.lineThrough,
              fontWeight: FontWeight.w500,
            ),
          ),
        );

      case DiffTokenType.replaced:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.crimsonSoft,
            borderRadius: BorderRadius.circular(6),
          ),
          child: RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 15),
              children: [
                TextSpan(
                  text: '${token.actual ?? ''} ',
                  style: const TextStyle(
                    color: AppColors.crimson,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
                TextSpan(
                  text: '→ ${token.expected ?? ''}',
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        );

      case DiffTokenType.misordered:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.amberSoft,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.amber.withValues(alpha: 0.4)),
          ),
          child: Text(
            '⇄ ${token.actual ?? token.expected ?? ''}',
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.amber,
              fontWeight: FontWeight.w600,
            ),
          ),
        );

      case DiffTokenType.punctuationMismatch:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.amberSoft,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '${token.actual ?? ''} (${token.expected ?? ''})',
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.amber,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
    }
  }
}

class _DiffLegendChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color bg;

  const _DiffLegendChip({
    required this.label,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
