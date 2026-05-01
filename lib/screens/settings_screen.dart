import 'package:flutter/material.dart';
import 'package:osc/services/settings_service.dart';

class SettingsScreen extends StatefulWidget {
  final SettingsService settings;

  const SettingsScreen({super.key, required this.settings});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _reconnectDelayController;
  late TextEditingController _maxPointsController;
  late TextEditingController _downsampleStepController;

  @override
  void initState() {
    super.initState();
    _reconnectDelayController = TextEditingController(text: widget.settings.reconnectDelaySec.toString());
    _maxPointsController = TextEditingController(text: widget.settings.maxPoints.toString());
    _downsampleStepController = TextEditingController(text: widget.settings.downsampleStep.toString());
  }

  @override
  void dispose() {
    _reconnectDelayController.dispose();
    _maxPointsController.dispose();
    _downsampleStepController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Формат данных
          ListTile(
            title: const Text('Формат данных'),
            subtitle: Text(widget.settings.dataFormat.toUpperCase()),
            trailing: DropdownButton<String>(
              value: widget.settings.dataFormat,
              items: const [
                DropdownMenuItem(value: 'json', child: Text('JSON')),
                DropdownMenuItem(value: 'csv', child: Text('CSV')),
                DropdownMenuItem(value: 'binary', child: Text('Binary (заглушка)')),
              ],
              onChanged: (val) {
                if (val != null) {
                  widget.settings.setDataFormat(val);
                  setState(() {});
                }
              },
            ),
          ),
          const Divider(),

          // Автопереподключение
          SwitchListTile(
            title: const Text('Автоматическое переподключение'),
            value: widget.settings.autoReconnect,
            onChanged: (val) {
              widget.settings.setAutoReconnect(val);
              setState(() {});
            },
          ),
          if (widget.settings.autoReconnect)
            TextField(
              controller: _reconnectDelayController,
              decoration: const InputDecoration(labelText: 'Задержка переподключения (сек)'),
              keyboardType: TextInputType.number,
              onChanged: (val) {
                final intVal = int.tryParse(val);
                if (intVal != null) widget.settings.setReconnectDelaySec(intVal);
              },
            ),
          const SizedBox(height: 16),

          // Количество отображаемых точек
          TextField(
            controller: _maxPointsController,
            decoration: const InputDecoration(labelText: 'Максимум точек на графике'),
            keyboardType: TextInputType.number,
            onChanged: (val) {
              final intVal = int.tryParse(val);
              if (intVal != null) widget.settings.setMaxPoints(intVal);
            },
          ),
          const SizedBox(height: 16),

          // Прореживание
          SwitchListTile(
            title: const Text('Прореживание данных (downsampling)'),
            subtitle: const Text('Уменьшает количество отображаемых точек, сохраняя общую форму сигнала'),
            value: widget.settings.downsampleEnabled,
            onChanged: (val) {
              widget.settings.setDownsampleEnabled(val);
              setState(() {});
            },
          ),
          if (widget.settings.downsampleEnabled)
            TextField(
              controller: _downsampleStepController,
              decoration: const InputDecoration(labelText: 'Шаг прореживания (каждый N-й)'),
              keyboardType: TextInputType.number,
              onChanged: (val) {
                final intVal = int.tryParse(val);
                if (intVal != null && intVal >= 1) widget.settings.setDownsampleStep(intVal);
              },
            ),
          const SizedBox(height: 16),

          // Режим отображения (добавлен chart_fixed)
          ListTile(
            title: const Text('Режим отображения'),
            subtitle: Text(_viewModeName(widget.settings.viewMode)),
            trailing: DropdownButton<String>(
              value: widget.settings.viewMode,
              items: const [
                DropdownMenuItem(value: 'chart_list', child: Text('График + список')),
                DropdownMenuItem(value: 'chart_only', child: Text('Только график (бегущий)')),
                DropdownMenuItem(value: 'chart_fixed', child: Text('Только график (фикс. окно)')),
                DropdownMenuItem(value: 'spectrum', child: Text('Спектр (FFT)')),
              ],
              onChanged: (val) {
                if (val != null) {
                  widget.settings.setViewMode(val);
                  setState(() {});
                }
              },
            ),
          ),
          const SizedBox(height: 16),

          // Ширина окна (для фиксированного режима)
          ListTile(
            title: const Text('Ширина окна осциллографа (секунд)'),
            subtitle: Slider(
              value: widget.settings.windowSeconds,
              min: 0.5,
              max: 10.0,
              divisions: 19,
              onChanged: (val) {
                widget.settings.setWindowSeconds(val);
                setState(() {});
              },
            ),
            trailing: Text('${widget.settings.windowSeconds.toStringAsFixed(1)} с'),
          ),
          const SizedBox(height: 32),

          ElevatedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Настройки сохранены')),
              );
              Navigator.pop(context);
            },
            child: const Text('Применить'),
          ),
        ],
      ),
    );
  }

  String _viewModeName(String mode) {
    switch (mode) {
      case 'chart_list': return 'График + список';
      case 'chart_only': return 'Только график (бегущий)';
      case 'chart_fixed': return 'Только график (фикс. окно)';
      case 'spectrum': return 'Спектр (FFT)';
      default: return 'Неизвестно';
    }
  }
}

