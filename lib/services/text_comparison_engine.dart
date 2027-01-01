import 'dart:math' as math;
import '../models/text_comparison_result.dart';

class _WordUnit {
  final String raw;
  final String word; // normalized lowercase word without major punctuation
  final String punctuation; // trailing major punctuation (.,;:!?)

  const _WordUnit({
    required this.raw,
    required this.word,
    required this.punctuation,
  });
}

enum _Op { match, sub, del, ins }

class TextComparisonEngine {
  static const double defaultPassThreshold = 85.0;
  static final RegExp _majorPunctRegex = RegExp(r'[.,;:!?]+$');
  static final RegExp _leadingTrimRegex = RegExp(r'^[\(\[\{"\x27]+');
  static final RegExp _trailingQuoteRegex = RegExp(r'[\)\]\}"\x27]+$');

  const TextComparisonEngine();

  /// Normalizes whitespace, smart quotes, and dashes without erasing words
  /// or major sentence punctuation.
  String normalizeWhitespace(String input) {
    return input
        .replaceAll('\u2018', "'")
        .replaceAll('\u2019', "'")
        .replaceAll('\u201C', '"')
        .replaceAll('\u201D', '"')
        .replaceAll('\u2013', '-')
        .replaceAll('\u2014', '-')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  List<_WordUnit> _tokenize(String input) {
    final normalized = normalizeWhitespace(input);
    if (normalized.isEmpty) return const [];

    final parts = normalized.split(' ');
    final units = <_WordUnit>[];
    for (final part in parts) {
      if (part.isEmpty) continue;
      var cleaned = part.replaceAll(_leadingTrimRegex, '');
      cleaned = cleaned.replaceAll(_trailingQuoteRegex, '');
      final punctMatch = _majorPunctRegex.firstMatch(cleaned);
      final punct = punctMatch?.group(0) ?? '';
      final wordOnly = punct.isNotEmpty
          ? cleaned.substring(0, cleaned.length - punct.length)
          : cleaned;
      final normalizedWord = wordOnly.toLowerCase();
      if (normalizedWord.isEmpty && punct.isEmpty) continue;
      units.add(_WordUnit(
        raw: part,
        word: normalizedWord,
        punctuation: punct,
      ));
    }
    return units;
  }

  /// Compares [actualText] against [expectedText] for verbatim memorisation.
  TextComparisonResult compare({
    required String expectedText,
    required String actualText,
    double passThreshold = defaultPassThreshold,
  }) {
    final normExpected = normalizeWhitespace(expectedText);
    final normActual = normalizeWhitespace(actualText);

    final expectedUnits = _tokenize(normExpected);
    final actualUnits = _tokenize(normActual);

    if (expectedUnits.isEmpty) {
      return TextComparisonResult(
        expectedText: normExpected,
        actualText: normActual,
        tokens: const [],
        accuracyPercentage: 100.0,
        passed: true,
        passThreshold: passThreshold,
        missingWords: const [],
        extraWords: const [],
        replacedWords: const [],
        misorderedWords: const [],
        punctuationIssues: const [],
        isIncomplete: false,
        summaryFeedback: 'No expected text to compare.',
      );
    }

    if (actualUnits.isEmpty) {
      final tokens = <DiffToken>[
        for (var i = 0; i < expectedUnits.length; i++)
          DiffToken(
            type: DiffTokenType.missing,
            expected: expectedUnits[i].raw,
            position: i,
          ),
      ];
      return TextComparisonResult(
        expectedText: normExpected,
        actualText: normActual,
        tokens: tokens,
        accuracyPercentage: 0.0,
        passed: false,
        passThreshold: passThreshold,
        missingWords: expectedUnits.map((u) => u.raw).toList(growable: false),
        extraWords: const [],
        replacedWords: const [],
        misorderedWords: const [],
        punctuationIssues: const [],
        isIncomplete: true,
        summaryFeedback: 'No answer entered. Please recite the passage.',
      );
    }

    // Dynamic programming word-level alignment (Levenshtein / Needleman-Wunsch).
    final m = expectedUnits.length;
    final n = actualUnits.length;
    final dp = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0));
    final bt = List.generate(m + 1, (_) => List<_Op>.filled(n + 1, _Op.match));

    for (var i = 1; i <= m; i++) {
      dp[i][0] = i;
      bt[i][0] = _Op.del;
    }
    for (var j = 1; j <= n; j++) {
      dp[0][j] = j;
      bt[0][j] = _Op.ins;
    }

    for (var i = 1; i <= m; i++) {
      for (var j = 1; j <= n; j++) {
        final sameWord = expectedUnits[i - 1].word == actualUnits[j - 1].word;
        final subCost = dp[i - 1][j - 1] + (sameWord ? 0 : 1);
        final delCost = dp[i - 1][j] + 1;
        final insCost = dp[i][j - 1] + 1;

        if (subCost <= delCost && subCost <= insCost) {
          dp[i][j] = subCost;
          bt[i][j] = sameWord ? _Op.match : _Op.sub;
        } else if (delCost <= insCost) {
          dp[i][j] = delCost;
          bt[i][j] = _Op.del;
        } else {
          dp[i][j] = insCost;
          bt[i][j] = _Op.ins;
        }
      }
    }

    // Backtrack alignment.
    final rawTokens = <DiffToken>[];
    var i = m;
    var j = n;
    while (i > 0 || j > 0) {
      final op = bt[i][j];
      if (i > 0 && j > 0 && (op == _Op.match || op == _Op.sub)) {
        final exp = expectedUnits[i - 1];
        final act = actualUnits[j - 1];
        if (op == _Op.match) {
          if (exp.punctuation != act.punctuation) {
            rawTokens.add(DiffToken(
              type: DiffTokenType.punctuationMismatch,
              expected: exp.raw,
              actual: act.raw,
              position: i - 1,
            ));
          } else {
            rawTokens.add(DiffToken(
              type: DiffTokenType.correct,
              expected: exp.raw,
              actual: act.raw,
              position: i - 1,
            ));
          }
        } else {
          rawTokens.add(DiffToken(
            type: DiffTokenType.replaced,
            expected: exp.raw,
            actual: act.raw,
            position: i - 1,
          ));
        }
        i--;
        j--;
      } else if (i > 0 && (j == 0 || op == _Op.del)) {
        rawTokens.add(DiffToken(
          type: DiffTokenType.missing,
          expected: expectedUnits[i - 1].raw,
          position: i - 1,
        ));
        i--;
      } else {
        rawTokens.add(DiffToken(
          type: DiffTokenType.extra,
          actual: actualUnits[j - 1].raw,
          position: i,
        ));
        j--;
      }
    }

    final aligned = rawTokens.reversed.toList();

    // Detect misordered words: a word that is both missing in one spot and extra
    // in another spot (or swapped in adjacent substitutions).
    final missingWordCounts = <String, int>{};
    final extraWordCounts = <String, int>{};
    for (final token in aligned) {
      if (token.type == DiffTokenType.missing && token.expected != null) {
        final key = _cleanWord(token.expected!);
        missingWordCounts[key] = (missingWordCounts[key] ?? 0) + 1;
      } else if (token.type == DiffTokenType.extra && token.actual != null) {
        final key = _cleanWord(token.actual!);
        extraWordCounts[key] = (extraWordCounts[key] ?? 0) + 1;
      }
    }

    final misorderedCandidates = <String, int>{};
    for (final entry in missingWordCounts.entries) {
      final extraCount = extraWordCounts[entry.key] ?? 0;
      if (extraCount > 0) {
        misorderedCandidates[entry.key] = math.min(entry.value, extraCount);
      }
    }

    final remainingMisorderedMissing = Map<String, int>.from(misorderedCandidates);
    final remainingMisorderedExtra = Map<String, int>.from(misorderedCandidates);

    final finalTokens = <DiffToken>[];
    for (var k = 0; k < aligned.length; k++) {
      final t = aligned[k];
      if (t.type == DiffTokenType.missing && t.expected != null) {
        final key = _cleanWord(t.expected!);
        if ((remainingMisorderedMissing[key] ?? 0) > 0) {
          remainingMisorderedMissing[key] = remainingMisorderedMissing[key]! - 1;
          finalTokens.add(DiffToken(
            type: DiffTokenType.misordered,
            expected: t.expected,
            position: t.position,
          ));
          continue;
        }
      } else if (t.type == DiffTokenType.extra && t.actual != null) {
        final key = _cleanWord(t.actual!);
        if ((remainingMisorderedExtra[key] ?? 0) > 0) {
          remainingMisorderedExtra[key] = remainingMisorderedExtra[key]! - 1;
          // Already accounted for on the expected side as misordered; skip
          // double-counting as extra, or mark as misordered actual.
          continue;
        }
      }
      finalTokens.add(t);
    }

    // Also detect adjacent swapped substitutions: e.g., expected "A B", actual "B A".
    for (var k = 0; k < finalTokens.length - 1; k++) {
      final first = finalTokens[k];
      final second = finalTokens[k + 1];
      if (first.type == DiffTokenType.replaced &&
          second.type == DiffTokenType.replaced &&
          first.expected != null &&
          first.actual != null &&
          second.expected != null &&
          second.actual != null) {
        if (_cleanWord(first.expected!) == _cleanWord(second.actual!) &&
            _cleanWord(second.expected!) == _cleanWord(first.actual!)) {
          finalTokens[k] = DiffToken(
            type: DiffTokenType.misordered,
            expected: first.expected,
            actual: first.actual,
            position: first.position,
          );
          finalTokens[k + 1] = DiffToken(
            type: DiffTokenType.misordered,
            expected: second.expected,
            actual: second.actual,
            position: second.position,
          );
        }
      }
    }

    final missingWords = <String>[];
    final extraWords = <String>[];
    final replacedWords = <String>[];
    final misorderedWords = <String>[];
    final punctuationIssues = <String>[];

    var exactMatches = 0;
    var punctMismatchCount = 0;

    for (final token in finalTokens) {
      switch (token.type) {
        case DiffTokenType.correct:
          exactMatches++;
          break;
        case DiffTokenType.punctuationMismatch:
          punctMismatchCount++;
          punctuationIssues.add('${token.actual} (expected: ${token.expected})');
          break;
        case DiffTokenType.missing:
          if (token.expected != null) missingWords.add(token.expected!);
          break;
        case DiffTokenType.extra:
          if (token.actual != null) extraWords.add(token.actual!);
          break;
        case DiffTokenType.replaced:
          replacedWords.add('${token.actual} -> ${token.expected}');
          break;
        case DiffTokenType.misordered:
          if (token.expected != null) misorderedWords.add(token.expected!);
          break;
      }
    }

    // Check trailing missing words to detect incomplete sentences.
    var trailingMissing = 0;
    for (var k = finalTokens.length - 1; k >= 0; k--) {
      if (finalTokens[k].type == DiffTokenType.missing) {
        trailingMissing++;
      } else {
        break;
      }
    }
    final isIncomplete =
        trailingMissing >= 2 || actualUnits.length < (expectedUnits.length * 0.8);

    // Weighted accuracy:
    // - Exact match: 1.0 credit
    // - Punctuation mismatch (right word, wrong major punctuation): 0.85 credit
    // - Misordered word (right word, wrong position): 0.5 credit
    // - Extra words penalize by subtracting 0.5 per extra word from earned credit.
    final earned = exactMatches +
        (punctMismatchCount * 0.85) +
        (misorderedWords.length * 0.5) -
        (extraWords.length * 0.5);
    final rawAccuracy = (earned / expectedUnits.length) * 100.0;
    final accuracy = double.parse(rawAccuracy.clamp(0.0, 100.0).toStringAsFixed(1));
    final passed = accuracy >= passThreshold && !isIncomplete;

    final feedbackParts = <String>[];
    if (accuracy == 100.0) {
      feedbackParts.add('Perfect verbatim recall!');
    } else if (passed) {
      feedbackParts.add('Good recall ($accuracy%).');
    } else {
      feedbackParts.add('Needs review ($accuracy%).');
    }
    if (isIncomplete) {
      feedbackParts.add('Sentence appears incomplete.');
    }
    if (missingWords.isNotEmpty) {
      feedbackParts.add('${missingWords.length} missing word(s).');
    }
    if (extraWords.isNotEmpty) {
      feedbackParts.add('${extraWords.length} extra word(s).');
    }
    if (replacedWords.isNotEmpty) {
      feedbackParts.add('${replacedWords.length} replaced word(s).');
    }
    if (misorderedWords.isNotEmpty) {
      feedbackParts.add('${misorderedWords.length} misordered word(s).');
    }
    if (punctuationIssues.isNotEmpty) {
      feedbackParts.add('${punctuationIssues.length} punctuation difference(s).');
    }

    return TextComparisonResult(
      expectedText: normExpected,
      actualText: normActual,
      tokens: finalTokens,
      accuracyPercentage: accuracy,
      passed: passed,
      passThreshold: passThreshold,
      missingWords: missingWords,
      extraWords: extraWords,
      replacedWords: replacedWords,
      misorderedWords: misorderedWords,
      punctuationIssues: punctuationIssues,
      isIncomplete: isIncomplete,
      summaryFeedback: feedbackParts.join(' '),
    );
  }

  String _cleanWord(String token) {
    var cleaned = token.replaceAll(_leadingTrimRegex, '');
    cleaned = cleaned.replaceAll(_trailingQuoteRegex, '');
    cleaned = cleaned.replaceAll(_majorPunctRegex, '');
    return cleaned.toLowerCase();
  }

  static const Set<String> _stopWords = {
    'the', 'and', 'for', 'that', 'with', 'this', 'from', 'are', 'was', 'were',
    'have', 'has', 'had', 'not', 'but', 'you', 'your', 'our', 'his', 'her',
    'their', 'into', 'onto', 'upon', 'about', 'which', 'who', 'whom', 'what',
    'when', 'where', 'how', 'why', 'all', 'any', 'can', 'will', 'shall',
  };

  String _normalizeFlexible(String input) {
    return normalizeWhitespace(input)
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Set<String> _significantWords(String normalized) {
    if (normalized.isEmpty) return const {};
    return normalized
        .split(' ')
        .where((w) => w.length >= 3 && !_stopWords.contains(w))
        .toSet();
  }

  /// Flexible, case-insensitive, punctuation-tolerant evaluator for
  /// **Structural** short written answers. Does NOT require exact verbatim
  /// wording; matches against [keyPoints] and [expectedAnswer].
  StructuralEvaluationResult evaluateStructuralAnswer({
    required String expectedAnswer,
    required List<String> keyPoints,
    required String actualAnswer,
    double passThreshold = 60.0,
  }) {
    final normActual = _normalizeFlexible(actualAnswer);
    final normExpected = _normalizeFlexible(expectedAnswer);

    if (normActual.isEmpty) {
      return StructuralEvaluationResult(
        expectedAnswer: expectedAnswer,
        actualAnswer: actualAnswer,
        passed: false,
        scorePercentage: 0.0,
        matchedKeyPoints: const [],
        missedKeyPoints: List<String>.unmodifiable(keyPoints),
        feedback: 'No answer entered. Please provide a short written response.',
      );
    }

    final actualWords = _significantWords(normActual);
    final matched = <String>[];
    final missed = <String>[];

    if (keyPoints.isNotEmpty) {
      for (final kp in keyPoints) {
        final normKp = _normalizeFlexible(kp);
        if (normKp.isEmpty) continue;
        if (normActual.contains(normKp)) {
          matched.add(kp);
          continue;
        }
        final kpWords = _significantWords(normKp);
        if (kpWords.isEmpty) {
          if (normActual.contains(normKp)) {
            matched.add(kp);
          } else {
            missed.add(kp);
          }
          continue;
        }
        final hits = kpWords.where(actualWords.contains).length;
        if ((hits / kpWords.length) >= 0.6) {
          matched.add(kp);
        } else {
          missed.add(kp);
        }
      }
    }

    // Compute score from key points (if present) and word overlap with expectedAnswer.
    final keyPointScore = keyPoints.isNotEmpty
        ? (matched.length / keyPoints.length) * 100.0
        : 0.0;

    final expectedWords = _significantWords(normExpected);
    final overlapScore = expectedWords.isNotEmpty
        ? (expectedWords.where(actualWords.contains).length /
                expectedWords.length) *
            100.0
        : (normActual == normExpected ? 100.0 : 0.0);

    final rawScore = keyPoints.isNotEmpty
        ? math.max(keyPointScore, overlapScore * 0.9)
        : overlapScore;
    final scorePct =
        double.parse(rawScore.clamp(0.0, 100.0).toStringAsFixed(1));
    final passed = scorePct >= passThreshold;

    final feedback = passed
        ? (missed.isEmpty
            ? 'Strong answer! All key points covered ($scorePct%).'
            : 'Good answer ($scorePct%). Covered ${matched.length}/${keyPoints.length} key points.')
        : 'Needs more detail ($scorePct%). Review the expected answer and key points.';

    return StructuralEvaluationResult(
      expectedAnswer: expectedAnswer,
      actualAnswer: actualAnswer,
      passed: passed,
      scorePercentage: scorePct,
      matchedKeyPoints: matched,
      missedKeyPoints: missed,
      feedback: feedback,
    );
  }
}
