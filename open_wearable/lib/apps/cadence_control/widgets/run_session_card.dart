import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../model/run_session_config.dart';
import '../model/run_session_controller.dart';
import '../model/session_cue_service.dart';
import '../model/cadence_profile_settings.dart';
import '../model/cadence_audio_settings.dart';
import '../model/heart_rate_zone.dart';
import '../model/trial_external_questionnaire_status.dart';
import '../model/trial_feedback.dart';
import '../model/trial_feedback_mode.dart';

class RunSessionCard extends StatefulWidget {
  final RunSessionController controller;
  final SessionCueService cueService;
  final dynamic audioController;
  final dynamic metronomeController;
  final void Function(String message)? onAudioWarning;
  final CadenceProfileSettings profileSettings;
  final bool debugMode;
  final VoidCallback? onNewSession;
  final String? externalQuestionnaireUrl;
  final TrialExternalQuestionnaireStatus? externalQuestionnaireStatus;
  final bool canCompleteSession;
  final Future<void> Function()? onOpenExternalQuestionnaire;
  final Future<void> Function()? onMarkExternalQuestionnaireCompleted;
  final Future<void> Function()? onSkipExternalQuestionnaire;
  final Future<void> Function(TrialFeedback? feedback)? onCompleteSession;
  final Future<void> Function()? onRecordRestingHeartRateSnapshot;
  final String? restingHeartRateSnapshotLabel;

  const RunSessionCard({
    super.key,
    required this.controller,
    required this.cueService,
    this.audioController,
    this.metronomeController,
    this.onAudioWarning,
    required this.profileSettings,
    this.debugMode = false,
    this.onNewSession,
    this.externalQuestionnaireUrl,
    this.externalQuestionnaireStatus,
    this.canCompleteSession = true,
    this.onOpenExternalQuestionnaire,
    this.onMarkExternalQuestionnaireCompleted,
    this.onSkipExternalQuestionnaire,
    this.onCompleteSession,
    this.onRecordRestingHeartRateSnapshot,
    this.restingHeartRateSnapshotLabel,
  });

  @override
  State<RunSessionCard> createState() => _RunSessionCardState();
}

class _RunSessionCardState extends State<RunSessionCard> {
  late StreamSubscription<RunSessionStateSnapshot> _sub;
  RunSessionStateSnapshot? _last;
  RunSessionPhase? _lastPhaseEndCuePhase;
  final TextEditingController _feedbackTextController = TextEditingController();
  int? _feelingScale;
  int? _feltArousalScale;
  double? _rpeCr10;
  bool _completingSession = false;

  @override
  void initState() {
    super.initState();
    _last = widget.controller.state;
    _sub = widget.controller.stateStream.listen(_onSnapshot);
  }

  @override
  void dispose() {
    _sub.cancel();
    _feedbackTextController.dispose();
    super.dispose();
  }

  bool get _inAppFeedbackEnabled =>
      widget.profileSettings.feedbackMode == TrialFeedbackMode.inApp ||
      widget.profileSettings.feedbackMode == TrialFeedbackMode.inAppAndExternal;

  bool get _externalFeedbackEnabled =>
      widget.profileSettings.feedbackMode ==
          TrialFeedbackMode.externalQuestionnaire ||
      widget.profileSettings.feedbackMode == TrialFeedbackMode.inAppAndExternal;

  TrialFeedback? _buildFeedback() {
    final String text = _feedbackTextController.text.trim();
    if (_feelingScale == null &&
        _feltArousalScale == null &&
        _rpeCr10 == null &&
        text.isEmpty) {
      return null;
    }
    return TrialFeedback(
      timestampUtc: DateTime.now().toUtc(),
      feelingScale: _feelingScale,
      feltArousalScale: _feltArousalScale,
      rpeCr10: _rpeCr10,
      feedbackText: text.isEmpty ? null : text,
    );
  }

  Future<void> _completeSession() async {
    if (_completingSession) {
      return;
    }
    setState(() => _completingSession = true);
    try {
      final callback = widget.onCompleteSession;
      if (callback != null) {
        await callback(_inAppFeedbackEnabled ? _buildFeedback() : null);
      } else {
        widget.controller.completeSession();
      }
    } finally {
      if (mounted) {
        setState(() => _completingSession = false);
      }
    }
  }

  Future<void> _copyQuestionnaireUrl() async {
    final url = widget.externalQuestionnaireUrl;
    if (url == null || url.isEmpty) {
      return;
    }
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Questionnaire URL copied.')),
      );
    }
  }

  Widget _buildFeedbackControls(BuildContext context) {
    final status = widget.externalQuestionnaireStatus;
    final Map<int, String> feelingLabels = {
      -5: 'very weak',
      -3: 'weak',
      -1: 'little weak',
      0: 'neutral',
      1: 'little strong',
      3: 'strong',
      5: 'very strong',
    };
    final Map<int, String> arousalLabels = {
      1: 'low arousal (relaxation, calmness)',
      6: 'high arousal (excitement, anxiety)',
    };
    final Map<int, String> rpeLabels = {
      1: 'very light',
      2: 'light',
      3: 'moderate',
      4: 'somewhat hard',
      5: 'hard',
      6: 'hard',
      7: 'very hard',
      8: 'very hard',
      9: 'extremely hard',
      10: 'maximum',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 24),
        if (widget.profileSettings.feedbackMode == TrialFeedbackMode.disabled)
          const Text('Feedback disabled for this session'),
        if (_inAppFeedbackEnabled) ...[
          Text(
            'In-app feedback',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<int?>(
            initialValue: _feelingScale,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Feeling scale',
              helperText: '-5 very weak, +5 very strong',
            ),
            items: List<DropdownMenuItem<int?>>.generate(
              11,
              (index) {
                final value = index - 5;
                final label = feelingLabels[value] ?? '';
                return DropdownMenuItem<int?>(
                  value: value,
                  child: Text('$value $label'),
                );
              },
            ),
            onChanged: (value) => setState(() => _feelingScale = value),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<int?>(
            initialValue: _feltArousalScale,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Felt arousal',
              helperText: '1 low arousal, 6 high arousal',
            ),
            items: List<DropdownMenuItem<int?>>.generate(
              6,
              (index) {
                final value = index + 1;
                final label = arousalLabels[value] ?? '';
                return DropdownMenuItem<int?>(
                  value: value,
                  child: Text('$value $label'),
                );
              },
            ),
            onChanged: (value) => setState(() => _feltArousalScale = value),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<double?>(
            initialValue: _rpeCr10,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'RPE CR10',
              helperText:
                  '1 very light, 3 moderate, 5 hard, 8 very hard, 10 maximum',
            ),
            items: List<DropdownMenuItem<double?>>.generate(
              10,
              (index) {
                final value = index + 1;
                final label = rpeLabels[value] ?? '';
                return DropdownMenuItem<double?>(
                  value: value.toDouble(),
                  child: Text('$value $label'),
                );
              },
            ),
            onChanged: (value) => setState(() => _rpeCr10 = value),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _feedbackTextController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Mailadress for results & future studies (optional)',
            ),
          ),
        ],
        if (_externalFeedbackEnabled) ...[
          if (_inAppFeedbackEnabled) const SizedBox(height: 16),
          Text(
            'External questionnaire',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 6),
          SelectableText(
            widget.externalQuestionnaireUrl ?? 'Questionnaire URL unavailable',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonal(
                onPressed: widget.externalQuestionnaireUrl == null
                    ? null
                    : widget.onOpenExternalQuestionnaire,
                child: const Text('Open questionnaire'),
              ),
              OutlinedButton(
                onPressed: widget.externalQuestionnaireUrl == null
                    ? null
                    : _copyQuestionnaireUrl,
                child: const Text('Copy URL'),
              ),
              OutlinedButton(
                onPressed: widget.onMarkExternalQuestionnaireCompleted,
                child: const Text('Mark completed'),
              ),
              TextButton(
                onPressed: widget.onSkipExternalQuestionnaire,
                child: const Text('Skip'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('Status: ${status?.status.serializedLabel ?? 'not_configured'}'),
        ],
        const SizedBox(height: 12),
      ],
    );
  }

  @override
  void didUpdateWidget(covariant RunSessionCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      _sub.cancel();
      _lastPhaseEndCuePhase = null;
      _last = widget.controller.state;
      _feelingScale = null;
      _feltArousalScale = null;
      _rpeCr10 = null;
      _feedbackTextController.clear();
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

    final cueDue = timedPhases.contains(snap.phase) &&
        snap.remaining.inSeconds == 5 &&
        _lastPhaseEndCuePhase != snap.phase;
    if (cueDue) {
      _lastPhaseEndCuePhase = snap.phase;
    }

    _orchestrateAudio(snap);
    // Audio orchestration outside the pure model
    final audio = widget.audioController;
    Future<void>? silentAudioBeforeCue;
    if (audio != null) {
      switch (snap.phase) {
        case RunSessionPhase.warmup:
          if (widget.controller.config.musicDuringWarmup) {
            unawaited(audio.play());
          } else {
            final pause = audio.pause();
            if (cueDue) {
              silentAudioBeforeCue = pause;
            } else {
              unawaited(pause);
            }
          }
          break;
        case RunSessionPhase.countdown:
          // preserve warmup behavior
          break;
        case RunSessionPhase.targetRun:
          if (snap.condition == StudyCondition.noAudio) {
            final pause = audio.pause();
            if (cueDue) {
              silentAudioBeforeCue = pause;
            } else {
              unawaited(pause);
            }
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
            final pause = audio.pause();
            if (cueDue) {
              silentAudioBeforeCue = pause;
            } else {
              unawaited(pause);
            }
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

    if (cueDue) {
      try {
        await silentAudioBeforeCue;
      } catch (_) {
        // Cue playback is independent from cadence audio; still notify the
        // participant even if pausing the music backend failed.
      }
      unawaited(widget.cueService.playShortCountdownCue());
    }

    if (mounted) setState(() {});
  }

  void _orchestrateAudio(RunSessionStateSnapshot snap) {
    final bool active = switch (snap.phase) {
      RunSessionPhase.warmup => widget.controller.config.musicDuringWarmup,
      RunSessionPhase.countdown => _lastAudioActive,
      RunSessionPhase.targetRun => snap.condition != StudyCondition.noAudio &&
          widget.controller.config.musicDuringTarget,
      RunSessionPhase.cooldown => widget.controller.config.musicDuringCooldown,
      RunSessionPhase.feedback ||
      RunSessionPhase.completed ||
      RunSessionPhase.earlyStopped ||
      RunSessionPhase.setup =>
        false,
    };
    _lastAudioActive = active;
    _applyAudioIntent(
      active && snap.condition != StudyCondition.noAudio
          ? widget.profileSettings.audioOutputMode
          : CadenceAudioOutputMode.off,
    );
  }

  bool _lastAudioActive = false;

  void _applyAudioIntent(CadenceAudioOutputMode mode) {
    final audio = widget.audioController;
    final metronome = widget.metronomeController;
    final wantsAudio = mode.wantsAssetAudio;
    final wantsMetronome = mode.wantsMetronome;

    if (audio != null) {
      unawaited(
        (wantsAudio ? audio.play() : audio.pause()).catchError((error) {
          widget.onAudioWarning
              ?.call('Asset audio state change failed: $error');
        }),
      );
    } else if (wantsAudio) {
      widget.onAudioWarning?.call('Asset audio expected but unavailable.');
    }

    if (metronome != null) {
      unawaited(
        (wantsMetronome ? metronome.play() : metronome.pause()).catchError(
          (error) {
            widget.onAudioWarning?.call(
              'Metronome state change failed: $error',
            );
          },
        ),
      );
    } else if (wantsMetronome) {
      widget.onAudioWarning?.call('Metronome expected but unavailable.');
    }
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
    final zone = widget.profileSettings.targetHeartRateZone;
    final centerBpm = zone
        .targetCenterBpm(
          widget.profileSettings.effectiveMaxHeartRate,
          restingHeartRateBpm: widget.profileSettings.restingHeartRateBpm,
        )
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
            if (snap.phase == RunSessionPhase.setup && !snap.started) ...[
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: widget.onRecordRestingHeartRateSnapshot,
                    icon: const Icon(Icons.favorite_outline),
                    label: const Text('Record resting HR snapshot'),
                  ),
                  Text(
                    widget.restingHeartRateSnapshotLabel ??
                        'Resting HR snapshot: not recorded',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            if (snap.phase == RunSessionPhase.feedback)
              _buildFeedbackControls(context),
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
                    onPressed: _completingSession || !widget.canCompleteSession
                        ? null
                        : _completeSession,
                    child: Text(
                      _completingSession
                          ? 'Continuing...'
                          : 'Continue to Cooldown',
                    ),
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
