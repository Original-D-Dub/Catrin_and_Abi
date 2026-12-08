import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/level_select_screen.dart';
import '../models/sudoku_models.dart';
import '../providers/sudoku_provider.dart';

/// The difficulty list (How to Play, Mini, 6 × 6, Easy, Hard, Extreme)
/// with the Expert Mode switch underneath.
class SudokuLevelSelect extends StatelessWidget {
  const SudokuLevelSelect({
    super.key,
    required this.provider,
    required this.localizer,
  });

  final SudokuProvider provider;
  final AppLocalizations localizer;

  /// Difficulty, its on-screen label key and its description key, in list
  /// order (shown as levels 0-5).
  static const _levels = [
    (
      SudokuDifficulty.howToPlay,
      'sudoku.difficulty.how_to_play',
      'sudoku.level0.description',
    ),
    (
      SudokuDifficulty.mini,
      'sudoku.difficulty.mini',
      'sudoku.level1.description',
    ),
    (
      SudokuDifficulty.sixBySix,
      'sudoku.difficulty.six_by_six',
      'sudoku.level2.description',
    ),
    (
      SudokuDifficulty.normal,
      'sudoku.difficulty.easy',
      'sudoku.level3.description',
    ),
    (
      SudokuDifficulty.hard,
      'sudoku.difficulty.hard',
      'sudoku.level4.description',
    ),
    (
      SudokuDifficulty.extreme,
      'sudoku.difficulty.extreme',
      'sudoku.level5.description',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: LevelSelectScreen(
            subtitle: localizer('sudoku.subtitle'),
            locale: localizer.locale,
            levels: [
              for (var i = 0; i < _levels.length; i++)
                LevelSelectItem(
                  number: i,
                  displayLabel: localizer(_levels[i].$2),
                  // Only How to Play shows a name under its label.
                  name: i == 0 ? localizer('sudoku.title') : null,
                  description: localizer(_levels[i].$3),
                  color: levelColor(i),
                  onTap: () => provider.selectDifficulty(_levels[i].$1),
                ),
            ],
          ),
        ),

        // ── Expert mode toggle ─────────────────────────────────────────────
        _ExpertModeToggle(provider: provider, localizer: localizer),

        const SizedBox(height: 16),
      ],
    );
  }
}

class _ExpertModeToggle extends StatelessWidget {
  final SudokuProvider provider;
  final AppLocalizations localizer;

  const _ExpertModeToggle({required this.provider, required this.localizer});

  @override
  Widget build(BuildContext context) {
    final colour = provider.expertMode
        ? const Color(0xFF1A237E)
        : AppColors.catrinBlue;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: colour,
            width: provider.expertMode ? 2.0 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.psychology_outlined, color: colour, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    localizer('sudoku.expert_mode'),
                    style: TextStyle(
                      fontFamily: 'Quicksand',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: colour,
                    ),
                  ),
                  Text(
                    localizer('sudoku.expert_mode_subtitle'),
                    style: TextStyle(
                      fontFamily: 'Quicksand',
                      fontSize: 12,
                      color: Colors.black.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: provider.expertMode,
              onChanged: (_) => provider.toggleExpertMode(),
              activeThumbColor: const Color(0xFF1A237E),
              activeTrackColor: const Color(0xFF1A237E).withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }
}
