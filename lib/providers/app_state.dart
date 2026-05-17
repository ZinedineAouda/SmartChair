import 'dart:async';
import 'package:flutter/material.dart';
import '../models/sensor_reading.dart';
import '../models/session_record.dart';
import '../services/websocket_service.dart';
import '../services/database_service.dart';
import '../services/demo_data_service.dart';

enum ConnectionStatus { disconnected, connecting, connected, error }

class AppState extends ChangeNotifier {
  final WebSocketService _wsService = WebSocketService();
  final DatabaseService _dbService = DatabaseService();
  final DemoDataService _demoService = DemoDataService();
  
  StreamSubscription<SensorReading>? _subscription;
  Timer? _sessionTimer;
  
  ConnectionStatus _status = ConnectionStatus.disconnected;
  SensorReading? _latestReading;
  final List<SensorReading> _sessionData = [];
  final List<SensorReading> _fullSessionData = [];
  
  DateTime? _sessionStartTime;
  Duration _sessionDuration = Duration.zero;
  bool _isDemoMode = false;
  bool _isRecording = false;

  // Getters
  ConnectionStatus get status => _status;
  SensorReading? get latestReading => _latestReading;
  List<SensorReading> get sessionData => _sessionData;
  Duration get sessionDuration => _sessionDuration;
  bool get isDemoMode => _isDemoMode;
  bool get isRecording => _isRecording;

  String get formattedDuration {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(_sessionDuration.inMinutes.remainder(60));
    final seconds = twoDigits(_sessionDuration.inSeconds.remainder(60));
    if (_sessionDuration.inHours > 0) {
      return "${twoDigits(_sessionDuration.inHours)}:$minutes:$seconds";
    }
    return "$minutes:$seconds";
  }

  // Analytics Formulas (Topic 5)
  double get movementRate {
    if (_sessionData.isEmpty) return 0.0;
    int movementCount = _sessionData.where((r) => r.movement == 1).length;
    return (movementCount / _sessionData.length) * 100;
  }

  double get avgHeartRate {
    if (_sessionData.isEmpty) return 0.0;
    double sum = _sessionData.map((r) => r.heartRate).reduce((a, b) => a + b).toDouble();
    return sum / _sessionData.length;
  }

  double get sweatNormalized {
    if (_sessionData.isEmpty) return 0.0;
    double avgSweat = _sessionData.map((r) => r.sweat).reduce((a, b) => a + b) / _sessionData.length;
    return (avgSweat / 4095) * 100;
  }

  double get stressIndex {
    double normalizedSweat = sweatNormalized;
    double rateMovement = movementRate;
    return (normalizedSweat * 0.6) + (rateMovement * 0.4);
  }

  void connect({String? url, bool demo = false}) {
    _isDemoMode = demo;
    _status = ConnectionStatus.connecting;
    notifyListeners();

    try {
      final stream = _isDemoMode 
          ? _demoService.startDataStream() 
          : _wsService.connect(url ?? "ws://192.168.4.1:81");
      
      _subscription = stream.listen(
        (reading) {
          _status = ConnectionStatus.connected;
          _latestReading = reading;
          if (_isRecording) {
            _sessionData.add(reading);
            _fullSessionData.add(reading);
            // Keep window for live charts
            if (_sessionData.length > 400) _sessionData.removeAt(0); 
          }
          notifyListeners();
        },
        onError: (e) {
          _status = ConnectionStatus.error;
          notifyListeners();
        },
        onDone: () {
          disconnect();
        },
      );
    } catch (e) {
      _status = ConnectionStatus.error;
      notifyListeners();
    }
  }

  void startRecording() {
    _sessionData.clear();
    _fullSessionData.clear();
    _sessionStartTime = DateTime.now();
    _sessionDuration = Duration.zero;
    _isRecording = true;
    _startTimer();
    notifyListeners();
  }

  void _startTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_sessionStartTime != null && _isRecording) {
        _sessionDuration = DateTime.now().difference(_sessionStartTime!);
        notifyListeners();
      }
    });
  }

  SessionRecord stopRecording() {
    _isRecording = false;
    _sessionTimer?.cancel();
    
    // Calculate final metrics
    double avgSweat = 0;
    int maxHeartRate = 0;
    int abnormalMoves = 0;
    
    if (_fullSessionData.isNotEmpty) {
      avgSweat = _fullSessionData.map((r) => r.sweat).reduce((a, b) => a + b) / _fullSessionData.length;
      maxHeartRate = _fullSessionData.map((r) => r.heartRate).reduce((a, b) => a > b ? a : b);
      // Simple abnormal move detection if not already in reading (though SensorProvider should handle this)
      // For now, we trust the count from the session
    }

    final record = SessionRecord(
      date: _sessionStartTime ?? DateTime.now(),
      durationSec: _sessionDuration.inSeconds,
      avgHeartRate: avgHeartRate,
      movementRate: movementRate,
      stressIndex: stressIndex,
      avgSweat: avgSweat,
      maxHeartRate: maxHeartRate,
      abnormalMoves: 0, // Should be passed from UI or tracked here
      isDemo: _isDemoMode,
      rawReadings: List.from(_fullSessionData),
    );
    
    notifyListeners();
    return record;
  }

  Future<void> saveSession(SessionRecord record) async {
    await _dbService.insertSession(record);
    notifyListeners();
  }

  void disconnect() {
    if (_isRecording) {
      stopRecording();
    }
    _subscription?.cancel();
    _sessionTimer?.cancel();
    _wsService.disconnect();
    _status = ConnectionStatus.disconnected;
    _latestReading = null;
    _isRecording = false;
    notifyListeners();
  }

  Future<List<SessionRecord>> getHistory() async {
    return await _dbService.getSessions();
  }

  Future<void> deleteSession(int id) async {
    await _dbService.deleteSession(id);
    notifyListeners();
  }
}

