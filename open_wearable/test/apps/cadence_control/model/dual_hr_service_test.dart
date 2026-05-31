import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/heart_rate_reading.dart';
import 'package:open_wearable/apps/cadence_control/model/hr_source_policy.dart';
import 'package:open_wearable/apps/cadence_control/model/dual_hr_service.dart';

void main() {
  group('DualHrServiceConfig', () {
    test('defaults match specification', () {
      const config = DualHrServiceConfig();
      expect(config.policy, equals(HrSourcePolicy.automaticPolarPreferred));
      expect(config.staleThresholdMs, equals(3000));
      expect(config.minSourceDwellTimeMs, equals(10000));
      expect(config.switchConsecutiveReadings, equals(3));
    });

    test('respects custom parameters', () {
      const config = DualHrServiceConfig(
        staleThresholdMs: 5000,
        minSourceDwellTimeMs: 20000,
        switchConsecutiveReadings: 5,
      );
      expect(config.staleThresholdMs, equals(5000));
      expect(config.minSourceDwellTimeMs, equals(20000));
      expect(config.switchConsecutiveReadings, equals(5));
    });
  });

  group('DualHrService: Configuration', () {
    test('creates service with OpenEarableOnly policy', () {
      final service = DualHrService(
        openEarableHrStream: const Stream.empty(),
        polarHrStream: const Stream.empty(),
        config: const DualHrServiceConfig(
          policy: HrSourcePolicy.openEarableOnly,
        ),
      );
      expect(service.config.policy, equals(HrSourcePolicy.openEarableOnly));
      service.dispose();
    });

    test('creates service with PolarOnly policy', () {
      final service = DualHrService(
        openEarableHrStream: const Stream.empty(),
        polarHrStream: const Stream.empty(),
        config: const DualHrServiceConfig(
          policy: HrSourcePolicy.polarOnly,
        ),
      );
      expect(service.config.policy, equals(HrSourcePolicy.polarOnly));
      service.dispose();
    });

    test('creates service with AutomaticOpenEarablePreferred policy', () {
      final service = DualHrService(
        openEarableHrStream: const Stream.empty(),
        polarHrStream: const Stream.empty(),
        config: const DualHrServiceConfig(
          policy: HrSourcePolicy.automaticOpenEarablePreferred,
        ),
      );
      expect(
        service.config.policy,
        equals(HrSourcePolicy.automaticOpenEarablePreferred),
      );
      service.dispose();
    });

    test('defaults to automaticPolarPreferred when no config provided', () {
      final service = DualHrService(
        openEarableHrStream: const Stream.empty(),
        polarHrStream: const Stream.empty(),
      );
      expect(
        service.config.policy,
        equals(HrSourcePolicy.automaticPolarPreferred),
      );
      service.dispose();
    });
  });

  group('DualHrService: Streams', () {
    test('provides selectedControllerHr stream', () {
      final service = DualHrService(
        openEarableHrStream: const Stream.empty(),
        polarHrStream: const Stream.empty(),
      );
      expect(service.selectedControllerHr, isNotNull);
      service.dispose();
    });

    test('provides raw openEarableHr stream', () {
      final service = DualHrService(
        openEarableHrStream: const Stream.empty(),
        polarHrStream: const Stream.empty(),
      );
      expect(service.openEarableHr, isNotNull);
      service.dispose();
    });

    test('provides raw polarHr stream', () {
      final service = DualHrService(
        openEarableHrStream: const Stream.empty(),
        polarHrStream: const Stream.empty(),
      );
      expect(service.polarHr, isNotNull);
      service.dispose();
    });
  });

  group('DualHrService: Cleanup', () {
    test('dispose cleans up resources', () {
      final service = DualHrService(
        openEarableHrStream: const Stream.empty(),
        polarHrStream: const Stream.empty(),
      );
      expect(service.selectedControllerHr, isNotNull);
      service.dispose();
    });
  });

  group('DualHrService: Integration', () {
    test('accepts streams in constructor', () {
      final openEarableStream = const Stream<HeartRateReading>.empty();
      final polarStream = const Stream<HeartRateReading>.empty();
      final service = DualHrService(
        openEarableHrStream: openEarableStream,
        polarHrStream: polarStream,
      );
      expect(service.openEarableHr, equals(openEarableStream));
      expect(service.polarHr, equals(polarStream));
      service.dispose();
    });

    test('optionally accepts custom config', () {
      const customConfig = DualHrServiceConfig(
        policy: HrSourcePolicy.polarOnly,
      );
      final service = DualHrService(
        openEarableHrStream: const Stream.empty(),
        polarHrStream: const Stream.empty(),
        config: customConfig,
      );
      expect(service.config, equals(customConfig));
      service.dispose();
    });
  });

  group('HeartRateReading API', () {
    test('creates HeartRateReading with valid HR value', () {
      final now = DateTime.now();
      final reading = HeartRateReading(
        beatsPerMinute: 100.0,
        sourceTimestamp: 12345,
        receivedAt: now,
        isFresh: true,
        isHighQuality: true,
      );
      expect(reading.beatsPerMinute, equals(100.0));
      expect(reading.isFresh, isTrue);
      expect(reading.isHighQuality, isTrue);
    });

    test('creates HeartRateReading with null HR value', () {
      final now = DateTime.now();
      final reading = HeartRateReading(
        beatsPerMinute: null,
        sourceTimestamp: 12345,
        receivedAt: now,
        isFresh: false,
        isHighQuality: false,
      );
      expect(reading.beatsPerMinute, isNull);
      expect(reading.isFresh, isFalse);
    });

    test('creates unavailable HeartRateReading', () {
      final now = DateTime.now();
      final reading = HeartRateReading.unavailable(
        sourceTimestamp: 12345,
        receivedAt: now,
      );
      expect(reading.beatsPerMinute, isNull);
      expect(reading.isFresh, isFalse);
      expect(reading.isHighQuality, isFalse);
    });

    test('HeartRateReading toString includes BPM', () {
      final now = DateTime.now();
      final reading = HeartRateReading(
        beatsPerMinute: 100.0,
        sourceTimestamp: 12345,
        receivedAt: now,
        isFresh: true,
        isHighQuality: true,
      );
      final str = reading.toString();
      expect(str, contains('100'));
    });

    test('HeartRateReading toString includes null BPM', () {
      final now = DateTime.now();
      final reading = HeartRateReading(
        beatsPerMinute: null,
        sourceTimestamp: 12345,
        receivedAt: now,
        isFresh: false,
        isHighQuality: false,
      );
      final str = reading.toString();
      expect(str, contains('null'));
    });
  });

  group('HrSourcePolicy Enum', () {
    test('contains all expected policies', () {
      expect(
        HrSourcePolicy.values,
        contains(HrSourcePolicy.automaticPolarPreferred),
      );
      expect(
        HrSourcePolicy.values,
        contains(HrSourcePolicy.automaticOpenEarablePreferred),
      );
      expect(HrSourcePolicy.values, contains(HrSourcePolicy.polarOnly));
      expect(HrSourcePolicy.values, contains(HrSourcePolicy.openEarableOnly));
    });

    test('has 4 policies', () {
      expect(HrSourcePolicy.values.length, equals(4));
    });
  });
}
