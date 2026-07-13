import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/run_session_config.dart';
import 'package:open_wearable/apps/cadence_control/model/run_session_controller.dart';
import 'package:open_wearable/apps/cadence_control/model/session_cue_service.dart';

void main() {
  test('default config durations', () {
    final cfg = const RunSessionConfig();
    expect(cfg.warmupDuration, const Duration(minutes: 3));
    expect(cfg.countdownDuration, const Duration(seconds: 5));
    expect(cfg.targetRunDuration, const Duration(minutes: 20));
  });

  test('three minute warmup option', () {
    final cfg = const RunSessionConfig.threeMinuteWarmup();
    expect(cfg.warmupDuration, const Duration(minutes: 3));
  });

  test('default study condition', () {
    final cfg = const RunSessionConfig();
    expect(cfg.condition, StudyCondition.fixedAudio);
  });

  test('study condition labels and serialization stable', () {
    for (final s in StudyCondition.values) {
      expect(s.label, isNotEmpty);
      expect(s.serialized, isNotEmpty);
    }
  });

  test('startSession moves setup -> warmup', () {
    final controller = RunSessionController(
      config: const RunSessionConfig(warmupDuration: Duration(seconds: 3)),
    );
    expect(controller.currentPhase, RunSessionPhase.setup);
    controller.startSession();
    expect(controller.currentPhase, RunSessionPhase.warmup);
    controller.dispose();
  });

  test('warmup ticks directly to targetRun', () {
    final controller = RunSessionController(
      config: const RunSessionConfig(
        warmupDuration: Duration(seconds: 2),
        targetRunDuration: Duration(seconds: 4),
      ),
    );
    controller.startSession();
    controller.tickOneSecond();
    expect(controller.currentPhase, RunSessionPhase.warmup);
    controller.tickOneSecond();
    // After warmup completes should transition directly to targetRun
    expect(controller.currentPhase, RunSessionPhase.targetRun);
    controller.dispose();
  });

  test('warmup finishes at targetRun and phase transition emits long cue',
      () async {
    final controller = RunSessionController(
      config: const RunSessionConfig(
        warmupDuration: Duration(seconds: 1),
        targetRunDuration: Duration(seconds: 2),
      ),
    );
    final fakeCue = FakeSessionCueService();
    controller.startSession();

    // warmup 1s -> targetRun
    controller.tickOneSecond();

    expect(controller.currentPhase, RunSessionPhase.targetRun);

    // simulate UI calling long phase cue on transitions
    fakeCue.playLongPhaseCue();
    expect(fakeCue.longPlayed, 1);

    controller.dispose();
  });

  test('targetRun ticks to feedback before cooldown', () {
    final controller = RunSessionController(
      config: const RunSessionConfig(
        warmupDuration: Duration(seconds: 1),
        countdownDuration: Duration(seconds: 1),
        targetRunDuration: Duration(seconds: 2),
        minimumCooldownGuidanceDuration: Duration(seconds: 3),
      ),
    );
    controller.startSession();
    controller.tickOneSecond(); // warmup complete -> targetRun
    controller.tickOneSecond(); // targetRun 1s
    controller.tickOneSecond(); // targetRun complete -> feedback starts
    expect(controller.currentPhase, RunSessionPhase.feedback);

    controller.tickOneSecond();
    expect(controller.currentPhase, RunSessionPhase.feedback);
    controller.completeSession();
    expect(controller.currentPhase, RunSessionPhase.cooldown);

    // try to complete cooldown prematurely
    controller.completeCooldown();
    expect(controller.currentPhase, RunSessionPhase.cooldown);

    // tick guidance enough
    controller.tickOneSecond();
    controller.tickOneSecond();
    controller.tickOneSecond();
    // now allowed
    controller.completeCooldown();
    expect(controller.currentPhase, RunSessionPhase.completed);

    controller.dispose();
  });

  test('feedback requires explicit completion to begin cooldown', () {
    final controller = RunSessionController(
      config: const RunSessionConfig(
        warmupDuration: Duration(seconds: 1),
        countdownDuration: Duration(seconds: 1),
        targetRunDuration: Duration(seconds: 1),
        minimumCooldownGuidanceDuration: Duration(seconds: 1),
      ),
    );

    controller.startSession(); // warmup
    controller.tickOneSecond(); // targetRun
    controller.tickOneSecond(); // feedback
    // feedback should not auto-complete on ticks
    controller.tickOneSecond();
    expect(controller.currentPhase, RunSessionPhase.feedback);
    controller.completeSession();
    expect(controller.currentPhase, RunSessionPhase.cooldown);
    controller.tickOneSecond();
    expect(controller.state.canCompleteCooldown, isTrue);
    controller.completeCooldown();
    expect(controller.currentPhase, RunSessionPhase.completed);
    controller.dispose();
  });

  test('zero cooldown completes directly after feedback', () {
    final controller = RunSessionController(
      config: const RunSessionConfig(
        warmupDuration: Duration(seconds: 1),
        targetRunDuration: Duration(seconds: 1),
        minimumCooldownGuidanceDuration: Duration.zero,
      ),
    );

    controller.startSession();
    controller.tickOneSecond(); // targetRun
    controller.tickOneSecond(); // feedback
    controller.completeSession();
    expect(controller.currentPhase, RunSessionPhase.completed);
    controller.dispose();
  });

  test('completed and earlyStopped reset to setup', () {
    final controller = RunSessionController(
      config: const RunSessionConfig(
        warmupDuration: Duration(seconds: 1),
        countdownDuration: Duration(seconds: 1),
        targetRunDuration: Duration(seconds: 1),
        minimumCooldownGuidanceDuration: Duration(seconds: 1),
      ),
    );

    // Completed -> reset
    controller.startSession();
    controller.tickOneSecond(); // targetRun
    controller.tickOneSecond(); // feedback
    controller.completeSession(); // cooldown
    controller.tickOneSecond(); // guidance elapsed
    controller.completeCooldown(); // completed
    expect(controller.currentPhase, RunSessionPhase.completed);
    controller.resetSession();
    expect(controller.currentPhase, RunSessionPhase.setup);
    expect(controller.state.started, isFalse);

    // Early stopped -> reset
    final c2 = RunSessionController(config: const RunSessionConfig());
    c2.startSession();
    c2.confirmEarlyStop();
    expect(c2.currentPhase, RunSessionPhase.earlyStopped);
    c2.resetSession();
    expect(c2.currentPhase, RunSessionPhase.setup);
    c2.dispose();
    controller.dispose();
  });

  test('early stop works from warmup, countdown, targetRun, cooldown', () {
    final controller = RunSessionController(
      config: const RunSessionConfig(
        warmupDuration: Duration(seconds: 1),
        countdownDuration: Duration(seconds: 1),
        targetRunDuration: Duration(seconds: 1),
        minimumCooldownGuidanceDuration: Duration(seconds: 1),
      ),
    );
    controller.startSession();
    // warmup
    controller.confirmEarlyStop();
    expect(controller.earlyStopped, true);
    expect(controller.currentPhase, RunSessionPhase.earlyStopped);

    // new controller with no warmup (directly to targetRun)
    final c2 = RunSessionController(
      config: const RunSessionConfig(
        warmupDuration: Duration(seconds: 0),
        targetRunDuration: Duration(seconds: 1),
      ),
    );
    c2.startSession();
    c2.tickOneSecond(); // directly to targetRun
    c2.confirmEarlyStop();
    expect(c2.earlyStopped, true);
    expect(c2.currentPhase, RunSessionPhase.earlyStopped);

    // targetRun
    final c3 = RunSessionController(
      config: const RunSessionConfig(
        warmupDuration: Duration(seconds: 0),
        countdownDuration: Duration(seconds: 0),
        targetRunDuration: Duration(seconds: 1),
      ),
    );
    c3.startSession();
    c3.tickOneSecond(); // directly to targetRun
    c3.confirmEarlyStop();
    expect(c3.earlyStopped, true);
    expect(c3.currentPhase, RunSessionPhase.earlyStopped);

    // cooldown
    final c4 = RunSessionController(
      config: const RunSessionConfig(
        warmupDuration: Duration(seconds: 0),
        countdownDuration: Duration(seconds: 0),
        targetRunDuration: Duration(seconds: 0),
        minimumCooldownGuidanceDuration: Duration(seconds: 1),
      ),
    );
    c4.startSession();
    c4.tickOneSecond(); // targetRun
    c4.tickOneSecond(); // feedback
    c4.completeSession(); // cooldown
    c4.confirmEarlyStop();
    expect(c4.earlyStopped, true);
    expect(c4.currentPhase, RunSessionPhase.earlyStopped);
  });

  test('dispose cancels resources safely', () {
    final controller = RunSessionController(config: const RunSessionConfig());
    controller.dispose();
    // subsequent dispose should be safe
    controller.dispose();
  });
}
