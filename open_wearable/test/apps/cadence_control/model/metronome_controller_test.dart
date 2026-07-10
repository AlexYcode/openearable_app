import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_audio_settings.dart';
import 'package:open_wearable/apps/cadence_control/model/metronome_controller.dart';

class FakeMetronomeBackend implements MetronomeBackend {
  final _tickController = StreamController<int>.broadcast();
  final List<String> calls = <String>[];

  @override
  bool isInitialized = false;
  bool playing = false;
  int bpm = 0;
  int volume = 0;
  int timeSignature = 0;
  String? mainPath;
  String? accentPath;

  @override
  Stream<int> get tickStream => _tickController.stream;

  @override
  Future<void> init({
    required String mainPath,
    required String accentedPath,
    required int bpm,
    required int volume,
    required bool enableTickCallback,
    required int timeSignature,
    required int sampleRate,
  }) async {
    calls.add('init:$mainPath:$accentedPath:$bpm:$volume:$timeSignature');
    isInitialized = true;
    this.mainPath = mainPath;
    accentPath = accentedPath;
    this.bpm = bpm;
    this.volume = volume;
    this.timeSignature = timeSignature;
  }

  @override
  Future<void> play() async {
    calls.add('play');
    playing = true;
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    playing = false;
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
    playing = false;
  }

  @override
  Future<void> setBPM(int bpm) async {
    calls.add('setBPM:$bpm');
    this.bpm = bpm;
  }

  @override
  Future<void> setVolume(int volume) async {
    calls.add('setVolume:$volume');
    this.volume = volume;
  }

  @override
  Future<void> setTimeSignature(int timeSignature) async {
    calls.add('setTimeSignature:$timeSignature');
    this.timeSignature = timeSignature;
  }

  @override
  Future<void> setAudioFile({
    required String mainPath,
    required String accentedPath,
  }) async {
    calls.add('setAudioFile:$mainPath:$accentedPath');
    this.mainPath = mainPath;
    accentPath = accentedPath;
  }

  @override
  Future<void> destroy() async {
    calls.add('destroy');
    await _tickController.close();
  }

  void emitTick(int tick) {
    _tickController.add(tick);
  }
}

void main() {
  MetronomeController createController(FakeMetronomeBackend backend) {
    return MetronomeController(
      backend: backend,
      config: MetronomeControllerConfig(
        bpm: 120,
        volumePercent: 50,
        timeSignature: 4,
        mainAsset: MetronomeSoundCatalog.byIdOrDefault(
          MetronomeSoundCatalog.defaultMainAssetId,
          accent: false,
        ),
        accentAsset: MetronomeSoundCatalog.byIdOrDefault(
          MetronomeSoundCatalog.defaultAccentAssetId,
          accent: true,
        ),
      ),
    );
  }

  test('initializes backend with selected files, bpm, volume, and signature',
      () async {
    final backend = FakeMetronomeBackend();
    final controller = createController(backend);

    await controller.initialize();

    expect(backend.isInitialized, isTrue);
    expect(backend.bpm, 120);
    expect(backend.volume, 50);
    expect(backend.timeSignature, 4);
    expect(backend.mainPath, contains('click_main.wav'));
    expect(backend.accentPath, contains('click_accent.wav'));

    await controller.dispose();
  });

  test('play pause and stop forward to backend', () async {
    final backend = FakeMetronomeBackend();
    final controller = createController(backend);

    await controller.play();
    expect(controller.isPlaying, isTrue);
    await controller.pause();
    expect(controller.isPlaying, isFalse);
    await controller.stop();
    expect(controller.isPlaying, isFalse);
    expect(
      backend.calls,
      containsAllInOrder(<String>['play', 'pause', 'stop']),
    );

    await controller.dispose();
  });

  test('updates bpm volume signature and sound files while initialized',
      () async {
    final backend = FakeMetronomeBackend();
    final controller = createController(backend);
    await controller.initialize();

    await controller.updateBpm(150);
    await controller.updateVolumePercent(70);
    await controller.updateTimeSignature(3);
    await controller.updateSoundAssets(
      mainAsset: MetronomeSoundCatalog.byIdOrDefault(
        MetronomeSoundCatalog.defaultAccentAssetId,
        accent: false,
      ),
      accentAsset: MetronomeSoundCatalog.byIdOrDefault(
        MetronomeSoundCatalog.defaultMainAssetId,
        accent: true,
      ),
    );

    expect(backend.bpm, 150);
    expect(backend.volume, 70);
    expect(backend.timeSignature, 3);
    expect(backend.calls, contains('setBPM:150'));
    expect(backend.calls, contains('setVolume:70'));
    expect(backend.calls, contains('setTimeSignature:3'));
    expect(backend.calls.any((call) => call.startsWith('setAudioFile:')), true);

    await controller.dispose();
  });

  test('tick stream marks accents from time signature', () async {
    final backend = FakeMetronomeBackend();
    final controller = createController(backend);
    await controller.initialize();
    final events = <MetronomeTickEvent>[];
    final sub = controller.tickStream.listen(events.add);

    backend.emitTick(1);
    backend.emitTick(2);
    backend.emitTick(5);
    await Future<void>.delayed(Duration.zero);

    expect(events.map((e) => e.isAccent), <bool>[true, false, true]);

    await sub.cancel();
    await controller.dispose();
  });
}
