import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import 'button.dart' show FuzzTextureBuilder, fuzzTextPaint;

/// Default thickness of the yarn strand around a [YarnFrame].
const double kYarnThickness = 12;

/// A frame edged with a strand of twisted woollen yarn in the header
/// purples, around a [color]-filled inside holding [child].
///
/// Replaces the old purple "double border" (light band between two dark
/// lines) used around game play areas and buttons. The yarn is drawn by one
/// painter: a drop shadow, the strand itself, slanted plies twisting along
/// it, the buttons' felt texture, an inner shadow, and a few stray fibres
/// for a woolly edge.
class YarnFrame extends StatelessWidget {
  const YarnFrame({
    super.key,
    required this.child,
    this.color,
    this.borderRadius = 24,
    this.circle = false,
    this.thickness = kYarnThickness,
    this.padding = EdgeInsets.zero,
    this.clipChild = false,
    this.width,
    this.height,
  });

  final Widget child;

  /// Fill inside the yarn. Null leaves it transparent.
  final Color? color;

  /// Corner radius of the frame's outer edge. Ignored when [circle] is set.
  final double borderRadius;

  /// Frame a circle instead of a rounded rectangle.
  final bool circle;

  /// Width of the yarn strand; [child] sits this far inside the edge.
  final double thickness;

  /// Space between the yarn and [child].
  final EdgeInsetsGeometry padding;

  /// Clip [child] to the inside of the yarn (rounded, or circular).
  final bool clipChild;

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    Widget inner = Padding(padding: padding, child: child);
    if (clipChild) {
      inner = circle
          ? ClipOval(child: inner)
          : ClipRRect(
              borderRadius: BorderRadius.circular(
                math.max(0, borderRadius - thickness),
              ),
              child: inner,
            );
    }
    return SizedBox(
      width: width,
      height: height,
      child: FuzzTextureBuilder(
        builder: (context, felt) => CustomPaint(
          painter: _YarnPainter(
            devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
            fill: color,
            radius: borderRadius,
            circle: circle,
            thickness: thickness,
            felt: felt,
          ),
          child: Padding(padding: EdgeInsets.all(thickness), child: inner),
        ),
      ),
    );
  }
}

class _YarnPainter extends CustomPainter {
  _YarnPainter({
    required this.devicePixelRatio,
    required this.fill,
    required this.radius,
    required this.circle,
    required this.thickness,
    required this.felt,
  });

  final double devicePixelRatio;
  final Color? fill;
  final double radius;
  final bool circle;
  final double thickness;

  /// The felt texture blended over the strand; null until it has loaded.
  final ui.Image? felt;

  /// Drop shadow under the strand: opacity and blur radius (logical px).
  static const double _dropShadowAlpha = 0.5;
  static const double _dropShadowBlur = 2;

  /// Inner shadow inside the strand: opacity and blur radius (logical px).
  static const double _innerShadowAlpha = 0.25;
  static const double _innerShadowBlur = 4;

  /// Main body of the strand, and the lighter and darker tones of its plies.
  static const Color _base = AppColors.headerBackground;
  static const Color _light = AppColors.headerBackgroundLight;
  static const Color _dark = AppColors.headerBorderDark;

  /// The strand's centre line: [thickness] / 2 inside the frame's edge.
  Path _centreLine(Size size) {
    final rect = (Offset.zero & size).deflate(thickness / 2);
    if (circle) return Path()..addOval(rect);
    return Path()..addRRect(
      RRect.fromRectAndRadius(
        rect,
        Radius.circular(math.max(0, radius - thickness / 2)),
      ),
    );
  }

  /// The strand's outline as a filled ring: the frame's outer edge minus
  /// the edge [thickness] inside it (what stroking [_centreLine] covers).
  Path _ring(Size size) {
    final outer = Offset.zero & size;
    final inner = outer.deflate(thickness);
    final path = Path()..fillType = PathFillType.evenOdd;
    if (circle) {
      path
        ..addOval(outer)
        ..addOval(inner);
    } else {
      final centreRadius = math.max(0.0, radius - thickness / 2);
      path
        ..addRRect(
          RRect.fromRectAndRadius(
            outer,
            Radius.circular(centreRadius + thickness / 2),
          ),
        )
        ..addRRect(
          RRect.fromRectAndRadius(
            inner,
            Radius.circular(math.max(0, centreRadius - thickness / 2)),
          ),
        );
    }
    return path;
  }

  /// Rasterised strands, keyed by everything that changes how they look.
  /// Shared by all frames, so a frame rebuilt with the same size reuses
  /// its images. Least recently used entries are dropped past [_cacheSize].
  static final LinkedHashMap<String, List<(Rect, ui.Image)>> _cache =
      LinkedHashMap();
  static const int _cacheSize = 12;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= thickness || size.height <= thickness) return;
    final centre = _centreLine(size);

    // Inside fill, reaching the middle of the strand so no gap shows.
    if (fill != null) {
      canvas.drawPath(centre, Paint()..color = fill!);
    }

    // The strand is ~1000 small strokes and a blurred shadow. Android's
    // renderer (Impeller) re-draws every picture on every frame, so with
    // anything animating on screen (e.g. Bubble Pop's bubbles) the yarn was
    // being re-tessellated and re-blurred 60+ times a second. Instead it's
    // drawn once into images and each frame just copies those.
    final key =
        '${size.width}x${size.height}|$radius|$circle|$thickness|'
        '$devicePixelRatio|${felt == null ? 0 : identityHashCode(felt)}';
    var tiles = _cache.remove(key);
    tiles ??= _rasterise(size, centre);
    _cache[key] = tiles;
    while (_cache.length > _cacheSize) {
      final evicted = _cache.remove(_cache.keys.first)!;
      for (final (_, image) in evicted) {
        image.dispose();
      }
    }

    final paint = Paint()..filterQuality = FilterQuality.low;
    for (final (rect, image) in tiles) {
      canvas.drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        rect,
        paint,
      );
    }
  }

  /// Draws the strand into images covering only the frame's edges (four
  /// strips), rather than one image the size of the whole frame, so a large
  /// play area doesn't hold a full-screen texture. Small or circular frames
  /// are curved all the way round and get a single image.
  List<(Rect, ui.Image)> _rasterise(Size size, Path centre) {
    final recorder = ui.PictureRecorder();
    _paintStrand(Canvas(recorder), size, centre);
    final picture = recorder.endRecording();

    // How far in from the edge the strand, its rounded corners, shadow
    // and fibres reach.
    final band =
        (circle ? double.infinity : math.max(radius, thickness)) +
        thickness +
        4;
    final full = Offset.zero & size;
    final List<Rect> rects;
    if (band * 2 >= size.shortestSide) {
      rects = [full.inflate(thickness + 4)];
    } else {
      final m = thickness + 4; // room for the shadow and fibres outside
      rects = [
        Rect.fromLTRB(-m, -m, size.width + m, band),
        Rect.fromLTRB(-m, size.height - band, size.width + m, size.height + m),
        Rect.fromLTRB(-m, band, band, size.height - band),
        Rect.fromLTRB(
          size.width - band,
          band,
          size.width + m,
          size.height - band,
        ),
      ];
    }

    final tiles = <(Rect, ui.Image)>[];
    for (final rect in rects) {
      final w = (rect.width * devicePixelRatio).ceil();
      final h = (rect.height * devicePixelRatio).ceil();
      if (w <= 0 || h <= 0) continue;
      final r = ui.PictureRecorder();
      Canvas(r)
        ..scale(w / rect.width, h / rect.height)
        ..translate(-rect.left, -rect.top)
        ..drawPicture(picture);
      tiles.add((rect, r.endRecording().toImageSync(w, h)));
    }
    picture.dispose();
    return tiles;
  }

  void _paintStrand(Canvas canvas, Size size, Path centre) {
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final ring = _ring(size);

    // Drop shadow just below the strand, so it sits on the surface.
    canvas.drawPath(
      centre.shift(const Offset(0, 2)),
      stroke(Colors.black.withValues(alpha: _dropShadowAlpha), thickness)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          Shadow.convertRadiusToSigma(_dropShadowBlur),
        ),
    );

    // The strand, plies, felt and inner shadow go in their own layer so
    // the inner shadow can be clipped to what's been drawn (srcATop).
    canvas.saveLayer(null, Paint());

    // The strand: a dark outline round the purple body.
    canvas.drawPath(centre, stroke(_dark, thickness));
    canvas.drawPath(centre, stroke(_base, thickness * 0.78));

    final half = thickness * 0.39;
    final slant = half * 0.9;
    final plyPaint = stroke(_light.withValues(alpha: 0.9), thickness * 0.26);
    final groovePaint = stroke(_dark.withValues(alpha: 0.55), thickness * 0.1);
    final fibrePaint = stroke(_light.withValues(alpha: 0.55), 0.7);

    for (final metric in centre.computeMetrics()) {
      // Whole number of twists, so the plies meet evenly where the closed
      // path joins up.
      final count = math.max(1, (metric.length / (thickness * 0.75)).round());
      final spacing = metric.length / count;

      for (var i = 0; i < count; i++) {
        final d = i * spacing;
        final tangent = metric.getTangentForOffset(d);
        if (tangent == null) continue;
        final p = tangent.position;
        final t = tangent.vector;
        final n = Offset(-t.dy, t.dx);

        // One ply: a slanted, slightly bowed stroke across the strand.
        Path ply(Offset at) {
          final a = at + n * half - t * slant;
          final b = at - n * half + t * slant;
          final control = at + t * (slant * 0.35) + n * (half * 0.15);
          return Path()
            ..moveTo(a.dx, a.dy)
            ..quadraticBezierTo(control.dx, control.dy, b.dx, b.dy);
        }

        canvas.drawPath(ply(p + t * (spacing / 2)), groovePaint);
        canvas.drawPath(ply(p), plyPaint);
      }
    }

    // Felt texture over the strand and its plies.
    if (felt != null) {
      canvas
        ..save()
        ..clipPath(ring)
        ..drawRect(ring.getBounds(), fuzzTextPaint(felt!))
        ..restore();
    }

    // Inner shadow: everything outside the strand, blurred, darkening the
    // strand's edges from inside. Drawn srcATop so it only lands on the
    // strand already in the layer.
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(ring.getBounds().inflate(_innerShadowBlur * 4))
      ..addPath(ring, Offset.zero);
    canvas
      ..drawPath(
        outside,
        Paint()
          ..blendMode = BlendMode.srcATop
          ..color = Colors.black.withValues(alpha: _innerShadowAlpha)
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            Shadow.convertRadiusToSigma(_innerShadowBlur),
          ),
      )
      ..restore();

    for (final metric in centre.computeMetrics()) {

      // Stray fibres on both edges. Seeded by the strand length, so they
      // stay put from frame to frame.
      final random = math.Random(metric.length.round());
      final fibres = (metric.length / 3).round();
      for (var i = 0; i < fibres; i++) {
        final tangent = metric.getTangentForOffset(
          random.nextDouble() * metric.length,
        );
        if (tangent == null) continue;
        final t = tangent.vector;
        final n = Offset(-t.dy, t.dx);
        final side = random.nextBool() ? 1.0 : -1.0;
        final start = tangent.position + n * side * (thickness * 0.42);
        final out =
            n * side * (1 + random.nextDouble() * 1.5) +
            t * ((random.nextDouble() - 0.5) * 2.5);
        canvas.drawLine(start, start + out, fibrePaint);
      }
    }
  }

  @override
  bool shouldRepaint(_YarnPainter old) =>
      old.devicePixelRatio != devicePixelRatio ||
      old.fill != fill ||
      old.radius != radius ||
      old.circle != circle ||
      old.thickness != thickness ||
      old.felt != felt;
}
