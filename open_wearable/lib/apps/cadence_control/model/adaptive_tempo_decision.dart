enum AdaptiveTempoAction { hold, increase, decrease }

enum AdaptiveTempoReason {
  holdNoAudio,
  holdFixedAudio,
  holdNotTargetPhase,
  holdInvalidHr,
  holdInsideZone,
  holdSettlingGate,
  holdEvaluationInterval,
  holdNonResponse,
  holdClampNoChange,
  increaseBelowZone,
  decreaseAboveZone,
  increaseTrendOutward,
  decreaseTrendOutward,
  pidNotImplemented,
  optimizerNotImplemented,
}

extension AdaptiveTempoReasonCode on AdaptiveTempoReason {
  String get code => name;
}

class AdaptiveTempoDecision {
  final AdaptiveTempoAction action;
  final double requestedEffectiveBpm;
  final double clampedEffectiveBpm;
  final String reason;
  final double? smoothedHr;
  final double? hrErrorFromCenter;
  final double? hrTrendBpmPerMinute;
  final bool heldBySettlingGate;
  final bool heldByNonResponseGate;
  final bool heldByInvalidHr;

  AdaptiveTempoDecision({
    required this.action,
    required this.requestedEffectiveBpm,
    required this.clampedEffectiveBpm,
    required this.reason,
    this.smoothedHr,
    this.hrErrorFromCenter,
    this.hrTrendBpmPerMinute,
    this.heldBySettlingGate = false,
    this.heldByNonResponseGate = false,
    this.heldByInvalidHr = false,
  }) : assert(reason.isNotEmpty);
}
