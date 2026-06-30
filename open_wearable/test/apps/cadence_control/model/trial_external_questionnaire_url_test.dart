import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_profile_settings.dart';
import 'package:open_wearable/apps/cadence_control/model/run_session_config.dart';
import 'package:open_wearable/apps/cadence_control/model/run_session_controller.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_external_questionnaire_config.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_external_questionnaire_status.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_feedback_mode.dart';

void main() {
  test('SoSciSurvey URL uses safe encoded session parameters', () {
    const config = TrialExternalQuestionnaireConfig(
      provider: ExternalQuestionnaireProvider.sosciSurvey,
      baseUrl: 'https://survey.example.test/start',
      questionnaireId: 'Cycle 7/A',
      languageCode: 'de AT',
      includeParticipantId: true,
      includeSessionId: true,
      includeCondition: true,
      includeSessionSequence: true,
      customQueryParameters: <String, String>{
        'u_safe_label': 'group A & B',
        'u_age': '31',
        'gender': 'other',
        'u_route_note': 'forest',
        'u_device_id': 'secret',
      },
    );

    final uri = config.buildGeneratedUri(
      sessionId: 'S 1/alpha',
      participantId: 'P 007',
      condition: 'adaptive continuous',
      sessionSequence: 3,
    );

    expect(uri, isNotNull);
    expect(uri!.queryParameters, <String, String>{
      'r': 'S 1/alpha',
      'q': 'Cycle 7/A',
      'l': 'de AT',
      'u_pid': 'P 007',
      'u_sid': 'S 1/alpha',
      'u_condition': 'adaptive continuous',
      'u_session_seq': '3',
      'u_safe_label': 'group A & B',
    });
    expect(uri.toString(), contains('S+1%2Falpha'));
    expect(uri.toString(), contains('group+A+%26+B'));
  });

  test('q and l are optional', () {
    const config = TrialExternalQuestionnaireConfig(
      provider: ExternalQuestionnaireProvider.sosciSurvey,
      baseUrl: 'https://survey.example.test/start',
    );

    final uri = config.buildGeneratedUri(sessionId: 'S1');

    expect(uri!.queryParameters, <String, String>{'r': 'S1'});
  });

  test('status transitions and skipped status serialize', () {
    final ready = TrialExternalQuestionnaireStatus(
      provider: ExternalQuestionnaireProvider.sosciSurvey,
      generatedUrl: 'https://survey.example.test/?r=S1',
      status: ExternalQuestionnaireStatusValue.ready,
    );
    final opened = ready.copyWith(
      openedAtUtc: DateTime.utc(2026, 6, 29, 12),
      status: ExternalQuestionnaireStatusValue.opened,
    );
    final completed = opened.copyWith(
      markedCompletedAtUtc: DateTime.utc(2026, 6, 29, 12, 5),
      status: ExternalQuestionnaireStatusValue.manuallyMarkedCompleted,
    );
    final skipped = ready.copyWith(
      status: ExternalQuestionnaireStatusValue.skipped,
    );

    expect(opened.status, ExternalQuestionnaireStatusValue.opened);
    expect(
      completed.status,
      ExternalQuestionnaireStatusValue.manuallyMarkedCompleted,
    );
    expect(
      TrialExternalQuestionnaireStatus.fromJson(skipped.toJson()).status,
      ExternalQuestionnaireStatusValue.skipped,
    );
  });

  test('disabled feedback does not block session completion', () {
    const settings = CadenceProfileSettings.defaults();
    final controller = RunSessionController(
      config: const RunSessionConfig(
        condition: StudyCondition.fixedAudio,
        warmupDuration: Duration.zero,
        targetRunDuration: Duration.zero,
        minimumCooldownGuidanceDuration: Duration.zero,
      ),
    );

    final disabled = settings.copyWith(feedbackMode: TrialFeedbackMode.disabled);
    controller.startSession();
    controller.tickOneSecond();
    controller.tickOneSecond();
    controller.completeCooldown();
    controller.completeSession();

    expect(disabled.feedbackMode, TrialFeedbackMode.disabled);
    expect(controller.currentPhase, RunSessionPhase.completed);
    controller.dispose();
  });
}
