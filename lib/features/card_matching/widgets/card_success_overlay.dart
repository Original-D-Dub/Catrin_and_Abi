import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/choose_character_grid.dart';
import '../../../shared/widgets/game_success_overlay.dart';
import '../providers/card_game_provider.dart';
import 'card_game_view.dart';

/// The success overlay for a finished game: the moves taken (with the
/// personal best) for one player, or the winner — or a draw — with their
/// character art for two players.
class CardSuccessOverlay extends StatelessWidget {
  const CardSuccessOverlay({
    super.key,
    required this.provider,
    required this.localizer,
    required this.onNextLevel,
    required this.onChangeLevel,
  });

  final CardGameProvider provider;
  final AppLocalizations localizer;

  /// Null when there's no next level to go to.
  final VoidCallback? onNextLevel;
  final VoidCallback onChangeLevel;

  static const String _preSuccessSfx = 'bubble_pop/bubble-pop-complete.mp3';

  @override
  Widget build(BuildContext context) {
    if (provider.isTwoPlayer) {
      return GameSuccessOverlay(
        gameId: 'card_matching',
        locale: localizer.locale,
        preSuccessSfx: _preSuccessSfx,
        headingOverride: _twoPlayerResult(),
        extraContent: _TwoPlayerWinnerImage(
          characters: [
            if (provider.twoPlayerWinner != 2) provider.player1Character,
            if (provider.twoPlayerWinner != 1) provider.player2Character,
          ].whereType<CharacterThumb>().toList(),
        ),
        centerExtraContent: true,
        onPlayAgain: provider.resetGame,
        onNextLevel: onNextLevel,
        onChangeLevel: provider.showLevelSelection,
      );
    }
    return GameSuccessOverlay(
      gameId: 'card_matching',
      locale: localizer.locale,
      preSuccessSfx: _preSuccessSfx,
      scoreStyle: SuccessScoreStyle.custom,
      customScoreLine: localizer(
        'card_matching.success_moves',
      ).replaceAll('{n}', '${provider.moveCount}'),
      scoreAudioPrefix: 'card_matching_success_moves',
      scoreAudioNumber: provider.moveCount,
      scoreAudioSuffix: 'card_matching_moves_suffix',
      personalBestSuffix: localizer('card_matching.moves_suffix'),
      imageAsset: 'assets/success/Abi-as-Holmes.png',
      showPersonalBest: true,
      isNewPersonalBest: provider.lastResult?.isNewPersonalBest ?? false,
      personalBest: provider.lastResult?.personalBest,
      onPlayAgain: provider.resetGame,
      onNextLevel: onNextLevel,
      onChangeLevel: onChangeLevel,
    );
  }

  /// "{name} wins!" or "It's a draw!" for a finished two-player game.
  String _twoPlayerResult() {
    final winner = provider.twoPlayerWinner;
    if (winner == null) return localizer('card_matching.draw');
    return localizer(
      'card_matching.player_wins',
    ).replaceAll('{name}', cardPlayerName(provider, winner, localizer));
  }
}

/// The two-player winner's full character art on the success screen — or
/// both characters side by side for a draw. Falls back to the thumbnail
/// when a character has no full-size art yet (see
/// [CharacterThumb.fullAssetPath]).
class _TwoPlayerWinnerImage extends StatelessWidget {
  final List<CharacterThumb> characters;

  const _TwoPlayerWinnerImage({required this.characters});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final character in characters)
          Flexible(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.paddingSmall,
              ),
              child: character.fullAssetPath != null
                  ? Image.asset(character.fullAssetPath!, fit: BoxFit.contain)
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(
                        AppSizes.borderRadiusMedium,
                      ),
                      child: Image.asset(
                        character.assetPath,
                        fit: BoxFit.contain,
                      ),
                    ),
            ),
          ),
      ],
    );
  }
}
