import 'package:flutter/material.dart';

import '../theme/app_strings.dart';
import '../theme/app_theme.dart';

/// Small honest dialog for the About button in the drawer.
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
        AppStrings.aboutBody,
        style: TextStyle(color: AppColors.muted),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            AppStrings.close,
            style: TextStyle(color: AppColors.neon),
          ),
        ),
      ],
    ),
  );
}
