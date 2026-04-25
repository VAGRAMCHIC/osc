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
    _buffer = lines.isNotEmpty ? lines.last : '';
    final completeLines = lines.sublist(0, lines.length - 1);

    for (final line in completeLines) {
      if (line.trim().isEmpty) continue;
      try {
        final json = jsonDecode(line);
        if (json.containsKey('voltage')) {
          final voltage = json['voltage']?.toDouble();
          final timestamp = json['timestamp']?.toDouble();
          if (voltage != null && _callback != null) {
            _callback!(DataPoint(
              timestamp: timestamp ?? DateTime.now().millisecondsSinceEpoch / 1000.0,
              voltage: voltage,
            ));
          }
        }
      } catch (e) {
        debugPrint('JSON parse error: $e, line: $line');
      }
    }
  }

  @override
  void reset() {
    _buffer = '';
  }
}
