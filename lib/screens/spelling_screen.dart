import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../data/spelling_data.dart';
import '../progress_service.dart';

class SpellingScreen extends StatelessWidget {
  final String username;
  final String keyStage;
  final String title;
  final Color accentColor;
  final Color backgroundColor;
  final List<SpellingWordSet> sets;

  const SpellingScreen({
    super.key,
    required this.username,
    required this.keyStage,
    required this.title,
    required this.accentColor,
    required this.backgroundColor,
    required this.sets,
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
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [accentColor, accentColor.withValues(alpha: 0.72)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SPELLING QUEST',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Build your streak and collect star power!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.white,
                  child: Icon(
                    Icons.emoji_events_rounded,
                    color: Colors.amber,
                    size: 34,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Choose a word adventure, $username!',
            style: TextStyle(
              color: accentColor,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Listen to each word and type the spelling.',
            style: TextStyle(fontSize: 16, color: Colors.black54),
          ),
          const SizedBox(height: 20),
          ...sets.map(
            (set) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SizedBox(
                height: 68,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _SpellingGameScreen(
                        username: username,
                        keyStage: keyStage,
                        levelTitle: title,
                        accentColor: accentColor,
                        backgroundColor: backgroundColor,
                        wordSet: set,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: Text(
                    '${set.title}  ·  ${set.words.length} words',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpellingGameScreen extends StatefulWidget {
  final String username;
  final String keyStage;
  final String levelTitle;
  final Color accentColor;
  final Color backgroundColor;
  final SpellingWordSet wordSet;

  const _SpellingGameScreen({
    required this.username,
    required this.keyStage,
    required this.levelTitle,
    required this.accentColor,
    required this.backgroundColor,
    required this.wordSet,
  });

  @override
  State<_SpellingGameScreen> createState() => _SpellingGameScreenState();
}

class _SpellingGameScreenState extends State<_SpellingGameScreen> {
  static const _femaleVoiceClues = [
    'female',
    'woman',
    'girl',
    'hazel',
    'susan',
    'libby',
    'amy',
    'kate',
    'alice',
    'emma',
    'samantha',
    'en-gb-x-gba',
  ];

  final FlutterTts _tts = FlutterTts();
  final TextEditingController _answerController = TextEditingController();
  late final Future<void> _voiceSetup;

  int _wordIndex = 0;
  int _score = 0;
  int _wrongAttempts = 0;
  bool _checked = false;
  bool _correct = false;
  bool _hintVisible = false;
  bool _femaleVoiceSelected = false;
  bool _voiceFallbackNoticeShown = false;
  bool _completed = false;
  bool _saving = false;
  int _hearts = 3;
  int _streak = 0;
  int _bestStreak = 0;
  int _starPoints = 0;
  bool _hintUsed = false;

  String get _word => widget.wordSet.words[_wordIndex];

  int get _attemptLimit {
    if (widget.keyStage == 'KS1') return 3;
    if (widget.keyStage == 'KS2') return 2;
    return 1;
  }

  bool get _canShowHint => widget.keyStage != 'ADVANCED';

  @override
  void initState() {
    super.initState();
    _voiceSetup = _configureVoice();
  }

  Future<void> _configureVoice() async {
    await _tts.setLanguage('en-GB');
    await _tts.setSpeechRate(0.40);
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);

    dynamic voices;
    try {
      voices = await _tts.getVoices;
    } catch (error) {
      debugPrint('Could not inspect available text-to-speech voices: $error');
      return;
    }
    if (voices is! List) return;

    final britishVoices = voices.whereType<Map>().where((voice) {
      final locale = '${voice['locale']}'.toLowerCase().replaceAll('_', '-');
      return locale == 'en-gb';
    }).toList();
    final femaleVoices = britishVoices.where((voice) {
      final name = '${voice['name']}'.toLowerCase();
      return _femaleVoiceClues.any(name.contains);
    }).toList();
    final voiceOptions = femaleVoices.isNotEmpty ? femaleVoices : britishVoices;
    if (voiceOptions.isEmpty) return;

    voiceOptions.sort((first, second) {
      return _voiceQuality(second).compareTo(_voiceQuality(first));
    });
    final selectedVoice = voiceOptions.first;
    try {
      await _tts.setVoice({
        'name': selectedVoice['name'],
        'locale': selectedVoice['locale'],
      });
      _femaleVoiceSelected = true;
    } catch (error) {
      debugPrint('Could not select the female English voice: $error');
    }
  }

  int _voiceQuality(Map voice) {
    final name = '${voice['name']}'.toLowerCase();
    var quality = 0;
    if ('${voice['locale']}'.toLowerCase().replaceAll('_', '-') == 'en-gb') {
      quality += 100;
    }
    if (name.contains('neural') || name.contains('premium')) quality += 30;
    if (name.contains('network')) quality += 20;
    if (name.contains('local')) quality += 10;
    if (name.contains('compact')) quality -= 10;
    return quality;
  }

  @override
  void dispose() {
    _tts.stop();
    _answerController.dispose();
    super.dispose();
  }

  Future<void> _speak(String text) async {
    try {
      await _voiceSetup;
      if (!_femaleVoiceSelected && mounted && !_voiceFallbackNoticeShown) {
        _voiceFallbackNoticeShown = true;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'A British female voice is not available on this device. '
              'Using the best available English voice.',
            ),
          ),
        );
      }
      await _tts.stop();
      await _tts.speak(text);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not play the word aloud: $error')),
      );
    }
  }

  Future<void> _playWord() =>
      _speak('Listen carefully. The word is $_word. Again, $_word.');

  Future<void> _checkAnswer() async {
    if (_checked || _completed) return;
    final answer = _answerController.text.trim().toLowerCase();
    if (answer.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Type your spelling first.')),
      );
      return;
    }

    if (answer == _word.toLowerCase()) {
      final streakAfterAnswer = _streak + 1;
      final streakBonus = streakAfterAnswer > 5
          ? 8
          : (streakAfterAnswer - 1) * 2;
      final earnedStars = _hintUsed ? 5 : 10 + streakBonus;
      setState(() {
        _score++;
        _streak = streakAfterAnswer;
        if (_streak > _bestStreak) _bestStreak = _streak;
        _starPoints += earnedStars;
        _checked = true;
        _correct = true;
      });
      await _speak('Brilliant spelling!');
      return;
    }

    setState(() {
      _wrongAttempts++;
      if (_hearts > 0) _hearts--;
      _streak = 0;
      _hintVisible = false;
      if (_wrongAttempts >= _attemptLimit || _hearts == 0) {
        _checked = true;
        _correct = false;
      }
    });
    if (_checked) {
      await _speak('Good try. Listen carefully. The word is $_word.');
    } else {
      await _speak('Good try. Listen once more and have another go.');
    }
  }

  void _showHint() {
    setState(() {
      _hintVisible = true;
      _hintUsed = true;
    });
  }

  Future<void> _advance() async {
    if (_wordIndex + 1 < widget.wordSet.words.length) {
      setState(() {
        _wordIndex++;
        _wrongAttempts = 0;
        _checked = false;
        _correct = false;
        _hintVisible = false;
        _hintUsed = false;
        _answerController.clear();
      });
      await _playWord();
      return;
    }
    await _saveResult();
  }

  Future<void> _saveResult() async {
    setState(() => _saving = true);
    try {
      await ProgressService.save(
        ProgressRecord(
          username: widget.username,
          section: widget.keyStage,
          activity: 'Spelling | ${widget.wordSet.title}',
          multipleChoiceScore: 0,
          multipleChoiceTotal: 0,
          writtenScore: _score.toDouble(),
          writtenTotal: widget.wordSet.words.length,
          completedAt: DateTime.now(),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save your score: $error')),
      );
      return;
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _completed = true;
    });
  }

  void _restartAdventure() {
    setState(() {
      _wordIndex = 0;
      _score = 0;
      _wrongAttempts = 0;
      _checked = false;
      _correct = false;
      _hintVisible = false;
      _hintUsed = false;
      _hearts = 3;
      _streak = 0;
      _bestStreak = 0;
      _starPoints = 0;
      _completed = false;
      _answerController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.wordSet.words.length;
    final progress = (_wordIndex + 1) / total;
    return Scaffold(
      backgroundColor: widget.backgroundColor,
      appBar: AppBar(
        backgroundColor: widget.accentColor,
        foregroundColor: Colors.white,
        title: Text('${widget.levelTitle} Spelling'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (_completed)
              _buildResult()
            else ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Word ${_wordIndex + 1} of $total',
                      style: TextStyle(
                        color: widget.accentColor,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ...List.generate(
                    3,
                    (index) => Padding(
                      padding: const EdgeInsets.only(left: 2),
                      child: Icon(
                        index < _hearts
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: Colors.redAccent,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                borderRadius: BorderRadius.circular(8),
                color: widget.accentColor,
                backgroundColor: widget.accentColor.withValues(alpha: 0.15),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildGameStat(
                      icon: Icons.whatshot_rounded,
                      iconColor: Colors.orange,
                      label: 'Streak',
                      value: '$_streak',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildGameStat(
                      icon: Icons.star_rounded,
                      iconColor: Colors.amber.shade700,
                      label: 'Star power',
                      value: '$_starPoints',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    children: [
                      Icon(
                        Icons.hearing_rounded,
                        size: 52,
                        color: widget.accentColor,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Listen to your word',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _playWord,
                        icon: const Icon(Icons.volume_up_rounded),
                        label: const Text('PLAY WORD'),
                        style: FilledButton.styleFrom(
                          backgroundColor: widget.accentColor,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _playWord,
                        icon: const Icon(Icons.replay_rounded),
                        label: const Text('Hear it again'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _answerController,
                enabled: !_checked,
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.none,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _checkAnswer(),
                decoration: InputDecoration(
                  labelText: 'Type the word',
                  border: const OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                  prefixIcon: const Icon(Icons.keyboard_rounded),
                  suffixIcon: _canShowHint && !_checked
                      ? IconButton(
                          onPressed: _showHint,
                          tooltip: 'Show a hint',
                          icon: const Icon(Icons.lightbulb_outline_rounded),
                        )
                      : null,
                ),
              ),
              if (_hintVisible && _canShowHint)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Hint: It starts with “${_word[0].toUpperCase()}”.',
                    style: TextStyle(
                      color: widget.accentColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (_checked || _wrongAttempts > 0) _buildFeedback(),
              const SizedBox(height: 16),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _saving
                      ? null
                      : _checked
                      ? _advance
                      : _checkAnswer,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.accentColor,
                    foregroundColor: Colors.white,
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _checked
                              ? _wordIndex + 1 == total
                                    ? 'SEE MY SCORE'
                                    : 'NEXT WORD'
                              : 'CHECK SPELLING',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildGameStat({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: widget.accentColor.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeedback() {
    final color = _checked
        ? _correct
              ? Colors.green.shade800
              : Colors.deepOrange.shade800
        : Colors.deepOrange.shade800;
    final message = _checked
        ? _correct
              ? _hintUsed
                    ? 'Great recovery! You unlocked 5 star points.'
                    : 'Brilliant spelling! Your streak is $_streak.'
              : 'Good try! The correct spelling is “$_word”.'
        : 'Not quite yet. Listen again and try once more.';
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(
              _checked && _correct
                  ? Icons.celebration_rounded
                  : Icons.lightbulb_outline_rounded,
              color: color,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: color,
                  fontSize: 16,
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
    final perfectScore = _score == widget.wordSet.words.length;
    final earnedTitle = perfectScore
        ? 'Perfect Speller!'
        : _score >= widget.wordSet.words.length * 0.7
        ? 'Word Quest Champion!'
        : 'Word Quest Complete!';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.amber.withValues(alpha: 0.18),
                  ),
                ),
                Icon(
                  perfectScore
                      ? Icons.emoji_events_rounded
                      : Icons.auto_awesome_rounded,
                  color: Colors.amber.shade700,
                  size: 62,
                ),
                const Positioned(
                  right: 2,
                  top: 4,
                  child: Icon(
                    Icons.star_rounded,
                    color: Colors.deepOrange,
                    size: 22,
                  ),
                ),
                const Positioned(
                  left: 4,
                  bottom: 8,
                  child: Icon(
                    Icons.star_rounded,
                    color: Colors.purple,
                    size: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              earnedTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: widget.accentColor,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You spelled $_score out of ${widget.wordSet.words.length} words correctly.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  avatar: const Icon(
                    Icons.whatshot_rounded,
                    color: Colors.orange,
                    size: 18,
                  ),
                  label: Text('Best streak: $_bestStreak'),
                ),
                Chip(
                  avatar: const Icon(
                    Icons.star_rounded,
                    color: Colors.amber,
                    size: 18,
                  ),
                  label: Text('$_starPoints star power'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _restartAdventure,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('PLAY AGAIN'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Navigator.pop(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: widget.accentColor,
                    ),
                    icon: const Icon(Icons.map_rounded),
                    label: const Text('QUEST MAP'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
