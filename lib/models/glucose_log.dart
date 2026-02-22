class GlucoseLog {
  final String id;
  final DateTime day;
  final int fastingValue;
  final DateTime fastingAt;

  final DateTime? breakfastStartAt;

  final int? twoHourValue;
  final DateTime? twoHourAt;

  final String? bloodPressure; // جدید: فشار خون

  GlucoseLog({
    required this.id,
    required this.day,
    required this.fastingValue,
    required this.fastingAt,
    this.breakfastStartAt,
    this.twoHourValue,
    this.twoHourAt,
    this.bloodPressure,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'day': day.toIso8601String(),
    'fastingValue': fastingValue,
    'fastingAt': fastingAt.toIso8601String(),
    'breakfastStartAt': breakfastStartAt?.toIso8601String(),
    'twoHourValue': twoHourValue,
    'twoHourAt': twoHourAt?.toIso8601String(),
    'bloodPressure': bloodPressure,
  };

  static GlucoseLog fromMap(Map map) => GlucoseLog(
    id: map['id'] as String,
    day: DateTime.parse(map['day'] as String),
    fastingValue: map['fastingValue'] as int,
    fastingAt: DateTime.parse(map['fastingAt'] as String),
    breakfastStartAt: map['breakfastStartAt'] != null
        ? DateTime.parse(map['breakfastStartAt'] as String)
        : null,
    twoHourValue: map['twoHourValue'] as int?,
    twoHourAt: map['twoHourAt'] != null
        ? DateTime.parse(map['twoHourAt'] as String)
        : null,
    bloodPressure: map['bloodPressure'] as String?,
  );
}
