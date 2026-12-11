import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Signal strength bars, derived from ping:
/// 4 bars at <= 50 ms, 3 at <= 100 ms, 2 at <= 200 ms, else 1.
/// Unknown ping (0) shows no filled bars.
class SignalBars extends StatelessWidget {
  const SignalBars({super.key, required this.ping});

  final int ping;

  int get _filled {
    if (ping <= 0) return 0;
    if (ping <= 50) return 4;
    if (ping <= 100) return 3;
    if (ping <= 200) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    const heights = [5.0, 8.0, 11.0, 14.0];
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(4, (index) {
        final filled = index < _filled;
        return Container(
          width: 3,
          height: heights[index],
          margin: EdgeInsets.only(left: index == 0 ? 0 : 2),
          decoration: BoxDecoration(
            color: filled ? AppColors.neon : AppColors.barEmpty,
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }
}
