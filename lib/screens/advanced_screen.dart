import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../data/advanced_comprehension_data.dart';
import '../data/advanced_grammar_data.dart';
import '../data/advanced_listening_data.dart';
import '../data/spelling_data.dart';
import '../widgets/level_dashboard.dart';
import 'comprehension_screen.dart';
import 'grammar_screen.dart';
import 'listening_screen.dart';
import 'progress_screen.dart';
import 'spelling_screen.dart';

class AdvancedScreen extends StatelessWidget {
  final String username;

  const AdvancedScreen({super.key, required this.username});

  @override
  Widget build(BuildContext context) {
    return LevelDashboard(
      username: username,
      levelTitle: 'Advanced',
      ageGroupLabel: 'Years 5 & 6',
      tagline: 'Master tougher English challenges against the clock!',
      accentColor: const Color(0xFF5B4B8A),
      secondaryAccent: const Color(0xFF8E6FC8),
      backgroundColor: const Color(0xFFF3F0FF),
      heroIcon: Icons.workspace_premium_rounded,
      subjects: [
        LevelSubjectItem(
          title: 'Comprehension',
          subtitle: 'Analyse passages with 10 MCQs + 10 theory',
          icon: Icons.menu_book_rounded,
          color: const Color(0xFF5B4B8A),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ComprehensionScreen(
                username: username,
                sectionTitle: 'Advanced Comprehension',
                sectionSubtitle:
                    'British curriculum reading for Years 5 and 6: analyse the passage, then answer 10 MCQs and 10 theory questions.',
                accentColor: const Color(0xFF5B4B8A),
                pageColor: const Color(0xFFF3F0FF),
                passages: advancedComprehensionPassages.take(10).toList(),
              ),
            ),
          ),
        ),
        LevelSubjectItem(
          title: 'Grammar',
          subtitle: '10 tests of 20 British English questions',
          icon: Icons.edit_note_rounded,
          color: const Color(0xFF7B3FE4),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => GrammarScreen(
                username: username,
                keyStage: 'ADVANCED',
                title: 'Advanced Grammar',
                description:
                    'Choose from 10 tests of 20 British English grammar questions for Years 5 and 6.',
                accentColor: const Color(0xFF5B4B8A),
                backgroundColor: const Color(0xFFF3F0FF),
                tests: advancedGrammarTests,
              ),
            ),
          ),
        ),
        LevelSubjectItem(
          title: 'Listening Skills',
          subtitle: 'Audio passages with 10 MCQs + 10 theory',
          icon: Icons.headphones_rounded,
          color: const Color(0xFF3949AB),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ListeningScreen(
                username: username,
                keyStage: 'ADVANCED',
                title: 'Advanced Listening Skills',
                description:
                    'British curriculum listening for Years 5 and 6: hear each passage, then answer 10 MCQs and 10 theory questions.',
                accentColor: const Color(0xFF5B4B8A),
                backgroundColor: const Color(0xFFF3F0FF),
                exercises: advancedListeningExercises,
              ),
            ),
          ),
        ),
        LevelSubjectItem(
          title: 'Spelling',
          subtitle: 'High-speed spelling with zero hints on challenges',
          icon: Icons.timer_rounded,
          color: const Color(0xFFD81B60),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SpellingScreen(
                username: username,
                keyStage: 'ADVANCED',
                title: 'Advanced Spelling',
                accentColor: const Color(0xFF5B4B8A),
                backgroundColor: const Color(0xFFF3F0FF),
                sets: advancedSpellingSets,
              ),
            ),
          ),
        ),
        LevelSubjectItem(
          title: 'My Progress & Awards',
          subtitle: 'Track mastery scores and awards',
          icon: Icons.emoji_events_rounded,
          color: AppTheme.lemonGreen,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProgressScreen(
                username: username,
                keyStage: 'ADVANCED',
              ),
            ),
          ),
        ),
      ],
    );
  }
}
