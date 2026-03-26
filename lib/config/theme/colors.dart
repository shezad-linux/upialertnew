import 'package:flutter/material.dart';

/// UPI Alert Brand Colors
class AppColors {
  // Primary Brand - UPI Green 🟢 (Brightened 15% for premium feel)
  static const Color primary = Color(0xFF0DA968);
  static const Color primaryDark = Color(0xFF0A8F5A);
  static const Color primaryLight = Color(0xFF12C47D);

  // Success Green 🟢 (Darker for better contrast on icons)
  static const Color success = Color(0xFF0A8F5A);
  static const Color successDark = Color(0xFF087A4B);
  
  // Alert & Warning
  static const Color alert = Color(0xFFF9C846); // Alert Yellow 🟡
  static const Color warning = Color(0xFFFF9147); // Warning Orange 🟠
  
  // Accent
  static const Color accentBlue = Color(0xFF3A7FF6); // Optional Accent 🔵
  static const Color error = Color(0xFFEF5350);
  static const Color info = Color(0xFF3A7FF6);

  // Background Colors - Modern Fintech Off-whites
  static const Color background = Color(0xFFF8FAF9); 
  static const Color surface = Color(0xFFFFFFFF);
  static const Color cardShadow = Color(0x0A000000);
  static const Color divider = Color(0xFFEEF2F0);

  // Glassmorphism / Transparency support
  static const Color glassWhite = Color(0x26FFFFFF);
  static const Color glassGrey = Color(0x0D000000);

  // Brand Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryLight, primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient successGradient = LinearGradient(
    colors: [Color(0xFF1ED78B), success],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient surfaceGradient = LinearGradient(
    colors: [surface, Color(0xFFF9FBFA)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // Text Colors
  static const Color textPrimary = Color(0xFF141F1A); 
  static const Color textSecondary = Color(0xFF5A6B63); 
  static const Color textDisabled = Color(0xFFA0B0A8);

  // Chart Colors
  static const Color chartPhonePe = Color(0xFF5F259F);
  static const Color chartGPay = Color(0xFF4285F4);
  static const Color chartPaytm = Color(0xFF00B9F1);
  static const Color chartAmazon = Color(0xFFFF9900);
  static const Color chartBHIM = Color(0xFFF16522);
  static const Color chartWhatsApp = Color(0xFF25D366);
  static const Color chartMobiKwik = Color(0xFF0058BF);
  static const Color chartCRED = Color(0xFF000000);
  static const Color chartKotak = Color(0xFFED1C24);
  static const Color chartHDFC = Color(0xFF004C8F);
  static const Color chartICICI = Color(0xFFF27020);
  static const Color chartOther = Color(0xFF9E9E9E);

  // Dark Mode Colors
  static const Color darkBackground = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkSurfaceElevated = Color(0xFF2C2C2C);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFFB3B3B3);
}
