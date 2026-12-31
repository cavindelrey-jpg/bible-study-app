import 'package:bible_study_app/models/text_comparison_result.dart';
import 'package:bible_study_app/services/text_comparison_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = TextComparisonEngine();

  group('TextComparisonEngine', () {
    test('exact match returns 100% accuracy and passes', () {
      const expected =
          'It is all about inner conviction. The recognition by people should come as a booster.';
      final result = engine.compare(
        expectedText: expected,
        actualText: expected,
      );

      expect(result.accuracyPercentage, 100.0);
      expect(result.passed, isTrue);
      expect(result.missingWords, isEmpty);
      expect(result.extraWords, isEmpty);
      expect(result.replacedWords, isEmpty);
      expect(result.misorderedWords, isEmpty);
      expect(result.punctuationIssues, isEmpty);
      expect(result.isIncomplete, isFalse);
    });

    test('normalizes whitespace and smart quotes without penalizing', () {
      const expected = "When God calls, we need to answer and not give complains.";
      const actual = "  When   God\tcalls,\nwe  need to answer   and not give complains.  ";
      final result = engine.compare(
        expectedText: expected,
        actualText: actual,
      );

      expect(result.accuracyPercentage, 100.0);
      expect(result.passed, isTrue);
    });

    test('detects missing words', () {
      const expected = 'Life is all about purpose, which is divinely guided.';
      const actual = 'Life is about purpose, which is guided.';
      final result = engine.compare(
        expectedText: expected,
        actualText: actual,
      );

      expect(result.missingWords, containsAll(['all', 'divinely']));
      expect(result.accuracyPercentage, lessThan(100.0));
    });

    test('detects extra words', () {
      const expected = 'It is all about inner conviction.';
      const actual = 'It is truly all about deep inner conviction.';
      final result = engine.compare(
        expectedText: expected,
        actualText: actual,
      );

      expect(result.extraWords, containsAll(['truly', 'deep']));
      expect(result.accuracyPercentage, lessThan(100.0));
    });

    test('detects replaced words', () {
      const expected = 'The desire to serve unwaveringly.';
      const actual = 'The desire to work faithfully.';
      final result = engine.compare(
        expectedText: expected,
        actualText: actual,
      );

      expect(result.replacedWords.length, 2);
      expect(result.passed, isFalse);
    });

    test('detects misordered words', () {
      const expected = 'faith trust obedience and sovereignty';
      const actual = 'faith obedience trust and sovereignty';
      final result = engine.compare(
        expectedText: expected,
        actualText: actual,
      );

      expect(result.misorderedWords, isNotEmpty);
      expect(
        result.tokens.any((t) => t.type == DiffTokenType.misordered),
        isTrue,
      );
    });

    test('detects major punctuation differences', () {
      const expected = 'Here I am. Send me!';
      const actual = 'Here I am, Send me.';
      final result = engine.compare(
        expectedText: expected,
        actualText: actual,
      );

      expect(result.punctuationIssues, isNotEmpty);
      expect(
        result.tokens.any((t) => t.type == DiffTokenType.punctuationMismatch),
        isTrue,
      );
    });

    test('detects incomplete sentences and fails', () {
      const expected =
          'This is to say that even your profession can be your calling, as long as it does not contradict the salvation plan of God.';
      const actual = 'This is to say that even your profession';
      final result = engine.compare(
        expectedText: expected,
        actualText: actual,
      );

      expect(result.isIncomplete, isTrue);
      expect(result.passed, isFalse);
      expect(result.accuracyPercentage, lessThan(50.0));
    });
  });
}
