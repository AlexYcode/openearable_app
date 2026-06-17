import 'dart:async';

import 'package:flutter/material.dart';

import '../model/run_session_config.dart';
import '../model/run_session_controller.dart';
import '../model/session_cue_service.dart';
import '../model/cadence_profile_settings.dart';
import '../model/heart_rate_zone.dart';

class RunSessionCard extends StatefulWidget {
  final RunSessionController controller;
  final SessionCueService cueService;
  final dynamic audioController;
  final CadenceProfileSettings profileSettings;
  final bool debugMode;
  final VoidCallback? onNewSession;

  const RunSessionCard({
    super.key,
    required this.controller,
    required this.cueService,
    this.audioController,
    required this.profileSettings,
    this.debugMode = false,
    this.onNewSession,
  });

  @override
  State<RunSessionCard> createState() => _RunSessionCardState();
}

class _RunSessionCardState extends State<RunSessionCard> {
  late StreamSubscription<RunSessionStateSnapshot> _sub;
  RunSessionStateSnapshot? _last;
  RunSessionPhase? _lastPhaseEndCuePhase;

  @override
  void initState() {
    super.initState();
    _last = widget.controller.state;
    _sub = widget.controller.stateStream.listen(_onSnapshot);
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant RunSessionCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      _sub.cancel();
      _lastPhaseEndCuePhase = null;
      _last = widget.controller.state;
      _sub = widget.controller.stateStream.listen(_onSnapshot);
      setState(() {});
    }
  }

  Future<void> _onSnapshot(RunSessionStateSnapshot snap) async {
    final last = _last;
    _last = snap;

    // Reset per-phase end-cue guard when phase changes
    if (last == null || last.phase != snap.phase) {
      _lastPhaseEndCuePhase = null;
    }

    // Play a countdown cue 5 seconds before the end of timed phases
    const timedPhases = {
      RunSessionPhase.warmup,
      RunSessionPhase.targetRun,
      RunSessionPhase.cooldown,
    };

    if (timedPhases.contains(snap.phase) && snap.remaining.inSeconds == 5) {
      if (_lastPhaseEndCuePhase != snap.phase) {
        _lastPhaseEndCuePhase = snap.phase;
        unawaited(widget.cueService.playShortCountdownCue());
      }
    }

    // Audio orchestration outside the pure model
    final audio = widget.audioController;
    if (audio != null) {
      switch (snap.phase) {
        case RunSessionPhase.warmup:
          if (widget.controller.config.musicDuringWarmup) {
            unawaited(audio.play());
          } else {
            unawaited(audio.pause());
          }
          break;
        case RunSessionPhase.countdown:
          // preserve warmup behavior
          break;
        case RunSessionPhase.targetRun:
          if (snap.condition == StudyCondition.noAudio) {
            unawaited(audio.pause());
          } else {
            if (widget.controller.config.musicDuringTarget) {
              unawaited(audio.play());
            }
          }
          break;
        case RunSessionPhase.cooldown:
          if (widget.controller.config.musicDuringCooldown) {
            unawaited(audio.play());
          } else {
            unawaited(audio.pause());
          }
          break;
        case RunSessionPhase.feedback:
        case RunSessionPhase.completed:
        case RunSessionPhase.earlyStopped:
        case RunSessionPhase.setup:
          unawaited(audio.pause());
          break;
      }
    }

    if (mounted) setState(() {});
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  RunSessionConfig _productionConfigFromSettings() {
    final s = widget.profileSettings;
    return RunSessionConfig(
      condition: s.sessionCondition,
      warmupDuration: Duration(seconds: s.sessionWarmupDurationSeconds),
      targetRunDuration: Duration(seconds: s.sessionTargetRunDurationSeconds),
      minimumCooldownGuidanceDuration:
          Duration(seconds: s.sessionCooldownGuidanceSeconds),
      musicDuringWarmup: s.sessionMusicDuringWarmup,
      musicDuringCooldown: s.sessionMusicDuringCooldown,
    );
  }

  @override
  Widget build(BuildContext context) {
    final snap = _last ?? widget.controller.state;

    bool isActivePhase(RunSessionPhase p) {
      switch (p) {
        case RunSessionPhase.warmup:
        case RunSessionPhase.countdown:
        case RunSessionPhase.targetRun:
        case RunSessionPhase.cooldown:
          return true;
        default:
          return false;
      }
    }

    final participant = widget.profileSettings.participantId;
    final zone = defaultTargetHeartRateZone;
    final centerBpm = zone
        .targetCenterBpm(widget.profileSettings.effectiveMaxHeartRate)
        .round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.timer_rounded,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Supervised Run Session',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Text(
                  snap.phase.name.toUpperCase(),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Participant: $participant'),
            Text('Condition: ${snap.condition.label}'),
            Text('Target zone: ${zone.label} • Center: $centerBpm BPM'),
            const SizedBox(height: 8),
            // Session timings summary
            Builder(
              builder: (context) {
                final active = widget.controller.config;
                final prod = _productionConfigFromSettings();
                if (widget.debugMode) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Debug timings active',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        'Debug: Warmup ${_formatDuration(active.warmupDuration)} • Target ${_formatDuration(active.targetRunDuration)} • Cooldown ${_formatDuration(active.minimumCooldownGuidanceDuration)}',
                      ),
                      Text(
                        'Production: Warmup ${_formatDuration(prod.warmupDuration)} • Target ${_formatDuration(prod.targetRunDuration)} • Cooldown ${_formatDuration(prod.minimumCooldownGuidanceDuration)}',
                      ),
                    ],
                  );
                }
                return Text(
                  'Session timings: Warmup ${_formatDuration(prod.warmupDuration)} • Target ${_formatDuration(prod.targetRunDuration)} • Cooldown ${_formatDuration(prod.minimumCooldownGuidanceDuration)}',
                );
              },
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text('Remaining', style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(width: 8),
                Text(
                  _formatDuration(snap.remaining),
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                if (snap.phase == RunSessionPhase.setup && !snap.started)
                  FilledButton(
                    onPressed: () => widget.controller.startSession(),
                    child: const Text('Start'),
                  ),
                if (isActivePhase(snap.phase))
                  FilledButton(
                    onPressed: () {
                      if (!widget.controller.isPaused) {
                        widget.controller.pauseSession();
                      } else {
                        widget.controller.resumeSession();
                      }
                    },
                    child:
                        Text(widget.controller.isPaused ? 'Resume' : 'Pause'),
                  ),
                const SizedBox(width: 8),
                if (isActivePhase(snap.phase))
                  FilledButton(
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text(
                            'Stop the supervised running session early?',
                          ),
                          content: const Text(
                            'This will be recorded as an early stop.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(true),
                              child: const Text('Stop'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true) {
                        widget.controller.confirmEarlyStop();
                      }
                    },
                    child: const Text('Early Stop'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                if (snap.phase == RunSessionPhase.cooldown)
                  FilledButton(
                    onPressed: snap.canCompleteCooldown
                        ? () => widget.controller.completeCooldown()
                        : null,
                    child: const Text('Complete Cooldown'),
                  ),
                if (snap.phase == RunSessionPhase.feedback)
                  FilledButton(
                    onPressed: () => widget.controller.completeSession(),
                    child: const Text('Complete Session'),
                  ),
                if (snap.phase == RunSessionPhase.completed ||
                    snap.phase == RunSessionPhase.earlyStopped)
                  FilledButton(
                    onPressed: () {
                      if (widget.onNewSession != null) {
                        widget.onNewSession!();
                      } else {
                        widget.controller.resetSession();
                      }
                    },
                    child: const Text('New Session'),
                  ),
                if (widget.debugMode)
                  FilledButton(
                    onPressed: () => widget.controller.openFeedback(),
                    child: const Text('Debug: Open Feedback'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
