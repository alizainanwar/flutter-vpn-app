import 'package:flutter/material.dart';

import '../controllers/server_controller.dart';

/// Sort picker chips: Fastest / Lowest ping / Country.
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
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: ServerSort.values.map((mode) {
          final isSelected = mode == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(switch (mode) {
                ServerSort.fastest => 'Fastest',
                ServerSort.lowestPing => 'Lowest ping',
                ServerSort.name => 'Country A–Z',
              }),
              selected: isSelected,
              selectedColor: const Color(0xFF22C55E),
              backgroundColor: const Color(0xFF16213A),
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : const Color(0xFF9AA5B1),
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
