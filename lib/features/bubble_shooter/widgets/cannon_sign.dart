import 'package:material_ui/material_ui.dart';
import 'package:rive/rive.dart' show Fit;

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/bsl_colour_sign.dart';
import '../models/bubble_shooter_models.dart';
import 'bubble_board_painter.dart';

/// The cannon's round body: a rainbow ring around a white disc showing the
/// BSL sign for the loaded colour. When [showColourHint] is set the disc is
/// edged in the loaded colour; otherwise there's no edge and the rainbow
/// ring is wider instead.
///
/// The sign covers the whole white disc and is cropped to its circle.
/// The bottom of the body is clipped by the board frame, level with
/// [BubbleShooterProvider.cannonOffsetFromBottom] below the centre. One
/// [BslColourSign] is kept mounted
/// per level colour (in an [IndexedStack]) so switching colours doesn't
/// reload the .riv file.
///
/// The Rive sign animates on its own, so the whole body sits in a
/// [RepaintBoundary]: while the sign plays, only the cannon repaints, not
/// the cluster and background around it.
class CannonSign extends StatelessWidget {
  const CannonSign({
    super.key,
    required this.colours,
    required this.loaded,
    required this.showColourHint,
    required this.scale,
  });

  final List<BubbleColour> colours;
  final BubbleColour? loaded;
  final bool showColourHint;
  final double scale;

  /// Width of the rainbow ring, and of the coloured edge inside it (units).
  static const double _ringWidth = 0.35;
  static const double _edgeWidth = 0.22;

  @override
  Widget build(BuildContext context) {
    final current = loaded ?? colours.first;
    final index = colours.indexOf(current).clamp(0, colours.length - 1);
    final tones = bubbleTones(current);

    return RepaintBoundary(
      child: Container(
        // Without the coloured edge, the rainbow ring takes up its width, so
        // the white disc and sign stay the same size.
        padding: EdgeInsets.all(
          (showColourHint ? _ringWidth : _ringWidth + _edgeWidth) * scale,
        ),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const SweepGradient(
            colors: [...BubbleBoardPainter.rainbow, Color(0xFFFF3B3B)],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 0.4 * scale,
              offset: Offset(0, 0.15 * scale),
            ),
          ],
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: showColourHint
                ? Border.all(
                    color: current == BubbleColour.white
                        ? AppColors.headerBorderDark
                        : tones.base,
                    width: _edgeWidth * scale,
                  )
                : null,
          ),
          // The sign fills the whole disc; the circle crops whatever
          // overflows.
          child: ClipOval(
            child: IndexedStack(
              index: index,
              sizing: StackFit.expand,
              children: [
                for (final colour in colours)
                  BslColourSign(
                    key: ValueKey(colour),
                    colourName: colour.name,
                    active: colour == current,
                    replayInterval: const Duration(seconds: 4),
                    fit: Fit.cover,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
