import 'package:flutter/material.dart';
import 'package:osc/models/data_point.dart';
import 'package:osc/services/oscilloscope_service.dart';
import 'package:osc/widgets/connection_controls.dart';
import 'package:osc/widgets/realtime_chart.dart';
import 'package:osc/widgets/realtime_chart_fixed.dart';
import 'package:osc/widgets/data_list.dart';
import 'package:osc/widgets/spectrum_chart.dart';
import 'package:osc/services/settings_service.dart';
import 'package:osc/screens/settings_screen.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  late Future<SettingsService> _settingsFuture;
  late OscilloscopeService _service;
  String _currentViewMode = 'chart_list';

  @override
  void initState() {
    super.initState();
    _service = OscilloscopeService();
    _settingsFuture = SettingsService.create();
    _settingsFuture.then((settings) async {
      await _service.init(settings);
      _currentViewMode = settings.viewMode;
      setState(() {});
    });
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  Future<void> _changeViewMode(String newMode, SettingsService settings) async {
    await settings.setViewMode(newMode);
    setState(() {
      _currentViewMode = newMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Осциллограф'),
        actions: [
          // Переключатель режимов (4 кнопки)
          FutureBuilder<SettingsService>(
            future: _settingsFuture,
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox.shrink();
              final settings = snapshot.data!;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'chart_list', label: Text('Осц+спис'), icon: Icon(Icons.show_chart)),
                    ButtonSegment(value: 'chart_only', label: Text('Осц (бeг)'), icon: Icon(Icons.bar_chart)),
                    ButtonSegment(value: 'chart_fixed', label: Text('Осц (фикс)'), icon: Icon(Icons.timeline)),
                    ButtonSegment(value: 'spectrum', label: Text('Спектр'), icon: Icon(Icons.equalizer)),
                  ],
                  selected: {_currentViewMode},
                  onSelectionChanged: (Set<String> selection) {
                    final newMode = selection.first;
                    _changeViewMode(newMode, settings);
                  },
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () async {
              final settings = await _settingsFuture;
              if (mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => SettingsScreen(settings: settings)),
                ).then((_) {
                  _settingsFuture.then((s) => setState(() => _currentViewMode = s.viewMode));
                });
              }
            },
          ),
        ],
      ),
      body: FutureBuilder<SettingsService>(
        future: _settingsFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final settings = snapshot.data!;
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                ConnectionControls(service: _service),
                const SizedBox(height: 16),
                ValueListenableBuilder<double>(
                  valueListenable: _service.lastVoltage,
                  builder: (context, voltage, _) {
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Напряжение: ', style: TextStyle(fontSize: 20)),
                          Text(
                            '${voltage.toStringAsFixed(3)} В',
                            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.lightGreenAccent),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: _buildContentView(settings),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildContentView(SettingsService settings) {
    switch (_currentViewMode) {
      case 'chart_only':
        return ValueListenableBuilder<List<DataPoint>>(
          valueListenable: _service.dataPoints,
          builder: (context, dataPoints, _) => RealtimeChart(dataPoints: dataPoints),
        );
      case 'chart_fixed':
        return ValueListenableBuilder<List<DataPoint>>(
          valueListenable: _service.dataPoints,
          builder: (context, dataPoints, _) => RealtimeChartFixed(
            dataPoints: dataPoints,
            windowSeconds: settings.windowSeconds,
            minVoltage: -5,
            maxVoltage: 5,
          ),
        );
      case 'spectrum':
        return ValueListenableBuilder<List<DataPoint>>(
          valueListenable: _service.dataPoints,
          builder: (context, dataPoints, _) {
            final sampleRate = 500.0; // Подставьте вашу частоту дискретизации
            return SpectrumChart(
              dataPoints: dataPoints,
              bufferSize: 256,
              sampleRate: sampleRate,
            );
          },
        );
      default: // chart_list
        return Row(
          children: [
            Expanded(
              flex: 2,
              child: ValueListenableBuilder<List<DataPoint>>(
                valueListenable: _service.dataPoints,
                builder: (context, dataPoints, _) => RealtimeChart(dataPoints: dataPoints),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ValueListenableBuilder<List<DataPoint>>(
                valueListenable: _service.dataPoints,
                builder: (context, dataPoints, _) => DataList(dataPoints: dataPoints),
              ),
            ),
          ],
        );
    }
  }
}

