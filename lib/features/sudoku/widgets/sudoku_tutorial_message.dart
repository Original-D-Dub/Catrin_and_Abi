import 'package:material_ui/material_ui.dart';

import '../../../core/localization/app_localizations.dart';
import '../providers/sudoku_provider.dart';

/// The How to Play tutorial's hint box under the grid. Each new step's
/// message fades in; on the intro step (0) a "Next" prompt lets the player
/// tap through.
class SudokuTutorialMessage extends StatelessWidget {
  const SudokuTutorialMessage({
    super.key,
    required this.provider,
    required this.localizer,
  });

  final SudokuProvider provider;
  final AppLocalizations localizer;

  static const Color _darkBlue = Color(0xFF1A237E);

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: GestureDetector(
        key: ValueKey(provider.tutorialStep),
        onTap: provider.tutorialStep == 0
            ? () => provider.advanceTutorialStep()
            : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _darkBlue, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.lightbulb_outline,
                    color: _darkBlue,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      localizer(provider.tutorialMessageKey),
                      style: const TextStyle(
                        fontFamily: 'Quicksand',
                        fontSize: 16,
                        color: _darkBlue,
                      ),
                    ),
                  ),
                ],
              ),
              if (provider.tutorialStep == 0) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        localizer('sudoku.howtoplay.next'),
                        style: const TextStyle(
                          fontFamily: 'Quicksand',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: _darkBlue,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        color: _darkBlue,
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
