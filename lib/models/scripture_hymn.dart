class StudyScriptureHymn {
  final String bibleReference;
  final String bibleText;
  final bool bibleIsExcerpt;
  final String? psalmReference;
  final String? psalmText;
  final String? hymnReference;
  final String? hymnTitle;
  final String? hymnLyrics;

  const StudyScriptureHymn({
    required this.bibleReference,
    required this.bibleText,
    this.bibleIsExcerpt = false,
    this.psalmReference,
    this.psalmText,
    this.hymnReference,
    this.hymnTitle,
    this.hymnLyrics,
  });

  factory StudyScriptureHymn.fromJson(Map<String, dynamic> json) {
    return StudyScriptureHymn(
      bibleReference: json['bibleReference'] as String? ?? '',
      bibleText: json['bibleText'] as String? ?? '',
      bibleIsExcerpt: json['bibleIsExcerpt'] as bool? ?? false,
      psalmReference: json['psalmReference'] as String?,
      psalmText: json['psalmText'] as String?,
      hymnReference: json['hymnReference'] as String?,
      hymnTitle: json['hymnTitle'] as String?,
      hymnLyrics: json['hymnLyrics'] as String?,
    );
  }
}
