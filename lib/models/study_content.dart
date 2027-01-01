class BookMetadata {
  final String schemaVersion;
  final String bookTitle;
  final String organization;
  final int year;
  final String theme;
  final String themeScripture;
  final String nationalYouthSecretary;
  final int totalChapters;
  final int totalMcqQuizzes;
  final int totalStructuralQuizzes;
  final int totalEssayQuizzes;
  final int totalDailyQuizzes;

  const BookMetadata({
    required this.schemaVersion,
    required this.bookTitle,
    required this.organization,
    required this.year,
    required this.theme,
    required this.themeScripture,
    required this.nationalYouthSecretary,
    required this.totalChapters,
    required this.totalMcqQuizzes,
    required this.totalStructuralQuizzes,
    required this.totalEssayQuizzes,
    required this.totalDailyQuizzes,
  });

  factory BookMetadata.fromJson(Map<String, dynamic> json) {
    return BookMetadata(
      schemaVersion: json['schemaVersion'] as String? ?? '2.0.0',
      bookTitle: json['bookTitle'] as String? ?? '',
      organization: json['organization'] as String? ?? '',
      year: (json['year'] as num?)?.toInt() ?? 2026,
      theme: json['theme'] as String? ?? '',
      themeScripture: json['themeScripture'] as String? ?? '',
      nationalYouthSecretary: json['nationalYouthSecretary'] as String? ?? '',
      totalChapters: (json['totalChapters'] as num?)?.toInt() ?? 0,
      totalMcqQuizzes: (json['totalMcqQuizzes'] as num?)?.toInt() ?? 0,
      totalStructuralQuizzes:
          (json['totalStructuralQuizzes'] as num?)?.toInt() ?? 0,
      totalEssayQuizzes: (json['totalEssayQuizzes'] as num?)?.toInt() ?? 0,
      totalDailyQuizzes: (json['totalDailyQuizzes'] as num?)?.toInt() ?? 0,
    );
  }
}

class StudySection {
  final String heading;
  final List<String> paragraphs;

  const StudySection({
    required this.heading,
    required this.paragraphs,
  });

  factory StudySection.fromJson(Map<String, dynamic> json) {
    return StudySection(
      heading: json['heading'] as String? ?? '',
      paragraphs: (json['paragraphs'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(growable: false),
    );
  }
}

class McqQuestion {
  final String id;
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  const McqQuestion({
    required this.id,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  String get correctAnswer =>
      (correctIndex >= 0 && correctIndex < options.length)
          ? options[correctIndex]
          : '';

  factory McqQuestion.fromJson(Map<String, dynamic> json) {
    return McqQuestion(
      id: json['id'] as String? ?? '',
      question: json['question'] as String? ?? '',
      options: (json['options'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(growable: false),
      correctIndex: (json['correctIndex'] as num?)?.toInt() ?? 0,
      explanation: json['explanation'] as String? ?? '',
    );
  }
}

class StructuralQuestion {
  final String id;
  final String prompt;
  final String expectedAnswer;
  final List<String> keyPoints;
  final String explanation;

  const StructuralQuestion({
    required this.id,
    required this.prompt,
    required this.expectedAnswer,
    required this.keyPoints,
    required this.explanation,
  });

  factory StructuralQuestion.fromJson(Map<String, dynamic> json) {
    return StructuralQuestion(
      id: json['id'] as String? ?? '',
      prompt: json['prompt'] as String? ?? '',
      expectedAnswer: json['expectedAnswer'] as String? ?? '',
      keyPoints: (json['keyPoints'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(growable: false),
      explanation: json['explanation'] as String? ?? '',
    );
  }
}

class EssayQuestion {
  final String id;
  final String prompt;
  final String reference;
  final String expectedText;

  const EssayQuestion({
    required this.id,
    required this.prompt,
    required this.reference,
    required this.expectedText,
  });

  factory EssayQuestion.fromJson(Map<String, dynamic> json) {
    return EssayQuestion(
      id: json['id'] as String? ?? '',
      prompt: json['prompt'] as String? ?? '',
      reference: json['reference'] as String? ?? '',
      expectedText: json['expectedText'] as String? ?? '',
    );
  }
}

enum DailyActivityType {
  mcq,
  structural,
  essay;

  static DailyActivityType fromString(String value) {
    switch (value.toLowerCase().trim()) {
      case 'structural':
        return DailyActivityType.structural;
      case 'essay':
        return DailyActivityType.essay;
      case 'mcq':
      default:
        return DailyActivityType.mcq;
    }
  }
}

class DailyActivity {
  final String id;
  final int day;
  final DailyActivityType type;
  final String? question;
  final List<String>? options;
  final int? correctIndex;
  final String? explanation;
  final String? prompt;
  final String? expectedAnswer;
  final List<String>? keyPoints;
  final String? reference;
  final String? expectedText;

  const DailyActivity({
    required this.id,
    required this.day,
    required this.type,
    this.question,
    this.options,
    this.correctIndex,
    this.explanation,
    this.prompt,
    this.expectedAnswer,
    this.keyPoints,
    this.reference,
    this.expectedText,
  });

  bool get isMcq => type == DailyActivityType.mcq;
  bool get isStructural => type == DailyActivityType.structural;
  bool get isEssay => type == DailyActivityType.essay;

  factory DailyActivity.fromJson(Map<String, dynamic> json) {
    final type = DailyActivityType.fromString(json['type'] as String? ?? 'mcq');
    return DailyActivity(
      id: json['id'] as String? ?? '',
      day: (json['day'] as num?)?.toInt() ?? 1,
      type: type,
      question: json['question'] as String?,
      options: (json['options'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(growable: false),
      correctIndex: (json['correctIndex'] as num?)?.toInt(),
      explanation: json['explanation'] as String?,
      prompt: json['prompt'] as String?,
      expectedAnswer: json['expectedAnswer'] as String?,
      keyPoints: (json['keyPoints'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(growable: false),
      reference: json['reference'] as String?,
      expectedText: json['expectedText'] as String?,
    );
  }
}

class BibleStudy {
  final String id;
  final int number;
  final String category; // "front-matter" | "bible-study"
  final String title;
  final String scriptureReference;
  final String? psalm;
  final String? hymn;
  final List<String> objectives;
  final List<String> bibleReferences;
  final List<String> discussionQuestions;
  final List<StudySection> sections;
  final String fullText;
  final List<McqQuestion> mcqQuizzes;
  final List<StructuralQuestion> structuralQuizzes;
  final List<EssayQuestion> essayQuizzes;
  final List<DailyActivity> dailyQuizzes;

  const BibleStudy({
    required this.id,
    required this.number,
    required this.category,
    required this.title,
    required this.scriptureReference,
    this.psalm,
    this.hymn,
    required this.objectives,
    required this.bibleReferences,
    required this.discussionQuestions,
    required this.sections,
    required this.fullText,
    required this.mcqQuizzes,
    required this.structuralQuizzes,
    required this.essayQuizzes,
    required this.dailyQuizzes,
  });

  bool get isFrontMatter => category == 'front-matter';

  factory BibleStudy.fromJson(Map<String, dynamic> json) {
    return BibleStudy(
      id: json['id'] as String? ?? '',
      number: (json['number'] as num?)?.toInt() ?? 0,
      category: json['category'] as String? ?? 'bible-study',
      title: json['title'] as String? ?? '',
      scriptureReference: json['scriptureReference'] as String? ?? '',
      psalm: json['psalm'] as String?,
      hymn: json['hymn'] as String?,
      objectives: (json['objectives'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(growable: false),
      bibleReferences: (json['bibleReferences'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(growable: false),
      discussionQuestions: (json['discussionQuestions'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(growable: false),
      sections: (json['sections'] as List<dynamic>? ?? [])
          .map((e) => StudySection.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      fullText: json['fullText'] as String? ?? '',
      mcqQuizzes: (json['mcqQuizzes'] as List<dynamic>? ?? [])
          .map((e) => McqQuestion.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      structuralQuizzes: (json['structuralQuizzes'] as List<dynamic>? ?? [])
          .map((e) => StructuralQuestion.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      essayQuizzes: (json['essayQuizzes'] as List<dynamic>? ?? [])
          .map((e) => EssayQuestion.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      dailyQuizzes: (json['dailyQuizzes'] as List<dynamic>? ?? [])
          .map((e) => DailyActivity.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

class StudyContentBundle {
  final BookMetadata metadata;
  final List<BibleStudy> studies;

  const StudyContentBundle({
    required this.metadata,
    required this.studies,
  });

  BibleStudy? findStudyById(String id) {
    for (final study in studies) {
      if (study.id == id) return study;
    }
    return null;
  }

  factory StudyContentBundle.fromJson(Map<String, dynamic> json) {
    return StudyContentBundle(
      metadata: BookMetadata.fromJson(
        json['metadata'] as Map<String, dynamic>? ?? const {},
      ),
      studies: (json['studies'] as List<dynamic>? ?? [])
          .map((e) => BibleStudy.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}
