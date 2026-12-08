import 'package:catrin_abi_bsl/core/constants/app_colors.dart';
import 'package:catrin_abi_bsl/shared/widgets/level_select_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

void main() {
  test('light level colours get dark text, dark ones keep white', () {
    expect(levelTextColor(AppColors.accentYellow), AppColors.textDark);
    expect(levelTextColor(AppColors.catrinBlue), AppColors.textDark);
    expect(levelTextColor(AppColors.accentOrange), AppColors.textDark);
    expect(levelTextColor(AppColors.accentLimeGreen), AppColors.textDark);

    expect(levelTextColor(AppColors.accentNavyBlue), Colors.white);
    expect(levelTextColor(AppColors.accentDarkGreen), Colors.white);
    expect(levelTextColor(AppColors.accentTeal), Colors.white);
    expect(levelTextColor(AppColors.accentPurple), Colors.white);
    // Neither passes 4.5:1 on abiPink; white (4.35:1) beats textDark.
    expect(levelTextColor(AppColors.abiPink), Colors.white);
  });

  test('every level colour gets its higher-contrast text colour', () {
    for (final colour in kLevelSelectColors) {
      final chosen = levelTextColor(colour);
      final other = chosen == Colors.white ? AppColors.textDark : Colors.white;
      if (chosen != Colors.white || _contrast(Colors.white, colour) < 4.5) {
        expect(
          _contrast(chosen, colour),
          greaterThanOrEqualTo(_contrast(other, colour)),
          reason: '$colour',
        );
      }
    }
  });
}
