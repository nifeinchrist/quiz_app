import 'dart:convert';
import 'dart:io';

import '../lib/data/advanced_listening_data.dart';
import '../lib/data/beginner_listening_data.dart';
import '../lib/data/intermediate_listening_data.dart';
import '../lib/data/spelling_data.dart';

void main() {
  final seen = <String>{};
  final texts = <String>[];

  void addText(String text) {
    final trimmed = text.trim();
    if (trimmed.isNotEmpty && seen.add(trimmed)) {
      texts.add(trimmed);
    }
  }

  final allListening = <ListeningExercise>[
    ...ks1ListeningExercises,
    ...ks2ListeningExercises,
    ...advancedListeningExercises,
  ];

  for (final exercise in allListening) {
    addText(exercise.passage);
    for (final question in exercise.questions) {
      addText(question.question);
    }
    for (final response in exercise.responseQuestions) {
      addText(response.question);
    }
  }

  final allSpellingSets = <SpellingWordSet>[
    ...beginnerSpellingSets,
    ...intermediateSpellingSets,
    ...advancedSpellingSets,
  ];

  for (final wordSet in allSpellingSets) {
    for (final word in wordSet.words) {
      addText('Listen carefully... The word is $word... Again, $word.');
      addText('Good try. Listen carefully. The word is $word.');
    }
  }

  addText('Brilliant spelling!');
  addText('Good try. Listen once more and have another go.');

  final outFile = File('tool/audio_texts.json');
  outFile.parent.createSync(recursive: true);
  outFile.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(texts));
  stdout.writeln('Exported ${texts.length} unique audio texts to ${outFile.path}');
}
