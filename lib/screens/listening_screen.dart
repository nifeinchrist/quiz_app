import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../data/beginner_listening_data.dart';
import '../progress_service.dart';
import '../services/british_voice_service.dart';
import '../widgets/quest_list_components.dart';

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
        elevation: 0,
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              accentColor.withValues(alpha: 0.12),
              backgroundColor,
              backgroundColor,
            ],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            QuestHeroBanner(
              accentColor: accentColor,
              eyebrow: 'Listening Quest',
              title: 'Tune in, $username!',
              subtitle: description,
              badgeIcon: Icons.headphones_rounded,
              pills: const [
                QuestHeroPill(icon: Icons.volume_up_rounded, label: 'Audio Story'),
                QuestHeroPill(icon: Icons.star_rounded, label: 'Earn Stars'),
              ],
            ),
            const SizedBox(height: 18),
            ...List.generate(exercises.length, (index) {
              final exerciseNumber = index + 1;
              final difficulty = _difficultyLabel(index, exercises.length);
              final diffColor = questDifficultyColor(index, exercises.length);
              final ex = exercises[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: QuestSessionCard(
                  accentColor: accentColor,
                  difficultyColor: diffColor,
                  difficultyLabel: difficulty,
                  stageNumber: exerciseNumber,
                  title: 'Listening Exercise $exerciseNumber',
                  metaText: ex.title,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ListeningExerciseScreen(
                        exercise: ex,
                        username: username,
                        exerciseNumber: exerciseNumber,
                        keyStage: keyStage,
                        title: title,
                        accentColor: accentColor,
                        backgroundColor: backgroundColor,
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
        elevation: 0,
        title: Text(
          'Exercise ${widget.exerciseNumber}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_selectedAnswers.where((a) => a != null).length}/${exercise.questions.length}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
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
            _buildPassageCard(exercise),
            const SizedBox(height: 20),
            Text(
              'Multiple-choice questions',
              style: TextStyle(
                color: widget.accentColor,
                fontSize: 20,
                fontWeight: FontWeight.w900,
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
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            ...List.generate(exercise.responseQuestions.length, (index) {
              return _buildResponseQuestion(
                index,
                exercise.responseQuestions[index],
              );
            }),
            const SizedBox(height: 14),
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

  Widget _buildPassageCard(ListeningExercise exercise) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: widget.accentColor.withValues(alpha: 0.20),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: widget.accentColor.withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          children: [
            GestureDetector(
              onTap: () => _speak(exercise.passage),
              child: Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      widget.accentColor,
                      Color.lerp(widget.accentColor, Colors.tealAccent, 0.25) ??
                          widget.accentColor,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: widget.accentColor.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.volume_up_rounded,
                  size: 42,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              exercise.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: Color(0xFF222222),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Tap to listen carefully to the audio passage.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: Colors.black54),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => _speak(exercise.passage),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text(
                'PLAY PASSAGE',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: widget.accentColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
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
            percentage >= 70 ? 'Super Listening!' : 'Exercise Complete!',
            style: TextStyle(
              color: widget.accentColor,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$_score / $total correct ($percentage%)',
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'MCQ: $_multipleChoiceScore / ${widget.exercise.questions.length}   ·   Theory: $_writtenScore / ${widget.exercise.responseQuestions.length}',
            style: const TextStyle(
              color: Colors.black54,
              fontWeight: FontWeight.w600,
            ),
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
            icon: const Icon(Icons.headphones_rounded),
            label: const Text(
              'BACK TO EXERCISES',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
