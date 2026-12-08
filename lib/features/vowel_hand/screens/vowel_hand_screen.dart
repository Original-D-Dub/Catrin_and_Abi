import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/asset_paths.dart';
import '../../../core/constants/game_filters.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../features/home/models/trail_node.dart';
import '../../../features/home/providers/trail_provider.dart';
import '../../../features/home/widgets/trail_navigation.dart';
import '../../../shared/services/audio_service.dart';
import '../../../shared/widgets/game_app_bar.dart';
import '../../../shared/widgets/game_intro_countdown.dart';
import '../../../shared/widgets/game_level_map.dart';
import '../../../shared/widgets/game_success_overlay.dart';
import '../../../shared/widgets/logo_tile_background.dart';
import '../models/vowel_target.dart';
import '../providers/vowel_hand_provider.dart';
import '../services/vowel_hand_map_prefs.dart';
import '../widgets/vowel_hand_game_view.dart';
import '../widgets/vowel_hand_level_select.dart';
import '../widgets/vowel_success_word_lists.dart';

/// Main screen for the BSL vowel hand learning game.
///
/// Players must tap the correct fingertip on the open hand SVG that
/// corresponds to the vowel displayed at the bottom of the screen.
/// The game runs for 60 seconds and tracks the player's score.
///
/// **Level 1 (Vowel Match)**: Shows a vowel letter; tap the matching fingertip.
/// **Level 2 (Vowel Words)**: Shows a CVC word with missing vowel; tap the correct fingertip.
///
/// Fingertip mapping (BSL vowels on left hand):
/// - Thumb: a
/// - Index finger: e
/// - Middle finger: i
/// - Ring finger: o
/// - Little finger: u
class VowelHandScreen extends StatefulWidget {
  /// UI locale ('en' or 'cy') used for titles, level info, and overlay text.
  final String locale;

  /// Set when launched from the "Learn BSL trail" — the id of the trail
  /// node this session represents. Null for normal play from the game's
  /// own home tile.
  final String? trailNodeId;

  const VowelHandScreen({super.key, this.locale = 'en', this.trailNodeId});

  @override
  State<VowelHandScreen> createState() => _VowelHandScreenState();
}

class _VowelHandScreenState extends State<VowelHandScreen> {
  bool _showingIntro = false;

  /// Map progress for the ages 1–3 level map.
  final _mapPrefs = VowelHandMapPrefs();

  /// Highest map level completed (0 if none) — done levels show gold on
  /// the map and the character stands on the next one.
  int _highestCompleted = 0;

  /// The level just finished, when it moved the player on — the map then
  /// shows the character walking from it to the next one.
  int? _movedFromLevel;

  AppLocalizations get _localizer => AppLocalizations(locale: widget.locale);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<VowelHandProvider>();
      _mapPrefs.highestCompleted().then((level) {
        if (mounted) setState(() => _highestCompleted = level);
      });
      // Finished levels feed the ages 1–3 map's progress, and the Learn
      // BSL trail (when playing from it) advances its node.
      provider.onLevelComplete = (score) {
        _recordMapProgress(provider);
        if (widget.trailNodeId != null) {
          final node = bslTrail.firstWhere((n) => n.id == widget.trailNodeId);
          if (node.minScore == null || score >= node.minScore!) {
            context.read<TrailProvider>().completeNode(widget.trailNodeId!);
          }
        }
      };
      if (widget.trailNodeId != null) {
        final node = bslTrail.firstWhere((n) => n.id == widget.trailNodeId);
        context.read<TrailProvider>().enterTrail(widget.trailNodeId!);
        _startLevel(
          provider,
          VowelHandLevel.forSignSystem(provider.signSystem)[node.level - 1],
        );
      } else if (provider.availableLevels.length <= 1) {
        // Only one level available — skip level selection and go straight
        // into the intro countdown.
        _startLevel(provider, provider.availableLevels.first);
      } else {
        provider.showLevelSelection();
      }
    });
  }

  /// Records a finished level on the ages 1–3 map's progress, and sets the
  /// character walking from it when that moved the player on.
  Future<void> _recordMapProgress(VowelHandProvider provider) async {
    if (provider.ageGroup != AgeGroup.years1to3) return;
    // Any level from the age group's list — including the timed CCVC level
    // at position 8 — feeds the map. Its map position, not the level's
    // internal number, is the key here.
    if (!provider.availableLevels.contains(provider.selectedLevel)) return;
    final level = provider.displayNumberOf(provider.selectedLevel);
    await _mapPrefs.recordCompleted(level);
    if (!mounted) return;
    final levelCount = provider.availableLevels.length;
    setState(() {
      if (level > _highestCompleted && level < levelCount) {
        _movedFromLevel = level;
      }
      _highestCompleted = math.max(_highestCompleted, level);
    });
  }

  bool _imagesPrecached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decode the hand and pointer images up front so they are ready when
    // the intro ends / on the first touch, instead of popping in a frame late.
    if (!_imagesPrecached) {
      _imagesPrecached = true;
      precacheImage(const AssetImage(AssetPaths.vowelHandOpen), context);
      precacheImage(const AssetImage(AssetPaths.vowelHandPointer), context);
      for (final vowel in const ['w', 'y']) {
        precacheImage(AssetImage(AssetPaths.vowelHandBadge(vowel)), context);
      }
    }
  }

  @override
  void dispose() {
    AudioService.stopTts();
    super.dispose();
  }

  /// Opens [level]'s intro countdown.
  void _startLevel(VowelHandProvider provider, VowelHandLevel level) {
    provider.prepareForIntro(level: level);
    setState(() => _showingIntro = true);
  }

  /// Starts a level from the map, by its map position (from 1).
  void _startMapLevel(VowelHandProvider provider, int level) {
    // The walk has been seen; don't replay it on the next visit to the map.
    _movedFromLevel = null;
    _startLevel(provider, provider.availableLevels[level - 1]);
  }

  /// Leaves the level: on to the next trail node when playing the Learn
  /// BSL trail, otherwise back to level selection.
  void _leaveLevel(VowelHandProvider provider) {
    final trail = context.read<TrailProvider>();
    if (trail.activeNodeId != null) {
      advanceTrail(context, trail);
    } else {
      provider.showLevelSelection();
    }
  }

  /// The `<gameId>[.levelN]` id used to look up both the instruction text
  /// (`'<id>.intro'`) and its matching audio for the current level.
  String _introGameId(VowelHandProvider provider) {
    final level = provider.selectedLevel;
    if (provider.isIacWarmUp) return 'iac_vowels.warmup';
    if (level.isToddler) {
      final base = provider.signSystem == SignSystem.iac
          ? 'iac_vowels'
          : 'vowel_hand';
      return '$base.toddler.level${level.number}';
    }
    return provider.signSystem == SignSystem.iac
        ? (level == VowelHandLevel.vowelMatch
              ? 'iac_vowels'
              : 'iac_vowels.level${level.number}')
        : 'vowel_hand.level${level.number}';
  }

  @override
  Widget build(BuildContext context) {
    final localizer = _localizer;
    return Consumer<VowelHandProvider>(
      builder: (context, provider, child) {
        final showingMap =
            provider.showLevelSelect && provider.ageGroup == AgeGroup.years1to3;
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: provider.showLevelSelect
              ? GameAppBar(
                  title: localizer.translate(
                    provider.signSystem == SignSystem.iac
                        ? 'vowel_hand.title_iac'
                        : 'vowel_hand.title',
                  ),
                  onBack: () => Navigator.of(context).pop(),
                )
              : null,
          body: Container(
            // The ages 1–3 level map sits inside the safe area on a meadow
            // green, so the top and bottom insets are green too (as in
            // Bubble Shooter).
            decoration: showingMap
                ? const BoxDecoration(color: GameLevelMap.meadowColour)
                : const LogoTileDecoration(),
            child: Stack(
              children: [
                SafeArea(
                  child: provider.showLevelSelect
                      ? VowelHandLevelSelect(
                          provider: provider,
                          localizer: localizer,
                          highestCompleted: _highestCompleted,
                          movedFromLevel: _movedFromLevel,
                          onStartLevel: (level) => _startLevel(provider, level),
                          onStartMapLevel: (level) =>
                              _startMapLevel(provider, level),
                        )
                      : VowelHandGameView(
                          provider: provider,
                          localizer: localizer,
                          onBack: () => _leaveLevel(provider),
                        ),
                ),
                // Intro countdown — outside SafeArea, covers full screen.
                if (_showingIntro)
                  GameIntroCountdown(
                    gameId: _introGameId(provider),
                    levelNumber: provider.selectedLevel.number,
                    // Recorded level-name clips only exist for the main
                    // levels; an id with no clips keeps toddler levels silent
                    // rather than announcing the main level of that number.
                    levelNameGameId: provider.selectedLevel.isToddler
                        ? 'vowel_hand_toddler'
                        : 'vowel_hand',
                    signSystem: provider.signSystem,
                    locale: widget.locale,
                    characterImage: AssetPaths.vowelHandIntroImage,
                    backgroundImage: LogoTileDecoration.asset,
                    topText: localizer.translate('vowel_hand.intro_heading'),
                    roundedBubble: true,
                    onComplete: () {
                      setState(() => _showingIntro = false);
                      provider.startGame();
                    },
                    onBack: () {
                      setState(() => _showingIntro = false);
                      if (widget.trailNodeId != null) {
                        advanceTrail(context, context.read<TrailProvider>());
                      } else {
                        provider.showLevelSelection();
                      }
                    },
                  ),
                if (!provider.showLevelSelect &&
                    provider.gameState == VowelHandGameState.finished)
                  Positioned.fill(
                    child: _successOverlay(context, provider, localizer),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _successOverlay(
    BuildContext context,
    VowelHandProvider provider,
    AppLocalizations localizer,
  ) {
    final onTrail = context.watch<TrailProvider>().activeNodeId != null;
    return GameSuccessOverlay(
      gameId: provider.signSystem == SignSystem.iac
          ? 'iac_vowels'
          : 'vowel_hand',
      locale: widget.locale,
      // The same completion jingle as Card Match, before the spoken
      // message.
      preSuccessSfx: 'bubble_pop/bubble-pop-complete.mp3',
      scoreStyle: SuccessScoreStyle.youScored,
      score: provider.score,
      // The trophy for both sign systems, as in every other game that
      // shows it.
      trophyAnimation: true,
      showPersonalBest: true,
      isNewPersonalBest: provider.lastResult?.isNewPersonalBest ?? false,
      personalBest: provider.lastResult?.personalBest,
      extraContent: VowelSuccessWordLists.maybe(
        completedWords: provider.completedWords,
        bonusWords: provider.bonusWords,
        localizer: localizer,
      ),
      onPlayAgain: () => provider.startGame(),
      onNextLevel: onTrail
          ? () => advanceTrail(context, context.read<TrailProvider>())
          : provider.nextLevel == null
          ? null
          : () {
              // Ages 1–3 return to the level map: the character walks on to
              // the next level there, and its chest state updates.
              if (provider.ageGroup == AgeGroup.years1to3) {
                provider.showLevelSelection();
                return;
              }
              // Ends at the last level for the player's age group (see
              // VowelHandLevel.forAgeGroup).
              _startLevel(provider, provider.nextLevel!);
            },
      onChangeLevel: () => _leaveLevel(provider),
    );
  }
}
