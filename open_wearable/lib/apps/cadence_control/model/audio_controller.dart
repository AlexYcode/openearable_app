import 'dart:async';
import 'audio_track.dart';
import 'audio_playback_service.dart';

/// Configuration for the audio controller.
class AudioControllerConfig {
  /// Minimum playback speed allowed (typically 0.5x).
  /// Minimum playback speed allowed by cadence controls (MVP: 0.9x).
  ///
  /// This range is used to determine:
  /// - acceptable time-stretch quality for cadence control,
  /// - whether the current track can satisfy a target effective BPM
  ///   (same-song eligibility), and
  /// - when to switch base-BPM buckets.
  final double minPlaybackSpeed;

  /// Maximum playback speed allowed (typically 2.0x).
  /// Maximum playback speed allowed by cadence controls (MVP: 1.1x).
  /// See the note on `minPlaybackSpeed` for intended semantics.
  final double maxPlaybackSpeed;

  /// Increment for manual speed adjustments (e.g., 0.1x per tap).
  // (removed raw speed step — manual controls now use BPM steps)

  /// Default crossfade duration when transitioning between tracks.
  /// Not used by this controller directly; passed to crossfade layer.
  final Duration crossfadeDuration;

  const AudioControllerConfig({
    this.minPlaybackSpeed = 0.9,
    this.maxPlaybackSpeed = 1.1,
    this.crossfadeDuration = const Duration(seconds: 3),
  });
}

/// High-level audio controller for cadence-based playback.
///
/// Manages:
/// - Track selection and loading
/// - Playback speed control with effective BPM calculation
/// - Next/previous track navigation within same BPM group
/// - Safe speed limits to prevent audio artifacts
///
/// Uses [AudioPlaybackService] as the backend. Can be wrapped in a
/// crossfade controller for smooth transitions between tracks.
class AudioController {
  final AudioPlaybackBackend _playbackService;
  final AudioControllerConfig config;
  int _manualTempoStepBpm = 3;

  AudioTrack? _currentTrack;
  double _desiredPlaybackSpeed = 1.0;
  int? _currentBpmGroup;
  // Tracks the user's intent to be playing. This is toggled by `play()`
  // and `pause()` and used to decide whether to resume after loading a
  // new track. Relying on backend state can be racy when the backend
  // briefly enters loading/ready states during asset swaps.
  bool _playIntent = false;

  final _stateController = StreamController<AudioPlaybackState>.broadcast();
  final _currentTrackController = StreamController<AudioTrack?>.broadcast();
  final _effectiveBpmController = StreamController<int>.broadcast();
  final _playbackSpeedController = StreamController<double>.broadcast();
  final _isPlayingController = StreamController<bool>.broadcast();

  StreamSubscription<AudioPlaybackState>? _stateSubscription;
  StreamSubscription<double>? _playbackSpeedSubscription;
  bool _isDisposed = false;

  AudioController({
    AudioPlaybackBackend? playbackService,
    AudioControllerConfig? config,
    int? initialManualTempoStepBpm,
  })  : _playbackService = playbackService ?? AudioPlaybackService(),
        config = config ?? const AudioControllerConfig() {
    if (initialManualTempoStepBpm != null && initialManualTempoStepBpm > 0) {
      _manualTempoStepBpm = initialManualTempoStepBpm;
    }
    _wireBackendStreams();
  }

  /// Initialize the controller by wiring backend streams.
  /// Call this after construction when running in an environment
  /// that can initialize platform bindings (e.g., the Flutter app).
  void initialize() {
    _initialize();
  }

  /// Stream of playback state changes.
  Stream<AudioPlaybackState> get stateStream => _stateController.stream;

  /// Stream of current track changes.
  Stream<AudioTrack?> get currentTrackStream => _currentTrackController.stream;

  /// Stream of effective BPM updates (base BPM × speed).
  Stream<int> get effectiveBpmStream => _effectiveBpmController.stream;

  /// Stream of playback speed changes.
  Stream<double> get playbackSpeedStream => _playbackSpeedController.stream;

  /// Stream of playing/paused state.
  Stream<bool> get isPlayingStream => _isPlayingController.stream;

  /// Current playback state.
  AudioPlaybackState get state => _playbackService.state;

  /// Underlying playback backend, exposed for OS media-session integration.
  AudioPlaybackBackend get playbackBackend => _playbackService;

  /// Currently loaded track, or null if idle.
  AudioTrack? get currentTrack => _currentTrack;

  /// Current playback speed (1.0 = normal).
  double get playbackSpeed => _desiredPlaybackSpeed;

  /// Effective BPM based on current track and speed.
  int get effectiveBpm {
    if (_currentTrack == null) return 0;
    return AudioTrackCatalog.calculateEffectiveBpm(
      _currentTrack!.baseBpm,
      _desiredPlaybackSpeed,
    );
  }

  /// Current playback position.
  Duration get position => _playbackService.position;

  /// Current track duration.
  Duration get duration => _playbackService.duration;

  void _initialize() {
    _playbackService.initialize();
  }

  void _wireBackendStreams() {
    // Broadcast state changes.
    _stateSubscription = _playbackService.stateStream.listen((state) {
      _addState(state);
      _addIsPlaying(state == AudioPlaybackState.playing);
    });

    // Broadcast speed changes and recalculate effective BPM.
    _playbackSpeedSubscription =
        _playbackService.playbackSpeedStream.listen((speed) {
      _desiredPlaybackSpeed = speed;
      _addPlaybackSpeed(speed);
      _addEffectiveBpm(effectiveBpm);
    });
  }

  Future<void> _loadTrack(
    AudioTrack track, {
    double? playbackSpeed,
  }) async {
    final wasPaused = _playbackService.state == AudioPlaybackState.paused;
    final success = await _playbackService.loadTrack(track);
    if (!success) {
      return;
    }

    _currentTrack = track;
    _currentBpmGroup = track.baseBpm;
    _addCurrentTrack(_currentTrack);

    final nextSpeed = (playbackSpeed ?? _desiredPlaybackSpeed)
        .clamp(config.minPlaybackSpeed, config.maxPlaybackSpeed)
        .toDouble();
    await _playbackService.setPlaybackSpeed(nextSpeed);

    // Use the user's explicit play/pause intent when restoring playback
    // after a load. This avoids races where the backend briefly reports
    // 'ready' and the UI flips to a non-playing icon even though the
    // user had playback intent.
    if (_playIntent) {
      // Do not await play here — schedule playback and let the backend's
      // `playerStateStream` become authoritative for the resulting state.
      _playbackService.play();
    } else if (wasPaused) {
      await _playbackService.pause();
    }
  }

  /// Load a track and prepare it for playback without starting.
  Future<void> selectTrack(AudioTrack track) async {
    await _loadTrack(track);
  }

  /// Start playback of the current track.
  Future<void> play() {
    _playIntent = true;
    return _playbackService.play();
  }

  /// Pause playback.
  Future<void> pause() {
    _playIntent = false;
    return _playbackService.pause();
  }

  /// Stop playback and clear the current track.
  Future<void> stop() async {
    // Stopping implies the user no longer intends playback until they
    // explicitly press Play again.
    _playIntent = false;
    await _playbackService.stop();
    // Preserve the selected track and bpm group so the UI can resume
    // without a full reload. Backend stop() now seeks to zero and emits
    // a ready state.
  }

  /// Move to the next track in the current BPM group.
  /// If at the end, cycles to the first track in the group.
  /// If no current group, does nothing.
  Future<void> nextTrack() async {
    if (_currentBpmGroup == null) return;

    final groupTracks = AudioTrackCatalog.tracksByBpm(_currentBpmGroup!);
    if (groupTracks.isEmpty) return;

    final currentIndex =
        groupTracks.indexWhere((t) => t.id == _currentTrack?.id);
    final nextIndex = (currentIndex + 1) % groupTracks.length;

    await _loadTrack(groupTracks[nextIndex]);
  }

  /// Move to the previous track in the current BPM group.
  /// If at the start, cycles to the last track in the group.
  /// If no current group, does nothing.
  Future<void> previousTrack() async {
    if (_currentBpmGroup == null) return;

    final groupTracks = AudioTrackCatalog.tracksByBpm(_currentBpmGroup!);
    if (groupTracks.isEmpty) return;

    final currentIndex =
        groupTracks.indexWhere((t) => t.id == _currentTrack?.id);
    final prevIndex =
        currentIndex == 0 ? groupTracks.length - 1 : currentIndex - 1;

    await _loadTrack(groupTracks[prevIndex]);
  }

  /// Increase playback speed (manual tempo increase).
  /// Limited by [config.maxPlaybackSpeed].
  Future<void> fasterManual() async {
    // Increase effective BPM by manual tempo step and select best matching track.
    final currentEffective = effectiveBpm;
    final target = currentEffective + _manualTempoStepBpm;
    await selectTrackForTargetBpm(target);
  }

  /// Decrease playback speed (manual tempo decrease).
  /// Limited by [config.minPlaybackSpeed].
  Future<void> slowerManual() async {
    // Decrease effective BPM by manual tempo step and select best matching track.
    final currentEffective = effectiveBpm;
    final target = (currentEffective - _manualTempoStepBpm).clamp(1, 9999);
    await selectTrackForTargetBpm(target);
  }

  /// Update the manual tempo step in beats-per-minute used by faster/slower
  /// manual controls at runtime.
  void updateManualTempoStepBpm(int value) {
    // Harden range to 1..10 BPM
    final clamped = value.clamp(1, 10).toInt();
    _manualTempoStepBpm = clamped;
  }

  /// Select a specific track and set an explicit playback speed for it.
  Future<void> selectTrackWithSpeed(AudioTrack track, double speed) async {
    await _loadTrack(track, playbackSpeed: speed);
  }

  /// Set playback speed directly.
  /// Clamped to [config.minPlaybackSpeed] and [config.maxPlaybackSpeed].
  Future<void> setPlaybackSpeed(double speed) async {
    final clampedSpeed = speed
        .clamp(config.minPlaybackSpeed, config.maxPlaybackSpeed)
        .toDouble();
    await _playbackService.setPlaybackSpeed(clampedSpeed);
  }

  Future<void> setVolumePercent(int volumePercent) async {
    final normalized = volumePercent.clamp(0, 100).toInt() / 100.0;
    await _playbackService.setVolume(normalized);
  }

  /// Find and load the best track to achieve a target effective BPM.
  /// Returns true if a suitable track was found and loaded, false otherwise.
  Future<bool> selectTrackForTargetBpm(int targetEffectiveBpm) async {
    // If the current track can reach the target BPM by adjusting speed
    // within limits, just change the playback speed and preserve position.
    if (_currentTrack != null) {
      final requiredForCurrent = targetEffectiveBpm / _currentTrack!.baseBpm;
      if (requiredForCurrent >= config.minPlaybackSpeed &&
          requiredForCurrent <= config.maxPlaybackSpeed) {
        await setPlaybackSpeed(requiredForCurrent);
        _addEffectiveBpm(effectiveBpm);
        return true;
      }
    }

    // Otherwise find the best track and load it once.
    final bestTrack = AudioTrackCatalog.findBestTrack(
      targetEffectiveBpm: targetEffectiveBpm,
      minSpeed: config.minPlaybackSpeed,
      maxSpeed: config.maxPlaybackSpeed,
    );

    if (bestTrack == null) return false;

    final requiredSpeed = targetEffectiveBpm / bestTrack.baseBpm;
    await _loadTrack(bestTrack, playbackSpeed: requiredSpeed);
    return true;
  }

  /// Dispose of the controller and release resources.
  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }

    _isDisposed = true;

    await _stateSubscription?.cancel();
    await _playbackSpeedSubscription?.cancel();
    _stateSubscription = null;
    _playbackSpeedSubscription = null;

    await _stateController.close();
    await _currentTrackController.close();
    await _effectiveBpmController.close();
    await _playbackSpeedController.close();
    await _isPlayingController.close();

    await _playbackService.dispose();
  }

  void _addState(AudioPlaybackState state) {
    if (!_stateController.isClosed) {
      _stateController.add(state);
    }
  }

  void _addCurrentTrack(AudioTrack? track) {
    if (!_currentTrackController.isClosed) {
      _currentTrackController.add(track);
    }
  }

  void _addEffectiveBpm(int bpm) {
    if (!_effectiveBpmController.isClosed) {
      _effectiveBpmController.add(bpm);
    }
  }

  void _addPlaybackSpeed(double speed) {
    if (!_playbackSpeedController.isClosed) {
      _playbackSpeedController.add(speed);
    }
  }

  void _addIsPlaying(bool isPlaying) {
    if (!_isPlayingController.isClosed) {
      _isPlayingController.add(isPlaying);
    }
  }
}
