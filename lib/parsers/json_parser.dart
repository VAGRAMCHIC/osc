import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'data_parser.dart';
import 'package:osc/models/data_point.dart';

class JsonParser implements DataParser {
  String _buffer = '';
  DataPointCallback? _callback;

  @override
  void setCallback(DataPointCallback callback) {
    _callback = callback;
  }

  @override
  void processChunk(Uint8List rawData) {
    final text = utf8.decode(rawData);
    _buffer += text;
    final lines = _buffer.split('\n');
    _buffer = lines.last;
    for (int i = 0; i < lines.length - 1; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;
      try {
        final json = jsonDecode(line);
        double? voltage;
        double? timestamp;
        if (json.containsKey('voltage')) {
          voltage = (json['voltage'] as num).toDouble();
        }
        // ESP32 может отправлять 'ts' в секундах с эпохи
        if (json.containsKey('ts')) {
          timestamp = (json['ts'] as num).toDouble();
        } else if (json.containsKey('timestamp')) {
          timestamp = (json['timestamp'] as num).toDouble();
        }
        if (voltage != null) {
          // Если timestamp не передан – используем текущее время
          if (timestamp == null && json.containsKey('timestamp')) {
            timestamp = DateTime.now().millisecondsSinceEpoch / 1000.0;
          }
          _callback?.call(DataPoint(
            timestamp: timestamp ?? DateTime.now().millisecondsSinceEpoch / 1000.0,
            voltage: voltage,
          ));
        }
      } catch (e) {
        print('⚠️ JSON parse error: $e, line: $line');
      }
    }
  }

  @override
  void reset() {
    _buffer = '';
  }
}

