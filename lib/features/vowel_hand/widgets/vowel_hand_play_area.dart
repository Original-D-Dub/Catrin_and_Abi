import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../models/vowel_target.dart';
import '../providers/vowel_hand_provider.dart';
import 'bonus_pot.dart';
import 'hand_display.dart';
import 'hint_flash.dart';
import 'pointy_finger_cursor.dart';
import 'vowel_badge.dart';

/// The game area: the open hand (with the toddler levels' flashing hint),
/// the IAC W/Y badges, the bonus pot, the "Try again" message and the
/// pointy-finger cursor, with touch handling over all of it.
///
/// The cursor follows [VowelHandProvider.pointer] through its own
/// [ValueListenableBuilder] and layer, so dragging a finger repaints only
/// the cursor. The hand and its hint sit in a layer of their own too.
class VowelHandPlayArea extends StatefulWidget {
  const VowelHandPlayArea({
    super.key,
    required this.provider,
    required this.localizer,
    required this.potKey,
    required this.potCount,
    required this.showTryAgain,
  });

  final VowelHandProvider provider;
  final AppLocalizations localizer;

  /// Key on the bonus pot, so bonus words can be flown into it.
  final GlobalKey potKey;

  /// The number shown on the bonus pot.
  final int potCount;

  /// Whether the "Try again" message is showing.
  final bool showTryAgain;

  @override
  State<VowelHandPlayArea> createState() => _VowelHandPlayAreaState();
}

class _VowelHandPlayAreaState extends State<VowelHandPlayArea> {
  /// The hand's render box, for converting touches into hand coordinates.
  final GlobalKey _handKey = GlobalKey();

  /// The gesture detector's render box, the other end of that conversion.
  final GlobalKey _gestureKey = GlobalKey();

  /// Current size of the hand box (for hit-testing on release).
  Size _handSize = Size.zero;

  VowelHandProvider get _provider => widget.provider;

  /// Size of the open hand box: 95% of the screen width (80% when the W/Y
  /// badges are shown, leaving room for them) at the image's aspect ratio.
  /// Derived purely from the screen size and level, so it is known up front
  /// and never changes as content elsewhere on the screen appears.
  Size _handSizeFor(BuildContext context) {
    final widthFraction = _provider.showsWyBadges ? 0.8 : 0.95;
    final width = MediaQuery.sizeOf(context).width * widthFraction;
    return Size(
      width,
      width * VowelHandConstants.imageHeight / VowelHandConstants.imageWidth,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = _provider;
    // Calculated synchronously so the cursor and hit-testing use the correct
    // size from the first frame, with no post-layout rebuild.
    final handSize = _handSizeFor(context);
    _handSize = handSize;
    final screenWidth = MediaQuery.sizeOf(context).width;

    return GestureDetector(
      key: _gestureKey,
      onPanStart: (details) => _handleTouch(details.localPosition),
      onPanUpdate: (details) => _handleTouch(details.localPosition),
      onPanEnd: (_) => _handleTouchEnd(),
      child: Stack(
        children: [
          // Hand display. Centred vertically when it fits; otherwise pinned
          // to the top so the fingertips stay visible and the sleeve is
          // clipped at the bottom of the game area. The game area's height
          // is fixed for the session, so this position doesn't change when
          // the game starts.
          LayoutBuilder(
            builder: (context, constraints) {
              // The rotation lifts the middle fingertip to the box's top
              // edge, so keep a small gap above it to avoid clipping.
              final minTop = handSize.height * 0.02;
              final horizontalShift = screenWidth * 0.07;
              return Stack(
                children: [
                  Positioned(
                    left:
                        (constraints.maxWidth - handSize.width) / 2 +
                        horizontalShift,
                    top: math.max(
                      minTop,
                      (constraints.maxHeight - handSize.height) / 2,
                    ),
                    width: handSize.width,
                    height: handSize.height,
                    // Rotated 15° anti-clockwise. The rotation sits above
                    // _handKey, so globalToLocal on the hand's RenderBox
                    // maps touches into the unrotated image space and the
                    // fingertip outlines still line up.
                    child: Transform.rotate(
                      angle: -15 * math.pi / 180,
                      // Its own layer: the hint's flashing repaints only
                      // the hand.
                      child: RepaintBoundary(
                        child: Stack(
                          children: [
                            HandDisplay(
                              key: _handKey,
                              // IAC: drop the sleeve below the cuff so it
                              // overlaps the W/Y badges less.
                              clipBelowCuff: provider.showsWyBadges,
                            ),
                            // Toddler-level hint: the correct fingertip
                            // flashes red.
                            if (_hintTarget() case final target?)
                              Positioned.fill(
                                child: HintFlash(
                                  key: ValueKey(provider.hintToken),
                                  child: CustomPaint(
                                    painter: FingertipHintPainter(target),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          // W and Y vowel badges (IAC only) — bottom corners
          if (provider.showsWyBadges) ...[
            for (final (vowel, left) in const [('w', true), ('y', false)])
              Positioned(
                left: left ? 16 : null,
                right: left ? null : 16,
                bottom: 0,
                child: RepaintBoundary(
                  child: VowelBadge(
                    vowel: vowel,
                    onTap: () => provider.onTapAdditionalVowel(vowel),
                    hintToken: provider.hintVowel == vowel
                        ? provider.hintToken
                        : null,
                  ),
                ),
              ),
          ],

          // Bonus pot (BSL CCVC/CVCC levels) — bottom-left corner. Ignores
          // touches so it never blocks the hand.
          if (provider.showsBonusPot)
            Positioned(
              left: 16,
              bottom: 0,
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: BonusPot(key: widget.potKey, count: widget.potCount),
                ),
              ),
            ),

          // "Try again" after a wrong tap, over the palm so it doesn't
          // cover any fingertip.
          Align(
            alignment: const Alignment(0, 0.35),
            child: _TryAgainMessage(
              visible:
                  widget.showTryAgain &&
                  provider.gameState == VowelHandGameState.playing,
              label: widget.localizer.translate('general.try_again'),
            ),
          ),

          // Pointy finger cursor (proportionally sized to hand). Rebuilt
          // on its own as the finger moves.
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: ValueListenableBuilder<Offset?>(
                  valueListenable: provider.pointer,
                  builder: (context, position, _) => position == null
                      ? const SizedBox.shrink()
                      : Stack(
                          children: [
                            PointyFingerCursor(
                              position: _handToLocal(position),
                              handSize: handSize,
                              isVisible: true,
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

  /// The fingertip currently flashing as a hint, or null (no hint, or the
  /// hint is on a w/y badge instead).
  VowelTarget? _hintTarget() {
    final vowel = _provider.hintVowel;
    if (vowel == null) return null;
    for (final target in VowelHandConstants.targets) {
      if (target.vowel == vowel) return target;
    }
    return null;
  }

  void _handleTouch(Offset position) {
    final handPosition = _localToHand(position);
    if (handPosition != null) _provider.onTouchUpdate(handPosition);
  }

  /// Finger lifted: checks the last position against the targets.
  void _handleTouchEnd() {
    final position = _provider.pointerPosition;
    if (position != null && _handSize != Size.zero) {
      _provider.onTouchEnd(position: position, handSize: _handSize);
    }
  }

  /// A position in the gesture detector, in hand coordinates.
  Offset? _localToHand(Offset localPosition) {
    final handBox = _handKey.currentContext?.findRenderObject() as RenderBox?;
    final gestureBox =
        _gestureKey.currentContext?.findRenderObject() as RenderBox?;
    if (handBox != null && gestureBox != null) {
      return handBox.globalToLocal(gestureBox.localToGlobal(localPosition));
    }
    return localPosition;
  }

  /// A position in hand coordinates, back in the gesture detector's, for
  /// drawing the cursor.
  Offset _handToLocal(Offset handPosition) {
    final handBox = _handKey.currentContext?.findRenderObject() as RenderBox?;
    final gestureBox =
        _gestureKey.currentContext?.findRenderObject() as RenderBox?;
    if (handBox != null && gestureBox != null) {
      return gestureBox.globalToLocal(handBox.localToGlobal(handPosition));
    }
    return handPosition;
  }
}

/// "Try again" in red over the palm. Fades in and out; ignores touches so
/// taps still reach the hand underneath.
class _TryAgainMessage extends StatelessWidget {
  const _TryAgainMessage({required this.visible, required this.label});

  final bool visible;
  final String label;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 200),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.paddingLarge,
            vertical: AppSizes.paddingMedium,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppSizes.borderRadiusXLarge),
            border: Border.all(color: AppColors.accentRed, width: 4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.refresh, color: AppColors.accentRed, size: 28),
              const SizedBox(width: AppSizes.spacingSmall),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Quicksand',
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accentRed,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
