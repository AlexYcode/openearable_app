import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_audio_settings.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_profile_settings.dart';
import 'package:open_wearable/apps/cadence_control/model/run_session_config.dart';
import 'package:open_wearable/apps/cadence_control/model/run_session_controller.dart';
import 'package:open_wearable/apps/cadence_control/model/session_cue_service.dart';
import 'package:open_wearable/apps/cadence_control/widgets/run_session_card.dart';

class FakeSessionAudioController {
  int playCalls = 0;
  int pauseCalls = 0;

  Future<void> play() async {
    playCalls++;
  }

  Future<void> pause() async {
    pauseCalls++;
  }
}

Future<void> _pumpCard(
  WidgetTester tester, {
  required RunSessionController controller,
  required FakeSessionAudioController audio,
  required FakeSessionAudioController metronome,
  required CadenceAudioOutputMode mode,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: RunSessionCard(
          controller: controller,
          cueService: FakeSessionCueService(),
          audioController: audio,
          metronomeController: metronome,
          profileSettings: CadenceProfileSettings.defaults().copyWith(
            audioOutputMode: mode,
            sessionCondition: controller.config.condition,
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('target run starts music and metronome for mixed mode',
      (tester) async {
    final controller = RunSessionController(
      config: const RunSessionConfig(
        condition: StudyCondition.fixedAudio,
        warmupDuration: Duration.zero,
        targetRunDuration: Duration(seconds: 10),
        musicDuringWarmup: false,
        musicDuringTarget: true,
      ),
    );
    final audio = FakeSessionAudioController();
    final metronome = FakeSessionAudioController();

    await _pumpCard(
      tester,
      controller: controller,
      audio: audio,
      metronome: metronome,
      mode: CadenceAudioOutputMode.assetAudioWithMetronome,
    );

    controller.startSession();
    controller.tickOneSecond();
    await tester.pump();

    expect(audio.playCalls, 1);
    expect(metronome.playCalls, 1);

    controller.dispose();
  });

  testWidgets('metronome only pauses music and starts metronome',
      (tester) async {
    final controller = RunSessionController(
      config: const RunSessionConfig(
        condition: StudyCondition.fixedAudio,
        warmupDuration: Duration.zero,
        targetRunDuration: Duration(seconds: 10),
        musicDuringTarget: true,
      ),
    );
    final audio = FakeSessionAudioController();
    final metronome = FakeSessionAudioController();

    await _pumpCard(
      tester,
      controller: controller,
      audio: audio,
      metronome: metronome,
      mode: CadenceAudioOutputMode.metronomeOnly,
    );

    controller.startSession();
    controller.tickOneSecond();
    await tester.pump();

    expect(audio.pauseCalls, greaterThanOrEqualTo(1));
    expect(audio.playCalls, 0);
    expect(metronome.playCalls, 1);

    controller.dispose();
  });

  testWidgets('noAudio condition suppresses all output', (tester) async {
    final controller = RunSessionController(
      config: const RunSessionConfig(
        condition: StudyCondition.noAudio,
        warmupDuration: Duration.zero,
        targetRunDuration: Duration(seconds: 10),
        musicDuringTarget: true,
      ),
    );
    final audio = FakeSessionAudioController();
    final metronome = FakeSessionAudioController();

    await _pumpCard(
      tester,
      controller: controller,
      audio: audio,
      metronome: metronome,
      mode: CadenceAudioOutputMode.assetAudioWithMetronome,
    );

    controller.startSession();
    controller.tickOneSecond();
    await tester.pump();

    expect(audio.playCalls, 0);
    expect(metronome.playCalls, 0);
    expect(audio.pauseCalls, greaterThanOrEqualTo(1));
    expect(metronome.pauseCalls, greaterThanOrEqualTo(1));

    controller.dispose();
  });
}
