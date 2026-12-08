import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/asset_paths.dart';
import '../../bsl_maths/widgets/bsl_number_display.dart';

/// The row of three BSL-number answer buttons under the race track.
///
/// With [square] set (levels without digits, on phones) the buttons are
/// large squares so the hand signs fill them; otherwise they keep their
/// standard size with the digit under the sign. [compact] (phones) halves
/// the gaps between buttons.
class BslAnswerRow extends StatelessWidget {
  final List<int> options;
  final bool showDigits;
  final bool enabled;
  final ValueChanged<int> onTap;

  /// Lay the buttons out as large squares. Only used when [showDigits] is
  /// false: the square has no room for a digit under the sign.
  final bool square;

  /// Halve the gaps between buttons. Always on when [square] is set.
  final bool compact;

  /// Extra height for the sign in standard (non-square) buttons, making
  /// the buttons that much taller (32 on tablets in landscape).
  final double extraSignHeight;

  const BslAnswerRow({
    super.key,
    required this.options,
    required this.showDigits,
    required this.enabled,
    required this.onTap,
    this.square = false,
    bool compact = false,
    this.extraSignHeight = 0,
  }) : compact = compact || square,
       assert(!square || !showDigits);

  /// Answer options are always generated three at a time (see
  /// `_buildOptions` in `NumberRaceProvider`). While [options] is still
  /// empty — e.g. during the intro countdown, before the first question is
  /// built — this many invisible placeholder slots are rendered instead, so
  /// the row keeps the same height throughout. Without this, the row starts
  /// at zero height and then jumps to full height once questions begin,
  /// which shrinks the race track above it and shifts every racer's lane
  /// vertically.
  static const int _slotCount = 3;

  /// Gap either side of each button: [AppSizes.spacingSmall], halved when
  /// [compact].
  double get _gap =>
      compact ? AppSizes.spacingSmall / 2 : AppSizes.spacingSmall;

  /// Largest share of the screen height the square row may take, so the
  /// race track above always keeps a usable height.
  static const double _maxHeightFraction = 0.28;

  /// The button for slot value [n], or an invisible placeholder when null.
  Widget _button(int? n) {
    if (n == null) {
      return _BslAnswerButton(
        placeholder: true,
        showDigit: showDigits,
        square: square,
        extraSignHeight: extraSignHeight,
      );
    }
    return GestureDetector(
      onTap: enabled ? () => onTap(n) : null,
      child: AnimatedOpacity(
        opacity: enabled ? 1.0 : 0.6,
        duration: const Duration(milliseconds: 200),
        child: _BslAnswerButton(
          value: n,
          showDigit: showDigits,
          square: square,
          extraSignHeight: extraSignHeight,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final slots = options.isEmpty
        ? List<int?>.filled(_slotCount, null)
        : options;
    if (!square) {
      return Row(
        children: [
          for (final n in slots)
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: _gap),
                child: _button(n),
              ),
            ),
        ],
      );
    }
    final maxSide = MediaQuery.sizeOf(context).height * _maxHeightFraction;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Squares as large as the row's width allows; the race track above
        // is the flexible part of the layout and gives up the height.
        final fitSide = constraints.maxWidth / _slotCount - 2 * _gap;
        final side = fitSide.clamp(0.0, maxSide);
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final n in slots)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: _gap),
                child: SizedBox.square(dimension: side, child: _button(n)),
              ),
          ],
        );
      },
    );
  }
}

/// A single BSL-number answer button, or — with [placeholder] set — an
/// invisible slot of identical size that reserves the button's layout space
/// without showing a number. [showDigit] adds the digit under the sign.
///
/// With [square] set it fills the square its parent gives it, with half
/// the standard inner padding, and the sign grows to fill it.
class _BslAnswerButton extends StatelessWidget {
  final int? value;
  final bool placeholder;
  final bool showDigit;
  final bool square;

  /// Added to [_signHeight] in a standard button.
  final double extraSignHeight;

  const _BslAnswerButton({
    this.value,
    this.placeholder = false,
    this.showDigit = true,
    this.square = false,
    this.extraSignHeight = 0,
  }) : assert(placeholder || value != null);

  /// Height of the sign in a standard button; in a square button, the size
  /// the art is laid out at before [FittedBox] scales it up to fill.
  static const double _signHeight = 72;

  /// The BSL sign for [n] from the PNG sign art in assets/bsl_numbers_png.
  /// The two-handed "10" is drawn by [BslTenSign].
  static Widget _bslSign(int n) {
    if (n == 10) {
      return BslTenSign(height: _signHeight, spacing: 4);
    }
    return Image.asset(AssetPaths.bslNumberPng(n), height: _signHeight);
  }

  @override
  Widget build(BuildContext context) {
    final Widget content;
    if (square) {
      // Fills the inner square, so [FittedBox] scales the sign up to the
      // largest size that fits (it never scales up under loose
      // constraints, e.g. inside a Center).
      content = SizedBox.expand(
        child: placeholder ? null : FittedBox(child: _bslSign(value!)),
      );
    } else {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: _signHeight + extraSignHeight,
            child: placeholder ? null : FittedBox(child: _bslSign(value!)),
          ),
          if (showDigit) ...[
            const SizedBox(height: 4),
            Text(
              placeholder ? '' : '$value',
              style: const TextStyle(
                fontFamily: 'Quicksand',
                fontSize: AppSizes.fontSizeHeading,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ],
      );
    }
    return Container(
      // Square buttons use half the standard padding: the signs are
      // square art filling the inner square, so this padding is all the
      // white space between the sign and the button's border.
      padding: EdgeInsets.all(
        square ? AppSizes.spacingSmall / 2 : AppSizes.spacingSmall,
      ),
      decoration: BoxDecoration(
        color: placeholder
            ? Colors.transparent
            : Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppSizes.borderRadiusLarge),
        border: Border.all(
          color: placeholder ? Colors.transparent : AppColors.catrinBlue,
          width: 3,
        ),
      ),
      child: content,
    );
  }
}
