import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';

/// Width of the [BonusPot]; [BonusPot.height] keeps its proportions.
const double _potWidth = 88;

/// The bonus pot shown in the bottom-left corner of the BSL CCVC/CVCC
/// levels. Alternative-spelling words float down into it, and [count] is
/// written on its front — blank rather than 0 until the first bonus word.
///
/// The number pops (scales up and settles) each time [count] goes up.
class BonusPot extends StatelessWidget {
  /// Bonus points to show; 0 shows nothing.
  final int count;

  const BonusPot({super.key, required this.count});

  static const double width = _potWidth;
  static const double height = _potWidth * 0.9;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: count == 0 ? 'Bonus pot, empty' : 'Bonus pot, $count',
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: _PotPainter(),
          child: Padding(
            // Centre the number on the pot's body, below the rim.
            padding: EdgeInsets.only(top: height * 0.22),
            child: Center(
              child: count == 0
                  ? null
                  : TweenAnimationBuilder<double>(
                      key: ValueKey(count),
                      tween: Tween(begin: 1.5, end: 1.0),
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.elasticOut,
                      builder: (context, scale, child) =>
                          Transform.scale(scale: scale, child: child),
                      child: Text(
                        '$count',
                        style: const TextStyle(
                          fontFamily: 'Quicksand',
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: Colors.black45,
                              blurRadius: 3,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints a round-bellied gold pot with a darker rim and opening.
class _PotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const gold = AppColors.connectorGold;
    final darkGold = Color.lerp(gold, Colors.brown.shade900, 0.45)!;
    final lightGold = Color.lerp(gold, Colors.white, 0.35)!;

    // Shadow under the pot.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, h * 0.96),
        width: w * 0.8,
        height: h * 0.08,
      ),
      Paint()..color = Colors.black26,
    );

    // Body: narrow neck flaring to a round belly.
    final body = Path()
      ..moveTo(w * 0.22, h * 0.16)
      ..cubicTo(w * 0.22, h * 0.30, w * 0.02, h * 0.38, w * 0.04, h * 0.62)
      ..cubicTo(w * 0.06, h * 0.86, w * 0.26, h * 0.95, w * 0.5, h * 0.95)
      ..cubicTo(w * 0.74, h * 0.95, w * 0.94, h * 0.86, w * 0.96, h * 0.62)
      ..cubicTo(w * 0.98, h * 0.38, w * 0.78, h * 0.30, w * 0.78, h * 0.16)
      ..close();
    final bodyRect = Rect.fromLTWH(0, 0, w, h);
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [lightGold, gold, darkGold],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(bodyRect),
    );
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = darkGold,
    );

    // Rim and the dark opening inside it.
    final rim = Rect.fromCenter(
      center: Offset(w / 2, h * 0.14),
      width: w * 0.68,
      height: h * 0.18,
    );
    canvas.drawOval(rim, Paint()..color = gold);
    canvas.drawOval(
      rim,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = darkGold,
    );
    canvas.drawOval(rim.deflate(5), Paint()..color = Colors.brown.shade900);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A bonus word floating from [from] down into the pot at [to] (both in the
/// coordinates of the enclosing [Stack]): it pops up, then glides down,
/// shrinking and fading as it drops into the pot. Calls [onLanded] when it
/// arrives so the pot's count can go up.
class BonusWordFlight extends StatefulWidget {
  final String word;
  final Offset from;
  final Offset to;
  final VoidCallback onLanded;

  const BonusWordFlight({
    super.key,
    required this.word,
    required this.from,
    required this.to,
    required this.onLanded,
  });

  @override
  State<BonusWordFlight> createState() => _BonusWordFlightState();
}

class _BonusWordFlightState extends State<BonusWordFlight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 1400),
        )
        ..forward().whenComplete(() {
          if (mounted) widget.onLanded();
        });

  /// Brief pop at the start, so the word is seen before it moves.
  static const double _popEnd = 0.2;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final double scale;
        final Offset position;
        double opacity = 1;
        if (t < _popEnd) {
          final p = Curves.easeOutBack.transform(t / _popEnd);
          scale = 0.6 + 0.4 * p;
          position = widget.from;
        } else {
          final p = (t - _popEnd) / (1 - _popEnd);
          // Drift sideways steadily but fall with gravity, for an arc.
          final dx = Curves.easeInOut.transform(p);
          final dy = Curves.easeInQuad.transform(p);
          position = Offset(
            widget.from.dx + (widget.to.dx - widget.from.dx) * dx,
            widget.from.dy + (widget.to.dy - widget.from.dy) * dy,
          );
          scale = 1.0 - 0.75 * Curves.easeIn.transform(p);
          if (p > 0.85) opacity = (1 - p) / 0.15;
        }
        return Positioned(
          left: position.dx,
          top: position.dy,
          child: FractionalTranslation(
            translation: const Offset(-0.5, -0.5),
            child: Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: Transform.scale(scale: scale, child: child),
            ),
          ),
        );
      },
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.connectorGold, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            widget.word,
            style: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
              letterSpacing: 4,
              color: AppColors.connectorGold,
            ),
          ),
        ),
      ),
    );
  }
}
