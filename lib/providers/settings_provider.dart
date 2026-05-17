import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider extends ChangeNotifier {
  static const String keySensitivity = 'movement_sensitivity';
  static const String keyAbnormalThreshold = 'abnormal_threshold';
  static const String keyWindowT = 'window_t';
  static const String keyLanguage = 'language_code';

  double _movementSensitivity = 5.0; // Min hits in window to count as "active"
  double _abnormalThreshold = 30.0;  // Min hits to flag as "abnormal"
  int _windowT = 500;               // Window T in ms (sent to ESP32)
  Locale _locale = const Locale('en');

  double get movementSensitivity => _movementSensitivity;
  double get abnormalThreshold => _abnormalThreshold;
  int get windowT => _windowT;
  Locale get locale => _locale;

  SettingsProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _movementSensitivity = prefs.getDouble(keySensitivity) ?? 5.0;
    _abnormalThreshold = prefs.getDouble(keyAbnormalThreshold) ?? 30.0;
    _windowT = prefs.getInt(keyWindowT) ?? 500;
    String lang = prefs.getString(keyLanguage) ?? 'en';
    _locale = Locale(lang);
    notifyListeners();
  }

  Future<void> setMovementSensitivity(double value) async {
    _movementSensitivity = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(keySensitivity, value);
    notifyListeners();
  }

  Future<void> setAbnormalThreshold(double value) async {
    _abnormalThreshold = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(keyAbnormalThreshold, value);
    notifyListeners();
  }

  Future<void> setWindowT(int value) async {
    _windowT = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(keyWindowT, value);
    notifyListeners();
  }

  Future<void> setLanguage(String langCode) async {
    _locale = Locale(langCode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyLanguage, langCode);
    notifyListeners();
  }
}
