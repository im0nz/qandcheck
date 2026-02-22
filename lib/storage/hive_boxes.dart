import 'package:hive/hive.dart';

class HiveBoxes {
  static const String logsBoxName = 'glucose_logs';
  static const String settingsBoxName = 'settings';

  static late Box logsBox;
  static late Box settingsBox;

  static Future<void> init() async {
    logsBox = await Hive.openBox(logsBoxName);
    settingsBox = await Hive.openBox(settingsBoxName);
  }

  static const _kHighContrast = 'high_contrast';
  static const _kFontScale = 'font_scale'; // برای تعیین دقیق اندازه فونت
  static const _kTestDays = 'test_days';
  static const _kDarkMode = 'dark_mode';

  static bool getDarkMode() =>
      settingsBox.get(_kDarkMode, defaultValue: false) as bool;

  static Future<void> setDarkMode(bool value) =>
      settingsBox.put(_kDarkMode, value);

  static bool getHighContrast() =>
      settingsBox.get(_kHighContrast, defaultValue: false) as bool;

  static Future<void> setHighContrast(bool value) =>
      settingsBox.put(_kHighContrast, value);

  // دریافت ضریب اندازه فونت (پیش‌فرض ۱.۰ است، می‌تواند تا ۱.۵ بزرگ شود)
  static double getFontScale() =>
      settingsBox.get(_kFontScale, defaultValue: 1.0) as double;

  static Future<void> setFontScale(double value) =>
      settingsBox.put(_kFontScale, value);

  static List<int> getTestDays() {
    final raw = settingsBox.get(_kTestDays);
    if (raw is List) {
      return raw.whereType<int>().toList();
    }
    return <int>[2, 5];
  }

  static Future<void> setTestDays(List<int> days) =>
      settingsBox.put(_kTestDays, days);
}