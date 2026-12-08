import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../features/home/models/trail_node.dart';
import '../../../features/home/providers/trail_provider.dart';
import '../../../features/home/widgets/trail_navigation.dart';
import '../../../shared/services/audio_service.dart';
import '../../../shared/widgets/champion_rosette.dart';
import '../../../shared/widgets/game_app_bar.dart';
import '../../../shared/widgets/game_intro_countdown.dart';
import '../../../shared/widgets/game_success_overlay.dart';
import '../../../shared/widgets/level_select_screen.dart';
import '../../../shared/widgets/level_transition_overlay.dart';
import '../../../shared/widgets/logo_tile_background.dart';
import '../../bsl_maths/widgets/champion_mode_explainer.dart';
import '../../bsl_maths/widgets/champion_mode_unlocked_banner.dart';
import '../providers/counting_game_provider.dart';
import '../widgets/counting_game_view.dart';
import '../widgets/counting_group_select.dart';

/// Main screen for the Counting Game.
///
/// Each game has 5 rounds. Each round shows a collection of dots and asks
/// one or more questions (one-group levels just ask the total; two-group
/// levels ask group A's count, group B's count, then total). The player taps
/// one of three BSL number buttons. Wrong answers are greyed out; correct
/// answers advance the question. Answering every round's questions wins.
class CountingGameScreen extends StatefulWidget {
  final String locale;

  /// Set when launched from the "Learn BSL trail" — the id of the trail
  /// node this session represents. Null for normal play from the game's
  /// own home tile.
  final String? trailNodeId;

  const CountingGameScreen({super.key, this.locale = 'en', this.trailNodeId});

  @override
  State<CountingGameScreen> createState() => _CountingGameScreenState();
}

class _CountingGameScreenState extends State<CountingGameScreen>
    with LevelTransitionMixin<CountingGameScreen> {
  /// True while the countdown intro is showing before a timed level starts.
  bool _showingIntro = false;

  /// Level index selected from the level-select screen, pending the
  /// countdown intro's completion for timed levels.
  int? _pendingLevelIndex;

  /// The currently chosen level group, or null while the group tiles
  /// (stage 1 of the choose-a-level screen) are showing. Persists across
  /// returns from gameplay so the player lands back on their group's
  /// level list.
  CountingLevelGroup? _selectedGroup;

  /// Opens the Patterns or Random level group, with the select sound.
  void _selectGroup(CountingLevelGroup group) {
    AudioService.playSfxAndWait('counting_game/counting-select.mp3');
    setState(() => _selectedGroup = group);
  }

  @override
  void initState() {
    super.initState();
    if (widget.trailNodeId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final provider = context.read<CountingGameProvider>();
        final node = bslTrail.firstWhere((n) => n.id == widget.trailNodeId);
        context.read<TrailProvider>().enterTrail(widget.trailNodeId!);
        provider.onLevelComplete = (score) {
          if (node.minScore == null || score >= node.minScore!) {
            context.read<TrailProvider>().completeNode(widget.trailNodeId!);
          }
        };
        // Timed levels aren't auto-started by CountingGameProvider's
        // initialLevelNumber (see its constructor) — show the same intro
        // countdown normal timed-level play gets, same as level-select's
        // onTap for isTimed levels below.
        if (countingColourPairs[node.level - 1].isTimed) {
          setState(() {
            _pendingLevelIndex = node.level - 1;
            _showingIntro = true;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizer = AppLocalizations(locale: widget.locale);
    return Consumer<CountingGameProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: provider.showLevelSelect
              ? GameAppBar(
                  title: localizer('counting_game.title'),
                  onBack: () {
                    // Stage 2 (a group's level list) goes back to the
                    // group tiles first; stage 1 leaves the game.
                    if (_selectedGroup != null) {
                      setState(() => _selectedGroup = null);
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                )
              : null,
          body: Container(
            decoration: const LogoTileDecoration(),
            child: Stack(
              children: [
                SafeArea(
                  child: provider.showLevelSelect
                      ? (_selectedGroup == null
                            ? CountingGroupSelect(
                                provider: provider,
                                localizer: localizer,
                                onGroupSelected: _selectGroup,
                              )
                            : _buildLevelSelect(context, provider, localizer))
                      : CountingGameView(
                          provider: provider,
                          localizer: localizer,
                          onBack: () {
                            final trail = context.read<TrailProvider>();
                            if (trail.activeNodeId != null) {
                              advanceTrail(context, trail);
                            } else {
                              provider.showLevelSelection();
                            }
                          },
                        ),
                ),
                // Intro countdown — outside SafeArea, covers full screen.
                // levelNumber stays canonical (1-17): it selects the
                // recorded level-name clip, it isn't displayed.
                if (_showingIntro)
                  GameIntroCountdown(
                    gameId: 'counting_game',
                    levelNumber: _pendingLevelIndex! + 1,
                    locale: widget.locale,
                    onComplete: () {
                      final levelIndex = _pendingLevelIndex;
                      setState(() {
                        _showingIntro = false;
                        _pendingLevelIndex = null;
                      });
                      if (levelIndex != null) {
                        provider.startGame(levelIndex);
                      }
                    },
                    onBack: () {
                      setState(() {
                        _showingIntro = false;
                        _pendingLevelIndex = null;
                      });
                      if (widget.trailNodeId != null) {
                        advanceTrail(context, context.read<TrailProvider>());
                      } else {
                        provider.showLevelSelection();
                      }
                    },
                  ),
                if (!provider.showLevelSelect &&
                    (provider.state == CountingGameState.won ||
                        provider.state == CountingGameState.timeUp))
                  Positioned.fill(
                    child: GameSuccessOverlay(
                      gameId: 'counting_game',
                      locale: widget.locale,
                      trophyAnimation: true,
                      scoreStyle: SuccessScoreStyle.youScored,
                      score: provider.score,
                      showPersonalBest: true,
                      isNewPersonalBest:
                          provider.lastResult?.isNewPersonalBest ?? false,
                      personalBest: provider.lastResult?.personalBest,
                      onPlayAgain: () =>
                          provider.startGame(provider.levelNumber - 1),
                      onNextLevel: _canAdvance(context, provider)
                          ? () => _onNextLevel(context, provider)
                          : null,
                      onChangeLevel: () {
                        final trail = context.read<TrailProvider>();
                        if (trail.activeNodeId != null) {
                          advanceTrail(context, trail);
                        } else {
                          provider.showLevelSelection();
                        }
                      },
                    ),
                  ),

                // One-time "Champion Mode Unlocked!" celebration — shows
                // over the success overlay after a qualifying level-4 game.
                if (!provider.showLevelSelect &&
                    provider.justUnlockedChampionMode)
                  Positioned.fill(
                    child: ChampionModeUnlockedBanner(
                      locale: widget.locale,
                      textKey: 'counting_game.champion_mode.unlocked_banner',
                      onContinue: () {
                        context.read<CountingGameProvider>()
                          ..dismissChampionModeUnlockedBanner()
                          ..showLevelSelection();
                        showChampionModeExplainer(
                          context,
                          locale: widget.locale,
                          bodyKey: 'counting_game.champion_mode.explainer',
                          demo: const AnswerDigitsFadeDemo(),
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

  /// Whether "Next Level" has anywhere to go — either the next trail node
  /// (when launched from the trail) or the next level in this game.
  bool _canAdvance(BuildContext context, CountingGameProvider provider) {
    if (context.watch<TrailProvider>().activeNodeId != null) return true;
    return CountingGameProvider.nextLevelNumber(provider.levelNumber) != null;
  }

  /// "Next Level" — advances the trail when this session came from it,
  /// otherwise behaves exactly as it always has (next level in this game).
  void _onNextLevel(BuildContext context, CountingGameProvider provider) {
    final trail = context.read<TrailProvider>();
    if (trail.activeNodeId != null) {
      advanceTrail(context, trail);
    } else {
      final next = CountingGameProvider.nextLevelNumber(provider.levelNumber);
      if (next != null) provider.startGame(next - 1);
    }
  }

  // ── Level select (stage 2) ──────────────────────────────────────────────────

  Widget _buildLevelSelect(
    BuildContext context,
    CountingGameProvider provider,
    AppLocalizations localizer,
  ) {
    // The grid shows only the chosen group's levels, renumbered to start
    // at 1 within the group (canonical indices stay 0-16 everywhere else).
    // Canonical 14-17 (levels 1-4 with hidden digits) are Champion Mode's
    // rendition of 1-4, not levels in their own right.
    final canonicalLevels = _selectedGroup == CountingLevelGroup.patterns
        ? CountingGameProvider.patternTabLevels
        : CountingGameProvider.randomTabLevels;

    return LevelSelectScreen(
      titleBadge: provider.isChampionModeUnlocked
          ? ChampionRosette(
              value: provider.championMode,
              onChanged: provider.setChampionMode,
              localizer: localizer,
            )
          : null,
      subtitle: localizer(
        _selectedGroup == CountingLevelGroup.patterns
            ? 'counting_game.patterns.subtitle'
            : 'counting_game.random.subtitle',
      ),
      locale: localizer.locale,
      levels: List.generate(canonicalLevels.length, (i) {
        final index = canonicalLevels[i] - 1;
        final pair = countingColourPairs[index];
        return LevelSelectItem(
          number: i + 1,
          name: localizer(pair.name),
          color: levelColor(i),
          onTap: () {
            if (pair.isTimed) {
              setState(() {
                _pendingLevelIndex = index;
                _showingIntro = true;
              });
            } else {
              // levelNumber stays canonical (1-17) — it selects the
              // recorded '<gameId>_level<N>_name' speech clip.
              startLevelWithTransition(
                gameId: 'counting_game',
                levelNumber: index + 1,
                locale: widget.locale,
                startLevel: () => provider.startGame(index),
              );
            }
          },
        );
      }),
    );
  }
}
