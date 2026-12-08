import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../models/letter_bingo_level.dart';
import '../providers/letter_bingo_provider.dart';
import 'bingo_tile.dart';

/// The bingo card for the current level ([level.rows] × [level.cols];
/// Level 1 is a single row of 5). Squares with no letter tile are the
/// level's blanks, drawn as solid palette colours.
///
/// Keeps square tiles and scales to fit the space it's given in both
/// directions, so it never needs to scroll in landscape. Each square is in
/// its own [RepaintBoundary], so a tile flipping over repaints only itself.
///
/// On the multiplayer player card, after Check, the completed row is
/// outlined in gold and [checkingButtons] (given the height free beside
/// that row) are laid over the rest of the card.
class BingoTileGrid extends StatelessWidget {
  const BingoTileGrid({
    super.key,
    required this.provider,
    this.checkingButtons,
  });

  final LetterBingoProvider provider;

  /// Builds the checking view's buttons to fit `maxHeight`.
  final Widget Function(double maxHeight)? checkingButtons;

  @override
  Widget build(BuildContext context) {
    final level = provider.currentLevel;
    if (level == null) return const SizedBox.shrink();

    final tiles = provider.tiles;
    final blankColours = provider.blankColours;
    final cols = level.rows == 1 ? tiles.length : level.cols;
    if (cols == 0) return const SizedBox.shrink();
    final rows = level.rows;

    // Grid position → index into [tiles] (the index tapTile expects).
    final tileAt = <int, int>{
      for (var i = 0; i < tiles.length; i++)
        tiles[i].row * cols + tiles[i].col: i,
    };

    final isPlayerCard =
        provider.phase == LetterBingoPhase.player ||
        provider.phase == LetterBingoPhase.playerBingo;

    // Multiplayer: after Check, the completed row is outlined in gold
    // (drawn over the grid so the tiles don't move or resize) and the
    // other rows' letters are dimmed.
    final checkingRow = isPlayerCard ? provider.checkingRow : null;

    Widget cellContent(int position, int? index) {
      if (index != null && isPlayerCard) {
        return PlayerBingoTile(
          tile: tiles[index],
          tileColor: tileColorForIndex(index),
          onTap: () => provider.togglePlayerTile(index: index),
          // Checking view: outside the row being checked, letters drop to
          // 50% opacity and borders go 50% paler.
          dimmed: checkingRow != null && position ~/ cols != checkingRow,
          showSign: provider.isSignShown(index),
        );
      }
      if (index != null) {
        return BingoTileWidget(
          tile: tiles[index],
          tileColor: tileColorForIndex(index),
          signSystem: provider.signSystem,
          onTap: () => provider.tapTile(index: index),
        );
      }
      final colour = blankColours[position];
      if (colour != null) {
        // Checking view: blanks outside the row being checked go 50% paler.
        final pale = checkingRow != null && position ~/ cols != checkingRow;
        final blank = bingoTilePalette[colour];
        return BingoBlankTile(color: pale ? paleBingoColour(blank) : blank);
      }
      return const SizedBox.shrink();
    }

    final grid = Column(
      children: [
        for (var row = 0; row < rows; row++)
          Expanded(
            child: Row(
              children: [
                for (var col = 0; col < cols; col++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: RepaintBoundary(
                        child: cellContent(
                          row * cols + col,
                          tileAt[row * cols + col],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );

    return AspectRatio(
      aspectRatio: cols / rows,
      child: checkingRow == null
          ? grid
          : LayoutBuilder(
              builder: (context, constraints) {
                final rowHeight = constraints.maxHeight / rows;
                const outset = 6.0;
                // Winner button: over whichever side of the checked row has
                // more rows (below on a tie), clear of its outline.
                final rowsAbove = checkingRow;
                final rowsBelow = rows - 1 - checkingRow;
                final below = rowsBelow >= rowsAbove;
                final regionTop = below
                    ? rowHeight * (checkingRow + 1) + outset
                    : 0.0;
                final regionHeight =
                    rowHeight * (below ? rowsBelow : rowsAbove) - outset;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    grid,
                    Positioned(
                      left: -outset,
                      right: -outset,
                      top: rowHeight * checkingRow - outset,
                      height: rowHeight + outset * 2,
                      child: const IgnorePointer(child: _CheckedRowOutline()),
                    ),
                    if (checkingButtons != null && regionHeight > 0)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: regionTop,
                        height: regionHeight,
                        child: Center(child: checkingButtons!(regionHeight)),
                      ),
                  ],
                );
              },
            ),
    );
  }
}

/// A white edge outside a thick gold border, so the checked row's outline
/// stands out against both the felt and the gold tiles.
class _CheckedRowOutline extends StatelessWidget {
  const _CheckedRowOutline();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.celebrationGold, width: 5),
          ),
        ),
      ),
    );
  }
}
