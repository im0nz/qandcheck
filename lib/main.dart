import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'storage/hive_boxes.dart';
import 'ui/home_page.dart';
import 'ui/settings_page.dart';
import 'ui/chart_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await HiveBoxes.init();
  runApp(const QandCheckApp());
}

class QandCheckApp extends StatelessWidget {
  const QandCheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: HiveBoxes.settingsBox.listenable(),
      builder: (context, box, _) {
        final highContrast = HiveBoxes.getHighContrast();
        final fontScale = HiveBoxes.getFontScale(); // خواندن ضریب فونت
        final isDarkMode = HiveBoxes.getDarkMode();

        // اعمال فونت وزیرمتن و ضرب کردن اندازه آن در عدد اسلایدر
        final lightTextTheme = GoogleFonts.vazirmatnTextTheme(ThemeData.light().textTheme)
            .apply(fontSizeFactor: fontScale, bodyColor: Colors.black87, displayColor: Colors.black87);

        final darkTextTheme = GoogleFonts.vazirmatnTextTheme(ThemeData.dark().textTheme)
            .apply(fontSizeFactor: fontScale, bodyColor: Colors.white, displayColor: Colors.white);

        return MaterialApp(
          title: 'قندچِک',
          debugShowCheckedModeBanner: false,
          themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: highContrast ? Colors.green : Colors.blue,
            brightness: Brightness.light,
            scaffoldBackgroundColor: highContrast ? Colors.white : null,
            textTheme: lightTextTheme,
            appBarTheme: AppBarTheme(
              titleTextStyle: GoogleFonts.vazirmatn(
                fontSize: 22 * fontScale, // بزرگ شدن تیتر بالا
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: highContrast ? Colors.green : Colors.blue,
            brightness: Brightness.dark,
            textTheme: darkTextTheme,
            appBarTheme: AppBarTheme(
              titleTextStyle: GoogleFonts.vazirmatn(
                fontSize: 22 * fontScale,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          initialRoute: '/',
          routes: {
            '/': (_) => const HomePage(),
            '/settings': (_) => const SettingsPage(),
            '/chart': (_) => const ChartPage(),
          },
        );
      },
    );
  }
}