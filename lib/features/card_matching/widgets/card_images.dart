import 'package:flutter/widgets.dart';

import '../../../core/constants/asset_paths.dart';

/// The face-down card artwork (419 × 524).
const String cardBackAsset = 'assets/games/card_matching/Card-back-9.jpg';

/// Width, in physical pixels, to decode card images at for a card
/// [cardWidth] logical pixels wide on a screen of [devicePixelRatio] —
/// rounded up to a 64px step, so small layout changes (a rotation, the
/// hint button appearing) reuse the same decoded image rather than decode
/// it again. Never above the files' own widths in effect: [ResizeImage]
/// doesn't upscale.
int cardImageCacheWidth(double cardWidth, double devicePixelRatio) {
  const step = 64;
  final px = (cardWidth * devicePixelRatio).ceil();
  return ((px + step - 1) ~/ step) * step;
}

/// The card back decoded at [cacheWidth] — the exact provider the cards
/// draw with, so precaching it warms the same cache entry.
ImageProvider cardBackImage(int cacheWidth) =>
    ResizeImage(const AssetImage(cardBackAsset), width: cacheWidth);

/// [letter]'s sign image decoded at [cacheWidth] — matches what
/// `SignLetterImage(letter: letter, cacheWidth: cacheWidth)` draws with
/// (Image.asset's cacheWidth wraps the same AssetImage in a ResizeImage).
ImageProvider cardSignImage(String letter, int cacheWidth) => ResizeImage(
  AssetImage(AssetPaths.signLetterPng(letter)),
  width: cacheWidth,
);
