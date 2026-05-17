import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/sensor_reading.dart';

class WebSocketService {
  WebSocketChannel? _channel;
  
  Stream<SensorReading>? _stream;

  Future<Stream<SensorReading>> connect(String url, {Function? onDisconnected}) async {
    try {
      _channel = WebSocketChannel.connect(Uri.parse(url));
      print("WS: Attempting to connect to $url...");
      
      // Wait for the connection to be established
      await _channel!.ready.timeout(const Duration(seconds: 5));
      print("WS: Connected successfully!");
      
      _stream = _channel!.stream.map((data) {
        try {
          final dynamic decoded = jsonDecode(data);
          if (decoded is Map<String, dynamic>) {
            final reading = SensorReading.fromJson(decoded);
            return reading;
          }
          throw Exception("Invalid data format");
        } catch (e) {
          print("WS Parse Error: $e | Raw Data: $data");
          rethrow;
        }
      }).asBroadcastStream();

      // Listen for closure on the BROADCAST stream instead of the raw stream
      _stream!.listen(
        (data) {}, 
        onDone: () {
          print("WS: Stream closed by remote");
          if (onDisconnected != null) onDisconnected();
        },
        onError: (error) {
          print("WS: Stream error: $error");
          if (onDisconnected != null) onDisconnected();
        },
        cancelOnError: true,
      );
      
      return _stream!;
    } catch (e) {
      _channel = null;
      rethrow;
    }
  }

  void disconnect() {
    _channel?.sink.close();
    _channel = null;
  }

  void sendMessage(String message) {
    _channel?.sink.add(message);
  }
}