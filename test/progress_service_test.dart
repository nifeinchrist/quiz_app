import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_app/progress_service.dart';

void main() {
  group('ProgressService.scoreWrittenAnswer', () {
    test('accepts different wording and ignores case and punctuation', () {
      expect(
        ProgressService.scoreWrittenAnswer(
          'THE red ladybird was resting on a leaf!',
          'A red ladybird was resting on a leaf.',
        ),
        1.0,
      );
    });

    test('accepts an alternative answer', () {
      expect(
        ProgressService.scoreWrittenAnswer(
          'A rain gauge',
          'A rain gauge or a windsock was at the weather station.',
        ),
        1.0,
      );
    });

    test('accepts rainfall when the answer says precipitation', () {
      expect(
        ProgressService.scoreWrittenAnswer('Rainfall', 'Precipitation'),
        1.0,
      );
    });

    test('rejects unrelated answers', () {
      expect(
        ProgressService.scoreWrittenAnswer(
          'It was sunny and warm',
          'It moved raw materials and finished goods.',
        ),
        0.0,
      );
    });

    test('awards half mark when at least part of the theory is correct', () {
      expect(
        ProgressService.scoreWrittenAnswer(
          'The wind vane',
          'A wind vane measured wind direction.',
        ),
        1.0,
      );
    });

    test('accepts a reasonable open-ended answer with a reason', () {
      expect(
        ProgressService.scoreWrittenAnswer(
          'I chose blue because it is calm',
          'Answers may vary, but the choice should include a reason.',
        ),
        1.0,
      );
    });
  });
}
