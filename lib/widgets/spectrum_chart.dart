import 'dart:math';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:osc/models/data_point.dart';

class SpectrumChart extends StatefulWidget {
  final List<DataPoint> dataPoints;
  final int bufferSize;
  final double sampleRate;

  const SpectrumChart({
    super.key,
    required this.dataPoints,
    this.bufferSize = 256,
    this.sampleRate = 500.0,
  });

  @override
  State<SpectrumChart> createState() => _SpectrumChartState();
}

class _SpectrumChartState extends State<SpectrumChart> {
  final List<double> _ringBuffer = [];
  List<double> _spectrum = [];
  double _maxFreq = 0.0;

  @override
  void initState() {
    super.initState();
    _updateBuffer();
  }

  @override
  void didUpdateWidget(covariant SpectrumChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dataPoints != widget.dataPoints) {
      _updateBuffer();
    }
  }

  void _updateBuffer() {
    if (widget.dataPoints.isEmpty) return;
    final newVoltages = widget.dataPoints.map((p) => p.voltage).toList();
    _ringBuffer.addAll(newVoltages);
    if (_ringBuffer.length > widget.bufferSize) {
      _ringBuffer.removeRange(0, _ringBuffer.length - widget.bufferSize);
    }
    if (_ringBuffer.length >= widget.bufferSize) {
      _computeSpectrum();
    } else {
      setState(() => _spectrum = []);
    }
  }

  void _fft(List<double> real, List<double> imag) {
    final n = real.length;
    if (n <= 1) return;
    int j = 0;
    for (int i = 1; i < n; i++) {
      int bit = n >> 1;
      while (j >= bit) {
        j -= bit;
        bit >>= 1;
      }
      j += bit;
      if (i < j) {
        final tr = real[i];
        final ti = imag[i];
        real[i] = real[j];
        imag[i] = imag[j];
        real[j] = tr;
        imag[j] = ti;
      }
    }
    for (int len = 2; len <= n; len <<= 1) {
      final ang = -2 * pi / len;
      final wlenr = cos(ang);
      final wleni = sin(ang);
      for (int i = 0; i < n; i += len) {
        double wr = 1.0;
        double wi = 0.0;
        for (int j = 0; j < len ~/ 2; j++) {
          final ur = real[i + j];
          final ui = imag[i + j];
          final vr = real[i + j + len ~/ 2] * wr - imag[i + j + len ~/ 2] * wi;
          final vi = real[i + j + len ~/ 2] * wi + imag[i + j + len ~/ 2] * wr;
          real[i + j] = ur + vr;
          imag[i + j] = ui + vi;
          real[i + j + len ~/ 2] = ur - vr;
          imag[i + j + len ~/ 2] = ui - vi;
          final newWr = wr * wlenr - wi * wleni;
          final newWi = wr * wleni + wi * wlenr;
          wr = newWr;
          wi = newWi;
        }
      }
    }
  }

  void _computeSpectrum() {
    final samples = _ringBuffer.sublist(_ringBuffer.length - widget.bufferSize);
    final real = List<double>.filled(widget.bufferSize, 0.0);
    final imag = List<double>.filled(widget.bufferSize, 0.0);
    for (int i = 0; i < widget.bufferSize; i++) {
      final window = 0.5 * (1 - cos(2 * pi * i / (widget.bufferSize - 1)));
      real[i] = samples[i] * window;
      imag[i] = 0.0;
    }
    _fft(real, imag);
    final half = widget.bufferSize ~/ 2;
    final magnitudes = List<double>.filled(half, 0.0);
    for (int i = 0; i < half; i++) {
      double mag = sqrt(real[i] * real[i] + imag[i] * imag[i]);
      mag = mag / widget.bufferSize * 2;
      magnitudes[i] = mag;
    }
    setState(() {
      _spectrum = magnitudes;
      _maxFreq = widget.sampleRate / 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_spectrum.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Накопление данных для спектра...\nНужно не менее ${widget.bufferSize} отсчётов\nСобрано: ${_ringBuffer.length}',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final spots = <FlSpot>[];
    final freqStep = _maxFreq / (_spectrum.length - 1);
    for (int i = 0; i < _spectrum.length; i++) {
      spots.add(FlSpot(i * freqStep, _spectrum[i]));
    }

    final maxAmp = _spectrum.reduce((a, b) => a > b ? a : b);
    final minAmp = _spectrum.reduce((a, b) => a < b ? a : b);
    final yRange = maxAmp - minAmp;
    final double minY = minAmp - yRange * 0.05;
    final double maxY = maxAmp + yRange * 0.05;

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
            isCurved: false,
            color: Colors.orangeAccent,
            barWidth: 2,
            belowBarData: BarAreaData(show: true, color: Colors.orange.withOpacity(0.2)),
            dotData: const FlDotData(show: false),
          ),
        ],
        minX: 0,
        maxX: _maxFreq,
        minY: minY,
        maxY: maxY,
      ),
    );
  }
}
