import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/scheduler.dart';

import '../../core/constants/app_colors.dart';

/// A brand background: semi-transparent white "Catrin & Abi" line art
/// repeated in staggered rows over a solid colour.
///
/// Use it anywhere a [Decoration] is accepted:
///
/// ```dart
/// Container(decoration: const LogoTileDecoration(), child: ...)         // blue (games)
/// Container(decoration: const LogoTileDecoration.purple(), child: ...)  // purple (home)
/// ```
///
/// The logos are sized from the *screen's* shorter side, not the box being
/// painted, so they appear at exactly the same size in portrait and
/// landscape (and under an app bar or not): about six logos fit across the
/// short side, matching the original artwork. The tile is drawn with a
/// repeating [ImageShader], so there are no seams between tiles at any size
/// or pixel ratio.
class LogoTileDecoration extends Decoration {
  /// Blue game background ([AppColors.mathBackground]), lines at 33% white.
  const LogoTileDecoration({
    this.color = AppColors.mathBackground,
    this.lineOpacity = 0.33,
    this.compactLogosAcross,
  });

  /// Purple home-screen background ([AppColors.homeBackground]), lines at
  /// 25% white. On phones (shorter side < 600) the logos are
  /// larger: 5 across instead of ~6.
  const LogoTileDecoration.purple()
      : color = AppColors.homeBackground,
        lineOpacity = 0.25,
        compactLogosAcross = 5;

  /// Solid colour under the line art.
  final Color color;

  /// Opacity of the white line art, 0–[tileLineOpacity] (0.33 = 33% white).
  final double lineOpacity;

  /// Opacity of the lines baked into the tile PNG. Painted opacities are
  /// scaled relative to this, so it is also the maximum [lineOpacity].
  static const double tileLineOpacity = 0.45;

  /// Logos across the screen's shorter side on small devices (shorter side
  /// under [compactBreakpoint], i.e. phones), in place of
  /// [logosAcrossShortSide]. Null keeps the standard spacing everywhere.
  final double? compactLogosAcross;

  /// Screens whose shorter side is below this (logical px) are "compact".
  static const double compactBreakpoint = 600;

  /// The line-art tile (white lines on transparent). Also accepted as
  /// `backgroundImage:` by widgets that take an asset path (e.g.
  /// GameIntroCountdown), which then paint the blue decoration instead of a
  /// stretched image.
  static const String asset = 'assets/backgrounds/math-lineart-tile.png';

  /// Logos (horizontal repeats) across the screen's shorter side — the
  /// spacing of the original artwork (1358 px wide / 225.73 px repeat).
  static const double logosAcrossShortSide = 1358 / 225.73;

  /// Tile pixel size and the slight x/y difference in how the tile was
  /// sampled from the original (225.73 × 252.333 px repeat → 452 × 505 px),
  /// so the vertical spacing stays exact.
  static const double _tileW = 452;
  static const double _aspectFix = (252.333 / 505) / (225.73 / 452);

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _LogoTilePainter(this, onChanged);

  @override
  bool operator ==(Object other) =>
      other is LogoTileDecoration &&
      other.color == color &&
      other.lineOpacity == lineOpacity &&
      other.compactLogosAcross == compactLogosAcross;

  @override
  int get hashCode => Object.hash(color, lineOpacity, compactLogosAcross);

  // ── Shared, app-lifetime image cache ────────────────────────────────────
  static ui.Image? _image;
  static ImageStream? _stream;
  static final Set<VoidCallback> _waiting = {};

  static void _ensureLoaded(ImageConfiguration configuration) {
    if (_image != null || _stream != null) return;
    _stream = const AssetImage(asset).resolve(configuration);
    _stream!.addListener(ImageStreamListener(
      (info, _) {
        _image = info.image;
        final callbacks = List<VoidCallback>.of(_waiting);
        _waiting.clear();
        // Repaint any decorations that painted the plain colour meanwhile.
        SchedulerBinding.instance.addPostFrameCallback((_) {
          for (final cb in callbacks) {
            cb();
          }
        });
      },
      onError: (_, _) => _stream = null, // allow a retry on next paint
    ));
  }
}

class _LogoTilePainter extends BoxPainter {
  _LogoTilePainter(this._decoration, super.onChanged);

  final LogoTileDecoration _decoration;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null || size.isEmpty) return;
    final rect = offset & size;

    canvas.drawRect(rect, Paint()..color = _decoration.color);

    final image = LogoTileDecoration._image;
    if (image == null) {
      if (onChanged != null) LogoTileDecoration._waiting.add(onChanged!);
      LogoTileDecoration._ensureLoaded(configuration);
      return;
    }

    // Logo size comes from the screen, so it doesn't change on rotation.
    final view = ui.PlatformDispatcher.instance.implicitView;
    final shortSide = view != null
        ? (view.physicalSize / view.devicePixelRatio).shortestSide
        : size.shortestSide;
    final compact = _decoration.compactLogosAcross;
    final logosAcross =
        compact != null && shortSide < LogoTileDecoration.compactBreakpoint
            ? compact
            : LogoTileDecoration.logosAcrossShortSide;
    final sx = shortSide / logosAcross / LogoTileDecoration._tileW;
    final sy = sx * LogoTileDecoration._aspectFix;

    // Column-major 4×4: scale the tile, anchor it at the box's top-left.
    final matrix = Float64List.fromList(<double>[
      sx, 0, 0, 0, //
      0, sy, 0, 0, //
      0, 0, 1, 0, //
      rect.left, rect.top, 0, 1,
    ]);

    canvas.drawRect(
      rect,
      Paint()
        // The paint's alpha scales the shader's output (line opacity).
        ..color = Color.fromRGBO(
          255,
          255,
          255,
          (_decoration.lineOpacity / LogoTileDecoration.tileLineOpacity)
              .clamp(0.0, 1.0),
        )
        ..filterQuality = FilterQuality.medium
        ..shader = ImageShader(
          image,
          TileMode.repeated,
          TileMode.repeated,
          matrix,
          filterQuality: FilterQuality.medium,
        ),
    );
  }

  @override
  void dispose() {
    if (onChanged != null) LogoTileDecoration._waiting.remove(onChanged);
    super.dispose();
  }
}
