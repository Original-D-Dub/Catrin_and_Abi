import 'package:material_ui/material_ui.dart';

import '../../../core/constants/game_filters.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/level_select_screen.dart';
import '../models/vowel_target.dart';
import '../providers/vowel_hand_provider.dart';
import 'vowel_hand_level_map.dart';

/// Looks up the level-select label for [field] ('name'/'description') for
/// [level], preferring an IAC-specific override (`vowel_hand.iac.levelN.*`)
/// when one exists and falling back to the shared BSL/English text
/// otherwise (e.g. Levels 1 & 2, whose wording already fits both sign
/// systems). Toddler levels use `vowel_hand[.iac].toddler.levelN.*`.
String vowelLevelText(
  AppLocalizations l,
  SignSystem signSystem,
  VowelHandLevel level,
  String field,
) {
  final levelKey = level.isToddler
      ? 'toddler.level${level.number}'
      : 'level${level.number}';
  if (signSystem == SignSystem.iac) {
    final iacKey = 'vowel_hand.iac.$levelKey.$field';
    final iacText = l.translate(iacKey);
    if (iacText != iacKey) return iacText;
  }
  return l.translate('vowel_hand.$levelKey.$field');
}

/// The level selection: the winding level map for ages 1–3 (see
/// [VowelHandLevelMap]); the standard level list for everyone else.
class VowelHandLevelSelect extends StatelessWidget {
  const VowelHandLevelSelect({
    super.key,
    required this.provider,
    required this.localizer,
    required this.highestCompleted,
    required this.movedFromLevel,
    required this.onStartLevel,
    required this.onStartMapLevel,
  });

  final VowelHandProvider provider;
  final AppLocalizations localizer;

  /// Map progress — see [VowelHandLevelMap].
  final int highestCompleted;
  final int? movedFromLevel;

  /// A level tapped in the standard list.
  final ValueChanged<VowelHandLevel> onStartLevel;

  /// A level (by map position, from 1) started from the map.
  final ValueChanged<int> onStartMapLevel;

  @override
  Widget build(BuildContext context) {
    if (provider.ageGroup == AgeGroup.years1to3) {
      return VowelHandLevelMap(
        provider: provider,
        localizer: localizer,
        highestCompleted: highestCompleted,
        movedFromLevel: movedFromLevel,
        onStartLevel: onStartMapLevel,
      );
    }
    return LevelSelectScreen(
      locale: localizer.locale,
      levels: [
        for (final level in provider.availableLevels)
          LevelSelectItem(
            number: provider.displayNumberOf(level),
            name:
                level == VowelHandLevel.toddlerVowels &&
                    provider.availableLevels.first == level
                // Ages 3+ warm-up Level 1 — named separately from the same
                // level's place as ages 1–3 Level 2.
                ? localizer.translate('vowel_hand.warmup.name')
                : vowelLevelText(localizer, provider.signSystem, level, 'name'),
            color: levelColor(provider.displayNumberOf(level) - 1),
            onTap: () => onStartLevel(level),
          ),
      ],
    );
  }
}
