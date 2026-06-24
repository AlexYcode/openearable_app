import 'dart:math';

import 'adaptive_tempo_config.dart';
import 'adaptive_tempo_decision.dart';
import 'adaptive_tempo_input.dart';
import 'run_session_config.dart';
import 'cadence_quality.dart';

class _HrSample {
  final DateTime t;
  final double hr;
  _HrSample(this.t, this.hr);
}

class AdaptiveTempoController {
  final AdaptiveTempoConfig config;

  AdaptiveTempoController({AdaptiveTempoConfig? config})
      : config = config ?? const AdaptiveTempoConfig();

  final List<_HrSample> _hrHistory = [];
  DateTime? _lastEvaluation;
  DateTime? _lastAutomaticChange;
  DateTime? _lastAutomaticIncrease;
  int _ineffectiveIncreaseCount = 0;
  double? _cadenceAtLastIncrease;
  AdaptiveTempoDecision? lastDecision;

  void reset() {
    _hrHistory.clear();
    _lastEvaluation = null;
    _lastAutomaticChange = null;
    _lastAutomaticIncrease = null;
    _ineffectiveIncreaseCount = 0;
    _cadenceAtLastIncrease = null;
    lastDecision = null;
  }

  AdaptiveTempoDecision decide(AdaptiveTempoInput input) {
    // experimental methods return hold with explicit reasons
    if (config.method == AdaptiveControlMethod.pidExperimental) {
      return _hold(AdaptiveTempoReason.pidNotImplemented, input);
    }
    if (config.method == AdaptiveControlMethod.dynamicOptimizerExperimental) {
      return _hold(AdaptiveTempoReason.optimizerNotImplemented, input);
    }

    // hold for no audio / fixed audio
    if (input.condition == StudyCondition.noAudio) {
      return _hold(AdaptiveTempoReason.holdNoAudio, input);
    }
    if (input.condition == StudyCondition.fixedAudio) {
      return _hold(AdaptiveTempoReason.holdFixedAudio, input);
    }

    // phase gating
    if (input.phase != RunSessionPhase.targetRun) {
      if (!(config.adaptDuringCooldown &&
          input.phase == RunSessionPhase.cooldown)) {
        return _hold(AdaptiveTempoReason.holdNotTargetPhase, input);
      }
    }

    // HR validity
    if (!input.selectedHeartRateValid || input.selectedHeartRateBpm == null) {
      return _hold(
        AdaptiveTempoReason.holdInvalidHr,
        input,
        heldByInvalidHr: true,
      );
    }

    // append HR sample
    _hrHistory.add(_HrSample(input.timestamp, input.selectedHeartRateBpm!));
    // prune history
    final hrWindowStart = input.timestamp.subtract(config.hrSmoothingWindow);
    _hrHistory.removeWhere((s) => s.t.isBefore(hrWindowStart));

    // compute smoothed HR (simple average)
    final smoothedHr = _hrHistory.isEmpty
        ? null
        : _hrHistory.map((s) => s.hr).reduce((a, b) => a + b) /
            _hrHistory.length;

    // compute trend over hrTrendWindow using simple linear regression if possible
    double? hrTrendBpmPerMinute;
    final trendWindowStart = input.timestamp.subtract(config.hrTrendWindow);
    final trendSamples =
        _hrHistory.where((s) => !s.t.isBefore(trendWindowStart)).toList();
    if (trendSamples.length >= 2) {
      // compute slope (bpm per millisecond) then convert to per minute
      final xs = trendSamples
          .map((s) => s.t.millisecondsSinceEpoch.toDouble())
          .toList();
      final ys = trendSamples.map((s) => s.hr).toList();
      final xMean = xs.reduce((a, b) => a + b) / xs.length;
      final yMean = ys.reduce((a, b) => a + b) / ys.length;
      double num = 0, den = 0;
      for (var i = 0; i < xs.length; i++) {
        final dx = xs[i] - xMean;
        num += dx * (ys[i] - yMean);
        den += dx * dx;
      }
      if (den != 0) {
        final slopePerMs = num / den;
        hrTrendBpmPerMinute = slopePerMs * 60000.0;
      }
    }

    // evaluation interval gating
    final evaluationInterval = switch (input.condition) {
      StudyCondition.adaptiveContinuous => config.continuousEvaluationInterval,
      StudyCondition.adaptiveJump => config.jumpEvaluationInterval,
      _ => config.continuousEvaluationInterval,
    };
    if (_lastEvaluation != null &&
        input.timestamp.difference(_lastEvaluation!) < evaluationInterval) {
      return _hold(
        AdaptiveTempoReason.holdEvaluationInterval,
        input,
        smoothedHr: smoothedHr,
        hrTrend: hrTrendBpmPerMinute,
      );
    }

    // settling gate after last automatic change
    if (_lastAutomaticChange != null &&
        input.timestamp.difference(_lastAutomaticChange!) <
            config.settlingGate) {
      return _hold(
        AdaptiveTempoReason.holdSettlingGate,
        input,
        smoothedHr: smoothedHr,
        hrTrend: hrTrendBpmPerMinute,
        heldBySettlingGate: true,
      );
    }

    // non-response gate: block if too many ineffective increases
    if (_ineffectiveIncreaseCount >= config.maxIneffectiveIncreases) {
      return _hold(
        AdaptiveTempoReason.holdNonResponse,
        input,
        smoothedHr: smoothedHr,
        hrTrend: hrTrendBpmPerMinute,
        heldByNonResponseGate: true,
      );
    }

    final hrErrorFromCenter =
        smoothedHr != null ? input.targetHrCenter - smoothedHr : null;

    // inside zone check
    bool forcedTrendAction = false;
    AdaptiveTempoAction? forcedTrendActionType;
    AdaptiveTempoReason? forcedTrendReason;
    if (smoothedHr != null &&
        smoothedHr >= input.targetHrLow &&
        smoothedHr <= input.targetHrHigh) {
      // if trend assist enabled and trend is moving outward, convert to increase/decrease
      final bool trendMovingOutward = config.enableHrTrendAssist &&
          hrTrendBpmPerMinute != null &&
          hrErrorFromCenter != null &&
          hrErrorFromCenter * hrTrendBpmPerMinute < 0;
      if (!trendMovingOutward) {
        _lastEvaluation = input.timestamp;
        return _hold(
          AdaptiveTempoReason.holdInsideZone,
          input,
          smoothedHr: smoothedHr,
          hrError: hrErrorFromCenter,
          hrTrend: hrTrendBpmPerMinute,
        );
      } else {
        // trend is moving outward: request corrective action based on error sign
        if (hrErrorFromCenter > 0) {
          forcedTrendAction = true;
          forcedTrendActionType = AdaptiveTempoAction.increase;
          forcedTrendReason = AdaptiveTempoReason.increaseTrendOutward;
        } else if (hrErrorFromCenter < 0) {
          forcedTrendAction = true;
          forcedTrendActionType = AdaptiveTempoAction.decrease;
          forcedTrendReason = AdaptiveTempoReason.decreaseTrendOutward;
        }
      }
    }

    // check for non-response after previous increase: if enough time has passed, evaluate response
    if (_lastAutomaticIncrease != null &&
        input.timestamp.difference(_lastAutomaticIncrease!) >=
            config.nonResponseWindow) {
      // Only consider non-response when we have a usable cadence value
      if (_cadenceAtLastIncrease != null && input.measuredCadenceSpm != null) {
        final cadenceDelta =
            (input.measuredCadenceSpm! - _cadenceAtLastIncrease!);
        if (cadenceDelta.abs() < 2.0) {
          _ineffectiveIncreaseCount += 1;
          // if count now exceeds limit, hold
          if (_ineffectiveIncreaseCount >= config.maxIneffectiveIncreases) {
            _lastEvaluation = input.timestamp;
            return _hold(
              AdaptiveTempoReason.holdNonResponse,
              input,
              smoothedHr: smoothedHr,
              hrTrend: hrTrendBpmPerMinute,
              heldByNonResponseGate: true,
            );
          }
        } else {
          // successful response; reset ineffective count
          _ineffectiveIncreaseCount = 0;
        }
      }
    }

    // decide based on HR relative to zone
    AdaptiveTempoAction action = AdaptiveTempoAction.hold;
    AdaptiveTempoReason reason = AdaptiveTempoReason.holdInsideZone;
    if (forcedTrendAction &&
        forcedTrendActionType != null &&
        forcedTrendReason != null) {
      action = forcedTrendActionType;
      reason = forcedTrendReason;
    } else if (smoothedHr != null) {
      if (smoothedHr < input.targetHrLow) {
        action = AdaptiveTempoAction.increase;
        reason = AdaptiveTempoReason.increaseBelowZone;
      } else if (smoothedHr > input.targetHrHigh) {
        action = AdaptiveTempoAction.decrease;
        reason = AdaptiveTempoReason.decreaseAboveZone;
      }
    }

    // step size
    final base = input.currentBaseTrackBpm;
    final step = (input.condition == StudyCondition.adaptiveJump)
        ? (config.jumpStepPercentOfBaseBpm * base)
        : (config.continuousStepPercentOfBaseBpm * base);

    double requested = input.currentEffectiveMusicBpm;
    if (action == AdaptiveTempoAction.increase) {
      requested = input.currentEffectiveMusicBpm + step;
    }
    if (action == AdaptiveTempoAction.decrease) {
      requested = input.currentEffectiveMusicBpm - step;
    }

    // comfort clamp
    final naturalMusicBpm = switch (config.beatMapping) {
      BeatMapping.oneBeatPerStep => input.warmupNaturalCadenceSpm,
      BeatMapping.oneBeatPerTwoSteps => input.warmupNaturalCadenceSpm / 2.0,
    };
    final clampPercent = min(
      config.comfortClampPercentFromWarmupCadence,
      config.maxComfortClampPercent,
    );
    final minComfort = naturalMusicBpm * (1.0 - clampPercent);
    final maxComfort = naturalMusicBpm * (1.0 + clampPercent);
    // Combine comfort bounds with hard effective bounds. If comfort bounds are
    // inconsistent with hard limits, fall back to hard limits so HR-only
    // adaptation can continue.
    final lowerBound = max(config.minEffectiveMusicBpm, minComfort);
    final upperBound = min(config.maxEffectiveMusicBpm, maxComfort);

    double clamped;
    if (lowerBound <= upperBound) {
      clamped = requested.clamp(lowerBound, upperBound).toDouble();
    } else {
      clamped = requested
          .clamp(config.minEffectiveMusicBpm, config.maxEffectiveMusicBpm)
          .toDouble();
    }

    // if no change after clamping
    if ((clamped - input.currentEffectiveMusicBpm).abs() < 0.0001) {
      _lastEvaluation = input.timestamp;
      return _hold(
        AdaptiveTempoReason.holdClampNoChange,
        input,
        smoothedHr: smoothedHr,
        hrError: hrErrorFromCenter,
      );
    }

    // create decision
    final dec = AdaptiveTempoDecision(
      action: action,
      requestedEffectiveBpm: requested,
      clampedEffectiveBpm: clamped,
      reason: reason.code,
      smoothedHr: smoothedHr,
      hrErrorFromCenter: hrErrorFromCenter,
      hrTrendBpmPerMinute: hrTrendBpmPerMinute,
    );

    // update internal state for automatic changes
    _lastAutomaticChange = input.timestamp;
    if (action == AdaptiveTempoAction.increase) {
      _lastAutomaticIncrease = input.timestamp;
      // Only store cadence-at-increase if cadence is usable
      if (input.measuredCadenceSpm != null &&
          (input.cadenceQuality == CadenceQuality.good ||
              input.cadenceQuality == CadenceQuality.fair)) {
        _cadenceAtLastIncrease = input.measuredCadenceSpm;
      } else {
        _cadenceAtLastIncrease = null;
      }
    }

    _lastEvaluation = input.timestamp;
    lastDecision = dec;
    return dec;
  }

  AdaptiveTempoDecision _hold(
    AdaptiveTempoReason reason,
    AdaptiveTempoInput input, {
    double? smoothedHr,
    double? hrError,
    double? hrTrend,
    bool heldBySettlingGate = false,
    bool heldByNonResponseGate = false,
    bool heldByInvalidHr = false,
  }) {
    // Only update last evaluation timestamp for 'real' evaluations that
    // should consume the evaluation interval. Do not update for
    // transient holds such as holdEvaluationInterval, holdNotTargetPhase,
    // holdNoAudio, holdFixedAudio, holdInvalidHr, or experimental reasons.
    const realReasons = {
      AdaptiveTempoReason.holdInsideZone,
      AdaptiveTempoReason.increaseBelowZone,
      AdaptiveTempoReason.decreaseAboveZone,
      AdaptiveTempoReason.holdClampNoChange,
      AdaptiveTempoReason.holdNonResponse,
      AdaptiveTempoReason.increaseTrendOutward,
      AdaptiveTempoReason.decreaseTrendOutward,
    };
    if (realReasons.contains(reason)) {
      _lastEvaluation = input.timestamp;
    }
    final dec = AdaptiveTempoDecision(
      action: AdaptiveTempoAction.hold,
      requestedEffectiveBpm: input.currentEffectiveMusicBpm,
      clampedEffectiveBpm: input.currentEffectiveMusicBpm,
      reason: reason.code,
      smoothedHr: smoothedHr,
      hrErrorFromCenter: hrError,
      hrTrendBpmPerMinute: hrTrend,
      heldBySettlingGate: heldBySettlingGate,
      heldByNonResponseGate: heldByNonResponseGate,
      heldByInvalidHr: heldByInvalidHr,
    );
    lastDecision = dec;
    return dec;
  }
}
