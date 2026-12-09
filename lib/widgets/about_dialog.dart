import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Small honest dialogs for the decorative buttons in the reference:
/// the menu/about button and the Premium pill.
void showVpnAboutDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(
        'VPN',
        style: TextStyle(color: AppColors.text),
      ),
      content: Text(
        'Version 1.0.0.\nFree servers included.\nConnect comes on Day 2.',
        style: TextStyle(color: AppColors.muted),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Close',
            style: TextStyle(color: AppColors.neon),
          ),
        ),
      ],
    ),
  );
}

void showPremiumInfoDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(
        'Premium',
        style: TextStyle(color: AppColors.text),
      ),
      content: Text(
        'Premium servers need a subscription.',
        style: TextStyle(color: AppColors.muted),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Close',
            style: TextStyle(color: AppColors.neon),
          ),
        ),
      ],
    ),
  );
}
