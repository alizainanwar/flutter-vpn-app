import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/theme_controller.dart';

/// Theme-aware colors. Same field names as before, now getters that
/// return the dark palette (matching the reference design) or the
/// light palette based on ThemeController. Falls back to dark when
/// the controller is not registered yet (e.g. widget tests).
/// Flat solid colors only — no gradients.
class AppColors {
  AppColors._();

  static bool get _isDark {
    if (!Get.isRegistered<ThemeController>()) return true;
    return Get.find<ThemeController>().isDark.value;
  }

  static Color get background =>
      _isDark ? const Color(0xFF0A0F0A) : const Color(0xFFF4F6F1);
  static Color get surface =>
      _isDark ? const Color(0xFF151C14) : const Color(0xFFFFFFFF);
  static Color get surfaceLight =>
      _isDark ? const Color(0xFF1E281D) : const Color(0xFFEDF0E8);
  static Color get barEmpty =>
      _isDark ? const Color(0xFF2E3A2D) : const Color(0xFFD5DAD0);
  static Color get neon =>
      _isDark ? const Color(0xFFA8E10C) : const Color(0xFF65A30D);
  static Color get onNeon =>
      _isDark ? const Color(0xFF0A0F0A) : const Color(0xFFFFFFFF);
  static Color get text =>
      _isDark ? const Color(0xFFFFFFFF) : const Color(0xFF101410);
  static Color get muted =>
      _isDark ? const Color(0xFF8A938A) : const Color(0xFF6B756B);
  static const star = Color(0xFFF5C518);
  static const danger = Color(0xFFEF4444);
  static const amber = Color(0xFFF59E0B);
}
