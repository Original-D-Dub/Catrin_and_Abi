import 'package:material_ui/material_ui.dart';

import '../providers/bubble_shooter_provider.dart';
import 'bubble_board_painter.dart';
import 'bubble_shooter_background.dart';
import 'cannon_sign.dart';
import '../../../shared/widgets/yarn_frame.dart';

/// The framed play board: felt landscape, cannon, hanging cluster and
/// everything in flight, plus the aim / fire gestures.
///
/// Drawn as separate layers, each in its own [RepaintBoundary], so each
/// repaints only when its own part changes:
///
/// * background — never, once drawn (it's const, so it isn't rebuilt);
/// * barrel — on [BubbleShooterProvider.frame], a couple of shapes;
/// * cannon sign — while its Rive sign animates (see [CannonSign]);
/// * cluster — on [BubbleShooterProvider.cluster] only;
/// * moving parts (shot, aim guide, pops, falling bubbles, score labels) —
///   on [BubbleShooterProvider.frame].
///
/// Before, these all shared one layer, so every finger movement while
/// aiming, and every frame of the sign's animation, redrew the sky, hills,
/// trees and every bubble in the cluster.
class BubbleShooterBoard extends StatelessWidget {
  const BubbleShooterBoard({
    super.key,
    required this.provider,
    required this.width,
    required this.height,
  });

  final BubbleShooterProvider provider;

  /// Outer size of the board, frame included.
  final double width;
  final double height;

  /// The yarn frame's thickness around the board on each side.
  static const double _inset = kYarnThickness;

  @override
  Widget build(BuildContext context) {
    final innerWidth = width - _inset * 2;
    final innerHeight = height - _inset * 2;
    final scale = innerWidth / BubbleShooterProvider.boardWidth;
    provider.setBoardHeight(innerHeight / scale);

    Offset toUnits(Offset local) => local / scale;
    final cannon = provider.cannonPosition;
    const cannonRadius = BubbleShooterProvider.cannonRadius;

    return YarnFrame(
      borderRadius: 22,
      clipChild: true,
      child: Stack(
        children: [
          const Positioned.fill(
            child: RepaintBoundary(child: BubbleShooterBackground()),
          ),
          // Cannon: barrel underneath, then the round body holding the
          // BSL sign, then the cluster and moving parts (bubbles fly
          // over both).
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: CannonBarrelPainter(provider: provider, scale: scale),
              ),
            ),
          ),
          Positioned(
            left: (cannon.dx - cannonRadius) * scale,
            top: (cannon.dy - cannonRadius) * scale,
            width: cannonRadius * 2 * scale,
            height: cannonRadius * 2 * scale,
            child: CannonSign(
              colours: provider.currentLevel.colours,
              loaded: provider.loadedColour,
              showColourHint: provider.currentLevel.showsColourHint,
              scale: scale,
            ),
          ),
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: BubbleClusterPainter(provider: provider, scale: scale),
              ),
            ),
          ),
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (d) => provider.aimAt(toUnits(d.localPosition)),
              onPanUpdate: (d) => provider.aimAt(toUnits(d.localPosition)),
              onPanEnd: (_) => provider.fire(),
              onPanCancel: provider.cancelAim,
              onTapUp: (d) => _onTap(toUnits(d.localPosition)),
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: BubbleBoardPainter(provider: provider, scale: scale),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Tapping above the cannon fires straight at that spot. Taps on the
  /// cannon itself, or level with/below it, are ignored.
  void _onTap(Offset pos) {
    final cannon = provider.cannonPosition;
    if ((pos - cannon).distance < BubbleShooterProvider.cannonRadius ||
        pos.dy > cannon.dy - 1) {
      return;
    }
    provider.aimAt(pos);
    provider.fire();
  }
}
