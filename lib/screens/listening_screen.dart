import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../data/beginner_listening_data.dart';
import '../progress_service.dart';
import '../services/british_voice_service.dart';

const _listeningColor = Color(0xFF2A9D8F);

String _difficultyLabel(int index, int count) {
  if (count <= 1) return 'Easy';
  final progress = index / (count - 1);
  if (progress < 0.25) return 'Easy';
  if (progress < 0.5) return 'Getting harder';
  if (progress < 0.75) return 'Hard';
  return 'Challenge';
}

class ListeningScreen extends StatelessWidget {
  final String username;
  final String keyStage;
  final String title;
  final String description;
  final Color accentColor;
  final Color backgroundColor;
  final List<ListeningExercise> exercises;

  const ListeningScreen({
    super.key,
    required this.username,
    this.keyStage = 'KS1',
    this.title = 'Beginner Listening Skills',
    this.description =
        'Years 1 and 2: listen carefully, then answer in writing.',
    this.accentColor = _listeningColor,
    this.backgroundColor = const Color(0xFFEFFAF7),
    this.exercises = ks1ListeningExercises,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: accentColor,
        foregroundColor: Colors.white,
        title: Text(title),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Choose a listening exercise, $username',
            style: TextStyle(
              color: accentColor,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(fontSize: 16, color: Colors.black54),
          ),
          const SizedBox(height: 20),
          ...List.generate(exercises.length, (index) {
            final exerciseNumber = index + 1;
            final difficulty = _difficultyLabel(index, exercises.length);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SizedBox(
                height: 66,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ListeningExerciseScreen(
                        exercise: exercises[index],
                        username: username,
                        exerciseNumber: exerciseNumber,
                        keyStage: keyStage,
                        title: title,
                        accentColor: accentColor,
                        backgroundColor: backgroundColor,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.headphones_rounded),
                  label: Text(
                    'Exercise $exerciseNumber  ·  $difficulty',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class ListeningExerciseScreen extends StatefulWidget {
  final ListeningExercise exercise;
  final int exerciseNumber;
  final String username;
  final String keyStage;
  final String title;
  final Color accentColor;
  final Color backgroundColor;

  const ListeningExerciseScreen({
    super.key,
    required this.exercise,
    required this.exerciseNumber,
    required this.username,
    this.keyStage = 'KS1',
    this.title = 'Beginner Listening Skills',
    this.accentColor = _listeningColor,
    this.backgroundColor = const Color(0xFFEFFAF7),
  });

  @override
  State<ListeningExerciseScreen> createState() =>
      _ListeningExerciseScreenState();
}

class _ListeningExerciseScreenState extends State<ListeningExerciseScreen> {
  final BritishVoiceService _voiceService = BritishVoiceService();
  late final List<int?> _selectedAnswers;
  late final List<TextEditingController> _responseControllers;
  bool _submitted = false;

  double get _speechRate {
    final count = 10;
    final progress = (widget.exerciseNumber - 1) / (count - 1);
    return BritishVoiceService.listeningSpeechRate + (progress * 0.15);
  }

  int get _minimumWrittenWords {
    final base = widget.keyStage == 'KS1'
        ? 2
        : widget.keyStage == 'KS2'
        ? 4
        : 6;
    final progress = (widget.exerciseNumber - 1) / 9;
    return base + (progress * 2).floor();
  }

  @override
  void initState() {
    super.initState();
    _selectedAnswers = List<int?>.filled(
      widget.exercise.questions.length,
      null,
    );
    _responseControllers = List.generate(
      widget.exercise.responseQuestions.length,
      (_) => TextEditingController(),
    );
    _voiceService.ensureConfigured(speechRate: _speechRate);
    if (!kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _speak(widget.exercise.passage);
      });
    }
  }

  @override
  void dispose() {
    _voiceService.dispose();
    for (final controller in _responseControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _speak(String text) async {
    await _voiceService.ensureConfigured(speechRate: _speechRate);
    if (!mounted) return;
    await _voiceService.speak(text, speechRate: _speechRate);
  }

  Future<void> _submit() async {
    if (_selectedAnswers.any((answer) => answer == null) ||
        _responseControllers.any(
          (controller) => controller.text.trim().isEmpty,
        )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please answer every question before submitting.'),
        ),
      );
      return;
    }
    final insufficientAnswer = _responseControllers.any((controller) {
      final wordCount = controller.text
          .trim()
          .split(RegExp(r'\s+'))
          .where((word) => word.isNotEmpty)
          .length;
      return wordCount < _minimumWrittenWords;
    });
    if (insufficientAnswer) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Later exercises require at least $_minimumWrittenWords words in each written answer.',
          ),
        ),
      );
      return;
    }
    await ProgressService.save(
      ProgressRecord(
        username: widget.username,
        section: widget.keyStage,
        activity: '${widget.title} | ${widget.exercise.title}',
        multipleChoiceScore: _multipleChoiceScore,
        multipleChoiceTotal: widget.exercise.questions.length,
        writtenScore: _writtenScore,
        writtenTotal: widget.exercise.responseQuestions.length,
        completedAt: DateTime.now(),
      ),
    );
    if (mounted) setState(() => _submitted = true);
  }

  int get _multipleChoiceScore =>
      List.generate(widget.exercise.questions.length, (index) {
        return _selectedAnswers[index] ==
                widget.exercise.questions[index].answerIndex
            ? 1
            : 0;
      }).fold(0, (total, point) => total + point);

  double get _writtenScore =>
      List.generate(widget.exercise.responseQuestions.length, (index) {
        final response = widget.exercise.responseQuestions[index];
        return ProgressService.scoreWrittenAnswer(
          _responseControllers[index].text,
          response.answer,
        );
      }).fold(0.0, (total, point) => total + point);

  double get _score => _multipleChoiceScore + _writtenScore;

  @override
  Widget build(BuildContext context) {
    final exercise = widget.exercise;
    return Scaffold(
      backgroundColor: widget.backgroundColor,
      appBar: AppBar(
        backgroundColor: widget.accentColor,
        foregroundColor: Colors.white,
        title: Text('${widget.title} | Exercise ${widget.exerciseNumber}'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildPassageCard(exercise),
          const SizedBox(height: 20),
          Text(
            'Multiple-choice questions',
            style: TextStyle(
              color: widget.accentColor,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          ...List.generate(exercise.questions.length, (index) {
            return _buildQuestion(index, exercise.questions[index]);
          }),
          const SizedBox(height: 14),
          Text(
            'Written questions',
            style: TextStyle(
              color: widget.accentColor,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          ...List.generate(exercise.responseQuestions.length, (index) {
            return _buildResponseQuestion(
              index,
              exercise.responseQuestions[index],
            );
          }),
          const SizedBox(height: 8),
          if (!_submitted)
            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: const Text(
                  'SUBMIT EXERCISE',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.accentColor,
                  foregroundColor: Colors.white,
                ),
              ),
            )
          else
            _buildResult(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildPassageCard(ListeningExercise exercise) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
        child: Center(
          child: IconButton(
            onPressed: () => _speak(exercise.passage),
            icon: const Icon(Icons.volume_up_rounded),
            iconSize: 64,
            color: widget.accentColor,
            tooltip: 'Replay passage',
          ),
        ),
      ),
    );
  }

  Widget _buildQuestion(int index, ListeningQuestion question) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    '${index + 1}. ${question.question}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _speak(question.question),
                  icon: const Icon(Icons.volume_up_rounded),
                  tooltip: 'Play question',
                ),
              ],
            ),
            const Text(
              'Choose the correct answer:',
              style: TextStyle(color: Colors.black54),
            ),
            RadioGroup<int>(
              groupValue: _selectedAnswers[index],
              onChanged: (value) {
                if (!_submitted && value != null) {
                  setState(() {
                    _selectedAnswers[index] = value;
                  });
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
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Correct answer: ${question.options[question.answerIndex]}',
                  style: const TextStyle(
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

  Widget _buildResponseQuestion(int index, ListeningResponseQuestion question) {
    final submittedAnswer = _responseControllers[index].text.trim();
    final mark = _submitted
        ? ProgressService.scoreWrittenAnswer(submittedAnswer, question.answer)
        : 0.0;
    final isCorrect = mark == 1.0;
    final isPartial = mark == 0.5;
    final resultColor = isCorrect
        ? Colors.green
        : isPartial
        ? Colors.orange
        : Colors.red;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      color: _submitted
          ? (isCorrect
                ? Colors.green.shade50
                : isPartial
                ? Colors.orange.shade50
                : Colors.red.shade50)
          : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: _submitted
            ? BorderSide(color: resultColor, width: 2)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    '${index + 1}. ${question.question}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _speak(question.question),
                  icon: const Icon(Icons.volume_up_rounded),
                  tooltip: 'Play question',
                ),
              ],
            ),
            TextField(
              controller: _responseControllers[index],
              enabled: !_submitted,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Written answer',
                border: const OutlineInputBorder(),
              ),
            ),
            if (_submitted)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isCorrect
                            ? Colors.green.shade100
                            : isPartial
                            ? Colors.orange.shade100
                            : Colors.red.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isCorrect
                                ? Icons.check_circle_rounded
                                : isPartial
                                ? Icons.star_half_rounded
                                : Icons.cancel_rounded,
                            color: resultColor,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isCorrect
                                ? 'Correct answer'
                                : isPartial
                                ? 'Half mark'
                                : 'Wrong answer',
                            style: TextStyle(
                              color: isCorrect
                                  ? Colors.green.shade800
                                  : isPartial
                                  ? Colors.orange.shade900
                                  : Colors.red.shade800,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your answer: $submittedAnswer',
                      style: const TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Suggested answer: ${question.answer}',
                      style: const TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildResult() {
    final total =
        widget.exercise.questions.length +
        widget.exercise.responseQuestions.length;
    final percentage = (_score / total * 100).round();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: widget.accentColor, width: 2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(Icons.emoji_events_rounded, color: Colors.amber, size: 52),
          const SizedBox(height: 8),
          Text(
            'Exercise Result',
            style: TextStyle(
              color: widget.accentColor,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$_score / $total correct ($percentage%)',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'MCQ: $_multipleChoiceScore / ${widget.exercise.questions.length}    Theory: $_writtenScore / ${widget.exercise.responseQuestions.length}',
            style: TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }
}
