import 'dart:async';
import 'audio_track.dart';
import 'audio_playback_service.dart';

/// Configuration for the audio controller.
class AudioControllerConfig {
  /// Minimum playback speed allowed (typically 0.5x).
  final double minPlaybackSpeed;

  /// Maximum playback speed allowed (typically 2.0x).
  final double maxPlaybackSpeed;

  /// Increment for manual speed adjustments (e.g., 0.1x per tap).
  final double speedAdjustmentStep;

  /// Default crossfade duration when transitioning between tracks.
  /// Not used by this controller directly; passed to crossfade layer.
  final Duration crossfadeDuration;

  const AudioControllerConfig({
    this.minPlaybackSpeed = 0.5,
    this.maxPlaybackSpeed = 2.0,
    this.speedAdjustmentStep = 0.1,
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

  AudioTrack? _currentTrack;
  double _desiredPlaybackSpeed = 1.0;
  int? _currentBpmGroup;

  final _stateController = StreamController<AudioPlaybackState>.broadcast();
  final _currentTrackController = StreamController<AudioTrack?>.broadcast();
  final _effectiveBpmController = StreamController<int>.broadcast();
  final _playbackSpeedController = StreamController<double>.broadcast();
  final _isPlayingController = StreamController<bool>.broadcast();

  AudioController({
    AudioPlaybackBackend? playbackService,
    AudioControllerConfig? config,
  })  : _playbackService = playbackService ?? AudioPlaybackService(),
        config = config ?? const AudioControllerConfig() {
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
    _playbackService.stateStream.listen((state) {
      _stateController.add(state);
      _isPlayingController.add(state == AudioPlaybackState.playing);
    });

    // Broadcast speed changes and recalculate effective BPM.
    _playbackService.playbackSpeedStream.listen((speed) {
      _desiredPlaybackSpeed = speed;
      _playbackSpeedController.add(speed);
      _effectiveBpmController.add(effectiveBpm);
    });
  }

  Future<void> _loadTrack(
    AudioTrack track, {
    double? playbackSpeed,
  }) async {
    final wasPlaying = _playbackService.state == AudioPlaybackState.playing;
    final success = await _playbackService.loadTrack(track);
    if (!success) {
      return;
    }

    _currentTrack = track;
    _currentBpmGroup = track.baseBpm;
    _currentTrackController.add(_currentTrack);

    final nextSpeed = (playbackSpeed ?? _desiredPlaybackSpeed)
        .clamp(config.minPlaybackSpeed, config.maxPlaybackSpeed)
        .toDouble();
    await _playbackService.setPlaybackSpeed(nextSpeed);

    if (wasPlaying) {
      await _playbackService.play();
    }
  }

  /// Load a track and prepare it for playback without starting.
  Future<void> selectTrack(AudioTrack track) async {
    await _loadTrack(track);
  }

  /// Start playback of the current track.
  Future<void> play() => _playbackService.play();

  /// Pause playback.
  Future<void> pause() => _playbackService.pause();

  /// Stop playback and clear the current track.
  Future<void> stop() async {
    await _playbackService.stop();
    _currentTrack = null;
    _currentBpmGroup = null;
    _currentTrackController.add(null);
    _effectiveBpmController.add(0);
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
    final newSpeed = (_desiredPlaybackSpeed + config.speedAdjustmentStep)
        .clamp(config.minPlaybackSpeed, config.maxPlaybackSpeed)
        .toDouble();
    if (newSpeed != _desiredPlaybackSpeed) {
      await _playbackService.setPlaybackSpeed(newSpeed);
    }
  }

  /// Decrease playback speed (manual tempo decrease).
  /// Limited by [config.minPlaybackSpeed].
  Future<void> slowerManual() async {
    final newSpeed = (_desiredPlaybackSpeed - config.speedAdjustmentStep)
        .clamp(config.minPlaybackSpeed, config.maxPlaybackSpeed)
        .toDouble();
    if (newSpeed != _desiredPlaybackSpeed) {
      await _playbackService.setPlaybackSpeed(newSpeed);
    }
  }

  /// Set playback speed directly.
  /// Clamped to [config.minPlaybackSpeed] and [config.maxPlaybackSpeed].
  Future<void> setPlaybackSpeed(double speed) async {
    final clampedSpeed = speed
        .clamp(config.minPlaybackSpeed, config.maxPlaybackSpeed)
        .toDouble();
    await _playbackService.setPlaybackSpeed(clampedSpeed);
  }

  /// Find and load the best track to achieve a target effective BPM.
  /// Returns true if a suitable track was found and loaded, false otherwise.
  Future<bool> selectTrackForTargetBpm(int targetEffectiveBpm) async {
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
    await _stateController.close();
    await _currentTrackController.close();
    await _effectiveBpmController.close();
    await _playbackSpeedController.close();
    await _isPlayingController.close();
    await _playbackService.dispose();
  }
}
