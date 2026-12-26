import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../data/spelling_data.dart';
import '../widgets/level_dashboard.dart';
import 'comprehension_screen.dart';
import 'grammar_screen.dart';
import 'listening_screen.dart';
import 'progress_screen.dart';
import 'spelling_screen.dart';

class KeyStage1Screen extends StatelessWidget {
  final String username;

  const KeyStage1Screen({super.key, required this.username});

  @override
  Widget build(BuildContext context) {
    return LevelDashboard(
      username: username,
      levelTitle: 'Beginner',
      ageGroupLabel: 'Years 1 & 2',
      tagline: 'Play, listen, spell, and earn bright stars!',
      accentColor: AppTheme.darkOrange,
      secondaryAccent: AppTheme.primaryOrange,
      backgroundColor: AppTheme.veryLightOrange,
      heroIcon: Icons.auto_awesome_rounded,
      subjects: [
        LevelSubjectItem(
          title: 'Comprehension',
          subtitle: 'Fun stories & reading questions',
          icon: Icons.menu_book_rounded,
          color: const Color(0xFFFF7043),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ComprehensionScreen(username: username),
            ),
          ),
        ),
        LevelSubjectItem(
          title: 'Grammar',
          subtitle: 'Timed quizzes to sharpen your English',
          icon: Icons.edit_note_rounded,
          color: const Color(0xFFFF9800),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => GrammarScreen(username: username),
            ),
          ),
        ),
        LevelSubjectItem(
          title: 'Listening Skills',
          subtitle: 'Hear stories and test your ears',
          icon: Icons.headphones_rounded,
          color: const Color(0xFF26A69A),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ListeningScreen(username: username),
            ),
          ),
        ),
        LevelSubjectItem(
          title: 'Spelling',
          subtitle: 'Timed word quest with streaks & speed stars',
          icon: Icons.timer_rounded,
          color: const Color(0xFFD95F02),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SpellingScreen(
                username: username,
                keyStage: 'KS1',
                title: 'Beginner Spelling',
                accentColor: AppTheme.darkOrange,
                backgroundColor: AppTheme.veryLightOrange,
                sets: beginnerSpellingSets,
              ),
            ),
          ),
        ),
        LevelSubjectItem(
          title: 'My Progress',
          subtitle: 'See your scores and achievements',
          icon: Icons.insights_rounded,
          color: AppTheme.lemonGreen,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProgressScreen(username: username, keyStage: 'KS1'),
            ),
          ),
        ),
      ],
    );
  }
}
