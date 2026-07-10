import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_detector.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_quality.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_reading.dart';
import 'package:open_wearable/apps/cadence_control/model/optimized_earable_jerk_cadence_detector.dart';

void main() {
  const ticksPerSecond = 1000.0;
  const sampleIntervalTicks = 10;

  CadenceImuSample sample({
    required int timestamp,
    required double amplitude,
    double? gyroMagnitude,
  }) {
    return CadenceImuSample(
      timestamp: timestamp,
      ax: amplitude,
      ay: 0.0,
      az: 0.0,
      gx: gyroMagnitude,
      gy: gyroMagnitude,
      gz: gyroMagnitude,
    );
  }

  List<CadenceImuSample> impulseTrain({
    required double cadenceSpm,
    required int durationSeconds,
    double highAmplitude = 4.0,
    Map<int, double>? amplitudeOverrides,
    Set<int>? artifactSampleIndices,
    List<int> irregularIntervalsTicks = const [],
  }) {
    final samples = <CadenceImuSample>[];
    final totalSamples =
        (durationSeconds * ticksPerSecond / sampleIntervalTicks).round();
    final nominalStepIntervalTicks =
        (60.0 / cadenceSpm * ticksPerSecond).round();
    var nextStepTick = 0;
    var intervalIndex = 0;

    for (var i = 0; i < totalSamples; i++) {
      final timestamp = i * sampleIntervalTicks;
      if (timestamp >= nextStepTick) {
        nextStepTick += irregularIntervalsTicks.isNotEmpty
            ? irregularIntervalsTicks[
                intervalIndex % irregularIntervalsTicks.length]
            : nominalStepIntervalTicks;
        intervalIndex++;
      }

      final isPulse = timestamp >= nextStepTick - sampleIntervalTicks &&
          timestamp < nextStepTick;
      final amplitude =
          amplitudeOverrides != null && amplitudeOverrides.containsKey(i)
              ? amplitudeOverrides[i]!
              : isPulse
                  ? highAmplitude
                  : 0.0;
      final isArtifact = artifactSampleIndices?.contains(i) ?? false;
      samples.add(
        sample(
          timestamp: timestamp,
          amplitude: amplitude,
          gyroMagnitude: isArtifact ? 4.0 : null,
        ),
      );
    }
    return samples;
  }

  CadenceReading? runDetector(
    OptimizedEarableJerkCadenceDetector detector,
    Iterable<CadenceImuSample> samples,
  ) {
    CadenceReading? lastReading;
    for (final sample in samples) {
      final reading = detector.addSample(sample);
      if (reading != null) {
        lastReading = reading;
      }
    }
    return lastReading;
  }

  test('returns null before any samples arrive', () {
    final detector = OptimizedEarableJerkCadenceDetector(
      ticksPerSecond: ticksPerSecond,
    );

    expect(runDetector(detector, const []), isNull);
  });

  test('detects a regular 180 SPM impulse train', () {
    final detector = OptimizedEarableJerkCadenceDetector(
      ticksPerSecond: ticksPerSecond,
    );
    final samples = impulseTrain(
      cadenceSpm: 180.0,
      durationSeconds: 12,
    );

    final reading = runDetector(detector, samples);

    expect(reading, isNotNull);
    expect(reading!.stepsPerMinute, closeTo(180, 5));
    expect(reading.quality, anyOf(CadenceQuality.good, CadenceQuality.fair));
  });

  test('detects a regular 160 SPM impulse train', () {
    final detector = OptimizedEarableJerkCadenceDetector(
      ticksPerSecond: ticksPerSecond,
    );
    final samples = impulseTrain(
      cadenceSpm: 160.0,
      durationSeconds: 12,
    );

    final reading = runDetector(detector, samples);

    expect(reading, isNotNull);
    expect(reading!.stepsPerMinute, closeTo(160, 5));
  });

  test('refractory prevents double counting nearby peaks', () {
    final detector = OptimizedEarableJerkCadenceDetector(
      ticksPerSecond: ticksPerSecond,
    );
    const stepIntervalTicks = 330;
    final pulseTicks = <int>{};
    for (var step = 0; step < 12; step++) {
      final stepStart = step * stepIntervalTicks;
      pulseTicks.add(stepStart);
      pulseTicks.add(stepStart + 80);
    }

    final samples = <CadenceImuSample>[];
    final totalTicks = (11 * stepIntervalTicks) + 400;
    for (var timestamp = 0;
        timestamp <= totalTicks;
        timestamp += sampleIntervalTicks) {
      samples.add(
        sample(
          timestamp: timestamp,
          amplitude: pulseTicks.contains(timestamp) ? 4.0 : 0.0,
        ),
      );
    }

    final reading = runDetector(detector, samples);

    expect(reading, isNotNull);
    expect(reading!.stepsPerMinute, closeTo(180, 8));
  });

  test('adaptive threshold tracks amplitude changes', () {
    final detector = OptimizedEarableJerkCadenceDetector(
      ticksPerSecond: ticksPerSecond,
    );
    final samples = <CadenceImuSample>[];
    var nextPulseTick = 0;
    for (var i = 0; i < 1200; i++) {
      final timestamp = i * sampleIntervalTicks;
      final isPulse = timestamp >= nextPulseTick;
      if (isPulse) {
        nextPulseTick += 375;
      }
      final amplitude = i < 600 ? (isPulse ? 1.2 : 0.0) : (isPulse ? 4.0 : 0.0);
      samples.add(sample(timestamp: timestamp, amplitude: amplitude));
    }

    final reading = runDetector(detector, samples);

    expect(reading, isNotNull);
    expect(reading!.stepsPerMinute, closeTo(160, 6));
  });

  test('noise-only signal does not produce stable good cadence', () {
    final detector = OptimizedEarableJerkCadenceDetector(
      ticksPerSecond: ticksPerSecond,
    );
    final random = Random(42);
    final samples = <CadenceImuSample>[];
    for (var i = 0; i < 1200; i++) {
      final timestamp = i * sampleIntervalTicks;
      final amplitude = (random.nextDouble() - 0.5) * 0.05;
      samples.add(sample(timestamp: timestamp, amplitude: amplitude));
    }

    final reading = runDetector(detector, samples);

    expect(reading == null || reading.quality != CadenceQuality.good, isTrue);
  });

  test('gyro artifact suppression temporarily downgrades quality', () {
    final detector = OptimizedEarableJerkCadenceDetector(
      ticksPerSecond: ticksPerSecond,
    );
    final samples = <CadenceImuSample>[];
    var nextPulseTick = 0;
    for (var i = 0; i < 1400; i++) {
      final timestamp = i * sampleIntervalTicks;
      final isPulse = timestamp >= nextPulseTick;
      if (isPulse) {
        nextPulseTick += 375;
      }
      final inArtifactWindow = timestamp >= 4200 && timestamp < 4700;
      samples.add(
        sample(
          timestamp: timestamp,
          amplitude: isPulse ? 3.0 : 0.0,
          gyroMagnitude: inArtifactWindow ? 4.5 : null,
        ),
      );
    }

    CadenceReading? artifactReading;
    for (final sample in samples) {
      final reading = detector.addSample(sample);
      if (sample.timestamp >= 4200 &&
          sample.timestamp < 4700 &&
          reading != null) {
        artifactReading = reading;
        break;
      }
    }

    expect(artifactReading, isNotNull);
    expect(
      artifactReading!.quality,
      anyOf(CadenceQuality.poor, CadenceQuality.unavailable),
    );
  });

  test('irregular intervals lower quality', () {
    final detector = OptimizedEarableJerkCadenceDetector(
      ticksPerSecond: ticksPerSecond,
    );
    final samples = <CadenceImuSample>[];
    final intervals = <int>[330, 330, 480, 260, 355, 410];
    var nextPulseTick = 0;
    var intervalIndex = 0;
    for (var i = 0; i < 1600; i++) {
      final timestamp = i * sampleIntervalTicks;
      final isPulse = timestamp >= nextPulseTick;
      if (isPulse) {
        nextPulseTick += intervals[intervalIndex % intervals.length];
        intervalIndex++;
      }
      samples.add(
        sample(
          timestamp: timestamp,
          amplitude: isPulse ? 4.0 : 0.0,
        ),
      );
    }

    final reading = runDetector(detector, samples);

    expect(reading, isNotNull);
    expect(reading!.quality, isNot(CadenceQuality.good));
  });

  test('reset clears state', () {
    final detector = OptimizedEarableJerkCadenceDetector(
      ticksPerSecond: ticksPerSecond,
    );
    final samples = impulseTrain(
      cadenceSpm: 180.0,
      durationSeconds: 8,
    );

    final firstReading = runDetector(detector, samples);
    expect(firstReading, isNotNull);
    expect(firstReading!.stepsPerMinute, closeTo(180, 5));

    detector.reset();

    final afterReset = runDetector(
      detector,
      List<CadenceImuSample>.filled(
        80,
        sample(timestamp: 0, amplitude: 0.0),
      ),
    );

    expect(
      afterReset == null || afterReset.quality != CadenceQuality.good,
      isTrue,
    );
  });

  test('recovers after a stale startup event', () {
    final detector = OptimizedEarableJerkCadenceDetector(
      ticksPerSecond: ticksPerSecond,
    );
    final samples = <CadenceImuSample>[
      sample(timestamp: 0, amplitude: 0.0),
      sample(timestamp: 10, amplitude: 4.0),
      sample(timestamp: 20, amplitude: 0.0),
    ];
    var nextPulseTimestamp = 1500;
    for (var timestamp = 1500; timestamp < 6500; timestamp += 10) {
      final isPulse = timestamp >= nextPulseTimestamp;
      if (isPulse) {
        nextPulseTimestamp += 375;
      }
      samples.add(
        sample(
          timestamp: timestamp,
          amplitude: isPulse ? 4.0 : 0.0,
        ),
      );
    }

    final reading = runDetector(detector, samples);

    expect(reading, isNotNull);
    expect(reading!.stepsPerMinute, closeTo(160, 6));
  });

  test('resumes cadence detection after motion stops', () {
    final detector = OptimizedEarableJerkCadenceDetector(
      ticksPerSecond: ticksPerSecond,
    );
    runDetector(
      detector,
      impulseTrain(cadenceSpm: 180, durationSeconds: 5),
    );

    final resumedSamples = <CadenceImuSample>[];
    var nextPulseTimestamp = 11000;
    for (var timestamp = 11000; timestamp < 16000; timestamp += 10) {
      final isPulse = timestamp >= nextPulseTimestamp;
      if (isPulse) {
        nextPulseTimestamp += 375;
      }
      resumedSamples.add(
        sample(
          timestamp: timestamp,
          amplitude: isPulse ? 4.0 : 0.0,
        ),
      );
    }

    final reading = runDetector(detector, resumedSamples);

    expect(reading, isNotNull);
    expect(reading!.stepsPerMinute, closeTo(160, 6));
  });
}
