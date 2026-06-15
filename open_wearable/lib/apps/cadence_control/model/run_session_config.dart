enum StudyCondition {
  noAudio,
  fixedAudio,
  adaptiveContinuous,
  adaptiveJump,
}

extension StudyConditionLabel on StudyCondition {
  String get label => switch (this) {
        StudyCondition.noAudio => 'No audio',
        StudyCondition.fixedAudio => 'Fixed audio',
        StudyCondition.adaptiveContinuous =>
          'Adaptive (continuous) — configured; adaptation starts in Cycle 6',
        StudyCondition.adaptiveJump =>
          'Adaptive (jump) — configured; adaptation starts in Cycle 6',
      };

  String get serialized => name;
}

enum RunSessionPhase {
  setup,
  warmup,
  countdown,
  targetRun,
  cooldown,
  feedback,
  completed,
  earlyStopped,
}

class RunSessionConfig {
  final StudyCondition condition;
  final Duration warmupDuration;
  final Duration countdownDuration;
  final Duration targetRunDuration;
  final Duration minimumCooldownGuidanceDuration;
  final bool musicDuringWarmup;
  final bool musicDuringTarget;
  final bool musicDuringCooldown;
  final bool adaptDuringCooldown;

  const RunSessionConfig({
    this.condition = StudyCondition.fixedAudio,
    this.warmupDuration = const Duration(minutes: 5),
    this.countdownDuration = const Duration(seconds: 5),
    this.targetRunDuration = const Duration(minutes: 20),
    this.minimumCooldownGuidanceDuration = const Duration(minutes: 1),
    this.musicDuringWarmup = false,
    bool? musicDuringTarget,
    this.musicDuringCooldown = false,
    this.adaptDuringCooldown = false,
  }) : musicDuringTarget =
            musicDuringTarget ?? (condition != StudyCondition.noAudio);

  const RunSessionConfig.threeMinuteWarmup({
    this.condition = StudyCondition.fixedAudio,
    this.countdownDuration = const Duration(seconds: 5),
    this.targetRunDuration = const Duration(minutes: 20),
    this.minimumCooldownGuidanceDuration = const Duration(minutes: 1),
    this.musicDuringWarmup = false,
    bool? musicDuringTarget,
    this.musicDuringCooldown = false,
    this.adaptDuringCooldown = false,
  })  : warmupDuration = const Duration(minutes: 3),
        musicDuringTarget =
            musicDuringTarget ?? (condition != StudyCondition.noAudio);

  RunSessionConfig copyWith({
    StudyCondition? condition,
    Duration? warmupDuration,
    Duration? countdownDuration,
    Duration? targetRunDuration,
    Duration? minimumCooldownGuidanceDuration,
    bool? musicDuringWarmup,
    bool? musicDuringTarget,
    bool? musicDuringCooldown,
    bool? adaptDuringCooldown,
  }) {
    final newCondition = condition ?? this.condition;
    return RunSessionConfig(
      condition: newCondition,
      warmupDuration: warmupDuration ?? this.warmupDuration,
      countdownDuration: countdownDuration ?? this.countdownDuration,
      targetRunDuration: targetRunDuration ?? this.targetRunDuration,
      minimumCooldownGuidanceDuration: minimumCooldownGuidanceDuration ??
          this.minimumCooldownGuidanceDuration,
      musicDuringWarmup: musicDuringWarmup ?? this.musicDuringWarmup,
      musicDuringTarget: musicDuringTarget ?? this.musicDuringTarget,
      musicDuringCooldown: musicDuringCooldown ?? this.musicDuringCooldown,
      adaptDuringCooldown: adaptDuringCooldown ?? this.adaptDuringCooldown,
    );
  }
}
