import 'package:flutter/material.dart';

/// Shared design tokens for the admin UI. Presentation only — no business logic.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF1F7A4D);
  static const Color primaryDark = Color(0xFF15532F);
  static const Color primaryLight = Color(0xFFE3F3E9);

  static const Color bgCanvas = Color(0xFFF5F7FA);
  static const Color cardWhite = Colors.white;
  static const Color border = Color(0xFFE6E8EC);

  static const Color textPrimary = Color(0xFF14181F);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMuted = Color(0xFF9CA3AF);

  static const Color success = Color(0xFF1F7A4D);
  static const Color successBg = Color(0xFFE3F3E9);

  static const Color danger = Color(0xFFDC2626);
  static const Color dangerBg = Color(0xFFFCE8E8);

  static const Color warning = Color(0xFFB45309);
  static const Color warningBg = Color(0xFFFDF3DA);

  static const Color info = Color(0xFF2563EB);
  static const Color infoBg = Color(0xFFE8F0FE);

  static const Color purple = Color(0xFF7C3AED);
  static const Color purpleBg = Color(0xFFF1E9FE);
}

const double kCardRadius = 16;
const double kPillRadius = 20;
const double kFieldRadius = 10;
