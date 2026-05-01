import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const String _keyFormat = 'data_format';
  static const String _keyAutoReconnect = 'auto_reconnect';
  static const String _keyReconnectDelay = 'reconnect_delay_sec';
  static const String _keyMaxPoints = 'max_points';
  static const String _keyDownsample = 'downsample_enabled';
  static const String _keyDownsampleStep = 'downsample_step';
  static const String _keyViewMode = 'view_mode';
  static const String _keyWindowSeconds = 'window_seconds';

  final SharedPreferences _prefs;

  SettingsService._(this._prefs);
  static Future<SettingsService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return SettingsService._(prefs);
  }

  // Формат данных: 'json', 'csv', 'binary'
  String get dataFormat => _prefs.getString(_keyFormat) ?? 'json';
  Future<void> setDataFormat(String format) => _prefs.setString(_keyFormat, format);

  bool get autoReconnect => _prefs.getBool(_keyAutoReconnect) ?? true;
  Future<void> setAutoReconnect(bool value) => _prefs.setBool(_keyAutoReconnect, value);

  int get reconnectDelaySec => _prefs.getInt(_keyReconnectDelay) ?? 5;
  Future<void> setReconnectDelaySec(int seconds) => _prefs.setInt(_keyReconnectDelay, seconds);

  int get maxPoints => _prefs.getInt(_keyMaxPoints) ?? 200;
  Future<void> setMaxPoints(int points) => _prefs.setInt(_keyMaxPoints, points);

  bool get downsampleEnabled => _prefs.getBool(_keyDownsample) ?? false;
  Future<void> setDownsampleEnabled(bool enabled) => _prefs.setBool(_keyDownsample, enabled);

  int get downsampleStep => _prefs.getInt(_keyDownsampleStep) ?? 2;
  Future<void> setDownsampleStep(int step) => _prefs.setInt(_keyDownsampleStep, step);

  String get viewMode => _prefs.getString(_keyViewMode) ?? 'chart_list'; // chart_list, chart_only, chart_fixed, spectrum
  Future<void> setViewMode(String mode) => _prefs.setString(_keyViewMode, mode);

  double get windowSeconds => _prefs.getDouble(_keyWindowSeconds) ?? 2.0;
  Future<void> setWindowSeconds(double seconds) => _prefs.setDouble(_keyWindowSeconds, seconds);
}
