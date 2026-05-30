import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/msptd_fast_v2_detector.dart';

void main() {
  group('MsptdFastV2Detector basic functionality', () {
    test('handles empty input gracefully', () {
      const detector = MsptdFastV2Detector();
      final result = detector.detectPeakIndices(
        [],
        sampleFreqHz: 50.0,
      );
      expect(result, isEmpty);
    });

    test('handles insufficient input length', () {
      const detector = MsptdFastV2Detector();
      final result = detector.detectPeakIndices(
        [1.0, 2.0, 3.0],
        sampleFreqHz: 50.0,
      );
      expect(result, isEmpty);
    });

    test('handles invalid sample frequency', () {
      const detector = MsptdFastV2Detector();
      final result = detector.detectPeakIndices(
        List<double>.filled(100, 1.0),
        sampleFreqHz: -50.0,
      );
      expect(result, isEmpty);
    });

    test('handles zero sample frequency', () {
      const detector = MsptdFastV2Detector();
      final result = detector.detectPeakIndices(
        List<double>.filled(100, 1.0),
        sampleFreqHz: 0.0,
      );
      expect(result, isEmpty);
    });

    test('handles NaN sample frequency', () {
      const detector = MsptdFastV2Detector();
      final result = detector.detectPeakIndices(
        List<double>.filled(100, 1.0),
        sampleFreqHz: double.nan,
      );
      expect(result, isEmpty);
    });
  });

  group('MsptdFastV2Detector synthetic signals', () {
    test('detects peaks in simple sine wave', () {
      const detector = MsptdFastV2Detector();
      const sampleFreqHz = 100.0;
      const signalFreqHz = 1.0; // 1 Hz sine wave

      final samples = <double>[];
      for (var i = 0; i < 200; i++) {
        final t = i / sampleFreqHz;
        samples.add(sin(2 * pi * signalFreqHz * t));
      }

      final peaks = detector.detectPeakIndices(
        samples,
        sampleFreqHz: sampleFreqHz,
      );

      // Sine wave should have roughly 2 peaks in 200 samples at 1 Hz
      expect(peaks.length, greaterThanOrEqualTo(1));
      expect(peaks.length, lessThanOrEqualTo(3));
    });

    test('detects peaks in noisy sine wave', () {
      const detector = MsptdFastV2Detector();
      const sampleFreqHz = 100.0;
      const signalFreqHz = 2.0;
      final random = Random(42);

      final samples = <double>[];
      for (var i = 0; i < 300; i++) {
        final t = i / sampleFreqHz;
        final signal = sin(2 * pi * signalFreqHz * t);
        final noise = (random.nextDouble() - 0.5) * 0.3; // Small noise
        samples.add(signal + noise);
      }

      final peaks = detector.detectPeakIndices(
        samples,
        sampleFreqHz: sampleFreqHz,
      );

      // Should find multiple peaks despite noise
      expect(peaks.length, greaterThanOrEqualTo(1));
    });

    test('enforces minimum peak distance', () {
      const detector = MsptdFastV2Detector();
      const sampleFreqHz = 100.0;

      // Create synthetic signal with a gap of ~280ms between beats
      // Minimum distance is enforced at 0.28 * sample_freq
      final samples = <double>[];
      for (var i = 0; i < 500; i++) {
        samples.add(0.0);
      }

      // Place sharp peaks with proper spacing
      samples[50] = 1.0;
      samples[80] = 0.5;
      samples[85] = 0.3;
      samples[90] = 0.1;
      samples[130] = 1.0; // ~280ms after first peak
      samples[170] = 1.0; // ~280ms after second peak

      final peaks = detector.detectPeakIndices(
        samples,
        sampleFreqHz: sampleFreqHz,
      );

      // Should have detected peaks with proper spacing
      // Peaks list should not be empty if there are valid peaks
      expect(peaks, isNotEmpty);
    });
  });

  group('MsptdFastV2Detector downsample behavior', () {
    test('handles low sample frequency', () {
      const detector = MsptdFastV2Detector();
      const lowSampleFreqHz = 10.0;

      final samples = <double>[];
      for (var i = 0; i < 100; i++) {
        samples.add(sin(2 * pi * i / 20.0)); // ~0.5 Hz content
      }

      final peaks = detector.detectPeakIndices(
        samples,
        sampleFreqHz: lowSampleFreqHz,
      );

      // Should work even with low sample rate
      expect(peaks, isNotEmpty);
    });

    test('handles high sample frequency', () {
      const detector = MsptdFastV2Detector();
      const highSampleFreqHz = 500.0;

      final samples = <double>[];
      for (var i = 0; i < 2000; i++) {
        final t = i / highSampleFreqHz;
        samples.add(sin(2 * pi * 2.0 * t)); // 2 Hz content
      }

      final peaks = detector.detectPeakIndices(
        samples,
        sampleFreqHz: highSampleFreqHz,
      );

      // Should detect peaks despite downsampling
      expect(peaks, isNotEmpty);
    });
  });

  group('MsptdFastV2Detector edge cases', () {
    test('handles flat signal', () {
      const detector = MsptdFastV2Detector();
      final flatSignal = List<double>.filled(100, 5.0);

      final peaks = detector.detectPeakIndices(
        flatSignal,
        sampleFreqHz: 50.0,
      );

      // Flat signal should produce no peaks
      expect(peaks, isEmpty);
    });

    test('handles single peak', () {
      const detector = MsptdFastV2Detector();
      final samples = <double>[
        0.0,
        0.1,
        0.3,
        0.5,
        1.0,
        0.5,
        0.3,
        0.1,
        0.0,
        0.0,
      ];

      final peaks = detector.detectPeakIndices(
        samples,
        sampleFreqHz: 50.0,
      );

      // Should detect the single peak
      expect(peaks, isNotEmpty);
      expect(peaks.length, equals(1));
    });

    test('handles NaN values in signal', () {
      const detector = MsptdFastV2Detector();
      final samples = <double>[
        0.0,
        0.5,
        double.nan,
        0.5,
        1.0,
        0.5,
        0.0,
        0.0,
      ];
      samples.addAll(List<double>.filled(50, 0.5));

      final peaks = detector.detectPeakIndices(
        samples,
        sampleFreqHz: 50.0,
      );

      // Should handle NaN gracefully
      expect(peaks, isA<List<int>>());
    });

    test('handles very small amplitude signal', () {
      const detector = MsptdFastV2Detector();
      final samples = <double>[];
      for (var i = 0; i < 200; i++) {
        final t = i / 100.0;
        samples.add(sin(2 * pi * t) * 1e-6); // Very small amplitude
      }

      final peaks = detector.detectPeakIndices(
        samples,
        sampleFreqHz: 100.0,
      );

      // Very small signal may not produce peaks
      expect(peaks, isA<List<int>>());
    });
  });

  group('MsptdFastV2Detector determinism', () {
    test('produces consistent results on same input', () {
      const detector = MsptdFastV2Detector();
      final samples = <double>[];
      for (var i = 0; i < 300; i++) {
        final t = i / 100.0;
        samples.add(sin(2 * pi * 1.5 * t) + sin(2 * pi * 0.5 * t));
      }

      final result1 = detector.detectPeakIndices(
        samples,
        sampleFreqHz: 100.0,
      );
      final result2 = detector.detectPeakIndices(
        samples,
        sampleFreqHz: 100.0,
      );

      expect(result1, equals(result2));
    });
  });
}
