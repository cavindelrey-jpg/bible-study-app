import 'dart:io';
import 'package:bible_study_app/services/content_loader.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const loader = ContentLoader();

  group('ContentLoader v2.0.0', () {
    test('parses bundled studies_and_quizzes.json with 15 chapters and 1,155 quizzes',
        () {
      final file = File('assets/data/studies_and_quizzes.json');
      expect(file.existsSync(), isTrue);

      final rawJson = file.readAsStringSync();
      final bundle = loader.parseJsonString(rawJson);

      expect(bundle.metadata.schemaVersion, '2.0.0');
      expect(bundle.metadata.totalChapters, 15);
      expect(bundle.studies.length, 15);
      expect(bundle.metadata.theme, 'Courage');

      var totalMcq = 0;
      var totalStruct = 0;
      var totalEssay = 0;
      var totalDaily = 0;
      for (final study in bundle.studies) {
        expect(study.id, isNotEmpty);
        expect(study.title, isNotEmpty);
        expect(study.sections, isNotEmpty);
        expect(study.fullText, isNotEmpty);
        expect(study.dailyQuizzes.length, 15);
        totalMcq += study.mcqQuizzes.length;
        totalStruct += study.structuralQuizzes.length;
        totalEssay += study.essayQuizzes.length;
        totalDaily += study.dailyQuizzes.length;
      }

      expect(totalMcq, 277);
      expect(totalStruct, 390);
      expect(totalEssay, 263);
      expect(totalDaily, 225);
      expect(totalMcq + totalStruct + totalEssay + totalDaily, 1155);
    });

    test('throws ContentLoadException on empty or invalid JSON', () {
      expect(
        () => loader.parseJsonString(''),
        throwsA(isA<ContentLoadException>()),
      );
      expect(
        () => loader.parseJsonString('{"studies": []}'),
        throwsA(isA<ContentLoadException>()),
      );
    });
  });
}
