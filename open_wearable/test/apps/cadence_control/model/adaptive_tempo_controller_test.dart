import 'package:flutter_test/flutter_test.dart';

import 'package:open_wearable/apps/cadence_control/model/adaptive_tempo_config.dart';
import 'package:open_wearable/apps/cadence_control/model/adaptive_tempo_controller.dart';
import 'package:open_wearable/apps/cadence_control/model/adaptive_tempo_input.dart';
import 'package:open_wearable/apps/cadence_control/model/adaptive_tempo_decision.dart';
import 'package:open_wearable/apps/cadence_control/model/run_session_config.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_quality.dart';

DateTime now = DateTime.utc(2025, 1, 1, 12, 0, 0);

AdaptiveTempoInput baseInput({
  StudyCondition condition = StudyCondition.adaptiveContinuous,
  RunSessionPhase phase = RunSessionPhase.targetRun,
  double? hr,
  bool hrValid = true,
  double measuredCadence = 90,
  double currentEffectiveBpm = 100,
  double baseTrackBpm = 100,
  double warmupCadence = 90,
}) {
  return AdaptiveTempoInput(
    timestamp: now,
    phase: phase,
    condition: condition,
    selectedHeartRateBpm: hr,
    selectedHeartRateValid: hrValid,
    measuredCadenceSpm: measuredCadence,
    cadenceQuality: CadenceQuality.good,
    targetHrLow: 140,
    targetHrHigh: 160,
    targetHrCenter: 150,
    warmupNaturalCadenceSpm: warmupCadence,
    currentEffectiveMusicBpm: currentEffectiveBpm,
    currentBaseTrackBpm: baseTrackBpm,
  );
}

void main() {
  test('noAudio -> holdNoAudio', () {
    final c = AdaptiveTempoController();
    final input = baseInput(condition: StudyCondition.noAudio, hr: 130);
    final d = c.decide(input);
    expect(d.action, AdaptiveTempoAction.hold);
    expect(d.reason, AdaptiveTempoReason.holdNoAudio.code);
  });

  test('fixedAudio -> holdFixedAudio', () {
    final c = AdaptiveTempoController();
    final input = baseInput(condition: StudyCondition.fixedAudio, hr: 130);
    final d = c.decide(input);
    expect(d.action, AdaptiveTempoAction.hold);
    expect(d.reason, AdaptiveTempoReason.holdFixedAudio.code);
  });

  test('invalid HR -> holdInvalidHr', () {
    final c = AdaptiveTempoController();
    final input = baseInput(hr: null, hrValid: false);
    final d = c.decide(input);
    expect(d.action, AdaptiveTempoAction.hold);
    expect(d.reason, AdaptiveTempoReason.holdInvalidHr.code);
  });

  test('inside zone -> holdInsideZone', () {
    final c = AdaptiveTempoController();
    final input = baseInput(hr: 150);
    final d = c.decide(input);
    expect(d.action, AdaptiveTempoAction.hold);
    expect(d.reason, AdaptiveTempoReason.holdInsideZone.code);
  });

  test('below zone -> increase (continuous 1%)', () {
    final cfg = AdaptiveTempoConfig();
    final c = AdaptiveTempoController(config: cfg);
    final input =
        baseInput(hr: 135, currentEffectiveBpm: 100, baseTrackBpm: 100);
    final d = c.decide(input);
    expect(d.action, AdaptiveTempoAction.increase);
    expect(d.requestedEffectiveBpm, 101);
  });

  test('above zone -> decrease (continuous 1%)', () {
    final c = AdaptiveTempoController();
    final input =
        baseInput(hr: 165, currentEffectiveBpm: 100, baseTrackBpm: 100);
    final d = c.decide(input);
    expect(d.action, AdaptiveTempoAction.decrease);
    expect(d.requestedEffectiveBpm, 99);
  });

  test('adaptiveJump uses 6% step', () {
    final c = AdaptiveTempoController();
    final input = baseInput(
      condition: StudyCondition.adaptiveJump,
      hr: 130,
      currentEffectiveBpm: 100,
      baseTrackBpm: 100,
    );
    final d = c.decide(input);
    expect(d.action, AdaptiveTempoAction.increase);
    expect(d.requestedEffectiveBpm, closeTo(106, 0.0001));
  });

  test('pidExperimental returns pidNotImplemented', () {
    final cfg =
        AdaptiveTempoConfig(method: AdaptiveControlMethod.pidExperimental);
    final c = AdaptiveTempoController(config: cfg);
    final input = baseInput(hr: 130);
    final d = c.decide(input);
    expect(d.action, AdaptiveTempoAction.hold);
    expect(d.reason, AdaptiveTempoReason.pidNotImplemented.code);
  });

  test('dynamicOptimizerExperimental returns optimizerNotImplemented', () {
    final cfg = AdaptiveTempoConfig(
      method: AdaptiveControlMethod.dynamicOptimizerExperimental,
    );
    final c = AdaptiveTempoController(config: cfg);
    final input = baseInput(hr: 130);
    final d = c.decide(input);
    expect(d.action, AdaptiveTempoAction.hold);
    expect(d.reason, AdaptiveTempoReason.optimizerNotImplemented.code);
  });

  test('reset clears history and gates', () {
    final c = AdaptiveTempoController();
    final input = baseInput(hr: 135);
    final d1 = c.decide(input);
    expect(d1, isNotNull);
    expect(c.lastDecision, isNotNull);
    c.reset();
    expect(c.lastDecision, isNull);
    final d2 = c.decide(baseInput(hr: 135));
    expect(d2, isNotNull);
  });

  test('no cadence still allows HR-based increase and skips non-response', () {
    final cfg = AdaptiveTempoConfig(
      continuousEvaluationInterval: Duration.zero,
      nonResponseWindow: Duration.zero,
      maxIneffectiveIncreases: 1,
      settlingGate: Duration.zero,
    );
    final c = AdaptiveTempoController(config: cfg);

    final input1 = AdaptiveTempoInput(
      timestamp: now,
      phase: RunSessionPhase.targetRun,
      condition: StudyCondition.adaptiveContinuous,
      selectedHeartRateBpm: 135,
      selectedHeartRateValid: true,
      measuredCadenceSpm: null,
      cadenceQuality: CadenceQuality.unavailable,
      targetHrLow: 140,
      targetHrHigh: 160,
      targetHrCenter: 150,
      warmupNaturalCadenceSpm: 90,
      currentEffectiveMusicBpm: 100,
      currentBaseTrackBpm: 100,
    );

    final d1 = c.decide(input1);
    expect(d1.action, AdaptiveTempoAction.increase);

    final input2 = AdaptiveTempoInput(
      timestamp: now.add(const Duration(seconds: 1)),
      phase: RunSessionPhase.targetRun,
      condition: StudyCondition.adaptiveContinuous,
      selectedHeartRateBpm: 135,
      selectedHeartRateValid: true,
      measuredCadenceSpm: null,
      cadenceQuality: CadenceQuality.unavailable,
      targetHrLow: 140,
      targetHrHigh: 160,
      targetHrCenter: 150,
      warmupNaturalCadenceSpm: 90,
      currentEffectiveMusicBpm: 101,
      currentBaseTrackBpm: 100,
    );

    final d2 = c.decide(input2);
    // Should not be held by non-response because cadence was unavailable
    expect(d2.reason, isNot(AdaptiveTempoReason.holdNonResponse.code));
  });

  test('poor cadence does not trigger non-response gate', () {
    final cfg = AdaptiveTempoConfig(
      continuousEvaluationInterval: Duration.zero,
      nonResponseWindow: Duration.zero,
      maxIneffectiveIncreases: 1,
      settlingGate: Duration.zero,
    );
    final c = AdaptiveTempoController(config: cfg);

    final input1 = AdaptiveTempoInput(
      timestamp: now,
      phase: RunSessionPhase.targetRun,
      condition: StudyCondition.adaptiveContinuous,
      selectedHeartRateBpm: 135,
      selectedHeartRateValid: true,
      measuredCadenceSpm: 80,
      cadenceQuality: CadenceQuality.poor,
      targetHrLow: 140,
      targetHrHigh: 160,
      targetHrCenter: 150,
      warmupNaturalCadenceSpm: 80,
      currentEffectiveMusicBpm: 100,
      currentBaseTrackBpm: 100,
    );

    final d1 = c.decide(input1);
    expect(d1.action, AdaptiveTempoAction.increase);

    final input2 = AdaptiveTempoInput(
      timestamp: now.add(const Duration(seconds: 1)),
      phase: RunSessionPhase.targetRun,
      condition: StudyCondition.adaptiveContinuous,
      selectedHeartRateBpm: 135,
      selectedHeartRateValid: true,
      measuredCadenceSpm: 81,
      cadenceQuality: CadenceQuality.poor,
      targetHrLow: 140,
      targetHrHigh: 160,
      targetHrCenter: 150,
      warmupNaturalCadenceSpm: 81,
      currentEffectiveMusicBpm: 101,
      currentBaseTrackBpm: 100,
    );

    final d2 = c.decide(input2);
    expect(d2.reason, isNot(AdaptiveTempoReason.holdNonResponse.code));
  });

  test('impossible comfort clamp falls back to hard bounds', () {
    final cfg = AdaptiveTempoConfig(
      continuousEvaluationInterval: Duration.zero,
      settlingGate: Duration.zero,
      nonResponseWindow: Duration.zero,
      maxIneffectiveIncreases: 10,
      comfortClampPercentFromWarmupCadence: 0.1,
      maxComfortClampPercent: 0.1,
      minEffectiveMusicBpm: 90,
      maxEffectiveMusicBpm: 100,
    );
    final c = AdaptiveTempoController(config: cfg);

    final input = AdaptiveTempoInput(
      timestamp: now,
      phase: RunSessionPhase.targetRun,
      condition: StudyCondition.adaptiveContinuous,
      selectedHeartRateBpm: 135,
      selectedHeartRateValid: true,
      measuredCadenceSpm: null,
      cadenceQuality: CadenceQuality.unavailable,
      targetHrLow: 140,
      targetHrHigh: 160,
      targetHrCenter: 150,
      warmupNaturalCadenceSpm: 1000.0,
      currentEffectiveMusicBpm: 100,
      currentBaseTrackBpm: 100,
    );

    final d = c.decide(input);
    // comfort bounds are inconsistent with hard limits, so clamped BPM must
    // fall back within hard limits (90..100)
    expect(d.clampedEffectiveBpm >= 90 && d.clampedEffectiveBpm <= 100, isTrue);
  });
}
