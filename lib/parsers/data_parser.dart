import 'dart:typed_data';
import 'package:osc/models/data_point.dart';

typedef DataPointCallback = void Function(DataPoint point);

abstract class DataParser {
  void processChunk(Uint8List chunk);
  void reset();
  void setCallback(DataPointCallback callback);
}
