import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/game_header_bar.dart';
import '../models/sudoku_models.dart';
import '../providers/sudoku_provider.dart';
import 'sudoku_grid.dart';
import 'sudoku_number_picker.dart';
import 'sudoku_tutorial_message.dart';

/// The puzzle being played: header, grid, the tutorial message (How to
/// Play) or Clear / New Puzzle buttons, and the number picker. The grid
/// takes its share of the height first; the picker shrinks to fit the rest.
class SudokuGameView extends StatelessWidget {
  const SudokuGameView({
    super.key,
    required this.provider,
    required this.localizer,
  });

  final SudokuProvider provider;
  final AppLocalizations localizer;

  static String _difficultyLabel(
    SudokuDifficulty d,
    AppLocalizations localizer,
  ) => switch (d) {
    SudokuDifficulty.howToPlay => localizer('sudoku.difficulty.how_to_play'),
    SudokuDifficulty.mini => localizer('sudoku.difficulty.mini'),
    SudokuDifficulty.sixBySix => localizer('sudoku.difficulty.six_by_six'),
    SudokuDifficulty.normal => localizer('sudoku.difficulty.easy'),
    SudokuDifficulty.hard => localizer('sudoku.difficulty.hard'),
    SudokuDifficulty.extreme => localizer('sudoku.difficulty.extreme'),
  };

  @override
  Widget build(BuildContext context) {
    final isHowToPlay = provider.difficulty == SudokuDifficulty.howToPlay;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        // Fixed vertical chrome: gaps between elements.
        // howToPlay: SizedBox(4) + [msg 8+~72] + SizedBox(8 picker) + SizedBox(8 bottom) = 20 spacers
        // others:    SizedBox(4) + SizedBox(8 picker) + SizedBox(8 btns) + SizedBox(8 bottom) = 28 spacers
        final spacers = isHowToPlay ? 20.0 : 28.0;
        const msgBoxH =
            100.0; // tutorial message container + its top gap (16px text, up to 3 lines)
        const actionBtnH = 44.0;
        final extraH = isHowToPlay ? msgBoxH : actionBtnH;

        // Grid shrinks slightly more when a message box is present
        const minGrid = 180.0;
        const maxGrid = 600.0;
        final gridFraction = isHowToPlay ? 0.44 : 0.55;
        final gridSize = math
            .min(w - 24.0, h * gridFraction)
            .clamp(minGrid, maxGrid);

        // Picker fills remaining space; minimum cell size relaxed for howToPlay
        final pickerCols = math.max(provider.boxWidth, provider.boxHeight);
        final pickerRows = provider.gridSize ~/ pickerCols;
        const pickerSpacing = 8.0;
        final pickerTotalH = h - gridSize - spacers - extraH;
        final minCellSize = isHowToPlay ? 36.0 : 44.0;
        final cellSize =
            ((pickerTotalH - pickerSpacing * (pickerRows - 1)) / pickerRows)
                .clamp(minCellSize, 96.0);

        return Column(
          children: [
            GameHeaderBar(
              onBack: () => provider.showLevelSelection(),
              showScore: false,
              showLevel: false,
              centerContent: Center(
                child: Text(
                  _difficultyLabel(provider.difficulty, localizer),
                  style: const TextStyle(
                    fontFamily: 'Quicksand',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),

            const SizedBox(height: 4),

            Center(
              child: SudokuGrid(provider: provider, size: gridSize),
            ),

            if (isHowToPlay && provider.tutorialMessageKey.isNotEmpty) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SudokuTutorialMessage(
                  provider: provider,
                  localizer: localizer,
                ),
              ),
            ],

            const SizedBox(height: 8),

            SudokuNumberPicker(provider: provider, cellSize: cellSize),

            if (!isHowToPlay) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ActionButton(
                    label: localizer('sudoku.clear'),
                    icon: Icons.backspace_outlined,
                    onTap: provider.clearSelectedCell,
                  ),
                  const SizedBox(width: 16),
                  _ActionButton(
                    label: localizer('sudoku.new_puzzle'),
                    icon: Icons.refresh,
                    onTap: provider.nextPuzzle,
                  ),
                ],
              ),
            ],

            const SizedBox(height: 8),
          ],
        );
      },
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.catrinBlue, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: AppColors.catrinBlue),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Quicksand',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.catrinBlue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
