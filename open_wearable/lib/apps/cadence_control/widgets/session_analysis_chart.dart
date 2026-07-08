import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../model/trial_session_analysis.dart';

enum SessionAnalysisChartKind { heartRate, cadence }

class SessionAnalysisChart extends StatelessWidget {
  final TrialSessionAnalysis analysis;
  final SessionAnalysisChartKind kind;
  final Set<String> enabledSeries;
  final double? proposedLow;
  final double? proposedHigh;
  final double? manualTarget;

  const SessionAnalysisChart({
    super.key,
    required this.analysis,
    required this.kind,
    required this.enabledSeries,
    this.proposedLow,
    this.proposedHigh,
    this.manualTarget,
  });

  @override
  Widget build(BuildContext context) {
    final bars = _bars(context);
    final values =
        bars.expand((bar) => bar.spots).where((spot) => !spot.isNull());
    final numericValues = values.map((spot) => spot.y).toList();
    if (numericValues.isEmpty) {
      return const SizedBox(
        height: 240,
        child: Center(child: Text('No usable graph data.')),
      );
    }
    if (proposedLow != null) numericValues.add(proposedLow!);
    if (proposedHigh != null) numericValues.add(proposedHigh!);
    if (manualTarget != null) numericValues.add(manualTarget!);
    final dataMin = numericValues.reduce(min);
    final dataMax = numericValues.reduce(max);
    final padding = max(5.0, (dataMax - dataMin) * .12);
    final maxX = max(1.0, analysis.durationSeconds);

    return SizedBox(
      height: 280,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 18, 6),
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: maxX,
            minY: max(0, dataMin - padding),
            maxY: dataMax + padding,
            lineBarsData: bars,
            lineTouchData: const LineTouchData(enabled: true),
            gridData: const FlGridData(show: true),
            borderData: FlBorderData(show: true),
            titlesData: FlTitlesData(
              topTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(
                axisNameWidget: Text(
                  kind == SessionAnalysisChartKind.heartRate ? 'BPM' : 'SPM',
                ),
                sideTitles:
                    const SideTitles(showTitles: true, reservedSize: 44),
              ),
              bottomTitles: AxisTitles(
                axisNameWidget: const Text('Session time (min)'),
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 32,
                  getTitlesWidget: (value, meta) => SideTitleWidget(
                    meta: meta,
                    child: Text((value / 60).toStringAsFixed(0)),
                  ),
                ),
              ),
            ),
            rangeAnnotations: RangeAnnotations(
              horizontalRangeAnnotations: [
                if (kind == SessionAnalysisChartKind.heartRate &&
                    proposedLow != null &&
                    proposedHigh != null)
                  HorizontalRangeAnnotation(
                    y1: proposedLow!,
                    y2: proposedHigh!,
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: .12),
                  ),
              ],
            ),
            extraLinesData: ExtraLinesData(
              horizontalLines: [
                if (kind == SessionAnalysisChartKind.heartRate &&
                    manualTarget != null)
                  HorizontalLine(
                    y: manualTarget!,
                    color: Theme.of(context).colorScheme.tertiary,
                    strokeWidth: 2,
                    dashArray: [8, 4],
                    label: HorizontalLineLabel(
                        show: true, labelResolver: (_) => 'Manual',),
                  ),
                if (kind == SessionAnalysisChartKind.heartRate &&
                    analysis.recordedTargetLow != null)
                  HorizontalLine(
                    y: analysis.recordedTargetLow!,
                    color: Theme.of(context).colorScheme.outline,
                    strokeWidth: 1,
                    dashArray: [3, 3],
                  ),
                if (kind == SessionAnalysisChartKind.heartRate &&
                    analysis.recordedTargetHigh != null)
                  HorizontalLine(
                    y: analysis.recordedTargetHigh!,
                    color: Theme.of(context).colorScheme.outline,
                    strokeWidth: 1,
                    dashArray: [3, 3],
                  ),
              ],
              verticalLines: _phaseBoundaries(context),
            ),
          ),
          duration: Duration.zero,
        ),
      ),
    );
  }

  List<LineChartBarData> _bars(BuildContext context) {
    final colors = kind == SessionAnalysisChartKind.heartRate
        ? <String, Color>{
            'selected': const Color(0xFFB33A3A),
            'openearable': const Color(0xFFE28A2B),
            'polar': const Color(0xFF3178A8),
          }
        : <String, Color>{
            'selected': const Color(0xFF247A59),
            'openearable': const Color(0xFF65A346),
            'polar': const Color(0xFF3178A8),
          };
    return [
      for (final entry in colors.entries)
        if (enabledSeries.contains(entry.key))
          LineChartBarData(
            spots: _spots(entry.key),
            color: entry.value,
            barWidth: entry.key == 'selected' ? 2.8 : 1.8,
            dotData: const FlDotData(show: false),
            isCurved: false,
          ),
    ];
  }

  List<FlSpot> _spots(String source) {
    final samples = analysis.samples;
    final stride = max(1, (samples.length / 800).ceil());
    final spots = <FlSpot>[];
    var previousHadValue = false;
    for (var index = 0; index < samples.length; index += stride) {
      final sample = samples[index];
      final value = switch ((kind, source)) {
        (SessionAnalysisChartKind.heartRate, 'selected') => sample.selectedHr,
        (SessionAnalysisChartKind.heartRate, 'openearable') =>
          sample.openearableHr,
        (SessionAnalysisChartKind.heartRate, 'polar') => sample.polarHr,
        (SessionAnalysisChartKind.cadence, 'selected') =>
          sample.selectedCadence,
        (SessionAnalysisChartKind.cadence, 'openearable') =>
          sample.cadenceEarable,
        (SessionAnalysisChartKind.cadence, 'polar') => sample.cadencePolar,
        _ => null,
      };
      if (value != null && value.isFinite) {
        spots.add(FlSpot(sample.elapsedSeconds, value));
        previousHadValue = true;
      } else if (previousHadValue) {
        spots.add(FlSpot.nullSpot);
        previousHadValue = false;
      }
    }
    return spots;
  }

  List<VerticalLine> _phaseBoundaries(BuildContext context) {
    final lines = <VerticalLine>[];
    String? previousPhase;
    for (final sample in analysis.samples) {
      if (sample.phase != null &&
          previousPhase != null &&
          sample.phase != previousPhase) {
        lines.add(
          VerticalLine(
            x: sample.elapsedSeconds,
            color: Theme.of(context).colorScheme.outline.withValues(alpha: .5),
            strokeWidth: 1,
            dashArray: [4, 4],
            label: VerticalLineLabel(
              show: true,
              alignment: Alignment.topRight,
              labelResolver: (_) => sample.phase ?? '',
            ),
          ),
        );
      }
      previousPhase = sample.phase ?? previousPhase;
    }
    return lines;
  }
}
