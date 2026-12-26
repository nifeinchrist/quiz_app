import 'dart:async';

import 'package:flutter/material.dart';

import '../data/spelling_data.dart';
import '../progress_service.dart';
import '../services/british_voice_service.dart';
import '../services/player_profile_service.dart';
import '../widgets/celebration_overlay.dart';

int _difficultyTier(int index, int count) {
  if (count <= 1) return 0;
  final progress = index / (count - 1);
  if (progress < 0.25) return 0;
  if (progress < 0.5) return 1;
  if (progress < 0.75) return 2;
  return 3;
}

String _difficultyLabel(int index, int count) {
  switch (_difficultyTier(index, count)) {
    case 0:
      return 'Easy';
    case 1:
      return 'Getting harder';
    case 2:
      return 'Hard';
    default:
      return 'Challenge';
  }
}

Color _difficultyColor(int index, int count) {
  switch (_difficultyTier(index, count)) {
    case 0:
      return const Color(0xFF2E9B4B);
    case 1:
      return const Color(0xFFE08A00);
    case 2:
      return const Color(0xFFD9532F);
    default:
      return const Color(0xFF7B3FE4);
  }
}

int _secondsPerWordForSet({
  required String keyStage,
  required int setIndex,
  required int setCount,
}) {
  final tier = _difficultyTier(setIndex, setCount);
  final durations = keyStage == 'KS1'
      ? const [45, 38, 32, 25]
      : keyStage == 'KS2'
      ? const [35, 30, 24, 20]
      : const [28, 24, 20, 16];
  return durations[tier];
}

int _attemptLimitForSet({
  required String keyStage,
  required int setIndex,
  required int setCount,
}) {
  final tier = _difficultyTier(setIndex, setCount);
  final limits = keyStage == 'KS1'
      ? const [3, 2, 2, 1]
      : keyStage == 'KS2'
      ? const [2, 2, 1, 1]
      : const [1, 1, 1, 1];
  return limits[tier];
}

bool _hintAllowedForSet({
  required String keyStage,
  required int setIndex,
  required int setCount,
}) {
  final tier = _difficultyTier(setIndex, setCount);
  if (keyStage == 'ADVANCED') return false;
  if (keyStage == 'KS2') return tier < 2;
  return tier < 3;
}

String _letterHintModeForSet({
  required String keyStage,
  required int setIndex,
  required int setCount,
}) {
  final tier = _difficultyTier(setIndex, setCount);
  if (keyStage == 'ADVANCED') {
    return tier == 0 ? 'count' : 'hidden';
  }
  if (tier <= 1) return 'tiles';
  if (tier == 2) return 'count';
  return 'hidden';
}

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
            _buildQuestHeroBanner(),
            const SizedBox(height: 18),
            Text(
              'Choose a word adventure, $username!',
              style: TextStyle(
                color: accentColor,
                fontSize: 23,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Beat the clock, build your streak, and earn speed bonus stars!',
              style: TextStyle(fontSize: 15, color: Colors.black54),
            ),
            const SizedBox(height: 18),
            ...sets.asMap().entries.map((entry) {
              final setIndex = entry.key;
              final set = entry.value;
              final difficulty = _difficultyLabel(setIndex, sets.length);
              final badgeColor = _difficultyColor(setIndex, sets.length);
              final secondsPerWord = _secondsPerWordForSet(
                keyStage: keyStage,
                setIndex: setIndex,
                setCount: sets.length,
              );
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildQuestCard(
                  context: context,
                  setIndex: setIndex,
                  set: set,
                  difficulty: difficulty,
                  badgeColor: badgeColor,
                  secondsPerWord: secondsPerWord,
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestHeroBanner() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accentColor,
            Color.lerp(accentColor, Colors.deepPurple, 0.25) ?? accentColor,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.30),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: -18,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.12),
              ),
            ),
          ),
          Positioned(
            left: -24,
            bottom: -30,
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.amber.withValues(alpha: 0.18),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.timer_rounded,
                            color: Colors.amberAccent,
                            size: 16,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'TIMED SPELLING QUEST',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Beat the clock & collect star power!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                        ),
                      ),
                      SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _HeroPill(
                            icon: Icons.bolt_rounded,
                            label: 'Speed Bonus',
                          ),
                          _HeroPill(
                            icon: Icons.whatshot_rounded,
                            label: 'Streaks',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.14),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    color: Colors.amber,
                    size: 38,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestCard({
    required BuildContext context,
    required int setIndex,
    required SpellingWordSet set,
    required String difficulty,
    required Color badgeColor,
    required int secondsPerWord,
  }) {
    final attempts = _attemptLimitForSet(
      keyStage: keyStage,
      setIndex: setIndex,
      setCount: sets.length,
    );
    final hintAllowed = _hintAllowedForSet(
      keyStage: keyStage,
      setIndex: setIndex,
      setCount: sets.length,
    );
    final isChallenge = _difficultyTier(setIndex, sets.length) == 3;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => _SpellingGameScreen(
              username: username,
              keyStage: keyStage,
              levelTitle: title,
              accentColor: accentColor,
              backgroundColor: backgroundColor,
              wordSet: set,
              setIndex: setIndex,
              setCount: sets.length,
            ),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.22),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accentColor,
                      accentColor.withValues(alpha: 0.78),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(15),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${setIndex + 1}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      set.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF222222),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.menu_book_rounded,
                              size: 14,
                              color: Colors.grey.shade600,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${set.words.length} words',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.timer_outlined,
                              size: 14,
                              color: accentColor,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${secondsPerWord}s/word',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: accentColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            difficulty,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: badgeColor,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (isChallenge || !hintAllowed || attempts == 1)
                          Text(
                            '${attempts == 1 ? '1 try' : '$attempts tries'} · ${hintAllowed ? 'Hints on' : 'No hints'}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: isChallenge
                                  ? const Color(0xFF7B3FE4)
                                  : Colors.grey.shade600,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.play_arrow_rounded,
                  color: accentColor,
                  size: 24,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.amberAccent, size: 14),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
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
  final int setIndex;
  final int setCount;

  const _SpellingGameScreen({
    required this.username,
    required this.keyStage,
    required this.levelTitle,
    required this.accentColor,
    required this.backgroundColor,
    required this.wordSet,
    required this.setIndex,
    required this.setCount,
  });

  @override
  State<_SpellingGameScreen> createState() => _SpellingGameScreenState();
}

class _SpellingGameScreenState extends State<_SpellingGameScreen>
    with SingleTickerProviderStateMixin {
  final BritishVoiceService _voiceService = BritishVoiceService();
  final TextEditingController _answerController = TextEditingController();

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  Timer? _wordTimer;

  int _wordIndex = 0;
  int _score = 0;
  int _wrongAttempts = 0;
  bool _checked = false;
  bool _correct = false;
  bool _timedOut = false;
  bool _hintVisible = false;
  bool _voiceFallbackNoticeShown = false;
  bool _completed = false;
  bool _saving = false;
  int _hearts = 3;
  int _streak = 0;
  int _bestStreak = 0;
  int _starPoints = 0;
  int _totalSpeedBonus = 0;
  int _lastEarnedStars = 0;
  int _lastSpeedBonus = 0;
  int _confettiTrigger = 0;
  bool _confettiBig = false;
  int _bonusPopupTrigger = 0;
  String _bonusPopupText = '';
  Color _bonusPopupColor = const Color(0xFF22A06B);
  int _timeFreezeCount = 0;
  List<PlayerBadge> _newlyUnlockedBadges = const [];
  bool _hintUsed = false;
  late int _secondsRemaining;

  String get _word => widget.wordSet.words[_wordIndex];

  int get _timePerWord => _secondsPerWordForSet(
    keyStage: widget.keyStage,
    setIndex: widget.setIndex,
    setCount: widget.setCount,
  );

  double get _timeFraction =>
      _timePerWord <= 0 ? 0.0 : (_secondsRemaining / _timePerWord).clamp(0.0, 1.0);

  Color get _timerColor {
    if (_timeFraction > 0.5) return const Color(0xFF22A06B);
    if (_timeFraction > 0.25) return const Color(0xFFE68A00);
    return const Color(0xFFD93025);
  }

  bool get _isTimeLow => !_checked && !_completed && _secondsRemaining <= 8;

  bool get _isChallengeMode =>
      _difficultyTier(widget.setIndex, widget.setCount) == 3;

  int get _attemptLimit => _attemptLimitForSet(
    keyStage: widget.keyStage,
    setIndex: widget.setIndex,
    setCount: widget.setCount,
  );

  double get _speechRate {
    final tier = _difficultyTier(widget.setIndex, widget.setCount);
    final boost = tier * 0.045;
    return BritishVoiceService.spellingSpeechRate + boost;
  }

  bool get _canShowHint => _hintAllowedForSet(
    keyStage: widget.keyStage,
    setIndex: widget.setIndex,
    setCount: widget.setCount,
  );

  String get _letterHintMode => _letterHintModeForSet(
    keyStage: widget.keyStage,
    setIndex: widget.setIndex,
    setCount: widget.setCount,
  );

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _secondsRemaining = _timePerWord;
    _voiceService.ensureConfigured(speechRate: _speechRate);
    _startWordTimer();
  }

  @override
  void dispose() {
    _wordTimer?.cancel();
    _pulseController.dispose();
    _voiceService.dispose();
    _answerController.dispose();
    super.dispose();
  }

  void _startWordTimer() {
    _wordTimer?.cancel();
    setState(() {
      _secondsRemaining = _timePerWord;
    });
    _wordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _checked || _completed || _saving) return;
      if (_secondsRemaining > 1) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        setState(() {
          _secondsRemaining = 0;
        });
        _handleTimeUp();
      }
    });
  }

  void _stopWordTimer() {
    _wordTimer?.cancel();
    _wordTimer = null;
  }

  Future<void> _handleTimeUp() async {
    _stopWordTimer();
    if (_checked || _completed) return;
    setState(() {
      _wrongAttempts++;
      if (_hearts > 0) _hearts--;
      _streak = 0;
      _hintVisible = false;
      _checked = true;
      _correct = false;
      _timedOut = true;
      _lastEarnedStars = 0;
      _lastSpeedBonus = 0;
    });
    if (_hearts == 0) {
      await _saveResult();
      return;
    }
    await _speak('Time is up. The word is $_word.');
  }

  Future<void> _speak(String text) async {
    try {
      await _voiceService.ensureConfigured(speechRate: _speechRate);
      if (!mounted) return;
      if (!_voiceService.isFemaleVoiceSelected && !_voiceFallbackNoticeShown) {
        _voiceFallbackNoticeShown = true;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'A British female voice is not installed on this device. '
              'Using the best available British voice.',
            ),
          ),
        );
      }
      await _voiceService.speak(text, speechRate: _speechRate);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not play the word aloud: $error')),
      );
    }
  }

  Future<void> _playWord() =>
      _speak('Listen carefully... The word is $_word... Again, $_word.');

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
      _stopWordTimer();
      final streakAfterAnswer = _streak + 1;
      final streakBonus = streakAfterAnswer > 5
          ? 8
          : (streakAfterAnswer - 1) * 2;
      final speedBonus = _hintUsed
          ? 0
          : _timeFraction >= 0.60
          ? 5
          : _timeFraction >= 0.35
          ? 2
          : 0;
      final earnedStars = (_hintUsed ? 5 : 10 + streakBonus) + speedBonus;
      final earnedFreeze = streakAfterAnswer % 3 == 0;
      setState(() {
        _score++;
        _streak = streakAfterAnswer;
        if (_streak > _bestStreak) _bestStreak = _streak;
        _starPoints += earnedStars;
        _totalSpeedBonus += speedBonus;
        _lastEarnedStars = earnedStars;
        _lastSpeedBonus = speedBonus;
        if (earnedFreeze) _timeFreezeCount++;
        _confettiBig = streakAfterAnswer >= 3;
        _confettiTrigger++;
        _bonusPopupText = speedBonus > 0
            ? '⚡ +$earnedStars ★  Speed Bonus!'
            : earnedFreeze
            ? '❄️ +$earnedStars ★  Freeze Earned!'
            : '+$earnedStars ★';
        _bonusPopupColor = speedBonus > 0
            ? const Color(0xFFE68A00)
            : earnedFreeze
            ? const Color(0xFF0288D1)
            : const Color(0xFF22A06B);
        _bonusPopupTrigger++;
        _checked = true;
        _correct = true;
        _timedOut = false;
      });
      await _speak(
        speedBonus >= 5
            ? 'Lightning fast! Brilliant spelling!'
            : 'Brilliant spelling!',
      );
      return;
    }

    setState(() {
      _wrongAttempts++;
      if (_hearts > 0) _hearts--;
      _streak = 0;
      _hintVisible = false;
      _timedOut = false;
      _lastEarnedStars = 0;
      _lastSpeedBonus = 0;
      if (_wrongAttempts >= _attemptLimit || _hearts == 0) {
        _checked = true;
        _correct = false;
        _stopWordTimer();
      }
    });
    if (_hearts == 0) {
      await _saveResult();
      return;
    }
    if (_checked) {
      await _speak('Good try. Listen carefully. The word is $_word.');
    } else {
      await _speak('Good try. Listen once more and have another go.');
    }
  }

  void _useTimeFreeze() {
    if (_timeFreezeCount <= 0 || _checked || _completed) return;
    setState(() {
      _timeFreezeCount--;
      _secondsRemaining += 10;
      _bonusPopupText = '❄️ +10s Time Freeze!';
      _bonusPopupColor = const Color(0xFF0288D1);
      _bonusPopupTrigger++;
    });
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
        _timedOut = false;
        _hintVisible = false;
        _hintUsed = false;
        _lastEarnedStars = 0;
        _lastSpeedBonus = 0;
        _answerController.clear();
      });
      _startWordTimer();
      await _playWord();
      return;
    }
    await _saveResult();
  }

  Future<void> _saveResult() async {
    _stopWordTimer();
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
    final unlocked = await PlayerProfileService.recordSpellingQuest(
      username: widget.username,
      earnedStars: _starPoints,
      bestStreakInRound: _bestStreak,
      speedBonusInRound: _totalSpeedBonus,
      perfectScore: _score == widget.wordSet.words.length,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _completed = true;
      _newlyUnlockedBadges = unlocked;
      if (_score >= widget.wordSet.words.length * 0.7) {
        _confettiBig = true;
        _confettiTrigger++;
      }
    });
  }

  void _restartAdventure() {
    setState(() {
      _wordIndex = 0;
      _score = 0;
      _wrongAttempts = 0;
      _checked = false;
      _correct = false;
      _timedOut = false;
      _hintVisible = false;
      _hintUsed = false;
      _hearts = 3;
      _streak = 0;
      _bestStreak = 0;
      _starPoints = 0;
      _totalSpeedBonus = 0;
      _lastEarnedStars = 0;
      _lastSpeedBonus = 0;
      _timeFreezeCount = 0;
      _newlyUnlockedBadges = const [];
      _completed = false;
      _answerController.clear();
    });
    _startWordTimer();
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
        elevation: 0,
        title: Text(
          '${widget.levelTitle} Spelling',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_wordIndex + 1} / $total',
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
              widget.accentColor.withValues(alpha: 0.14),
              widget.backgroundColor,
              widget.backgroundColor,
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (_completed)
                    _buildResult()
                  else ...[
                    _buildTopHud(total: total, progress: progress),
                    if (_isChallengeMode) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF7B3FE4).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color:
                                const Color(0xFF7B3FE4).withValues(alpha: 0.45),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.local_fire_department_rounded,
                              color: Color(0xFF7B3FE4),
                              size: 18,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'CHALLENGE MODE · 1 try · No hints · Fast timer',
                              style: TextStyle(
                                color: Color(0xFF5A27B5),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    _buildStatsRow(),
                    if (_timeFreezeCount > 0 && !_checked) ...[
                      const SizedBox(height: 10),
                      Center(
                        child: FilledButton.icon(
                          onPressed: _useTimeFreeze,
                          icon: const Icon(Icons.ac_unit_rounded, size: 18),
                          label: Text(
                            'USE TIME FREEZE +10s ($_timeFreezeCount)',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF0288D1),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 9,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    _buildListenCard(),
                    const SizedBox(height: 18),
                    _buildLetterHintTiles(),
                    const SizedBox(height: 12),
                    _buildAnswerInput(),
                    if (_hintVisible && _canShowHint)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.amber.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.lightbulb_rounded,
                                color: Colors.amber.shade800,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Hint: Starts with “${_word[0].toUpperCase()}” (${_word.length} letters)',
                                style: TextStyle(
                                  color: Colors.amber.shade900,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (_checked || _wrongAttempts > 0) _buildFeedback(),
                    const SizedBox(height: 18),
                    _buildPrimaryButton(total),
                  ],
                ],
              ),
              ConfettiBurstOverlay(
                trigger: _confettiTrigger,
                bigBurst: _confettiBig,
              ),
              FloatingBonusBadge(
                trigger: _bonusPopupTrigger,
                text: _bonusPopupText,
                color: _bonusPopupColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopHud({required int total, required double progress}) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: widget.accentColor.withValues(alpha: 0.10),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.flag_rounded,
                    color: widget.accentColor,
                    size: 17,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Word ${_wordIndex + 1} of $total',
                    style: TextStyle(
                      color: widget.accentColor,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.redAccent.withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  3,
                  (index) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: AnimatedScale(
                      scale: index < _hearts ? 1.0 : 0.78,
                      duration: const Duration(milliseconds: 220),
                      child: Icon(
                        index < _hearts
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: index < _hearts
                            ? Colors.redAccent
                            : Colors.grey.shade400,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 11,
            color: widget.accentColor,
            backgroundColor: Colors.white.withValues(alpha: 0.85),
          ),
        ),
      ],
    );
  }

  Widget _buildStatsRow() {
    final timerBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: _isTimeLow
            ? const Color(0xFFFFECEA)
            : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _timerColor.withValues(alpha: _isTimeLow ? 0.65 : 0.28),
          width: _isTimeLow ? 2 : 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: _timerColor.withValues(alpha: _isTimeLow ? 0.22 : 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 34,
            height: 34,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: _timeFraction,
                  strokeWidth: 4,
                  backgroundColor: _timerColor.withValues(alpha: 0.16),
                  valueColor: AlwaysStoppedAnimation<Color>(_timerColor),
                ),
                Text(
                  '$_secondsRemaining',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: _timerColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 7),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Timer',
                style: TextStyle(fontSize: 10.5, color: Colors.black54),
              ),
              Text(
                _checked
                    ? 'Paused'
                    : _isTimeLow
                    ? 'Hurry!'
                    : '${_secondsRemaining}s left',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: _timerColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Row(
      children: [
        Expanded(
          flex: 4,
          child: AnimatedScale(
            scale: _isTimeLow && _secondsRemaining.isOdd ? 1.04 : 1.0,
            duration: const Duration(milliseconds: 220),
            child: timerBadge,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: _buildGameStat(
            icon: Icons.whatshot_rounded,
            iconColor: _streak >= 2 ? Colors.deepOrange : Colors.orange,
            label: _streak >= 2 ? 'On fire!' : 'Streak',
            value: '$_streak',
            highlight: _streak >= 2,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: _buildGameStat(
            icon: Icons.star_rounded,
            iconColor: Colors.amber.shade700,
            label: 'Stars',
            value: '$_starPoints',
          ),
        ),
      ],
    );
  }

  Widget _buildListenCard() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: widget.accentColor.withValues(alpha: 0.18),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: widget.accentColor.withValues(alpha: 0.14),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -16,
            top: -16,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.accentColor.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            left: -20,
            bottom: -22,
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.amber.withValues(alpha: 0.10),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            child: Column(
              children: [
                ScaleTransition(
                  scale: _checked
                      ? const AlwaysStoppedAnimation(1.0)
                      : _pulseAnimation,
                  child: GestureDetector(
                    onTap: _playWord,
                    child: Container(
                      width: 86,
                      height: 86,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            widget.accentColor,
                            Color.lerp(widget.accentColor, Colors.amber, 0.25) ??
                                widget.accentColor,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: widget.accentColor.withValues(alpha: 0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.volume_up_rounded,
                        size: 44,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Listen to your word',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF222222),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _timeFraction >= 0.60 && !_checked && !_hintUsed
                      ? 'Spell fast for +5 speed bonus stars!'
                      : 'Tap the speaker anytime to hear it again.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: _timeFraction >= 0.60 && !_checked && !_hintUsed
                        ? Colors.green.shade700
                        : Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: _playWord,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text(
                        'PLAY WORD',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: widget.accentColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _playWord,
                      icon: const Icon(Icons.replay_rounded, size: 18),
                      label: const Text('Again'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: widget.accentColor,
                        side: BorderSide(
                          color: widget.accentColor.withValues(alpha: 0.45),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLetterHintTiles() {
    if (!_checked && _letterHintMode == 'hidden') {
      return Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: widget.accentColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.visibility_off_rounded,
                size: 15,
                color: widget.accentColor,
              ),
              const SizedBox(width: 6),
              Text(
                'No letter clues in this round',
                style: TextStyle(
                  fontSize: 12.5,
                  color: widget.accentColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (!_checked && _letterHintMode == 'count') {
      return Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: widget.accentColor.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '${_word.length} letters${_hintVisible && _canShowHint ? ' · Starts with “${_word[0].toUpperCase()}”' : ''}',
            style: TextStyle(
              fontSize: 13,
              color: widget.accentColor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      );
    }
    final letters = _word.split('');
    return Center(
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        alignment: WrapAlignment.center,
        children: List.generate(letters.length, (i) {
          final showLetter = (_checked && !_correct) ||
              (_checked && _correct) ||
              (_hintVisible && _canShowHint && i == 0);
          final tileColor = _checked
              ? _correct
                    ? Colors.green.shade600
                    : Colors.deepOrange.shade600
              : widget.accentColor;
          return Container(
            width: 28,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: showLetter
                  ? tileColor.withValues(alpha: 0.14)
                  : Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: showLetter
                    ? tileColor
                    : widget.accentColor.withValues(alpha: 0.28),
                width: 1.5,
              ),
            ),
            child: Text(
              showLetter ? letters[i].toUpperCase() : '•',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: showLetter
                    ? tileColor
                    : widget.accentColor.withValues(alpha: 0.35),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildAnswerInput() {
    return TextField(
      controller: _answerController,
      enabled: !_checked,
      autocorrect: false,
      enableSuggestions: false,
      textCapitalization: TextCapitalization.none,
      textInputAction: TextInputAction.done,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
      ),
      onSubmitted: (_) => _checkAnswer(),
      decoration: InputDecoration(
        labelText: 'Type your spelling',
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: widget.accentColor.withValues(alpha: 0.30),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: widget.accentColor.withValues(alpha: 0.30),
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: widget.accentColor, width: 2.2),
        ),
        prefixIcon: Icon(Icons.keyboard_rounded, color: widget.accentColor),
        suffixIcon: _canShowHint && !_checked
            ? IconButton(
                onPressed: _showHint,
                tooltip: 'Show a hint',
                icon: Icon(
                  Icons.lightbulb_outline_rounded,
                  color: Colors.amber.shade800,
                ),
              )
            : null,
      ),
    );
  }

  Widget _buildPrimaryButton(int total) {
    final label = _checked
        ? _wordIndex + 1 == total
              ? 'SEE MY SCORE'
              : 'NEXT WORD'
        : 'CHECK SPELLING';
    final icon = _checked
        ? _wordIndex + 1 == total
              ? Icons.emoji_events_rounded
              : Icons.arrow_forward_rounded
        : Icons.check_circle_rounded;

    return SizedBox(
      height: 56,
      child: ElevatedButton.icon(
        onPressed: _saving
            ? null
            : _checked
            ? _advance
            : _checkAnswer,
        style: ElevatedButton.styleFrom(
          backgroundColor: _checked && _correct
              ? const Color(0xFF22A06B)
              : widget.accentColor,
          foregroundColor: Colors.white,
          elevation: 4,
          shadowColor: widget.accentColor.withValues(alpha: 0.35),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        icon: _saving
            ? const SizedBox.shrink()
            : Icon(icon, size: 22),
        label: _saving
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
      ),
    );
  }

  Widget _buildGameStat({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    bool highlight = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: highlight ? Colors.orange.withValues(alpha: 0.12) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlight
              ? Colors.orange.withValues(alpha: 0.55)
              : widget.accentColor.withValues(alpha: 0.16),
          width: highlight ? 1.8 : 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: widget.accentColor.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 5),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  color: highlight ? Colors.deepOrange : Colors.black54,
                  fontWeight: highlight ? FontWeight.w700 : FontWeight.normal,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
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
              : _timedOut
              ? const Color(0xFFC62828)
              : Colors.deepOrange.shade800
        : Colors.deepOrange.shade800;
    final message = _checked
        ? _correct
              ? _hintUsed
                    ? 'Great recovery! +$_lastEarnedStars star points.'
                    : _lastSpeedBonus > 0
                    ? 'Brilliant & fast! +$_lastEarnedStars stars (+$_lastSpeedBonus speed bonus!).'
                    : 'Brilliant spelling! +$_lastEarnedStars stars · Streak $_streak!'
              : _timedOut
              ? 'Time’s up! The correct spelling is “$_word”.'
              : 'Good try! The correct spelling is “$_word”.'
        : 'Not quite yet. Listen again and try once more.';
    final icon = _checked && _correct
        ? _lastSpeedBonus >= 5
              ? Icons.bolt_rounded
              : Icons.celebration_rounded
        : _timedOut
        ? Icons.timer_off_rounded
        : Icons.lightbulb_outline_rounded;

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.35), width: 1.5),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: color,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResult() {
    final total = widget.wordSet.words.length;
    final ratio = total == 0 ? 0.0 : _score / total;
    final earnedStarsCount = ratio == 1.0
        ? 3
        : ratio >= 0.7
        ? 2
        : _score > 0
        ? 1
        : 0;
    final perfectScore = _score == total;
    final earnedTitle = perfectScore
        ? 'Perfect Speller!'
        : ratio >= 0.7
        ? 'Word Quest Champion!'
        : 'Word Quest Complete!';
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: widget.accentColor.withValues(alpha: 0.18),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: widget.accentColor.withValues(alpha: 0.14),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.amber.withValues(alpha: 0.16),
                  ),
                ),
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.amber.withValues(alpha: 0.25),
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
                  right: 4,
                  top: 6,
                  child: Icon(
                    Icons.star_rounded,
                    color: Colors.deepOrange,
                    size: 24,
                  ),
                ),
                const Positioned(
                  left: 6,
                  bottom: 10,
                  child: Icon(
                    Icons.star_rounded,
                    color: Colors.purple,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                3,
                (index) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    index < earnedStarsCount
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: index < earnedStarsCount
                        ? Colors.amber.shade600
                        : Colors.grey.shade300,
                    size: index == 1 ? 38 : 30,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              earnedTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: widget.accentColor,
                fontSize: 25,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You spelled $_score out of $total words correctly.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, color: Colors.black87),
            ),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  backgroundColor: Colors.orange.withValues(alpha: 0.12),
                  side: BorderSide.none,
                  avatar: const Icon(
                    Icons.whatshot_rounded,
                    color: Colors.orange,
                    size: 18,
                  ),
                  label: Text(
                    'Best streak: $_bestStreak',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Chip(
                  backgroundColor: Colors.amber.withValues(alpha: 0.14),
                  side: BorderSide.none,
                  avatar: Icon(
                    Icons.star_rounded,
                    color: Colors.amber.shade800,
                    size: 18,
                  ),
                  label: Text(
                    '$_starPoints star power',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Chip(
                  backgroundColor: Colors.green.withValues(alpha: 0.12),
                  side: BorderSide.none,
                  avatar: const Icon(
                    Icons.bolt_rounded,
                    color: Colors.green,
                    size: 18,
                  ),
                  label: Text(
                    '+$_totalSpeedBonus speed bonus',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            if (_newlyUnlockedBadges.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.purple.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.purple.withValues(alpha: 0.28),
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      'NEW BADGE UNLOCKED!',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        color: Color(0xFF6A1B9A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: _newlyUnlockedBadges
                          .map(
                            (b) => Chip(
                              backgroundColor: Colors.white,
                              label: Text(
                                '${b.emoji} ${b.title}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _restartAdventure,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text(
                      'PLAY AGAIN',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Navigator.pop(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: widget.accentColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.map_rounded),
                    label: const Text(
                      'QUEST MAP',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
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
