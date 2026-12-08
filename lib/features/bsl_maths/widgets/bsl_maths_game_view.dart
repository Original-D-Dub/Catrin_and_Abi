import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/game_header_bar.dart';
import '../providers/bsl_maths_provider.dart';
import 'bsl_keyboard.dart';
import 'bsl_maths_question_card.dart';

/// The game being played: header, question card and BSL keyboard.
///
/// On the competition level the header's clock listens to
/// [BslMathsProvider.secondsLeft] on its own, so its once-a-second tick
/// rebuilds just the time text, not the card and keyboard. The keyboard
/// sits in its own [RepaintBoundary], so its key presses and animated teen
/// signs don't repaint the card above.
class BslMathsGameView extends StatelessWidget {
  const BslMathsGameView({
    super.key,
    required this.provider,
    required this.localizer,
  });

  final BslMathsProvider provider;
  final AppLocalizations localizer;

  /// Fixed-height chrome above/around the question card and keyboard:
  /// top gap (8) + GameHeaderBar (88) + mid gap (12) + bottom gap (8).
  /// Keep in sync with the SizedBox/GameHeaderBar heights in [build].
  static const double _fixedChromeHeight = 8 + 88 + 12 + 8;

  /// Smallest the question card is ever allowed to shrink to, so the
  /// keyboard (sized from available width — see [BslKeyboard]) never
  /// squeezes it into overflow on short screens.
  static const double _minQuestionCardHeight = 86.0;

  /// Formats seconds as MM:SS.
  static String _formatTime(int seconds) {
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.sizeOf(context).width >= 600 ? 1.4 : 1.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Cap how tall the (width-driven, always-square) keyboard is
        // allowed to grow, so it never squeezes the question card below
        // its minimum on short screens.
        final maxKeyboardHeight =
            (constraints.maxHeight -
                    _fixedChromeHeight -
                    _minQuestionCardHeight * scale)
                .clamp(0.0, double.infinity);
        // The question card matches the keyboard's row of keys, outer edge
        // to outer edge. The keyboard gets the full column width and
        // maxKeyboardHeight (the Column passes non-flex children an
        // unbounded height, so the ConstrainedBox cap is what it sees).
        final questionCardWidth = BslKeyboard.rowWidthFor(
          availableWidth: constraints.maxWidth,
          maxHeight: maxKeyboardHeight,
          showTeenKeys: provider.useTeenKeys,
          scale: scale,
        );

        return Column(
          children: [
            const SizedBox(height: 8),
            GameHeaderBar(
              onBack: () => provider.showLevelSelection(),
              scoreValue: '${provider.score}',
              levelNumber: provider.currentLevel.number,
              centerContent: provider.isCompetitionLevel
                  ? ValueListenableBuilder<int>(
                      valueListenable: provider.secondsLeft,
                      builder: (context, seconds, _) =>
                          GameTimerDisplay(formattedTime: _formatTime(seconds)),
                    )
                  : provider.currentLevel.name.isNotEmpty
                  ? Center(
                      child: Text(
                        localizer(
                          provider.currentLevel.name,
                        ).replaceAll(RegExp(r'\s*\([^)]*\)\s*$'), ''),
                        style: const TextStyle(
                          fontFamily: 'Quicksand',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: 12),

            Expanded(
              child: BslMathsQuestionCard(
                provider: provider,
                localizer: localizer,
                width: questionCardWidth,
                scale: scale,
              ),
            ),

            // BSL number keyboard — sizes itself from the available width
            // so keys stay perfectly square (see BslKeyboard), up to
            // maxKeyboardHeight. The question card above is Expanded, so
            // on taller/wider screens it absorbs whatever space the
            // keyboard doesn't need rather than the keyboard being
            // squeezed to fit; on short screens the height cap keeps keys
            // from pushing the card into overflow (see
            // _minQuestionCardHeight).
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxKeyboardHeight),
              child: RepaintBoundary(
                child: BslKeyboard(
                  onKeyPressed: (number) => provider.enterDigit(number),
                  isDisabled: provider.isInputLocked,
                  enteredAnswer: provider.enteredAnswer,
                  showTeenKeys: provider.useTeenKeys,
                  showNumbers: !provider.championMode,
                ),
              ),
            ),

            const SizedBox(height: AppSizes.spacingSmall),
          ],
        );
      },
    );
  }
}
