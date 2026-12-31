import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/study_content.dart';

class ContentLoadException implements Exception {
  final String message;
  final Object? cause;

  const ContentLoadException(this.message, [this.cause]);

  @override
  String toString() =>
      cause != null ? 'ContentLoadException: $message ($cause)' : 'ContentLoadException: $message';
}

class ContentLoader {
  static const String defaultAssetPath = 'assets/data/studies_and_quizzes.json';

  const ContentLoader();

  /// Loads and parses the bundled Bible studies and quizzes completely offline.
  Future<StudyContentBundle> loadFromAssets({
    AssetBundle? bundle,
    String assetPath = defaultAssetPath,
  }) async {
    try {
      final sourceBundle = bundle ?? rootBundle;
      final rawJson = await sourceBundle.loadString(assetPath);
      return parseJsonString(rawJson);
    } on ContentLoadException {
      rethrow;
    } catch (e) {
      throw ContentLoadException(
        'Failed to load local study content from "$assetPath".',
        e,
      );
    }
  }

  /// Parses raw JSON string into a strongly typed [StudyContentBundle].
  StudyContentBundle parseJsonString(String rawJson) {
    if (rawJson.trim().isEmpty) {
      throw const ContentLoadException('Local study content JSON is empty.');
    }
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        throw const ContentLoadException(
          'Expected root JSON object in study content bundle.',
        );
      }
      final content = StudyContentBundle.fromJson(decoded);
      if (content.studies.isEmpty) {
        throw const ContentLoadException(
          'Study content bundle contains no Bible studies.',
        );
      }
      return content;
    } on ContentLoadException {
      rethrow;
    } catch (e) {
      throw ContentLoadException('Failed to parse study content JSON.', e);
    }
  }
}
