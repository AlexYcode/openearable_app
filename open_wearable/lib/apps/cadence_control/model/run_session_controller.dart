import 'dart:async';

import 'run_session_config.dart';

class RunSessionStateSnapshot {
  final RunSessionPhase phase;
  final Duration remaining;
  final Duration elapsed;
  final bool earlyStopped;
  final bool canCompleteCooldown;
  final StudyCondition condition;
  final bool started;
  final bool paused;

  const RunSessionStateSnapshot({
    required this.phase,
    required this.remaining,
    required this.elapsed,
    required this.earlyStopped,
    required this.canCompleteCooldown,
    required this.condition,
    required this.started,
    required this.paused,
  });
}

class RunSessionController {
  final RunSessionConfig config;

  bool _paused = false;
  bool _started = false;
  late RunSessionPhase _phase;

  Duration _phaseElapsed = Duration.zero;
  Duration _phaseRemaining = Duration.zero;

  Duration _cooldownGuidanceElapsed = Duration.zero;

  bool _earlyStopped = false;

  final _stateController =
      StreamController<RunSessionStateSnapshot>.broadcast(sync: true);

  RunSessionController({required this.config}) {
    _phase = RunSessionPhase.setup;
    _emit();
  }

  Stream<RunSessionStateSnapshot> get stateStream => _stateController.stream;

  RunSessionStateSnapshot get state => RunSessionStateSnapshot(
        phase: _phase,
        remaining: _phaseRemaining,
        elapsed: _phaseElapsed,
        earlyStopped: _earlyStopped,
        canCompleteCooldown: _phase == RunSessionPhase.cooldown &&
            _cooldownGuidanceElapsed >= config.minimumCooldownGuidanceDuration,
        condition: config.condition,
        started: _started,
        paused: _paused,
      );

  RunSessionPhase get currentPhase => _phase;

  Duration get phaseRemaining => _phaseRemaining;

  Duration get phaseElapsed => _phaseElapsed;

  bool get isPaused => _paused;

  bool get earlyStopped => _earlyStopped;

  StudyCondition get studyCondition => config.condition;

  void _emit() {
    _stateController.add(state);
  }

  void startSession() {
    if (_started) return;
    _started = true;
    _transitionTo(RunSessionPhase.warmup, config.warmupDuration);
  }

  bool _isActivePhase(RunSessionPhase p) => switch (p) {
        RunSessionPhase.warmup ||
        RunSessionPhase.targetRun ||
        RunSessionPhase.cooldown =>
          true,
        _ => false,
      };

  void pauseSession() {
    if (!_started || !_isActivePhase(_phase) || _paused) return;
    _paused = true;
    _emit();
  }

  void resumeSession() {
    if (!_started || !_isActivePhase(_phase) || !_paused) return;
    _paused = false;
    _emit();
  }

  void tickOneSecond() {
    if (!_started || _paused || _earlyStopped) return;

    if (_phaseRemaining > Duration.zero) {
      _phaseRemaining -= const Duration(seconds: 1);
      _phaseElapsed += const Duration(seconds: 1);
      if (_phase == RunSessionPhase.cooldown) {
        _cooldownGuidanceElapsed += const Duration(seconds: 1);
      }
      _emit();
      if (_phaseRemaining <= Duration.zero) {
        _onPhaseComplete();
      }
    } else {
      _onPhaseComplete();
    }
  }

  /// Helper used by UI coordinator: returns whether the phase is timed
  /// (i.e. has a remaining countdown that should trigger end-of-phase cues).
  bool isTimedPhase(RunSessionPhase p) => switch (p) {
        RunSessionPhase.warmup ||
        RunSessionPhase.targetRun ||
        RunSessionPhase.cooldown =>
          true,
        _ => false,
      };

  void _onPhaseComplete() {
    switch (_phase) {
      case RunSessionPhase.setup:
        _transitionTo(RunSessionPhase.warmup, config.warmupDuration);
        break;
      case RunSessionPhase.warmup:
        _transitionTo(RunSessionPhase.targetRun, config.targetRunDuration);
        break;
      case RunSessionPhase.countdown:
        // Legacy/compatibility: if countdown is present for some reason,
        // transition into targetRun.
        _transitionTo(RunSessionPhase.targetRun, config.targetRunDuration);
        break;
      case RunSessionPhase.targetRun:
        _transitionTo(RunSessionPhase.feedback, Duration.zero);
        break;
      case RunSessionPhase.cooldown:
        // Do not auto-complete cooldown; allow manual completion via
        // `completeCooldown()` so the supervisor controls the final stop.
        _phaseRemaining = Duration.zero;
        _emit();
        break;
      case RunSessionPhase.feedback:
        // Do not auto-complete to completed; wait for explicit `completeSession()` from the user.
        break;
      case RunSessionPhase.completed:
      case RunSessionPhase.earlyStopped:
        // terminal
        break;
    }
  }

  void _transitionTo(RunSessionPhase phase, Duration duration) {
    _phase = phase;
    _phaseElapsed = Duration.zero;
    _phaseRemaining = duration;
    if (phase != RunSessionPhase.cooldown) {
      _cooldownGuidanceElapsed = Duration.zero;
    }
    _emit();
  }

  /// Begin cooldown immediately (can be called to short-circuit target run).
  void beginCooldown() {
    if (_phase == RunSessionPhase.targetRun) {
      _transitionTo(
        RunSessionPhase.cooldown,
        config.minimumCooldownGuidanceDuration,
      );
    }
  }

  void completeCooldown() {
    if (_phase != RunSessionPhase.cooldown) return;
    if (_cooldownGuidanceElapsed >= config.minimumCooldownGuidanceDuration) {
      _transitionTo(RunSessionPhase.completed, Duration.zero);
    }
    _emit();
  }

  void openFeedback() {
    // Debug/testing helper: only allow explicit feedback from target run.
    if (_phase == RunSessionPhase.targetRun) {
      _transitionTo(RunSessionPhase.feedback, Duration.zero);
    }
    _emit();
  }

  void completeSession() {
    if (_phase != RunSessionPhase.feedback) return;
    if (config.minimumCooldownGuidanceDuration <= Duration.zero) {
      _transitionTo(RunSessionPhase.completed, Duration.zero);
    } else {
      _transitionTo(
        RunSessionPhase.cooldown,
        config.minimumCooldownGuidanceDuration,
      );
    }
  }

  void confirmEarlyStop() {
    if (!_isActivePhase(_phase)) return;
    _earlyStopped = true;
    _transitionTo(RunSessionPhase.earlyStopped, Duration.zero);
  }

  /// Reset session back to setup. Only allowed from terminal phases (completed,
  /// earlyStopped) or when already in setup. Does not reset active sessions.
  void resetSession() {
    if (_isActivePhase(_phase)) return;
    _started = false;
    _paused = false;
    _earlyStopped = false;
    _phase = RunSessionPhase.setup;
    _phaseElapsed = Duration.zero;
    _phaseRemaining = Duration.zero;
    _cooldownGuidanceElapsed = Duration.zero;
    _emit();
  }

  void dispose() {
    _stateController.close();
  }
}
