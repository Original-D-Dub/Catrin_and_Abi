import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../providers/letter_bingo_provider.dart';
import 'bingo_tile_grid.dart';
import 'called_letter_display.dart';

/// The landscape play area: the called-letter panel (with the "try again"
/// feedback) on the left, the tile grid filling the right.
///
/// Both share one height — the grid's actual fitted height — so on levels
/// with a Next button ([LetterBingoLevel.callsOffGridLetters]) the button,
/// pinned to the panel's bottom, sits level with the bottom of the grid.
/// The panel is in its own [RepaintBoundary], apart from the grid.
class BingoPlayArea extends StatelessWidget {
  const BingoPlayArea({
    super.key,
    required this.provider,
    required this.localizer,
    required this.showTryAgain,
    required this.firstLetterGate,
    required this.secondLetterGate,
  });

  final LetterBingoProvider provider;
  final AppLocalizations localizer;
  final bool showTryAgain;

  /// Hold the first and second called letters' sounds — see
  /// [CalledLetterDisplay.introFuture] and
  /// [CalledLetterDisplay.secondCallGateFuture].
  final Future<void>? firstLetterGate;
  final Future<void>? secondLetterGate;

  static const double _gridPadding = AppSizes.paddingMedium;

  /// Each grid cell has 2px padding around its tile.
  static const double _tileInset = 2.0;

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.sizeOf(context).shortestSide > 600;
    final panelWidth = isTablet ? 300.0 : 220.0;
    // On phones the grid sits right under the header, the gap matching
    // the 4px between tiles (this padding + each tile's 2px inset); on
    // tablets it keeps the full padding and is centred.
    final topPad = isTablet ? _gridPadding : _tileInset;
    return LayoutBuilder(
      builder: (context, constraints) {
        final level = provider.currentLevel;

        // Height the grid will actually take: it keeps square cells, so
        // it's limited by whichever of width or height runs out first.
        final cols = level == null
            ? 1
            : (level.rows == 1 ? provider.tiles.length : level.cols);
        final rows = level?.rows ?? 1;
        final maxGridWidth =
            constraints.maxWidth - panelWidth - _gridPadding * 2;
        final maxGridHeight = constraints.maxHeight - topPad - _gridPadding;
        final widthBoundHeight = cols == 0 ? 0.0 : maxGridWidth * rows / cols;
        final gridHeight =
            (widthBoundHeight < maxGridHeight
                    ? widthBoundHeight
                    : maxGridHeight)
                .clamp(0.0, double.infinity);

        return Align(
          alignment: isTablet ? Alignment.center : Alignment.topCenter,
          child: SizedBox(
            height: gridHeight + topPad + _gridPadding,
            child: Row(
              children: [
                SizedBox(
                  width: panelWidth,
                  child: RepaintBoundary(child: _panel(topPad)),
                ),
                // Tile grid, sized to fit the space without scrolling.
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      _gridPadding,
                      topPad,
                      _gridPadding,
                      _gridPadding,
                    ),
                    child: Center(child: BingoTileGrid(provider: provider)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// The called letter with the wrong-tap feedback beneath it.
  Widget _panel(double topPad) {
    final calledLetter = provider.calledLetter;
    final tryAgain = _TryAgainText(
      visible: showTryAgain,
      label: localizer('general.try_again'),
    );
    if (calledLetter == null) return Center(child: tryAgain);

    if (provider.currentLevel?.callsOffGridLetters ?? false) {
      // Fills the row; inset like the grid's tiles so the Next button's
      // bottom meets the bottom of the last row of tiles.
      return Padding(
        padding: EdgeInsets.only(
          top: topPad + _tileInset,
          bottom: _gridPadding + _tileInset,
        ),
        child: CalledLetterDisplay(
          letter: calledLetter,
          signSystem: provider.signSystem,
          introFuture: firstLetterGate,
          secondCallGateFuture: secondLetterGate,
          locale: localizer.locale,
          onNext: provider.nextLetter,
          belowLetter: tryAgain,
        ),
      );
    }

    // Centred; scales down rather than overflowing on short landscape
    // phones.
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CalledLetterDisplay(
              letter: calledLetter,
              signSystem: provider.signSystem,
              introFuture: firstLetterGate,
              secondCallGateFuture: secondLetterGate,
              locale: localizer.locale,
            ),
            tryAgain,
          ],
        ),
      ),
    );
  }
}

/// "Try again" in red. Always reserves its space (via Opacity, not a
/// conditional) so nothing shifts when it appears.
class _TryAgainText extends StatelessWidget {
  const _TryAgainText({required this.visible, required this.label});

  final bool visible;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: visible ? 1.0 : 0.0,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: 'Quicksand',
            fontSize: 28,
            fontWeight: FontWeight.w600,
            color: Colors.red,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
