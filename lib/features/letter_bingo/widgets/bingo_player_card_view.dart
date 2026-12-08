import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/button.dart';
import '../providers/letter_bingo_provider.dart';
import 'bingo_multiplayer_frame.dart';
import 'bingo_tile_grid.dart';
import 'winner_fireworks.dart';

/// The multiplayer Player screen: a bingo card to tap-mark. After Check,
/// the completed row is outlined with Keep Playing and Winner over the
/// card; Winner sets off fireworks over the whole screen.
///
/// Owns the fireworks and the return-to-level-select timer, so a Winner
/// tap rebuilds only this view. The fireworks are in their own
/// [RepaintBoundary], so the card isn't redrawn under them.
class BingoPlayerCardView extends StatefulWidget {
  const BingoPlayerCardView({
    super.key,
    required this.provider,
    required this.localizer,
  });

  final LetterBingoProvider provider;
  final AppLocalizations localizer;

  @override
  State<BingoPlayerCardView> createState() => _BingoPlayerCardViewState();
}

class _BingoPlayerCardViewState extends State<BingoPlayerCardView> {
  /// Bumped by the Winner button to set off [WinnerFireworks].
  int _winnerFireworks = 0;

  /// After Winner, returns to the level select once the fireworks have had
  /// their moment — see [_onWinner].
  Timer? _winnerTimer;
  static const _winnerReturnDelay = Duration(seconds: 6);

  @override
  void dispose() {
    _winnerTimer?.cancel();
    super.dispose();
  }

  /// Winner tapped: counts the win, sets off the fireworks, and after
  /// [_winnerReturnDelay] goes back to the level select (still on
  /// Multiplayer). Tapping Winner again in the meantime replays the
  /// fireworks without restarting the wait. Nothing happens at the end if
  /// the player has already left the checking view (Keep Playing or back).
  void _onWinner() {
    final provider = widget.provider;
    provider.recordWin();
    setState(() => _winnerFireworks++);
    _winnerTimer ??= Timer(_winnerReturnDelay, () {
      _winnerTimer = null;
      if (!mounted || provider.checkingRow == null) return;
      provider.showLevelSelection();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final localizer = widget.localizer;
    final isTablet = MediaQuery.sizeOf(context).shortestSide > 600;
    return Stack(
      children: [
        BingoMultiplayerFrame(
          title: localizer('letter_bingo.player'),
          onBack: provider.showLevelSelection,
          scoreLabel: localizer('letter_bingo.won'),
          scoreValue: provider.gamesWon,
          // On phones the card sits right under the header, the gap
          // matching the 4px between tiles (2px here + each tile's 2px
          // inset); on tablets it keeps the full padding and is centred.
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSizes.paddingMedium,
              isTablet ? AppSizes.paddingMedium : 2,
              AppSizes.paddingMedium,
              AppSizes.paddingMedium,
            ),
            child: Align(
              alignment: isTablet ? Alignment.center : Alignment.topCenter,
              child: BingoTileGrid(
                provider: provider,
                checkingButtons: _checkingButtons,
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: RepaintBoundary(
            child: WinnerFireworks(trigger: _winnerFireworks),
          ),
        ),
      ],
    );
  }

  /// The checking view's buttons, side by side at double their normal
  /// size: normal-size buttons scaled up as a whole (labels, icons and
  /// padding) to twice their 64px height — or less, to fit [maxHeight] on
  /// a short screen, or the card's width.
  /// - Left, secondary Keep Playing: leaves the checking view so mistakes
  ///   can be unmarked and play carries on.
  /// - Right, green Winner: counts the win and sets off [WinnerFireworks].
  Widget _checkingButtons(double maxHeight) {
    const normalHeight = 64.0;
    final height = maxHeight < normalHeight * 2 ? maxHeight : normalHeight * 2;
    final localizer = widget.localizer;
    return SizedBox(
      height: height,
      child: FittedBox(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SecondaryButton(
              label: localizer('letter_bingo.keep_playing'),
              icon: Icons.play_arrow,
              onPressed: () {
                // Cancel any pending return from an earlier Winner tap.
                _winnerTimer?.cancel();
                _winnerTimer = null;
                widget.provider.keepPlaying();
              },
            ),
            const SizedBox(width: AppSizes.spacingMedium),
            PrimaryButton(
              label: localizer('letter_bingo.winner'),
              icon: Icons.emoji_events,
              onPressed: _onWinner,
            ),
          ],
        ),
      ),
    );
  }
}
