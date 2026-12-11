import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PdColors {
  static const bg = Color(0xFF0C0B0A);
  static const s1 = Color(0xFF16140F);
  static const s2 = Color(0xFF1F1C17);
  static const s3 = Color(0xFF2A2620);
  static const line = Color(0x2BD4B483);
  static const gold = Color(0xFFD4B483);
  static const gold2 = Color(0xFFF1DDB3);
  static const ink = Color(0xFFF3EEE6);
  static const mute = Color(0xFFA79E90);
}

TextStyle serif(double size, {Color color = PdColors.ink, FontWeight weight = FontWeight.w600}) =>
    GoogleFonts.cormorantGaramond(fontSize: size, color: color, fontWeight: weight, height: 1.05);

ThemeData buildTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: PdColors.bg,
    colorScheme: base.colorScheme.copyWith(
      primary: PdColors.gold,
      onPrimary: const Color(0xFF1A140C),
      surface: PdColors.s1,
      onSurface: PdColors.ink,
    ),
    textTheme: GoogleFonts.manropeTextTheme(base.textTheme).apply(
      bodyColor: PdColors.ink,
      displayColor: PdColors.ink,
    ),
    appBarTheme: const AppBarTheme(backgroundColor: PdColors.bg, elevation: 0, centerTitle: false),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: PdColors.s2,
      hintStyle: const TextStyle(color: PdColors.mute),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: PdColors.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: PdColors.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: PdColors.gold)),
    ),
  );
}
