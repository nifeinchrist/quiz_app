import 'package:flutter/material.dart';
import '../data/beginner_comprehension_data.dart';
import '../progress_service.dart';
import '../widgets/quest_list_components.dart';

const _comprehensionColor = Color(0xFFE76F51);

String _difficultyLabel(int index, int count) {
  if (count <= 1) return 'Easy';
  final progress = index / (count - 1);
  if (progress < 0.25) return 'Easy';
  if (progress < 0.5) return 'Getting harder';
  if (progress < 0.75) return 'Hard';
  return 'Challenge';
}

IconData _passageIcon(String title) {
  if (title.contains('Garden')) return Icons.local_florist_rounded;
  if (title.contains('Library')) return Icons.local_library_rounded;
  if (title.contains('Pond')) return Icons.water_rounded;
  if (title.contains('Recycling')) return Icons.recycling_rounded;
  if (title.contains('Roman')) return Icons.account_balance_rounded;
  if (title.contains('Weather')) return Icons.cloud_rounded;
  if (title.contains('Magna')) return Icons.gavel_rounded;
  if (title.contains('Globe')) return Icons.theater_comedy_rounded;
  if (title.contains('Canal')) return Icons.directions_boat_rounded;
  if (title.contains('Vote')) return Icons.how_to_vote_rounded;
  if (title.contains('River')) return Icons.water_rounded;
  if (title.contains('Railway')) return Icons.train_rounded;
  if (title.contains('Honeybee')) return Icons.hive_rounded;
  if (title.contains('National Parks')) return Icons.park_rounded;
  return Icons.menu_book_rounded;
}

class ComprehensionScreen extends StatelessWidget {
  final String username;
  final String sectionTitle;
  final String sectionSubtitle;
  final Color accentColor;
  final Color pageColor;
  final List<ComprehensionPassage> passages;

  const ComprehensionScreen({
    super.key,
    required this.username,
    this.sectionTitle = 'Comprehension',
    this.sectionSubtitle =
        'Read the passage carefully, then answer the questions below it.',
    this.accentColor = _comprehensionColor,
    this.pageColor = const Color(0xFFFFF4EF),
    this.passages = ks1ComprehensionPassages,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageColor,
      appBar: AppBar(
        backgroundColor: accentColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          sectionTitle,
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
              pageColor,
              pageColor,
            ],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            QuestHeroBanner(
              accentColor: accentColor,
              eyebrow: 'Reading Quest',
              title: 'Choose a story, $username!',
              subtitle: sectionSubtitle,
              badgeIcon: Icons.menu_book_rounded,
              pills: const [
                QuestHeroPill(icon: Icons.quiz_rounded, label: 'MCQ + Theory'),
                QuestHeroPill(icon: Icons.star_rounded, label: 'Earn Stars'),
              ],
            ),
            const SizedBox(height: 18),
            ...List.generate(passages.length, (index) {
              final passage = passages[index];
              final difficulty = _difficultyLabel(index, passages.length);
              final diffColor = questDifficultyColor(index, passages.length);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: QuestSessionCard(
                  accentColor: accentColor,
                  difficultyColor: diffColor,
                  difficultyLabel: difficulty,
                  leadingIcon: _passageIcon(passage.title),
                  title: passage.title,
                  metaText:
                      '${passage.multipleChoiceQuestions.length} MCQ + ${passage.writtenQuestions.length} theory',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PassageQuizScreen(
                        passage: passage,
                        passageNumber: index + 1,
                        passageCount: passages.length,
                        username: username,
                        sectionTitle: sectionTitle,
                        accentColor: accentColor,
                        pageColor: pageColor,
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

class PassageQuizScreen extends StatefulWidget {
  final ComprehensionPassage passage;
  final int passageNumber;
  final int passageCount;
  final String username;
  final String sectionTitle;
  final Color accentColor;
  final Color pageColor;

  const PassageQuizScreen({
    super.key,
    required this.passage,
    required this.passageNumber,
    required this.passageCount,
    required this.username,
    this.sectionTitle = 'Comprehension',
    this.accentColor = _comprehensionColor,
    this.pageColor = const Color(0xFFFFF4EF),
  });

  @override
  State<PassageQuizScreen> createState() => _PassageQuizScreenState();
}

class _PassageQuizScreenState extends State<PassageQuizScreen> {
  late final List<TextEditingController> _writtenControllers;
  late final List<int?> _selectedAnswers;
  bool _submitted = false;

  int get _minimumWrittenWords {
    final base = widget.sectionTitle.contains('Advanced')
        ? 6
        : widget.sectionTitle.contains('KS2') ||
              widget.sectionTitle.contains('Intermediate')
        ? 4
        : 2;
    final progress = widget.passageCount <= 1
        ? 0.0
        : (widget.passageNumber - 1) / (widget.passageCount - 1);
    return base + (progress * 2).floor();
  }

  int get _score => List.generate(
    widget.passage.multipleChoiceQuestions.length,
    (index) =>
        _selectedAnswers[index] ==
            widget.passage.multipleChoiceQuestions[index].answerIndex
        ? 1
        : 0,
  ).fold(0, (total, point) => total + point);

  double get _writtenScore => List.generate(
    widget.passage.writtenQuestions.length,
    (index) => ProgressService.scoreWrittenAnswer(
      _writtenControllers[index].text,
      widget.passage.writtenQuestions[index].answer,
    ),
  ).fold(0.0, (total, point) => total + point);

  @override
  void initState() {
    super.initState();
    _writtenControllers = List.generate(
      widget.passage.writtenQuestions.length,
      (_) => TextEditingController(),
    );
    _selectedAnswers = List<int?>.filled(
      widget.passage.multipleChoiceQuestions.length,
      null,
    );
  }

  @override
  void dispose() {
    for (final controller in _writtenControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final hasUnansweredChoice = _selectedAnswers.any(
      (answer) => answer == null,
    );
    final hasUnansweredWritten = _writtenControllers.any(
      (controller) => controller.text.trim().isEmpty,
    );

    if (hasUnansweredChoice || hasUnansweredWritten) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please answer all questions before submitting.'),
        ),
      );
      return;
    }
    final insufficientAnswer = _writtenControllers.any((controller) {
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
            'Later passages require at least $_minimumWrittenWords words in each written answer.',
          ),
        ),
      );
      return;
    }

    await ProgressService.save(
      ProgressRecord(
        username: widget.username,
        section: widget.sectionTitle,
        activity: widget.passage.title,
        multipleChoiceScore: _score,
        multipleChoiceTotal: widget.passage.multipleChoiceQuestions.length,
        writtenScore: _writtenScore,
        writtenTotal: widget.passage.writtenQuestions.length,
        completedAt: DateTime.now(),
      ),
    );
    if (mounted) setState(() => _submitted = true);
  }

  @override
  Widget build(BuildContext context) {
    final passage = widget.passage;

    return Scaffold(
      backgroundColor: widget.pageColor,
      appBar: AppBar(
        backgroundColor: widget.accentColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          passage.title,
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
                  '${_selectedAnswers.where((a) => a != null).length}/${passage.multipleChoiceQuestions.length}',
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
              widget.pageColor,
              widget.pageColor,
            ],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildPassageCard(passage),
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
            ...List.generate(
              passage.multipleChoiceQuestions.length,
              (index) => _buildMultipleChoiceQuestion(
                index,
                passage.multipleChoiceQuestions[index],
              ),
            ),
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
            ...List.generate(
              passage.writtenQuestions.length,
              (index) =>
                  _buildWrittenQuestion(index, passage.writtenQuestions[index]),
            ),
            const SizedBox(height: 14),
            if (!_submitted)
              SizedBox(
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.check_circle_rounded),
                  label: const Text(
                    'SUBMIT ANSWERS',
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

  Widget _buildPassageCard(ComprehensionPassage passage) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: widget.accentColor.withValues(alpha: 0.22),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: widget.accentColor.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: widget.accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    _passageIcon(passage.title),
                    color: widget.accentColor,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    passage.title,
                    style: TextStyle(
                      color: widget.accentColor,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              passage.text,
              style: const TextStyle(
                fontSize: 16.5,
                height: 1.58,
                color: Color(0xFF2B2B2B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMultipleChoiceQuestion(
    int index,
    MultipleChoiceQuestion question,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${index + 1}. ${question.question}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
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
              Text(
                'Correct answer: ${question.options[question.answerIndex]}',
                style: TextStyle(
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildWrittenQuestion(int index, WrittenQuestion question) {
    final submittedAnswer = _writtenControllers[index].text.trim();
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
      margin: const EdgeInsets.only(bottom: 12),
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
            Text(
              '${index + 1}. ${question.question}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _writtenControllers[index],
              enabled: !_submitted,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Write your answer here',
                border: OutlineInputBorder(),
              ),
            ),
            if (_submitted) ...[
              const SizedBox(height: 10),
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
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResult() {
    final mcqTotal = widget.passage.multipleChoiceQuestions.length;
    final writtenTotal = widget.passage.writtenQuestions.length;
    final total = mcqTotal + writtenTotal;
    final score = _score + _writtenScore;
    final percentage = (score / total * 100).round();
    final stars = percentage == 100
        ? 3
        : percentage >= 70
        ? 2
        : score > 0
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
            percentage >= 70 ? 'Brilliant Reading!' : 'Passage Complete!',
            style: TextStyle(
              color: widget.accentColor,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$score / $total correct ($percentage%)',
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'MCQ: $_score / $mcqTotal   ·   Theory: $_writtenScore / $writtenTotal',
            textAlign: TextAlign.center,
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
            icon: const Icon(Icons.menu_book_rounded),
            label: const Text(
              'BACK TO STORIES',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
