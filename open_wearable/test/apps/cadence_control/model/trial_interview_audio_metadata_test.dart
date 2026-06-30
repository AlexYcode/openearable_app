import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_interview_audio_metadata.dart';

void main() {
  test('interview audio metadata accepts requested mp3 and actual m4a', () {
    final metadata = TrialInterviewAudioMetadata(
      enabled: true,
      consentConfirmed: true,
      recordingStartedAtUtc: DateTime.utc(2026, 6, 1, 12, 30),
      recordingStoppedAtUtc: DateTime.utc(2026, 6, 1, 12, 31),
      durationMs: 60000,
      requestedFormat: 'mp3',
      actualFormat: 'm4a',
      relativePath: 'interview/interview_001.m4a',
      fileName: 'interview_001.m4a',
      mimeType: 'audio/mp4',
      sampleRateHz: 48000,
      bitRate: 128000,
      recorderBackend: 'flutter_sound',
      status: TrialInterviewAudioStatus.saved,
    );

    expect(metadata.requestedFormat, 'mp3');
    expect(metadata.actualFormat, 'm4a');
    expect(metadata.status, TrialInterviewAudioStatus.saved);
    expect(metadata.error, isNull);
  });

  test('fake mp3 extension is flagged when the actual format is not mp3', () {
    final metadata = TrialInterviewAudioMetadata(
      enabled: true,
      consentConfirmed: true,
      requestedFormat: 'mp3',
      actualFormat: 'm4a',
      fileName: 'interview_001.mp3',
      status: TrialInterviewAudioStatus.saved,
    );

    expect(metadata.status, TrialInterviewAudioStatus.error);
    expect(metadata.error, isNotNull);
  });

  test('JSON roundtrip for interview audio metadata', () {
    final metadata = TrialInterviewAudioMetadata(
      enabled: true,
      consentConfirmed: true,
      recordingStartedAtUtc: DateTime.utc(2026, 6, 1, 12, 30),
      recordingStoppedAtUtc: DateTime.utc(2026, 6, 1, 12, 31),
      durationMs: 60000,
      requestedFormat: 'm4a',
      actualFormat: 'm4a',
      relativePath: 'interview/interview_002.m4a',
      fileName: 'interview_002.m4a',
      mimeType: 'audio/mp4',
      sampleRateHz: 48000,
      bitRate: 128000,
      recorderBackend: 'flutter_sound',
      status: TrialInterviewAudioStatus.saved,
      notes: 'consented',
    );

    expect(
      TrialInterviewAudioMetadata.fromJson(metadata.toJson()).fileName,
      metadata.fileName,
    );
  });
}
