import 'package:circle_flags/circle_flags.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Circular country flag. Falls back to a plain circle with the
/// 2-letter code when the code is not a valid ISO code.
/// Never uses flag emojis — they render as plain letters on Android.
class CountryFlag extends StatelessWidget {
  const CountryFlag({super.key, required this.countryCode, this.size = 40});

  final String countryCode;
  final double size;

  @override
  Widget build(BuildContext context) {
    final code = countryCode.trim().toLowerCase();
    if (code.length != 2) {
      return _FallbackFlag(code: code, size: size);
    }
    return CircleFlag(code, size: size);
  }
}

class _FallbackFlag extends StatelessWidget {
  const _FallbackFlag({required this.code, required this.size});

  final String code;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.surfaceLight,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        code.toUpperCase(),
        style: TextStyle(
          color: AppColors.text,
          fontSize: size * 0.32,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
