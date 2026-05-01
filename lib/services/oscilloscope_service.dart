import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:osc/models/data_point.dart';
import 'package:osc/services/settings_service.dart';
import 'package:osc/parsers/data_parser.dart';
import 'package:osc/parsers/json_parser.dart';
import 'package:osc/parsers/csv_parser.dart';
import 'package:osc/parsers/binary_parser.dart';

class OscilloscopeService {
  static final OscilloscopeService _instance = OscilloscopeService._internal();
  factory OscilloscopeService() => _instance;
  OscilloscopeService._internal();

  SettingsService? _settings;
  Timer? _reconnectTimer;
  String _lastHost = '';
  int _lastPort = 0;
  bool _shouldRetry = true;

  Socket? _socket;
  StreamSubscription<Uint8List>? _socketSubscription;

  DataParser? _currentParser;
  final Map<String, DataParser> _parsers = {
    'json': JsonParser(),
    'csv': CsvParser(),
    'binary': BinaryParser(),
  };

  final ValueNotifier<List<DataPoint>> dataPoints = ValueNotifier([]);
  final ValueNotifier<bool> isConnected = ValueNotifier(false);
  final ValueNotifier<String> statusMessage = ValueNotifier('Не подключено');
  final ValueNotifier<double> lastVoltage = ValueNotifier(0.0);

  // Буфер для приветствия (накапливаем до символа '\n')
  final List<int> _greetingBuffer = [];

  Future<void> init(SettingsService settings) async {
    _settings = settings;
    // Всегда начинаем с JSON – ESP32 по умолчанию отправляет JSON-приветствие
    _setParser('json');
    print('✅ Сервис инициализирован с парсером JSON');
  }

  void _setParser(String format) {
    final parser = _parsers[format];
    if (parser != null) {
      _currentParser = parser;
      _currentParser?.reset();
      _currentParser?.setCallback(_onDataPoint);
      statusMessage.value = 'Режим: ${format.toUpperCase()}';
      print('🔄 Парсер сменён на $format');
    } else {
      print('❌ Неизвестный формат: $format');
    }
  }

  void _onDataPoint(DataPoint point) {
    _addDataPoint(point);
  }

  void connect(String host, int port) {
    _lastHost = host;
    _lastPort = port;
    _cancelReconnect();
    _doConnect();
  }

  void _doConnect() async {
    disconnect(keepRetryFlag: true);
    isConnected.value = true;
    statusMessage.value = 'Подключение к $_lastHost:$_lastPort...';
    dataPoints.value = [];
    if (_currentParser != null) _currentParser!.reset();
    _greetingBuffer.clear();

    try {
      _socket = await Socket.connect(_lastHost, _lastPort);
      statusMessage.value = 'Подключено, ожидание приветствия...';
      print('🔌 Сокет подключен к $_lastHost:$_lastPort');

      _socketSubscription = _socket!.listen(
        (Uint8List data) {
          // Обработка приветствия и переключение парсера
          _handleIncomingData(data);
        },
        onError: (error) {
          print('❌ Ошибка сокета: $error');
          statusMessage.value = 'Ошибка: $error';
          disconnect();
          _scheduleReconnect();
        },
        onDone: () {
          print('🔌 Сокет закрыт сервером');
          statusMessage.value = 'Соединение закрыто сервером';
          disconnect();
          _scheduleReconnect();
        },
      );
    } catch (e) {
      print('❌ Ошибка подключения: $e');
      statusMessage.value = 'Ошибка подключения: $e';
      disconnect();
      _scheduleReconnect();
    }
  }

  void _handleIncomingData(Uint8List chunk) {
    // Если приветствие ещё не обработано, накапливаем байты до '\n'
    if (!_isGreetingHandled) {
      _greetingBuffer.addAll(chunk);
      final index = _greetingBuffer.indexWhere((b) => b == 10); // '\n'
      if (index != -1) {
        final greetingBytes = _greetingBuffer.sublist(0, index);
        final greeting = utf8.decode(greetingBytes);
        print('📨 Приветствие: $greeting');
        try {
          final json = jsonDecode(greeting);
          final format = json['format'];
          if (format != null && _parsers.containsKey(format)) {
            _setParser(format);
            _isGreetingHandled = true;
            // Остаток после \n передаём парсеру
            if (index + 1 < _greetingBuffer.length) {
              final remaining = _greetingBuffer.sublist(index + 1);
              if (remaining.isNotEmpty) {
                _currentParser?.processChunk(Uint8List.fromList(remaining));
              }
            }
            _greetingBuffer.clear();
          } else {
            print('❌ Неизвестный формат в приветствии: $format');
            // Если формат не распознан, пытаемся работать как с JSON
            _setParser('json');
            _isGreetingHandled = true;
            if (index + 1 < _greetingBuffer.length) {
              final remaining = _greetingBuffer.sublist(index + 1);
              if (remaining.isNotEmpty) {
                _currentParser?.processChunk(Uint8List.fromList(remaining));
              }
            }
            _greetingBuffer.clear();
          }
        } catch (e) {
          print('❌ Ошибка парсинга приветствия: $e');
          // Если не JSON, пробуем передать данные текущему парсеру
          _currentParser?.processChunk(chunk);
        }
      } else {
        print('⏳ Накоплено ${_greetingBuffer.length} байт, ждём \\n...');
      }
    } else {
      // Приветствие уже обработано – передаём данные напрямую
      _currentParser?.processChunk(chunk);
    }
  }

  bool _isGreetingHandled = false; // флаг, что приветствие получено

  void _addDataPoint(DataPoint point) {
    final maxPoints = _settings?.maxPoints ?? 200;
    final downsample = _settings?.downsampleEnabled ?? false;
    final step = _settings?.downsampleStep ?? 2;

    List<DataPoint> newList = List.from(dataPoints.value);
    newList.add(point);

    if (downsample && newList.length > maxPoints) {
      final downsampled = <DataPoint>[];
      for (int i = 0; i < newList.length; i += step) {
        downsampled.add(newList[i]);
      }
      if (downsampled.length > maxPoints) {
        downsampled.removeRange(0, downsampled.length - maxPoints);
      }
      newList = downsampled;
    } else if (newList.length > maxPoints) {
      newList.removeAt(0);
    }

    dataPoints.value = newList;
    lastVoltage.value = point.voltage;
  }

  void _scheduleReconnect() {
    if (!_shouldRetry) return;
    final autoReconnect = _settings?.autoReconnect ?? true;
    if (!autoReconnect) return;
    final delay = _settings?.reconnectDelaySec ?? 5;
    _reconnectTimer = Timer(Duration(seconds: delay), () {
      if (!isConnected.value) {
        statusMessage.value = 'Повторное подключение...';
        _doConnect();
      }
    });
  }

  void _cancelReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  void disconnect({bool keepRetryFlag = false}) {
    if (!keepRetryFlag) _shouldRetry = false;
    _cancelReconnect();
    _socketSubscription?.cancel();
    _socket?.close();
    _socket = null;
    _isGreetingHandled = false;
    if (isConnected.value) {
      isConnected.value = false;
      statusMessage.value = 'Отключено';
    }
    if (!keepRetryFlag) {
      Future.delayed(Duration.zero, () => _shouldRetry = true);
    }
  }

  void dispose() {
    disconnect();
    dataPoints.dispose();
    isConnected.dispose();
    statusMessage.dispose();
    lastVoltage.dispose();
    _cancelReconnect();
  }

  void switchFormat(String format) {
    if (_parsers.containsKey(format)) {
      _setParser(format);
      _isGreetingHandled = true; // принудительно считаем, что приветствие обработано
    }
  }
}

