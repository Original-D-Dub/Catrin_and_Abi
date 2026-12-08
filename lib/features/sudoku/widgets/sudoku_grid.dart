import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../bsl_maths/widgets/bsl_number_display.dart';
import '../models/sudoku_models.dart';
import '../providers/sudoku_provider.dart';

/// The Sudoku grid: BSL signs in cells, thick lines between boxes, and the
/// selected / related / same-value / error / tutorial cell highlights.
///
/// Sits in its own [RepaintBoundary], so the tutorial's pulsing number key
/// and the message fading in below don't redraw the grid's blurred shadow
/// and every cell's sign each frame.
class SudokuGrid extends StatelessWidget {
  final SudokuProvider provider;
  final double size;

  const SudokuGrid({super.key, required this.provider, required this.size});

  static const double _outerBorder = 2.5;
  static const double _boxBorder = 2.5;
  static const double _cellBorder = 0.8;

  static const Color _darkBlue = Color(0xFF1A237E);
  static const Color _boxLineColor = _darkBlue;
  static final Color _cellLineColor = _darkBlue.withValues(alpha: 0.4);

  @override
  Widget build(BuildContext context) {
    final gridSize = provider.gridSize;
    final cellSize = (size - _outerBorder * 2) / gridSize;

    return RepaintBoundary(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.catrinBlue,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white, width: _outerBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Column(
            children: List.generate(gridSize, (row) {
              return SizedBox(
                height: cellSize,
                child: Row(
                  children: List.generate(gridSize, (col) {
                    return _buildCell(row, col, cellSize);
                  }),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildCell(int row, int col, double cellSize) {
    final cell = provider.grid[row][col];
    final gridSize = provider.gridSize;
    final boxWidth = provider.boxWidth;
    final boxHeight = provider.boxHeight;
    final isSelected =
        provider.selectedRow == row && provider.selectedCol == col;
    final selRow = provider.selectedRow;
    final selCol = provider.selectedCol;
    final expert = provider.expertMode;

    final tutorialStep = provider.tutorialStep;
    // Purple same-value highlight is suppressed for How to Play (L0) and Mini (L1).
    final suppressPurple =
        provider.difficulty == SudokuDifficulty.howToPlay ||
        provider.difficulty == SudokuDifficulty.mini;
    // Related-cell highlight is suppressed during active tutorial steps so only
    // the tutorial blue shows.
    final suppressRelated = tutorialStep >= 1;

    Color bg;
    if (isSelected) {
      bg = Colors.amber.shade300;
    } else if (cell.hasError) {
      bg = Colors.red.shade200;
    } else if (provider.isTutorialHighlight(row, col)) {
      bg = Colors.lightBlue.shade200;
    } else if (!expert &&
        !suppressRelated &&
        selRow != null &&
        selCol != null) {
      final sameBox =
          (row ~/ boxHeight == selRow ~/ boxHeight) &&
          (col ~/ boxWidth == selCol ~/ boxWidth);
      final related = row == selRow || col == selCol || sameBox;
      final selVal = provider.grid[selRow][selCol].value;
      if (!suppressPurple && selVal != 0 && cell.value == selVal) {
        bg = const Color(0xFFCE93D8);
      } else if (related) {
        bg = Colors.lightBlue.shade50.withValues(alpha: 0.5);
      } else {
        bg = cell.isGiven ? Colors.white : Colors.white.withValues(alpha: 0.88);
      }
    } else {
      bg = cell.isGiven ? Colors.white : Colors.white.withValues(alpha: 0.88);
    }

    final isBoxRight = (col + 1) % boxWidth == 0;
    final isBoxBottom = (row + 1) % boxHeight == 0;
    final rightW = col == gridSize - 1
        ? 0.0
        : (isBoxRight ? _boxBorder : _cellBorder);
    final bottomW = row == gridSize - 1
        ? 0.0
        : (isBoxBottom ? _boxBorder : _cellBorder);

    return GestureDetector(
      onTap: () => provider.selectCell(row, col),
      child: Container(
        width: cellSize,
        height: cellSize,
        decoration: BoxDecoration(
          color: bg,
          border: Border(
            right: rightW > 0
                ? BorderSide(
                    color: isBoxRight ? _boxLineColor : _cellLineColor,
                    width: rightW,
                  )
                : BorderSide.none,
            bottom: bottomW > 0
                ? BorderSide(
                    color: isBoxBottom ? _boxLineColor : _cellLineColor,
                    width: bottomW,
                  )
                : BorderSide.none,
          ),
        ),
        child: cell.value == 0
            ? const SizedBox.shrink()
            : Center(
                child: BslNumberDisplay(
                  number: cell.value,
                  size: (cellSize * 0.78).clamp(14.0, 56.0),
                ),
              ),
      ),
    );
  }
}
