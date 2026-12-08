import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/button.dart';
import '../../../shared/widgets/game_level_map.dart';
import '../../sports_collection/providers/sports_collection_provider.dart';
import '../models/bubble_shooter_models.dart';
import '../services/bubble_shooter_map_prefs.dart';

/// The level map, with Play (next level) and My Sports Cards buttons along
/// the bottom.
///
/// Watches the sports collection itself, for the chests' opened state, so
/// a change there rebuilds only the map, not the whole screen.
class BubbleShooterLevelSelect extends StatelessWidget {
  const BubbleShooterLevelSelect({
    super.key,
    required this.localizer,
    required this.levelCount,
    required this.highestCompleted,
    required this.movedFromLevel,
    required this.character,
    required this.onLevelSelected,
    required this.onChestTapped,
    required this.onCharacterTapped,
    required this.onSportsCards,
  });

  final AppLocalizations localizer;
  final int levelCount;
  final int highestCompleted;

  /// The level just finished, when the character should walk on from it.
  final int? movedFromLevel;

  final MapCharacter character;
  final ValueChanged<int> onLevelSelected;
  final ValueChanged<int> onChestTapped;
  final VoidCallback onCharacterTapped;
  final VoidCallback onSportsCards;

  @override
  Widget build(BuildContext context) {
    final sports = context.watch<SportsCollectionProvider>();
    final nextLevel = min(highestCompleted + 1, levelCount);
    String playLabel(int level) =>
        localizer('bubble_shooter.play_level').replaceAll('{n}', '$level');

    return Stack(
      children: [
        GameLevelMap(
          levelCount: levelCount,
          highestCompleted: highestCompleted,
          characterThumb: character.thumbAsset,
          characterLabel: character.name,
          isChestLevel: BubbleShooterLevels.isChestLevel,
          chestState: (level) {
            if (sports.isChestOpened(BubbleShooterLevels.chestSource(level))) {
              return ChestState.opened;
            }
            return highestCompleted >= level
                ? ChestState.ready
                : ChestState.locked;
          },
          onLevelSelected: onLevelSelected,
          onChestTapped: onChestTapped,
          onCharacterTapped: onCharacterTapped,
          levelLabel: playLabel,
          movedFromLevel: movedFromLevel,
          chestLabel: (level) =>
              '${playLabel(level)}, ${localizer('bubble_shooter.chest_title')}',
        ),
        Positioned(
          left: AppSizes.paddingMedium,
          right: AppSizes.paddingMedium,
          bottom: AppSizes.paddingMedium,
          child: Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: playLabel(nextLevel),
                  icon: Icons.play_arrow,
                  expanded: true,
                  onPressed: () => onLevelSelected(nextLevel),
                ),
              ),
              const SizedBox(width: AppSizes.spacingSmall),
              TertiaryButton(
                label: localizer('bubble_shooter.my_sports_cards'),
                icon: Icons.style,
                iconOnly: true,
                onPressed: onSportsCards,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
