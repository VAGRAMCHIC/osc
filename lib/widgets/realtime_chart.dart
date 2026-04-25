import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:osc/models/data_point.dart';

class RealtimeChart extends StatelessWidget {
  final List<DataPoint> dataPoints;

  const RealtimeChart({super.key, required this.dataPoints});

  @override
  Widget build(BuildContext context) {
    if (dataPoints.isEmpty) {
      return const Center(child: Text('Нет данных. Подключитесь к серверу.'));
    }

    final spots = <FlSpot>[];
    for (int i = 0; i < dataPoints.length; i++) {
      spots.add(FlSpot(i.toDouble(), dataPoints[i].voltage));
    }

    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: true),
        titlesData: const FlTitlesData(
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40)),
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: true),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: Colors.lightGreenAccent,
            barWidth: 2,
            belowBarData: BarAreaData(show: true, color: Colors.lightGreen.withOpacity(0.2)),
            dotData: const FlDotData(show: false),
          ),
        ],
        minY: -6.0,
        maxY: 6.0,
      ),
    );
  }
}
