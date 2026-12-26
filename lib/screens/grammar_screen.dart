import 'package:flutter/material.dart';
import 'dart:async';
import '../data/beginner_grammar_data.dart';
import '../progress_service.dart';
import '../widgets/quest_list_components.dart';

const _grammarColor = Color(0xFFE09F3E);

String _difficultyLabel(int index, int count) {
  if (count <= 1) return 'Easy';
  final progress = index / (count - 1);
  if (progress < 0.25) return 'Easy';
  if (progress < 0.5) return 'Getting harder';
  if (progress < 0.75) return 'Hard';
  return 'Challenge';
}

class GrammarScreen extends StatefulWidget {
  final String username;
  final String keyStage;
  final String title;
  final String description;
  final Color accentColor;
  final Color backgroundColor;
  final List<List<GrammarQuestion>> tests;

  const GrammarScreen({
    super.key,
    required this.username,
    this.keyStage = 'KS1',
    this.title = 'Beginner Grammar',
    this.description = 'Select a test for Years 1 and 2.',
    this.accentColor = _grammarColor,
    this.backgroundColor = const Color(0xFFFFF8E8),
    this.tests = ks1GrammarTests,
  });

  @override
  State<GrammarScreen> createState() => _GrammarScreenState();
}

class _GrammarScreenState extends State<GrammarScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.backgroundColor,
      appBar: AppBar(
        backgroundColor: widget.accentColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              widget.accentColor.withValues(alpha: 0.12),
              widget.backgroundColor,
              widget.backgroundColor,
            ],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            QuestHeroBanner(
              accentColor: widget.accentColor,
              eyebrow: 'Timed Grammar Quest',
              title: 'Ready, ${widget.username}?',
              subtitle: widget.description,
              badgeIcon: Icons.edit_note_rounded,
              pills: const [
                QuestHeroPill(icon: Icons.timer_rounded, label: 'Timed Tests'),
                QuestHeroPill(icon: Icons.trending_up_rounded, label: 'Level Up'),
              ],
            ),
            const SizedBox(height: 18),
            ...List.generate(widget.tests.length, (index) {
              final testNumber = index + 1;
              final difficulty = _difficultyLabel(index, widget.tests.length);
              final diffColor =
                  questDifficultyColor(index, widget.tests.length);
              final qCount = widget.tests[index].length;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: QuestSessionCard(
                  accentColor: widget.accentColor,
                  difficultyColor: diffColor,
                  difficultyLabel: difficulty,
                  stageNumber: testNumber,
                  title: 'Grammar Test $testNumber',
                  metaText: '$qCount questions',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GrammarTestScreen(
                        username: widget.username,
                        testNumber: testNumber,
                        keyStage: widget.keyStage,
                        title: widget.title,
                        accentColor: widget.accentColor,
                        backgroundColor: widget.backgroundColor,
                        tests: widget.tests,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class GrammarTestScreen extends StatefulWidget {
  final String username;
  final int testNumber;
  final String keyStage;
  final String title;
  final Color accentColor;
  final Color backgroundColor;
  final List<List<GrammarQuestion>> tests;

  const GrammarTestScreen({
    super.key,
    required this.username,
    required this.testNumber,
    this.keyStage = 'KS1',
    this.title = 'Beginner Grammar',
    this.accentColor = _grammarColor,
    this.backgroundColor = const Color(0xFFFFF8E8),
    this.tests = ks1GrammarTests,
  });

  @override
  State<GrammarTestScreen> createState() => _GrammarTestScreenState();
}

class _GrammarTestScreenState extends State<GrammarTestScreen> {
  late final List<int?> _selectedAnswers;
  bool _submitted = false;
  Timer? _timer;
  late int _secondsRemaining;

  List<GrammarQuestion> get _questions => widget.tests[widget.testNumber - 1];

  int get _timeLimit {
    final secondsPerQuestion = widget.keyStage == 'KS1'
        ? 75
        : widget.keyStage == 'KS2'
        ? 55
        : 40;
    final testCount = widget.tests.length;
    final progress = testCount <= 1
        ? 0.0
        : (widget.testNumber - 1) / (testCount - 1);
    final baseLimit = _questions.length * secondsPerQuestion;
    return (baseLimit * (1 - progress * 0.25)).round();
  }

  @override
  void initState() {
    super.initState();
    _selectedAnswers = List<int?>.filled(_questions.length, null);
    _secondsRemaining = _timeLimit;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _submitted) return;
      setState(() {
        if (_secondsRemaining > 0) {
          _secondsRemaining--;
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_secondsRemaining == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Time has ended. Restart this test to try again.'),
        ),
      );
      return;
    }
    if (_selectedAnswers.any((answer) => answer == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please answer all questions before submitting.'),
        ),
      );
      return;
    }

    await ProgressService.save(
      ProgressRecord(
        username: widget.username,
        section: widget.keyStage,
        activity: '${widget.title} Test ${widget.testNumber}',
        multipleChoiceScore: _score,
        multipleChoiceTotal: _questions.length,
        writtenScore: 0.0,
        writtenTotal: 0,
        completedAt: DateTime.now(),
      ),
    );
    if (mounted) setState(() => _submitted = true);
  }

  int get _score => List.generate(_questions.length, (index) {
    return _selectedAnswers[index] == _questions[index].answerIndex ? 1 : 0;
  }).fold(0, (total, point) => total + point);

  String get _timeText {
    final minutes = _secondsRemaining ~/ 60;
    final seconds = _secondsRemaining % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.backgroundColor,
      appBar: AppBar(
        backgroundColor: widget.accentColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (!_submitted)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _secondsRemaining <= 60
                        ? Colors.red.shade600
                        : Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.timer_rounded, size: 15),
                      const SizedBox(width: 4),
                      Text(
                        _timeText,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              widget.accentColor.withValues(alpha: 0.12),
              widget.backgroundColor,
              widget.backgroundColor,
            ],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: widget.accentColor.withValues(alpha: 0.20),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: widget.accentColor.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Grammar Test ${widget.testNumber}',
                          style: TextStyle(
                            color: widget.accentColor,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: widget.accentColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          '${_selectedAnswers.where((a) => a != null).length}/${_questions.length}',
                          style: TextStyle(
                            color: widget.accentColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Choose the best answer for each question.',
                    style: TextStyle(fontSize: 14, color: Colors.black54),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: _questions.isEmpty
                          ? 0
                          : _selectedAnswers.where((a) => a != null).length /
                                _questions.length,
                      minHeight: 9,
                      color: widget.accentColor,
                      backgroundColor: widget.accentColor.withValues(
                        alpha: 0.14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            ...List.generate(
              _questions.length,
              (index) => _buildQuestion(index, _questions[index]),
            ),
            const SizedBox(height: 8),
            if (!_submitted)
              SizedBox(
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.check_circle_rounded),
                  label: const Text(
                    'SUBMIT EXERCISE',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.accentColor,
                    foregroundColor: Colors.white,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
              )
            else
              _buildResult(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestion(int index, GrammarQuestion question) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${index + 1}. ${question.question}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            RadioGroup<int>(
              groupValue: _selectedAnswers[index],
              onChanged: (value) {
                if (!_submitted) {
                  setState(() => _selectedAnswers[index] = value);
                }
              },
              child: Column(
                children: List.generate(question.options.length, (optionIndex) {
                  final isCorrect = optionIndex == question.answerIndex;
                  final isSelected = _selectedAnswers[index] == optionIndex;
                  return ListTile(
                    leading: Radio<int>(value: optionIndex),
                    title: Text(question.options[optionIndex]),
                    dense: true,
                    trailing: _submitted && (isCorrect || isSelected)
                        ? Icon(
                            isCorrect
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                            color: isCorrect ? Colors.green : Colors.red,
                          )
                        : null,
                    tileColor: _submitted && (isCorrect || isSelected)
                        ? (isCorrect
                              ? Colors.green.shade50
                              : Colors.red.shade50)
                        : null,
                  );
                }),
              ),
            ),
            if (_submitted)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Correct answer: ${question.options[question.answerIndex]}',
                  style: TextStyle(
                    color: Colors.black87,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildResult() {
    final percentage = (_score / _questions.length * 100).round();
    final stars = percentage == 100
        ? 3
        : percentage >= 70
        ? 2
        : _score > 0
        ? 1
        : 0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: widget.accentColor, width: 2),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: widget.accentColor.withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.amber.withValues(alpha: 0.18),
            ),
            child: Icon(
              Icons.emoji_events_rounded,
              color: Colors.amber.shade700,
              size: 50,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              3,
              (i) => Icon(
                i < stars ? Icons.star_rounded : Icons.star_border_rounded,
                color: i < stars ? Colors.amber.shade600 : Colors.grey.shade300,
                size: i == 1 ? 36 : 28,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            percentage >= 70 ? 'Awesome Grammar!' : 'Exercise Complete!',
            style: TextStyle(
              color: widget.accentColor,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$_score / ${_questions.length} correct ($percentage%)',
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context),
            style: FilledButton.styleFrom(
              backgroundColor: widget.accentColor,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.map_rounded),
            label: const Text(
              'BACK TO TESTS',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
