import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../shared/services/audio_service.dart';
import '../providers/bubble_pop_provider.dart';
import 'bubble_widget.dart';
import 'champion_feedback.dart';
import '../../../shared/widgets/yarn_frame.dart';

/// The white, yarn-edged play area the bubbles float in.
///
/// The frame (border, background, rounded clip) is static. Only the
/// [_BubbleLayer] inside it rebuilds each game-loop frame, and it sits in
/// its own [RepaintBoundary], so ~60 updates a second repaint just the
/// bubbles — not the header, sign or anything else on screen.
class BubblePlayArea extends StatelessWidget {
  const BubblePlayArea({
    super.key,
    required this.scale,
    required this.localizer,
  });

  /// Sign/bubble scale for the screen width (1×, 1.5× or 2×).
  final double scale;
  final AppLocalizations localizer;

  @override
  Widget build(BuildContext context) {
    return YarnFrame(
      color: Colors.white,
      clipChild: true,
      child: RepaintBoundary(
        child: _BubbleLayer(scale: scale, localizer: localizer),
      ),
    );
  }
}

/// The moving bubbles and Champion Mode "x2" labels. Rebuilds on every
/// game-loop frame ([BubblePopProvider.frame]) and on provider changes
/// (taps, a new level's bubbles), and nothing else does.
class _BubbleLayer extends StatelessWidget {
  const _BubbleLayer({required this.scale, required this.localizer});

  final double scale;
  final AppLocalizations localizer;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<BubblePopProvider>();
    final bubbleSize = BubbleSizes.defaultSize * scale;

    return LayoutBuilder(
      builder: (context, constraints) => ListenableBuilder(
        listenable: Listenable.merge([provider, provider.frame]),
        builder: (context, _) {
          final width = constraints.maxWidth;
          final travelHeight = constraints.maxHeight - 100;
          return Stack(
            children: [
              // Floating bubbles
              for (final bubble in provider.bubbles)
                Positioned(
                  // Keyed by bubble id so each BubbleWidget (and its
                  // in-progress tap / pop animation) stays attached to the
                  // same bubble when others are removed from the list.
                  // Without a key, elements are matched by index and a tap
                  // could land on a different bubble.
                  key: ValueKey(bubble.id),
                  left: bubble.x * width - bubbleSize / 2,
                  top: bubble.y * travelHeight - bubbleSize / 2,
                  child: BubbleWidget(
                    letter: bubble.letter,
                    color: bubble.color,
                    size: bubbleSize,
                    isPopping: bubble.id == provider.lastPoppedBubbleId,
                    onTap: () => _onBubbleTapped(provider, bubble.id),
                  ),
                ),

              // Champion Mode "x2 multiplier" labels, following the path of
              // the bubble they replaced. Not tappable.
              for (final label in provider.multiplierLabels)
                Positioned(
                  key: ValueKey(label.id),
                  left: 0,
                  right: 0,
                  top: label.y * travelHeight,
                  child: IgnorePointer(
                    child: FractionalTranslation(
                      translation: const Offset(0, -0.5),
                      // Align (rather than an absolute left) keeps the wide
                      // text inside the play area when the bubble was near
                      // an edge.
                      child: Align(
                        alignment: Alignment(label.x * 2 - 1, 0),
                        child: Opacity(
                          opacity: label.opacity,
                          child: MultiplierLabelText(
                            multiplier: label.multiplier,
                            localizer: localizer,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  static void _onBubbleTapped(BubblePopProvider provider, String bubbleId) {
    if (!provider.isPlaying) return;
    if (provider.tapBubble(bubbleId)) {
      AudioService.playCorrect('bubble_pop');
    } else {
      AudioService.playWrong('bubble_pop');
    }
  }
}
