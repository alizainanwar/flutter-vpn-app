import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Small honest dialogs for the decorative buttons in the reference:
/// the menu/about button and the Premium pill.
void showVpnAboutDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text(
        'VPN',
        style: TextStyle(color: AppColors.text),
      ),
      content: const Text(
        'Version 1.0.0.\nFree servers by VPNGate.\nConnect comes on Day 2.',
        style: TextStyle(color: AppColors.muted),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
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
      title: const Text(
        'Premium',
        style: TextStyle(color: AppColors.text),
      ),
      content: const Text(
        'Premium servers are not part of the free VPNGate list.',
        style: TextStyle(color: AppColors.muted),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
            'Close',
            style: TextStyle(color: AppColors.neon),
          ),
        ),
      ],
    ),
  );
}
