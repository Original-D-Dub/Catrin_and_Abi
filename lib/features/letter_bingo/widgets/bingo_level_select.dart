import 'package:material_ui/material_ui.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/level_select_screen.dart';
import '../../card_matching/widgets/player_mode_tabs.dart';
import '../models/letter_bingo_level.dart';
import '../providers/letter_bingo_provider.dart';

/// The level selection: 1 Player / Multiplayer tabs above the title, then
/// either the level grid (4 columns on a landscape tablet) or the Caller
/// and Player tiles side by side.
class BingoLevelSelect extends StatelessWidget {
  const BingoLevelSelect({
    super.key,
    required this.provider,
    required this.localizer,
    required this.onStartLevel,
  });

  final LetterBingoProvider provider;
  final AppLocalizations localizer;

  /// A single-player level tapped.
  final ValueChanged<LetterBingoLevel> onStartLevel;

  @override
  Widget build(BuildContext context) {
    final tabs = PlayerModeTabs(
      isTwoPlayer: provider.isMultiplayer,
      onChanged: provider.setMultiplayer,
      localizer: localizer,
      onePlayerLabel: localizer('letter_bingo.one_player'),
      twoPlayerLabel: localizer('letter_bingo.multiplayer'),
    );

    if (provider.isMultiplayer) {
      return LevelSelectScreen(
        locale: localizer.locale,
        aboveTitle: tabs,
        fixedColumns: 2,
        levels: [
          LevelSelectItem(
            number: 1,
            displayLabel: localizer('letter_bingo.caller'),
            name: localizer('letter_bingo.caller_description'),
            color: levelColor(0),
            onTap: provider.startCaller,
          ),
          LevelSelectItem(
            number: 2,
            displayLabel: localizer('letter_bingo.player'),
            name: localizer('letter_bingo.player_description'),
            color: levelColor(1),
            onTap: provider.startPlayerCard,
          ),
        ],
      );
    }

    return LevelSelectScreen(
      locale: localizer.locale,
      aboveTitle: tabs,
      tabletLandscapeColumns: 4,
      levels: [
        for (final level in provider.levels)
          LevelSelectItem(
            number: level.number,
            name: localizer(level.name),
            color: levelColor(level.number - 1),
            onTap: () => onStartLevel(level),
          ),
      ],
    );
  }
}
