import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../data/intermediate_comprehension_data.dart';
import '../data/intermediate_grammar_data.dart';
import '../data/intermediate_listening_data.dart';
import '../data/spelling_data.dart';
import '../widgets/level_dashboard.dart';
import 'comprehension_screen.dart';
import 'grammar_screen.dart';
import 'listening_screen.dart';
import 'progress_screen.dart';
import 'spelling_screen.dart';

class KeyStage2Screen extends StatelessWidget {
  final String username;

  const KeyStage2Screen({super.key, required this.username});

  @override
  Widget build(BuildContext context) {
    return LevelDashboard(
      username: username,
      levelTitle: 'Intermediate',
      ageGroupLabel: 'Years 3 & 4',
      tagline: 'Level up with tougher quests and faster timers!',
      accentColor: const Color(0xFF00796B),
      secondaryAccent: const Color(0xFF26A69A),
      backgroundColor: const Color(0xFFEFFAF8),
      heroIcon: Icons.rocket_launch_rounded,
      subjects: [
        LevelSubjectItem(
          title: 'Comprehension',
          subtitle: 'Challenge yourself with British texts',
          icon: Icons.menu_book_rounded,
          color: const Color(0xFF00897B),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ComprehensionScreen(
                username: username,
                sectionTitle: 'KS2 Comprehension',
                sectionSubtitle:
                    'Challenge yourself with British texts for Years 3 and 4.',
                accentColor: const Color(0xFF00796B),
                pageColor: const Color(0xFFEFFAF8),
                passages: ks2ComprehensionPassages.take(10).toList(),
              ),
            ),
          ),
        ),
        LevelSubjectItem(
          title: 'Grammar',
          subtitle: '15-question timed grammar challenges',
          icon: Icons.edit_note_rounded,
          color: AppTheme.primaryOrange,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => GrammarScreen(
                username: username,
                keyStage: 'KS2',
                title: 'Intermediate Grammar',
                description:
                    'Choose a 15-question grammar test for Years 3 and 4.',
                accentColor: const Color(0xFF00796B),
                backgroundColor: const Color(0xFFEFFAF8),
                tests: ks2GrammarTests,
              ),
            ),
          ),
        ),
        LevelSubjectItem(
          title: 'Listening Skills',
          subtitle: '10 MCQs + 5 theory questions per passage',
          icon: Icons.headphones_rounded,
          color: const Color(0xFF1E88E5),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ListeningScreen(
                username: username,
                keyStage: 'KS2',
                title: 'Intermediate Listening Skills',
                description:
                    'Listen to British-context passages and answer 10 MCQs plus 5 theory questions.',
                accentColor: const Color(0xFF00796B),
                backgroundColor: const Color(0xFFEFFAF8),
                exercises: ks2ListeningExercises,
              ),
            ),
          ),
        ),
        LevelSubjectItem(
          title: 'Spelling',
          subtitle: 'Beat the clock with harder word sets',
          icon: Icons.timer_rounded,
          color: AppTheme.darkOrange,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SpellingScreen(
                username: username,
                keyStage: 'KS2',
                title: 'Intermediate Spelling',
                accentColor: const Color(0xFF00796B),
                backgroundColor: const Color(0xFFEFFAF8),
                sets: intermediateSpellingSets,
              ),
            ),
          ),
        ),
        LevelSubjectItem(
          title: 'My Progress & Awards',
          subtitle: 'View your trophies, streaks, and scores',
          icon: Icons.workspace_premium_rounded,
          color: AppTheme.lemonGreen,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProgressScreen(username: username, keyStage: 'KS2'),
            ),
          ),
        ),
      ],
    );
  }
}
