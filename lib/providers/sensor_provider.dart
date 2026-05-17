import 'dart:async';
import 'package:flutter/material.dart';
import '../models/sensor_reading.dart';
import '../models/session_record.dart';
import '../services/database_helper.dart';
import 'connection_provider.dart';
import 'settings_provider.dart';

class SensorProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
  SensorReading? _latestReading;
  final List<SensorReading> _readings = [];
  final List<SensorReading> _sessionBuffer = [];
  
  List<SensorReading> get sessionData => _readings;
  List<SensorReading> get sessionBuffer => _sessionBuffer;
  SensorReading? get latestReading => _latestReading;
  
  bool _isRecording = false;
  DateTime? _sessionStartTime;
  Duration _sessionDuration = Duration.zero;
  Timer? _timer;
  StreamSubscription<SensorReading>? _subscription;
  
  bool get isRecording => _isRecording;
  DateTime? get sessionStartTime => _sessionStartTime;
  Duration get sessionDuration => _sessionDuration;
  bool get isConnected => _connection?.isConnected ?? false;
  int _currentTabIndex = 0;
  int get currentTabIndex => _currentTabIndex;

  ConnectionProvider? _connection;
  SettingsProvider? _settings;
  int _abnormalMovesCount = 0;
  int get abnormalMovesCount => _abnormalMovesCount;

  void update(ConnectionProvider conn, SettingsProvider settings) {
    final oldStatus = _connection?.status;
    _connection = conn;
    _settings = settings;

    // Send window T to ESP32 when settings change
    if (conn.isConnected && _settings != null) {
      _sendWindowConfig();
    }

    // Automatically attach to stream if we just connected
    if (conn.isConnected && oldStatus != ConnectionStatus.connected && conn.dataStream != null) {
      attachToStream(conn.dataStream);
      _sendWindowConfig(); // Send T on first connect
    } else if (!conn.isConnected && oldStatus == ConnectionStatus.connected) {
      attachToStream(null);
    }
  }

  void _sendWindowConfig() {
    // Send the window T to ESP32 via WebSocket
    try {
      _connection?.sendMessage("T:${_settings!.windowT}");
    } catch (e) {
      print("Failed to send window config: $e");
    }
  }

  void setTabIndex(int index) {
    _currentTabIndex = index;
    notifyListeners();
  }

  void attachToStream(Stream<SensorReading>? stream) {
    _subscription?.cancel();
    if (stream == null) return;

    _subscription = stream.listen((reading) {
      _latestReading = reading;
      
      // Get sensitivity and abnormal threshold from settings
      final sensitivity = _settings?.movementSensitivity ?? 5.0;
      final abnormalThresh = _settings?.abnormalThreshold ?? 30.0;

      // Check each sensor against the sensitivity threshold
      // A sensor is "active" if its hit count >= sensitivity
      final activeSensors = [
        reading.seatL >= sensitivity ? 1 : 0,
        reading.seatR >= sensitivity ? 1 : 0,
        reading.backTop >= sensitivity ? 1 : 0,
        reading.backBottom >= sensitivity ? 1 : 0,
      ];

      // Check each sensor against the abnormal threshold
      final abnormalSensors = [
        reading.seatL >= abnormalThresh ? 1 : 0,
        reading.seatR >= abnormalThresh ? 1 : 0,
        reading.backTop >= abnormalThresh ? 1 : 0,
        reading.backBottom >= abnormalThresh ? 1 : 0,
      ];

      // Count abnormal sensors this reading
      final abnormalCount = abnormalSensors.reduce((a, b) => a + b);
      if (abnormalCount > 0) {
        _abnormalMovesCount += abnormalCount;
      }

      // Live Chart Data (Max 60 readings)
      _readings.add(reading);
      if (_readings.length > 60) {
        _readings.removeAt(0);
      }

      if (_isRecording) {
        _sessionBuffer.add(reading);
      }
      
      notifyListeners();
    });
  }

  // Check if a specific sensor is "active" based on sensitivity
  bool isSensorActive(int hitCount) {
    return hitCount >= (_settings?.movementSensitivity ?? 5.0);
  }

  // Check if a specific sensor is "abnormal" based on abnormal threshold
  bool isSensorAbnormal(int hitCount) {
    return hitCount >= (_settings?.abnormalThreshold ?? 30.0);
  }

  void startRecording() {
    _isRecording = true;
    _sessionBuffer.clear();
    _abnormalMovesCount = 0;
    _sessionStartTime = DateTime.now();
    _sessionDuration = Duration.zero;
    _startTimer();
    notifyListeners();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_sessionStartTime != null) {
        _sessionDuration = DateTime.now().difference(_sessionStartTime!);
        notifyListeners();
      }
    });
  }

  SessionRecord stopRecording({bool isDemo = false}) {
    _isRecording = false;
    _timer?.cancel();
    
    final record = SessionRecord(
      date: _sessionStartTime ?? DateTime.now(),
      durationSec: _sessionDuration.inSeconds,
      avgHeartRate: avgHeartRate,
      movementRate: movementRate,
      stressIndex: stressIndex,
      maxHeartRate: maxHeartRate,
      abnormalMoves: _abnormalMovesCount,
      isDemo: isDemo,
      rawReadings: List.from(_sessionBuffer),
    );
    
    notifyListeners();
    return record;
  }

  Future<void> saveSession(SessionRecord record) async {
    await _dbHelper.insertSession(record);
  }

  Future<List<SessionRecord>> getHistory() async {
    return await _dbHelper.getAllSessions();
  }

  void clearSession() {
    _sessionBuffer.clear();
    _sessionDuration = Duration.zero;
    _sessionStartTime = null;
    notifyListeners();
  }

  // Analytics Formulas
  double get movementRate {
    if (_sessionBuffer.isEmpty) return 0.0;
    int moving = _sessionBuffer.where((r) => r.movement == 1).length;
    return (moving / _sessionBuffer.length) * 100;
  }

  double get avgHeartRate {
    if (_sessionBuffer.isEmpty) return 0.0;
    double sum = _sessionBuffer.map((r) => r.heartRate).reduce((a, b) => a + b).toDouble();
    return sum / _sessionBuffer.length;
  }

  int get maxHeartRate {
    if (_sessionBuffer.isEmpty) return 0;
    return _sessionBuffer.map((r) => r.heartRate).reduce((a, b) => a > b ? a : b);
  }

  double get stressIndex {
    if (_sessionBuffer.isEmpty) return 0.0;
    double mRate = movementRate;
    return mRate.clamp(0, 100);
  }

  double get vibrationRate {
    if (_sessionBuffer.isEmpty) return 0.0;
    int vibrating = _sessionBuffer.where((r) => r.vibration == 1).length;
    return (vibrating / _sessionBuffer.length) * 100;
  }

  String get formattedDuration {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(_sessionDuration.inMinutes.remainder(60));
    final seconds = twoDigits(_sessionDuration.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _timer?.cancel();
    super.dispose();
  }
}
