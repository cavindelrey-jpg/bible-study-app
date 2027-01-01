import 'package:bible_study_app/screens/onboarding_screen.dart';
import 'package:bible_study_app/screens/shell_screen.dart';
import 'package:bible_study_app/services/database_service.dart';
import 'package:bible_study_app/services/text_comparison_engine.dart';
import 'package:bible_study_app/state/app_state.dart';
import 'package:bible_study_app/theme/app_theme.dart';
import 'package:bible_study_app/widgets/diff_result_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('OnboardingScreen validates and submits display name',
      (tester) async {
    late DatabaseService db;
    late AppState appState;

    await tester.runAsync(() async {
      db = DatabaseService(
        databaseFactory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      await db.init();
      appState = AppState(databaseService: db);
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: OnboardingScreen(appState: appState),
      ),
    );

    expect(find.text('Welcome'), findsOneWidget);
    expect(find.text('Begin Studying'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Hannah');
    await tester.runAsync(() async {
      await tester.tap(find.text('Begin Studying'));
      await Future<void>.delayed(const Duration(milliseconds: 250));
    });
    await tester.pump(const Duration(milliseconds: 200));

    expect(appState.onboardingCompleted, isTrue);
    expect(appState.displayName, 'Hannah');

    await tester.runAsync(() async {
      await db.close();
    });
  });

  testWidgets('ShellScreen navigates across all 5 bottom tabs', (tester) async {
    late DatabaseService db;
    late AppState appState;

    await tester.runAsync(() async {
      db = DatabaseService(
        databaseFactory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      await db.init();
      appState = AppState(databaseService: db);
      await appState.completeOnboarding('Daniel');
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: ShellScreen(appState: appState),
      ),
    );

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Studies'), findsOneWidget);
    expect(find.text('Daily'), findsOneWidget);
    expect(find.text('Progress'), findsOneWidget);
    expect(find.text('Leaderboard'), findsOneWidget);

    await tester.tap(find.text('Studies'));
    await tester.pumpAndSettle();
    expect(find.text('Bible Studies'), findsWidgets);

    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('Per-Chapter Breakdown'), findsOneWidget);

    await tester.tap(find.text('Leaderboard'));
    await tester.pumpAndSettle();
    expect(find.text('Leaderboard'), findsWidgets);

    await tester.runAsync(() async {
      await db.close();
    });
  });

  testWidgets('DiffResultView renders accuracy, diff tokens, and original text',
      (tester) async {
    const engine = TextComparisonEngine();
    final result = engine.compare(
      expectedText: 'Be strong and of good courage.',
      actualText: 'Be strong and very brave.',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: DiffResultView(result: result),
          ),
        ),
      ),
    );

    expect(find.text('Word-by-Word Comparison'), findsOneWidget);
    expect(find.text('Authoritative Original Passage'), findsOneWidget);
    expect(find.text('Be strong and of good courage.'), findsOneWidget);
  });
}
