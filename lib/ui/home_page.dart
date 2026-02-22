import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_alarm_clock/flutter_alarm_clock.dart';
import '../models/glucose_log.dart';
import '../storage/hive_boxes.dart';
import '../storage/logs_repository.dart';
import '../utils/persian_date.dart';
import 'chart_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _fastingCtrl = TextEditingController();
  final _twoHourCtrl = TextEditingController();
  final _pressureCtrl = TextEditingController();

  @override
  void dispose() {
    _fastingCtrl.dispose();
    _twoHourCtrl.dispose();
    _pressureCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveFasting() async {
    final v = int.tryParse(_fastingCtrl.text.trim());
    if (v == null || v <= 0) {
      _showError('لطفاً یک عدد معتبر بیشتر از صفر وارد کنید');
      return;
    }
    await LogsRepository.upsertFasting(fastingValue: v);
    _fastingCtrl.clear();
    if (mounted) setState(() {});
  }

  Future<void> _saveTwoHour() async {
    final v = int.tryParse(_twoHourCtrl.text.trim());
    if (v == null || v <= 0) {
      _showError('لطفاً یک عدد معتبر بیشتر از صفر وارد کنید');
      return;
    }
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    await LogsRepository.setTwoHourValue(day, v);
    _twoHourCtrl.clear();
    if (mounted) setState(() {});
  }

  Future<void> _savePressure() async {
    final v = _pressureCtrl.text.trim();
    if (v.isEmpty) {
      _showError('لطفاً فشار خون را وارد کنید');
      return;
    }
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    await LogsRepository.setBloodPressure(day, v);
    _pressureCtrl.clear();
    if (mounted) setState(() {});
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _shareTodayLog(GlucoseLog? log) {
    if (log == null) {
      _showError('هنوز برای امروز رکوردی ثبت نکرده‌اید.');
      return;
    }
    String msg = 'گزارش قند خون امروز (${formatJalali(log.day)}):\n';
    if (log.fastingValue > 0) msg += '🩸 قند ناشتا: ${log.fastingValue}\n';
    if (log.twoHourValue != null) msg += '🩸 قند ۲ ساعت بعد: ${log.twoHourValue}\n';
    if (log.bloodPressure != null) msg += '💓 فشار خون: ${log.bloodPressure}\n';
    msg += '\n(ارسال شده از اپلیکیشن قندچِک)';
    Share.share(msg);
  }

  String _toEnglishNumber(String text) {
    const persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    const englishDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    String result = text;
    for (int i = 0; i < 10; i++) {
      result = result.replaceAll(persianDigits[i], englishDigits[i]);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('قندچِک'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(HiveBoxes.getDarkMode() ? Icons.light_mode : Icons.dark_mode),
            tooltip: 'تغییر تم رنگی',
            onPressed: () {
              HiveBoxes.setDarkMode(!HiveBoxes.getDarkMode());
            },
          ),
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/settings'),
            icon: const Icon(Icons.settings),
            tooltip: 'تنظیمات',
          ),
        ],
      ),
      body: ValueListenableBuilder(
        valueListenable: HiveBoxes.logsBox.listenable(),
        builder: (context, box, _) {
          final today = DateTime.now();
          final day = DateTime(today.year, today.month, today.day);
          final todayLogFuture = LogsRepository.getByDay(day);

          return FutureBuilder<GlucoseLog?>(
            future: todayLogFuture,
            builder: (context, snapshot) {
              final log = snapshot.data;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'امروز: ${formatJalali(today)}',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        IconButton(
                          icon: Icon(Icons.share, color: Theme.of(context).colorScheme.primary),
                          onPressed: () => _shareTodayLog(log),
                          tooltip: 'ارسال گزارش امروز',
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const LogbookPage()),
                            ),
                            icon: const Icon(Icons.book),
                            label: const Text('دفترچه'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              backgroundColor: Theme.of(context).colorScheme.primary,
                              foregroundColor: Theme.of(context).colorScheme.onPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const ChartPage()),
                            ),
                            icon: const Icon(Icons.show_chart),
                            label: const Text('نمودار'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _buildInputCard(
                      title: 'قند ناشتا',
                      icon: Icons.bloodtype,
                      controller: _fastingCtrl,
                      hint: 'مثلاً 110',
                      currentValue: log?.fastingValue != null &&
                          log!.fastingValue > 0
                          ? '${log.fastingValue}'
                          : null,
                      onSave: _saveFasting,
                    ),
                    const SizedBox(height: 16),
                    _buildInputCard(
                      title: 'قند ۲ ساعت بعد',
                      icon: Icons.schedule,
                      controller: _twoHourCtrl,
                      hint: 'مثلاً 160',
                      currentValue: log?.twoHourValue?.toString(),
                      onSave: _saveTwoHour,
                      showAlarmBtn: true,
                    ),
                    const SizedBox(height: 16),
                    _buildInputCard(
                      title: 'فشار خون',
                      icon: Icons.favorite,
                      controller: _pressureCtrl,
                      hint: 'مثلاً 120/80',
                      currentValue: log?.bloodPressure,
                      onSave: _savePressure,
                      isNumber: false,
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildInputCard({
    required String title,
    required IconData icon,
    required TextEditingController controller,
    required String hint,
    required VoidCallback onSave,
    String? currentValue,
    bool isNumber = true,
    bool showAlarmBtn = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary, size: 28),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            if (currentValue != null) ...[
              const SizedBox(height: 8),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark ? Colors.green.withOpacity(0.15) : Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.withOpacity(0.4)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'مقدار فعلی: ${_toEnglishNumber(currentValue)}',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                      textDirection: TextDirection.ltr,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    keyboardType:
                    isNumber ? TextInputType.number : TextInputType.text,
                    style: const TextStyle(fontSize: 18),
                    decoration: InputDecoration(
                      hintText: hint,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: onSave,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 14),
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'ثبت',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            if (showAlarmBtn) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    final now = DateTime.now();
                    final alarm = now.add(const Duration(hours: 2));
                    FlutterAlarmClock.createAlarm(
                        hour: alarm.hour,
                        minutes: alarm.minute,
                        title: 'تست قند ۲ ساعته (قندچِک)'
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('ساعت گوشی برای ۲ ساعت بعد کوک شد!'))
                    );
                  },
                  icon: const Icon(Icons.alarm_add),
                  label: const Text('تنظیم زنگ هشدار برای ۲ ساعت بعد'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.orange.shade800,
                    side: BorderSide(color: Colors.orange.shade300),
                  ),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}

// صفحه دفترچه
class LogbookPage extends StatefulWidget {
  const LogbookPage({super.key});

  @override
  State<LogbookPage> createState() => _LogbookPageState();
}

class _LogbookPageState extends State<LogbookPage> {
  String _toEnglishNumber(String text) {
    const persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    const englishDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    String result = text;
    for (int i = 0; i < 10; i++) {
      result = result.replaceAll(persianDigits[i], englishDigits[i]);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    // گرفتن وضعیت دارک مود برای تغییر رنگ خودکار دفترچه
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ValueListenableBuilder(
      valueListenable: HiveBoxes.logsBox.listenable(),
      builder: (context, box, _) {
        final logs = LogsRepository.getAllSortedDesc();

        return Scaffold(
          appBar: AppBar(
            title: const Text('دفترچه'),
            centerTitle: true,
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showPersianDatePicker(context),
            icon: const Icon(Icons.add),
            label: const Text('افزودن روز جدید'),
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
          ),
          body: logs.isEmpty
              ? const Center(
            child: Text(
              'هنوز رکوردی ثبت نشده',
              style: TextStyle(fontSize: 18),
            ),
          )
              : ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: logs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final e = logs[i];
              final isEven = i % 2 == 0;

              // تشخیص هوشمند رنگ‌ها بر اساس روز و شب بودن تم
              final cardColor = isEven
                  ? (isDark ? Colors.blue.withOpacity(0.1) : Colors.blue.shade50)
                  : (isDark ? Colors.green.withOpacity(0.1) : Colors.green.shade50);

              final borderColor = isEven
                  ? (isDark ? Colors.blue.withOpacity(0.4) : Colors.blue.shade200)
                  : (isDark ? Colors.green.withOpacity(0.4) : Colors.green.shade200);

              return Card(
                elevation: 4,
                color: cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: borderColor,
                    width: 2,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_today,
                                color: isEven ? (isDark ? Colors.blue.shade300 : Colors.blue) : (isDark ? Colors.green.shade300 : Colors.green),
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                formatJalali(e.day),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.orange),
                            onPressed: () => _showEditDialog(context, e),
                          ),
                        ],
                      ),
                      const Divider(height: 20),
                      _buildInfoRow(
                        Icons.bloodtype,
                        'قند ناشتا',
                        e.fastingValue == 0 ? '-' : '${e.fastingValue}',
                        isDark ? Colors.red.shade300 : Colors.red,
                        isDark,
                      ),
                      const SizedBox(height: 8),
                      _buildInfoRow(
                        Icons.schedule,
                        'قند ۲ ساعت بعد',
                        e.twoHourValue?.toString() ?? '-',
                        isDark ? Colors.orange.shade300 : Colors.orange,
                        isDark,
                      ),
                      const SizedBox(height: 8),
                      _buildInfoRow(
                        Icons.favorite,
                        'فشار خون',
                        e.bloodPressure ?? '-',
                        isDark ? Colors.pink.shade300 : Colors.pink,
                        isDark,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(
      IconData icon, String label, String value, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
          ),
          Text(
            _toEnglishNumber(value),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textDirection: TextDirection.ltr,
          ),
        ],
      ),
    );
  }

  void _showPersianDatePicker(BuildContext context) async {
    final now = Jalali.now();
    int selectedYear = now.year;
    int selectedMonth = now.month;
    int selectedDay = now.day;

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final daysInMonth = Jalali(selectedYear, selectedMonth).monthLength;

            if (selectedDay > daysInMonth) {
              selectedDay = daysInMonth;
            }

            return AlertDialog(
              title: const Text('انتخاب تاریخ شمسی'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    value: selectedYear,
                    decoration: const InputDecoration(
                      labelText: 'سال',
                      border: OutlineInputBorder(),
                    ),
                    items: List.generate(10, (i) => now.year - i)
                        .map((year) => DropdownMenuItem(
                      value: year,
                      child: Text('$year'),
                    ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedYear = val);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: selectedMonth,
                    decoration: const InputDecoration(
                      labelText: 'ماه',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('فروردین')),
                      DropdownMenuItem(value: 2, child: Text('اردیبهشت')),
                      DropdownMenuItem(value: 3, child: Text('خرداد')),
                      DropdownMenuItem(value: 4, child: Text('تیر')),
                      DropdownMenuItem(value: 5, child: Text('مرداد')),
                      DropdownMenuItem(value: 6, child: Text('شهریور')),
                      DropdownMenuItem(value: 7, child: Text('مهر')),
                      DropdownMenuItem(value: 8, child: Text('آبان')),
                      DropdownMenuItem(value: 9, child: Text('آذر')),
                      DropdownMenuItem(value: 10, child: Text('دی')),
                      DropdownMenuItem(value: 11, child: Text('بهمن')),
                      DropdownMenuItem(value: 12, child: Text('اسفند')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedMonth = val);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: selectedDay,
                    decoration: const InputDecoration(
                      labelText: 'روز',
                      border: OutlineInputBorder(),
                    ),
                    items: List.generate(daysInMonth, (i) => i + 1)
                        .map((day) => DropdownMenuItem(
                      value: day,
                      child: Text('$day'),
                    ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedDay = val);
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('انصراف'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final jalaliDate =
                    Jalali(selectedYear, selectedMonth, selectedDay);
                    final gregorianDate = jalaliDate.toDateTime();
                    final day = DateTime(gregorianDate.year,
                        gregorianDate.month, gregorianDate.day);

                    Navigator.pop(ctx);

                    final existing = await LogsRepository.getByDay(day);

                    if (context.mounted) {
                      if (existing != null) {
                        _showEditDialog(context, existing);
                      } else {
                        _showAddDataDialog(context, day);
                      }
                    }
                  },
                  child: const Text('تأیید'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showAddDataDialog(BuildContext context, DateTime day) {
    final fastingCtrl = TextEditingController();
    final twoHourCtrl = TextEditingController();
    final pressureCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('افزودن داده برای ${formatJalali(day)}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: fastingCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'قند ناشتا',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: twoHourCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'قند ۲ ساعت بعد',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: pressureCtrl,
                decoration: const InputDecoration(
                  labelText: 'فشار خون',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            onPressed: () async {
              final fastingText = fastingCtrl.text.trim();
              final twoHourText = twoHourCtrl.text.trim();
              final pressure = pressureCtrl.text.trim();

              int fasting = 0;
              if (fastingText.isNotEmpty) {
                fasting = int.tryParse(fastingText) ?? 0;
                if (fasting < 0) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('قند ناشتا باید مثبت باشد')),
                  );
                  return;
                }
              }

              int? twoHour;
              if (twoHourText.isNotEmpty) {
                twoHour = int.tryParse(twoHourText);
                if (twoHour != null && twoHour < 0) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('قند ۲ ساعت باید مثبت باشد')),
                  );
                  return;
                }
              }

              if (fasting == 0 && twoHour == null && pressure.isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('حداقل یک مقدار وارد کنید')),
                );
                return;
              }

              final newLog = GlucoseLog(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                day: day,
                fastingValue: fasting,
                fastingAt: DateTime.now(),
                twoHourValue: twoHour,
                twoHourAt: twoHour != null ? DateTime.now() : null,
                bloodPressure: pressure.isNotEmpty ? pressure : null,
              );

              await HiveBoxes.logsBox.put(newLog.id, newLog.toMap());

              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext context, GlucoseLog log) {
    final fastingCtrl = TextEditingController(
        text: log.fastingValue > 0 ? log.fastingValue.toString() : '');
    final twoHourCtrl =
    TextEditingController(text: log.twoHourValue?.toString() ?? '');
    final pressureCtrl = TextEditingController(text: log.bloodPressure ?? '');

    DateTime editableDate = log.day;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;

          return AlertDialog(
            title: const Text('ویرایش رکورد'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.blue.withOpacity(0.15) : Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.calendar_today,
                                color: Theme.of(context).colorScheme.primary, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              formatJalali(editableDate),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        ElevatedButton.icon(
                          onPressed: () async {
                            final newDate =
                            await _pickDateForEdit(context, editableDate);
                            if (newDate != null) {
                              setDialogState(() {
                                editableDate = newDate;
                              });
                            }
                          },
                          icon: const Icon(Icons.edit, size: 16),
                          label: const Text('تغییر'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: fastingCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'قند ناشتا',
                      border: OutlineInputBorder(),
                      hintText: 'مثلاً 110',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: twoHourCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'قند ۲ ساعت بعد',
                      border: OutlineInputBorder(),
                      hintText: 'مثلاً 160',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pressureCtrl,
                    decoration: const InputDecoration(
                      labelText: 'فشار خون',
                      border: OutlineInputBorder(),
                      hintText: 'مثلاً 120/80',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('انصراف'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final fastingText = fastingCtrl.text.trim();
                  final twoHourText = twoHourCtrl.text.trim();
                  final pressure = pressureCtrl.text.trim();

                  int fasting = 0;
                  if (fastingText.isNotEmpty) {
                    final parsed = int.tryParse(fastingText);
                    if (parsed == null || parsed < 0) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(
                            content: Text('قند ناشتا باید یک عدد معتبر باشد')),
                      );
                      return;
                    }
                    fasting = parsed;
                  }

                  int? twoHour;
                  if (twoHourText.isNotEmpty) {
                    final parsed = int.tryParse(twoHourText);
                    if (parsed == null || parsed < 0) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(
                            content:
                            Text('قند ۲ ساعت باید یک عدد معتبر باشد')),
                      );
                      return;
                    }
                    twoHour = parsed;
                  }

                  if (editableDate != log.day) {
                    final existingNewDate =
                    await LogsRepository.getByDay(editableDate);
                    if (existingNewDate != null &&
                        existingNewDate.id != log.id) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'برای این تاریخ قبلاً رکورد ثبت شده است')),
                        );
                      }
                      return;
                    }

                    await HiveBoxes.logsBox.delete(log.id);

                    final newLog = GlucoseLog(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      day: editableDate,
                      fastingValue: fasting,
                      fastingAt: log.fastingAt,
                      breakfastStartAt: log.breakfastStartAt,
                      twoHourValue: twoHour,
                      twoHourAt:
                      twoHour != null ? DateTime.now() : log.twoHourAt,
                      bloodPressure: pressure.isNotEmpty ? pressure : null,
                    );

                    await HiveBoxes.logsBox.put(newLog.id, newLog.toMap());
                  } else {
                    final updated = GlucoseLog(
                      id: log.id,
                      day: log.day,
                      fastingValue: fasting,
                      fastingAt: log.fastingAt,
                      breakfastStartAt: log.breakfastStartAt,
                      twoHourValue: twoHour,
                      twoHourAt:
                      twoHour != null ? DateTime.now() : log.twoHourAt,
                      bloodPressure: pressure.isNotEmpty ? pressure : null,
                    );

                    await HiveBoxes.logsBox.put(updated.id, updated.toMap());
                  }

                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('ذخیره'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<DateTime?> _pickDateForEdit(
      BuildContext context, DateTime currentDate) async {
    final currentJalali = Jalali.fromDateTime(currentDate);
    int selectedYear = currentJalali.year;
    int selectedMonth = currentJalali.month;
    int selectedDay = currentJalali.day;

    final now = Jalali.now();

    return await showDialog<DateTime>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final daysInMonth = Jalali(selectedYear, selectedMonth).monthLength;

            if (selectedDay > daysInMonth) {
              selectedDay = daysInMonth;
            }

            return AlertDialog(
              title: const Text('انتخاب تاریخ جدید'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    value: selectedYear,
                    decoration: const InputDecoration(
                      labelText: 'سال',
                      border: OutlineInputBorder(),
                    ),
                    items: List.generate(10, (i) => now.year - i)
                        .map((year) => DropdownMenuItem(
                      value: year,
                      child: Text('$year'),
                    ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedYear = val);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: selectedMonth,
                    decoration: const InputDecoration(
                      labelText: 'ماه',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('فروردین')),
                      DropdownMenuItem(value: 2, child: Text('اردیبهشت')),
                      DropdownMenuItem(value: 3, child: Text('خرداد')),
                      DropdownMenuItem(value: 4, child: Text('تیر')),
                      DropdownMenuItem(value: 5, child: Text('مرداد')),
                      DropdownMenuItem(value: 6, child: Text('شهریور')),
                      DropdownMenuItem(value: 7, child: Text('مهر')),
                      DropdownMenuItem(value: 8, child: Text('آبان')),
                      DropdownMenuItem(value: 9, child: Text('آذر')),
                      DropdownMenuItem(value: 10, child: Text('دی')),
                      DropdownMenuItem(value: 11, child: Text('بهمن')),
                      DropdownMenuItem(value: 12, child: Text('اسفند')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedMonth = val);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: selectedDay,
                    decoration: const InputDecoration(
                      labelText: 'روز',
                      border: OutlineInputBorder(),
                    ),
                    items: List.generate(daysInMonth, (i) => i + 1)
                        .map((day) => DropdownMenuItem(
                      value: day,
                      child: Text('$day'),
                    ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedDay = val);
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, null),
                  child: const Text('انصراف'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final jalaliDate =
                    Jalali(selectedYear, selectedMonth, selectedDay);
                    final gregorianDate = jalaliDate.toDateTime();
                    final day = DateTime(gregorianDate.year,
                        gregorianDate.month, gregorianDate.day);
                    Navigator.pop(ctx, day);
                  },
                  child: const Text('تأیید'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}