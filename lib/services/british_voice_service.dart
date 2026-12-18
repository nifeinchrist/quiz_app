import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

class BritishVoiceSelection {
  final Map<String, String> voice;
  final bool isFemale;

  const BritishVoiceSelection({
    required this.voice,
    required this.isFemale,
  });
}

/// Shared audio & TTS helper tuned for a consistent British female voice.
///
/// Plays pre-generated `en-GB-SoniaNeural` MP3 clips from `assets/audio/` when
/// available in `assets/audio/manifest.json`, and falls back to `FlutterTts`.
class BritishVoiceService {
  static const double listeningSpeechRate = kIsWeb ? 0.95 : 0.48;
  static const double spellingSpeechRate = kIsWeb ? 0.90 : 0.45;
  static const double defaultPitch = 1.0;
  static const String manifestAssetPath = 'assets/audio/manifest.json';

  static const _topFemaleClues = [
    'sonia',
    'libby',
    'maisie',
    'bella',
    'serena',
    'kate',
    'martha',
    'stephanie',
    'google uk english female',
    'en-gb-x-gba',
    'en-gb-x-gbc',
    'en-gb-x-gbg',
  ];

  static const _generalFemaleClues = [
    'female',
    'woman',
    'girl',
    'amy',
    'emma',
    'alice',
    'susan',
    'fiona',
    'hazel',
  ];

  static const _maleClues = [
    'daniel',
    'arthur',
    'oliver',
    'george',
    'ryan',
    'harry',
    'alfie',
    'en-gb-x-gbd',
    'en-gb-x-rjs',
  ];

  static final RegExp _maleWordPattern = RegExp(r'\b(male|man|boy)\b');

  final FlutterTts _tts = FlutterTts();
  AudioPlayer? _audioPlayer;
  Map<String, String> _manifest = const {};
  Future<void>? _configureFuture;
  bool _femaleVoiceSelected = false;
  bool _voiceSelected = false;

  bool get hasBundledAudio => _manifest.isNotEmpty;
  bool get isFemaleVoiceSelected =>
      _manifest.isNotEmpty || _femaleVoiceSelected;

  Future<void> ensureConfigured({double speechRate = listeningSpeechRate}) {
    _configureFuture ??= _configure(speechRate: speechRate);
    return _configureFuture!;
  }

  Future<void> _configure({required double speechRate}) async {
    await _loadManifest();
    if (_manifest.isNotEmpty) {
      return;
    }

    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        await _preferGoogleTtsEngine();
      }

      await _tts.setLanguage('en-GB');
      await _tts.setSpeechRate(speechRate);
      await _tts.setVolume(1.0);
      await _tts.setPitch(defaultPitch);

      if (!kIsWeb) {
        try {
          await _tts.awaitSpeakCompletion(true);
        } catch (_) {
          // Optional on platforms that do not support completion callbacks.
        }
      }

      final voices = await _loadVoicesWithRetry();
      final selection = selectBestBritishFemaleVoice(voices);
      if (selection != null) {
        await _tts.setVoice(selection.voice);
        _voiceSelected = true;
        _femaleVoiceSelected = selection.isFemale;
      }
    } catch (error) {
      debugPrint('Could not configure British TTS voice: $error');
      try {
        await _tts.setLanguage('en-GB');
      } catch (_) {}
    }
  }

  Future<void> _loadManifest() async {
    try {
      final raw = await rootBundle.loadString(manifestAssetPath);
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        _manifest = decoded.map(
          (key, value) => MapEntry('$key'.trim(), '$value'),
        );
      }
    } catch (_) {
      _manifest = const {};
    }
  }

  static String? resolveBundledAssetPath(
    Map<String, String> manifest,
    String text,
  ) {
    final path = manifest[text.trim()];
    if (path == null || path.isEmpty) return null;
    return path.startsWith('assets/') ? path.substring('assets/'.length) : path;
  }

  Future<void> _preferGoogleTtsEngine() async {
    try {
      final engines = await _tts.getEngines;
      if (engines is List) {
        final hasGoogleTts = engines.any(
          (engine) => '$engine'.toLowerCase() == 'com.google.android.tts',
        );
        if (hasGoogleTts) {
          await _tts.setEngine('com.google.android.tts');
        }
      }
    } catch (_) {
      // Keep default device engine if querying engines fails.
    }
  }

  Future<List<Map<String, String>>> _loadVoicesWithRetry() async {
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final rawVoices = await _tts.getVoices;
        if (rawVoices is List && rawVoices.isNotEmpty) {
          return rawVoices
              .whereType<Map>()
              .map(
                (voice) => {
                  'name': '${voice['name'] ?? ''}',
                  'locale': '${voice['locale'] ?? ''}',
                  if (voice['gender'] != null) 'gender': '${voice['gender']}',
                  if (voice['quality'] != null)
                    'quality': '${voice['quality']}',
                },
              )
              .where((voice) => voice['name']!.isNotEmpty)
              .toList();
        }
      } catch (_) {
        return const [];
      }
      if (attempt < 2) {
        await Future<void>.delayed(const Duration(milliseconds: 180));
      }
    }
    return const [];
  }

  /// Picks the highest-quality British (`en-GB`) voice, preferring female neural voices.
  static BritishVoiceSelection? selectBestBritishFemaleVoice(
    List<Map<String, String>> voices,
  ) {
    final britishVoices = voices.where((voice) {
      final locale = (voice['locale'] ?? '').toLowerCase().replaceAll('_', '-');
      return locale == 'en-gb' || locale.startsWith('en-gb-');
    }).toList();

    if (britishVoices.isEmpty) return null;

    final femaleVoices = britishVoices.where(_isFemaleVoiceMap).toList();

    final nonMaleVoices = britishVoices
        .where((voice) => !_isMaleVoiceMap(voice))
        .toList();

    final candidates = femaleVoices.isNotEmpty
        ? femaleVoices
        : (nonMaleVoices.isNotEmpty ? nonMaleVoices : britishVoices);

    candidates.sort(
      (first, second) =>
          _voiceQualityScore(second).compareTo(_voiceQualityScore(first)),
    );

    final chosen = candidates.first;
    final chosenName = chosen['name'] ?? '';
    return BritishVoiceSelection(
      voice: {'name': chosenName, 'locale': chosen['locale'] ?? 'en-GB'},
      isFemale: _isFemaleVoiceMap(chosen),
    );
  }

  static bool _isFemaleVoiceMap(Map<String, String> voice) {
    final gender = (voice['gender'] ?? '').toLowerCase();
    if (gender == 'female') return true;
    if (gender == 'male') return false;
    return isLikelyFemaleBritishVoice(voice['name'] ?? '');
  }

  static bool _isMaleVoiceMap(Map<String, String> voice) {
    final gender = (voice['gender'] ?? '').toLowerCase();
    if (gender == 'male') return true;
    if (gender == 'female') return false;
    return _isLikelyMaleVoice(voice['name'] ?? '');
  }

  static bool isLikelyFemaleBritishVoice(String voiceName) {
    final name = voiceName.toLowerCase();
    if (_isLikelyMaleVoice(name)) return false;
    return _topFemaleClues.any(name.contains) ||
        _generalFemaleClues.any(name.contains);
  }

  static bool _isLikelyMaleVoice(String voiceName) {
    final name = voiceName.toLowerCase();
    return _maleClues.any(name.contains) || _maleWordPattern.hasMatch(name);
  }

  static int _voiceQualityScore(Map<String, String> voice) {
    final name = (voice['name'] ?? '').toLowerCase();
    final quality = (voice['quality'] ?? '').toLowerCase();
    final gender = (voice['gender'] ?? '').toLowerCase();
    var score = 0;

    if (gender == 'female') score += 120;
    if (_topFemaleClues.any(name.contains)) {
      score += 140;
    } else if (_generalFemaleClues.any(name.contains)) {
      score += 100;
    }

    if (name.contains('natural') ||
        name.contains('neural') ||
        name.contains('online') ||
        name.contains('enhanced') ||
        name.contains('premium') ||
        quality.contains('enhanced') ||
        quality.contains('premium')) {
      score += 40;
    }
    if (name.contains('network')) score += 25;
    if (name.contains('local')) score += 10;

    // Demote older robotic / legacy voices so modern neural voices win.
    if (name.contains('hazel')) score -= 30;
    if (name.contains('compact')) score -= 25;
    if (name.contains('espeak') ||
        name.contains('pico') ||
        name.contains('flite')) {
      score -= 80;
    }

    return score;
  }

  Future<void> speak(
    String text, {
    double speechRate = listeningSpeechRate,
  }) async {
    await ensureConfigured(speechRate: speechRate);
    await stop();

    final bundledAsset = resolveBundledAssetPath(_manifest, text);
    if (bundledAsset != null) {
      try {
        _audioPlayer ??= AudioPlayer();
        await _audioPlayer!.play(AssetSource(bundledAsset));
        return;
      } catch (error) {
        debugPrint('Bundled audio playback failed, falling back to TTS: $error');
      }
    }

    if (!_voiceSelected) {
      final voices = await _loadVoicesWithRetry();
      final selection = selectBestBritishFemaleVoice(voices);
      if (selection != null) {
        await _tts.setVoice(selection.voice);
        _voiceSelected = true;
        _femaleVoiceSelected = selection.isFemale;
      }
    }
    if (kIsWeb) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    await _tts.setSpeechRate(speechRate);
    await _tts.setPitch(defaultPitch);
    await _tts.speak(text);
  }

  Future<void> stop() async {
    try {
      await _audioPlayer?.stop();
    } catch (_) {}
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    await stop();
    try {
      await _audioPlayer?.dispose();
    } catch (_) {}
    _audioPlayer = null;
  }
}
