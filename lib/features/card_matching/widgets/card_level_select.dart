import 'package:material_ui/material_ui.dart';

import '../../../core/constants/game_filters.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/champion_rosette.dart';
import '../../../shared/widgets/level_select_screen.dart';
import '../models/game_level.dart';
import '../providers/card_game_provider.dart';
import 'player_mode_tabs.dart';

/// The level selection: One / Two Players tabs above the title (with the
/// Champion Mode rosette once unlocked), the game's intro line, and the
/// level grid.
class CardLevelSelect extends StatelessWidget {
  const CardLevelSelect({
    super.key,
    required this.provider,
    required this.localizer,
    required this.onStartLevel,
  });

  final CardGameProvider provider;
  final AppLocalizations localizer;

  /// A level tapped. Two-player characters are already chosen by now —
  /// picking them happens when the Two Players tab is tapped.
  final ValueChanged<GameLevel> onStartLevel;

  @override
  Widget build(BuildContext context) {
    return LevelSelectScreen(
      subtitle: localizer(
        provider.signSystem == SignSystem.iac
            ? 'card_matching.iac.intro'
            : 'card_matching.bsl.intro',
      ),
      titleBadge: provider.isChampionModeUnlocked
          ? ChampionRosette(
              value: provider.championMode,
              onChanged: provider.setChampionMode,
              localizer: localizer,
            )
          : null,
      aboveTitle: PlayerModeTabs(
        isTwoPlayer: provider.isTwoPlayer,
        onChanged: provider.setTwoPlayer,
        localizer: localizer,
      ),
      locale: localizer.locale,
      levels: [
        for (final level in provider.levels)
          LevelSelectItem(
            number: level.levelNumber,
            name: localizer(level.name),
            color: levelColor(level.levelNumber - 1),
            onTap: () => onStartLevel(level),
          ),
      ],
    );
  }
}
