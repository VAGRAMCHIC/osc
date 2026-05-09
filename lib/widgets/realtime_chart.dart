// widgets/realtime_chart.dart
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
      final point = dataPoints[i];
      if (point.voltage.isFinite) {
        spots.add(FlSpot(i.toDouble(), point.voltage));
      }
    }

    final voltages = dataPoints.map((p) => p.voltage).toList();
    double minY = voltages.reduce((a, b) => a < b ? a : b);
    double maxY = voltages.reduce((a, b) => a > b ? a : b);
    final yRange = maxY - minY;
    if (yRange > 0) {
      minY -= yRange * 0.05;
      maxY += yRange * 0.05;
    } else {
      minY -= 0.5;
      maxY += 0.5;
    }

    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: true),
        titlesData: FlTitlesData(
          show: true,
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) => Text(
                value.toStringAsFixed(2),
                style: const TextStyle(fontSize: 10),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (value, meta) => Text(
                value.toInt().toString(),
                style: const TextStyle(fontSize: 10),
              ),
            ),
          ),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: true, border: Border.all(color: Colors.grey, width: 1)),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: false,           // <- отключаем сглаживание (ломаная линия)
            color: Colors.lightGreenAccent,
            barWidth: 2,
            belowBarData: BarAreaData(show: true, color: Colors.lightGreen.withOpacity(0.2)),
            dotData: const FlDotData(show: false),
          ),
        ],
        minX: 0,
        maxX: spots.isNotEmpty ? spots.last.x : 100,
        minY: minY,
        maxY: maxY,
      ),
      duration: Duration.zero,         // <- отключаем анимацию (мгновенная отрисовка)
    );
  }
}
