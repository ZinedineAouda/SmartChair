import 'dart:async';
import 'dart:math';
import '../models/sensor_reading.dart';

class DemoDataService {
  final _random = Random();

  int _tickCount = 0;
  int _fidgetBurstRemaining = 0;
  int _spikeRemaining = 0;

  Stream<SensorReading> startDataStream({int pollingIntervalMs = 500}) {
    return Stream.periodic(Duration(milliseconds: pollingIntervalMs), (_) {
      _tickCount++;
      
      // Movement Logic
      int movement = 0;
      if (_tickCount % 16 == 0) { // Every 8 seconds
        _fidgetBurstRemaining = 3;
      }
      if (_fidgetBurstRemaining > 0) {
        movement = 1;
        _fidgetBurstRemaining--;
      } else {
        movement = _random.nextDouble() < 0.3 ? 1 : 0;
      }

      // Heart Rate Logic
      int heartRate = 82 + _random.nextInt(11) - 5; // 82 +/- 5
      if (_tickCount % 30 == 0) { // Every 15 seconds
        _spikeRemaining = 4;
      }
      if (_spikeRemaining > 0) {
        heartRate = 95 + _random.nextInt(16); // 95-110
        _spikeRemaining--;
      }



      int getPressure() => movement == 1 ? (1500 + _random.nextInt(2596)) : (_random.nextInt(500));

      return SensorReading(
        movement: movement,
        vibration: movement, // In demo mode, vibration mirrors movement for simplicity
        heartRate: heartRate,
        timestamp: DateTime.now().millisecondsSinceEpoch,
        seatL: getPressure(),
        seatR: getPressure(),
        backTop: getPressure(),
        backBottom: getPressure(),
      );
    });
  }
}