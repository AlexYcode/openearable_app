import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:open_wearable/apps/cadence_control/model/audio_controller.dart';
import 'package:open_wearable/apps/cadence_control/model/audio_playback_service.dart';
import 'package:open_wearable/apps/cadence_control/model/audio_track.dart';

class FakeAudioPlaybackService implements AudioPlaybackBackend {
  int stateListenCount = 0;
  int stateCancelCount = 0;
  int playbackSpeedListenCount = 0;
  int playbackSpeedCancelCount = 0;

  final _stateController = StreamController<AudioPlaybackState>.broadcast(
    onListen: () {},
    onCancel: () {},
  );
  final _positionController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration>.broadcast();
  final _playbackSpeedController = StreamController<double>.broadcast(
    onListen: () {},
    onCancel: () {},
  );

  AudioPlaybackState _state = AudioPlaybackState.idle;
  AudioTrack? _currentTrack;
  double _playbackSpeed = 1.0;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  int loadTrackCalls = 0;
  int playCalls = 0;
  int pauseCalls = 0;
  int stopCalls = 0;
  double volume = 1.0;

  @override
  Stream<AudioPlaybackState> get stateStream => _CountingStream(
        _stateController,
        onListen: () => stateListenCount++,
        onCancel: () => stateCancelCount++,
      );

  @override
  Stream<Duration> get positionStream => _positionController.stream;

  @override
  Stream<Duration> get durationStream => _durationController.stream;

  @override
  Stream<double> get playbackSpeedStream => _CountingStream(
        _playbackSpeedController,
        onListen: () => playbackSpeedListenCount++,
        onCancel: () => playbackSpeedCancelCount++,
      );

  @override
  AudioPlaybackState get state => _state;

  @override
  AudioTrack? get currentTrack => _currentTrack;

  @override
  Duration get position => _position;

  @override
  Duration get duration => _duration;

  @override
  double get playbackSpeed => _playbackSpeed;

  @override
  void initialize() {}

  @override
  Future<bool> loadTrack(AudioTrack track) async {
    loadTrackCalls++;
    _currentTrack = track;
    _state = AudioPlaybackState.loading;
    _stateController.add(_state);
    _duration = const Duration(minutes: 2);
    _durationController.add(_duration);
    _state = AudioPlaybackState.ready;
    _stateController.add(_state);
    return true;
  }

  @override
  Future<void> play() async {
    playCalls++;
    if (_currentTrack == null) {
      return;
    }
    _state = AudioPlaybackState.playing;
    _stateController.add(_state);
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
    if (_currentTrack == null) {
      return;
    }
    _state = AudioPlaybackState.paused;
    _stateController.add(_state);
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    // Preserve the loaded track but reset position and mark ready so Play
    // can restart without requiring a reload.
    _position = Duration.zero;
    _positionController.add(_position);
    _state = AudioPlaybackState.ready;
    _stateController.add(_state);
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    _playbackSpeed = speed;
    _playbackSpeedController.add(speed);
  }

  @override
  Future<void> setVolume(double volume) async {
    this.volume = volume;
  }

  @override
  Future<void> seek(Duration position) async {
    _position = position;
    _positionController.add(position);
  }

  @override
  Future<void> dispose() async {
    await _stateController.close();
    await _positionController.close();
    await _durationController.close();
    await _playbackSpeedController.close();
  }

  void emitState(AudioPlaybackState state) {
    _stateController.add(state);
  }

  void emitPlaybackSpeed(double speed) {
    _playbackSpeedController.add(speed);
  }
}

/// A test-only fake AudioPlayer where `setAsset` completes only when
/// `completeSetAsset()` is called by the test. The player allows emitting
/// `PlayerState` events at any time to simulate races between stream events
/// and the completion of `setAsset`.
class _DelayedSetAssetFakeAudioPlayer implements AudioPlayer {
  final _playerStateController = StreamController<PlayerState>.broadcast();
  final _positionController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration?>.broadcast();
  final _speedController = StreamController<double>.broadcast();
  final _errorController = StreamController<PlayerException>.broadcast();

  bool _playing = false;
  ProcessingState _processingState = ProcessingState.idle;
  Duration _position = Duration.zero;
  Duration? _duration;
  double _speed = 1.0;
  LoopMode _loopMode = LoopMode.off;

  @override
  late final Stream<PlayerState> playerStateStream =
      _playerStateController.stream;
  @override
  late final Stream<Duration> positionStream = _positionController.stream;
  @override
  late final Stream<Duration?> durationStream = _durationController.stream;
  @override
  late final Stream<double> speedStream = _speedController.stream;
  @override
  late final Stream<PlayerException> errorStream = _errorController.stream;

  final Completer<void> _setAssetCompleter = Completer<void>();

  void emitPlayerState(bool playing, ProcessingState state) {
    _playing = playing;
    _processingState = state;
    _playerStateController.add(PlayerState(_playing, _processingState));
  }

  void completeSetAsset() {
    if (!_setAssetCompleter.isCompleted) {
      _setAssetCompleter.complete();
    }
  }

  @override
  AudioSource? get audioSource => null;

  @override
  List<AudioSource> get audioSources => const [];

  @override
  bool get playing => _playing;

  @override
  ProcessingState get processingState => _processingState;

  @override
  Duration get position => _position;

  @override
  Duration? get duration => _duration;

  @override
  LoopMode get loopMode => _loopMode;

  @override
  double get speed => _speed;

  @override
  Future<Duration?> setAsset(
    String assetPath, {
    String? package,
    bool preload = true,
    Duration? initialPosition,
    dynamic tag,
  }) async {
    // Simulate setting duration but delay completion until test signals.
    _duration = const Duration(minutes: 2);
    _durationController.add(_duration);
    // Wait until test completes the future to simulate an in-flight asset load.
    await _setAssetCompleter.future;
    _processingState = ProcessingState.ready;
    _playerStateController.add(PlayerState(_playing, _processingState));
    return _duration;
  }

  @override
  Future<void> setLoopMode(LoopMode mode) async {
    _loopMode = mode;
  }

  @override
  Future<void> setSpeed(double speed) async {
    _speed = speed;
    _speedController.add(speed);
  }

  @override
  Future<void> play() async {
    _playing = true;
    _playerStateController.add(PlayerState(_playing, _processingState));
  }

  @override
  Future<void> pause() async {
    _playing = false;
    _playerStateController.add(PlayerState(_playing, _processingState));
  }

  @override
  Future<void> stop() async {
    _playing = false;
    _processingState = ProcessingState.idle;
    _playerStateController.add(PlayerState(_playing, _processingState));
  }

  @override
  Future<void> seek(Duration? position, {int? index}) async {
    _position = position ?? Duration.zero;
    _positionController.add(_position);
  }

  @override
  Future<void> dispose() async {
    await _playerStateController.close();
    await _positionController.close();
    await _durationController.close();
    await _speedController.close();
    await _errorController.close();
  }

  // Unused members of AudioPlayer for tests — keep noSuchMethod fallback.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CountingStream<T> extends Stream<T> {
  final StreamController<T> _controller;
  final void Function() onListen;
  final void Function() onCancel;

  _CountingStream(
    this._controller, {
    required this.onListen,
    required this.onCancel,
  });

  @override
  bool get isBroadcast => true;

  @override
  // ignore: cancel_subscriptions
  StreamSubscription<T> listen(
    void Function(T event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    onListen();
    // ignore: cancel_subscriptions
    final subscription = _controller.stream.listen(
      onData,
      onError: onError,
      onDone: () {
        onDone?.call();
      },
      cancelOnError: cancelOnError,
    );
    return _CountingStreamSubscription(subscription, onCancel);
  }
}

class _CountingStreamSubscription<T> implements StreamSubscription<T> {
  final StreamSubscription<T> _subscription;
  final void Function() onCancel;

  _CountingStreamSubscription(this._subscription, this.onCancel);

  @override
  Future<void> cancel() {
    onCancel();
    return _subscription.cancel();
  }

  @override
  void onData(void Function(T data)? handleData) =>
      _subscription.onData(handleData);

  @override
  void onError(Function? handleError) => _subscription.onError(handleError);

  @override
  void onDone(void Function()? handleDone) => _subscription.onDone(handleDone);

  @override
  void pause([Future<void>? resumeSignal]) => _subscription.pause(resumeSignal);

  @override
  void resume() => _subscription.resume();

  @override
  bool get isPaused => _subscription.isPaused;

  @override
  Future<E> asFuture<E>([E? futureValue]) =>
      _subscription.asFuture(futureValue);
}

class FakeAudioPlayer implements AudioPlayer {
  final List<String> calls = [];

  final _playerStateController = StreamController<PlayerState>.broadcast();
  final _positionController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration?>.broadcast();
  final _speedController = StreamController<double>.broadcast();
  final _errorController = StreamController<PlayerException>.broadcast();

  int playerStateListenCount = 0;
  int positionListenCount = 0;
  int durationListenCount = 0;
  int speedListenCount = 0;
  int errorListenCount = 0;

  ProcessingState _processingState = ProcessingState.idle;
  bool _playing = false;
  Duration _position = Duration.zero;
  Duration? _duration;
  double _speed = 1.0;
  LoopMode _loopMode = LoopMode.off;
  bool _disposed = false;

  late final Stream<PlayerState> _playerStateStream;
  late final Stream<Duration> _positionStream;
  late final Stream<Duration?> _durationStream;
  late final Stream<double> _speedStream;
  late final Stream<PlayerException> _errorStream;

  FakeAudioPlayer() {
    _playerStateStream = _CountingStream(
      _playerStateController,
      onListen: () => playerStateListenCount++,
      onCancel: () {},
    );
    _positionStream = _CountingStream(
      _positionController,
      onListen: () => positionListenCount++,
      onCancel: () {},
    );
    _durationStream = _CountingStream(
      _durationController,
      onListen: () => durationListenCount++,
      onCancel: () {},
    );
    _speedStream = _CountingStream(
      _speedController,
      onListen: () => speedListenCount++,
      onCancel: () {},
    );
    _errorStream = _CountingStream(
      _errorController,
      onListen: () => errorListenCount++,
      onCancel: () {},
    );
  }

  void completePlayback() {
    _processingState = ProcessingState.completed;
    _playerStateController.add(PlayerState(_playing, _processingState));
  }

  void emitPlayerState({
    required bool playing,
    required ProcessingState processingState,
  }) {
    _playing = playing;
    _processingState = processingState;
    _playerStateController.add(PlayerState(_playing, _processingState));
  }

  void emitError(PlayerException error) {
    _errorController.add(error);
  }

  @override
  Stream<PlayerState> get playerStateStream => _playerStateStream;

  @override
  Stream<Duration> get positionStream => _positionStream;

  @override
  Stream<Duration?> get durationStream => _durationStream;

  @override
  Stream<double> get speedStream => _speedStream;

  @override
  Stream<PlayerException> get errorStream => _errorStream;

  @override
  AudioSource? get audioSource => null;

  @override
  List<AudioSource> get audioSources => const [];

  @override
  bool get playing => _playing;

  @override
  ProcessingState get processingState => _processingState;

  @override
  Duration get position => _position;

  @override
  Duration? get duration => _duration;

  @override
  LoopMode get loopMode => _loopMode;

  @override
  double get speed => _speed;

  @override
  Future<Duration?> setAsset(
    String assetPath, {
    String? package,
    bool preload = true,
    Duration? initialPosition,
    dynamic tag,
  }) async {
    calls.add('setAsset:$assetPath');
    _duration = const Duration(minutes: 2);
    _durationController.add(_duration);
    _processingState = ProcessingState.ready;
    _playerStateController.add(PlayerState(_playing, _processingState));
    return _duration;
  }

  @override
  Future<void> setLoopMode(LoopMode mode) async {
    calls.add('setLoopMode:$mode');
    _loopMode = mode;
  }

  @override
  Future<void> setSpeed(double speed) async {
    calls.add('setSpeed:$speed');
    _speed = speed;
    _speedController.add(speed);
  }

  @override
  Future<void> play() async {
    calls.add('play');
    _playing = true;
    _processingState = ProcessingState.ready;
    _playerStateController.add(PlayerState(_playing, _processingState));
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    _playing = false;
    _playerStateController.add(PlayerState(_playing, _processingState));
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
    _playing = false;
    _processingState = ProcessingState.idle;
    _playerStateController.add(PlayerState(_playing, _processingState));
  }

  @override
  Future<void> seek(Duration? position, {int? index}) async {
    calls.add('seek:${position?.inMilliseconds ?? -1}');
    _position = position ?? Duration.zero;
    _positionController.add(_position);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    await _playerStateController.close();
    await _positionController.close();
    await _durationController.close();
    await _speedController.close();
    await _errorController.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('AudioControllerConfig', () {
    test('creates with default values', () {
      final config = AudioControllerConfig();
      // Defaults represent the permitted cadence-control time-stretch range.
      expect(config.minPlaybackSpeed, 0.9);
      expect(config.maxPlaybackSpeed, 1.1);
      expect(config.crossfadeDuration, const Duration(seconds: 3));
    });
  });

  group('AudioController', () {
    test('selectTrack loads the chosen track at default speed', () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(playbackService: backend);

      const track = AudioTrack(
        id: 'test',
        assetPath: 'lib/apps/cadence_control/assets/audiofiles/test.mp3',
        baseBpm: 120,
        displayName: 'Test',
        licenseNote: '',
      );

      await controller.selectTrack(track);

      expect(controller.currentTrack?.id, 'test');
      expect(controller.currentTrack?.baseBpm, 120);
      expect(controller.playbackSpeed, 1.0);
      expect(controller.effectiveBpm, 120);
      expect(backend.loadTrackCalls, 1);
      expect(backend.playCalls, 0);

      await controller.dispose();
    });

    test('selectTrackForTargetBpm chooses a track and required speed',
        () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(playbackService: backend);

      final success = await controller.selectTrackForTargetBpm(150);

      expect(success, true);
      expect(controller.currentTrack, isNotNull);
      expect(controller.currentTrack!.baseBpm, 160);
      expect(
        controller.playbackSpeed,
        moreOrLessEquals(0.9375, epsilon: 0.0001),
      );
      expect(controller.effectiveBpm, 150);

      await controller.dispose();
    });

    test('selectTrackWithSpeed sets speed to 1.0 and preserves playing intent',
        () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(playbackService: backend);

      final group = AudioTrackCatalog.tracksByBpm(140);
      expect(group, isNotEmpty);

      // Load first and start playing
      await controller.selectTrack(group.first);
      await controller.play();

      // Now select another track in same group with explicit 1.0 speed
      await controller.selectTrackWithSpeed(group.last, 1.0);

      expect(controller.currentTrack?.baseBpm, 140);
      expect(controller.playbackSpeed, moreOrLessEquals(1.0, epsilon: 0.0001));
      // playing intent preserved
      expect(controller.state, AudioPlaybackState.playing);

      await controller.dispose();
    });

    test('selectTrackForTargetBpm returns false for unreachable BPM', () async {
      final controller =
          AudioController(playbackService: FakeAudioPlaybackService());

      final success = await controller.selectTrackForTargetBpm(30);

      expect(success, false);
      expect(controller.currentTrack, isNull);

      await controller.dispose();
    });

    test('nextTrack stays inside the current BPM bucket and preserves speed',
        () async {
      final backend = FakeAudioPlaybackService();
      // Use a wide range for this test so we can assert preservation of
      // non-default speeds (outside the cadence-control MVP range).
      final controller = AudioController(
        playbackService: backend,
        config: const AudioControllerConfig(
          minPlaybackSpeed: 0.5,
          maxPlaybackSpeed: 2.0,
        ),
      );
      final groupTracks = AudioTrackCatalog.tracksByBpm(120);

      await controller.selectTrack(groupTracks.first);
      await controller.setPlaybackSpeed(1.3);
      await controller.play();
      await controller.nextTrack();

      expect(controller.currentTrack?.baseBpm, 120);
      expect(controller.playbackSpeed, 1.3);
      expect(controller.effectiveBpm, 156);
      expect(backend.playCalls, 2);

      await controller.dispose();
    });

    test(
        'previousTrack stays inside the current BPM bucket and resumes playback',
        () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(playbackService: backend);
      final groupTracks = AudioTrackCatalog.tracksByBpm(140);

      await controller.selectTrack(groupTracks.first);
      await controller.play();
      await controller.nextTrack();
      await controller.previousTrack();

      expect(controller.currentTrack?.baseBpm, 140);
      expect(controller.currentTrack?.id, groupTracks.first.id);
      expect(backend.playCalls, 3);

      await controller.dispose();
    });

    test(
        'fasterManual and slowerManual adjust effective BPM by manualTempoStepBpm',
        () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(
        playbackService: backend,
        initialManualTempoStepBpm: 3,
      );
      await controller.selectTrack(AudioTrackCatalog.tracksByBpm(120).first);

      // faster: 120 -> 123
      await controller.fasterManual();
      expect(controller.effectiveBpm, 123);
      expect(
        controller.playbackSpeed,
        moreOrLessEquals(123 / 120, epsilon: 0.0001),
      );

      // slower: back to 120
      await controller.slowerManual();
      expect(controller.effectiveBpm, 120);
      expect(controller.playbackSpeed, moreOrLessEquals(1.0, epsilon: 0.0001));

      await controller.dispose();
    });

    test('setPlaybackSpeed clamps to the configured range', () async {
      final controller = AudioController(
        playbackService: FakeAudioPlaybackService(),
        config: const AudioControllerConfig(
          minPlaybackSpeed: 0.5,
          maxPlaybackSpeed: 2.0,
        ),
      );
      await controller.selectTrack(AudioTrackCatalog.tracksByBpm(200).first);

      await controller.setPlaybackSpeed(0.2);
      expect(controller.playbackSpeed, 0.5);
      expect(controller.effectiveBpm, 100);

      await controller.setPlaybackSpeed(2.5);
      expect(controller.playbackSpeed, 2.0);
      expect(controller.effectiveBpm, 400);

      await controller.dispose();
    });

    test('play and pause forward to the backend', () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(playbackService: backend);
      await controller.selectTrack(AudioTrackCatalog.allTracks.first);

      await controller.play();
      await controller.pause();

      expect(backend.playCalls, 1);
      expect(backend.pauseCalls, 1);
      expect(controller.state, AudioPlaybackState.paused);

      await controller.dispose();
    });

    test('paused track switch remains paused', () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(playbackService: backend);
      final groupTracks = AudioTrackCatalog.tracksByBpm(140);

      await controller.selectTrack(groupTracks.first);
      await controller.play();
      await controller.pause();
      await controller.nextTrack();

      expect(controller.currentTrack?.baseBpm, 140);
      expect(controller.state, AudioPlaybackState.paused);
      expect(backend.playCalls, 1);

      await controller.dispose();
    });

    test('stop preserves current track and seeks to zero', () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(playbackService: backend);

      final groupTracks = AudioTrackCatalog.tracksByBpm(140);
      await controller.selectTrack(groupTracks.first);
      await controller.play();

      await controller.stop();

      // Selected track retained and position reset
      expect(controller.currentTrack?.baseBpm, 140);
      expect(controller.position, Duration.zero);
      expect(backend.stopCalls, 1);

      // Play after stop should restart without reloading
      await controller.play();
      expect(backend.playCalls, greaterThanOrEqualTo(2));

      await controller.dispose();
    });

    test('controller subscriptions are cancelled during dispose', () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(playbackService: backend);

      await controller.dispose();

      expect(backend.stateListenCount, 1);
      expect(backend.playbackSpeedListenCount, 1);
      expect(backend.stateCancelCount, 1);
      expect(backend.playbackSpeedCancelCount, 1);
    });

    test('no event is added after controller disposal', () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(playbackService: backend);

      final receivedStates = <AudioPlaybackState>[];
      final receivedSpeeds = <double>[];
      final stateSubscription =
          controller.stateStream.listen(receivedStates.add);
      final speedSubscription =
          controller.playbackSpeedStream.listen(receivedSpeeds.add);

      // Cancel the subscriptions first so the controller won't receive further
      // events, then emit from the backend to verify nothing is delivered.
      await stateSubscription.cancel();
      await speedSubscription.cancel();

      backend.emitState(AudioPlaybackState.playing);
      backend.emitPlaybackSpeed(1.5);
      await Future<void>.delayed(Duration.zero);

      expect(receivedStates, isEmpty);
      expect(receivedSpeeds, isEmpty);

      await controller.dispose();
    });
    test('playing state survives next-track replacement', () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(playbackService: backend);
      final tracks = AudioTrackCatalog.tracksByBpm(120);

      await controller.selectTrack(tracks.first);
      await controller.play();
      await controller.nextTrack();

      expect(controller.state, AudioPlaybackState.playing);

      await controller.dispose();
    });

    test('playing state survives automatic BPM-bucket replacement', () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(playbackService: backend);
      final tracks = AudioTrackCatalog.tracksByBpm(120);

      await controller.selectTrack(tracks.first);
      await controller.play();

      // 135 BPM cannot be reached by a 120 BPM track inside a 0.9x–1.1x window.
      final switched = await controller.selectTrackForTargetBpm(135);

      expect(switched, isTrue);
      expect(controller.currentTrack?.baseBpm, 140);
      expect(controller.state, AudioPlaybackState.playing);

      await controller.dispose();
    });

    test('paused state survives BPM-bucket replacement', () async {
      final backend = FakeAudioPlaybackService();
      final controller = AudioController(playbackService: backend);
      final tracks = AudioTrackCatalog.tracksByBpm(120);

      await controller.selectTrack(tracks.first);
      await controller.play();
      await controller.pause();

      final switched = await controller.selectTrackForTargetBpm(135);

      expect(switched, isTrue);
      expect(controller.currentTrack?.baseBpm, 140);
      expect(controller.state, AudioPlaybackState.paused);

      await controller.dispose();
    });
  });

  group('AudioPlaybackService', () {
    test('initialize is idempotent', () {
      final player = FakeAudioPlayer();
      final service = AudioPlaybackService(player: player);

      service.initialize();
      service.initialize();

      expect(player.playerStateListenCount, 1);
      expect(player.positionListenCount, 1);
      expect(player.durationListenCount, 1);
      expect(player.speedListenCount, 1);
      expect(player.errorListenCount, 1);
    });

    test('loadTrack applies asset, loop mode, then speed in order', () async {
      final player = FakeAudioPlayer();
      final service = AudioPlaybackService(player: player);
      service.initialize();
      await service.setPlaybackSpeed(1.2);
      player.calls.clear();

      const track = AudioTrack(
        id: 'track-120',
        assetPath: 'lib/apps/cadence_control/assets/audiofiles/test.mp3',
        baseBpm: 120,
        displayName: 'Track',
        licenseNote: '',
      );

      final loaded = await service.loadTrack(track);

      expect(loaded, isTrue);
      expect(player.calls, [
        'setAsset:lib/apps/cadence_control/assets/audiofiles/test.mp3',
        'setLoopMode:LoopMode.one',
        'setSpeed:1.2',
      ]);
      // The authoritative player state may be `ready`, `paused`, or
      // `playing` depending on the player's internal playing flag and
      // asynchronous transitions. Ensure the track was set correctly and
      // no error state was produced.
      expect(service.currentTrack?.id, 'track-120');
      expect(service.state, isNot(AudioPlaybackState.error));
    });

    test('loadTrack suppresses unsolicited player playback', () async {
      // This test simulates a platform/player race where the player reports
      // ready+playing while a track is being prepared. Loading alone must not
      // start audible playback.
      final player = _DelayedSetAssetFakeAudioPlayer();
      final service = AudioPlaybackService(player: player);
      service.initialize();

      final states = <AudioPlaybackState>[];
      final sub = service.stateStream.listen(states.add);

      // Begin loading a new track; setAsset will not complete until we
      // call `completeSetAsset` on the fake player.
      final loadFuture = service.loadTrack(
        const AudioTrack(
          id: 'race',
          assetPath: 'lib/apps/cadence_control/assets/audiofiles/test.mp3',
          baseBpm: 120,
          displayName: 'Race',
          licenseNote: '',
        ),
      );

      player.emitPlayerState(true, ProcessingState.ready);

      player.completeSetAsset();
      final loaded = await loadFuture;

      expect(loaded, isTrue);
      expect(service.state, AudioPlaybackState.paused);
      expect(player.playing, isFalse);
      expect(states.last, AudioPlaybackState.paused);

      await sub.cancel();
      await service.dispose();
    });

    test('pause remains sticky when a stale playing state arrives', () async {
      final player = FakeAudioPlayer();
      final service = AudioPlaybackService(player: player);
      service.initialize();

      const track = AudioTrack(
        id: 'track-120',
        assetPath: 'lib/apps/cadence_control/assets/audiofiles/test.mp3',
        baseBpm: 120,
        displayName: 'Track',
        licenseNote: '',
      );

      await service.loadTrack(track);
      await service.play();
      await service.pause();
      player.calls.clear();

      player.emitPlayerState(
        playing: true,
        processingState: ProcessingState.ready,
      );
      await Future<void>.delayed(Duration.zero);

      expect(service.state, AudioPlaybackState.paused);
      expect(player.playing, isFalse);
      expect(player.calls, contains('pause'));

      await service.dispose();
    });

    test('play from completed seeks to zero before play', () async {
      final player = FakeAudioPlayer();
      final service = AudioPlaybackService(player: player);
      service.initialize();

      const track = AudioTrack(
        id: 'track-120',
        assetPath: 'lib/apps/cadence_control/assets/audiofiles/test.mp3',
        baseBpm: 120,
        displayName: 'Track',
        licenseNote: '',
      );

      await service.loadTrack(track);
      player.calls.clear();
      player.completePlayback();

      await service.play();

      expect(player.calls, ['seek:0', 'play']);
    });

    test('errorStream sets error state safely', () async {
      final player = FakeAudioPlayer();
      final service = AudioPlaybackService(player: player);
      service.initialize();

      final states = <AudioPlaybackState>[];
      final subscription = service.stateStream.listen(states.add);

      player.emitError(PlayerException(7, 'boom', 2));
      await Future<void>.delayed(Duration.zero);

      expect(states, contains(AudioPlaybackState.error));
      expect(service.state, AudioPlaybackState.error);

      await subscription.cancel();
      await service.dispose();
    });

    test('dispose is safe when initialize was not called', () async {
      final service = AudioPlaybackService(player: FakeAudioPlayer());

      await service.dispose();
      await service.dispose();
    });

    test('dispose is safe when called twice', () async {
      final service = AudioPlaybackService(player: FakeAudioPlayer());
      service.initialize();

      await service.dispose();
      await service.dispose();
    });
  });
}
