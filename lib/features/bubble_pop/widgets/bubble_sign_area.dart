import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/button.dart';
import '../../../shared/widgets/sign_letter_image.dart';
import 'champion_feedback.dart';

/// The target letter's sign in a rounded white frame, overlapping the top
/// of the play area, with the "Find the letter" label centred on its bottom
/// edge and (in Champion Mode) the floating "+20" / "-5" points feedback on
/// its right.
///
/// Takes plain values rather than the provider, so it only rebuilds when
/// the screen does — never on the per-frame bubble movement.
class BubbleSignArea extends StatelessWidget {
  const BubbleSignArea({
    super.key,
    required this.targetLetter,
    required this.scale,
    required this.localizer,
    this.pointsDelta,
    this.pointsDeltaSerial = 0,
  });

  /// The letter to find; empty shows an empty frame.
  final String targetLetter;

  /// 1×, 1.5× or 2× depending on screen width.
  final double scale;

  final AppLocalizations localizer;

  /// Champion Mode points change to show, or null for none.
  final int? pointsDelta;

  /// Bumps on every new points change, so a repeat of the same value still
  /// replays the popup.
  final int pointsDeltaSerial;

  @override
  Widget build(BuildContext context) {
    final signHeight = 120 * scale;
    return SizedBox(
      height: signHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Letter sign in rounded container
          Center(
            child: Container(
              width: 140 * scale,
              height: signHeight,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16 * scale),
                border: Border.all(
                  color: AppColors.headerBorderDark,
                  width: 4 * scale,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(21 * scale),
                child: targetLetter.isNotEmpty
                    ? Padding(
                        padding: EdgeInsets.all(8 * scale),
                        child: SignLetterImage(
                          letter: targetLetter,
                          fit: BoxFit.contain,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),

          // Champion Mode: floating "+20" / "-5" points feedback on the
          // right of the sign.
          if (pointsDelta != null)
            Positioned(
              right: 8 * scale,
              top: 24 * scale,
              child: ChampionPointsPopup(
                delta: pointsDelta!,
                serial: pointsDeltaSerial,
                scale: scale,
              ),
            ),

          // "Find the letter" label, vertically centered on the sign's
          // bottom edge via a translation by half its own height.
          Positioned(
            left: 0,
            right: 0,
            top: signHeight,
            child: Center(
              child: FractionalTranslation(
                translation: const Offset(0, -0.5),
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: AppColors.accentPurple,
                    borderRadius: BorderRadius.circular(16 * scale),
                  ),
                  child: Stack(
                    children: [
                      const Positioned.fill(child: FuzzTexture()),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 20 * scale,
                          vertical: 6 * scale,
                        ),
                        child: Text(
                          localizer('bubble_pop.find_label'),
                          style: const TextStyle(
                            fontFamily: 'Quicksand',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
