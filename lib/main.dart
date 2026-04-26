import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:safety_eye/config/theme.dart';
import 'package:safety_eye/screens/splash/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:onnxruntime_v2/onnxruntime_v2.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3_flutter_libs/sqlite3_flutter_libs.dart';
import 'database/app_database.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  if (Platform.isAndroid) {
    await applyWorkaroundToOpenSqlite3OnOldAndroidVersions();
  }

  OrtEnv.instance.init();

  final prefs = await SharedPreferences.getInstance();
  final isArabic = prefs.getBool('isArabic') ?? false;
  final startLocale = isArabic ? const Locale('ar') : const Locale('en');
  final db = AppDatabase();

  runApp(
    MultiProvider(
      providers: [
        Provider<AppDatabase>.value(value: db),
      ],
      child: EasyLocalization(
        supportedLocales: const [
          Locale('en'),
          Locale('ar'),
        ],
        path: 'assets/translation',
        fallbackLocale: const Locale('en'),
        startLocale: startLocale,
        child: MyApp(prefs: prefs,),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  final SharedPreferences? prefs;
  const MyApp({super.key, required this.prefs});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Safety Eye',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      theme: AppTheme.themeData(context),
      home: SplashScreen(prefs: prefs!,),
    );
  }
}
