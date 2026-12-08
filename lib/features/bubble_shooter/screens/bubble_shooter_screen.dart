import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';

import '../../../core/config/routes.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/services/audio_service.dart';
import '../../../shared/services/auth_provider.dart';
import '../../../shared/widgets/game_app_bar.dart';
import '../../../shared/widgets/game_intro_countdown.dart';
import '../../../shared/widgets/level_transition_overlay.dart';
import '../models/bubble_shooter_models.dart';
import '../providers/bubble_shooter_provider.dart';
import '../services/bubble_shooter_map_prefs.dart';
import '../../sports_collection/models/sport_card.dart';
import '../../sports_collection/providers/sports_collection_provider.dart';
import '../widgets/bubble_shooter_background.dart';
import '../widgets/bubble_shooter_game_view.dart';
import '../widgets/bubble_shooter_level_select.dart';
import '../widgets/level_complete_modal.dart';
import '../widgets/map_dialogs.dart';

/// Bubble Shooter: aim the cannon and fire coloured bubbles into a hanging
/// cluster. The colour in the cannon is shown by its BSL sign (Rive
/// animation, in the cannon's round body). Three or more touching bubbles of the same
/// colour pop; anything left hanging from nothing falls away; the cluster
/// lowers as it shrinks until the board is clear.
///
/// The colour signs only exist for BSL, so this game varies by UI [locale]
/// only — there's no IAC variant.
class BubbleShooterScreen extends StatefulWidget {
  final String locale;

  const BubbleShooterScreen({super.key, this.locale = 'en'});

  @override
  State<BubbleShooterScreen> createState() => _BubbleShooterScreenState();
}

class _BubbleShooterScreenState extends State<BubbleShooterScreen>
    with
        SingleTickerProviderStateMixin,
        LevelTransitionMixin<BubbleShooterScreen> {
  static const String _gameId = 'bubble_shooter';

  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  bool _showingIntro = false;

  final _mapPrefs = BubbleShooterMapPrefs();
  MapCharacter _character = MapCharacter.abi;
  int _highestCompleted = 0;

  /// The level just finished, when it moved the player on to a new level —
  /// the map then shows the character walking from it to the next one.
  int? _movedFromLevel;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
    _mapPrefs.character().then((c) {
      if (mounted) setState(() => _character = c);
    });
    _mapPrefs.highestCompleted().then((level) {
      if (mounted) setState(() => _highestCompleted = level);
    });
    final provider = context.read<BubbleShooterProvider>();
    provider.onLevelComplete = (_) => _onLevelComplete(provider.currentLevel.number);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final playerId = context.read<AuthProvider>().userId;
      if (playerId != null) {
        context.read<SportsCollectionProvider>().load(playerId);
      }
    });
  }

  void _onLevelComplete(int level) {
    _mapPrefs.recordCompleted(level);
    if (!mounted) return;
    final levelCount = context.read<BubbleShooterProvider>().levels.length;
    setState(() {
      if (level > _highestCompleted && level < levelCount) {
        _movedFromLevel = level;
      }
      _highestCompleted = max(_highestCompleted, level);
    });
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    context.read<BubbleShooterProvider>().tick(dt);
  }

  @override
  void dispose() {
    _ticker.dispose();
    AudioService.stopTts();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localizer = AppLocalizations(locale: widget.locale);

    return Consumer<BubbleShooterProvider>(
      builder: (context, provider, child) {
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: provider.showLevelSelect
              ? GameAppBar(
                  title: localizer('bubble_shooter.title'),
                  onBack: () {
                    provider.stopGame();
                    Navigator.pop(context);
                  },
                )
              : null,
          body: Container(
            // The level map paints its own felt meadow.
            decoration: provider.showLevelSelect
                ? const BoxDecoration(
                    color: BubbleShooterBackground.frontHillColour)
                : const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF7FD4FF),
                        Color(0xFFB9A6FF),
                        Color(0xFFFFA8D9),
                      ],
                    ),
                  ),
            child: Stack(
              children: [
                SafeArea(
                  child: provider.showLevelSelect
                      ? BubbleShooterLevelSelect(
                          localizer: localizer,
                          levelCount: provider.levels.length,
                          highestCompleted: _highestCompleted,
                          movedFromLevel: _movedFromLevel,
                          character: _character,
                          onLevelSelected: (level) =>
                              _startLevel(provider, level),
                          onChestTapped: (level) =>
                              _onChestTapped(level, localizer),
                          onCharacterTapped: () => _chooseCharacter(localizer),
                          onSportsCards: () => Navigator.pushNamed(
                            context,
                            AppRoutes.sportsCollection,
                            arguments: widget.locale,
                          ),
                        )
                      : BubbleShooterGameView(provider: provider),
                ),

                if (_showingIntro)
                  GameIntroCountdown(
                    gameId: _gameId,
                    levelNumber: provider.currentLevel.number,
                    locale: widget.locale,
                    characterImage: 'assets/characters/abi/abi_2025_001.png',
                    topText: localizer('bubble_shooter.intro_heading'),
                    roundedBubble: true,
                    onComplete: () {
                      setState(() => _showingIntro = false);
                      provider.startGame();
                    },
                    onBack: () {
                      setState(() => _showingIntro = false);
                      provider.showLevelSelection();
                    },
                  ),

                if (!provider.showLevelSelect && provider.gameOver)
                  Positioned.fill(
                    child: LevelCompleteModal(
                      score: provider.score,
                      locale: widget.locale,
                      onNext: provider.showLevelSelection,
                      openChest: _chestOpener(provider.currentLevel.number),
                    ),
                  ),

                Positioned.fill(
                  child:
                      LevelTransitionOverlay(opacity: levelTransitionOpacity),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// For a chest level whose chest is still closed (and a player to save
  /// the card for, with cards left to win), opens it; otherwise null, so
  /// the level-complete modal shows no chest.
  Future<SportCard?> Function()? _chestOpener(int level) {
    if (!BubbleShooterLevels.isChestLevel(level)) return null;
    final playerId = context.read<AuthProvider>().userId;
    final sports = context.read<SportsCollectionProvider>();
    final source = BubbleShooterLevels.chestSource(level);
    if (playerId == null ||
        sports.isChestOpened(source) ||
        sports.collected.length == SportCard.values.length) {
      return null;
    }
    return () => sports.openChest(playerId: playerId, source: source);
  }

  void _startLevel(BubbleShooterProvider provider, int level) {
    // The walk has been seen; don't replay it on the next visit to the map.
    _movedFromLevel = null;
    startLevelWithTransition(
      gameId: _gameId,
      levelNumber: level,
      locale: widget.locale,
      // The intro countdown announces the level name.
      announceLevelName: false,
      startLevel: () {
        provider.setLevel(level);
        provider.prepareForIntro();
        setState(() => _showingIntro = true);
      },
    );
  }

  /// A chest level: once the level is finished and its chest not yet
  /// opened, opens the chest (giving a new sports card); otherwise plays the
  /// level, like any other level.
  Future<void> _onChestTapped(int level, AppLocalizations localizer) async {
    final provider = context.read<BubbleShooterProvider>();
    final sports = context.read<SportsCollectionProvider>();
    final source = BubbleShooterLevels.chestSource(level);
    if (sports.isChestOpened(source) || _highestCompleted < level) {
      _startLevel(provider, level);
      return;
    }
    final playerId = context.read<AuthProvider>().userId;
    if (playerId == null) {
      await showMapMessage(context,
          message: localizer('general.sign_in_to_save_scores'),
          localizer: localizer);
      return;
    }
    final card = await sports.openChest(playerId: playerId, source: source);
    if (!mounted) return;
    if (card == null) {
      await showMapMessage(context,
          message: localizer('bubble_shooter.chest_empty'),
          localizer: localizer);
      return;
    }
    AudioService.playOpenChest();
    await showChestCardDialog(context,
        card: card,
        heading: localizer('bubble_shooter.chest_won'),
        localizer: localizer);
  }

  Future<void> _chooseCharacter(AppLocalizations localizer) async {
    final chosen = await showCharacterPicker(context,
        current: _character, localizer: localizer);
    if (chosen == null || !mounted) return;
    setState(() => _character = chosen);
    _mapPrefs.setCharacter(chosen);
  }
}
