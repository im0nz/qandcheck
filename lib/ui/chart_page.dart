import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;
import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/glucose_log.dart';
import '../storage/logs_repository.dart';
import '../utils/persian_date.dart';

class ChartPage extends StatefulWidget {
  const ChartPage({super.key});

  @override
  State<ChartPage> createState() => _ChartPageState();
}

class _ChartPageState extends State<ChartPage> {
  String _selectedRange = '7';

  List<GlucoseLog> _getFilteredLogs() {
    final days = int.parse(_selectedRange);
    return LogsRepository.getLastNDays(days);
  }

  Future<void> _exportToFile(String format) async {
    try {
      final logs = LogsRepository.getAllSortedDesc();
      if (logs.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('هنوز داده‌ای ثبت نشده است')),
          );
        }
        return;
      }

      String? filePath;

      if (format == 'pdf') {
        filePath = await _generatePdfReport(logs);
      } else {
        String content = '';
        String filename = '';

        if (format == 'txt') {
          content = _generateTxtReport(logs);
          filename =
          'qandcheck_${DateTime.now().toIso8601String().split("T")[0]}.txt';
        } else if (format == 'csv') {
          content = _generateCsvReport(logs);
          filename =
          'qandcheck_${DateTime.now().toIso8601String().split("T")[0]}.csv';
        }

        filePath = await _saveFile(filename, content);
      }

      if (mounted && filePath != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✓ فایل در پوشه دانلودها ذخیره شد:\n${filePath.split('/').last}'),
            duration: const Duration(seconds: 4),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطا در ذخیره فایل: $e')),
        );
      }
    }
  }

  Future<String?> _saveFile(String filename, String content) async {
    try {
      if (Platform.isAndroid) {
        final downloadPath = '/storage/emulated/0/Download/$filename';
        final file = File(downloadPath);
        await file.writeAsString(content, encoding: utf8);
        return downloadPath;
      } else {
        final dir = await getApplicationDocumentsDirectory();
        final file = File('${dir.path}/$filename');
        await file.writeAsString(content, encoding: utf8);
        return file.path;
      }
    } catch (e) {
      return null;
    }
  }

  Future<String?> _generatePdfReport(List<GlucoseLog> logs) async {
    final pdf = pw.Document();

    final fastingValues = logs
        .where((l) => l.fastingValue > 0)
        .map((l) => l.fastingValue)
        .toList();
    final twoHourValues = logs
        .where((l) => l.twoHourValue != null)
        .map((l) => l.twoHourValue!)
        .toList();

    final fastingAvg = fastingValues.isEmpty
        ? 0
        : (fastingValues.reduce((a, b) => a + b) / fastingValues.length)
        .round();
    final twoHourAvg = twoHourValues.isEmpty
        ? 0
        : (twoHourValues.reduce((a, b) => a + b) / twoHourValues.length)
        .round();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            pw.Container(
              padding: const pw.EdgeInsets.all(20),
              decoration: pw.BoxDecoration(
                color: PdfColors.blue50,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Qandcheck Blood Glucose Report',
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue900,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    'Comprehensive Blood Sugar Management',
                    style: const pw.TextStyle(
                      fontSize: 14,
                      color: PdfColors.blue700,
                    ),
                  ),
                  pw.SizedBox(height: 12),
                  pw.Divider(color: PdfColors.blue200),
                  pw.SizedBox(height: 8),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Generated: ${intl.DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                      pw.Text(
                        'Total Records: ${logs.length}',
                        style: pw.TextStyle(
                            fontSize: 10, fontWeight: pw.FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 24),

            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Statistical Summary',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 12),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                    children: [
                      _buildPdfStatBox('Avg Fasting', '$fastingAvg mg/dL',
                          PdfColors.blue),
                      _buildPdfStatBox('Avg 2-Hour', '$twoHourAvg mg/dL',
                          PdfColors.green),
                      _buildPdfStatBox('Total Days', '${logs.length}',
                          PdfColors.orange),
                    ],
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 24),

            pw.Text(
              'Detailed Records',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 12),

            pw.Table.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.blue,
              ),
              cellAlignment: pw.Alignment.center,
              cellPadding: const pw.EdgeInsets.all(8),
              border: pw.TableBorder.all(color: PdfColors.grey300),
              headers: ['Date', 'Fasting (mg/dL)', '2-Hour (mg/dL)', 'BP'],
              data: logs.reversed.map((log) {
                return [
                  intl.DateFormat('yyyy-MM-dd').format(log.day),
                  log.fastingValue == 0 ? '-' : '${log.fastingValue}',
                  log.twoHourValue?.toString() ?? '-',
                  log.bloodPressure ?? '-',
                ];
              }).toList(),
            ),

            pw.SizedBox(height: 24),

            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Blood Sugar Level Guidelines (for diabetics):',
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  _buildPdfGuideline('< 130 mg/dL', 'Well Controlled', PdfColors.green),
                  _buildPdfGuideline('130-179 mg/dL', 'Needs Attention', PdfColors.orange),
                  _buildPdfGuideline('≥ 180 mg/dL', 'High Risk', PdfColors.red),
                ],
              ),
            ),
          ];
        },
        footer: (pw.Context context) {
          return pw.Container(
            alignment: pw.Alignment.center,
            margin: const pw.EdgeInsets.only(top: 16),
            child: pw.Column(
              children: [
                pw.Divider(color: PdfColors.grey300),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Qandcheck - Blood Glucose Management App',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                pw.Text(
                  'Developed by Iman Asgharpour | Page ${context.pageNumber}/${context.pagesCount}',
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey600,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    try {
      final filename =
          'qandcheck_${DateTime.now().toIso8601String().split("T")[0]}.pdf';

      if (Platform.isAndroid) {
        final downloadPath = '/storage/emulated/0/Download/$filename';
        final file = File(downloadPath);
        await file.writeAsBytes(await pdf.save());
        return downloadPath;
      } else {
        final dir = await getApplicationDocumentsDirectory();
        final file = File('${dir.path}/$filename');
        await file.writeAsBytes(await pdf.save());
        return file.path;
      }
    } catch (e) {
      return null;
    }
  }

  pw.Widget _buildPdfStatBox(String label, String value, PdfColor color) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: color.shade(0.1),
        border: pw.Border.all(color: color.shade(0.3)),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildPdfGuideline(String range, String status, PdfColor color) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        children: [
          pw.Container(
            width: 12,
            height: 12,
            decoration: pw.BoxDecoration(
              color: color,
              shape: pw.BoxShape.circle,
            ),
          ),
          pw.SizedBox(width: 8),
          pw.Text(
            '$range - $status',
            style: const pw.TextStyle(fontSize: 10),
          ),
        ],
      ),
    );
  }

  String _generateTxtReport(List<GlucoseLog> logs) {
    final buf = StringBuffer();
    buf.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    buf.writeln('           گزارش قند خون - قندچِک');
    buf.writeln('           Qandcheck Blood Glucose Report');
    buf.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    buf.writeln('تاریخ تهیه: ${formatJalali(DateTime.now())}');
    buf.writeln('تعداد رکورد: ${logs.length}');
    buf.writeln('توسعه‌دهنده: Iman Asgharpour');
    buf.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n');

    for (final log in logs.reversed) {
      buf.writeln('📅 تاریخ: ${formatJalali(log.day)}');
      buf.writeln(
          '   ├─ قند ناشتا: ${log.fastingValue == 0 ? "ثبت نشده" : log.fastingValue} mg/dL');
      buf.writeln(
          '   ├─ قند 2 ساعت بعد: ${log.twoHourValue?.toString() ?? "ثبت نشده"} mg/dL');
      buf.writeln('   └─ فشار خون: ${log.bloodPressure ?? "ثبت نشده"}');
      buf.writeln('');
    }

    buf.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    buf.writeln('ساخته شده با قندچِک - Qandcheck');
    buf.writeln('Developer: Iman Asgharpour');
    return buf.toString();
  }

  String _generateCsvReport(List<GlucoseLog> logs) {
    final buf = StringBuffer();
    buf.writeln('# Qandcheck Blood Glucose Report');
    buf.writeln('# Developer: Iman Asgharpour');
    buf.writeln('# Generated: ${DateTime.now().toIso8601String()}');
    buf.writeln(
        'Date,Fasting Glucose (mg/dL),2-Hour Glucose (mg/dL),Blood Pressure');

    for (final log in logs.reversed) {
      final date = intl.DateFormat('yyyy-MM-dd').format(log.day);
      final fasting =
      log.fastingValue == 0 ? '' : log.fastingValue.toString();
      final twoHour = log.twoHourValue?.toString() ?? '';
      final pressure = log.bloodPressure ?? '';
      buf.writeln('$date,$fasting,$twoHour,"$pressure"');
    }

    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final logs = _getFilteredLogs();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('نمودار و آمار'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'بازه زمانی',
                      style:
                      TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: ['7', '14', '30', '90'].map((days) {
                        final isSelected = _selectedRange == days;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ElevatedButton(
                              onPressed: () =>
                                  setState(() => _selectedRange = days),
                              style: ElevatedButton.styleFrom(
                                // هماهنگ‌سازی رنگ دکمه‌ها برای حالت شب و روز
                                backgroundColor: isSelected
                                    ? Theme.of(context).colorScheme.primary
                                    : (isDark ? Colors.grey.shade800 : Colors.grey.shade300),
                                foregroundColor: isSelected
                                    ? Theme.of(context).colorScheme.onPrimary
                                    : (isDark ? Colors.white : Colors.black87),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                              ),
                              child: Text('$days روز'),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (logs.isNotEmpty) ...[
              _buildChart(logs, 'قند ناشتا', true),
              const SizedBox(height: 20),
              _buildChart(logs, 'قند ۲ ساعت بعد', false),
              const SizedBox(height: 20),
              _buildStatistics(logs),
            ] else
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    'داده‌ای برای این بازه وجود ندارد',
                    style: TextStyle(
                      fontSize: 16,
                      color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            const SizedBox(height: 24),
            _buildExportButtons(isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildChart(List<GlucoseLog> logs, String title, bool isFasting) {
    const maxHeight = 200.0;
    const barWidth = 50.0;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final filteredLogs = logs.where((log) {
      if (isFasting) {
        return log.fastingValue > 0;
      } else {
        return log.twoHourValue != null && log.twoHourValue! > 0;
      }
    }).toList();

    if (filteredLogs.isEmpty) {
      return Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Center(
                child: Text(
                  'هنوز داده‌ای ثبت نشده',
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style:
                const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: filteredLogs.map((log) {
                  final value =
                  isFasting ? log.fastingValue : (log.twoHourValue ?? 0);
                  final double height = (value.toDouble() / 250 * maxHeight)
                      .clamp(20.0, maxHeight);

                  final isControlled = value < 130;
                  final isModerate = value >= 130 && value < 180;
                  final isHigh = value >= 180;

                  Color barColor = isDark ? Colors.grey.shade600 : Colors.grey.shade400;
                  if (isControlled) barColor = isDark ? Colors.green.shade400 : Colors.green;
                  if (isModerate) barColor = isDark ? Colors.orange.shade400 : Colors.orange;
                  if (isHigh) barColor = isDark ? Colors.red.shade400 : Colors.red;

                  final fullDate = formatJalali(log.day);
                  final parts = fullDate.split('/');
                  final shortDate = parts.length >= 3
                      ? '${parts[1]}/${parts[2].split(' ')[0]}'
                      : fullDate.split(' ')[0];

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Column(
                      children: [
                        Text(
                          '$value',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14),
                          textDirection: TextDirection.ltr,
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: barWidth,
                          height: height,
                          decoration: BoxDecoration(
                            color: barColor,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: barColor.withOpacity(isDark ? 0.2 : 0.4),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              )
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: barWidth,
                          child: Text(
                            shortDate,
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w500),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                // پس‌زمینه راهنما تاریک شد
                  color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('راهنمای سطح قند برای مبتلایان به دیابت:',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  _buildLegendRow(isDark ? Colors.green.shade400 : Colors.green, 'کنترل شده (< 130)'),
                  const SizedBox(height: 8),
                  _buildLegendRow(isDark ? Colors.orange.shade400 : Colors.orange, 'نیاز به مراقبت (130-179)'),
                  const SizedBox(height: 8),
                  _buildLegendRow(isDark ? Colors.red.shade400 : Colors.red, 'خطرناک (≥ 180)'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendRow(Color color, String text) {
    return Row(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
      ],
    );
  }

  Widget _buildStatistics(List<GlucoseLog> logs) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final fastingValues = logs
        .where((l) => l.fastingValue > 0)
        .map((l) => l.fastingValue)
        .toList();
    final twoHourValues = logs
        .where((l) => l.twoHourValue != null)
        .map((l) => l.twoHourValue!)
        .toList();

    final fastingAvg = fastingValues.isEmpty
        ? 0
        : (fastingValues.reduce((a, b) => a + b) / fastingValues.length)
        .round();
    final twoHourAvg = twoHourValues.isEmpty
        ? 0
        : (twoHourValues.reduce((a, b) => a + b) / twoHourValues.length)
        .round();

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('آمار',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                    child: _buildStatBox(
                        'میانگین ناشتا', '$fastingAvg', Colors.blue, isDark)),
                const SizedBox(width: 12),
                Expanded(
                    child: _buildStatBox(
                        'میانگین 2 ساعت', '$twoHourAvg', Colors.green, isDark)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: _buildStatBox(
                        'کل رکوردها', '${logs.length}', Colors.purple, isDark)),
                const SizedBox(width: 12),
                Expanded(
                    child: _buildStatBox('روزهای ثبت',
                        '${logs.where((l) => l.fastingValue > 0).length}', Colors.orange, isDark)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatBox(String label, String value, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        // رنگ‌بندی جعبه‌های آمار برای حالت شب
        color: isDark ? color.withOpacity(0.15) : color.withOpacity(0.1),
        border: Border.all(color: color.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(label,
              style:
              const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isDark ? color.withOpacity(0.9) : color,
              ),
              textDirection: TextDirection.ltr),
        ],
      ),
    );
  }

  Widget _buildExportButtons(bool isDark) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('دریافت خروجی',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(
              'فایل‌ها در پوشه Download گوشی ذخیره می‌شوند',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 16),
            _buildExportButton(
                'pdf', Icons.picture_as_pdf, 'دانلود PDF (حرفه‌ای)', Colors.red.shade700),
            const SizedBox(height: 12),
            _buildExportButton(
                'txt', Icons.description, 'دانلود TXT', Colors.blue.shade700),
            const SizedBox(height: 12),
            _buildExportButton(
                'csv', Icons.table_chart, 'دانلود CSV (اکسل)', Colors.green.shade700),
          ],
        ),
      ),
    );
  }

  Widget _buildExportButton(
      String format, IconData icon, String label, Color color) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () => _exportToFile(format),
        icon: Icon(icon),
        label: Text(label, style: const TextStyle(fontSize: 16)),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}