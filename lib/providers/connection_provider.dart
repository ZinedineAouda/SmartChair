import 'dart:async';
import 'package:flutter/material.dart';
import '../models/sensor_reading.dart';
import '../services/websocket_service.dart';
import '../services/demo_data_service.dart';

enum ConnectionStatus { disconnected, connecting, validating, connected, error }

class ConnectionProvider extends ChangeNotifier {
  final WebSocketService _wsService = WebSocketService();
  final DemoDataService _demoService = DemoDataService();
  
  ConnectionStatus _status = ConnectionStatus.disconnected;
  bool _isDemoMode = false;
  String? _errorMessage;
  Stream<SensorReading>? _dataStream;

  ConnectionStatus get status => _status;
  bool get isDemoMode => _isDemoMode;
  String? get errorMessage => _errorMessage;
  Stream<SensorReading>? get dataStream => _dataStream;
  bool get isConnected => _status == ConnectionStatus.connected;
  bool get isConnecting => _status == ConnectionStatus.connecting;

  Future<void> connect({required String url, bool demo = false, int pollingIntervalMs = 500}) async {
    _isDemoMode = demo;
    _status = demo ? ConnectionStatus.connecting : ConnectionStatus.connecting;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_isDemoMode) {
        _status = ConnectionStatus.connecting;
        notifyListeners();
        _dataStream = _demoService.startDataStream(pollingIntervalMs: pollingIntervalMs);
        _status = ConnectionStatus.connected;
      } else {
        print("CONNECT: Starting connection to $url");
        // Step 1: Physical connection
        _dataStream = await _wsService.connect(
          url,
          onDisconnected: () {
            print("CONNECT: Disconnected callback triggered");
            _status = ConnectionStatus.disconnected;
            _errorMessage = "Connection lost.";
            notifyListeners();
          },
        );

        // Step 2: Validate Data Flow (The "Check" the user requested)
        print("CONNECT: Connection established, now validating data flow...");
        _status = ConnectionStatus.validating;
        notifyListeners();

        // Wait for first packet with 3 second timeout
        await _dataStream!.first.timeout(const Duration(seconds: 3));
        
        print("CONNECT: Success! First packet received.");
        _status = ConnectionStatus.connected;
      }
      notifyListeners();
    } catch (e) {
      print("CONNECT ERROR: $e");
      _status = ConnectionStatus.error;
      if (e is TimeoutException) {
        _errorMessage = "No Data: Handshake ok, but chair is not sending sensor signals. Check ESP32 Serial Monitor.";
      } else {
        _errorMessage = "Connection Failed: ${e.toString().split('\n')[0]} (Check if phone is on SmartChair_S3 WiFi)";
      }
      notifyListeners();
    }
  }

  void disconnect() {
    _wsService.disconnect();
    _status = ConnectionStatus.disconnected;
    _dataStream = null;
    notifyListeners();
  }

  void sendMessage(String message) {
    _wsService.sendMessage(message);
  }
}
