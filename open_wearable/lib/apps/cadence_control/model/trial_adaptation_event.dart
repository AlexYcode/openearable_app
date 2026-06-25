import 'trial_csv_utils.dart';

class TrialAdaptationEvent {
  static const List<String> csvHeader = <String>[
    'utc_timestamp',
    'app_monotonic_timestamp_us',
    'session_elapsed_ms',
    'participant_id',
    'session_id',
    'phase',
    'condition',
    'strategy',
    'previous_effective_music_bpm',
    'requested_effective_music_bpm',
    'clamped_effective_music_bpm',
    'new_effective_music_bpm',
    'previous_track_id',
    'new_track_id',
    'action',
    'reason',
    'selected_hr',
    'target_hr_low',
    'target_hr_high',
    'target_hr_center',
    'cadence',
    'cadence_quality',
    'success',
    'notes',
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
  final double? previousEffectiveMusicBpm;
  final double? requestedEffectiveMusicBpm;
  final double? clampedEffectiveMusicBpm;
  final double? newEffectiveMusicBpm;
  final String? previousTrackId;
  final String? newTrackId;
  final String? action;
  final String? reason;
  final double? selectedHr;
  final double? targetHrLow;
  final double? targetHrHigh;
  final double? targetHrCenter;
  final double? cadence;
  final String? cadenceQuality;
  final bool? success;
  final String? notes;

  const TrialAdaptationEvent({
    required this.utcTimestamp,
    required this.participantId,
    required this.sessionId,
    this.appMonotonicTimestampUs,
    this.sessionElapsedMs,
    this.phase,
    this.condition,
    this.strategy,
    this.previousEffectiveMusicBpm,
    this.requestedEffectiveMusicBpm,
    this.clampedEffectiveMusicBpm,
    this.newEffectiveMusicBpm,
    this.previousTrackId,
    this.newTrackId,
    this.action,
    this.reason,
    this.selectedHr,
    this.targetHrLow,
    this.targetHrHigh,
    this.targetHrCenter,
    this.cadence,
    this.cadenceQuality,
    this.success,
    this.notes,
  });

  TrialAdaptationEvent copyWith({
    Object? utcTimestamp = _unset,
    Object? appMonotonicTimestampUs = _unset,
    Object? sessionElapsedMs = _unset,
    Object? participantId = _unset,
    Object? sessionId = _unset,
    Object? phase = _unset,
    Object? condition = _unset,
    Object? strategy = _unset,
    Object? previousEffectiveMusicBpm = _unset,
    Object? requestedEffectiveMusicBpm = _unset,
    Object? clampedEffectiveMusicBpm = _unset,
    Object? newEffectiveMusicBpm = _unset,
    Object? previousTrackId = _unset,
    Object? newTrackId = _unset,
    Object? action = _unset,
    Object? reason = _unset,
    Object? selectedHr = _unset,
    Object? targetHrLow = _unset,
    Object? targetHrHigh = _unset,
    Object? targetHrCenter = _unset,
    Object? cadence = _unset,
    Object? cadenceQuality = _unset,
    Object? success = _unset,
    Object? notes = _unset,
  }) {
    return TrialAdaptationEvent(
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
      previousEffectiveMusicBpm: previousEffectiveMusicBpm == _unset
          ? this.previousEffectiveMusicBpm
          : previousEffectiveMusicBpm as double?,
      requestedEffectiveMusicBpm: requestedEffectiveMusicBpm == _unset
          ? this.requestedEffectiveMusicBpm
          : requestedEffectiveMusicBpm as double?,
      clampedEffectiveMusicBpm: clampedEffectiveMusicBpm == _unset
          ? this.clampedEffectiveMusicBpm
          : clampedEffectiveMusicBpm as double?,
      newEffectiveMusicBpm: newEffectiveMusicBpm == _unset
          ? this.newEffectiveMusicBpm
          : newEffectiveMusicBpm as double?,
      previousTrackId: previousTrackId == _unset
          ? this.previousTrackId
          : previousTrackId as String?,
      newTrackId:
          newTrackId == _unset ? this.newTrackId : newTrackId as String?,
      action: action == _unset ? this.action : action as String?,
      reason: reason == _unset ? this.reason : reason as String?,
      selectedHr:
          selectedHr == _unset ? this.selectedHr : selectedHr as double?,
      targetHrLow:
          targetHrLow == _unset ? this.targetHrLow : targetHrLow as double?,
      targetHrHigh:
          targetHrHigh == _unset ? this.targetHrHigh : targetHrHigh as double?,
      targetHrCenter: targetHrCenter == _unset
          ? this.targetHrCenter
          : targetHrCenter as double?,
      cadence: cadence == _unset ? this.cadence : cadence as double?,
      cadenceQuality: cadenceQuality == _unset
          ? this.cadenceQuality
          : cadenceQuality as String?,
      success: success == _unset ? this.success : success as bool?,
      notes: notes == _unset ? this.notes : notes as String?,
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
      'previous_effective_music_bpm': previousEffectiveMusicBpm,
      'requested_effective_music_bpm': requestedEffectiveMusicBpm,
      'clamped_effective_music_bpm': clampedEffectiveMusicBpm,
      'new_effective_music_bpm': newEffectiveMusicBpm,
      'previous_track_id': previousTrackId,
      'new_track_id': newTrackId,
      'action': action,
      'reason': reason,
      'selected_hr': selectedHr,
      'target_hr_low': targetHrLow,
      'target_hr_high': targetHrHigh,
      'target_hr_center': targetHrCenter,
      'cadence': cadence,
      'cadence_quality': cadenceQuality,
      'success': success,
      'notes': notes,
    };
  }

  factory TrialAdaptationEvent.fromJson(Map<String, dynamic> json) {
    return TrialAdaptationEvent(
      utcTimestamp: DateTime.parse(json['utc_timestamp'] as String).toUtc(),
      appMonotonicTimestampUs: _toInt(json['app_monotonic_timestamp_us']),
      sessionElapsedMs: _toInt(json['session_elapsed_ms']),
      participantId: json['participant_id'] as String,
      sessionId: json['session_id'] as String,
      phase: json['phase'] as String?,
      condition: json['condition'] as String?,
      strategy: json['strategy'] as String?,
      previousEffectiveMusicBpm:
          _toDouble(json['previous_effective_music_bpm']),
      requestedEffectiveMusicBpm:
          _toDouble(json['requested_effective_music_bpm']),
      clampedEffectiveMusicBpm: _toDouble(json['clamped_effective_music_bpm']),
      newEffectiveMusicBpm: _toDouble(json['new_effective_music_bpm']),
      previousTrackId: json['previous_track_id'] as String?,
      newTrackId: json['new_track_id'] as String?,
      action: json['action'] as String?,
      reason: json['reason'] as String?,
      selectedHr: _toDouble(json['selected_hr']),
      targetHrLow: _toDouble(json['target_hr_low']),
      targetHrHigh: _toDouble(json['target_hr_high']),
      targetHrCenter: _toDouble(json['target_hr_center']),
      cadence: _toDouble(json['cadence']),
      cadenceQuality: json['cadence_quality'] as String?,
      success: json['success'] as bool?,
      notes: json['notes'] as String?,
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
      previousEffectiveMusicBpm,
      requestedEffectiveMusicBpm,
      clampedEffectiveMusicBpm,
      newEffectiveMusicBpm,
      previousTrackId,
      newTrackId,
      action,
      reason,
      selectedHr,
      targetHrLow,
      targetHrHigh,
      targetHrCenter,
      cadence,
      cadenceQuality,
      success,
      notes,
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
