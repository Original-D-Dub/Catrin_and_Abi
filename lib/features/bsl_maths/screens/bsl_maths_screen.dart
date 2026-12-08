import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../shared/services/audio_service.dart';
import '../../../shared/widgets/game_app_bar.dart';
import '../../../shared/widgets/game_intro_countdown.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/widgets/level_select_screen.dart';
import '../../../shared/widgets/game_success_overlay.dart';
import '../providers/bsl_maths_provider.dart';
import '../widgets/bsl_maths_game_view.dart';
import '../../../shared/widgets/champion_rosette.dart';
import '../widgets/champion_mode_explainer.dart';
import '../widgets/champion_mode_unlocked_banner.dart';
import '../../../shared/widgets/logo_tile_background.dart';

/// Main screen for the BSL Maths addition game.
///
/// Displays:
/// - AppBar with level name and score badge
/// - Question display: [BSL operand1] + [BSL operand2] = [answer slot]
/// - Feedback area: "Correct!" with green tick or "Try again!" message
/// - BSL number keyboard — tapping a key directly submits the answer
///
/// Uses [Consumer<BslMathsProvider>] to rebuild when game state changes.
class BslMathsScreen extends StatefulWidget {
  /// UI locale ('en' or 'cy') used for titles, level info, and overlay text.
  final String locale;

  const BslMathsScreen({super.key, this.locale = 'en'});

  @override
  State<BslMathsScreen> createState() => _BslMathsScreenState();
}

class _BslMathsScreenState extends State<BslMathsScreen> {
  bool _showingIntro = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BslMathsProvider>().onAnswerResult = (isCorrect) {
        if (isCorrect) {
          AudioService.playCorrect('bsl_maths');
        } else {
          AudioService.playWrong('bsl_maths');
        }
      };
    });
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    AudioService.stopTts();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localizer = AppLocalizations(locale: widget.locale);
    return Consumer<BslMathsProvider>(
      builder: (context, provider, child) {
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: provider.showLevelSelect
              ? GameAppBar(
                  title: localizer('bsl_maths.title'),
                  onBack: () => Navigator.of(context).pop(),
                )
              : null,
          body: Container(
            decoration: const LogoTileDecoration(),
            child: Stack(
              children: [
                SafeArea(
                  child: provider.showLevelSelect
                      ? _buildLevelSelectScreen(context, provider, localizer)
                      : BslMathsGameView(
                          provider: provider,
                          localizer: localizer,
                        ),
                ),
                // Intro countdown — outside SafeArea, covers full screen
                if (_showingIntro)
                  GameIntroCountdown(
                    gameId: 'bsl_maths',
                    levelNumber: provider.currentLevel.number,
                    locale: widget.locale,
                    onComplete: () {
                      setState(() => _showingIntro = false);
                      provider.startGame();
                    },
                    onBack: () {
                      setState(() => _showingIntro = false);
                      provider.showLevelSelection();
                    },
                  ),
                if (!provider.showLevelSelect &&
                    provider.gameState == BslMathsGameState.timeUp)
                  Positioned.fill(
                    child: GameSuccessOverlay(
                      gameId: 'bsl_maths',
                      locale: widget.locale,
                      preSuccessSfx: 'number_line/make10-complete.mp3',
                      preSuccessSfxTimeout:
                          const Duration(milliseconds: 4500),
                      scoreStyle: SuccessScoreStyle.youScored,
                      score: provider.score,
                      trophyAnimation: true,
                      showPersonalBest: true,
                      isNewPersonalBest:
                          provider.lastResult?.isNewPersonalBest ?? false,
                      personalBest: provider.lastResult?.personalBest,
                      onPlayAgain: () => provider.startGame(),
                      onChangeLevel: () => provider.showLevelSelection(),
                    ),
                  ),
                if (!provider.showLevelSelect &&
                    provider.gameState == BslMathsGameState.won)
                  Positioned.fill(
                    child: GameSuccessOverlay(
                      gameId: 'bsl_maths',
                      locale: widget.locale,
                      preSuccessSfx: 'number_line/make10-complete.mp3',
                      preSuccessSfxTimeout:
                          const Duration(milliseconds: 4500),
                      scoreStyle: SuccessScoreStyle.got10Correct,
                      showPersonalBest: false,
                      trophyAnimation: true,
                      onPlayAgain: () => provider.startGame(),
                      onNextLevel:
                          provider.currentLevel.number <
                              BslMathsLevel.all.length
                          ? () {
                              provider.setLevel(
                                provider.currentLevel.number + 1,
                              );
                              provider.startGame();
                            }
                          : null,
                      onChangeLevel: () => provider.showLevelSelection(),
                    ),
                  ),
                if (!provider.showLevelSelect &&
                    provider.gameState == BslMathsGameState.timeUp &&
                    provider.justUnlockedChampionMode)
                  Positioned.fill(
                    child: ChampionModeUnlockedBanner(
                      locale: widget.locale,
                      onContinue: () {
                        provider.dismissChampionModeUnlockedBanner();
                        provider.showLevelSelection();
                        showChampionModeExplainer(
                          context,
                          locale: widget.locale,
                          bodyKey: 'bsl_maths.champion_mode.explainer',
                          demo: const AnswerDigitsFadeDemo(),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Builds the level selection screen.
  Widget _buildLevelSelectScreen(
    BuildContext context,
    BslMathsProvider provider,
    AppLocalizations localizer,
  ) {
    return LevelSelectScreen(
      subtitle: localizer('bsl_maths.subtitle'),
      titleBadge: provider.isChampionModeUnlocked
          ? ChampionRosette(
              value: provider.championMode,
              onChanged: provider.setChampionMode,
              localizer: localizer,
            )
          : null,
      locale: widget.locale,
      sectionBreaks: {
        BslMathsLevel.all.indexWhere((l) => l.isSubtraction): localizer(
          'bsl_maths.subtraction_subtitle',
        ),
      },
      levels: BslMathsLevel.all.map((level) {
        return LevelSelectItem(
          number: level.number,
          name: localizer(level.name),
          color: levelColor(level.number - 1),
          onTap: () {
            provider.setLevel(level.number);
            if (level.isCompetition) {
              setState(() => _showingIntro = true);
            } else {
              provider.startGame();
              AudioService.playIntro('bsl_maths', locale: widget.locale);
            }
          },
        );
      }).toList(),
    );
  }
}
