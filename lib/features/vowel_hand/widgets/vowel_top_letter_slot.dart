import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/game_filters.dart';
import '../providers/vowel_hand_provider.dart';
import 'multi_vowel_word_display.dart';
import 'word_display.dart';

/// The letter (vowel-match levels) or word (word levels) shown just below
/// the header bar, in its own [RepaintBoundary].
///
/// Always exactly [heightFor] tall; content is scaled down to fit (never
/// up), so long words, thumbnails or large accessibility text sizes can't
/// make the slot grow — the game area below never resizes or moves when
/// the letter or word appears.
class VowelTopLetterSlot extends StatelessWidget {
  const VowelTopLetterSlot({super.key, required this.provider});

  final VowelHandProvider provider;

  /// 13% of the screen height, kept between 64 and 128px. Depends only on
  /// the screen size, so it's the same before and during play.
  static double heightFor(BuildContext context) =>
      (MediaQuery.sizeOf(context).height * 0.13).clamp(64.0, 128.0);

  @override
  Widget build(BuildContext context) {
    final content = _content();
    return SizedBox(
      height: heightFor(context),
      child: content == null
          ? null
          : RepaintBoundary(
              child: FittedBox(fit: BoxFit.scaleDown, child: content),
            ),
    );
  }

  /// The letter badge or word display for the current level, or null when
  /// there is nothing to show yet (e.g. during the intro countdown).
  Widget? _content() {
    if (provider.gameState != VowelHandGameState.playing) return null;

    if (provider.selectedLevel.isMultiVowel) {
      final puzzle = provider.currentMultiPuzzle;
      if (puzzle == null) return null;
      return MultiVowelWordDisplay(
        puzzle: puzzle,
        isCorrect: provider.isGuessCorrect,
      );
    }

    if (!provider.selectedLevel.isVowelMatch) {
      final puzzle = provider.currentPuzzle;
      if (puzzle == null) return null;
      // No thumbnail artwork exists for the Welsh CVC word list (IAC).
      // The fixed-word levels and ages 1–3 Level 8 use English words with
      // pictures for both sign systems, so their thumbnails always apply.
      final hasThumbnail =
          provider.selectedLevel.isFixedWords ||
          provider.isPictureWordLevel ||
          (provider.selectedLevel.isShortWords &&
              provider.signSystem == SignSystem.bsl);
      return WordDisplay(
        puzzle: puzzle,
        guessedVowel: provider.guessedVowel,
        isCorrect: provider.isGuessCorrect,
        showThumbnail: hasThumbnail,
      );
    }

    final letter = provider.displayLetter;
    if (letter.isEmpty) return null;

    final isScoring = provider.showScoreAnimation;
    // IAC uses the Welsh palette so 'w'/'y' match their badge borders.
    final vowelColors = provider.signSystem == SignSystem.iac
        ? AppColors.welshVowelPairColors
        : AppColors.vowelPairColors;
    final color = isScoring
        ? AppColors.success
        : (vowelColors[letter] ?? AppColors.abiPink);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.paddingLarge * 2,
        vertical: AppSizes.paddingMedium,
      ),
      decoration: BoxDecoration(
        color: isScoring
            ? AppColors.success.withValues(alpha: 0.4)
            : AppColors.background,
        borderRadius: BorderRadius.circular(AppSizes.borderRadiusXLarge),
        border: Border.all(color: color, width: 5),
      ),
      child: Text(
        letter,
        style: TextStyle(
          fontFamily: 'OpenDyslexic',
          fontSize: AppSizes.fontSizeTitle * 2,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}
