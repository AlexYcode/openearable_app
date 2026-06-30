import 'trial_external_questionnaire_status.dart';
import 'trial_external_questionnaire_config.dart';
import 'trial_feedback_mode.dart';
import 'run_session_config.dart';
import 'adaptive_tempo_config.dart';
import 'controller_hr_source_priority.dart';

enum AthleteGender {
  female,
  male,
  other,
}

const List<String> runningExperienceCategories = <String>[
  'beginner',
  'recreational',
  'regular',
  'experienced',
];

enum HrMaxSource {
  entered,
  tanakaEstimate,
}

extension HrMaxSourceLabel on HrMaxSource {
  String get serializedLabel => switch (this) {
        HrMaxSource.entered => 'entered',
        HrMaxSource.tanakaEstimate => 'tanaka_estimate',
      };
}

enum CadenceRecordingFileLocation {
  platformDefault,
  appDocuments,
  temporaryDirectory,
}

extension CadenceRecordingFileLocationLabel
    on CadenceRecordingFileLocation {
  String get serializedLabel => switch (this) {
        CadenceRecordingFileLocation.platformDefault => 'platform_default',
        CadenceRecordingFileLocation.appDocuments => 'app_documents',
        CadenceRecordingFileLocation.temporaryDirectory =>
          'temporary_directory',
      };

  String get label => switch (this) {
        CadenceRecordingFileLocation.platformDefault =>
          'Auto (recommended)',
        CadenceRecordingFileLocation.appDocuments =>
          'App documents (internal)',
        CadenceRecordingFileLocation.temporaryDirectory =>
          'Temporary directory',
      };
}

class CadenceProfileSettings {
  static const String defaultParticipantId = 'participant-001';
  static const String defaultRunningExperienceCategory = 'recreational';
  static const Object _unset = Object();

  final String participantId;
  final int age;
  final AthleteGender gender;
  final int? measuredMaxHeartRate;
  final double weeklyRunningKm;
  final String runningExperienceCategory;
  final int? manualTargetHeartRateBpm;
  final int manualTempoStepBpm;
  final AdaptiveControlMethod adaptiveControlMethod;
  final int hrSmoothingWindowSeconds;
  final double outsideZoneMarginBpm;
  final double continuousStepPercent;
  final double jumpStepPercent;
  final int settlingGateSeconds;
  final double comfortClampPercent;
  final bool showAdaptiveDebug;
  final bool sessionAdaptDuringCooldown;
  final ControllerHrSourcePriority controllerHrSourcePriority;
  final CadenceRecordingFileLocation recordingFileLocation;
  final TrialFeedbackMode feedbackMode;
  final TrialExternalQuestionnaireConfig externalQuestionnaireConfig;
  final bool interviewAudioEnabled;
  final int sessionWarmupDurationSeconds;
  final int sessionTargetRunDurationSeconds;
  final int sessionCooldownGuidanceSeconds;
  final StudyCondition sessionCondition;
  final bool sessionMusicDuringWarmup;
  final bool sessionMusicDuringCooldown;

  const CadenceProfileSettings({
    this.participantId = defaultParticipantId,
    required this.age,
    required this.gender,
    int? measuredMaxHeartRate,
    this.weeklyRunningKm = 0,
    this.runningExperienceCategory = defaultRunningExperienceCategory,
    this.manualTargetHeartRateBpm,
    this.manualTempoStepBpm = 3,
    int? maxHeartRate,
    this.sessionWarmupDurationSeconds = 180,
    this.sessionTargetRunDurationSeconds = 1200,
    this.sessionCooldownGuidanceSeconds = 120,
    this.sessionCondition = StudyCondition.fixedAudio,
    this.sessionMusicDuringWarmup = false,
    this.sessionMusicDuringCooldown = false,
    this.adaptiveControlMethod = AdaptiveControlMethod.conservativeGated,
    this.hrSmoothingWindowSeconds = 25,
    this.outsideZoneMarginBpm = 5,
    this.continuousStepPercent = 0.01,
    this.jumpStepPercent = 0.06,
    this.settlingGateSeconds = 30,
    this.comfortClampPercent = 0.075,
    this.showAdaptiveDebug = false,
    this.sessionAdaptDuringCooldown = false,
    this.controllerHrSourcePriority = ControllerHrSourcePriority.polarFirst,
    this.recordingFileLocation = CadenceRecordingFileLocation.platformDefault,
    this.feedbackMode = TrialFeedbackMode.inApp,
    this.externalQuestionnaireConfig =
        const TrialExternalQuestionnaireConfig(
      provider: ExternalQuestionnaireProvider.none,
    ),
    this.interviewAudioEnabled = false,
  }) : measuredMaxHeartRate = measuredMaxHeartRate ?? maxHeartRate;

  const CadenceProfileSettings.defaults()
      : participantId = defaultParticipantId,
        age = 30,
        gender = AthleteGender.other,
        measuredMaxHeartRate = null,
        weeklyRunningKm = 0,
        runningExperienceCategory = defaultRunningExperienceCategory,
        manualTargetHeartRateBpm = null,
        manualTempoStepBpm = 3,
        sessionWarmupDurationSeconds = 180,
        sessionTargetRunDurationSeconds = 1200,
        sessionCooldownGuidanceSeconds = 120,
        sessionCondition = StudyCondition.fixedAudio,
        sessionMusicDuringWarmup = false,
        sessionMusicDuringCooldown = false,
        adaptiveControlMethod = AdaptiveControlMethod.conservativeGated,
        hrSmoothingWindowSeconds = 25,
        outsideZoneMarginBpm = 5,
        continuousStepPercent = 0.01,
        jumpStepPercent = 0.06,
        settlingGateSeconds = 30,
        comfortClampPercent = 0.075,
        showAdaptiveDebug = false,
        sessionAdaptDuringCooldown = false,
        controllerHrSourcePriority = ControllerHrSourcePriority.polarFirst,
        recordingFileLocation = CadenceRecordingFileLocation.platformDefault,
        feedbackMode = TrialFeedbackMode.inApp,
        externalQuestionnaireConfig = const TrialExternalQuestionnaireConfig(
          provider: ExternalQuestionnaireProvider.none,
        ),
        interviewAudioEnabled = false;

  static const List<int> allowedWarmupOptionsSeconds = <int>[
    120,
    150,
    180,
    210,
    240,
    270,
    300,
  ];
  static const List<int> allowedTargetRunOptionsSeconds = <int>[
    300,
    600,
    900,
    1200,
    1500,
    1800,
  ];
  static const List<int> allowedCooldownGuidanceOptionsSeconds = <int>[
    60,
    120,
    180,
    240,
    300,
  ];

  double get estimatedMaxHeartRate => 208 - (0.7 * age);

  int get effectiveMaxHeartRate {
    final measured = measuredMaxHeartRate;
    if (measured != null && measured > 0) {
      return measured;
    }
    return estimatedMaxHeartRate.round();
  }

  HrMaxSource get hrMaxSource {
    final measured = measuredMaxHeartRate;
    if (measured != null && measured > 0) {
      return HrMaxSource.entered;
    }
    return HrMaxSource.tanakaEstimate;
  }

  int get maxHeartRate => effectiveMaxHeartRate;

  bool get hasManualTargetHeartRateOverride =>
      manualTargetHeartRateBpm != null && manualTargetHeartRateBpm! > 0;

  CadenceProfileSettings copyWith({
    Object? participantId = _unset,
    Object? age = _unset,
    Object? gender = _unset,
    Object? measuredMaxHeartRate = _unset,
    Object? maxHeartRate = _unset,
    Object? weeklyRunningKm = _unset,
    Object? runningExperienceCategory = _unset,
    Object? manualTargetHeartRateBpm = _unset,
    Object? manualTempoStepBpm = _unset,
    Object? sessionWarmupDurationSeconds = _unset,
    Object? sessionTargetRunDurationSeconds = _unset,
    Object? sessionCooldownGuidanceSeconds = _unset,
    Object? sessionCondition = _unset,
    Object? sessionMusicDuringWarmup = _unset,
    Object? sessionMusicDuringCooldown = _unset,
    Object? adaptiveControlMethod = _unset,
    Object? hrSmoothingWindowSeconds = _unset,
    Object? outsideZoneMarginBpm = _unset,
    Object? continuousStepPercent = _unset,
    Object? jumpStepPercent = _unset,
    Object? settlingGateSeconds = _unset,
    Object? comfortClampPercent = _unset,
    Object? showAdaptiveDebug = _unset,
    Object? sessionAdaptDuringCooldown = _unset,
    Object? controllerHrSourcePriority = _unset,
    Object? recordingFileLocation = _unset,
    Object? feedbackMode = _unset,
    Object? externalQuestionnaireConfig = _unset,
    Object? interviewAudioEnabled = _unset,
  }) {
    return CadenceProfileSettings(
      participantId: participantId == _unset
          ? this.participantId
          : participantId as String,
      age: age == _unset ? this.age : age as int,
      gender: gender == _unset ? this.gender : gender as AthleteGender,
      measuredMaxHeartRate: measuredMaxHeartRate != _unset
          ? measuredMaxHeartRate as int?
          : maxHeartRate != _unset
              ? maxHeartRate as int?
              : this.measuredMaxHeartRate,
      weeklyRunningKm: weeklyRunningKm == _unset
          ? this.weeklyRunningKm
          : weeklyRunningKm as double,
      runningExperienceCategory: runningExperienceCategory == _unset
          ? this.runningExperienceCategory
          : runningExperienceCategory as String,
      manualTargetHeartRateBpm: manualTargetHeartRateBpm == _unset
          ? this.manualTargetHeartRateBpm
          : manualTargetHeartRateBpm as int?,
      manualTempoStepBpm: manualTempoStepBpm == _unset
          ? this.manualTempoStepBpm
          : manualTempoStepBpm as int,
      sessionWarmupDurationSeconds: sessionWarmupDurationSeconds == _unset
          ? this.sessionWarmupDurationSeconds
          : sessionWarmupDurationSeconds as int,
      sessionTargetRunDurationSeconds: sessionTargetRunDurationSeconds == _unset
          ? this.sessionTargetRunDurationSeconds
          : sessionTargetRunDurationSeconds as int,
      sessionCooldownGuidanceSeconds: sessionCooldownGuidanceSeconds == _unset
          ? this.sessionCooldownGuidanceSeconds
          : sessionCooldownGuidanceSeconds as int,
      sessionCondition: sessionCondition == _unset
          ? this.sessionCondition
          : sessionCondition as StudyCondition,
      sessionMusicDuringWarmup: sessionMusicDuringWarmup == _unset
          ? this.sessionMusicDuringWarmup
          : sessionMusicDuringWarmup as bool,
      sessionMusicDuringCooldown: sessionMusicDuringCooldown == _unset
          ? this.sessionMusicDuringCooldown
          : sessionMusicDuringCooldown as bool,
      adaptiveControlMethod: adaptiveControlMethod == _unset
          ? this.adaptiveControlMethod
          : adaptiveControlMethod as AdaptiveControlMethod,
      hrSmoothingWindowSeconds: hrSmoothingWindowSeconds == _unset
          ? this.hrSmoothingWindowSeconds
          : hrSmoothingWindowSeconds as int,
      outsideZoneMarginBpm: outsideZoneMarginBpm == _unset
          ? this.outsideZoneMarginBpm
          : outsideZoneMarginBpm as double,
      continuousStepPercent: continuousStepPercent == _unset
          ? this.continuousStepPercent
          : continuousStepPercent as double,
      jumpStepPercent: jumpStepPercent == _unset
          ? this.jumpStepPercent
          : jumpStepPercent as double,
      settlingGateSeconds: settlingGateSeconds == _unset
          ? this.settlingGateSeconds
          : settlingGateSeconds as int,
      comfortClampPercent: comfortClampPercent == _unset
          ? this.comfortClampPercent
          : comfortClampPercent as double,
      showAdaptiveDebug: showAdaptiveDebug == _unset
          ? this.showAdaptiveDebug
          : showAdaptiveDebug as bool,
      sessionAdaptDuringCooldown: sessionAdaptDuringCooldown == _unset
          ? this.sessionAdaptDuringCooldown
          : sessionAdaptDuringCooldown as bool,
      controllerHrSourcePriority: controllerHrSourcePriority == _unset
          ? this.controllerHrSourcePriority
          : controllerHrSourcePriority as ControllerHrSourcePriority,
      recordingFileLocation: recordingFileLocation == _unset
          ? this.recordingFileLocation
          : recordingFileLocation as CadenceRecordingFileLocation,
      feedbackMode:
          feedbackMode == _unset ? this.feedbackMode : feedbackMode as TrialFeedbackMode,
      externalQuestionnaireConfig: externalQuestionnaireConfig == _unset
          ? this.externalQuestionnaireConfig
          : externalQuestionnaireConfig as TrialExternalQuestionnaireConfig,
      interviewAudioEnabled: interviewAudioEnabled == _unset
          ? this.interviewAudioEnabled
          : interviewAudioEnabled as bool,
    );
  }

  static String? validateParticipantId(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Participant ID is required.';
    }
    return null;
  }

  static String? validateAge(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null) {
      return 'Age is required.';
    }
    if (parsed <= 0) {
      return 'Age must be positive.';
    }
    return null;
  }

  static String? validateMeasuredMaxHeartRate(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return null;
    }
    final parsed = int.tryParse(text);
    if (parsed == null || parsed <= 0) {
      return 'Measured HRmax must be positive.';
    }
    return null;
  }

  static String? validateWeeklyRunningKm(String? value) {
    final parsed = double.tryParse(value?.trim() ?? '');
    if (parsed == null) {
      return 'Weekly running distance is required.';
    }
    if (parsed < 0) {
      return 'Weekly running distance must be non-negative.';
    }
    return null;
  }

  static String? validateManualTargetHeartRateBpm(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return null;
    }
    final parsed = int.tryParse(text);
    if (parsed == null || parsed <= 0) {
      return 'Manual target BPM must be positive.';
    }
    return null;
  }

  static String? validateManualTempoStepBpm(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null) {
      return 'Manual tempo step is required.';
    }
    if (parsed < 1 || parsed > 10) {
      return 'Manual tempo step must be between 1 and 10 BPM.';
    }
    return null;
  }
}
