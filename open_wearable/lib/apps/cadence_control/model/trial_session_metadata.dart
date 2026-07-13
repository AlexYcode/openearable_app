import 'trial_external_questionnaire_config.dart';
import 'trial_external_questionnaire_status.dart';
import 'trial_feedback_mode.dart';
import 'trial_interview_audio_metadata.dart';

class TrialSessionMetadata {
  static const Object _unset = Object();

  final String participantId;
  final String sessionId;
  final DateTime? date;
  final DateTime? startTime;
  final String? condition;
  final int? conditionOrderPosition;
  final int? age;
  final String? genderCategory;
  final double? heightCm;
  final double? weightKg;
  final int? restingHeartRateBpm;
  final int? restingHeartRateSnapshotBpm;
  final String? restingHeartRateSnapshotSource;
  final DateTime? restingHeartRateSnapshotAtUtc;
  final int? enteredHrMax;
  final double? estimatedHrMax;
  final int? usedHrMax;
  final String? hrMaxSource;
  final String? measuredHrMaxSource;
  final bool? usuallyRunsWithMusic;
  final double? weeklyRunningKm;
  final String? runningExperienceCategory;
  final String? treadmillOrOutdoor;
  final String? routeIdOrTreadmillId;
  final String? surface;
  final double? ambientTemperatureIfAvailable;
  final String? weatherCondition;
  final double? windSpeedKmh;
  final String? weatherNoteIfOutdoor;
  final String? targetHeartRateZone;
  final int? warmupDuration;
  final int? targetDuration;
  final int? cooldownDuration;
  final TrialFeedbackMode? feedbackModeSnapshot;
  final TrialExternalQuestionnaireConfig? externalQuestionnaireConfigSnapshot;
  final TrialExternalQuestionnaireStatus? externalQuestionnaireStatus;
  final bool? interviewAudioEnabled;
  final TrialInterviewAudioMetadata? interviewAudioMetadata;
  final Map<String, dynamic>? controllerSettingsSnapshot;
  final Map<String, dynamic>? audioSettingsSnapshot;
  final List<String>? deviceIdsPseudonymized;
  final Map<String, dynamic>? deviceFirmwareVersions;
  final String? appCommitSha;
  final String? libraryCommitSha;
  final bool? earlyStop;
  final String? earlyStopReason;
  final String schemaVersion;
  final DateTime createdAtUtc;

  TrialSessionMetadata({
    required this.participantId,
    required this.sessionId,
    this.date,
    this.startTime,
    this.condition,
    this.conditionOrderPosition,
    this.age,
    this.genderCategory,
    this.heightCm,
    this.weightKg,
    this.restingHeartRateBpm,
    this.restingHeartRateSnapshotBpm,
    this.restingHeartRateSnapshotSource,
    this.restingHeartRateSnapshotAtUtc,
    this.enteredHrMax,
    this.estimatedHrMax,
    this.usedHrMax,
    this.hrMaxSource,
    this.measuredHrMaxSource,
    this.usuallyRunsWithMusic,
    this.weeklyRunningKm,
    this.runningExperienceCategory,
    this.treadmillOrOutdoor,
    this.routeIdOrTreadmillId,
    this.surface,
    this.ambientTemperatureIfAvailable,
    this.weatherCondition,
    this.windSpeedKmh,
    this.weatherNoteIfOutdoor,
    this.targetHeartRateZone,
    this.warmupDuration,
    this.targetDuration,
    this.cooldownDuration,
    this.feedbackModeSnapshot,
    this.externalQuestionnaireConfigSnapshot,
    this.externalQuestionnaireStatus,
    this.interviewAudioEnabled,
    this.interviewAudioMetadata,
    this.controllerSettingsSnapshot,
    this.audioSettingsSnapshot,
    this.deviceIdsPseudonymized,
    this.deviceFirmwareVersions,
    this.appCommitSha,
    this.libraryCommitSha,
    this.earlyStop,
    this.earlyStopReason,
    this.schemaVersion = '1.0.0',
    DateTime? createdAtUtc,
  }) : createdAtUtc = (createdAtUtc ?? DateTime.now()).toUtc();

  TrialSessionMetadata copyWith({
    Object? participantId = _unset,
    Object? sessionId = _unset,
    Object? date = _unset,
    Object? startTime = _unset,
    Object? condition = _unset,
    Object? conditionOrderPosition = _unset,
    Object? age = _unset,
    Object? genderCategory = _unset,
    Object? heightCm = _unset,
    Object? weightKg = _unset,
    Object? restingHeartRateBpm = _unset,
    Object? restingHeartRateSnapshotBpm = _unset,
    Object? restingHeartRateSnapshotSource = _unset,
    Object? restingHeartRateSnapshotAtUtc = _unset,
    Object? enteredHrMax = _unset,
    Object? estimatedHrMax = _unset,
    Object? usedHrMax = _unset,
    Object? hrMaxSource = _unset,
    Object? measuredHrMaxSource = _unset,
    Object? usuallyRunsWithMusic = _unset,
    Object? weeklyRunningKm = _unset,
    Object? runningExperienceCategory = _unset,
    Object? treadmillOrOutdoor = _unset,
    Object? routeIdOrTreadmillId = _unset,
    Object? surface = _unset,
    Object? ambientTemperatureIfAvailable = _unset,
    Object? weatherCondition = _unset,
    Object? windSpeedKmh = _unset,
    Object? weatherNoteIfOutdoor = _unset,
    Object? targetHeartRateZone = _unset,
    Object? warmupDuration = _unset,
    Object? targetDuration = _unset,
    Object? cooldownDuration = _unset,
    Object? feedbackModeSnapshot = _unset,
    Object? externalQuestionnaireConfigSnapshot = _unset,
    Object? externalQuestionnaireStatus = _unset,
    Object? interviewAudioEnabled = _unset,
    Object? interviewAudioMetadata = _unset,
    Object? controllerSettingsSnapshot = _unset,
    Object? audioSettingsSnapshot = _unset,
    Object? deviceIdsPseudonymized = _unset,
    Object? deviceFirmwareVersions = _unset,
    Object? appCommitSha = _unset,
    Object? libraryCommitSha = _unset,
    Object? earlyStop = _unset,
    Object? earlyStopReason = _unset,
    Object? schemaVersion = _unset,
    Object? createdAtUtc = _unset,
  }) {
    return TrialSessionMetadata(
      participantId: participantId == _unset
          ? this.participantId
          : participantId as String,
      sessionId: sessionId == _unset ? this.sessionId : sessionId as String,
      date: date == _unset ? this.date : date as DateTime?,
      startTime: startTime == _unset ? this.startTime : startTime as DateTime?,
      condition: condition == _unset ? this.condition : condition as String?,
      conditionOrderPosition: conditionOrderPosition == _unset
          ? this.conditionOrderPosition
          : conditionOrderPosition as int?,
      age: age == _unset ? this.age : age as int?,
      genderCategory: genderCategory == _unset
          ? this.genderCategory
          : genderCategory as String?,
      heightCm: heightCm == _unset ? this.heightCm : heightCm as double?,
      weightKg: weightKg == _unset ? this.weightKg : weightKg as double?,
      restingHeartRateBpm: restingHeartRateBpm == _unset
          ? this.restingHeartRateBpm
          : restingHeartRateBpm as int?,
      restingHeartRateSnapshotBpm: restingHeartRateSnapshotBpm == _unset
          ? this.restingHeartRateSnapshotBpm
          : restingHeartRateSnapshotBpm as int?,
      restingHeartRateSnapshotSource: restingHeartRateSnapshotSource == _unset
          ? this.restingHeartRateSnapshotSource
          : restingHeartRateSnapshotSource as String?,
      restingHeartRateSnapshotAtUtc: restingHeartRateSnapshotAtUtc == _unset
          ? this.restingHeartRateSnapshotAtUtc
          : restingHeartRateSnapshotAtUtc as DateTime?,
      enteredHrMax:
          enteredHrMax == _unset ? this.enteredHrMax : enteredHrMax as int?,
      estimatedHrMax: estimatedHrMax == _unset
          ? this.estimatedHrMax
          : estimatedHrMax as double?,
      usedHrMax: usedHrMax == _unset ? this.usedHrMax : usedHrMax as int?,
      hrMaxSource:
          hrMaxSource == _unset ? this.hrMaxSource : hrMaxSource as String?,
      measuredHrMaxSource: measuredHrMaxSource == _unset
          ? this.measuredHrMaxSource
          : measuredHrMaxSource as String?,
      usuallyRunsWithMusic: usuallyRunsWithMusic == _unset
          ? this.usuallyRunsWithMusic
          : usuallyRunsWithMusic as bool?,
      weeklyRunningKm: weeklyRunningKm == _unset
          ? this.weeklyRunningKm
          : weeklyRunningKm as double?,
      runningExperienceCategory: runningExperienceCategory == _unset
          ? this.runningExperienceCategory
          : runningExperienceCategory as String?,
      treadmillOrOutdoor: treadmillOrOutdoor == _unset
          ? this.treadmillOrOutdoor
          : treadmillOrOutdoor as String?,
      routeIdOrTreadmillId: routeIdOrTreadmillId == _unset
          ? this.routeIdOrTreadmillId
          : routeIdOrTreadmillId as String?,
      surface: surface == _unset ? this.surface : surface as String?,
      ambientTemperatureIfAvailable: ambientTemperatureIfAvailable == _unset
          ? this.ambientTemperatureIfAvailable
          : ambientTemperatureIfAvailable as double?,
      weatherCondition: weatherCondition == _unset
          ? this.weatherCondition
          : weatherCondition as String?,
      windSpeedKmh:
          windSpeedKmh == _unset ? this.windSpeedKmh : windSpeedKmh as double?,
      weatherNoteIfOutdoor: weatherNoteIfOutdoor == _unset
          ? this.weatherNoteIfOutdoor
          : weatherNoteIfOutdoor as String?,
      targetHeartRateZone: targetHeartRateZone == _unset
          ? this.targetHeartRateZone
          : targetHeartRateZone as String?,
      warmupDuration: warmupDuration == _unset
          ? this.warmupDuration
          : warmupDuration as int?,
      targetDuration: targetDuration == _unset
          ? this.targetDuration
          : targetDuration as int?,
      cooldownDuration: cooldownDuration == _unset
          ? this.cooldownDuration
          : cooldownDuration as int?,
      feedbackModeSnapshot: feedbackModeSnapshot == _unset
          ? this.feedbackModeSnapshot
          : feedbackModeSnapshot as TrialFeedbackMode?,
      externalQuestionnaireConfigSnapshot:
          externalQuestionnaireConfigSnapshot == _unset
              ? this.externalQuestionnaireConfigSnapshot
              : externalQuestionnaireConfigSnapshot
                  as TrialExternalQuestionnaireConfig?,
      externalQuestionnaireStatus: externalQuestionnaireStatus == _unset
          ? this.externalQuestionnaireStatus
          : externalQuestionnaireStatus as TrialExternalQuestionnaireStatus?,
      interviewAudioEnabled: interviewAudioEnabled == _unset
          ? this.interviewAudioEnabled
          : interviewAudioEnabled as bool?,
      interviewAudioMetadata: interviewAudioMetadata == _unset
          ? this.interviewAudioMetadata
          : interviewAudioMetadata as TrialInterviewAudioMetadata?,
      controllerSettingsSnapshot: controllerSettingsSnapshot == _unset
          ? this.controllerSettingsSnapshot
          : controllerSettingsSnapshot as Map<String, dynamic>?,
      audioSettingsSnapshot: audioSettingsSnapshot == _unset
          ? this.audioSettingsSnapshot
          : audioSettingsSnapshot as Map<String, dynamic>?,
      deviceIdsPseudonymized: deviceIdsPseudonymized == _unset
          ? this.deviceIdsPseudonymized
          : deviceIdsPseudonymized as List<String>?,
      deviceFirmwareVersions: deviceFirmwareVersions == _unset
          ? this.deviceFirmwareVersions
          : deviceFirmwareVersions as Map<String, dynamic>?,
      appCommitSha:
          appCommitSha == _unset ? this.appCommitSha : appCommitSha as String?,
      libraryCommitSha: libraryCommitSha == _unset
          ? this.libraryCommitSha
          : libraryCommitSha as String?,
      earlyStop: earlyStop == _unset ? this.earlyStop : earlyStop as bool?,
      earlyStopReason: earlyStopReason == _unset
          ? this.earlyStopReason
          : earlyStopReason as String?,
      schemaVersion: schemaVersion == _unset
          ? this.schemaVersion
          : schemaVersion as String,
      createdAtUtc:
          createdAtUtc == _unset ? this.createdAtUtc : createdAtUtc as DateTime,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'participant_id': participantId,
      'session_id': sessionId,
      'date': date?.toUtc().toIso8601String(),
      'start_time': startTime?.toUtc().toIso8601String(),
      'condition': condition,
      'condition_order_position': conditionOrderPosition,
      'age': age,
      'gender_category': genderCategory,
      'height_cm': heightCm,
      'weight_kg': weightKg,
      'resting_heart_rate_bpm': restingHeartRateBpm,
      'resting_heart_rate_snapshot_bpm': restingHeartRateSnapshotBpm,
      'resting_heart_rate_snapshot_source': restingHeartRateSnapshotSource,
      'resting_heart_rate_snapshot_at_utc':
          restingHeartRateSnapshotAtUtc?.toUtc().toIso8601String(),
      'entered_hr_max': enteredHrMax,
      'estimated_hr_max': estimatedHrMax,
      'used_hr_max': usedHrMax,
      'hr_max_source': hrMaxSource,
      'measured_hr_max_source': measuredHrMaxSource,
      'usually_runs_with_music': usuallyRunsWithMusic,
      'weekly_running_km': weeklyRunningKm,
      'running_experience_category': runningExperienceCategory,
      'treadmill_or_outdoor': treadmillOrOutdoor,
      'route_id_or_treadmill_id': routeIdOrTreadmillId,
      'surface': surface,
      'ambient_temperature_if_available': ambientTemperatureIfAvailable,
      'weather_condition': weatherCondition,
      'wind_speed_kmh': windSpeedKmh,
      'weather_note_if_outdoor': weatherNoteIfOutdoor,
      'target_heart_rate_zone': targetHeartRateZone,
      'warmup_duration': warmupDuration,
      'target_duration': targetDuration,
      'cooldown_duration': cooldownDuration,
      'feedback_mode_snapshot': feedbackModeSnapshot?.serializedLabel,
      'external_questionnaire_config_snapshot':
          externalQuestionnaireConfigSnapshot?.toSafeJson(),
      'external_questionnaire_status': externalQuestionnaireStatus?.toJson(),
      'interview_audio_enabled': interviewAudioEnabled,
      'interview_audio_metadata': interviewAudioMetadata?.toJson(),
      'controller_settings_snapshot': controllerSettingsSnapshot,
      'audio_settings_snapshot': audioSettingsSnapshot,
      'device_ids_pseudonymized': deviceIdsPseudonymized,
      'device_firmware_versions': deviceFirmwareVersions,
      'app_commit_sha': appCommitSha,
      'library_commit_sha': libraryCommitSha,
      'early_stop': earlyStop,
      'early_stop_reason': earlyStopReason,
      'schema_version': schemaVersion,
      'created_at_utc': createdAtUtc.toUtc().toIso8601String(),
    };
  }

  factory TrialSessionMetadata.fromJson(Map<String, dynamic> json) {
    return TrialSessionMetadata(
      participantId: json['participant_id'] as String,
      sessionId: json['session_id'] as String,
      date: _toDateTime(json['date']),
      startTime: _toDateTime(json['start_time']),
      condition: json['condition'] as String?,
      conditionOrderPosition: _toInt(json['condition_order_position']),
      age: _toInt(json['age']),
      genderCategory: json['gender_category'] as String?,
      heightCm: _toDouble(json['height_cm']),
      weightKg: _toDouble(json['weight_kg']),
      restingHeartRateBpm: _toInt(json['resting_heart_rate_bpm']),
      restingHeartRateSnapshotBpm:
          _toInt(json['resting_heart_rate_snapshot_bpm']),
      restingHeartRateSnapshotSource:
          json['resting_heart_rate_snapshot_source'] as String?,
      restingHeartRateSnapshotAtUtc:
          _toDateTime(json['resting_heart_rate_snapshot_at_utc']),
      enteredHrMax: _toInt(json['entered_hr_max']),
      estimatedHrMax: _toDouble(json['estimated_hr_max']),
      usedHrMax: _toInt(json['used_hr_max']),
      hrMaxSource: json['hr_max_source'] as String?,
      measuredHrMaxSource: json['measured_hr_max_source'] as String?,
      usuallyRunsWithMusic: json['usually_runs_with_music'] as bool?,
      weeklyRunningKm: _toDouble(json['weekly_running_km']),
      runningExperienceCategory: json['running_experience_category'] as String?,
      treadmillOrOutdoor: json['treadmill_or_outdoor'] as String?,
      routeIdOrTreadmillId: json['route_id_or_treadmill_id'] as String?,
      surface: json['surface'] as String?,
      ambientTemperatureIfAvailable:
          _toDouble(json['ambient_temperature_if_available']),
      weatherCondition: json['weather_condition'] as String?,
      windSpeedKmh: _toDouble(json['wind_speed_kmh']),
      weatherNoteIfOutdoor: json['weather_note_if_outdoor'] as String?,
      targetHeartRateZone: json['target_heart_rate_zone'] as String?,
      warmupDuration: _toInt(json['warmup_duration']),
      targetDuration: _toInt(json['target_duration']),
      cooldownDuration: _toInt(json['cooldown_duration']),
      feedbackModeSnapshot: TrialFeedbackModeSerialization.fromSerializedLabel(
        json['feedback_mode_snapshot'],
      ),
      externalQuestionnaireConfigSnapshot: _toExternalQuestionnaireConfig(
        json['external_questionnaire_config_snapshot'],
      ),
      externalQuestionnaireStatus: _toExternalQuestionnaireStatus(
        json['external_questionnaire_status'],
      ),
      interviewAudioEnabled: json['interview_audio_enabled'] as bool?,
      interviewAudioMetadata: _toInterviewAudioMetadata(
        json['interview_audio_metadata'],
      ),
      controllerSettingsSnapshot: _toMap(json['controller_settings_snapshot']),
      audioSettingsSnapshot: _toMap(json['audio_settings_snapshot']),
      deviceIdsPseudonymized: _toStringList(json['device_ids_pseudonymized']),
      deviceFirmwareVersions: _toMap(json['device_firmware_versions']),
      appCommitSha: json['app_commit_sha'] as String?,
      libraryCommitSha: json['library_commit_sha'] as String?,
      earlyStop: json['early_stop'] as bool?,
      earlyStopReason: json['early_stop_reason'] as String?,
      schemaVersion: (json['schema_version'] as String?) ?? '1.0.0',
      createdAtUtc:
          _toDateTime(json['created_at_utc']) ?? DateTime.now().toUtc(),
    );
  }

  static DateTime? _toDateTime(Object? value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.parse(value).toUtc();
    }
    return null;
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

  static Map<String, dynamic>? _toMap(Object? value) {
    if (value is Map) {
      return value.map((dynamic key, dynamic mapValue) {
        return MapEntry(key.toString(), mapValue);
      });
    }
    return null;
  }

  static TrialExternalQuestionnaireConfig? _toExternalQuestionnaireConfig(
    Object? value,
  ) {
    if (value is Map<String, dynamic>) {
      return TrialExternalQuestionnaireConfig.fromJson(value);
    }
    if (value is Map) {
      return TrialExternalQuestionnaireConfig.fromJson(
        value.map((dynamic key, dynamic mapValue) {
          return MapEntry(key.toString(), mapValue);
        }),
      );
    }
    return null;
  }

  static TrialInterviewAudioMetadata? _toInterviewAudioMetadata(
    Object? value,
  ) {
    if (value is Map<String, dynamic>) {
      return TrialInterviewAudioMetadata.fromJson(value);
    }
    if (value is Map) {
      return TrialInterviewAudioMetadata.fromJson(
        value.map((dynamic key, dynamic mapValue) {
          return MapEntry(key.toString(), mapValue);
        }),
      );
    }
    return null;
  }

  static TrialExternalQuestionnaireStatus? _toExternalQuestionnaireStatus(
    Object? value,
  ) {
    if (value is Map<String, dynamic>) {
      return TrialExternalQuestionnaireStatus.fromJson(value);
    }
    if (value is Map) {
      return TrialExternalQuestionnaireStatus.fromJson(
        value.map((dynamic key, dynamic mapValue) {
          return MapEntry(key.toString(), mapValue);
        }),
      );
    }
    return null;
  }

  static List<String>? _toStringList(Object? value) {
    if (value is List) {
      return value
          .map((dynamic item) => item.toString())
          .toList(growable: false);
    }
    return null;
  }
}
