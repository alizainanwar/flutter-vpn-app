import 'package:flutter/material.dart';

import '../controllers/server_controller.dart';
import '../theme/app_strings.dart';
import '../theme/app_theme.dart';

/// Sort picker chips: Fastest / Lowest ping / Country.
/// Selected chip is a solid neon pill with dark text.
class SortChips extends StatelessWidget {
  const SortChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ServerSort selected;
  final ValueChanged<ServerSort> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: ServerSort.values.map((mode) {
          final isSelected = mode == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(switch (mode) {
                ServerSort.fastest => AppStrings.fastest,
                ServerSort.lowestPing => AppStrings.lowestPing,
                ServerSort.name => AppStrings.countryAZ,
              }),
              selected: isSelected,
              selectedColor: AppColors.neon,
              backgroundColor: AppColors.surface,
              side: BorderSide.none,
              shape: const StadiumBorder(),
              labelStyle: TextStyle(
                color: isSelected ? AppColors.onNeon : AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
              onSelected: (_) => onSelected(mode),
            ),
          );
        }).toList(),
      ),
    );
  }
}
