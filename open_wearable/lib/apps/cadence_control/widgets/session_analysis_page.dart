import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../model/cadence_profile_settings.dart';
import '../model/heart_rate_zone.dart';
import '../model/trial_session_analysis.dart';
import '../model/trial_session_analysis_service.dart';
import 'session_analysis_chart.dart';

class SessionAnalysisSelection {
  final HeartRateZone zone;
  final int? manualTargetHeartRateBpm;

  const SessionAnalysisSelection({
    required this.zone,
    this.manualTargetHeartRateBpm,
  });
}

class SessionAnalysisPage extends StatefulWidget {
  final Directory baseDirectory;
  final CadenceProfileSettings profileSettings;

  const SessionAnalysisPage({
    super.key,
    required this.baseDirectory,
    required this.profileSettings,
  });

  @override
  State<SessionAnalysisPage> createState() => _SessionAnalysisPageState();
}

class _SessionAnalysisPageState extends State<SessionAnalysisPage> {
  final _service = TrialSessionAnalysisService();
  final _manualTargetController = TextEditingController();
  List<TrialSessionDescriptor> _sessions = const [];
  TrialSessionDescriptor? _selectedDescriptor;
  TrialSessionAnalysis? _analysis;
  bool _currentParticipantOnly = true;
  bool _loading = true;
  String? _error;
  late HeartRateZone _proposedZone;
  final Set<String> _hrSeries = {'selected', 'openearable', 'polar'};
  final Set<String> _cadenceSeries = {'selected', 'openearable', 'polar'};

  @override
  void initState() {
    super.initState();
    _proposedZone = widget.profileSettings.targetHeartRateZone;
    _manualTargetController.text =
        widget.profileSettings.manualTargetHeartRateBpm?.toString() ?? '';
    _refreshSessions();
  }

  @override
  void dispose() {
    _manualTargetController.dispose();
    super.dispose();
  }

  Future<void> _refreshSessions() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final sessions = await _service.discoverSessions(
        baseDirectory: widget.baseDirectory,
        participantId: _currentParticipantOnly
            ? widget.profileSettings.participantId
            : null,
      );
      if (!mounted) return;
      setState(() {
        _sessions = sessions;
        _loading = false;
      });
      if (sessions.isNotEmpty) await _selectSession(sessions.first);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _selectSession(TrialSessionDescriptor descriptor) async {
    setState(() {
      _selectedDescriptor = descriptor;
      _analysis = null;
      _loading = true;
      _error = null;
    });
    try {
      final analysis =
          await _service.loadSession(Directory(descriptor.directoryPath));
      if (!mounted) return;
      setState(() {
        _analysis = analysis;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _pickFolder() async {
    final path = await FilePicker.getDirectoryPath(
      dialogTitle: 'Select cadence-control session folder',
    );
    if (path == null || !mounted) return;
    try {
      final descriptor = await _service.readDescriptor(Directory(path));
      if (!mounted) return;
      setState(() {
        _sessions = [
          descriptor,
          ..._sessions
              .where((item) => item.directoryPath != descriptor.directoryPath),
        ];
      });
      await _selectSession(descriptor);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not open session folder: $error');
    }
  }

  Future<void> _apply() async {
    final analysis = _analysis;
    if (analysis == null) return;
    if (analysis.descriptor.participantId !=
        widget.profileSettings.participantId) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Different participant'),
          content: Text(
            'This session belongs to ${analysis.descriptor.participantId}, not '
            '${widget.profileSettings.participantId}. Apply the target anyway?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Apply anyway'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    Navigator.of(context).pop(
      SessionAnalysisSelection(
        zone: _proposedZone,
        manualTargetHeartRateBpm:
            int.tryParse(_manualTargetController.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final analysis = _analysis;
    final effectiveHrMax = widget.profileSettings.effectiveMaxHeartRate;
    final restingHeartRateBpm = widget.profileSettings.restingHeartRateBpm;
    final proposedLow = _proposedZone.lowerBpmBound(
      effectiveHrMax,
      restingHeartRateBpm: restingHeartRateBpm,
    );
    final proposedHigh = _proposedZone.upperBpmBound(
          effectiveHrMax,
          restingHeartRateBpm: restingHeartRateBpm,
        ) ??
        effectiveHrMax.toDouble();
    final proposedCenter = _proposedZone.targetCenterBpm(
      effectiveHrMax,
      restingHeartRateBpm: restingHeartRateBpm,
    );
    final manualTarget = int.tryParse(_manualTargetController.text.trim());

    return Scaffold(
      appBar: AppBar(title: const Text('Session Analysis')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: true,
                        label: Text('Current participant'),
                      ),
                      ButtonSegment(
                        value: false,
                        label: Text('All participants'),
                      ),
                    ],
                    selected: {_currentParticipantOnly},
                    onSelectionChanged: (selection) {
                      _currentParticipantOnly = selection.first;
                      _refreshSessions();
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<TrialSessionDescriptor>(
                    initialValue: _sessions.contains(_selectedDescriptor)
                        ? _selectedDescriptor
                        : null,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Session recording'),
                    items: _sessions
                        .map(
                          (session) => DropdownMenuItem(
                            value: session,
                            child: Text(
                              '${_date(session.startedAtUtc)} · ${session.participantId} · ${session.condition ?? 'unknown'}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) _selectSession(value);
                    },
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _pickFolder,
                    icon: const Icon(Icons.folder_open),
                    label: const Text('Choose another session folder'),
                  ),
                ],
              ),
            ),
          ),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
          if (_error != null)
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(_error!),
              ),
            ),
          if (!_loading && _sessions.isEmpty && _error == null)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No session recordings found in this location.'),
              ),
            ),
          if (analysis != null) ...[
            _sessionOverview(context, analysis),
            _metricsCard(
              context,
              'Target-run metrics',
              analysis.targetRunMetrics,
            ),
            ExpansionTile(
              title: const Text('Whole-session metrics'),
              subtitle: const Text('Includes warmup and cooldown'),
              children: [_metricsTable(context, analysis.wholeSessionMetrics)],
            ),
            _graphCard(
              context,
              title: 'Heart rate over session time',
              series: _hrSeries,
              onToggle: (source, value) => setState(() {
                value ? _hrSeries.add(source) : _hrSeries.remove(source);
              }),
              chart: SessionAnalysisChart(
                analysis: analysis,
                kind: SessionAnalysisChartKind.heartRate,
                enabledSeries: _hrSeries,
                proposedLow: proposedLow,
                proposedHigh: proposedHigh,
                manualTarget: manualTarget?.toDouble(),
              ),
            ),
            _graphCard(
              context,
              title: 'Cadence over session time',
              series: _cadenceSeries,
              onToggle: (source, value) => setState(() {
                value
                    ? _cadenceSeries.add(source)
                    : _cadenceSeries.remove(source);
              }),
              chart: SessionAnalysisChart(
                analysis: analysis,
                kind: SessionAnalysisChartKind.cadence,
                enabledSeries: _cadenceSeries,
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Target for next session',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<HeartRateZone>(
                      initialValue: _proposedZone,
                      decoration:
                          const InputDecoration(labelText: 'Proposed zone'),
                      items: HeartRateZone.values
                          .map(
                            (zone) => DropdownMenuItem(
                              value: zone,
                              child:
                                  Text('${zone.label} · ${zone.description}'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _proposedZone = value);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _manualTargetController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Manual target BPM override (optional)',
                        helperText:
                            'When entered, this overrides zone-center control.',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Preview: ${proposedLow.round()}–${proposedHigh.round()} BPM; '
                      'center ${proposedCenter.toStringAsFixed(1)} BPM.',
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _apply,
                      icon: const Icon(Icons.check),
                      label: const Text('Apply to next session'),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Research aid only; not medical advice. Historical files are not modified.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sessionOverview(BuildContext context, TrialSessionAnalysis analysis) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Session overview',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text('Participant: ${analysis.descriptor.participantId}'),
            Text('Condition: ${analysis.descriptor.condition ?? 'Unknown'}'),
            Text('Started: ${_date(analysis.descriptor.startedAtUtc)}'),
            Text(
              'Duration: ${(analysis.durationSeconds / 60).toStringAsFixed(1)} min',
            ),
            Text('Samples: ${analysis.samples.length}'),
            for (final entry in analysis.phaseDurationsSeconds.entries)
              Text('${entry.key}: ${entry.value.round()} s'),
            for (final warning in analysis.warnings)
              Text(
                warning,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    );
  }

  Widget _metricsCard(
    BuildContext context,
    String title,
    TrialSessionMetrics metrics,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            _metricsTable(context, metrics),
          ],
        ),
      ),
    );
  }

  Widget _metricsTable(BuildContext context, TrialSessionMetrics metrics) {
    final rows = <(String, TrialMetricStatistics)>[
      ('Selected HR', metrics.selectedHr),
      ('OpenEarable HR', metrics.openearableHr),
      ('Polar HR', metrics.polarHr),
      ('Selected cadence', metrics.selectedCadence),
      ('OpenEarable cadence', metrics.openearableCadence),
      ('Polar cadence', metrics.polarCadence),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Stream')),
          DataColumn(label: Text('Min')),
          DataColumn(label: Text('Mean')),
          DataColumn(label: Text('Max')),
          DataColumn(label: Text('Valid / excluded')),
          DataColumn(label: Text('Raw range')),
        ],
        rows: rows.map((row) {
          final stats = row.$2;
          return DataRow(
            cells: [
              DataCell(Text(row.$1)),
              DataCell(Text(_number(stats.minimum))),
              DataCell(Text(_number(stats.mean))),
              DataCell(Text(_number(stats.maximum))),
              DataCell(Text('${stats.validCount} / ${stats.excludedCount}')),
              DataCell(
                Text(
                  stats.rawMinimum == null
                      ? 'No data'
                      : '${_number(stats.rawMinimum)}–${_number(stats.rawMaximum)}',
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _graphCard(
    BuildContext context, {
    required String title,
    required Set<String> series,
    required void Function(String source, bool value) onToggle,
    required Widget chart,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            Wrap(
              spacing: 8,
              children: ['selected', 'openearable', 'polar']
                  .map(
                    (source) => FilterChip(
                      label: Text(
                        source == 'openearable' ? 'OpenEarable' : source,
                      ),
                      selected: series.contains(source),
                      onSelected: (value) => onToggle(source, value),
                    ),
                  )
                  .toList(),
            ),
            chart,
          ],
        ),
      ),
    );
  }

  static String _number(double? value) =>
      value == null ? 'No usable data' : value.toStringAsFixed(1);
  static String _date(DateTime value) =>
      value.toLocal().toString().split('.').first;
}
