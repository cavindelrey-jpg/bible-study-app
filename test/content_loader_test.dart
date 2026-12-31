import 'dart:io';
import 'package:bible_study_app/services/content_loader.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const loader = ContentLoader();

  group('ContentLoader', () {
    test('parses bundled studies_and_quizzes.json with all 11 studies and 550 quizzes',
        () {
      final file = File('assets/data/studies_and_quizzes.json');
      expect(file.existsSync(), isTrue);

      final rawJson = file.readAsStringSync();
      final bundle = loader.parseJsonString(rawJson);

      expect(bundle.studies.length, 11);
      expect(bundle.metadata.totalStudies, 11);
      expect(bundle.metadata.theme, 'Courage');
      expect(bundle.frontMatter.allSections.length, 4);

      var totalMcq = 0;
      var totalStruct = 0;
      var totalDaily = 0;
      for (final study in bundle.studies) {
        expect(study.id, isNotEmpty);
        expect(study.title, isNotEmpty);
        expect(study.mcqQuizzes.length, 20);
        expect(study.structuralQuizzes.length, 20);
        expect(study.dailyQuizzes.length, 10);
        totalMcq += study.mcqQuizzes.length;
        totalStruct += study.structuralQuizzes.length;
        totalDaily += study.dailyQuizzes.length;
      }

      expect(totalMcq, 220);
      expect(totalStruct, 220);
      expect(totalDaily, 110);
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
