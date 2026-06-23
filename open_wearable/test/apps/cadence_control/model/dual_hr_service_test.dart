import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/controller_hr_source_priority.dart';
import 'package:open_wearable/apps/cadence_control/model/dual_hr_service.dart';
import 'package:open_wearable/apps/cadence_control/model/heart_rate_reading.dart';
import 'package:open_wearable/apps/cadence_control/model/selected_heart_rate_reading.dart';
import 'package:open_wearable/apps/cadence_control/model/hr_source_policy.dart';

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

  group('Null-side reading robustness', () {
    test('fromPolar tolerates OpenEarable unavailable reading', () {
      final now = DateTime.now();
      final polar = HeartRateReading(
        beatsPerMinute: 100.0,
        sourceTimestamp: 1,
        receivedAt: now,
        isFresh: true,
        isHighQuality: true,
      );
      final openUnavailable = HeartRateReading.unavailable(
        sourceTimestamp: 2,
        receivedAt: now,
      );

      final sel = SelectedHeartRateReading.fromPolar(
        reading: polar,
        reason: 'test',
        openEarableReading: openUnavailable,
      );

      expect(sel.source, HrSource.polar);
      expect(sel.hasSelectedBpm, isTrue);
      expect(sel.hrDifferenceBpm, isNull);
    });

    test('fromPolar returns hold when polar BPM unavailable', () {
      final now = DateTime.now();
      final polarUnavailable = HeartRateReading.unavailable(
        sourceTimestamp: 1,
        receivedAt: now,
      );
      final sel = SelectedHeartRateReading.fromPolar(
        reading: polarUnavailable,
        reason: 'test',
      );
      expect(sel.source, HrSource.none);
      expect(sel.isControllerEligible, isFalse);
    });

    test('DualHrService polarFirst tolerates OpenEarable unavailable',
        () async {
      final openController = StreamController<HeartRateReading>();
      final polarController = StreamController<HeartRateReading>();

      final svc = DualHrService(
        openEarableHrStream: openController.stream,
        polarHrStream: polarController.stream,
        priority: ControllerHrSourcePriority.polarFirst,
      );

      final emitted = <SelectedHeartRateReading>[];
      final sub = svc.selectedControllerHr.listen(emitted.add);

      openController.add(HeartRateReading.unavailable(
        sourceTimestamp: 1,
        receivedAt: DateTime.now(),
      ),);

      polarController.add(HeartRateReading(
        beatsPerMinute: 110.0,
        sourceTimestamp: 2,
        receivedAt: DateTime.now(),
        isFresh: true,
        isHighQuality: true,
      ),);

      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(emitted, isNotEmpty);
      expect(emitted.last.source, HrSource.polar);

      await sub.cancel();
      await openController.close();
      await polarController.close();
      svc.dispose();
    });
  });

  // Our priority behavior tests
  test('polarOnly selects polar when available', () async {
    final polarController = StreamController<HeartRateReading>();

    final svc = DualHrService(
      openEarableHrStream: Stream.empty(),
      polarHrStream: polarController.stream,
      priority: ControllerHrSourcePriority.polarOnly,
    );

    final emitted = <SelectedHeartRateReading>[];
    final sub = svc.selectedControllerHr.listen(emitted.add);

    polarController.add(
      HeartRateReading(
        beatsPerMinute: 130.0,
        sourceTimestamp: 1,
        receivedAt: DateTime.now(),
        isFresh: true,
        isHighQuality: true,
      ),
    );

    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(emitted, isNotEmpty);
    expect(emitted.last.source, HrSource.polar);
    expect(
      emitted.last.beatsPerMinute,
      closeTo(130.0, 0.001),
    );

    await sub.cancel();
    await polarController.close();
    svc.dispose();
  });

  test('openEarableOnly selects openEarable when available', () async {
    final openController = StreamController<HeartRateReading>();

    final svc = DualHrService(
      openEarableHrStream: openController.stream,
      polarHrStream: Stream.empty(),
      priority: ControllerHrSourcePriority.openEarableOnly,
    );

    final emitted = <SelectedHeartRateReading>[];
    final sub = svc.selectedControllerHr.listen(emitted.add);

    openController.add(
      HeartRateReading(
        beatsPerMinute: 125.0,
        sourceTimestamp: 1,
        receivedAt: DateTime.now(),
        isFresh: true,
        isHighQuality: true,
      ),
    );

    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(emitted, isNotEmpty);
    expect(emitted.last.source, HrSource.openEarable);
    expect(
      emitted.last.beatsPerMinute,
      closeTo(125.0, 0.001),
    );

    await sub.cancel();
    await openController.close();
    svc.dispose();
  });

  test('polarFirst prefers polar when both available', () async {
    final openController = StreamController<HeartRateReading>();
    final polarController = StreamController<HeartRateReading>();

    final svc = DualHrService(
      openEarableHrStream: openController.stream,
      polarHrStream: polarController.stream,
      priority: ControllerHrSourcePriority.polarFirst,
    );

    final emitted = <SelectedHeartRateReading>[];
    final sub = svc.selectedControllerHr.listen(emitted.add);

    openController.add(
      HeartRateReading(
        beatsPerMinute: 120.0,
        sourceTimestamp: 1,
        receivedAt: DateTime.now(),
        isFresh: true,
        isHighQuality: true,
      ),
    );
    polarController.add(
      HeartRateReading(
        beatsPerMinute: 121.0,
        sourceTimestamp: 2,
        receivedAt: DateTime.now(),
        isFresh: true,
        isHighQuality: true,
      ),
    );

    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(emitted, isNotEmpty);
    // final selection should prefer polar
    expect(emitted.last.source, HrSource.polar);

    await sub.cancel();
    await openController.close();
    await polarController.close();
    svc.dispose();
  });
}
