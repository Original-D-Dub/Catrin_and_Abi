import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/game_filters.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../features/home/models/trail_node.dart';
import '../../../features/home/providers/trail_provider.dart';
import '../../../features/home/widgets/trail_navigation.dart';
import '../../../shared/services/audio_service.dart';
import '../../../shared/services/auth_provider.dart';
import '../../../shared/services/game_instructions_service.dart';
import '../../../shared/widgets/game_app_bar.dart';
import '../../../shared/widgets/level_transition_overlay.dart';
import '../../../shared/widgets/logo_tile_background.dart';
import '../../../shared/widgets/rotate_device_overlay.dart';
import '../models/letter_bingo_level.dart';
import '../providers/letter_bingo_provider.dart';
import '../widgets/bingo_celebration.dart';
import '../widgets/bingo_game_view.dart';
import '../widgets/bingo_level_select.dart';
import '../widgets/bingo_multiplayer_frame.dart';
import '../widgets/bingo_player_card_view.dart';
import '../widgets/caller_view.dart';
import 'animal_collection_screen.dart';

/// Main screen for the Letter Bingo game.
///
/// Switches between two views based on the provider's phase:
/// - **Level select**: 1 Player / Multiplayer tabs (as in Card Match).
///   1 Player shows the grid of level buttons; Multiplayer shows two tiles,
///   Caller and Player.
/// - **Caller** (multiplayer): [CallerView] — the called letter's sign and
///   a scrolling list of letters already called.
/// - **Player** (multiplayer): a 3×6 bingo card of printed letters (two
///   blanks per row, Level 8's layout) to tap-mark; a full row is BINGO.
/// - **Gameplay**: Tile grid + called letter display at bottom,
///   with BINGO overlay on win.
///
/// The [LetterBingoProvider] is accessed from the widget tree
/// (provided by the route in routes.dart).
///
/// [locale] controls UI text ('en' or 'cy'); the sign system (BSL/IAC) is
/// read from [LetterBingoProvider.signSystem], set when the route is
/// created from the player's current sign-system preference.
class LetterBingoScreen extends StatefulWidget {
  final String locale;

  /// Set when launched from the "Learn BSL trail" — the id of the trail
  /// node this session represents. Null for normal play from the game's
  /// own home tile.
  final String? trailNodeId;

  const LetterBingoScreen({super.key, this.locale = 'en', this.trailNodeId});

  @override
  State<LetterBingoScreen> createState() => _LetterBingoScreenState();
}

class _LetterBingoScreenState extends State<LetterBingoScreen>
    with LevelTransitionMixin<LetterBingoScreen> {
  LetterBingoPhase? _lastPhase;
  Future<void>? _introFuture;
  final _instructionsService = GameInstructionsService();

  /// Whether the "tap the first/second tile" bubble should show — false
  /// until [GameInstructionsService.hasSeenInstructions] resolves, so it
  /// never flashes on for a returning player.
  bool _showTapInstructions = false;

  static const _tapInstructionsGameId = 'letter_bingo_tap_instructions';

  /// Resolve when the tap_first/tap_second instruction bubble's spoken clip
  /// finishes, so the called letter can hold the first/second letter's
  /// sound until the relevant instruction has finished playing. Replaced
  /// with fresh completers on every level (re)start — see the phase
  /// transition in [build].
  Completer<void> _tapFirstAudioCompleter = Completer<void>();
  Completer<void> _tapSecondAudioCompleter = Completer<void>();

  @override
  void initState() {
    super.initState();
    _instructionsService.hasSeenInstructions(_tapInstructionsGameId).then((
      seen,
    ) {
      if (mounted && !seen) setState(() => _showTapInstructions = true);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<LetterBingoProvider>();
      provider.onCorrect = () => AudioService.playCorrect('letter_bingo');
      if (widget.trailNodeId != null) {
        context.read<TrailProvider>().enterTrail(widget.trailNodeId!);
        provider.onLevelComplete = (score) {
          final node = bslTrail.firstWhere((n) => n.id == widget.trailNodeId);
          if (node.minScore == null || score >= node.minScore!) {
            context.read<TrailProvider>().completeNode(widget.trailNodeId!);
          }
        };
      }
    });
  }

  /// Marks the tap instructions seen for good — via the bubble's "got it"
  /// link or by finishing a level without tapping it — and hides it.
  void _dismissTapInstructions() {
    if (!_showTapInstructions) return;
    _instructionsService.markInstructionsSeen(_tapInstructionsGameId);
    if (mounted) setState(() => _showTapInstructions = false);
  }

  /// Releases the matching gate future once the tap_first/tap_second
  /// bubble's clip finishes, so the called letter can speak the letter it
  /// was holding for.
  void _handleTapInstructionAudioComplete(String messageKey) {
    final completer = switch (messageKey) {
      'tap_first' => _tapFirstAudioCompleter,
      'tap_second' => _tapSecondAudioCompleter,
      _ => null,
    };
    if (completer != null && !completer.isCompleted) completer.complete();
  }

  @override
  Widget build(BuildContext context) {
    final localizer = AppLocalizations(locale: widget.locale);

    return Consumer<LetterBingoProvider>(
      builder: (context, provider, _) {
        // Detect transition to playing phase and play intro
        if (provider.phase == LetterBingoPhase.playing &&
            _lastPhase != LetterBingoPhase.playing) {
          final introGameId = provider.signSystem == SignSystem.iac
              ? 'letter_bingo.iac'
              : 'letter_bingo.bsl';
          _introFuture = AudioService.playIntroAndWait(introGameId);
          // Fresh completers each (re)start — the previous ones may already
          // be completed from the last playthrough.
          _tapFirstAudioCompleter = Completer<void>();
          _tapSecondAudioCompleter = Completer<void>();
        }
        // Finishing a level counts as "first play" done, even if the player
        // never tapped "got it" — otherwise the instructions would show
        // again on every later level, not just the one they were shown on.
        // Deferred to after this frame since dismissing calls setState, and
        // other parts of this same tree (the tap instruction bubble) are
        // still mid-build here.
        if (provider.phase == LetterBingoPhase.bingo &&
            _lastPhase == LetterBingoPhase.playing &&
            _showTapInstructions) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _dismissTapInstructions();
          });
        }
        _lastPhase = provider.phase;

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: provider.phase == LetterBingoPhase.levelSelect
              ? GameAppBar(
                  title: localizer('letter_bingo.title'),
                  onBack: () => Navigator.of(context).pop(),
                )
              : null,
          body: Container(
            decoration: const LogoTileDecoration(),
            // The game is best played landscape — in portrait a
            // RotateDeviceOverlay replaces it (level select works either
            // way), matching BSL Number Builder.
            child: OrientationBuilder(
              builder: (context, orientation) {
                if (provider.phase != LetterBingoPhase.levelSelect &&
                    orientation == Orientation.portrait) {
                  return RotateDeviceOverlay(
                    locale: widget.locale,
                    onBack: () => _leaveGame(context, provider),
                  );
                }
                return _buildContent(context, provider, localizer);
              },
            ),
          ),
        );
      },
    );
  }

  /// Leaves gameplay: advances the trail when this session came from it,
  /// otherwise returns to the level select.
  void _leaveGame(BuildContext context, LetterBingoProvider provider) {
    if (_isMultiplayerPhase(provider.phase)) {
      provider.showLevelSelection();
      return;
    }
    final trail = context.read<TrailProvider>();
    if (trail.activeNodeId != null) {
      advanceTrail(context, trail);
    } else {
      provider.showLevelSelection();
    }
  }

  static bool _isMultiplayerPhase(LetterBingoPhase phase) =>
      phase == LetterBingoPhase.caller ||
      phase == LetterBingoPhase.player ||
      phase == LetterBingoPhase.playerBingo;

  /// The body, BINGO celebration and level-transition fade, stacked.
  Widget _buildContent(
    BuildContext context,
    LetterBingoProvider provider,
    AppLocalizations localizer,
  ) {
    final auth = context.read<AuthProvider>();
    return Stack(
      children: [
        SafeArea(child: _buildBody(context, provider, localizer)),
        if (provider.phase == LetterBingoPhase.bingo)
          Positioned.fill(
            child: BingoCelebration(
              locale: widget.locale,
              signSystem: provider.signSystem,
              animal: auth.isAnonymous ? null : provider.rewardAnimal,
              playerId: auth.userId,
              levelNumber: provider.currentLevel?.number ?? 1,
              onPlayAgain: () => _playAgain(provider),
              onSeeCollection: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AnimalCollectionScreen(
                    onPlayAgain: () => _playAgain(provider),
                    locale: widget.locale,
                    signSystem: provider.signSystem,
                  ),
                ),
              ),
              onNextLevel: _nextLevelCallback(context, provider),
              onChangeLevel: () => _leaveGame(context, provider),
            ),
          ),
        // Multiplayer player card BINGO — no reward animal or next level;
        // Play Again deals a fresh card.
        if (provider.phase == LetterBingoPhase.playerBingo)
          Positioned.fill(
            child: BingoCelebration(
              locale: widget.locale,
              signSystem: provider.signSystem,
              levelNumber: provider.currentLevel?.number ?? 1,
              onPlayAgain: provider.startPlayerCard,
              onCheck: provider.checkPlayerCard,
              onSeeCollection: () {},
              onChangeLevel: provider.showLevelSelection,
            ),
          ),

        Positioned.fill(
          child: LevelTransitionOverlay(opacity: levelTransitionOpacity),
        ),
      ],
    );
  }

  /// Restarts the current level (shared by the celebration's "Play Again"
  /// and the collection screen's "Play Again").
  void _playAgain(LetterBingoProvider provider) {
    provider.startLevel(levelNumber: provider.currentLevel?.number ?? 1);
  }

  /// "Next Level" for [BingoCelebration] — advances the trail when this
  /// session came from it, otherwise behaves exactly like every other
  /// game's next-level button (next level in this game, null on the last).
  VoidCallback? _nextLevelCallback(
    BuildContext context,
    LetterBingoProvider provider,
  ) {
    if (context.watch<TrailProvider>().activeNodeId != null) {
      return () => advanceTrail(context, context.read<TrailProvider>());
    }
    final current = provider.currentLevel?.number ?? 1;
    if (current >= provider.levels.length) return null;
    return () => provider.startLevel(levelNumber: current + 1);
  }

  /// Starts a single-player level behind the level-transition fade.
  void _startLevel(LetterBingoProvider provider, LetterBingoLevel level) {
    startLevelWithTransition(
      gameId: 'letter_bingo',
      levelNumber: level.number,
      locale: widget.locale,
      signSystem: provider.signSystem,
      // Gameplay is landscape, so even phones fit Level 1's full row of 5
      // — no narrow-screen tile reduction needed.
      startLevel: () => provider.startLevel(levelNumber: level.number),
    );
  }

  /// The view for the current phase.
  Widget _buildBody(
    BuildContext context,
    LetterBingoProvider provider,
    AppLocalizations localizer,
  ) {
    switch (provider.phase) {
      case LetterBingoPhase.levelSelect:
        return BingoLevelSelect(
          provider: provider,
          localizer: localizer,
          onStartLevel: (level) => _startLevel(provider, level),
        );
      case LetterBingoPhase.playing:
      case LetterBingoPhase.bingo:
        return BingoGameView(
          provider: provider,
          localizer: localizer,
          onBack: () => _leaveGame(context, provider),
          introFuture: _introFuture,
          tapFirstAudio: _tapFirstAudioCompleter.future,
          tapSecondAudio: _tapSecondAudioCompleter.future,
          showTapInstructions: _showTapInstructions,
          onDismissTapInstructions: _dismissTapInstructions,
          onTapInstructionAudioComplete: _handleTapInstructionAudioComplete,
        );
      case LetterBingoPhase.caller:
        return BingoMultiplayerFrame(
          title: localizer('letter_bingo.caller'),
          onBack: provider.showLevelSelection,
          child: CallerView(
            letter: provider.callerLetter,
            calledLetters: provider.calledHistory,
            totalLetters: provider.alphabetSize,
            onNext: provider.callerNext,
            locale: widget.locale,
          ),
        );
      case LetterBingoPhase.player:
      case LetterBingoPhase.playerBingo:
        return BingoPlayerCardView(provider: provider, localizer: localizer);
    }
  }
}
