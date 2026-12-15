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
    await _tts.setPitch(1.10);
    await _tts.setVolume(1.0);

    dynamic voices;
    try {
      voices = await _tts.getVoices;
    } catch (error) {
      debugPrint('Could not inspect available text-to-speech voices: $error');
      return;
    }
    if (voices is! List) return;

    final englishVoices = voices.whereType<Map>().where((voice) {
      final locale = '${voice['locale']}'.toLowerCase().replaceAll('_', '-');
      return locale.startsWith('en-');
    }).toList();
    final femaleVoices = englishVoices.where((voice) {
      final name = '${voice['name']}'.toLowerCase();
      return _femaleVoiceClues.any(name.contains);
    }).toList();
    if (femaleVoices.isEmpty) return;

    femaleVoices.sort((first, second) {
      return _voiceQuality(second).compareTo(_voiceQuality(first));
    });
    final selectedVoice = femaleVoices.first;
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
              'A female English voice is not available on this device. '
              'Using its default English voice.',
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

  Future<void> _playWord() => _speak(_word);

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
      setState(() {
        _score++;
        _checked = true;
        _correct = true;
      });
      await _speak('Brilliant spelling!');
      return;
    }

    setState(() {
      _wrongAttempts++;
      _hintVisible = false;
      if (_wrongAttempts >= _attemptLimit) {
        _checked = true;
        _correct = false;
      }
    });
    if (_checked) {
      await _speak('Good try. The word is $_word.');
    } else {
      await _speak('Good try. Listen once more and have another go.');
    }
  }

  void _showHint() {
    setState(() => _hintVisible = true);
  }

  Future<void> _advance() async {
    if (_wordIndex + 1 < widget.wordSet.words.length) {
      setState(() {
        _wordIndex++;
        _wrongAttempts = 0;
        _checked = false;
        _correct = false;
        _hintVisible = false;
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
          writtenScore: _score,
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
                  const Icon(Icons.star_rounded, color: Colors.amber),
                  Text(
                    ' $_score points',
                    style: const TextStyle(fontWeight: FontWeight.bold),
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

  Widget _buildFeedback() {
    final color = _checked
        ? _correct
              ? Colors.green.shade800
              : Colors.deepOrange.shade800
        : Colors.deepOrange.shade800;
    final message = _checked
        ? _correct
              ? 'Brilliant spelling! You earned a point.'
              : 'Good try! The correct spelling is “$_word”.'
        : 'Not quite yet. Listen again and try once more.';
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Text(
        message,
        style: TextStyle(
          color: color,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildResult() {
    final perfectScore = _score == widget.wordSet.words.length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              perfectScore
                  ? Icons.emoji_events_rounded
                  : Icons.auto_awesome_rounded,
              color: Colors.amber.shade700,
              size: 62,
            ),
            const SizedBox(height: 12),
            Text(
              perfectScore ? 'Amazing work!' : 'Word adventure complete!',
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
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('CHOOSE ANOTHER ADVENTURE'),
            ),
          ],
        ),
      ),
    );
  }
}
