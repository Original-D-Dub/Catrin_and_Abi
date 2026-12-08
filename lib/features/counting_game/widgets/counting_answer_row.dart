import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../bsl_maths/widgets/bsl_number_display.dart';

/// The row of three BSL-number answer buttons. Disabled answers (tried and
/// wrong, or all of them during the pause after a tap) are greyed out.
class CountingAnswerRow extends StatelessWidget {
  final List<int> options;
  final Set<int> disabledAnswers;
  final ValueChanged<int> onTap;

  /// False for levels that drill sign recognition without the numeral as
  /// a crutch — see [DotColourPair.showAnswerNumerals].
  final bool showNumbers;

  const CountingAnswerRow({
    super.key,
    required this.options,
    required this.disabledAnswers,
    required this.onTap,
    this.showNumbers = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: options.map((n) {
        final isDisabled = disabledAnswers.contains(n);

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.spacingSmall,
            ),
            child: GestureDetector(
              onTap: isDisabled ? null : () => onTap(n),
              child: AnimatedOpacity(
                opacity: isDisabled ? 0.35 : 1.0,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  padding: const EdgeInsets.all(AppSizes.spacingSmall),
                  decoration: BoxDecoration(
                    color: isDisabled
                        ? Colors.grey.shade300
                        : Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(
                      AppSizes.borderRadiusLarge,
                    ),
                    border: Border.all(
                      color: isDisabled
                          ? Colors.grey.shade400
                          : AppColors.catrinBlue,
                      width: 3,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // BSL hand sign (PNG for 0-10, Rive for teen numbers)
                      isDisabled
                          ? ColorFiltered(
                              colorFilter: const ColorFilter.mode(
                                Colors.grey,
                                BlendMode.saturation,
                              ),
                              child: BslNumberDisplay(number: n, size: 72),
                            )
                          : BslNumberDisplay(number: n, size: 72),
                      if (showNumbers) ...[
                        const SizedBox(height: 4),
                        // Numeral label below the sign
                        Text(
                          '$n',
                          style: TextStyle(
                            fontFamily: 'Quicksand',
                            fontSize: AppSizes.fontSizeHeading,
                            fontWeight: FontWeight.w600,
                            color: isDisabled
                                ? Colors.grey.shade500
                                : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
