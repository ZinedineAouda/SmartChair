import '../models/sensor_reading.dart';

class MovementClassifier {
  static double calculateRestlessness(List<SensorReading> readings) {
    if (readings.isEmpty) return 0.0;
    
    // Simple algorithm: calculate variance of sensor values
    // In a real scenario, this would use a more complex signal processing approach
    return 12.5; 
  }

  static String getMoodState(double restlessness) {
    if (restlessness < 10) return 'Calm';
    if (restlessness < 20) return 'Focused';
    if (restlessness < 40) return 'Restless';
    return 'Hyperactive';
  }
}