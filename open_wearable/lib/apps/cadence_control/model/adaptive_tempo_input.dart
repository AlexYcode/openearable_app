import 'run_session_config.dart';

enum CadenceQuality {
  unknown,
  poor,
  usable,
  good,
}

class AdaptiveTempoInput {
  final DateTime timestamp;
  final RunSessionPhase phase;
  final StudyCondition condition;
  final double? selectedHeartRateBpm;
  final bool selectedHeartRateValid;
  final double? measuredCadenceSpm;
  final CadenceQuality cadenceQuality;
  final double targetHrLow;
  final double targetHrHigh;
  final double targetHrCenter;
  final double warmupNaturalCadenceSpm;
  final double currentEffectiveMusicBpm;
  final double currentBaseTrackBpm;

  // optional environment fields for future use
  final double? ambientTemperatureC;
  final double? pressureHpa;
  final double? elevationM;
  final double? gradePercent;

  const AdaptiveTempoInput({
    required this.timestamp,
    required this.phase,
    required this.condition,
    this.selectedHeartRateBpm,
    this.selectedHeartRateValid = false,
    this.measuredCadenceSpm,
    this.cadenceQuality = CadenceQuality.unknown,
    required this.targetHrLow,
    required this.targetHrHigh,
    required this.targetHrCenter,
    required this.warmupNaturalCadenceSpm,
    required this.currentEffectiveMusicBpm,
    required this.currentBaseTrackBpm,
    this.ambientTemperatureC,
    this.pressureHpa,
    this.elevationM,
    this.gradePercent,
  });
}
