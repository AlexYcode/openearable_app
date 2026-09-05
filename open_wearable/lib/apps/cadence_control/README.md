# Cadence Control

Cadence Control is a Flutter app module for running studies and training sessions with real-time running-cadence feedback. It combines OpenEarable motion and PPG sensors with optional Polar heart-rate data, synchronized music, a metronome, adaptive tempo control, and structured trial recording.

The module is designed for two related use cases:

- **Live cadence control**: estimate steps per minute and provide audio cues while running.
- **Reproducible trials**: configure participant and session metadata, record synchronized sensor and controller data, collect feedback, and export files for analysis.

## Features

### Real-time sensing and cadence estimation

- Reads OpenEarable accelerometer and gyroscope streams for motion-based cadence estimation.
- Supports the legacy detector and the optimized earable-IMU jerk detector.
- Uses activity and periodicity checks, peak/autocorrelation agreement, median smoothing, and EMA smoothing to produce a `CadenceReading` with quality information.
- Displays cadence, heart rate, signal quality, detector status, and session state in the tracker UI.
- Processes OpenEarable PPG through filtering and heart-rate processing for an additional HR source.

### Dual heart-rate support

- Accepts heart rate from OpenEarable and an optional Polar companion wearable.
- Selects a controller HR source using configurable priority and fallback rules.
- Rejects stale or invalid readings and applies source-switch hysteresis to avoid rapid changes.
- Exposes both the selected controller value and the raw source streams for recording and analysis.

### Audio and haptic-like pacing cues

- Includes a catalog of bundled music tracks grouped by base tempo: 100, 120, 140, 160, 180, and 200 BPM.
- Adjusts playback speed to reach an effective target BPM while preserving the selected track.
- Supports fixed audio, no audio, adaptive continuous, and adaptive jump study conditions.
- Provides a standalone metronome with configurable main and accent click assets, volume, time signature, and beat mapping.
- Supports app controls, media controls, and earable button controls for play/pause, track navigation, and tempo changes.
- Uses countdown cue audio for session transitions.

### Adaptive tempo control

- Uses heart-rate zone, HR trend, cadence, warmup cadence, and comfort limits to decide whether tempo should increase, decrease, or hold.
- The default controller is conservative-gated: it waits for settling and non-response windows before making further changes.
- Continuous adaptation makes small periodic changes; jump adaptation makes larger, less frequent changes.
- Clamps effective music tempo to configured minimum and maximum BPM values and to a comfort range around warmup cadence.
- Provides an optional adaptive-debug view for inspecting controller decisions.

### Structured run sessions

Sessions move through explicit phases:

`setup -> warmup -> countdown -> targetRun -> cooldown -> feedback -> completed`

A session can also end as `earlyStopped`. Warmup, countdown, target-run, cooldown guidance, audio behavior, and adaptation behavior are configurable. Debug session mode uses short durations for development and widget tests.

### Trial recording and analysis

- Creates a separate directory for each participant session.
- Records participant reference and session metadata as formatted JSON.
- Streams derived timeline samples, adaptive decisions, and metronome events to CSV files.
- Records raw OpenEarable PPG, accelerometer, and gyroscope data when available.
- Records raw Polar heart-rate/RR and accelerometer data when available.
- Optionally records interview audio after consent and stores its metadata in the session metadata file.
- Supports in-app and external questionnaire feedback, including SoSciSurvey URL generation.
- Reads completed trial CSV files and produces session summaries and analysis timelines for the analysis screen.

## Project Structure

The module lives under `lib/apps/cadence_control/`:

```text
cadence_control/
+-- assets/
|   +-- audiofiles/                 Bundled music and countdown cues
|   `-- metronome/                  Main and accent metronome clicks
+-- model/
|   +-- cadence_detector.dart       Detector interface and shared contracts
|   +-- cadence_detector_mode.dart  Available detector implementations
|   +-- cadence_estimator.dart      Cadence windowing and quality estimation
|   +-- cadence_estimator_config.dart
|   +-- msptd_fast_v2_detector.dart Legacy/alternative signal detector
|   +-- optimized_earable_jerk_cadence_detector.dart
|   +-- ppg_filter.dart              OpenEarable PPG filtering and HR input
|   +-- open_ring_classic_heart_processor.dart
|   +-- band_pass_filter.dart
|   +-- high_pass_filter.dart
|   +-- dual_hr_service.dart         HR source selection and fallback
|   +-- heart_rate_reading.dart
|   +-- selected_heart_rate_reading.dart
|   +-- hr_source_policy.dart
|   +-- controller_hr_source_priority.dart
|   +-- heart_rate_zone.dart          Target-zone calculation and labels
|   +-- cadence_profile_settings.dart Participant and study settings
|   +-- run_session_config.dart       Session phases and timing
|   +-- run_session_controller.dart   Session state machine
|   +-- adaptive_tempo_config.dart
|   +-- adaptive_tempo_input.dart
|   +-- adaptive_tempo_decision.dart
|   +-- adaptive_tempo_controller.dart
|   +-- audio_track.dart               Track model and catalog
|   +-- audio_controller.dart          Track selection and playback speed
|   +-- audio_playback_service.dart    Playback backend integration
|   +-- cadence_audio_settings.dart    Music/metronome output settings
|   +-- metronome_controller.dart
|   +-- beat_generator_service.dart
|   +-- cadence_media_handler.dart     Platform media controls
|   +-- cadence_media_control_policy.dart
|   +-- earable_button_control_policy.dart
|   +-- session_cue_service.dart       Countdown and phase cues
|   +-- trial_recorder_service.dart    Recording lifecycle and streams
|   +-- trial_file_writer.dart          JSON/CSV session layout and writes
|   +-- trial_recording_state.dart
|   +-- trial_session_metadata.dart
|   +-- trial_session_id.dart
|   +-- trial_participant_ref.dart
|   +-- trial_derived_timeline_sample.dart
|   +-- trial_adaptation_event.dart
|   +-- trial_metronome_event.dart
|   +-- trial_csv_reader.dart
|   +-- trial_csv_utils.dart
|   +-- trial_session_analysis_service.dart
|   +-- trial_session_analysis.dart
|   +-- trial_session_summary.dart
|   +-- trial_feedback.dart
|   +-- trial_feedback_mode.dart
|   +-- trial_external_questionnaire_config.dart
|   +-- trial_external_questionnaire_status.dart
|   +-- interview_audio_recorder.dart
|   +-- record_interview_audio_recorder.dart
|   `-- trial_interview_audio_metadata.dart
`-- widgets/
    +-- cadence_tracker_page.dart     Main live tracking screen
    +-- cadence_settings_page.dart    Profile and session settings
    +-- run_session_card.dart         Session controls and status
    +-- beating_heart.dart             Heart-rate visualization
    +-- rowling_chart.dart              Cadence/rowing-style chart
    +-- session_analysis_page.dart     Recorded-session analysis UI
    `-- session_analysis_chart.dart
```

The feature is registered in the app's Apps page and is opened through `CadenceControlPage`. The page receives the connected OpenEarable, optional Polar wearable, and sensor handles, then owns the lifecycle of the sensing, audio, session, and recording services.

## Core Components

### `CadenceControlPage`

The orchestration layer for the feature. It initializes sensor streams, chooses the cadence detector, creates the dual-HR service, coordinates audio and metronome playback, ticks the run-session state machine, updates the UI, and disposes subscriptions when the page closes.

### `CadenceEstimator` and detectors

`CadenceEstimator` maintains the analysis window and converts motion samples into smoothed cadence readings. `CadenceDetectorMode` selects the legacy detector or `OptimizedEarableJerkCadenceDetector`. `MsptdFastV2Detector` remains available for detector-specific processing and comparison.

### `DualHrService`

Combines OpenEarable and Polar readings. The configured `ControllerHrSourcePriority` can prefer Polar, prefer OpenEarable, use only one source, or select the best available source. Source eligibility includes freshness and, for OpenEarable, signal quality.

### `AudioController`, `MetronomeController`, and `BeatGeneratorService`

These components separate music selection, playback speed, metronome timing, and beat-pattern generation. `AudioTrackCatalog` contains 16 bundled tracks. The effective music BPM is calculated from a track's base BPM and playback speed.

### `AdaptiveTempoController`

Consumes the selected HR, target zone, measured cadence, warmup baseline, and audio state. It returns an `AdaptiveTempoDecision` describing the action, reason, target tempo, and whether a change should be applied.

### `RunSessionController`

Owns the deterministic session phase transitions and timing. The UI supplies sensor and playback observations, while this controller emits state snapshots that can be rendered and recorded.

### `TrialRecorderService` and `TrialFileWriter`

`TrialRecorderService` validates recording lifecycle operations and maintains in-memory counts and state. `TrialFileWriter` creates the on-disk layout and appends RFC-4180-compatible CSV rows.

## Configuration and Options

Settings are represented by immutable `CadenceProfileSettings` and edited in `CadenceSettingsPage`.

### Participant and physiology

- Participant ID, age, gender, height, weight, and weekly running distance.
- Running frequency category: once/week, 2-3 times/week, 4-5 times/week, or more than 5 times/week.
- Optional resting HR and measured maximum HR, including the measurement source.
- Target HR entered manually or derived from the selected heart-rate zone.
- Optional weather, ambient temperature, wind speed, and running surface metadata.
- Whether the participant usually runs with music.

If maximum HR is not entered, the profile can use a Tanaka estimate. An entered value takes precedence over the estimate.

### Cadence and adaptive control

- Detector mode: legacy or optimized earable IMU.
- Manual tempo step, defaulting to 3 BPM.
- Adaptive method: conservative gated, PID experimental, or dynamic optimizer experimental.
- HR smoothing window and outside-zone margin.
- Continuous and jump step percentages.
- Settling gate duration and comfort clamp percentage.
- Adaptive debug visibility.
- Whether adaptation is allowed during cooldown.
- Heart-rate source priority for the controller.

Important low-level cadence estimator defaults are:

| Option | Default |
| --- | ---: |
| Analysis window | 10 seconds |
| Re-evaluation interval | 1 second |
| Cadence range | 50-230 SPM |
| Band-pass range | 0.7-4.2 Hz |
| Preferred/fallback sample rate | 50/25 Hz |
| Minimum activity level | 0.05 |
| Minimum periodicity score | 0.4 |
| Maximum peak agreement error | 15 SPM |
| Smoothing window | 5 seconds |
| EMA alpha | 0.2 |

The default adaptive configuration uses a 25-second HR smoothing/trend window, 5 BPM outside-zone margin, 1% continuous changes every 10 seconds, 6% jumps every 60 seconds, a 30-second settling gate, a 60-second non-response window, and effective music limits of 90-200 BPM. Cooldown adaptation and manual override are disabled by default.

### Session and audio

The profile defaults used by the app are:

- Warmup: 180 seconds.
- Target run: 900 seconds (15 minutes).
- Cooldown guidance: 60 seconds.
- Study condition: no audio.
- Music during warmup/cooldown: disabled.
- Audio output: bundled asset audio only.
- Asset volume: 100%.
- Metronome volume: 50%.
- Metronome time signature: 2.
- Default metronome assets: `click_main.wav` and `click_accent.wav`.
- Metronome tick logging: enabled.

The reusable `RunSessionConfig` constructor has a 20-minute target-run default. The app overrides this with the profile setting above; tests and integrations that instantiate `RunSessionConfig` directly should choose their duration explicitly.

Available study conditions are `noAudio`, `fixedAudio`, `adaptiveContinuous`, and `adaptiveJump`. Production duration pickers expose warmups from 2-5 minutes, target runs from 5-30 minutes, and configurable cooldown guidance including zero seconds.

### Recording and feedback

- Recording location: platform default, app documents, or temporary directory.
- Feedback: in-app, external questionnaire, or both.
- External questionnaire provider/configuration, with SoSciSurvey as the default provider.
- Interview audio recording enabled by default, subject to participant consent.

A recording is stored below `cadence_control_recordings/<session-id>/`:

```text
participant_ref.json
session_metadata.json
derived_timeline.csv
adaptation_events.csv
metronome_events.csv
summary.csv
raw/
├── openearable_accelerometer.csv
├── openearable_gyroscope.csv
├── openearable_ppg.csv
├── polar_hr_rr.csv
└── polar_accelerometer.csv
```

Raw files are created with headers even when a particular sensor stream is unavailable, which makes downstream analysis easier to automate.

## Setup and Running

From the Flutter package directory:

```bash
cd open_wearable
flutter pub get
flutter run
```

The module depends on the OpenEarable Flutter package, BLE support, audio playback packages, `path_provider`, `record`, `file_picker`, `share_plus`, and `url_launcher`. A connected OpenEarable is needed for live sensor data. Polar functionality requires an optional compatible companion wearable.

## Testing

Cadence Control has unit and widget coverage under `test/apps/cadence_control/`:

- Cadence estimator configuration and signal processing.
- Legacy and optimized cadence detector behavior.
- PPG filtering and heart-rate zones.
- Dual-HR source selection, staleness, quality, and fallback behavior.
- Audio tracks, playback selection, metronome patterns, and media-control policy.
- Adaptive tempo decisions.
- Run-session defaults and state transitions.
- Trial metadata, IDs, CSV parsing/writing, recording lifecycle, questionnaire URLs, feedback, and interview-audio metadata.
- Run-session card rendering and mixed audio-mode interactions.

Run the module tests with:

```bash
flutter test test/apps/cadence_control
```

For static analysis, run:

```bash
flutter analyze
```

Most signal-processing and controller tests use deterministic synthetic streams or fake audio backends. Device-specific BLE, audio-session, background playback, permissions, and filesystem behavior still require validation on target platforms.

## Limitations

### Sensor and signal quality

- Cadence quality depends on earable placement, motion visibility, sample rate, and sensor availability.
- The optimized detector is tuned for OpenEarable motion data and should not be assumed to generalize to wrist, chest, or other form factors without validation.
- PPG-derived heart rate can be affected by fit, motion artifacts, and optical contact.
- HR source selection can hold or drop a value when both sources are stale or fail quality checks; downstream controllers should handle missing HR explicitly.

### Adaptive control

- Adaptive tempo is experimental and should not be treated as medical advice or as a guarantee of a safe training intensity.
- HR zone accuracy depends on participant data and the selected maximum-HR method.
- The conservative controller deliberately responds slowly. Large physiological changes may therefore take time to affect audio tempo.
- PID and dynamic optimizer methods are exposed as experimental options and need broader field validation.
- Current comfort and effective-BPM clamps limit adaptation, but they do not replace supervision or individualized training guidance.

### Audio and platform behavior

- Effective BPM depends on the audio backend's supported playback-speed range and track quality at altered speeds.
- Audio focus, Bluetooth routing, media controls, background playback, and metronome timing can vary by Android/iOS version and device.
- Bundled audio assets include third-party attribution metadata in `audio_track.dart`; distribution should preserve the applicable licenses and credits.

### Trial recording and analysis

- Recording is append-oriented and writes files during the session; interrupted processes may leave an incomplete trial that needs review.
- Raw data availability depends on which sensor streams were connected and authorized.
- Interview audio requires explicit consent and platform recording permissions.
- External questionnaire completion is outside the app's control and may require network access.
- The analysis service expects the module's exported CSV schema; schema changes require coordinated updates to readers and downstream analysis.

### Validation scope

- Automated tests cover algorithms, state machines, serialization, and selected widgets, but not every hardware/audio integration path.
- Thresholds, detector quality scores, adaptive behavior, and HR-source policies should be evaluated against synchronized ground truth before research or production use.
- The module has no clinical validation and must not be used for diagnosis or emergency decisions.

## Related Documentation

- App-level setup and architecture: [`../../../docs/README.md`](../../../docs/README.md)
- Feature source: this directory's `model/` and `widgets/` folders
- Feature tests: [`../../../test/apps/cadence_control/`](../../../test/apps/cadence_control/)
