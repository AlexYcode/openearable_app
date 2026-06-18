enum AdaptiveControlMethod {
  conservativeGated,
  pidExperimental,
  dynamicOptimizerExperimental,
}

enum BeatMapping {
  oneBeatPerStep,
  oneBeatPerTwoSteps,
}

class AdaptiveTempoConfig {
  final AdaptiveControlMethod method;

  final Duration hrSmoothingWindow;
  final Duration hrTrendWindow;
  final double outsideZoneMarginBpm;
  final bool enableHrTrendAssist;

  final double continuousStepPercentOfBaseBpm;
  final Duration continuousEvaluationInterval;

  final double jumpStepPercentOfBaseBpm;
  final Duration jumpEvaluationInterval;

  final Duration settlingGate;
  final Duration nonResponseWindow;
  final int maxIneffectiveIncreases;

  final double comfortClampPercentFromWarmupCadence;
  final double maxComfortClampPercent;

  final double minEffectiveMusicBpm;
  final double maxEffectiveMusicBpm;

  final BeatMapping beatMapping;
  final bool manualOverrideAllowed;
  final bool adaptDuringCooldown;

  const AdaptiveTempoConfig({
    this.method = AdaptiveControlMethod.conservativeGated,
    this.hrSmoothingWindow = const Duration(seconds: 25),
    this.hrTrendWindow = const Duration(seconds: 25),
    this.outsideZoneMarginBpm = 5,
    this.enableHrTrendAssist = true,
    this.continuousStepPercentOfBaseBpm = 0.01,
    this.continuousEvaluationInterval = const Duration(seconds: 10),
    this.jumpStepPercentOfBaseBpm = 0.06,
    this.jumpEvaluationInterval = const Duration(seconds: 60),
    this.settlingGate = const Duration(seconds: 30),
    this.nonResponseWindow = const Duration(seconds: 60),
    this.maxIneffectiveIncreases = 2,
    this.comfortClampPercentFromWarmupCadence = 0.075,
    this.maxComfortClampPercent = 0.10,
    this.minEffectiveMusicBpm = 90,
    this.maxEffectiveMusicBpm = 200,
    this.beatMapping = BeatMapping.oneBeatPerStep,
    this.manualOverrideAllowed = false,
    this.adaptDuringCooldown = false,
  });

  AdaptiveTempoConfig copyWith({
    AdaptiveControlMethod? method,
    Duration? hrSmoothingWindow,
    Duration? hrTrendWindow,
    double? outsideZoneMarginBpm,
    bool? enableHrTrendAssist,
    double? continuousStepPercentOfBaseBpm,
    Duration? continuousEvaluationInterval,
    double? jumpStepPercentOfBaseBpm,
    Duration? jumpEvaluationInterval,
    Duration? settlingGate,
    Duration? nonResponseWindow,
    int? maxIneffectiveIncreases,
    double? comfortClampPercentFromWarmupCadence,
    double? maxComfortClampPercent,
    double? minEffectiveMusicBpm,
    double? maxEffectiveMusicBpm,
    BeatMapping? beatMapping,
    bool? manualOverrideAllowed,
    bool? adaptDuringCooldown,
  }) {
    return AdaptiveTempoConfig(
      method: method ?? this.method,
      hrSmoothingWindow: hrSmoothingWindow ?? this.hrSmoothingWindow,
      hrTrendWindow: hrTrendWindow ?? this.hrTrendWindow,
      outsideZoneMarginBpm: outsideZoneMarginBpm ?? this.outsideZoneMarginBpm,
      enableHrTrendAssist: enableHrTrendAssist ?? this.enableHrTrendAssist,
      continuousStepPercentOfBaseBpm:
          continuousStepPercentOfBaseBpm ?? this.continuousStepPercentOfBaseBpm,
      continuousEvaluationInterval:
          continuousEvaluationInterval ?? this.continuousEvaluationInterval,
      jumpStepPercentOfBaseBpm:
          jumpStepPercentOfBaseBpm ?? this.jumpStepPercentOfBaseBpm,
      jumpEvaluationInterval:
          jumpEvaluationInterval ?? this.jumpEvaluationInterval,
      settlingGate: settlingGate ?? this.settlingGate,
      nonResponseWindow: nonResponseWindow ?? this.nonResponseWindow,
      maxIneffectiveIncreases:
          maxIneffectiveIncreases ?? this.maxIneffectiveIncreases,
      comfortClampPercentFromWarmupCadence:
          comfortClampPercentFromWarmupCadence ??
              this.comfortClampPercentFromWarmupCadence,
      maxComfortClampPercent:
          maxComfortClampPercent ?? this.maxComfortClampPercent,
      minEffectiveMusicBpm: minEffectiveMusicBpm ?? this.minEffectiveMusicBpm,
      maxEffectiveMusicBpm: maxEffectiveMusicBpm ?? this.maxEffectiveMusicBpm,
      beatMapping: beatMapping ?? this.beatMapping,
      manualOverrideAllowed:
          manualOverrideAllowed ?? this.manualOverrideAllowed,
      adaptDuringCooldown: adaptDuringCooldown ?? this.adaptDuringCooldown,
    );
  }

  void validate() {
    assert(minEffectiveMusicBpm > 0);
    assert(maxEffectiveMusicBpm > minEffectiveMusicBpm);
    assert(continuousStepPercentOfBaseBpm >= 0);
    assert(jumpStepPercentOfBaseBpm >= 0);
  }
}
