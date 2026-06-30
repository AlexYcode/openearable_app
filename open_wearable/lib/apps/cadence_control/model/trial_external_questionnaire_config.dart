import 'trial_external_questionnaire_status.dart';

class TrialExternalQuestionnaireConfig {
  static const Object _unset = Object();

  final ExternalQuestionnaireProvider provider;
  final String? baseUrl;
  final String? questionnaireId;
  final String? languageCode;
  final bool useAccessCode;
  final String? accessCode;
  final bool includeParticipantId;
  final bool includeSessionId;
  final bool includeCondition;
  final bool includeSessionSequence;
  final Map<String, String>? customQueryParameters;

  const TrialExternalQuestionnaireConfig({
    this.provider = ExternalQuestionnaireProvider.none,
    this.baseUrl,
    this.questionnaireId,
    this.languageCode,
    this.useAccessCode = false,
    this.accessCode,
    this.includeParticipantId = false,
    this.includeSessionId = false,
    this.includeCondition = false,
    this.includeSessionSequence = false,
    this.customQueryParameters,
  });

  TrialExternalQuestionnaireConfig copyWith({
    Object? provider = _unset,
    Object? baseUrl = _unset,
    Object? questionnaireId = _unset,
    Object? languageCode = _unset,
    Object? useAccessCode = _unset,
    Object? accessCode = _unset,
    Object? includeParticipantId = _unset,
    Object? includeSessionId = _unset,
    Object? includeCondition = _unset,
    Object? includeSessionSequence = _unset,
    Object? customQueryParameters = _unset,
  }) {
    return TrialExternalQuestionnaireConfig(
      provider: provider == _unset
          ? this.provider
          : provider as ExternalQuestionnaireProvider,
      baseUrl: baseUrl == _unset ? this.baseUrl : baseUrl as String?,
      questionnaireId: questionnaireId == _unset
          ? this.questionnaireId
          : questionnaireId as String?,
      languageCode: languageCode == _unset
          ? this.languageCode
          : languageCode as String?,
      useAccessCode:
          useAccessCode == _unset ? this.useAccessCode : useAccessCode as bool,
      accessCode:
          accessCode == _unset ? this.accessCode : accessCode as String?,
      includeParticipantId: includeParticipantId == _unset
          ? this.includeParticipantId
          : includeParticipantId as bool,
      includeSessionId: includeSessionId == _unset
          ? this.includeSessionId
          : includeSessionId as bool,
      includeCondition: includeCondition == _unset
          ? this.includeCondition
          : includeCondition as bool,
      includeSessionSequence: includeSessionSequence == _unset
          ? this.includeSessionSequence
          : includeSessionSequence as bool,
      customQueryParameters: customQueryParameters == _unset
          ? this.customQueryParameters
          : customQueryParameters as Map<String, String>?,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'provider': provider.serializedLabel,
      'base_url': baseUrl,
      'questionnaire_id': questionnaireId,
      'language_code': languageCode,
      'use_access_code': useAccessCode,
      'access_code': accessCode,
      'include_participant_id': includeParticipantId,
      'include_session_id': includeSessionId,
      'include_condition': includeCondition,
      'include_session_sequence': includeSessionSequence,
      'custom_query_parameters': customQueryParameters,
    };
  }

  Map<String, dynamic> toSafeJson() {
    final Map<String, String>? safeCustomQueryParameters =
        customQueryParameters == null
            ? null
            : Map<String, String>.fromEntries(
                customQueryParameters!.entries.where(
                  (entry) => _isSafeCustomParameter(entry.key),
                ),
              );
    return <String, dynamic>{
      'provider': provider.serializedLabel,
      'base_url': _baseUrlWithoutQuery(baseUrl),
      'questionnaire_id': questionnaireId,
      'language_code': languageCode,
      'use_access_code': useAccessCode,
      'include_participant_id': includeParticipantId,
      'include_session_id': includeSessionId,
      'include_condition': includeCondition,
      'include_session_sequence': includeSessionSequence,
      'custom_query_parameters': safeCustomQueryParameters,
    };
  }

  factory TrialExternalQuestionnaireConfig.fromJson(Map<String, dynamic> json) {
    return TrialExternalQuestionnaireConfig(
      provider: ExternalQuestionnaireProviderSerialization.fromSerializedLabel(
            json['provider'],
          ) ??
          ExternalQuestionnaireProvider.none,
      baseUrl: json['base_url'] as String?,
      questionnaireId: json['questionnaire_id'] as String?,
      languageCode: json['language_code'] as String?,
      useAccessCode: json['use_access_code'] as bool? ?? false,
      accessCode: json['access_code'] as String?,
      includeParticipantId: json['include_participant_id'] as bool? ?? false,
      includeSessionId: json['include_session_id'] as bool? ?? false,
      includeCondition: json['include_condition'] as bool? ?? false,
      includeSessionSequence:
          json['include_session_sequence'] as bool? ?? false,
      customQueryParameters: _toStringMap(json['custom_query_parameters']),
    );
  }

  /// SoSciSurvey uses `r` as the session reference and `u_*` for custom app or
  /// session variables.
  ///
  /// If custom URL variables are used, the questionnaire should place the
  /// "Device and Transmitted Variables" item on the first page.
  Uri? buildGeneratedUri({
    required String sessionId,
    String? participantId,
    String? condition,
    int? sessionSequence,
  }) {
    final String? rawBaseUrl = baseUrl?.trim();
    if (provider == ExternalQuestionnaireProvider.none ||
        rawBaseUrl == null ||
        rawBaseUrl.isEmpty) {
      return null;
    }

    final Uri baseUri = Uri.parse(rawBaseUrl);
    final String? trimmedQuestionnaireId = questionnaireId?.trim();
    final Map<String, String> queryParameters = <String, String>{
      'r': sessionId,
    };

    if (trimmedQuestionnaireId != null && trimmedQuestionnaireId.isNotEmpty) {
      queryParameters['q'] = trimmedQuestionnaireId;
    }

    if (languageCode != null && languageCode!.trim().isNotEmpty) {
      queryParameters['l'] = languageCode!.trim();
    }

    if (includeParticipantId && participantId != null && participantId.isNotEmpty) {
      queryParameters['u_pid'] = participantId;
    }
    if (includeSessionId) {
      queryParameters['u_sid'] = sessionId;
    }
    if (includeCondition && condition != null && condition.isNotEmpty) {
      queryParameters['u_condition'] = condition;
    }
    if (includeSessionSequence && sessionSequence != null) {
      queryParameters['u_session_seq'] = sessionSequence.toString();
    }

    for (final MapEntry<String, String> entry
        in customQueryParameters?.entries ?? const Iterable.empty()) {
      if (_isSafeCustomParameter(entry.key)) {
        queryParameters.putIfAbsent(entry.key, () => entry.value);
      }
    }

    return baseUri.replace(
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
  }

  Map<String, String> buildSafeQueryParameters({
    required String sessionId,
    String? participantId,
    String? condition,
    int? sessionSequence,
  }) {
    final Uri? uri = buildGeneratedUri(
      sessionId: sessionId,
      participantId: participantId,
      condition: condition,
      sessionSequence: sessionSequence,
    );
    final Map<String, String> safeParameters =
        Map<String, String>.from(uri?.queryParameters ?? <String, String>{});
    return safeParameters;
  }

  static bool _isSafeCustomParameter(String key) {
    final String normalized = key.trim().toLowerCase();
    if (!normalized.startsWith('u_')) {
      return false;
    }
    const List<String> sensitiveFragments = <String>[
      'age',
      'gender',
      'hrmax',
      'hr_max',
      'weekly',
      'route',
      'note',
      'text',
      'device',
      'heart_rate',
    ];
    return !sensitiveFragments.any(normalized.contains);
  }

  static String? _baseUrlWithoutQuery(String? value) {
    final Uri? uri = Uri.tryParse(value?.trim() ?? '');
    if (uri == null || value == null || value.trim().isEmpty) {
      return null;
    }
    return uri.replace(query: '', fragment: '').toString();
  }

  static Map<String, String>? _toStringMap(Object? value) {
    if (value is Map) {
      return value.map((dynamic key, dynamic mapValue) {
        return MapEntry(key.toString(), mapValue.toString());
      });
    }
    return null;
  }
}
