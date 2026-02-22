import 'package:hive/hive.dart';
import '../models/glucose_log.dart';
import 'hive_boxes.dart';

class LogsRepository {
  static Box get _box => HiveBoxes.logsBox;

  static DateTime _dayOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static String _idNow() => DateTime.now().millisecondsSinceEpoch.toString();

  static Future<GlucoseLog> upsertFasting({
    required int fastingValue,
  }) async {
    final now = DateTime.now();
    final day = _dayOnly(now);
    final existing = await getByDay(day);

    final log = GlucoseLog(
      id: existing?.id ?? _idNow(),
      day: day,
      fastingValue: fastingValue,
      fastingAt: now,
      breakfastStartAt: existing?.breakfastStartAt,
      twoHourValue: existing?.twoHourValue,
      twoHourAt: existing?.twoHourAt,
      bloodPressure: existing?.bloodPressure,
    );

    await _box.put(log.id, log.toMap());
    return log;
  }

  static Future<GlucoseLog?> getByDay(DateTime day) async {
    final d = _dayOnly(day);
    for (final key in _box.keys) {
      final raw = _box.get(key);
      if (raw is Map) {
        final log = GlucoseLog.fromMap(raw);
        if (log.day == d) return log;
      }
    }
    return null;
  }

  static Future<GlucoseLog> setBreakfastStart(
      DateTime day, DateTime startAt) async {
    final existing = await getByDay(day);
    if (existing == null) {
      final log = GlucoseLog(
        id: _idNow(),
        day: _dayOnly(day),
        fastingValue: 0,
        fastingAt: DateTime.now(),
        breakfastStartAt: startAt,
      );
      await _box.put(log.id, log.toMap());
      return log;
    }

    final updated = GlucoseLog(
      id: existing.id,
      day: existing.day,
      fastingValue: existing.fastingValue,
      fastingAt: existing.fastingAt,
      breakfastStartAt: startAt,
      twoHourValue: existing.twoHourValue,
      twoHourAt: existing.twoHourAt,
      bloodPressure: existing.bloodPressure,
    );

    await _box.put(updated.id, updated.toMap());
    return updated;
  }

  static Future<GlucoseLog> setTwoHourValue(DateTime day, int value) async {
    final existing = await getByDay(day);
    final now = DateTime.now();
    if (existing == null) {
      final log = GlucoseLog(
        id: _idNow(),
        day: _dayOnly(day),
        fastingValue: 0,
        fastingAt: now,
        twoHourValue: value,
        twoHourAt: now,
      );
      await _box.put(log.id, log.toMap());
      return log;
    }

    final updated = GlucoseLog(
      id: existing.id,
      day: existing.day,
      fastingValue: existing.fastingValue,
      fastingAt: existing.fastingAt,
      breakfastStartAt: existing.breakfastStartAt,
      twoHourValue: value,
      twoHourAt: now,
      bloodPressure: existing.bloodPressure,
    );

    await _box.put(updated.id, updated.toMap());
    return updated;
  }

  static Future<GlucoseLog> setBloodPressure(
      DateTime day, String pressure) async {
    final existing = await getByDay(day);
    final now = DateTime.now();
    if (existing == null) {
      final log = GlucoseLog(
        id: _idNow(),
        day: _dayOnly(day),
        fastingValue: 0,
        fastingAt: now,
        bloodPressure: pressure,
      );
      await _box.put(log.id, log.toMap());
      return log;
    }

    final updated = GlucoseLog(
      id: existing.id,
      day: existing.day,
      fastingValue: existing.fastingValue,
      fastingAt: existing.fastingAt,
      breakfastStartAt: existing.breakfastStartAt,
      twoHourValue: existing.twoHourValue,
      twoHourAt: existing.twoHourAt,
      bloodPressure: pressure,
    );

    await _box.put(updated.id, updated.toMap());
    return updated;
  }

  static List<GlucoseLog> getAllSortedDesc() {
    final logs = <GlucoseLog>[];
    for (final key in _box.keys) {
      final raw = _box.get(key);
      if (raw is Map) logs.add(GlucoseLog.fromMap(raw));
    }
    logs.sort((a, b) => b.day.compareTo(a.day));
    return logs;
  }

  static List<GlucoseLog> getLastNDays(int days) {
    final all = getAllSortedDesc();
    final cutoff = _dayOnly(DateTime.now().subtract(Duration(days: days)));
    return all.where((e) => e.day.isAfter(cutoff) || e.day == cutoff).toList()
      ..sort((a, b) => a.day.compareTo(b.day));
  }
}
