import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_profile_settings.dart';
import 'package:open_wearable/apps/cadence_control/model/run_session_config.dart';
import 'package:open_wearable/apps/cadence_control/model/run_session_controller.dart';
import 'package:open_wearable/apps/cadence_control/model/session_cue_service.dart';
import 'package:open_wearable/apps/cadence_control/widgets/run_session_card.dart';

class _FakeAudioController {
  int playCalls = 0;
  int pauseCalls = 0;
  bool pauseCompleted = true;
  Completer<void>? nextPause;

  Future<void> play() async {
    playCalls++;
  }

  Future<void> pause() {
    pauseCalls++;
    final completer = nextPause;
    if (completer == null) {
      pauseCompleted = true;
      return Future<void>.value();
    }

    nextPause = null;
    pauseCompleted = false;
    return completer.future.whenComplete(() {
      pauseCompleted = true;
    });
  }
}

class _RecordingCueService extends FakeSessionCueService {
  _RecordingCueService(this.audio);

  final _FakeAudioController audio;
  bool? pauseCompletedWhenCuePlayed;

  @override
  Future<void> playShortCountdownCue() async {
    pauseCompletedWhenCuePlayed = audio.pauseCompleted;
    await super.playShortCountdownCue();
  }
}

void main() {
  testWidgets(
    'no audio target run keeps music paused but still plays phase-end cue',
    (tester) async {
      final controller = RunSessionController(
        config: const RunSessionConfig(
          condition: StudyCondition.noAudio,
          warmupDuration: Duration.zero,
          targetRunDuration: Duration(seconds: 6),
          minimumCooldownGuidanceDuration: Duration(seconds: 1),
          musicDuringWarmup: false,
          musicDuringTarget: false,
          musicDuringCooldown: false,
        ),
      );
      final audio = _FakeAudioController();
      final cueService = _RecordingCueService(audio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RunSessionCard(
              controller: controller,
              cueService: cueService,
              audioController: audio,
              profileSettings: const CadenceProfileSettings.defaults(),
            ),
          ),
        ),
      );

      controller.startSession();
      controller.tickOneSecond(); // warmup 0s -> targetRun with 6s remaining.
      final pause = Completer<void>();
      audio.nextPause = pause;
      controller.tickOneSecond(); // targetRun reaches 5s remaining; cue is due.
      await tester.pump();

      expect(audio.pauseCalls, greaterThanOrEqualTo(1));
      expect(cueService.shortPlayed, 0);
      expect(audio.playCalls, 0);

      pause.complete();
      await tester.pump();

      expect(cueService.shortPlayed, 1);
      expect(cueService.pauseCompletedWhenCuePlayed, isTrue);
      expect(audio.playCalls, 0);

      controller.dispose();
    },
  );
}
