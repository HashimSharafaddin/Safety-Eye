import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/common_themes.dart';
import 'colors.dart';
import 'constants.dart';

class AppTheme {

  static ThemeData themeData(BuildContext context) {

    return ThemeData(
      useMaterial3: true,
      primaryColor: safetyOrange,
      scaffoldBackgroundColor: Colors.white,
      colorScheme: ColorScheme.fromSeed(
        seedColor: safetyOrange,
        primary: safetyOrange,
        brightness: Brightness.light,
      ),

      focusColor: colorPrimary,
      dividerColor: Colors.transparent,
      fontFamily: AppConstants.fontFamily,
      cardTheme:
      CardThemeData( surfaceTintColor: Colors.white),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: colorPrimary,
        selectionHandleColor: colorPrimary,
      ),

      appBarTheme:  AppBarTheme(
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          centerTitle: false,
          // backgroundColor: statusBarColor,
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.black54),
          titleTextStyle: cairoMedium.copyWith(fontSize: 18, color: Colors.black87)
      ),
      iconTheme: const IconThemeData(color: Colors.white),


      buttonTheme: Theme.of(context).buttonTheme.copyWith(colorScheme: const ColorScheme.light()),
    );
  }
}
