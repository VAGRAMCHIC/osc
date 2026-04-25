import 'dart:typed_data';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'data_parser.dart';
import 'package:osc/models/data_point.dart';

class BinaryParser implements DataParser {
  List<int> _buffer = [];
  DataPointCallback? _callback;

  @override
  void setCallback(DataPointCallback callback) {
    _callback = callback;
  }

  @override
  void processChunk(Uint8List rawData) {
    print('📦 BinaryParser получил ${rawData.length} байт');
    _buffer.addAll(rawData);
    int offset = 0;
    const int bytesPerSample = 8; // 2 x float32

    while (_buffer.length - offset >= bytesPerSample) {
      final sample = _buffer.sublist(offset, offset + bytesPerSample);
      final timestamp = _bytesToFloat32(sample.sublist(0, 4));
      final voltage = _bytesToFloat32(sample.sublist(4, 8));

      // Защита от перепутанных полей: если напряжение огромное, а время маленькое
      double finalTimestamp = timestamp;
      double finalVoltage = voltage;
      if (voltage.abs() > 1000 && timestamp.abs() < 1000) {
        finalTimestamp = voltage;
        finalVoltage = timestamp;
      }

      if (_callback != null) {
        _callback!(DataPoint(timestamp: finalTimestamp, voltage: finalVoltage));
      }
      offset += bytesPerSample;
    }

    if (offset > 0) {
      _buffer = _buffer.sublist(offset);
    }
  }

  double _bytesToFloat32(List<int> bytes) {
    if (bytes.length != 4) return 0.0;
    final byteData = ByteData.sublistView(Uint8List.fromList(bytes));
    return byteData.getFloat32(0, Endian.little);
  }

  @override
  void reset() {
    _buffer.clear();
  }
}
