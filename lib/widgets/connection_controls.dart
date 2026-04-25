import 'package:flutter/material.dart';
import '../services/oscilloscope_service.dart';

class ConnectionControls extends StatelessWidget {
  final OscilloscopeService service;

  const ConnectionControls({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    final TextEditingController hostController = TextEditingController(text: 'localhost');
    final TextEditingController portController = TextEditingController(text: '9999');

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: hostController,
                decoration: const InputDecoration(labelText: 'Хост'),
                enabled: !service.isConnected.value,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: portController,
                decoration: const InputDecoration(labelText: 'Порт'),
                keyboardType: TextInputType.number,
                enabled: !service.isConnected.value,
              ),
            ),
            const SizedBox(width: 8),
            ValueListenableBuilder<bool>(
              valueListenable: service.isConnected,
              builder: (context, isConnected, _) {
                return ElevatedButton(
                  onPressed: isConnected
                      ? service.disconnect
                      : () {
                          final port = int.tryParse(portController.text);
                          if (port != null) {
                            service.connect(hostController.text, port);
                          } else {
                            service.statusMessage.value = 'Неверный порт';
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isConnected ? Colors.red : Colors.green,
                  ),
                  child: Text(isConnected ? 'Отключить' : 'Подключить'),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<String>(
          valueListenable: service.statusMessage,
          builder: (context, msg, _) => Text(msg, style: const TextStyle(fontStyle: FontStyle.italic)),
        ),
      ],
    );
  }
}
