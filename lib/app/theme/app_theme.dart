// EN: Central Material theme definition for the app. Faz 17 replaced the
//     Faz 10 light theme with a dark, gold-accented "career mode" look
//     (project owner supplied a reference screenshot and asked for an
//     almost 1:1 visual match) — near-black scaffold/card backgrounds, a
//     warm-gold primary interactive color, and rounder, slightly bolder
//     shapes throughout. [AppTheme.dark] is the ONLY theme the app ships
//     (see app.dart — `themeMode: ThemeMode.dark` forces it regardless of
//     the device's system setting), since there's no light/dark toggle
//     anywhere in this app's design.
// TR: Uygulamanın merkezi Material tema tanımı. Faz 17, Faz 10'un açık
//     temasının yerine koyu, altın vurgulu bir "kariyer modu" görünümü
//     getirdi (proje sahibi bir referans ekran görüntüsü verip neredeyse
//     birebir görsel eşleşme istedi) — neredeyse siyah scaffold/kart arka
//     planları, sıcak altın bir ana etkileşim rengi, ve genelinde daha
//     yuvarlak, biraz daha kalın şekiller. [AppTheme.dark], uygulamanın
//     gönderdiği TEK temadır (bkz. app.dart — `themeMode: ThemeMode.dark`,
//     cihazın sistem ayarından bağımsız olarak bunu zorlar), çünkü bu
//     uygulamanın tasarımında hiçbir yerde açık/koyu geçişi yok.
import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static ThemeData get dark {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.accent,
      secondary: AppColors.accentBright,
      surface: AppColors.surface,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: colorScheme,
      textTheme: ThemeData.dark().textTheme.apply(
            bodyColor: AppColors.textPrimary,
            displayColor: AppColors.textPrimary,
          ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: IconThemeData(color: AppColors.textPrimary),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.accent),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: AppColors.surfaceElevated,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: AppColors.accent,
          selectedForegroundColor: Colors.black,
          foregroundColor: AppColors.textPrimary,
        ),
      ),
      sliderTheme: const SliderThemeData(activeTrackColor: AppColors.accent),
      dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.textSecondary,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.accent.withValues(alpha: 0.22),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? AppColors.accent : AppColors.textSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected) ? AppColors.accent : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
