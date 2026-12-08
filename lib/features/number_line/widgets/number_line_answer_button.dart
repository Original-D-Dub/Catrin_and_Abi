import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/asset_paths.dart';
import '../../bsl_maths/widgets/bsl_number_display.dart';

/// One answer: a square button in the app's nested double-frame design —
/// a light purple outer frame around a dark purple inner field — holding
/// the BSL number sign inside a light purple sign box. The sign scales to
/// fill the box vertically with no padding, and the numeral is printed
/// below, centred. On [showBslOnly] levels the numeral is hidden and the
/// sign must be read alone.
class NumberLineAnswerButton extends StatelessWidget {
  final int n;
  final bool disabled;
  final bool showBslOnly;
  final VoidCallback onTap;

  /// Base height of the BSL number sign before [BoxFit.contain] scales it
  /// to fill the square button — larger buttons render proportionally
  /// larger signs. The sign art is square, so it fills the white box
  /// edge to edge.
  static const double _bslSignHeight = 120.0;

  /// Light purple for the outer frame's ring and the sign box border, so
  /// the nested frames read as two distinct frames against the dark
  /// purple field (mirroring the light-ring-around-saturated-field effect
  /// of the app's header container pair).
  static const Color _frameLight = Color(0xFFBA68C8);

  /// The BSL sign for [n], rendered from the PNG number-sign art in
  /// assets/bsl_numbers_png. The two-handed "10" is composed from its
  /// left and right hand images (see [BslTenSign]).
  static Widget _bslSign(int n, {required double height}) {
    if (n == 10) {
      return BslTenSign(height: height, spacing: 4);
    }
    return Image.asset(AssetPaths.bslNumberPng(n), height: height);
  }

  const NumberLineAnswerButton({
    super.key,
    required this.n,
    required this.onTap,
    this.disabled = false,
    this.showBslOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: disabled ? null : onTap,
      child: AnimatedOpacity(
        opacity: disabled ? 0.5 : 1.0,
        duration: const Duration(milliseconds: 200),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              // Square: the Row gives the button its width; this matches
              // the height to it.
              aspectRatio: 1,
              child: Container(
                width: double.infinity,
                // ── Outer frame ── light purple, so the 2px padding ring
                // between the two frames reads as its own frame layer.
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: _frameLight,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.bslPurpleOutline,
                    width: 2,
                  ),
                ),
                child: Container(
                  width: double.infinity,
                  height: double.infinity,
                  // ── Inner frame — dark purple field, 0 padding ──
                  padding: EdgeInsets.zero,
                  decoration: BoxDecoration(
                    color: AppColors.bslPurple,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.bslPurpleOutline,
                      width: 2,
                    ),
                  ),
                  child: Container(
                    width: double.infinity,
                    height: double.infinity,
                    // ── Sign box ── light purple border; the 2px margin
                    // keeps it inside the inner frame's own border so the
                    // double frame stays visible. No `alignment` here on
                    // purpose: alignment would hand the FittedBox loose
                    // constraints, letting it collapse-wrap the sign at
                    // its base 120px — with tight fill constraints,
                    // BoxFit.contain scales the sign up to fill the box.
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _frameLight, width: 2),
                    ),
                    child: FittedBox(
                      // Contain: the sign grows to fill the square
                      // vertically, and still shrinks when a wide sign
                      // (the two-handed "10") needs the width.
                      fit: BoxFit.contain,
                      child: _bslSign(n, height: _bslSignHeight),
                    ),
                  ),
                ),
              ),
            ),
            // The numeral sits below the button, centred — hidden on
            // BSL-only levels, where the sign must be read alone.
            if (!showBslOnly) ...[
              const SizedBox(height: AppSizes.spacingSmall),
              Text(
                '$n',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Quicksand',
                  fontSize: AppSizes.fontSizeHeading,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
