import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const primary = Color(0xFF0B7A6B); // hijau utama
  static const red = Color(0xFFE53935);     // prioritas tinggi
  static const yellow = Color(0xFFF5A623);  // terkirim
  static const blue = Color(0xFF2F80ED);    // dijadwalkan
  static const green = Color(0xFF2E9E5B);   // selesai
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
    ),
    scaffoldBackgroundColor: Colors.white,
  );
  return base.copyWith(
    textTheme: GoogleFonts.poppinsTextTheme(base.textTheme),
  );
}