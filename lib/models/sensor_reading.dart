class SensorReading {
  final int movement; // Summary flag (0 or 1)
  final int vibration; // Raw SW-420 state (0 or 1)
  final int heartRate; // BPM
  final int timestamp;
  
  // Specific Sensors
  final int seatL;   // Seat Left
  final int seatR;   // Seat Right
  final int backTop; // Back Top
  final int backBottom; // Back Bottom

  SensorReading({
    required this.movement,
    required this.vibration,
    required this.heartRate,
    required this.timestamp,
    this.seatL = 0,
    this.seatR = 0,
    this.backTop = 0,
    this.backBottom = 0,
  });

  factory SensorReading.fromJson(Map<String, dynamic> json) {
    return SensorReading(
      movement: json['movement'] ?? 0,
      vibration: json['vibration'] ?? 0,
      heartRate: json['heartrate'] ?? 0,
      timestamp: json['timestamp'] ?? DateTime.now().millisecondsSinceEpoch,
      seatL: (json['seat']?['l']) ?? 0,
      seatR: (json['seat']?['r']) ?? 0,
      backTop: (json['back']?['top']) ?? 0,
      backBottom: (json['back']?['bottom']) ?? 0,
    );
  }

  SensorReading copyWith({
    int? movement,
    int? vibration,
    int? heartRate,
    int? timestamp,
    int? seatL,
    int? seatR,
    int? backTop,
    int? backBottom,
  }) {
    return SensorReading(
      movement: movement ?? this.movement,
      vibration: vibration ?? this.vibration,
      heartRate: heartRate ?? this.heartRate,
      timestamp: timestamp ?? this.timestamp,
      seatL: seatL ?? this.seatL,
      seatR: seatR ?? this.seatR,
      backTop: backTop ?? this.backTop,
      backBottom: backBottom ?? this.backBottom,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'movement': movement,
      'vibration': vibration,
      'heartrate': heartRate,
      'timestamp': timestamp,
      'seat': {'l': seatL, 'r': seatR},
      'back': {'top': backTop, 'bottom': backBottom},
    };
  }

  @override
  String toString() {
    return 'CHAIR_STATE: S:[L:$seatL,R:$seatR] B:[T:$backTop,B:$backBottom] V:$vibration M:$movement BPM:$heartRate';
  }
}