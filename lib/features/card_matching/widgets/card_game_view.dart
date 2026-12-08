import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/button.dart';
import '../../../shared/widgets/game_header_bar.dart';
import '../../../shared/widgets/instruction_bubble.dart';
import '../models/card_model.dart';
import '../providers/card_game_provider.dart';
import 'card_grid.dart';
import 'card_images.dart';
import 'champion_hint_overlay.dart';
import 'two_player_scores.dart';

/// The chosen character's name for [player] (1 or 2), falling back to
/// "Player N" if none was picked.
String cardPlayerName(
  CardGameProvider provider,
  int player,
  AppLocalizations localizer,
) {
  final character = player == 1
      ? provider.player1Character
      : provider.player2Character;
  return character?.name ?? localizer('card_matching.player$player');
}

/// The level being played: header (moves and pairs, or both players'
/// scores), the Champion Mode hint button, the card grid, and — on a
/// first play — the "tap the first/second card" bubble.
///
/// Owns the Champion Mode hint overlay, so opening and closing it rebuilds
/// only this view, not the screen or its success overlay. Precaches the
/// card back and the deal's sign images at the size the cards draw them
/// (see [cardImageCacheWidth]), so no face appears a frame late the first
/// time it's turned over, and none is decoded at its full 543px.
class CardGameView extends StatefulWidget {
  const CardGameView({
    super.key,
    required this.provider,
    required this.localizer,
    required this.onBack,
    required this.showTapInstructions,
    required this.onDismissTapInstructions,
  });

  final CardGameProvider provider;
  final AppLocalizations localizer;
  final VoidCallback onBack;

  /// Whether the player still needs the tap instructions.
  final bool showTapInstructions;
  final VoidCallback onDismissTapInstructions;

  @override
  State<CardGameView> createState() => _CardGameViewState();
}

class _CardGameViewState extends State<CardGameView> {
  final _tapInstructionBubbleKey = GlobalKey<InstructionBubbleState>();

  /// Whether the Champion Mode hint overlay is open.
  bool _showHint = false;

  /// Images (as "name@width") already handed to [precacheImage].
  final Set<String> _precached = {};

  CardGameProvider get _provider => widget.provider;

  @override
  void initState() {
    super.initState();
    _provider.onSecondCardFlipped = _dismissBubble;
  }

  @override
  void dispose() {
    if (_provider.onSecondCardFlipped == _dismissBubble) {
      _provider.onSecondCardFlipped = null;
    }
    super.dispose();
  }

  void _dismissBubble() => _tapInstructionBubbleKey.currentState?.dismiss();

  /// Decodes the card back and this deal's sign images at [cacheWidth],
  /// the width the grid has just laid the cards out for. Reported during
  /// layout, so the work waits until the frame is done; anything already
  /// precached at that width (e.g. after Play Again) is skipped.
  void _precacheImages(int cacheWidth) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final images = <String, ImageProvider>{
        'back@$cacheWidth': cardBackImage(cacheWidth),
        for (final card in _provider.cards)
          if (card.type == CardType.bslSign)
            '${card.value}@$cacheWidth': cardSignImage(card.value, cacheWidth),
      };
      images.forEach((name, image) {
        if (_precached.add(name)) precacheImage(image, context);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = _provider;
    final localizer = widget.localizer;
    final mediaQuery = MediaQuery.of(context);
    final isTabletLandscape =
        mediaQuery.size.width >= 768 &&
        mediaQuery.orientation == Orientation.landscape;

    CardGrid grid({double? availableHeight}) => CardGrid(
      cards: provider.cards,
      levelNumber: provider.level.levelNumber,
      onCardTap: (cardId) => provider.selectCard(cardId: cardId),
      signSystem: provider.signSystem,
      locale: localizer.locale,
      championMode: provider.championMode,
      availableHeight: availableHeight,
      onImageCacheWidth: _precacheImages,
    );

    return Stack(
      children: [
        Column(
          children: [
            const SizedBox(height: 8),
            GameHeaderBar(
              onBack: widget.onBack,
              scoreLabel: localizer('card_matching.moves_label'),
              scoreValue: '${provider.moveCount}',
              scoreLabelFontSize: 12,
              scoreValueFontSize: 32,
              // Two-player shows both players' scores in place of moves.
              showScore: !provider.isTwoPlayer,
              levelNumber: provider.level.levelNumber,
              centerContent: provider.isTwoPlayer
                  ? TwoPlayerScores(
                      player1Score: provider.player1Score,
                      player2Score: provider.player2Score,
                      player1Name: cardPlayerName(provider, 1, localizer),
                      player2Name: cardPlayerName(provider, 2, localizer),
                      currentPlayer: provider.currentPlayer,
                    )
                  : _LevelProgress(provider: provider, localizer: localizer),
            ),
            const SizedBox(height: 8),

            // Champion Mode hint: reveals the pair of the card just turned
            // over. Enabled only while one card is waiting for its partner
            // and the player has hints left (see CardGameProvider.maxHints).
            if (provider.championMode)
              Padding(
                padding: const EdgeInsets.only(
                  bottom: 8,
                  right: AppSizes.paddingMedium,
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TertiaryButton(
                    label: localizer(
                      'card_matching.hint',
                    ).replaceAll('{n}', '${provider.hintsRemaining}'),
                    icon: Icons.lightbulb,
                    fontSize: AppSizes.fontSizeBody,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.paddingMedium,
                      vertical: AppSizes.spacingXSmall,
                    ),
                    onPressed: provider.canShowHint
                        ? () {
                            if (provider.useHint()) {
                              setState(() => _showHint = true);
                            }
                          }
                        : null,
                  ),
                ),
              ),

            Expanded(
              child: isTabletLandscape
                  ? Padding(
                      padding: const EdgeInsets.all(AppSizes.paddingMedium),
                      child: grid(),
                    )
                  : LayoutBuilder(
                      // Captured here, before SingleChildScrollView gives its
                      // child unbounded height along the scroll axis.
                      builder: (context, playAreaConstraints) =>
                          SingleChildScrollView(
                            padding: const EdgeInsets.all(
                              AppSizes.paddingMedium,
                            ),
                            child: grid(
                              availableHeight:
                                  playAreaConstraints.maxHeight -
                                  AppSizes.paddingMedium * 2,
                            ),
                          ),
                    ),
            ),
          ],
        ),

        if (widget.showTapInstructions)
          Positioned.fill(
            child: Align(
              alignment: Alignment.topCenter,
              // 8px leading gap + GameHeaderBar's fixed 88px height + a
              // small breathing gap, so the bubble sits just below the
              // header bar instead of overlapping it.
              child: Padding(
                padding: const EdgeInsets.only(
                  top: 8 + 88 + AppSizes.spacingSmall,
                ),
                child: InstructionBubble(
                  key: _tapInstructionBubbleKey,
                  audioGameId: 'card_matching',
                  autoHideAfter: const Duration(milliseconds: 3000),
                  messageKey: provider.firstSelection != null
                      ? 'tap_second'
                      : 'tap_first',
                  text: provider.firstSelection != null
                      ? localizer('card_matching.tap_second')
                      : localizer('card_matching.tap_first'),
                  locale: localizer.locale,
                  dismissLabel: localizer('card_matching.got_it'),
                  onDismiss: widget.onDismissTapInstructions,
                ),
              ),
            ),
          ),

        // Keyed on isAwaitingSecondCard, not canShowHint — spending the
        // last hint must not close the overlay it just opened.
        if (_showHint &&
            provider.isAwaitingSecondCard &&
            provider.hintPair != null)
          Positioned.fill(
            child: ChampionHintOverlay(
              card: provider.firstSelection!,
              pair: provider.hintPair!,
              signSystem: provider.signSystem,
              title: localizer('card_matching.hint_title'),
              dismissLabel: localizer('card_matching.got_it'),
              onDismiss: () => setState(() => _showHint = false),
            ),
          ),
      ],
    );
  }
}

/// The header's middle in one-player games: the level name over the pairs
/// found so far.
class _LevelProgress extends StatelessWidget {
  const _LevelProgress({required this.provider, required this.localizer});

  final CardGameProvider provider;
  final AppLocalizations localizer;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            localizer(provider.level.name),
            style: const TextStyle(
              fontFamily: 'Quicksand',
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            '${provider.matchCount}/${provider.totalPairs} '
            '${localizer('card_matching.pairs_label')}',
            style: const TextStyle(
              fontFamily: 'Quicksand',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white70,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
