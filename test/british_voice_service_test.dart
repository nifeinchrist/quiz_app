import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_app/services/british_voice_service.dart';

void main() {
  test('prefers high-quality British female neural voice over legacy or male voices', () {
    final selection = BritishVoiceService.selectBestBritishFemaleVoice([
      {'name': 'en-gb-x-gbd-network', 'locale': 'en-GB'},
      {'name': 'Microsoft Hazel Desktop', 'locale': 'en-GB'},
      {'name': 'Microsoft Sonia Online (Natural) - English (United Kingdom)', 'locale': 'en-GB'},
      {'name': 'Samantha', 'locale': 'en-US'},
    ]);

    expect(selection, isNotNull);
    expect(selection!.isFemale, isTrue);
    expect(selection.voice['name'], contains('Sonia'));
  });

  test('recognizes Google Android British female voices over male voices', () {
    final selection = BritishVoiceService.selectBestBritishFemaleVoice([
      {'name': 'en-gb-x-rjs-local', 'locale': 'en_GB'},
      {'name': 'en-gb-x-gbc-network', 'locale': 'en_GB'},
    ]);

    expect(selection, isNotNull);
    expect(selection!.isFemale, isTrue);
    expect(selection.voice['name'], 'en-gb-x-gbc-network');
  });

  test('marks fallback male voice as non-female when no female voice exists', () {
    final selection = BritishVoiceService.selectBestBritishFemaleVoice([
      {'name': 'Daniel', 'locale': 'en-GB'},
    ]);

    expect(selection, isNotNull);
    expect(selection!.isFemale, isFalse);
    expect(selection.voice['name'], 'Daniel');
  });

  test('uses iOS gender and quality metadata when voice name is unfamiliar', () {
    final selection = BritishVoiceService.selectBestBritishFemaleVoice([
      {'name': 'Arthur', 'locale': 'en-GB', 'gender': 'male', 'quality': 'default'},
      {'name': 'Charlotte', 'locale': 'en-GB', 'gender': 'female', 'quality': 'enhanced'},
    ]);

    expect(selection, isNotNull);
    expect(selection!.isFemale, isTrue);
    expect(selection.voice['name'], 'Charlotte');
  });

  test('resolves bundled MP3 asset path from manifest text', () {
    final path = BritishVoiceService.resolveBundledAssetPath(
      {'Brilliant spelling!': 'audio/clip_0001.mp3'},
      '  Brilliant spelling!  ',
    );

    expect(path, 'audio/clip_0001.mp3');
  });
}
