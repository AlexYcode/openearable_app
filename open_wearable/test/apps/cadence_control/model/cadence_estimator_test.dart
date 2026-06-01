import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_estimator.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_estimator_config.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_quality.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_reading.dart';

void main() {
  group('CadenceEstimatorConfig', () {
    test('default configuration matches specification', () {
      const config = CadenceEstimatorConfig();

      expect(config.windowSeconds, equals(10.0));
      expect(config.reevaluationIntervalSeconds, equals(1.0));
      expect(config.minCadenceSpm, equals(50.0));
      expect(config.maxCadenceSpm, equals(230.0));
      expect(config.bandpassLowHz, equals(0.7));
      expect(config.bandpassHighHz, equals(4.2));
      expect(config.preferredSampleRateHz, equals(50.0));
      expect(config.fallbackSampleRateHz, equals(25.0));
      expect(config.minActivityLevel, equals(0.05));
      expect(config.minPeriodicityScore, equals(0.4));
      expect(config.maxPeakAgreementErrorSpm, equals(15.0));
      expect(config.smoothingWindowSeconds, equals(5.0));
      expect(config.smoothingAlpha, equals(0.2));
    });

    test('custom configuration is accepted', () {
      const config = CadenceEstimatorConfig(
        windowSeconds: 15.0,
        reevaluationIntervalSeconds: 0.5,
        minCadenceSpm: 60.0,
        maxCadenceSpm: 200.0,
      );

      expect(config.windowSeconds, equals(15.0));
      expect(config.reevaluationIntervalSeconds, equals(0.5));
      expect(config.minCadenceSpm, equals(60.0));
      expect(config.maxCadenceSpm, equals(200.0));
    });

    test('valid configuration constraints pass', () {
      // Should construct successfully
      const config1 = CadenceEstimatorConfig(
        windowSeconds: 4.0,
        minCadenceSpm: 40.0,
        maxCadenceSpm: 250.0,
      );
      expect(config1.windowSeconds, equals(4.0));

      const config2 = CadenceEstimatorConfig(
        bandpassLowHz: 0.5,
        bandpassHighHz: 5.0,
      );
      expect(config2.bandpassLowHz, equals(0.5));
    });
  });

  group('CadenceEstimator basic functionality', () {
    test('handles insufficient samples gracefully', () {
      const config = CadenceEstimatorConfig();
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0, // 0.01s per tick
      );

      final result = estimator.processAccelerometerSample(
        timestamp: 0,
        x: 1.0,
        y: 0.0,
        z: 0.0,
      );

      expect(result, isNull);
    });

    test('returns unavailable when activity is too low', () {
      const config = CadenceEstimatorConfig(minActivityLevel: 0.5);
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0,
      );

      // Feed very low amplitude samples (standing)
      var readingReceived = false;
      for (var i = 0; i < 200; i++) {
        final result = estimator.processAccelerometerSample(
          timestamp: i * 2, // 50 Hz sampling
          x: 0.01,
          y: 0.01,
          z: 0.01,
        );
        if (result != null) {
          expect(result.quality, equals(CadenceQuality.unavailable));
          readingReceived = true;
          break;
        }
      }
      expect(
        readingReceived, 
        isTrue,
        reason: 'Should receive at least one reading indicating unavailable quality',);
    });
  });

  group('CadenceEstimator synthetic signals', () {
    test('detects 100 SPM sinusoidal cadence signal', () {
      const config = CadenceEstimatorConfig();
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0, // 0.01s per tick
      );

      const targetCadenceSpm = 100.0;
      const sampleRateHz = 50.0;
      const cadenceFreqHz = targetCadenceSpm / 60.0; // ~1.67 Hz

      var foundGoodEstimate = false;
      for (var i = 0; i < 800; i++) {
        final t = i / sampleRateHz;
        final magnitude =
            1.0 + 0.5 * sin(2 * pi * cadenceFreqHz * t);

        final result = estimator.processAccelerometerSample(
          timestamp: i * 2, // 2 ticks per sample
          x: magnitude * 0.58, // Approximate isotropic distribution
          y: magnitude * 0.58,
          z: magnitude * 0.58,
        );

        if (result != null && result.stepsPerMinute != null) {
          final error = (result.stepsPerMinute! - targetCadenceSpm).abs();
          if (error < 10) {
            foundGoodEstimate = true;
            expect(result.quality, isNotNull);
            break;
          }
        }
      }

      expect(
        foundGoodEstimate,
        isTrue,
        reason: 'Should detect 100 SPM signal within tolerance',
      );
    });

    test('detects 120 SPM signal', () {
      const config = CadenceEstimatorConfig();
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0,
      );

      const targetCadenceSpm = 120.0;
      const sampleRateHz = 50.0;
      const cadenceFreqHz = targetCadenceSpm / 60.0;

      var foundGoodEstimate = false;
      for (var i = 0; i < 800; i++) {
        final t = i / sampleRateHz;
        final magnitude = 1.0 + 0.5 * sin(2 * pi * cadenceFreqHz * t);

        final result = estimator.processAccelerometerSample(
          timestamp: i * 2,
          x: magnitude * 0.58,
          y: magnitude * 0.58,
          z: magnitude * 0.58,
        );

        if (result != null && result.stepsPerMinute != null) {
          final error = (result.stepsPerMinute! - targetCadenceSpm).abs();
          if (error < 15) {
            foundGoodEstimate = true;
            expect(result.quality, isNotNull);
            break;
          }
        }
      }

      expect(foundGoodEstimate, isTrue);
    });

    test('rejects standing (low activity) fixture', () {
      const config = CadenceEstimatorConfig(
        windowSeconds: 5.0,
        minActivityLevel: 0.1,
      );
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0,
      );

      // Very small noise, simulating standing
      final random = Random(42);
      for (var i = 0; i < 300; i++) {
        final result = estimator.processAccelerometerSample(
          timestamp: i * 2,
          x: 9.81 + (random.nextDouble() - 0.5) * 0.02,
          y: 0.0 + (random.nextDouble() - 0.5) * 0.02,
          z: 0.0 + (random.nextDouble() - 0.5) * 0.02,
        );

        if (result != null &&
            result.quality != CadenceQuality.unavailable) {
          // Should not get good estimates from standing
          expect(
            result.quality == CadenceQuality.poor ||
                result.signalActivityLevel < 0.15,
            isTrue,
          );
        }
      }
    });
  });

  group('CadenceEstimator edge cases', () {
    test('handles zero acceleration', () {
      const config = CadenceEstimatorConfig();
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0,
      );

      for (var i = 0; i < 200; i++) {
        final result = estimator.processAccelerometerSample(
          timestamp: i * 2,
          x: 0.0,
          y: 0.0,
          z: 0.0,
        );
        if (result != null) {
          expect(result.quality, equals(CadenceQuality.unavailable));
        }
      }
    });

    test('handles constant gravity', () {
      const config = CadenceEstimatorConfig();
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0,
      );

      // Constant gravity, no motion
      for (var i = 0; i < 200; i++) {
        final result = estimator.processAccelerometerSample(
          timestamp: i * 2,
          x: 0.0,
          y: 0.0,
          z: 9.81,
        );
        if (result != null) {
          expect(result.quality, equals(CadenceQuality.unavailable));
        }
      }
    });

    test('handles NaN values gracefully', () {
      const config = CadenceEstimatorConfig();
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0,
      );

      // Mix of valid and NaN values
      for (var i = 0; i < 200; i++) {
        final x = i % 3 == 0 ? double.nan : 1.0;
        final result = estimator.processAccelerometerSample(
          timestamp: i * 2,
          x: x,
          y: 1.0,
          z: 1.0,
        );
        // Should not crash
        expect(result, anyOf(isA<CadenceReading>(), isNull));
      }
    });

    test('handles sample rate switching (50 Hz to 25 Hz)', () {
      const config = CadenceEstimatorConfig();
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0,
      );

      // Start with 50 Hz (2 ticks/sample)
      for (var i = 0; i < 300; i++) {
        final t = i / 50.0;
        final magnitude = 1.0 + sin(2 * pi * 1.5 * t);

        estimator.processAccelerometerSample(
          timestamp: i * 2,
          x: magnitude,
          y: 0.0,
          z: 0.0,
        );
      }

      // Switch to 25 Hz (4 ticks/sample)
      var readingFound = false;
      for (var i = 0; i < 200; i++) {
        final t = (300 + i) / 25.0;
        final magnitude = 1.0 + sin(2 * pi * 1.5 * t);

        final result = estimator.processAccelerometerSample(
          timestamp: (300 * 2) + (i * 4),
          x: magnitude,
          y: 0.0,
          z: 0.0,
        );

        // Should eventually return a reading
        if (result != null && result.stepsPerMinute != null) {
          expect(
            result.stepsPerMinute! > 50 && result.stepsPerMinute! < 230,
            isTrue,
          );
          readingFound = true;
          break;
        }
      }
      expect(
        readingFound, 
        isTrue,
        reason: 'Should produce a reading after sample rate switch',
      );
    });
  });

  group('CadenceEstimator determinism', () {
    test('produces consistent results on same input', () {
      const config = CadenceEstimatorConfig();

      CadenceReading? result1;
      {
        final estimator = CadenceEstimator(
          config: config,
          ticksPerSecond: 100.0,
        );

        for (var i = 0; i < 600; i++) {
          final t = i / 50.0;
          final magnitude = 1.0 + 0.4 * sin(2 * pi * 1.8 * t);

          final result = estimator.processAccelerometerSample(
            timestamp: i * 2,
            x: magnitude * 0.6,
            y: magnitude * 0.6,
            z: magnitude * 0.6,
          );

          if (result != null && result.stepsPerMinute != null) {
            result1 = result;
            break;
          }
        }
      }

      CadenceReading? result2;
      {
        final estimator = CadenceEstimator(
          config: config,
          ticksPerSecond: 100.0,
        );

        for (var i = 0; i < 600; i++) {
          final t = i / 50.0;
          final magnitude = 1.0 + 0.4 * sin(2 * pi * 1.8 * t);

          final result = estimator.processAccelerometerSample(
            timestamp: i * 2,
            x: magnitude * 0.6,
            y: magnitude * 0.6,
            z: magnitude * 0.6,
          );

          if (result != null && result.stepsPerMinute != null) {
            result2 = result;
            break;
          }
        }
      }

      expect(result1, isNotNull);
      expect(result2, isNotNull);
      if (result1 != null && result2 != null) {
        expect(
          (result1.stepsPerMinute! - result2.stepsPerMinute!).abs(),
          lessThan(0.1),
        );
      }
    });
  });
}
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_estimator.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_estimator_config.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_quality.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_reading.dart';

void main() {
  group('CadenceEstimatorConfig', () {
    test('default configuration matches specification', () {
      const config = CadenceEstimatorConfig();

      expect(config.windowSeconds, equals(10.0));
      expect(config.reevaluationIntervalSeconds, equals(1.0));
      expect(config.minCadenceSpm, equals(50.0));
      expect(config.maxCadenceSpm, equals(230.0));
      expect(config.bandpassLowHz, equals(0.7));
      expect(config.bandpassHighHz, equals(4.2));
      expect(config.preferredSampleRateHz, equals(50.0));
      expect(config.fallbackSampleRateHz, equals(25.0));
      expect(config.minActivityLevel, equals(0.05));
      expect(config.minPeriodicityScore, equals(0.4));
      expect(config.maxPeakAgreementErrorSpm, equals(15.0));
      expect(config.smoothingWindowSeconds, equals(5.0));
      expect(config.smoothingAlpha, equals(0.2));
    });

    test('custom configuration is accepted', () {
      const config = CadenceEstimatorConfig(
        windowSeconds: 15.0,
        reevaluationIntervalSeconds: 0.5,
        minCadenceSpm: 60.0,
        maxCadenceSpm: 200.0,
      );

      expect(config.windowSeconds, equals(15.0));
      expect(config.reevaluationIntervalSeconds, equals(0.5));
      expect(config.minCadenceSpm, equals(60.0));
      expect(config.maxCadenceSpm, equals(200.0));
    });

    test('valid configuration constraints pass', () {
      // Should construct successfully
      const config1 = CadenceEstimatorConfig(
        windowSeconds: 4.0,
        minCadenceSpm: 40.0,
        maxCadenceSpm: 250.0,
      );
      expect(config1.windowSeconds, equals(4.0));

      const config2 = CadenceEstimatorConfig(
        bandpassLowHz: 0.5,
        bandpassHighHz: 5.0,
      );
      expect(config2.bandpassLowHz, equals(0.5));
    });
  });

  group('CadenceEstimator basic functionality', () {
    test('handles insufficient samples gracefully', () {
      const config = CadenceEstimatorConfig();
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0, // 0.01s per tick
      );

      final result = estimator.processAccelerometerSample(
        timestamp: 0,
        x: 1.0,
        y: 0.0,
        z: 0.0,
      );

      expect(result, isNull);
    });

    test('returns unavailable when activity is too low', () {
      const config = CadenceEstimatorConfig(minActivityLevel: 0.5);
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0,
      );

      // Feed very low amplitude samples (standing)
      var readingReceived = false;
      for (var i = 0; i < 200; i++) {
        final result = estimator.processAccelerometerSample(
          timestamp: i * 2, // 50 Hz sampling
          x: 0.01,
          y: 0.01,
          z: 0.01,
        );
        if (result != null) {
          expect(result.quality, equals(CadenceQuality.unavailable));
          readingReceived = true;
          break;
        }
      }
      expect(
        readingReceived,
        isTrue,
        reason: 'Should produce at least one reading',
      );
    });
  });

  group('CadenceEstimator synthetic signals', () {
    test('detects 100 SPM sinusoidal cadence signal', () {
      const config = CadenceEstimatorConfig();
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0, // 0.01s per tick
      );

      const targetCadenceSpm = 100.0;
      const sampleRateHz = 50.0;
      const cadenceFreqHz = targetCadenceSpm / 60.0; // ~1.67 Hz

      var foundGoodEstimate = false;
      for (var i = 0; i < 800; i++) {
        final t = i / sampleRateHz;
        final magnitude = 1.0 + 0.5 * sin(2 * pi * cadenceFreqHz * t);

        final result = estimator.processAccelerometerSample(
          timestamp: i * 2, // 2 ticks per sample
          x: magnitude * 0.58, // Approximate isotropic distribution
          y: magnitude * 0.58,
          z: magnitude * 0.58,
        );

        if (result != null && result.stepsPerMinute != null) {
          final error = (result.stepsPerMinute! - targetCadenceSpm).abs();
          if (error < 10) {
            foundGoodEstimate = true;
            expect(result.quality, isNotNull);
            break;
          }
        }
      }

      expect(
        foundGoodEstimate,
        isTrue,
        reason: 'Should detect 100 SPM signal within tolerance',
      );
    });

    test('detects 120 SPM signal', () {
      const config = CadenceEstimatorConfig();
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0,
      );

      const targetCadenceSpm = 120.0;
      const sampleRateHz = 50.0;
      const cadenceFreqHz = targetCadenceSpm / 60.0;

      var foundGoodEstimate = false;
      for (var i = 0; i < 800; i++) {
        final t = i / sampleRateHz;
        final magnitude = 1.0 + 0.5 * sin(2 * pi * cadenceFreqHz * t);

        final result = estimator.processAccelerometerSample(
          timestamp: i * 2,
          x: magnitude * 0.58,
          y: magnitude * 0.58,
          z: magnitude * 0.58,
        );

        if (result != null && result.stepsPerMinute != null) {
          final error = (result.stepsPerMinute! - targetCadenceSpm).abs();
          if (error < 15) {
            foundGoodEstimate = true;
            expect(result.quality, isNotNull);
            break;
          }
        }
      }

      expect(foundGoodEstimate, isTrue);
    });

    test('rejects standing (low activity) fixture', () {
      const config = CadenceEstimatorConfig(
        windowSeconds: 5.0,
        minActivityLevel: 0.1,
      );
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0,
      );

      // Very small noise, simulating standing
      final random = Random(42);
      for (var i = 0; i < 300; i++) {
        final result = estimator.processAccelerometerSample(
          timestamp: i * 2,
          x: 9.81 + (random.nextDouble() - 0.5) * 0.02,
          y: 0.0 + (random.nextDouble() - 0.5) * 0.02,
          z: 0.0 + (random.nextDouble() - 0.5) * 0.02,
        );

        if (result != null && result.quality != CadenceQuality.unavailable) {
          // Should not get good estimates from standing
          expect(
            result.quality == CadenceQuality.poor ||
                result.signalActivityLevel < 0.15,
            isTrue,
          );
        }
      }
    });
  });

  group('CadenceEstimator edge cases', () {
    test('handles zero acceleration', () {
      const config = CadenceEstimatorConfig();
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0,
      );

      for (var i = 0; i < 200; i++) {
        final result = estimator.processAccelerometerSample(
          timestamp: i * 2,
          x: 0.0,
          y: 0.0,
          z: 0.0,
        );
        if (result != null) {
          expect(result.quality, equals(CadenceQuality.unavailable));
        }
      }
    });

    test('handles constant gravity', () {
      const config = CadenceEstimatorConfig();
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0,
      );

      // Constant gravity, no motion
      for (var i = 0; i < 200; i++) {
        final result = estimator.processAccelerometerSample(
          timestamp: i * 2,
          x: 0.0,
          y: 0.0,
          z: 9.81,
        );
        if (result != null) {
          expect(result.quality, equals(CadenceQuality.unavailable));
        }
      }
    });

    test('handles NaN values gracefully', () {
      const config = CadenceEstimatorConfig();
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0,
      );

      // Mix of valid and NaN values
      for (var i = 0; i < 200; i++) {
        final x = i % 3 == 0 ? double.nan : 1.0;
        final result = estimator.processAccelerometerSample(
          timestamp: i * 2,
          x: x,
          y: 1.0,
          z: 1.0,
        );
        // Should not crash
        expect(result, anyOf(isA<CadenceReading>(), isNull));
      }
    });

    test('handles sample rate switching (50 Hz to 25 Hz)', () {
      const config = CadenceEstimatorConfig();
      final estimator = CadenceEstimator(
        config: config,
        ticksPerSecond: 100.0,
      );

      // Start with 50 Hz (2 ticks/sample)
      for (var i = 0; i < 300; i++) {
        final t = i / 50.0;
        final magnitude = 1.0 + sin(2 * pi * 1.5 * t);

        estimator.processAccelerometerSample(
          timestamp: i * 2,
          x: magnitude,
          y: 0.0,
          z: 0.0,
        );
      }

      // Switch to 25 Hz (4 ticks/sample)
      var readingFound = false;
      for (var i = 0; i < 200; i++) {
        final t = (300 + i) / 25.0;
        final magnitude = 1.0 + sin(2 * pi * 1.5 * t);

        final result = estimator.processAccelerometerSample(
          timestamp: (300 * 2) + (i * 4),
          x: magnitude,
          y: 0.0,
          z: 0.0,
        );

        // Should eventually return a reading
        if (result != null && result.stepsPerMinute != null) {
          expect(
            result.stepsPerMinute! > 50 && result.stepsPerMinute! < 230,
            isTrue,
          );
          readingFound = true;
          break;
        }
      }
      expect(
        readingFound,
        isTrue,
        reason: 'Should produce reading after sample rate switch',
      );
    });
  });

  group('CadenceEstimator determinism', () {
    test('produces consistent results on same input', () {
      const config = CadenceEstimatorConfig();

      CadenceReading? result1;
      {
        final estimator = CadenceEstimator(
          config: config,
          ticksPerSecond: 100.0,
        );

        for (var i = 0; i < 600; i++) {
          final t = i / 50.0;
          final magnitude = 1.0 + 0.4 * sin(2 * pi * 1.8 * t);

          final result = estimator.processAccelerometerSample(
            timestamp: i * 2,
            x: magnitude * 0.6,
            y: magnitude * 0.6,
            z: magnitude * 0.6,
          );

          if (result != null && result.stepsPerMinute != null) {
            result1 = result;
            break;
          }
        }
      }

      CadenceReading? result2;
      {
        final estimator = CadenceEstimator(
          config: config,
          ticksPerSecond: 100.0,
        );

        for (var i = 0; i < 600; i++) {
          final t = i / 50.0;
          final magnitude = 1.0 + 0.4 * sin(2 * pi * 1.8 * t);

          final result = estimator.processAccelerometerSample(
            timestamp: i * 2,
            x: magnitude * 0.6,
            y: magnitude * 0.6,
            z: magnitude * 0.6,
          );

          if (result != null && result.stepsPerMinute != null) {
            result2 = result;
            break;
          }
        }
      }

      expect(result1, isNotNull);
      expect(result2, isNotNull);
      if (result1 != null && result2 != null) {
        expect(
          (result1.stepsPerMinute! - result2.stepsPerMinute!).abs(),
          lessThan(0.1),
        );
      }
    });
  });
}
