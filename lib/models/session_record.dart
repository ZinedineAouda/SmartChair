import 'dart:convert';
import 'sensor_reading.dart';

class SessionRecord {
  final int? id;
  final DateTime date;
  final int durationSec;
  final double avgHeartRate;
  final double movementRate;
  final double stressIndex;
  final bool isDemo;
  final String childName;
  final String notes;
  final int maxHeartRate;
  final int abnormalMoves;
  final List<SensorReading> rawReadings;

  SessionRecord({
    this.id,
    required this.date,
    required this.durationSec,
    required this.avgHeartRate,
    required this.movementRate,
    required this.stressIndex,
    this.maxHeartRate = 0,
    this.abnormalMoves = 0,
    this.isDemo = false,
    this.childName = "Anonymous",
    this.notes = "",
    this.rawReadings = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'duration_sec': durationSec,
      'avg_heartrate': avgHeartRate,
      'movement_rate': movementRate,
      'stress_index': stressIndex,
      'max_heartrate': maxHeartRate,
      'abnormal_moves': abnormalMoves,
      'is_demo': isDemo ? 1 : 0,
      'child_name': childName,
      'notes': notes,
      'raw_readings': jsonEncode(rawReadings.map((r) => r.toJson()).toList()),
    };
  }

  factory SessionRecord.fromMap(Map<String, dynamic> map) {
    List<SensorReading> readings = [];
    if (map['raw_readings'] != null) {
      try {
        final List<dynamic> decoded = jsonDecode(map['raw_readings']);
        readings = decoded.map((j) => SensorReading.fromJson(j)).toList();
      } catch (e) {
        // Fallback for old data or errors
      }
    }
    return SessionRecord(
      id: map['id'],
      date: DateTime.parse(map['date']),
      durationSec: map['duration_sec'] ?? 0,
      avgHeartRate: (map['avg_heartrate'] ?? 0.0).toDouble(),
      movementRate: (map['movement_rate'] ?? 0.0).toDouble(),
      stressIndex: (map['stress_index'] ?? 0.0).toDouble(),
      maxHeartRate: map['max_heartrate'] ?? 0,
      abnormalMoves: map['abnormal_moves'] ?? 0,
      isDemo: (map['is_demo'] ?? 0) == 1,
      childName: map['child_name'] ?? "Anonymous",
      notes: map['notes'] ?? "",
      rawReadings: readings,
    );
  }
}