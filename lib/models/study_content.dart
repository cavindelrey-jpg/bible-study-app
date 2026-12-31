class BookMetadata {
  final String bookTitle;
  final String organization;
  final int year;
  final String theme;
  final String themeScripture;
  final String nationalYouthSecretary;
  final String sourceFile;
  final int totalStudies;
  final int totalMcqQuizzes;
  final int totalStructuralQuizzes;
  final int totalDailyQuizzes;
  final List<String> missingSourceNotes;

  const BookMetadata({
    required this.bookTitle,
    required this.organization,
    required this.year,
    required this.theme,
    required this.themeScripture,
    required this.nationalYouthSecretary,
    required this.sourceFile,
    required this.totalStudies,
    required this.totalMcqQuizzes,
    required this.totalStructuralQuizzes,
    required this.totalDailyQuizzes,
    required this.missingSourceNotes,
  });

  factory BookMetadata.fromJson(Map<String, dynamic> json) {
    return BookMetadata(
      bookTitle: json['bookTitle'] as String? ?? '',
      organization: json['organization'] as String? ?? '',
      year: (json['year'] as num?)?.toInt() ?? 2026,
      theme: json['theme'] as String? ?? '',
      themeScripture: json['themeScripture'] as String? ?? '',
      nationalYouthSecretary: json['nationalYouthSecretary'] as String? ?? '',
      sourceFile: json['sourceFile'] as String? ?? '',
      totalStudies: (json['totalStudies'] as num?)?.toInt() ?? 0,
      totalMcqQuizzes: (json['totalMcqQuizzes'] as num?)?.toInt() ?? 0,
      totalStructuralQuizzes:
          (json['totalStructuralQuizzes'] as num?)?.toInt() ?? 0,
      totalDailyQuizzes: (json['totalDailyQuizzes'] as num?)?.toInt() ?? 0,
      missingSourceNotes: (json['missingSourceNotes'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(growable: false),
    );
  }
}

class FrontMatterSection {
  final String title;
  final String pages;
  final String content;

  const FrontMatterSection({
    required this.title,
    required this.pages,
    required this.content,
  });

  factory FrontMatterSection.fromJson(Map<String, dynamic> json) {
    return FrontMatterSection(
      title: json['title'] as String? ?? '',
      pages: json['pages'] as String? ?? '',
      content: json['content'] as String? ?? '',
    );
  }
}

class FrontMatter {
  final FrontMatterSection acknowledgment;
  final FrontMatterSection editorial;
  final FrontMatterSection introduction;
  final FrontMatterSection comparingMosesAndJoshua;
  final String leadInBlurb;

  const FrontMatter({
    required this.acknowledgment,
    required this.editorial,
    required this.introduction,
    required this.comparingMosesAndJoshua,
    required this.leadInBlurb,
  });

  List<FrontMatterSection> get allSections => [
        acknowledgment,
        editorial,
        introduction,
        comparingMosesAndJoshua,
      ];

  factory FrontMatter.fromJson(Map<String, dynamic> json) {
    return FrontMatter(
      acknowledgment: FrontMatterSection.fromJson(
        json['acknowledgment'] as Map<String, dynamic>? ?? const {},
      ),
      editorial: FrontMatterSection.fromJson(
        json['editorial'] as Map<String, dynamic>? ?? const {},
      ),
      introduction: FrontMatterSection.fromJson(
        json['introduction'] as Map<String, dynamic>? ?? const {},
      ),
      comparingMosesAndJoshua: FrontMatterSection.fromJson(
        json['comparingMosesAndJoshua'] as Map<String, dynamic>? ?? const {},
      ),
      leadInBlurb: json['leadInBlurb'] as String? ?? '',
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
  final String context;
  final String expectedText;

  const StructuralQuestion({
    required this.id,
    required this.prompt,
    required this.context,
    required this.expectedText,
  });

  factory StructuralQuestion.fromJson(Map<String, dynamic> json) {
    return StructuralQuestion(
      id: json['id'] as String? ?? '',
      prompt: json['prompt'] as String? ?? '',
      context: json['context'] as String? ?? '',
      expectedText: json['expectedText'] as String? ?? '',
    );
  }
}

enum DailyActivityType {
  mcq,
  structural;

  static DailyActivityType fromString(String value) {
    switch (value.toLowerCase().trim()) {
      case 'structural':
        return DailyActivityType.structural;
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
  final String? context;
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
    this.context,
    this.expectedText,
  });

  bool get isMcq => type == DailyActivityType.mcq;
  bool get isStructural => type == DailyActivityType.structural;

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
      context: json['context'] as String?,
      expectedText: json['expectedText'] as String?,
    );
  }
}

class BibleStudy {
  final String id;
  final int number;
  final String title;
  final String scriptureReference;
  final String psalm;
  final String hymn;
  final String pages;
  final List<String> objectives;
  final List<String> bibleReferences;
  final List<String> discussionQuestions;
  final String fullText;
  final List<McqQuestion> mcqQuizzes;
  final List<StructuralQuestion> structuralQuizzes;
  final List<DailyActivity> dailyQuizzes;

  const BibleStudy({
    required this.id,
    required this.number,
    required this.title,
    required this.scriptureReference,
    required this.psalm,
    required this.hymn,
    required this.pages,
    required this.objectives,
    required this.bibleReferences,
    required this.discussionQuestions,
    required this.fullText,
    required this.mcqQuizzes,
    required this.structuralQuizzes,
    required this.dailyQuizzes,
  });

  factory BibleStudy.fromJson(Map<String, dynamic> json) {
    return BibleStudy(
      id: json['id'] as String? ?? '',
      number: (json['number'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? '',
      scriptureReference: json['scriptureReference'] as String? ?? '',
      psalm: json['psalm'] as String? ?? '',
      hymn: json['hymn'] as String? ?? '',
      pages: json['pages'] as String? ?? '',
      objectives: (json['objectives'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(growable: false),
      bibleReferences: (json['bibleReferences'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(growable: false),
      discussionQuestions: (json['discussionQuestions'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(growable: false),
      fullText: json['fullText'] as String? ?? '',
      mcqQuizzes: (json['mcqQuizzes'] as List<dynamic>? ?? [])
          .map((e) => McqQuestion.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      structuralQuizzes: (json['structuralQuizzes'] as List<dynamic>? ?? [])
          .map((e) => StructuralQuestion.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      dailyQuizzes: (json['dailyQuizzes'] as List<dynamic>? ?? [])
          .map((e) => DailyActivity.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

class StudyContentBundle {
  final BookMetadata metadata;
  final FrontMatter frontMatter;
  final List<BibleStudy> studies;

  const StudyContentBundle({
    required this.metadata,
    required this.frontMatter,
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
      frontMatter: FrontMatter.fromJson(
        json['frontMatter'] as Map<String, dynamic>? ?? const {},
      ),
      studies: (json['studies'] as List<dynamic>? ?? [])
          .map((e) => BibleStudy.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}
