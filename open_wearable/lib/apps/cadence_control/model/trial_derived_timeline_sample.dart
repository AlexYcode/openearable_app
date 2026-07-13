import 'trial_csv_utils.dart';

class TrialDerivedTimelineSample {
  static const List<String> csvHeader = <String>[
    'utc_timestamp',
    'app_monotonic_timestamp_us',
    'session_elapsed_ms',
    'participant_id',
    'session_id',
    'phase',
    'condition',
    'strategy',
    'target_hr_low',
    'target_hr_high',
    'target_hr_center',
    'openearable_hr',
    'openearable_hr_age_ms',
    'openearable_ppg_quality',
    'openearable_hr_controller_eligible',
    'polar_hr',
    'polar_hr_age_ms',
    'polar_connected',
    'polar_rmssd_ms',
    'polar_sdnn_ms',
    'selected_hr_source',
    'selected_hr',
    'openearable_minus_polar_hr',
    'cadence_earable',
    'cadence_earable_quality',
    'cadence_polar',
    'cadence_polar_quality',
    'selected_cadence_source',
    'natural_cadence_warmup',
    'music_mode',
    'music_base_bpm',
    'playback_speed',
    'effective_music_bpm',
    'track_id',
    'audio_route',
    'adaptation_action',
    'adaptation_reason',
    'hr_error',
    'hr_trend_bpm_per_min',
    'user_override',
    'sensor_connection_state',
    'early_stop',
  ];

  static const Object _unset = Object();

  final DateTime utcTimestamp;
  final int? appMonotonicTimestampUs;
  final int? sessionElapsedMs;
  final String participantId;
  final String sessionId;
  final String? phase;
  final String? condition;
  final String? strategy;
  final double? targetHrLow;
  final double? targetHrHigh;
  final double? targetHrCenter;
  final double? openearableHr;
  final int? openearableHrAgeMs;
  final String? openearablePpgQuality;
  final bool? openearableHrControllerEligible;
  final double? polarHr;
  final int? polarHrAgeMs;
  final bool? polarConnected;
  final double? polarRmssdMs;
  final double? polarSdnnMs;
  final String? selectedHrSource;
  final double? selectedHr;
  final double? openearableMinusPolarHr;
  final double? cadenceEarable;
  final String? cadenceEarableQuality;
  final double? cadencePolar;
  final String? cadencePolarQuality;
  final String? selectedCadenceSource;
  final double? naturalCadenceWarmup;
  final String? musicMode;
  final double? musicBaseBpm;
  final double? playbackSpeed;
  final double? effectiveMusicBpm;
  final String? trackId;
  final String? audioRoute;
  final String? adaptationAction;
  final String? adaptationReason;
  final double? hrError;
  final double? hrTrendBpmPerMin;
  final bool? userOverride;
  final String? sensorConnectionState;
  final bool? earlyStop;

  const TrialDerivedTimelineSample({
    required this.utcTimestamp,
    required this.participantId,
    required this.sessionId,
    this.appMonotonicTimestampUs,
    this.sessionElapsedMs,
    this.phase,
    this.condition,
    this.strategy,
    this.targetHrLow,
    this.targetHrHigh,
    this.targetHrCenter,
    this.openearableHr,
    this.openearableHrAgeMs,
    this.openearablePpgQuality,
    this.openearableHrControllerEligible,
    this.polarHr,
    this.polarHrAgeMs,
    this.polarConnected,
    this.polarRmssdMs,
    this.polarSdnnMs,
    this.selectedHrSource,
    this.selectedHr,
    this.openearableMinusPolarHr,
    this.cadenceEarable,
    this.cadenceEarableQuality,
    this.cadencePolar,
    this.cadencePolarQuality,
    this.selectedCadenceSource,
    this.naturalCadenceWarmup,
    this.musicMode,
    this.musicBaseBpm,
    this.playbackSpeed,
    this.effectiveMusicBpm,
    this.trackId,
    this.audioRoute,
    this.adaptationAction,
    this.adaptationReason,
    this.hrError,
    this.hrTrendBpmPerMin,
    this.userOverride,
    this.sensorConnectionState,
    this.earlyStop,
  });

  TrialDerivedTimelineSample copyWith({
    Object? utcTimestamp = _unset,
    Object? appMonotonicTimestampUs = _unset,
    Object? sessionElapsedMs = _unset,
    Object? participantId = _unset,
    Object? sessionId = _unset,
    Object? phase = _unset,
    Object? condition = _unset,
    Object? strategy = _unset,
    Object? targetHrLow = _unset,
    Object? targetHrHigh = _unset,
    Object? targetHrCenter = _unset,
    Object? openearableHr = _unset,
    Object? openearableHrAgeMs = _unset,
    Object? openearablePpgQuality = _unset,
    Object? openearableHrControllerEligible = _unset,
    Object? polarHr = _unset,
    Object? polarHrAgeMs = _unset,
    Object? polarConnected = _unset,
    Object? polarRmssdMs = _unset,
    Object? polarSdnnMs = _unset,
    Object? selectedHrSource = _unset,
    Object? selectedHr = _unset,
    Object? openearableMinusPolarHr = _unset,
    Object? cadenceEarable = _unset,
    Object? cadenceEarableQuality = _unset,
    Object? cadencePolar = _unset,
    Object? cadencePolarQuality = _unset,
    Object? selectedCadenceSource = _unset,
    Object? naturalCadenceWarmup = _unset,
    Object? musicMode = _unset,
    Object? musicBaseBpm = _unset,
    Object? playbackSpeed = _unset,
    Object? effectiveMusicBpm = _unset,
    Object? trackId = _unset,
    Object? audioRoute = _unset,
    Object? adaptationAction = _unset,
    Object? adaptationReason = _unset,
    Object? hrError = _unset,
    Object? hrTrendBpmPerMin = _unset,
    Object? userOverride = _unset,
    Object? sensorConnectionState = _unset,
    Object? earlyStop = _unset,
  }) {
    return TrialDerivedTimelineSample(
      utcTimestamp:
          utcTimestamp == _unset ? this.utcTimestamp : utcTimestamp as DateTime,
      appMonotonicTimestampUs: appMonotonicTimestampUs == _unset
          ? this.appMonotonicTimestampUs
          : appMonotonicTimestampUs as int?,
      sessionElapsedMs: sessionElapsedMs == _unset
          ? this.sessionElapsedMs
          : sessionElapsedMs as int?,
      participantId: participantId == _unset
          ? this.participantId
          : participantId as String,
      sessionId: sessionId == _unset ? this.sessionId : sessionId as String,
      phase: phase == _unset ? this.phase : phase as String?,
      condition: condition == _unset ? this.condition : condition as String?,
      strategy: strategy == _unset ? this.strategy : strategy as String?,
      targetHrLow:
          targetHrLow == _unset ? this.targetHrLow : targetHrLow as double?,
      targetHrHigh:
          targetHrHigh == _unset ? this.targetHrHigh : targetHrHigh as double?,
      targetHrCenter: targetHrCenter == _unset
          ? this.targetHrCenter
          : targetHrCenter as double?,
      openearableHr: openearableHr == _unset
          ? this.openearableHr
          : openearableHr as double?,
      openearableHrAgeMs: openearableHrAgeMs == _unset
          ? this.openearableHrAgeMs
          : openearableHrAgeMs as int?,
      openearablePpgQuality: openearablePpgQuality == _unset
          ? this.openearablePpgQuality
          : openearablePpgQuality as String?,
      openearableHrControllerEligible: openearableHrControllerEligible == _unset
          ? this.openearableHrControllerEligible
          : openearableHrControllerEligible as bool?,
      polarHr: polarHr == _unset ? this.polarHr : polarHr as double?,
      polarHrAgeMs:
          polarHrAgeMs == _unset ? this.polarHrAgeMs : polarHrAgeMs as int?,
      polarConnected: polarConnected == _unset
          ? this.polarConnected
          : polarConnected as bool?,
      polarRmssdMs:
          polarRmssdMs == _unset ? this.polarRmssdMs : polarRmssdMs as double?,
      polarSdnnMs:
          polarSdnnMs == _unset ? this.polarSdnnMs : polarSdnnMs as double?,
      selectedHrSource: selectedHrSource == _unset
          ? this.selectedHrSource
          : selectedHrSource as String?,
      selectedHr:
          selectedHr == _unset ? this.selectedHr : selectedHr as double?,
      openearableMinusPolarHr: openearableMinusPolarHr == _unset
          ? this.openearableMinusPolarHr
          : openearableMinusPolarHr as double?,
      cadenceEarable: cadenceEarable == _unset
          ? this.cadenceEarable
          : cadenceEarable as double?,
      cadenceEarableQuality: cadenceEarableQuality == _unset
          ? this.cadenceEarableQuality
          : cadenceEarableQuality as String?,
      cadencePolar:
          cadencePolar == _unset ? this.cadencePolar : cadencePolar as double?,
      cadencePolarQuality: cadencePolarQuality == _unset
          ? this.cadencePolarQuality
          : cadencePolarQuality as String?,
      selectedCadenceSource: selectedCadenceSource == _unset
          ? this.selectedCadenceSource
          : selectedCadenceSource as String?,
      naturalCadenceWarmup: naturalCadenceWarmup == _unset
          ? this.naturalCadenceWarmup
          : naturalCadenceWarmup as double?,
      musicMode: musicMode == _unset ? this.musicMode : musicMode as String?,
      musicBaseBpm:
          musicBaseBpm == _unset ? this.musicBaseBpm : musicBaseBpm as double?,
      playbackSpeed: playbackSpeed == _unset
          ? this.playbackSpeed
          : playbackSpeed as double?,
      effectiveMusicBpm: effectiveMusicBpm == _unset
          ? this.effectiveMusicBpm
          : effectiveMusicBpm as double?,
      trackId: trackId == _unset ? this.trackId : trackId as String?,
      audioRoute:
          audioRoute == _unset ? this.audioRoute : audioRoute as String?,
      adaptationAction: adaptationAction == _unset
          ? this.adaptationAction
          : adaptationAction as String?,
      adaptationReason: adaptationReason == _unset
          ? this.adaptationReason
          : adaptationReason as String?,
      hrError: hrError == _unset ? this.hrError : hrError as double?,
      hrTrendBpmPerMin: hrTrendBpmPerMin == _unset
          ? this.hrTrendBpmPerMin
          : hrTrendBpmPerMin as double?,
      userOverride:
          userOverride == _unset ? this.userOverride : userOverride as bool?,
      sensorConnectionState: sensorConnectionState == _unset
          ? this.sensorConnectionState
          : sensorConnectionState as String?,
      earlyStop: earlyStop == _unset ? this.earlyStop : earlyStop as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'utc_timestamp': utcTimestamp.toUtc().toIso8601String(),
      'app_monotonic_timestamp_us': appMonotonicTimestampUs,
      'session_elapsed_ms': sessionElapsedMs,
      'participant_id': participantId,
      'session_id': sessionId,
      'phase': phase,
      'condition': condition,
      'strategy': strategy,
      'target_hr_low': targetHrLow,
      'target_hr_high': targetHrHigh,
      'target_hr_center': targetHrCenter,
      'openearable_hr': openearableHr,
      'openearable_hr_age_ms': openearableHrAgeMs,
      'openearable_ppg_quality': openearablePpgQuality,
      'openearable_hr_controller_eligible': openearableHrControllerEligible,
      'polar_hr': polarHr,
      'polar_hr_age_ms': polarHrAgeMs,
      'polar_connected': polarConnected,
      'polar_rmssd_ms': polarRmssdMs,
      'polar_sdnn_ms': polarSdnnMs,
      'selected_hr_source': selectedHrSource,
      'selected_hr': selectedHr,
      'openearable_minus_polar_hr': openearableMinusPolarHr,
      'cadence_earable': cadenceEarable,
      'cadence_earable_quality': cadenceEarableQuality,
      'cadence_polar': cadencePolar,
      'cadence_polar_quality': cadencePolarQuality,
      'selected_cadence_source': selectedCadenceSource,
      'natural_cadence_warmup': naturalCadenceWarmup,
      'music_mode': musicMode,
      'music_base_bpm': musicBaseBpm,
      'playback_speed': playbackSpeed,
      'effective_music_bpm': effectiveMusicBpm,
      'track_id': trackId,
      'audio_route': audioRoute,
      'adaptation_action': adaptationAction,
      'adaptation_reason': adaptationReason,
      'hr_error': hrError,
      'hr_trend_bpm_per_min': hrTrendBpmPerMin,
      'user_override': userOverride,
      'sensor_connection_state': sensorConnectionState,
      'early_stop': earlyStop,
    };
  }

  factory TrialDerivedTimelineSample.fromJson(Map<String, dynamic> json) {
    return TrialDerivedTimelineSample(
      utcTimestamp: DateTime.parse(json['utc_timestamp'] as String).toUtc(),
      appMonotonicTimestampUs: _toInt(json['app_monotonic_timestamp_us']),
      sessionElapsedMs: _toInt(json['session_elapsed_ms']),
      participantId: json['participant_id'] as String,
      sessionId: json['session_id'] as String,
      phase: json['phase'] as String?,
      condition: json['condition'] as String?,
      strategy: json['strategy'] as String?,
      targetHrLow: _toDouble(json['target_hr_low']),
      targetHrHigh: _toDouble(json['target_hr_high']),
      targetHrCenter: _toDouble(json['target_hr_center']),
      openearableHr: _toDouble(json['openearable_hr']),
      openearableHrAgeMs: _toInt(json['openearable_hr_age_ms']),
      openearablePpgQuality: json['openearable_ppg_quality'] as String?,
      openearableHrControllerEligible:
          json['openearable_hr_controller_eligible'] as bool?,
      polarHr: _toDouble(json['polar_hr']),
      polarHrAgeMs: _toInt(json['polar_hr_age_ms']),
      polarConnected: json['polar_connected'] as bool?,
      polarRmssdMs: _toDouble(json['polar_rmssd_ms']),
      polarSdnnMs: _toDouble(json['polar_sdnn_ms']),
      selectedHrSource: json['selected_hr_source'] as String?,
      selectedHr: _toDouble(json['selected_hr']),
      openearableMinusPolarHr: _toDouble(json['openearable_minus_polar_hr']),
      cadenceEarable: _toDouble(json['cadence_earable']),
      cadenceEarableQuality: json['cadence_earable_quality'] as String?,
      cadencePolar: _toDouble(json['cadence_polar']),
      cadencePolarQuality: json['cadence_polar_quality'] as String?,
      selectedCadenceSource: json['selected_cadence_source'] as String?,
      naturalCadenceWarmup: _toDouble(json['natural_cadence_warmup']),
      musicMode: json['music_mode'] as String?,
      musicBaseBpm: _toDouble(json['music_base_bpm']),
      playbackSpeed: _toDouble(json['playback_speed']),
      effectiveMusicBpm: _toDouble(json['effective_music_bpm']),
      trackId: json['track_id'] as String?,
      audioRoute: json['audio_route'] as String?,
      adaptationAction: json['adaptation_action'] as String?,
      adaptationReason: json['adaptation_reason'] as String?,
      hrError: _toDouble(json['hr_error']),
      hrTrendBpmPerMin: _toDouble(json['hr_trend_bpm_per_min']),
      userOverride: json['user_override'] as bool?,
      sensorConnectionState: json['sensor_connection_state'] as String?,
      earlyStop: json['early_stop'] as bool?,
    );
  }

  List<String> toCsvRow() {
    return <Object?>[
      utcTimestamp.toUtc().toIso8601String(),
      appMonotonicTimestampUs,
      sessionElapsedMs,
      participantId,
      sessionId,
      phase,
      condition,
      strategy,
      targetHrLow,
      targetHrHigh,
      targetHrCenter,
      openearableHr,
      openearableHrAgeMs,
      openearablePpgQuality,
      openearableHrControllerEligible,
      polarHr,
      polarHrAgeMs,
      polarConnected,
      polarRmssdMs,
      polarSdnnMs,
      selectedHrSource,
      selectedHr,
      openearableMinusPolarHr,
      cadenceEarable,
      cadenceEarableQuality,
      cadencePolar,
      cadencePolarQuality,
      selectedCadenceSource,
      naturalCadenceWarmup,
      musicMode,
      musicBaseBpm,
      playbackSpeed,
      effectiveMusicBpm,
      trackId,
      audioRoute,
      adaptationAction,
      adaptationReason,
      hrError,
      hrTrendBpmPerMin,
      userOverride,
      sensorConnectionState,
      earlyStop,
    ].map(TrialCsvUtils.escapeCsvValue).toList(growable: false);
  }

  static int? _toInt(Object? value) {
    if (value is num) {
      return value.toInt();
    }
    return null;
  }

  static double? _toDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return null;
  }
}
