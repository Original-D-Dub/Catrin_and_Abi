import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../models/maths_question.dart';
import '../providers/bsl_maths_provider.dart';
import 'bsl_key_tile.dart';
import 'bsl_number_display.dart';

/// The white question card: the sum in BSL signs with the answer slot, and
/// the "Correct!" / "Try again" feedback beneath it.
///
/// Normal levels: operand1 + operand2 = [?]
/// Missing operand levels: operand1 + [?] = answer
///
/// Sits in its own [RepaintBoundary], so key presses and animated signs on
/// the keyboard below don't repaint the card's inner shadows.
class BslMathsQuestionCard extends StatelessWidget {
  const BslMathsQuestionCard({
    super.key,
    required this.provider,
    required this.localizer,
    required this.width,
    required this.scale,
  });

  final BslMathsProvider provider;
  final AppLocalizations localizer;

  /// Matches the keyboard's row of keys, outer edge to outer edge.
  final double width;

  /// 1.4 on tablets, 1.0 on phones.
  final double scale;

  /// Corner radius of the question card.
  static const double _radius = 16;

  // Sized up from 80 (and the keyboard's key-relative SVG size trimmed
  // down slightly) so the BSL signs read as similarly sized in both areas.
  static const double _questionSvgSize = 96.0;
  static const double _answerSlotSize = 96.0;

  @override
  Widget build(BuildContext context) {
    // White card (no bevel) with the same inset shadows as the keyboard
    // keys' dished faces. Padding is kept tight so as much room as
    // possible goes to the question itself.
    return RepaintBoundary(
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(_radius),
        ),
        child: CustomPaint(
          painter: BslInnerShadowPainter(
            radius: _radius,
            shadows: BslKeyTile.faceInnerShadows,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: AppSizes.spacingXSmall,
            ),
            child: Column(
              children: [
                const SizedBox(height: AppSizes.spacingXSmall),

                // Question display area (BSL operands + answer slot)
                Expanded(child: _buildQuestionDisplay()),

                // Feedback area (correct/wrong message)
                SizedBox(height: 44 * scale, child: _buildFeedback()),

                const SizedBox(height: AppSizes.spacingXSmall),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sign(int number) =>
      BslNumberDisplay(number: number, size: _questionSvgSize * scale);

  Widget _symbol(String symbol) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSizes.spacingSmall),
    child: Text(
      symbol,
      style: TextStyle(
        fontSize: AppSizes.fontSizeTitle * scale,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    ),
  );

  Widget _buildQuestionDisplay() {
    final MathsQuestion? question = provider.currentQuestion;
    if (question == null) return const SizedBox.shrink();

    final children = provider.isMissingOperandLevel
        ? [
            _sign(question.operand1),
            _symbol(question.operatorSymbol),
            _buildAnswerSlot(),
            _symbol('='),
            _sign(question.answer),
          ]
        : [
            _sign(question.operand1),
            _symbol(question.operatorSymbol),
            _sign(question.operand2),
            _symbol('='),
            _buildAnswerSlot(),
          ];

    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: children,
        ),
      ),
    );
  }

  /// The answer slot: "?" until a key is pressed, then the entered sign
  /// edged green (correct), red (wrong) or blue.
  Widget _buildAnswerSlot() {
    final slotSize = _answerSlotSize * scale;
    if (provider.unitsDigit == null) {
      return Container(
        width: slotSize,
        height: slotSize,
        decoration: BoxDecoration(
          color: AppColors.mathBackground.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(AppSizes.borderRadiusMedium),
          border: Border.all(
            color: AppColors.accentWhite.withValues(alpha: 0.75),
            width: 2,
          ),
        ),
        child: Center(
          child: Text(
            '?',
            style: TextStyle(
              fontSize: AppSizes.fontSizeTitle * scale,
              fontWeight: FontWeight.bold,
              color: AppColors.accentWhite,
            ),
          ),
        ),
      );
    }

    final isCorrect = provider.gameState == BslMathsGameState.correct;
    final isWrong = provider.gameState == BslMathsGameState.wrong;
    final color = isCorrect
        ? AppColors.success
        : isWrong
        ? AppColors.accentRed
        : AppColors.catrinBlue;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: slotSize,
      height: slotSize,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(AppSizes.borderRadiusMedium),
        border: Border.all(color: color, width: 3),
      ),
      child: Center(
        child: BslNumberDisplay(
          number: provider.enteredAnswer!,
          size: slotSize - 12,
        ),
      ),
    );
  }

  Widget _buildFeedback() {
    final (icon, colour, key) = switch (provider.gameState) {
      BslMathsGameState.correct => (
        Icons.check_circle,
        AppColors.success,
        'general.correct',
      ),
      BslMathsGameState.wrong => (
        Icons.refresh,
        AppColors.accentRed,
        'general.try_again',
      ),
      _ => (null, null, null),
    };
    if (icon == null) return const SizedBox.shrink();

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: colour, size: AppSizes.iconLarge * scale),
        const SizedBox(width: AppSizes.spacingSmall),
        Text(
          localizer(key!),
          style: TextStyle(
            fontSize: AppSizes.fontSizeLarge * scale,
            fontWeight: FontWeight.bold,
            color: colour,
          ),
        ),
      ],
    );
  }
}
