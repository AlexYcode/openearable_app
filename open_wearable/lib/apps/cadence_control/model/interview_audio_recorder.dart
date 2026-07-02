import 'dart:io';

import 'trial_interview_audio_metadata.dart';

abstract class InterviewAudioRecorder {
  Stream<TrialInterviewAudioMetadata> get stateStream;
  TrialInterviewAudioMetadata get state;

  Future<bool> hasPermission();
  Future<TrialInterviewAudioMetadata> start({
    required String sessionId,
    required Directory sessionDirectory,
    String requestedFormat = 'mp3',
  });

  Future<TrialInterviewAudioMetadata> stop();
  Future<TrialInterviewAudioMetadata> cancel();
  Future<void> dispose();
}
