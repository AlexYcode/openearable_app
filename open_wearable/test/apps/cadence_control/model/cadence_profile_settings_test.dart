import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_profile_settings.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_external_questionnaire_status.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_feedback_mode.dart';

void main() {
  test('Tanaka fallback age 30 gives 187 BPM estimated HRmax', () {
    const settings = CadenceProfileSettings(
      age: 30,
      gender: AthleteGender.other,
    );

    expect(settings.estimatedMaxHeartRate, 187);
    expect(settings.effectiveMaxHeartRate, 187);
    expect(settings.hrMaxSource, HrMaxSource.tanakaEstimate);
    expect(settings.hrMaxSource.serializedLabel, 'tanaka_estimate');
  });

  test('measured HRmax overrides estimate and source label is entered', () {
    const settings = CadenceProfileSettings(
      age: 30,
      gender: AthleteGender.other,
      measuredMaxHeartRate: 195,
    );

    expect(settings.estimatedMaxHeartRate, 187);
    expect(settings.effectiveMaxHeartRate, 195);
    expect(settings.hrMaxSource, HrMaxSource.entered);
    expect(settings.hrMaxSource.serializedLabel, 'entered');
  });

  test('default manualTempoStepBpm is 3', () {
    const settings = CadenceProfileSettings(
      age: 30,
      gender: AthleteGender.other,
    );

    expect(settings.manualTempoStepBpm, 3);
  });

  test('default recording file location is platform default', () {
    const settings = CadenceProfileSettings(
      age: 30,
      gender: AthleteGender.other,
    );

    expect(
      settings.recordingFileLocation,
      CadenceRecordingFileLocation.platformDefault,
    );
    expect(
      settings.recordingFileLocation.serializedLabel,
      'platform_default',
    );
  });

  test('default feedback mode is in app and feedback extras are disabled', () {
    const settings = CadenceProfileSettings(
      age: 30,
      gender: AthleteGender.other,
    );

    expect(settings.feedbackMode, TrialFeedbackMode.inApp);
    expect(settings.feedbackMode.serializedLabel, 'in_app');
    expect(settings.externalQuestionnaireConfig.provider,
        ExternalQuestionnaireProvider.none,);
    expect(settings.interviewAudioEnabled, false);
  });

  test('manual target BPM override is preserved', () {
    const settings = CadenceProfileSettings(
      age: 30,
      gender: AthleteGender.other,
      manualTargetHeartRateBpm: 148,
    );

    expect(settings.manualTargetHeartRateBpm, 148);
    expect(settings.hasManualTargetHeartRateOverride, true);
  });

  test('copyWith preserves unchanged fields and manualTempoStepBpm', () {
    const settings = CadenceProfileSettings(
      participantId: 'participant-001',
      age: 30,
      gender: AthleteGender.other,
      measuredMaxHeartRate: 190,
      weeklyRunningKm: 24.5,
      runningExperienceCategory: 'regular',
      manualTargetHeartRateBpm: 145,
      manualTempoStepBpm: 4,
      recordingFileLocation: CadenceRecordingFileLocation.temporaryDirectory,
    );

    final next = settings.copyWith(age: 31);

    expect(next.participantId, 'participant-001');
    expect(next.age, 31);
    expect(next.gender, AthleteGender.other);
    expect(next.measuredMaxHeartRate, 190);
    expect(next.weeklyRunningKm, 24.5);
    expect(next.runningExperienceCategory, 'regular');
    expect(next.manualTargetHeartRateBpm, 145);
    expect(next.manualTempoStepBpm, 4);
    expect(next.recordingFileLocation,
        CadenceRecordingFileLocation.temporaryDirectory,);
  });

  test('copyWith updates participant fields', () {
    const settings = CadenceProfileSettings(
      participantId: 'participant-001',
      age: 30,
      gender: AthleteGender.other,
    );

    final next = settings.copyWith(
      participantId: 'participant-002',
      age: 31,
      gender: AthleteGender.female,
      measuredMaxHeartRate: 192,
      weeklyRunningKm: 18.0,
      runningExperienceCategory: 'experienced',
      manualTargetHeartRateBpm: 151,
    );

    expect(next.participantId, 'participant-002');
    expect(next.age, 31);
    expect(next.gender, AthleteGender.female);
    expect(next.measuredMaxHeartRate, 192);
    expect(next.weeklyRunningKm, 18.0);
    expect(next.runningExperienceCategory, 'experienced');
    expect(next.manualTargetHeartRateBpm, 151);
  });

  test('settings validation rejects empty participant ID', () {
    expect(CadenceProfileSettings.validateParticipantId('   '), isNotNull);
    expect(CadenceProfileSettings.validateParticipantId('P-001'), isNull);
  });

  test('settings validation constrains manualTempoStepBpm to 1 to 10', () {
    expect(CadenceProfileSettings.validateManualTempoStepBpm('0'), isNotNull);
    expect(CadenceProfileSettings.validateManualTempoStepBpm('11'), isNotNull);
    expect(CadenceProfileSettings.validateManualTempoStepBpm('5'), isNull);
  });
}
