import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../shared/services/audio_service.dart';
import '../../../shared/services/game_instructions_service.dart';
import '../../../shared/widgets/game_app_bar.dart';
import '../../../shared/widgets/game_intro_countdown.dart';
import '../../../shared/widgets/game_level_map.dart';
import '../../../shared/widgets/logo_tile_background.dart';
import '../models/number_race_models.dart';
import '../providers/number_race_provider.dart';
import '../widgets/big_number_card.dart';
import '../widgets/level_intro.dart';
import '../widgets/race_character_select.dart';
import '../widgets/race_game_view.dart';
import '../widgets/race_result_overlay.dart';

/// Main screen for Number Race.
///
/// The player first picks a racer (Gary, Pero or JamJam), then answers a
/// series of "how many dots?" questions using BSL number signs. A correct
/// answer moves the player's racer along the track; a wrong answer moves
/// the other two racers instead. Reaching the finish line first (5 correct
/// answers) wins the race.
class NumberRaceScreen extends StatefulWidget {
  final String locale;

  const NumberRaceScreen({super.key, this.locale = 'en'});

  @override
  State<NumberRaceScreen> createState() => _NumberRaceScreenState();
}

class _NumberRaceScreenState extends State<NumberRaceScreen> {
  /// Felt meadow green behind the level map, matching [GameLevelMap].
  static const Color _meadowGreen = RaceCharacterSelect.meadowGreen;

  bool _showingIntro = false;

  /// The level's own introduction (see [LevelIntroConfig]), shown before
  /// the countdown when the level is picked from the map.
  LevelIntroConfig? _levelIntro;

  /// Highest level finished, as on Bubble Shooter's map: levels up to it
  /// show as done (gold) and the player's racer stands on the next one.
  /// Every level stays playable whatever this is.
  int _highestCompleted = 0;

  /// The level just finished, when it moved the player on to a new level —
  /// the map then shows the racer walking from it to the next one.
  int? _movedFromLevel;

  /// Levels the player has passed — finished 1st or 2nd — in any order. A
  /// chest is ready to open once its own level is in here.
  Set<int> _completedLevels = {};

  /// Chest levels whose chest this player has already opened.
  Set<int> _openedChests = {};

  /// Remembers passed levels and opened chests per player (in memory only
  /// for guests).
  final _progressService = GameInstructionsService();

  static String _chestId(int level) => 'number_race_chest_$level';
  static String _passedId(int level) => 'number_race_passed_$level';

  /// Whether the player's racer finished in a passing place (1st or 2nd).
  static bool _placedToPass(NumberRaceProvider provider) =>
      provider.standings.indexOf(provider.playerCharacter!) <= 1;

  @override
  void initState() {
    super.initState();
    _playCharacterSelectIntro();
    _loadProgress();
    context.read<NumberRaceProvider>().onRaceFinished = _onRaceFinished;
  }

  /// Finishing 1st or 2nd passes the level: it's remembered for this
  /// player and counts as completed on the map. Passing a level past the
  /// furthest one so far sets up the walk to the next. Coming 3rd doesn't
  /// move the player on.
  void _onRaceFinished(int level) {
    if (!mounted) return;
    // Crowd cheer for every finish, whatever place — it plays under the
    // success overlay's spoken message.
    unawaited(
      AudioService.playSfxAndWait(
        'number_racer/number-racer-crowd.mp3',
        timeout: const Duration(milliseconds: 4700),
      ),
    );
    if (!_placedToPass(context.read<NumberRaceProvider>())) return;
    _progressService.markInstructionsSeen(_passedId(level));
    setState(() {
      if (level > _highestCompleted && level < NumberRaceProvider.totalLevels) {
        _movedFromLevel = level;
      }
      _highestCompleted = max(_highestCompleted, level);
      _completedLevels = {..._completedLevels, level};
    });
  }

  /// Finds which levels the player has passed and which chests they've
  /// opened. Guests' progress lasts for this app session only.
  Future<void> _loadProgress() async {
    final passed = await Future.wait([
      for (var level = 1; level <= NumberRaceProvider.totalLevels; level++)
        _progressService.hasSeenInstructions(_passedId(level)),
    ]);
    final chestLevels = [
      for (var level = 1; level <= NumberRaceProvider.totalLevels; level++)
        if (NumberRaceProvider.isSectionEnd(level)) level,
    ];
    final opened = await Future.wait([
      for (final level in chestLevels)
        _progressService.hasSeenInstructions(_chestId(level)),
    ]);
    if (!mounted) return;
    setState(() {
      // Merged with this session's progress, which may be ahead of what's
      // saved (a result still being written).
      _completedLevels = {
        ..._completedLevels,
        for (var i = 0; i < passed.length; i++)
          if (passed[i]) i + 1,
      };
      _highestCompleted = _completedLevels.fold(_highestCompleted, max);
      _openedChests = {
        for (var i = 0; i < chestLevels.length; i++)
          if (opened[i]) chestLevels[i],
      };
    });
  }

  ChestState _chestState(int level) {
    if (_openedChests.contains(level)) return ChestState.opened;
    return _completedLevels.contains(level)
        ? ChestState.ready
        : ChestState.locked;
  }

  /// A chest level: once its level is completed and the chest not yet
  /// opened, opens it and awards that level's big-number card; otherwise
  /// plays the level, like any other.
  Future<void> _onChestTapped(
    NumberRaceProvider provider,
    int level,
    AppLocalizations localizer,
  ) async {
    final number = BigNumber.forLevel(level);
    if (number == null || _chestState(level) != ChestState.ready) {
      _chooseLevel(provider, level);
      return;
    }
    setState(() => _openedChests = {..._openedChests, level});
    _progressService.markInstructionsSeen(_chestId(level));
    AudioService.playOpenChest();
    await showBigNumberWon(context, number: number, localizer: localizer);
  }

  /// Plays the "Number Race" title clip, then — once it has finished — a
  /// 1 second pause and the crowd cheer before the "choose your character"
  /// instruction. Either
  /// clip is interrupted early if the player taps a character card first
  /// (see [_chooseCharacter]); once a character's been chosen, the
  /// "choose your character" clip is skipped entirely rather than starting
  /// (or resuming) after the interruption.
  Future<void> _playCharacterSelectIntro() async {
    final provider = context.read<NumberRaceProvider>();
    bool characterChosen() =>
        !mounted ||
        _pendingCharacter != null ||
        provider.playerCharacter != null;
    await AudioService.playInstructionClipAndWait(
      'number_race',
      'title',
      locale: widget.locale,
      isCancelled: characterChosen,
    );
    if (characterChosen()) return;
    await Future.delayed(const Duration(milliseconds: 1000));
    if (characterChosen()) return;
    // Crowd cheer leading into the instruction. A character tap calls
    // stopAll(), which cuts this short too.
    await AudioService.playSfxAndWait(
      'number_racer/number-racer-crowd.mp3',
      timeout: const Duration(milliseconds: 4700),
    );
    if (characterChosen()) return;
    await AudioService.playInstructionClipAndWait(
      'number_race',
      'choose_character',
      locale: widget.locale,
      isCancelled: characterChosen,
    );
  }

  /// The racer just tapped on the select screen, shown with a blue tint
  /// while the select sound plays, before moving on to the level map.
  RaceCharacter? _pendingCharacter;

  /// How long the tapped racer's tint shows before the level map appears.
  static const _selectTintDuration = Duration(milliseconds: 800);

  Future<void> _chooseCharacter(
    NumberRaceProvider provider,
    RaceCharacter character,
  ) async {
    if (_pendingCharacter != null) return; // ignore taps while tinted
    // Record the pending choice first so the intro sequence sees it
    // immediately — including a clip that's still loading, which
    // stopAll() can't reach — then interrupt whatever intro clip is
    // playing, tint the tapped racer and play the select sound.
    setState(() => _pendingCharacter = character);
    await AudioService.stopAll();
    unawaited(
      AudioService.playSfxAndWait(
        'number_racer/number-racer-select.mp3',
        timeout: const Duration(milliseconds: 1300),
      ),
    );
    await Future.delayed(_selectTintDuration);
    if (!mounted) return;
    provider.selectCharacter(character);
    setState(() => _pendingCharacter = null);
    _loadProgress();
    AudioService.playInstructionClip(
      'number_race',
      'character_${character.name}',
      locale: widget.locale,
    );
  }

  void _chooseLevel(NumberRaceProvider provider, int level) {
    // The walk has been seen; don't replay it on the next visit to the map.
    _movedFromLevel = null;
    provider.selectLevel(level);
    setState(() {
      _levelIntro = LevelIntroConfig.forLevel(level);
      _showingIntro = _levelIntro == null;
    });
  }

  void _restartGame(NumberRaceProvider provider) {
    provider.resetForIntro();
    setState(() => _showingIntro = true);
  }

  /// Next Level, as on Bubble Shooter: back to the level map, where the
  /// racer walks on to the next level (see [_onRaceFinished]).
  void _nextLevel(NumberRaceProvider provider) {
    provider.showLevelMapScreen();
  }

  @override
  Widget build(BuildContext context) {
    final localizer = AppLocalizations(locale: widget.locale);
    return Consumer<NumberRaceProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: (provider.showCharacterSelect || provider.showLevelMap)
              ? GameAppBar(
                  title: localizer('number_race.title'),
                  onBack: () {
                    if (provider.showCharacterSelect) {
                      Navigator.of(context).pop();
                    } else {
                      provider.showCharacterSelection();
                    }
                  },
                )
              : null,
          body: Container(
            // The level map and the racer select paint their own felt
            // meadow.
            decoration: provider.showLevelMap || provider.showCharacterSelect
                ? const BoxDecoration(color: _meadowGreen)
                : const LogoTileDecoration(),
            child: Stack(
              children: [
                SafeArea(
                  // The map runs full-bleed to the bottom edge so the
                  // meadow covers the bottom safe area too. The racer
                  // select runs full-bleed on every side (sky to the top,
                  // grass to the bottom) and pads its own content.
                  top: !provider.showCharacterSelect,
                  left: !provider.showCharacterSelect,
                  right: !provider.showCharacterSelect,
                  bottom:
                      !provider.showLevelMap && !provider.showCharacterSelect,
                  child: provider.showCharacterSelect
                      // Builder so the racer select reads MediaQuery from
                      // inside the Scaffold body, where the top padding
                      // includes the app bar's height.
                      ? RaceCharacterSelect(
                          localizer: localizer,
                          pendingCharacter: _pendingCharacter,
                          onCharacterTapped: (character) =>
                              _chooseCharacter(provider, character),
                        )
                      : provider.showLevelMap
                      ? _buildLevelMap(context, provider, localizer)
                      : RaceGameView(provider: provider, localizer: localizer),
                ),
                if (!provider.showCharacterSelect &&
                    !provider.showLevelMap &&
                    provider.isWon &&
                    !_showingIntro &&
                    _levelIntro == null)
                  Positioned.fill(
                    child: RaceResultOverlay(
                      provider: provider,
                      localizer: localizer,
                      locale: widget.locale,
                      onPlayAgain: () => _restartGame(provider),
                      onNextLevel: () => _nextLevel(provider),
                      onChangeLevel: provider.showCharacterSelection,
                    ),
                  ),
                if (_levelIntro != null)
                  LevelIntro(
                    config: _levelIntro!,
                    locale: widget.locale,
                    onComplete: () => setState(() {
                      _levelIntro = null;
                      _showingIntro = true;
                    }),
                  ),
                if (_showingIntro)
                  GameIntroCountdown(
                    gameId: 'number_race',
                    levelNumber: provider.level,
                    locale: widget.locale,
                    characterImage: provider.playerCharacter?.assetPath,
                    onComplete: () {
                      setState(() => _showingIntro = false);
                      provider.startGame();
                      AudioService.playInstructionClip(
                        'number_race',
                        'question',
                        locale: widget.locale,
                      );
                    },
                    onBack: () {
                      setState(() => _showingIntro = false);
                      provider.showCharacterSelection();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Level map ────────────────────────────────────────────────────────────

  Widget _buildLevelMap(
    BuildContext context,
    NumberRaceProvider provider,
    AppLocalizations localizer,
  ) {
    String playLabel(int level) =>
        localizer('number_race.play_level').replaceAll('{n}', '$level');
    // The timed end-of-section levels (5, 9 and 13) are treasure chests.
    // Completing one makes its chest ready; opening it wins a big-number
    // card — 1,000, 1,000,000 and 1,000,000,000 — whose signing video
    // plays when the card is tapped.
    return GameLevelMap(
      levelCount: NumberRaceProvider.totalLevels,
      highestCompleted: _highestCompleted,
      characterThumb: provider.playerCharacter?.assetPath,
      characterLabel: provider.playerCharacter == null
          ? null
          : localizer(provider.playerCharacter!.nameKey),
      // Tapping the racer goes back to choose a different one.
      onCharacterTapped: provider.showCharacterSelection,
      movedFromLevel: _movedFromLevel,
      lockAhead: false,
      isChestLevel: NumberRaceProvider.isSectionEnd,
      chestState: _chestState,
      onLevelSelected: (level) => _chooseLevel(provider, level),
      onChestTapped: (level) => _onChestTapped(provider, level, localizer),
      levelLabel: playLabel,
      chestLabel: (level) =>
          '${playLabel(level)}, ${localizer('number_race.chest_title')}',
      scenery: _mapScenery,
      scatterScenery: true,
    );
  }

  /// Decorations beside the level map's path, by gap between stops (gap 0
  /// is between levels 1 and 2): fewer trees than the default meadow, with
  /// the three racers standing among them. The gaps either side of the
  /// chest levels (5, 9, 13) are kept clear of racers so they don't crowd
  /// the chests.
  static final Map<int, MapScenery> _sceneryByGap = {
    1: MapScenery.smallTree,
    2: MapScenery(RaceCharacter.gary.assetPath, 0.2, aspectRatio: 1.2),
    3: MapScenery.daffodils,
    // Level with level 7, just right of the middle of the screen.
    5: MapScenery(
      RaceCharacter.pero.assetPath,
      0.2,
      aspectRatio: 0.93,
      nearLevel: 7,
      towardCentre: 1.3,
    ),
    6: MapScenery.largeTree,
    7: MapScenery.daffodils,
    9: MapScenery(RaceCharacter.jamjam.assetPath, 0.2, aspectRatio: 1.18),
    10: MapScenery.smallTree,
    11: MapScenery.daffodils,
  };

  static MapScenery? _mapScenery(int gap) => _sceneryByGap[gap];
}
