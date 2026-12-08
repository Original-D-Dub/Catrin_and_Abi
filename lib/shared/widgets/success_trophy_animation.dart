import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// The success screen's default centre animation: two layers of radial
/// light beams turning in opposite directions around a central point, with
/// a trophy that zooms in from that point and then pulses every
/// [pulseInterval].
///
/// Shows the Welsh trophy for [locale] `'cy'`, the English one otherwise.
/// The zoom waits for [play] to become true, so it can be held back until
/// the success screen has faded in. With reduced motion turned on, the
/// beams stand still and the trophy simply appears, without pulsing.
class SuccessTrophyAnimation extends StatefulWidget {
  const SuccessTrophyAnimation({
    super.key,
    this.locale = 'en',
    this.play = true,
  });

  final String locale;

  /// Starts the trophy's zoom-in (and the pulses after it) once true.
  final bool play;

  static const String englishTrophy =
      'assets/images/success/bsl-eu-trophy-level-10-bronze.png';
  static const String welshTrophy =
      'assets/images/success/bsl-cy-trophy-level-10-bronze.png';

  /// Time between the starts of two trophy pulses.
  static const Duration pulseInterval = Duration(seconds: 6);

  /// How much bigger the trophy gets at the peak of each pulse.
  static const double pulseGrowth = 0.06;

  @override
  State<SuccessTrophyAnimation> createState() => _SuccessTrophyAnimationState();
}

class _SuccessTrophyAnimationState extends State<SuccessTrophyAnimation>
    with TickerProviderStateMixin {
  /// One full turn of the clockwise beams.
  static const Duration _clockwiseTurn = Duration(seconds: 40);

  /// One full turn of the counter-clockwise beams — a different speed, so
  /// the two layers keep crossing in new ways.
  static const Duration _counterTurn = Duration(seconds: 60);

  late final AnimationController _clockwise = AnimationController(
    vsync: this,
    duration: _clockwiseTurn,
  );
  late final AnimationController _counter = AnimationController(
    vsync: this,
    duration: _counterTurn,
  );

  /// Trophy zoom from the centre point to full size.
  late final AnimationController _zoom = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final Animation<double> _zoomScale = CurvedAnimation(
    parent: _zoom,
    curve: Curves.easeOutBack,
  );

  /// One double pulse — two quick beats, like a heartbeat: up by
  /// [SuccessTrophyAnimation.pulseGrowth] and back, a short pause, then the
  /// same again.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final Animation<double> _pulseScale = TweenSequence<double>([
    for (var beat = 0; beat < 2; beat++) ...[
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.0 + SuccessTrophyAnimation.pulseGrowth)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 2,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.0 + SuccessTrophyAnimation.pulseGrowth, end: 1.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 2,
      ),
      if (beat == 0) TweenSequenceItem(tween: ConstantTween(1.0), weight: 1),
    ],
  ]).animate(_pulse);

  /// The jiggle once the zoom lands: rocks back and forth
  /// [_jiggleSwings] times, each swing smaller than the last.
  late final AnimationController _jiggle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  static const int _jiggleSwings = 3;

  /// Largest tilt of the jiggle, in radians (about 10 degrees).
  static const double _jiggleAngle = 0.17;

  Timer? _pulseTimer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      _clockwise.stop();
      _counter.stop();
      _pulseTimer?.cancel();
      _zoom.value = 1;
    } else {
      if (!_clockwise.isAnimating) _clockwise.repeat();
      if (!_counter.isAnimating) _counter.repeat();
      _maybeStart();
    }
  }

  @override
  void didUpdateWidget(covariant SuccessTrophyAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.play && !oldWidget.play) _maybeStart();
  }

  /// Zooms the trophy in, then pulses it every
  /// [SuccessTrophyAnimation.pulseInterval] — once, when [play] is true.
  void _maybeStart() {
    if (_started || !widget.play) return;
    if (MediaQuery.of(context).disableAnimations) return;
    _started = true;
    _zoom.forward(from: 0).whenComplete(() async {
      if (!mounted) return;
      await _jiggle.forward(from: 0).orCancel.catchError((_) {});
      if (!mounted) return;
      _pulseTimer = Timer.periodic(SuccessTrophyAnimation.pulseInterval, (_) {
        if (mounted) _pulse.forward(from: 0);
      });
    });
  }

  @override
  void dispose() {
    _pulseTimer?.cancel();
    _clockwise.dispose();
    _counter.dispose();
    _zoom.dispose();
    _pulse.dispose();
    _jiggle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trophy = widget.locale == 'cy'
        ? SuccessTrophyAnimation.welshTrophy
        : SuccessTrophyAnimation.englishTrophy;
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = min(constraints.maxWidth, constraints.maxHeight);
        final trophySize = side * 0.62;
        return ClipRect(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Beams fill the slot; both layers share its centre point.
              Positioned.fill(
                child: RotationTransition(
                  turns: _clockwise,
                  child: const CustomPaint(
                    painter: _BeamsPainter(
                      beams: 12,
                      colour: Color(0xFFFFE9A8),
                      opacity: 0.55,
                      beamFraction: 0.45,
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: RotationTransition(
                  turns: ReverseAnimation(_counter),
                  child: const CustomPaint(
                    painter: _BeamsPainter(
                      beams: 9,
                      colour: Colors.white,
                      opacity: 0.4,
                      beamFraction: 0.35,
                      phase: 0.5,
                    ),
                  ),
                ),
              ),
              ScaleTransition(
                scale: _zoomScale,
                child: ScaleTransition(
                  scale: _pulseScale,
                  child: AnimatedBuilder(
                    animation: _jiggle,
                    builder: (context, child) {
                      final t = _jiggle.value;
                      // Three full back-and-forth swings, dying away.
                      final angle = sin(t * _jiggleSwings * 2 * pi) *
                          _jiggleAngle *
                          (1 - t);
                      return Transform.rotate(angle: angle, child: child);
                    },
                    child: Image.asset(
                      trophy,
                      width: trophySize,
                      height: trophySize,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Paints [beams] evenly spaced wedges of light from the centre of its
/// area, each fading out towards the edge so the layer has no hard rim.
class _BeamsPainter extends CustomPainter {
  const _BeamsPainter({
    required this.beams,
    required this.colour,
    required this.opacity,
    required this.beamFraction,
    this.phase = 0,
  });

  final int beams;
  final Color colour;

  /// Opacity of each beam at the centre point.
  final double opacity;

  /// Share (0–1) of each beam's slice of the circle that is lit.
  final double beamFraction;

  /// Rotates the beams by this share of one slice, so two layers with the
  /// same count wouldn't line up.
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    // Reaches the corners, so the beams still fill the area as it turns.
    final radius = size.longestSide * 0.75;
    final rect = Rect.fromCircle(center: centre, radius: radius);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          colour.withValues(alpha: opacity),
          colour.withValues(alpha: opacity * 0.4),
          colour.withValues(alpha: 0),
        ],
        stops: const [0, 0.45, 1],
      ).createShader(rect);
    final slice = 2 * pi / beams;
    final sweep = slice * beamFraction;
    for (var i = 0; i < beams; i++) {
      final start = (i + phase) * slice - sweep / 2;
      final path = Path()
        ..moveTo(centre.dx, centre.dy)
        ..arcTo(rect, start, sweep, false)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BeamsPainter old) =>
      old.beams != beams ||
      old.colour != colour ||
      old.opacity != opacity ||
      old.beamFraction != beamFraction ||
      old.phase != phase;
}
