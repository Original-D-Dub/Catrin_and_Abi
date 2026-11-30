import 'dart:typed_data';

import 'package:flutter/painting.dart';

import 'texture_cache.dart';

/// Blue felt sky: a seamless 512×512 felt tile repeated across the box,
/// one tile pixel per device pixel (like [FeltGrassTexture]) so the fibres
/// stay sharp and the same size on every screen, however big the box is.
///
/// ```dart
/// Container(decoration: const FeltSkyDecoration(), child: ...)
/// ```
///
/// The tiling is anchored to the box's top-left. While the tile loads the
/// box shows the sky's average colour.
class FeltSkyDecoration extends Decoration {
  const FeltSkyDecoration();

  static const String asset =
      'assets/games/bubble_shooter/background/sky_felt_tile.jpg';

  /// Average colour of the tile, shown until it has loaded.
  static const Color _fallback = Color(0xFF92DEF7);

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _FeltSkyPainter(onChanged);

  @override
  bool operator ==(Object other) => other is FeltSkyDecoration;

  @override
  int get hashCode => (FeltSkyDecoration).hashCode;
}

class _FeltSkyPainter extends BoxPainter {
  _FeltSkyPainter(super.onChanged);

  static final Paint _fill = Paint()..color = FeltSkyDecoration._fallback;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null || size.isEmpty) return;
    final rect = offset & size;

    final image = TextureCache.get(FeltSkyDecoration.asset);
    if (image == null) {
      canvas.drawRect(rect, _fill);
      TextureCache.load(FeltSkyDecoration.asset, configuration, onChanged);
      return;
    }

    // One tile pixel per device pixel; anchored at the box's top-left.
    final scale = 1 / (configuration.devicePixelRatio ?? 1);
    final matrix = Float64List.fromList(<double>[
      scale, 0, 0, 0, //
      0, scale, 0, 0, //
      0, 0, 1, 0, //
      rect.left, rect.top, 0, 1,
    ]);
    canvas.drawRect(
      rect,
      Paint()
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
    if (onChanged != null) TextureCache.cancel(FeltSkyDecoration.asset, onChanged!);
    super.dispose();
  }
}
