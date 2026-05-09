// widgets/realtime_chart_fixed.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:osc/models/data_point.dart';

class RealtimeChartFixed extends StatelessWidget {
  final List<DataPoint> dataPoints;
  final double windowSeconds;
  final double minVoltage;
  final double maxVoltage;

  const RealtimeChartFixed({
    super.key,
    required this.dataPoints,
    required this.windowSeconds,
    this.minVoltage = -5.0,
    this.maxVoltage = 5.0,
  });

  @override
  Widget build(BuildContext context) {
    if (dataPoints.isEmpty) {
      return const Center(child: Text('Нет данных'));
    }

    final double currentTime = dataPoints.last.timestamp;
    final double leftBound = currentTime - windowSeconds;

    final spots = <FlSpot>[];
    for (final point in dataPoints) {
      if (point.timestamp >= leftBound && point.timestamp <= currentTime) {
        final x = point.timestamp - leftBound;
        spots.add(FlSpot(x, point.voltage));
      }
    }

    if (spots.length < 5 && dataPoints.length >= 5) {
      final fallbackSpots = <FlSpot>[];
      final start = dataPoints.length > 200 ? dataPoints.length - 200 : 0;
      for (int i = start; i < dataPoints.length; i++) {
        fallbackSpots.add(FlSpot((i - start).toDouble(), dataPoints[i].voltage));
      }
      return LineChart(
        LineChartData(
          gridData: const FlGridData(show: true),
          titlesData: FlTitlesData(
            show: true,
            leftTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 40,
                getTitlesWidget: (value, meta) => Text(value.toStringAsFixed(1), style: const TextStyle(fontSize: 10)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 30,
                getTitlesWidget: (value, meta) => Text(value.toInt().toString(), style: const TextStyle(fontSize: 10)),
              ),
            ),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: true, border: Border.all(color: Colors.grey, width: 1)),
          lineBarsData: [
            LineChartBarData(
              spots: fallbackSpots,
              isCurved: false,
              color: Colors.greenAccent,
              barWidth: 2,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(show: true, color: Colors.green.withOpacity(0.1)),
            ),
          ],
          minX: 0,
          maxX: fallbackSpots.isNotEmpty ? fallbackSpots.last.x : 100,
          minY: minVoltage,
          maxY: maxVoltage,
        ),
        duration: Duration.zero,
      );
    }

    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: true),
        titlesData: FlTitlesData(
          show: true,
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 40,
              getTitlesWidget: (value, meta) => Text(value.toStringAsFixed(1), style: const TextStyle(fontSize: 10)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 30,
              getTitlesWidget: (value, meta) => Text(value.toStringAsFixed(1), style: const TextStyle(fontSize: 10)),
            ),
          ),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: true, border: Border.all(color: Colors.grey, width: 1)),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: false,
            color: Colors.greenAccent,
            barWidth: 2,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(show: true, color: Colors.green.withOpacity(0.1)),
          ),
        ],
        minX: 0,
        maxX: windowSeconds,
        minY: minVoltage,
        maxY: maxVoltage,
      ),
      duration: Duration.zero,
    );
  }
}
