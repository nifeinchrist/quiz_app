import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ProgressRecord {
  final String username;
  final String section;
  final String activity;
  final int multipleChoiceScore;
  final int multipleChoiceTotal;
  final double writtenScore;
  final int writtenTotal;
  final DateTime completedAt;

  const ProgressRecord({
    required this.username,
    required this.section,
    required this.activity,
    required this.multipleChoiceScore,
    required this.multipleChoiceTotal,
    required this.writtenScore,
    required this.writtenTotal,
    required this.completedAt,
  });

  double get score => multipleChoiceScore + writtenScore;
  int get total => multipleChoiceTotal + writtenTotal;
  int get percentage => total == 0 ? 0 : ((score / total) * 100).round();

  Map<String, dynamic> toJson() => {
    'username': username,
    'section': section,
    'activity': activity,
    'multipleChoiceScore': multipleChoiceScore,
    'multipleChoiceTotal': multipleChoiceTotal,
    'writtenScore': writtenScore,
    'writtenTotal': writtenTotal,
    'completedAt': completedAt.toIso8601String(),
  };

  factory ProgressRecord.fromJson(Map<String, dynamic> json) => ProgressRecord(
    username: json['username'] as String,
    section: json['section'] as String,
    activity: json['activity'] as String,
    multipleChoiceScore: json['multipleChoiceScore'] as int,
    multipleChoiceTotal: json['multipleChoiceTotal'] as int,
    writtenScore: (json['writtenScore'] as num).toDouble(),
    writtenTotal: json['writtenTotal'] as int,
    completedAt: DateTime.parse(json['completedAt'] as String),
  );
}

class ProgressService {
  static const _historyKey = 'ks1_progress_history';

  static Future<List<ProgressRecord>> load(String username) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(_historyKey) ?? [];
    return stored
        .map((item) => ProgressRecord.fromJson(jsonDecode(item)))
        .where((record) => record.username == username)
        .toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
  }

  static Future<void> save(ProgressRecord record) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(_historyKey) ?? [];
    stored.add(jsonEncode(record.toJson()));
    await prefs.setStringList(_historyKey, stored);
  }

  static double scoreWrittenAnswer(String submitted, String expected) {
    final normalizedSubmitted = _normalize(submitted);
    final normalizedExpected = _normalize(expected);
    if (normalizedSubmitted.isEmpty || normalizedExpected.isEmpty) return 0.0;

    if (normalizedSubmitted == normalizedExpected ||
        normalizedSubmitted.contains(normalizedExpected) ||
        normalizedExpected.contains(normalizedSubmitted)) {
      return 1.0;
    }

    if (normalizedExpected.contains('answers may vary')) {
      final submittedWords = _words(submitted);
      final hasReasonMarker =
          submittedWords.contains('because') ||
          submittedWords.contains('since') ||
          submittedWords.contains('reason') ||
          submitted.toLowerCase().contains('so ') ||
          submitted.toLowerCase().contains(' due ');
      if (submittedWords.length >= 3 && hasReasonMarker) return 1.0;
      if (submittedWords.length >= 2 && hasReasonMarker) return 0.5;
      return 0.0;
    }

    final candidates = _alternativeAnswers(normalizedExpected);
    for (final candidate in candidates) {
      final submittedWords = _words(submitted);
      final candidateWords = _words(candidate);
      if (candidateWords.isEmpty) continue;

      final matches = candidateWords.where(submittedWords.contains).length;
      if (matches >= candidateWords.length) return 1.0;
      if (candidateWords.length >= 2 &&
          matches >= (candidateWords.length * 0.5).ceil()) {
        return 0.5;
      }
      if (candidateWords.length == 1 && matches == 1) return 1.0;
    }

    return 0.0;
  }

  static String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r"['\u2019]s\b"), '')
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static Set<String> _words(String value) {
    return _normalize(value)
        .split(' ')
        .where((word) => word.isNotEmpty && !_stopWords.contains(word))
        .map(_canonicalWord)
        .toSet();
  }

  static List<String> _alternativeAnswers(String normalizedExpected) {
    final alternatives = normalizedExpected
        .split(RegExp(r'\s+or\s+|\s*/\s*|;\s*'))
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList();
    return alternatives.isEmpty ? [normalizedExpected] : alternatives;
  }

  static String _canonicalWord(String word) {
    final synonym = _wordSynonyms[word];
    if (synonym != null) return synonym;

    if (word.length > 4 && word.endsWith('ies')) {
      return '${word.substring(0, word.length - 3)}y';
    }
    if (word.length > 4 && word.endsWith('sses')) {
      return word.substring(0, word.length - 2);
    }
    if (word.length > 3 && word.endsWith('es')) {
      return word.substring(0, word.length - 2);
    }
    if (word.length > 3 && word.endsWith('s')) {
      return word.substring(0, word.length - 1);
    }
    if (word.length > 5 && word.endsWith('ing')) {
      return word.substring(0, word.length - 3);
    }
    if (word.length > 4 && word.endsWith('ed')) {
      return word.substring(0, word.length - 2);
    }
    return word;
  }

  static const _stopWords = {
    'a',
    'an',
    'and',
    'are',
    'as',
    'at',
    'be',
    'been',
    'but',
    'by',
    'for',
    'from',
    'has',
    'have',
    'he',
    'her',
    'his',
    'in',
    'is',
    'it',
    'its',
    'of',
    'on',
    'or',
    'she',
    'the',
    'their',
    'them',
    'then',
    'they',
    'this',
    'to',
    'was',
    'were',
    'with',
    'you',
  };

  static const _wordSynonyms = {
    'rainfall': 'rain',
    'precipitation': 'rain',
    'aid': 'help',
    'assist': 'help',
    'assistance': 'help',
    'support': 'help',
    'quickly': 'fast',
    'rapidly': 'fast',
    'child': 'kid',
    'children': 'kid',
  };
}
