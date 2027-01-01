enum DiffTokenType {
  correct,
  missing,
  extra,
  replaced,
  misordered,
  punctuationMismatch,
}

class DiffToken {
  final DiffTokenType type;
  final String? expected;
  final String? actual;
  final int position;

  const DiffToken({
    required this.type,
    this.expected,
    this.actual,
    required this.position,
  });

  @override
  String toString() =>
      'DiffToken($type, expected: $expected, actual: $actual, pos: $position)';
}

class TextComparisonResult {
  final String expectedText;
  final String actualText;
  final List<DiffToken> tokens;
  final double accuracyPercentage;
  final bool passed;
  final double passThreshold;
  final List<String> missingWords;
  final List<String> extraWords;
  final List<String> replacedWords;
  final List<String> misorderedWords;
  final List<String> punctuationIssues;
  final bool isIncomplete;
  final String summaryFeedback;

  const TextComparisonResult({
    required this.expectedText,
    required this.actualText,
    required this.tokens,
    required this.accuracyPercentage,
    required this.passed,
    required this.passThreshold,
    required this.missingWords,
    required this.extraWords,
    required this.replacedWords,
    required this.misorderedWords,
    required this.punctuationIssues,
    required this.isIncomplete,
    required this.summaryFeedback,
  });
}

class StructuralEvaluationResult {
  final String expectedAnswer;
  final String actualAnswer;
  final bool passed;
  final double scorePercentage;
  final List<String> matchedKeyPoints;
  final List<String> missedKeyPoints;
  final String feedback;

  const StructuralEvaluationResult({
    required this.expectedAnswer,
    required this.actualAnswer,
    required this.passed,
    required this.scorePercentage,
    required this.matchedKeyPoints,
    required this.missedKeyPoints,
    required this.feedback,
  });
}
