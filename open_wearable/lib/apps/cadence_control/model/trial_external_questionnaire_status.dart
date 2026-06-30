enum ExternalQuestionnaireProvider {
  none,
  sosciSurvey,
  customUrl,
}

extension ExternalQuestionnaireProviderSerialization
    on ExternalQuestionnaireProvider {
  String get serializedLabel => switch (this) {
        ExternalQuestionnaireProvider.none => 'none',
        ExternalQuestionnaireProvider.sosciSurvey => 'sosci_survey',
        ExternalQuestionnaireProvider.customUrl => 'custom_url',
      };

  static ExternalQuestionnaireProvider? fromSerializedLabel(Object? value) {
    final String normalized = value?.toString().trim().toLowerCase() ?? '';
    return switch (normalized) {
      'none' => ExternalQuestionnaireProvider.none,
      'sosci_survey' => ExternalQuestionnaireProvider.sosciSurvey,
      'custom_url' => ExternalQuestionnaireProvider.customUrl,
      _ => null,
    };
  }
}

enum ExternalQuestionnaireStatusValue {
  notConfigured,
  ready,
  opened,
  returned,
  manuallyMarkedCompleted,
  skipped,
  error,
}

extension ExternalQuestionnaireStatusValueSerialization
    on ExternalQuestionnaireStatusValue {
  String get serializedLabel => switch (this) {
        ExternalQuestionnaireStatusValue.notConfigured => 'not_configured',
        ExternalQuestionnaireStatusValue.ready => 'ready',
        ExternalQuestionnaireStatusValue.opened => 'opened',
        ExternalQuestionnaireStatusValue.returned => 'returned',
        ExternalQuestionnaireStatusValue.manuallyMarkedCompleted =>
          'manually_marked_completed',
        ExternalQuestionnaireStatusValue.skipped => 'skipped',
        ExternalQuestionnaireStatusValue.error => 'error',
      };

  static ExternalQuestionnaireStatusValue? fromSerializedLabel(Object? value) {
    final String normalized = value?.toString().trim().toLowerCase() ?? '';
    return switch (normalized) {
      'not_configured' => ExternalQuestionnaireStatusValue.notConfigured,
      'ready' => ExternalQuestionnaireStatusValue.ready,
      'opened' => ExternalQuestionnaireStatusValue.opened,
      'returned' => ExternalQuestionnaireStatusValue.returned,
      'manually_marked_completed' =>
        ExternalQuestionnaireStatusValue.manuallyMarkedCompleted,
      'skipped' => ExternalQuestionnaireStatusValue.skipped,
      'error' => ExternalQuestionnaireStatusValue.error,
      _ => null,
    };
  }
}

class TrialExternalQuestionnaireStatus {
  static const Object _unset = Object();

  final ExternalQuestionnaireProvider provider;
  final String? generatedUrl;
  final DateTime? openedAtUtc;
  final DateTime? returnedAtUtc;
  final DateTime? markedCompletedAtUtc;
  final String? externalReference;
  final String? externalInterviewToken;
  final ExternalQuestionnaireStatusValue status;
  final String? error;

  TrialExternalQuestionnaireStatus({
    this.provider = ExternalQuestionnaireProvider.none,
    this.generatedUrl,
    this.openedAtUtc,
    this.returnedAtUtc,
    this.markedCompletedAtUtc,
    this.externalReference,
    this.externalInterviewToken,
    Object? status = _unset,
    this.error,
  }) : status = _resolveStatus(
          status,
          provider,
          generatedUrl,
          openedAtUtc,
          returnedAtUtc,
          markedCompletedAtUtc,
          error,
        );

  TrialExternalQuestionnaireStatus copyWith({
    Object? provider = _unset,
    Object? generatedUrl = _unset,
    Object? openedAtUtc = _unset,
    Object? returnedAtUtc = _unset,
    Object? markedCompletedAtUtc = _unset,
    Object? externalReference = _unset,
    Object? externalInterviewToken = _unset,
    Object? status = _unset,
    Object? error = _unset,
  }) {
    return TrialExternalQuestionnaireStatus(
      provider: provider == _unset
          ? this.provider
          : provider as ExternalQuestionnaireProvider,
      generatedUrl: generatedUrl == _unset
          ? this.generatedUrl
          : generatedUrl as String?,
      openedAtUtc:
          openedAtUtc == _unset ? this.openedAtUtc : openedAtUtc as DateTime?,
      returnedAtUtc: returnedAtUtc == _unset
          ? this.returnedAtUtc
          : returnedAtUtc as DateTime?,
      markedCompletedAtUtc: markedCompletedAtUtc == _unset
          ? this.markedCompletedAtUtc
          : markedCompletedAtUtc as DateTime?,
      externalReference: externalReference == _unset
          ? this.externalReference
          : externalReference as String?,
      externalInterviewToken: externalInterviewToken == _unset
          ? this.externalInterviewToken
          : externalInterviewToken as String?,
      status: status == _unset
          ? this.status
          : status as ExternalQuestionnaireStatusValue,
      error: error == _unset ? this.error : error as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'provider': provider.serializedLabel,
      'generated_url': generatedUrl,
      'opened_at_utc': openedAtUtc?.toUtc().toIso8601String(),
      'returned_at_utc': returnedAtUtc?.toUtc().toIso8601String(),
      'marked_completed_at_utc':
          markedCompletedAtUtc?.toUtc().toIso8601String(),
      'external_reference': externalReference,
      'external_interview_token': externalInterviewToken,
      'status': status.serializedLabel,
      'error': error,
    };
  }

  factory TrialExternalQuestionnaireStatus.fromJson(Map<String, dynamic> json) {
    return TrialExternalQuestionnaireStatus(
      provider: ExternalQuestionnaireProviderSerialization.fromSerializedLabel(
            json['provider'],
          ) ??
          ExternalQuestionnaireProvider.none,
      generatedUrl: json['generated_url'] as String?,
      openedAtUtc: _toDateTime(json['opened_at_utc']),
      returnedAtUtc: _toDateTime(json['returned_at_utc']),
      markedCompletedAtUtc: _toDateTime(json['marked_completed_at_utc']),
      externalReference: json['external_reference'] as String?,
      externalInterviewToken: json['external_interview_token'] as String?,
      status: ExternalQuestionnaireStatusValueSerialization
              .fromSerializedLabel(json['status']) ??
          ExternalQuestionnaireStatusValue.notConfigured,
      error: json['error'] as String?,
    );
  }

  static ExternalQuestionnaireStatusValue _resolveStatus(
    Object? status,
    ExternalQuestionnaireProvider provider,
    String? generatedUrl,
    DateTime? openedAtUtc,
    DateTime? returnedAtUtc,
    DateTime? markedCompletedAtUtc,
    String? error,
  ) {
    final ExternalQuestionnaireStatusValue? provided =
        status is ExternalQuestionnaireStatusValue
            ? status
            : ExternalQuestionnaireStatusValueSerialization
                .fromSerializedLabel(status);
    if (provided != null) {
      if (error != null && provided != ExternalQuestionnaireStatusValue.error) {
        return ExternalQuestionnaireStatusValue.error;
      }
      return provided;
    }

    if (error != null) {
      return ExternalQuestionnaireStatusValue.error;
    }
    if (provider == ExternalQuestionnaireProvider.none) {
      return ExternalQuestionnaireStatusValue.notConfigured;
    }
    if (openedAtUtc != null) {
      return ExternalQuestionnaireStatusValue.opened;
    }
    if (returnedAtUtc != null) {
      return ExternalQuestionnaireStatusValue.returned;
    }
    if (markedCompletedAtUtc != null) {
      return ExternalQuestionnaireStatusValue.manuallyMarkedCompleted;
    }
    if (generatedUrl == null || generatedUrl.isEmpty) {
      return ExternalQuestionnaireStatusValue.ready;
    }
    return ExternalQuestionnaireStatusValue.ready;
  }

  static DateTime? _toDateTime(Object? value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.parse(value).toUtc();
    }
    return null;
  }
}
