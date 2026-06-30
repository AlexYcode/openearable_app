import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_external_questionnaire_config.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_external_questionnaire_status.dart';

void main() {
  test('SoSciSurvey config builds safe map and generated URL', () {
    final config = TrialExternalQuestionnaireConfig(
      provider: ExternalQuestionnaireProvider.sosciSurvey,
      baseUrl: 'https://survey.example.test',
      questionnaireId: 'cycle7',
      languageCode: 'de',
      useAccessCode: true,
      accessCode: 'ACCESS-123',
      includeParticipantId: true,
      includeSessionId: true,
      includeCondition: true,
      includeSessionSequence: true,
      customQueryParameters: <String, String>{'u_study_arm': 'A'},
    );

    final safeJson = config.toSafeJson();
    expect(safeJson.containsKey('access_code'), isFalse);
    expect(safeJson['provider'], 'sosci_survey');
    expect(
      safeJson['custom_query_parameters'],
      <String, String>{'u_study_arm': 'A'},
    );

    final uri = config.buildGeneratedUri(
      sessionId: 'S1',
      participantId: 'P0007',
      condition: 'adaptiveContinuous',
      sessionSequence: 3,
    );

    expect(uri, isNotNull);
    expect(uri!.queryParameters['r'], 'S1');
    expect(uri.queryParameters['q'], 'cycle7');
    expect(uri.queryParameters['l'], 'de');
    expect(uri.queryParameters['u_pid'], 'P0007');
    expect(uri.queryParameters['u_sid'], 'S1');
    expect(uri.queryParameters['u_condition'], 'adaptiveContinuous');
    expect(uri.queryParameters['u_session_seq'], '3');
    expect(uri.queryParameters['u_study_arm'], 'A');
    expect(uri.queryParameters.containsKey('access_code'), isFalse);
    expect(uri.toString().contains('age'), isFalse);
    expect(uri.toString().contains('gender'), isFalse);
    expect(uri.toString().contains('hrmax'), isFalse);
    expect(uri.toString().contains('weekly'), isFalse);
    expect(uri.toString().contains('route'), isFalse);
    expect(uri.toString().contains('free_text'), isFalse);
  });

  test('JSON roundtrip for questionnaire config and status', () {
    final config = TrialExternalQuestionnaireConfig(
      provider: ExternalQuestionnaireProvider.customUrl,
      baseUrl: 'https://example.test/form',
      questionnaireId: 'abc',
      languageCode: 'en',
      customQueryParameters: <String, String>{'u_device': 'watch'},
    );
    final status = TrialExternalQuestionnaireStatus(
      provider: ExternalQuestionnaireProvider.customUrl,
      generatedUrl: 'https://example.test/form/abc?r=S1',
      openedAtUtc: DateTime.utc(2026, 6, 1, 12),
      returnedAtUtc: DateTime.utc(2026, 6, 1, 12, 5),
      markedCompletedAtUtc: DateTime.utc(2026, 6, 1, 12, 6),
      externalReference: 'ref-1',
      externalInterviewToken: 'token-1',
      status: ExternalQuestionnaireStatusValue.returned,
    );

    expect(
      TrialExternalQuestionnaireConfig.fromJson(config.toJson()).baseUrl,
      config.baseUrl,
    );
    expect(
      TrialExternalQuestionnaireStatus.fromJson(status.toJson()).status,
      status.status,
    );
  });
}
