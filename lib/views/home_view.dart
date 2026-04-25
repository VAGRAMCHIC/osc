import 'package:flutter/material.dart';
import 'package:osc/models/data_point.dart';
import 'package:osc/services/oscilloscope_service.dart';
import 'package:osc/widgets/connection_controls.dart';
import 'package:osc/widgets/realtime_chart.dart';
import 'package:osc/widgets/data_list.dart';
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

  @override
  void initState() {
    super.initState();
    _service = OscilloscopeService();
    _settingsFuture = SettingsService.create();
    _settingsFuture.then((settings) async {
      await _service.init(settings);
      // Если нужно автоматически подключиться к последнему хосту/порту, можно сохранить их отдельно
    });
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mock Осциллограф'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () async {
              final settings = await _settingsFuture;
              if (mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => SettingsScreen(settings: settings)),
                );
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
                // Динамический контент в зависимости от режима отображения
                Expanded(
                  child: ValueListenableBuilder<String>(
                    valueListenable: ValueNotifier(settings.viewMode),
                    builder: (context, mode, _) {
                      switch (mode) {
                        case 'chart_only':
                          return ValueListenableBuilder<List<DataPoint>>(
                            valueListenable: _service.dataPoints,
                            builder: (context, dataPoints, _) => RealtimeChart(dataPoints: dataPoints),
                          );
                        case 'spectrum':
                          return const Center(child: Text('Спектроанализатор (в разработке)'));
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
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
