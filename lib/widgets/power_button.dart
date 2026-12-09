import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The big neon power button from the reference design:
/// a solid lime circle with soft glow rings around it.
class PowerButton extends StatelessWidget {
  const PowerButton({super.key, required this.onTap, this.size = 132});

  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: size + 88,
        height: size + 88,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: size + 88,
              height: size + 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.neon.withValues(alpha: 0.08),
                ),
              ),
            ),
            Container(
              width: size + 44,
              height: size + 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.neon.withValues(alpha: 0.16),
                ),
              ),
            ),
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: AppColors.neon,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.neon.withValues(alpha: 0.35),
                    blurRadius: 32,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Icon(
                Icons.power_settings_new,
                size: size * 0.42,
                color: AppColors.onNeon,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
