import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/scripture_hymn.dart';

class ScriptureHymnLoader {
  static const String defaultAssetPath = 'assets/data/scripture_and_hymns.json';

  const ScriptureHymnLoader();

  /// Loads bundled Scripture, Psalm, and Hymn texts completely offline.
  /// Gracefully returns an empty map if the asset is missing or unreadable.
  Future<Map<String, StudyScriptureHymn>> loadFromAssets({
    AssetBundle? bundle,
    String assetPath = defaultAssetPath,
  }) async {
    try {
      final sourceBundle = bundle ?? rootBundle;
      final rawJson = await sourceBundle.loadString(assetPath);
      return parseJsonString(rawJson);
    } catch (_) {
      return const {};
    }
  }

  Map<String, StudyScriptureHymn> parseJsonString(String rawJson) {
    if (rawJson.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return const {};
      final result = <String, StudyScriptureHymn>{};
      for (final entry in decoded.entries) {
        if (entry.value is Map<String, dynamic>) {
          result[entry.key] = StudyScriptureHymn.fromJson(
            entry.value as Map<String, dynamic>,
          );
        }
      }
      return result;
    } catch (_) {
      return const {};
    }
  }
}
