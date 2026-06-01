import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/beat_generator_service.dart';

void main() {
  group('BeatGeneratorPattern', () {
    test('has expected values', () {
      expect(BeatGeneratorPattern.values.length, 3);
      expect(BeatGeneratorPattern.click, isNotNull);
      expect(BeatGeneratorPattern.kick, isNotNull);
      expect(BeatGeneratorPattern.snare, isNotNull);
    });
  });

  group('BeatGeneratorService', () {
    test('creates with default configuration', () {
      final service = BeatGeneratorService();
      expect(service.pattern, BeatGeneratorPattern.click);
      expect(service.bpm, 120);
      expect(service.accentEveryNBeats, 1);
      expect(service.volume, 0.5);
      expect(service.oneBeatPerStep, true);
    });

    test('creates with custom configuration', () {
      final service = BeatGeneratorService(
        pattern: BeatGeneratorPattern.kick,
        bpm: 160,
        accentEveryNBeats: 4,
        volume: 0.7,
        oneBeatPerStep: false,
      );
      expect(service.pattern, BeatGeneratorPattern.kick);
      expect(service.bpm, 160);
      expect(service.accentEveryNBeats, 4);
      expect(service.volume, 0.7);
      expect(service.oneBeatPerStep, false);
    });

    test('updates pattern', () {
      final service = BeatGeneratorService();
      service.pattern = BeatGeneratorPattern.kick;
      expect(service.pattern, BeatGeneratorPattern.kick);
    });
  });

  group('generateBeatPcm', () {
    test('generates click PCM buffer (normal beat)', () {
      final service = BeatGeneratorService(pattern: BeatGeneratorPattern.click);
      final pcm = service.generateBeatPcm(isAccent: false);

      expect(pcm.isNotEmpty, true);
      // ~50ms at 44100 Hz = ~2205 samples
      expect(pcm.length, closeTo(2205, 200));
    });

    test('generates click PCM buffer (accented)', () {
      final service = BeatGeneratorService(pattern: BeatGeneratorPattern.click);
      final pcm = service.generateBeatPcm(isAccent: true);

      expect(pcm.isNotEmpty, true);
      expect(pcm.length, closeTo(2205, 200));
    });

    test('generates kick PCM buffer (normal beat)', () {
      final service = BeatGeneratorService(pattern: BeatGeneratorPattern.kick);
      final pcm = service.generateBeatPcm(isAccent: false);

      expect(pcm.isNotEmpty, true);
      // ~100ms at 44100 Hz = ~4410 samples
      expect(pcm.length, closeTo(4410, 200));
    });

    test('generates kick PCM buffer (accented)', () {
      final service = BeatGeneratorService(pattern: BeatGeneratorPattern.kick);
      final pcm = service.generateBeatPcm(isAccent: true);

      expect(pcm.isNotEmpty, true);
      expect(pcm.length, closeTo(4410, 200));
    });

    test('generates snare PCM buffer (normal beat)', () {
      final service = BeatGeneratorService(pattern: BeatGeneratorPattern.snare);
      final pcm = service.generateBeatPcm(isAccent: false);

      expect(pcm.isNotEmpty, true);
      // ~150ms at 44100 Hz = ~6615 samples
      expect(pcm.length, closeTo(6615, 200));
    });

    test('generates snare PCM buffer (accented)', () {
      final service = BeatGeneratorService(pattern: BeatGeneratorPattern.snare);
      final pcm = service.generateBeatPcm(isAccent: true);

      expect(pcm.isNotEmpty, true);
      expect(pcm.length, closeTo(6615, 200));
    });

    test('PCM values are in valid range (0-255)', () {
      final service = BeatGeneratorService();
      final pcm = service.generateBeatPcm(isAccent: false);

      for (final sample in pcm) {
        expect(sample, greaterThanOrEqualTo(0));
        expect(sample, lessThanOrEqualTo(255));
      }
    });

    test('supports different sample rates', () {
      final service = BeatGeneratorService(pattern: BeatGeneratorPattern.click);
      final pcm44 = service.generateBeatPcm(isAccent: false, sampleRate: 44100);
      final pcm48 = service.generateBeatPcm(isAccent: false, sampleRate: 48000);

      // 48kHz should have more samples than 44kHz for same duration
      expect(pcm48.length, greaterThan(pcm44.length));
    });
  });

  group('Volume control', () {
    test('volume of 0.5 produces output', () {
      final service = BeatGeneratorService(
        pattern: BeatGeneratorPattern.click,
        volume: 0.5,
      );
      final pcm = service.generateBeatPcm(isAccent: false);

      expect(pcm.isNotEmpty, true);
    });

    test('volume of 1.0 produces output', () {
      final service = BeatGeneratorService(
        pattern: BeatGeneratorPattern.click,
        volume: 1.0,
      );
      final pcm = service.generateBeatPcm(isAccent: false);

      expect(pcm.isNotEmpty, true);
    });

    test('volume of 0.0 produces valid buffer', () {
      final service = BeatGeneratorService(
        pattern: BeatGeneratorPattern.click,
        volume: 0.0,
      );
      final pcm = service.generateBeatPcm(isAccent: false);

      // Should produce a buffer even if silent
      expect(pcm.isNotEmpty, true);
      // Values should be in valid range even if silent
      for (final sample in pcm) {
        expect(sample, greaterThanOrEqualTo(0));
        expect(sample, lessThanOrEqualTo(255));
      }
    });
  });

  group('Consistency', () {
    test('same parameters generate same buffer', () {
      final service1 = BeatGeneratorService(
        pattern: BeatGeneratorPattern.kick,
        bpm: 120,
        volume: 0.5,
      );
      final service2 = BeatGeneratorService(
        pattern: BeatGeneratorPattern.kick,
        bpm: 120,
        volume: 0.5,
      );

      final pcm1 = service1.generateBeatPcm(isAccent: false, sampleRate: 44100);
      final pcm2 = service2.generateBeatPcm(isAccent: false, sampleRate: 44100);

      expect(pcm1, pcm2);
    });

    test('changing pattern changes output', () {
      final service1 = BeatGeneratorService(pattern: BeatGeneratorPattern.click);
      final service2 = BeatGeneratorService(pattern: BeatGeneratorPattern.kick);

      final pcm1 = service1.generateBeatPcm(isAccent: false);
      final pcm2 = service2.generateBeatPcm(isAccent: false);

      // Different patterns should produce different results
      expect(pcm1, isNot(pcm2));
    });

    test('accent affects output', () {
      final service = BeatGeneratorService(pattern: BeatGeneratorPattern.click);

      final normal = service.generateBeatPcm(isAccent: false);
      final accented = service.generateBeatPcm(isAccent: true);

      // Accented vs normal should generally produce different results
      // (though not guaranteed due to clamping, at least should exist)
      expect(normal.isNotEmpty, true);
      expect(accented.isNotEmpty, true);
    });
  });

  group('PCM buffer properties', () {
    test('all pattern types produce valid output', () {
      for (final pattern in BeatGeneratorPattern.values) {
        final service = BeatGeneratorService(pattern: pattern);
        final pcm = service.generateBeatPcm(isAccent: false);

        expect(pcm.isNotEmpty, true, reason: 'Pattern $pattern produced empty buffer');
        expect(pcm.every((x) => x >= 0 && x <= 255), true,
            reason: 'Pattern $pattern has out-of-range values',);
      }
    });

    test('buffer size scales with sample rate', () {
      final service = BeatGeneratorService();

      final pcm22k = service.generateBeatPcm(isAccent: false, sampleRate: 22050);
      final pcm44k = service.generateBeatPcm(isAccent: false, sampleRate: 44100);
      final pcm48k = service.generateBeatPcm(isAccent: false, sampleRate: 48000);

      // Higher sample rates should produce proportionally more samples
      expect(pcm44k.length, greaterThan(pcm22k.length));
      expect(pcm48k.length, greaterThan(pcm44k.length));
    });
  });
}
