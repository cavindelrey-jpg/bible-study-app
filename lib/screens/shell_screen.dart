import 'package:flutter/material.dart';
import '../state/app_state.dart';
import 'daily_quiz_screen.dart';
import 'home_screen.dart';
import 'leaderboard_screen.dart';
import 'progress_screen.dart';
import 'studies_screen.dart';

class ShellScreen extends StatefulWidget {
  final AppState appState;

  const ShellScreen({
    super.key,
    required this.appState,
  });

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _selectedIndex = 0;

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        appState: widget.appState,
        onNavigateTab: _selectTab,
      ),
      StudiesScreen(appState: widget.appState),
      DailyQuizScreen(appState: widget.appState),
      ProgressScreen(appState: widget.appState),
      LeaderboardScreen(appState: widget.appState),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Studies',
          ),
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today),
            label: 'Daily',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Progress',
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events),
            label: 'Leaderboard',
          ),
        ],
      ),
    );
  }
}
