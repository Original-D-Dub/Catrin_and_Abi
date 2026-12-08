import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../features/home/models/trail_node.dart';
import '../../../features/home/providers/trail_provider.dart';
import '../../../features/home/widgets/trail_navigation.dart';
import '../../../shared/services/audio_service.dart';
import '../../../shared/services/game_instructions_service.dart';
import '../../../shared/widgets/game_app_bar.dart';
import '../../../shared/widgets/level_transition_overlay.dart';
import '../../../shared/widgets/logo_tile_background.dart';
import '../../bsl_maths/widgets/champion_mode_explainer.dart';
import '../../bsl_maths/widgets/champion_mode_unlocked_banner.dart';
import '../models/game_level.dart';
import '../providers/card_game_provider.dart';
import '../widgets/card_game_view.dart';
import '../widgets/card_level_select.dart';
import '../widgets/card_success_overlay.dart';
import '../widgets/champion_borders_demo.dart';
import '../widgets/character_select_screen.dart';

/// Main screen for the card matching game.
///
/// Displays:
/// - Level selection screen (Choose a Level)
/// - Level title in app bar during gameplay
/// - Instructions
/// - Card grid
/// - Match counter
/// - Success overlay when game is won
///
/// [locale] controls UI text ('en' or 'cy'); the sign system (BSL/IAC) is
/// read from [CardGameProvider.signSystem], set when the route is created
/// from the player's current sign-system preference.
class CardGameScreen extends StatefulWidget {
  final String locale;

  /// Set when launched from the "Learn BSL trail" — the id of the trail
  /// node this session represents. Null for normal play from the game's
  /// own home tile.
  final String? trailNodeId;

  const CardGameScreen({super.key, this.locale = 'en', this.trailNodeId});

  @override
  State<CardGameScreen> createState() => _CardGameScreenState();
}

class _CardGameScreenState extends State<CardGameScreen>
    with LevelTransitionMixin<CardGameScreen> {
  final _instructionsService = GameInstructionsService();

  /// Whether the "tap the first/second card" bubble should show — false
  /// until [GameInstructionsService.hasSeenInstructions] resolves, so it
  /// never flashes on for a returning player.
  bool _showTapInstructions = false;

  static const _tapInstructionsGameId = 'card_matching_tap_instructions';

  @override
  void initState() {
    super.initState();
    _instructionsService.hasSeenInstructions(_tapInstructionsGameId).then((
      seen,
    ) {
      if (mounted && !seen) setState(() => _showTapInstructions = true);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<CardGameProvider>();
      // A trail launch already starts at its target level (see
      // CardGameProvider's initialLevelNumber) — forcing level-select here
      // would undo that.
      if (widget.trailNodeId == null) {
        provider.showLevelSelection();
      } else {
        context.read<TrailProvider>().enterTrail(widget.trailNodeId!);
        provider.onLevelComplete = (score) {
          final node = bslTrail.firstWhere((n) => n.id == widget.trailNodeId);
          if (node.minScore == null || score >= node.minScore!) {
            context.read<TrailProvider>().completeNode(widget.trailNodeId!);
          }
        };
      }
      provider.onAnswerResult = (isMatch) {
        if (isMatch) {
          // The final match plays nothing here: the success overlay opens
          // with the game-complete sound instead.
          if (provider.matchCount >= provider.totalPairs) return;
          AudioService.playCorrect('card_matching');
        } else {
          AudioService.playWrong('card_matching');
        }
      };
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Tablets (shortest side ≥ 600) get their own two-player level set.
    context.read<CardGameProvider>().isTabletDevice =
        MediaQuery.sizeOf(context).shortestSide >= 600;
  }

  /// Marks the tap instructions seen for good — via the bubble's "got it"
  /// link or by completing a first pair-matching attempt — and hides it.
  void _dismissTapInstructions() {
    _instructionsService.markInstructionsSeen(_tapInstructionsGameId);
    if (mounted) setState(() => _showTapInstructions = false);
  }

  /// Leaves the level: on to the next trail node when playing the Learn
  /// BSL trail, otherwise back to level selection.
  void _leaveLevel(CardGameProvider provider) {
    final trail = context.read<TrailProvider>();
    if (trail.activeNodeId != null) {
      advanceTrail(context, trail);
    } else {
      provider.showLevelSelection();
    }
  }

  void _startLevel(CardGameProvider provider, GameLevel level) {
    startLevelWithTransition(
      gameId: provider.levelNameAudioId,
      levelNumber: level.levelNumber,
      locale: widget.locale,
      signSystem: provider.signSystem,
      startLevel: () => provider.startLevel(level),
    );
  }

  /// Whether "Next Level" has anywhere to go — either the next trail node
  /// (when launched from the trail) or the next level in this game.
  bool _canAdvance(BuildContext context, CardGameProvider provider) {
    if (context.watch<TrailProvider>().activeNodeId != null) return true;
    return provider.level.levelNumber < provider.levels.length;
  }

  /// "Next Level" — advances the trail when this session came from it,
  /// otherwise the next level in this game.
  void _onNextLevel(CardGameProvider provider) {
    final trail = context.read<TrailProvider>();
    if (trail.activeNodeId != null) {
      advanceTrail(context, trail);
    } else {
      provider.startLevel(provider.levels[provider.level.levelNumber]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizer = AppLocalizations(locale: widget.locale);

    return Consumer<CardGameProvider>(
      builder: (context, provider, child) {
        final picking = provider.pickingPlayer;
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: provider.showLevelSelect && picking == null
              ? GameAppBar(
                  title: localizer('card_matching.title'),
                  onBack: () => Navigator.pop(context),
                )
              : null,
          body: Container(
            decoration: const LogoTileDecoration(),
            child: Stack(
              children: [
                SafeArea(
                  child: provider.showLevelSelect && picking != null
                      // Character select for whichever player is choosing;
                      // once player 2 has picked, the provider returns to
                      // the level select.
                      ? CharacterSelectScreen(
                          key: ValueKey('character_select_$picking'),
                          player: picking,
                          takenCharacter: picking == 2
                              ? provider.player1Character
                              : null,
                          localizer: localizer,
                          onBack: provider.backFromCharacterSelect,
                          onPick: provider.pickCharacter,
                        )
                      : provider.showLevelSelect
                      ? CardLevelSelect(
                          provider: provider,
                          localizer: localizer,
                          onStartLevel: (level) => _startLevel(provider, level),
                        )
                      : CardGameView(
                          provider: provider,
                          localizer: localizer,
                          onBack: () => _leaveLevel(provider),
                          showTapInstructions: _showTapInstructions,
                          onDismissTapInstructions: _dismissTapInstructions,
                        ),
                ),
                if (!provider.showLevelSelect && provider.hasWon)
                  Positioned.fill(
                    child: CardSuccessOverlay(
                      provider: provider,
                      localizer: localizer,
                      onNextLevel: _canAdvance(context, provider)
                          ? () => _onNextLevel(provider)
                          : null,
                      onChangeLevel: () => _leaveLevel(provider),
                    ),
                  ),
                // Shown once per player after Champion Mode unlocks: over
                // the success overlay when this game completed the set, or
                // over the level select when the unlock was found on
                // opening the game (e.g. levels finished before the banner
                // existed). Never mid-game or during character select.
                if (provider.justUnlockedChampionMode &&
                    (provider.showLevelSelect
                        ? picking == null
                        : provider.hasWon))
                  Positioned.fill(
                    child: ChampionModeUnlockedBanner(
                      locale: widget.locale,
                      textKey: 'card_matching.champion_mode.unlocked_banner',
                      onContinue: () {
                        provider.dismissChampionModeUnlockedBanner();
                        provider.showLevelSelection();
                        showChampionModeExplainer(
                          context,
                          locale: widget.locale,
                          bodyKey: 'card_matching.champion_mode.explainer',
                          demo: ChampionBordersDemo(
                            signSystem: provider.signSystem,
                          ),
                        );
                      },
                    ),
                  ),
                Positioned.fill(
                  child: LevelTransitionOverlay(
                    opacity: levelTransitionOpacity,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
