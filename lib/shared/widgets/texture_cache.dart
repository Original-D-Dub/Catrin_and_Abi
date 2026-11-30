import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// App-lifetime cache of decoded texture images (the felt, paper, sky,
/// grass and logo tiles), keyed by asset path.
///
/// Each texture is decoded once for the whole app and then shared by every
/// widget or decoration that paints it — so a level-select screen full of
/// felt buttons decodes the felt tile once, not once per button. The
/// textures are small repeating tiles, so they are simply kept for the
/// app's lifetime rather than released when the last user goes away.
abstract final class TextureCache {
  static final Map<String, ui.Image> _images = {};
  static final Map<String, ImageStream> _loading = {};
  static final Map<String, Set<VoidCallback>> _waiting = {};

  /// The decoded image for [asset], or null if it hasn't loaded yet.
  static ui.Image? get(String asset) => _images[asset];

  /// Starts loading [asset] if it isn't already loaded or loading, and
  /// calls [onLoaded] once it is (after the current frame, so it is safe to
  /// call from paint). Does nothing if [asset] is already loaded.
  static void load(
    String asset,
    ImageConfiguration configuration, [
    VoidCallback? onLoaded,
  ]) {
    if (_images.containsKey(asset)) return;
    if (onLoaded != null) (_waiting[asset] ??= {}).add(onLoaded);
    if (_loading.containsKey(asset)) return;

    final stream = AssetImage(asset).resolve(configuration);
    _loading[asset] = stream;
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        // This listener owns [info]; keeping its image (never disposing
        // it) is what keeps the texture alive in the cache.
        _images[asset] = info.image;
        stream.removeListener(listener);
        _loading.remove(asset);
        final callbacks = _waiting.remove(asset) ?? const <VoidCallback>{};
        WidgetsBinding.instance.addPostFrameCallback((_) {
          for (final cb in callbacks) {
            cb();
          }
        });
        WidgetsBinding.instance.scheduleFrame();
      },
      onError: (error, _) {
        debugPrint('Texture failed to load ($asset): $error');
        stream.removeListener(listener);
        _loading.remove(asset); // allow a retry on the next request
      },
    );
    stream.addListener(listener);
  }

  /// Stops [onLoaded] from being called (e.g. when its widget is disposed
  /// before the texture finishes loading).
  static void cancel(String asset, VoidCallback onLoaded) {
    _waiting[asset]?.remove(onLoaded);
  }
}

/// Builds with [asset]'s decoded texture from [TextureCache] — null until
/// it has loaded (first use only), then the shared image.
class TextureBuilder extends StatefulWidget {
  const TextureBuilder({super.key, required this.asset, required this.builder});

  final String asset;
  final Widget Function(BuildContext context, ui.Image? image) builder;

  @override
  State<TextureBuilder> createState() => _TextureBuilderState();
}

class _TextureBuilderState extends State<TextureBuilder> {
  void _onLoaded() {
    if (mounted) setState(() {});
  }

  void _request() {
    if (TextureCache.get(widget.asset) == null) {
      TextureCache.load(
        widget.asset,
        createLocalImageConfiguration(context),
        _onLoaded,
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _request();
  }

  @override
  void didUpdateWidget(TextureBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset != widget.asset) {
      TextureCache.cancel(oldWidget.asset, _onLoaded);
      _request();
    }
  }

  @override
  void dispose() {
    TextureCache.cancel(widget.asset, _onLoaded);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, TextureCache.get(widget.asset));
}
