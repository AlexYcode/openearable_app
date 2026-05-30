import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/ppg_filter.dart';

void main() {
  group('PpgFilterConfig', () {
    test('default configuration matches specification', () {
      const config = PpgFilterConfig();

      expect(config.analysisWindowSeconds, equals(8.0));
      expect(config.minimumWindowSeconds, equals(4.0));
      expect(config.reevaluationIntervalSeconds, equals(1.0));
      expect(config.detectorMode, equals(PpgDetectorMode.localMaxima));
    });

    test('custom configuration is accepted', () {
      const config = PpgFilterConfig(
        analysisWindowSeconds: 10.0,
        minimumWindowSeconds: 5.0,
        reevaluationIntervalSeconds: 0.5,
        detectorMode: PpgDetectorMode.msptdFastV2,
      );

      expect(config.analysisWindowSeconds, equals(10.0));
      expect(config.minimumWindowSeconds, equals(5.0));
      expect(config.reevaluationIntervalSeconds, equals(0.5));
      expect(config.detectorMode, equals(PpgDetectorMode.msptdFastV2));
    });

    test('valid configuration constraints pass', () {
      // These should all construct successfully
      const config1 = PpgFilterConfig(
        analysisWindowSeconds: 8.0,
        minimumWindowSeconds: 4.0,
      );
      expect(config1.analysisWindowSeconds, equals(8.0));

      const config2 = PpgFilterConfig(minimumWindowSeconds: 1.0);
      expect(config2.minimumWindowSeconds, equals(1.0));

      const config3 = PpgFilterConfig(reevaluationIntervalSeconds: 0.1);
      expect(config3.reevaluationIntervalSeconds, equals(0.1));
    });
  });

  group('PpgFilterConfig detector modes', () {
    test('localMaxima mode is default', () {
      const config = PpgFilterConfig();
      expect(config.detectorMode, equals(PpgDetectorMode.localMaxima));
    });

    test('msptdFastV2 mode can be selected', () {
      const config = PpgFilterConfig(
        detectorMode: PpgDetectorMode.msptdFastV2,
      );
      expect(config.detectorMode, equals(PpgDetectorMode.msptdFastV2));
    });

    test('comparison mode can be selected', () {
      const config = PpgFilterConfig(
        detectorMode: PpgDetectorMode.comparison,
      );
      expect(config.detectorMode, equals(PpgDetectorMode.comparison));
    });
  });

  group('PpgFilter with configuration', () {
    test('PpgFilter accepts default config', () {
      final stream = Stream<PpgOpticalSample>.empty();
      final filter = PpgFilter(
        inputStream: stream,
        sampleFreq: 50.0,
        timestampExponent: -3,
      );

      expect(filter.config.detectorMode, equals(PpgDetectorMode.localMaxima));
      expect(filter.config.analysisWindowSeconds, equals(8.0));
    });

    test('PpgFilter accepts custom config', () {
      final stream = Stream<PpgOpticalSample>.empty();
      const config = PpgFilterConfig(
        detectorMode: PpgDetectorMode.msptdFastV2,
        analysisWindowSeconds: 10.0,
      );
      final filter = PpgFilter(
        inputStream: stream,
        sampleFreq: 50.0,
        timestampExponent: -3,
        config: config,
      );

      expect(filter.config, equals(config));
      expect(filter.config.detectorMode, equals(PpgDetectorMode.msptdFastV2));
      expect(filter.config.analysisWindowSeconds, equals(10.0));
    });
  });

  group('PpgSignalQuality', () {
    test('all enum values are defined', () {
      expect(PpgSignalQuality.unavailable, isNotNull);
      expect(PpgSignalQuality.bad, isNotNull);
      expect(PpgSignalQuality.fair, isNotNull);
      expect(PpgSignalQuality.good, isNotNull);
    });
  });

  group('PpgDetectorMode', () {
    test('all enum values are defined', () {
      expect(PpgDetectorMode.localMaxima, isNotNull);
      expect(PpgDetectorMode.msptdFastV2, isNotNull);
      expect(PpgDetectorMode.comparison, isNotNull);
    });
  });

  group('PpgVitals', () {
    test('valid vitals constructor works', () {
      const vitals = PpgVitals(
        heartRateBpm: 70.0,
        hrvRmssdMs: 35.0,
        signalQuality: PpgSignalQuality.good,
      );

      expect(vitals.heartRateBpm, equals(70.0));
      expect(vitals.hrvRmssdMs, equals(35.0));
      expect(vitals.signalQuality, equals(PpgSignalQuality.good));
    });

    test('invalid vitals have null heart rate and hrv', () {
      const vitals = PpgVitals.invalid();

      expect(vitals.heartRateBpm, isNull);
      expect(vitals.hrvRmssdMs, isNull);
      expect(vitals.signalQuality, equals(PpgSignalQuality.unavailable));
    });

    test('invalid vitals can have quality classification', () {
      const vitals = PpgVitals.invalid(
        signalQuality: PpgSignalQuality.bad,
      );

      expect(vitals.heartRateBpm, isNull);
      expect(vitals.hrvRmssdMs, isNull);
      expect(vitals.signalQuality, equals(PpgSignalQuality.bad));
    });
  });

  group('PpgOpticalSample', () {
    test('constructor and fields work correctly', () {
      const sample = PpgOpticalSample(
        timestamp: 12345,
        red: 100.0,
        ir: 200.0,
        green: 150.0,
        ambient: 50.0,
      );

      expect(sample.timestamp, equals(12345));
      expect(sample.red, equals(100.0));
      expect(sample.ir, equals(200.0));
      expect(sample.green, equals(150.0));
      expect(sample.ambient, equals(50.0));
    });
  });

  group('PpgMotionSample', () {
    test('magnitude calculation is correct', () {
      const sample = PpgMotionSample(
        timestamp: 12345,
        x: 3.0,
        y: 4.0,
        z: 0.0,
      );

      expect(sample.magnitude, closeTo(5.0, 1e-9));
    });

    test('magnitude with zero motion', () {
      const sample = PpgMotionSample(
        timestamp: 12345,
        x: 0.0,
        y: 0.0,
        z: 0.0,
      );

      expect(sample.magnitude, equals(0.0));
    });
  });

  group('PpgTemperatureSample', () {
    test('constructor and fields work correctly', () {
      const sample = PpgTemperatureSample(
        timestamp: 12345,
        celsius: 36.5,
      );

      expect(sample.timestamp, equals(12345));
      expect(sample.celsius, equals(36.5));
    });
  });
}
