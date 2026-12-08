import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:rive/rive.dart';

import '../../../core/config/routes.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/game_filters.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/services/auth_provider.dart';
import '../../../shared/services/settings_provider.dart';
import '../../../shared/widgets/learn_sign_system_tile.dart';
import '../../../shared/widgets/sign_system_toggle.dart';
import '../models/home_game_entry.dart';
import '../widgets/profile_dot.dart';
import '../../profile/providers/profile_provider.dart';
import '../../../shared/widgets/logo_tile_background.dart';

/// Home screen displaying game selection tiles.
///
/// Shows 8 game options:
/// Match - Card Matching Game
/// Bubble Pop - Pop the bubbles with the letter corresponding to the sign
/// Colouring - colour in line drawings
/// BSL Vowels - tap the finger tips to sign the vowels
/// BSL Maths - simple maths using BSL signs
/// Letter Quest - search the map to find the letters to spell a given word
/// Letter Bingo - find the sign for each letter.
/// Who Am I? - who is wearing which clothes?
///
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  FileLoader? _chooseGameLoader;
  int _animCycle = 0;
  Timer? _animTimer;
  FileLoader _makeLoader() => FileLoader.fromAsset(
        'assets/choose_a_game.riv',
        riveFactory: Factory.flutter,
      );

  void _triggerAnim() {
    if (!mounted) return;
    final old = _chooseGameLoader;
    setState(() {
      _chooseGameLoader = _makeLoader();
      _animCycle++;
    });
    old?.dispose();
  }

  @override
  void initState() {
    super.initState();
    _chooseGameLoader = _makeLoader();
    // Play the animation after 3 s, then repeat every 6 s.
    Timer(const Duration(seconds: 3), () {
      _triggerAnim();
      _animTimer = Timer.periodic(const Duration(seconds: 6), (_) {
        _triggerAnim();
      });
    });
  }

  @override
  void dispose() {
    _animTimer?.cancel();
    _chooseGameLoader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localizer = AppLocalizations(locale: 'en');
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: localizer('profile.menu.settings'),
            icon: const Icon(Icons.settings_outlined, color: Colors.white, size: 28),
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.settings,
              arguments: 'en',
            ),
          ),
          Consumer<AuthProvider>(
            builder: (context, auth, _) => IconButton(
              tooltip: auth.isAnonymous
                  ? localizer('profile.save_scores_heading')
                  : localizer('profile.title'),
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    auth.isAnonymous ? Icons.person_outline : Icons.person,
                    color: Colors.white,
                    size: 28,
                  ),
                  if (context.watch<ProfileProvider>().hasUnseenBadges)
                    const Positioned(
                      top: -1,
                      right: -1,
                      child: ProfileDot(),
                    ),
                ],
              ),
              onPressed: () => Navigator.pushNamed(context, AppRoutes.profile),
            ),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background image
          const Positioned.fill(
            child: DecoratedBox(decoration: LogoTileDecoration.purple()),
          ),

          // Content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: Column(
                    children: [
                      // Title — Rive animation
                      SizedBox(
                        width: constraints.maxWidth.clamp(0.0, 360.0),
                        height: 80,
                        child: RiveWidgetBuilder(
                          key: ValueKey(_animCycle),
                          fileLoader: _chooseGameLoader!,
                          builder: (context, state) => switch (state) {
                            RiveLoading() => const SizedBox.shrink(),
                            RiveFailed() => const SizedBox.shrink(),
                            RiveLoaded(:final controller) => RiveWidget(
                                controller: controller,
                                fit: Fit.contain,
                              ),
                          },
                        ),
                      ),
                      const SizedBox(height: AppSizes.spacingSmall),

                      // BSL/IAC sign system toggle
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            localizer('home.sign_system_label'),
                            style: const TextStyle(
                              fontFamily: 'Quicksand',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const SignSystemToggle(),
                        ],
                      ),
                      const SizedBox(height: AppSizes.spacingSmall),

                      LearnSignSystemTile(
                        locale: 'en',
                        height: gameGridTileHeight(context, constraints.maxWidth),
                      ),
                      const SizedBox(height: AppSizes.spacingSmall),

                      // Game tiles
                      _buildGameTiles(context, localizer, constraints.maxWidth, settings),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGameTiles(
    BuildContext context,
    AppLocalizations localizer,
    double width,
    SettingsProvider settings,
  ) {
    return Builder(
      builder: (context) {
        final crossAxisCount = gameGridCrossAxisCount(context, width);

        // Every game is tagged with a category and the school-year bands it
        // suits. Adjust these sets here if the difficulty/topic of a game changes.
        final allGames = <HomeGameEntry>[
          homeGameEntry(
            route: AppRoutes.vowelHand,
            titleKey: settings.signSystem == SignSystem.iac
                ? 'iac_vowels.title'
                : 'bsl_vowels.title',
            imagePath: settings.signSystem == SignSystem.iac
                ? 'assets/images/home_screen/iac-vowels.jpg'
                : 'assets/images/home_screen/bsl-vowels.jpg',
            category: GameCategory.alphabet,
            ageGroups: const {AgeGroup.years1to3, AgeGroup.years3to5, AgeGroup.years5plus},
            arguments: 'en',
          ),
          homeGameEntry(
            route: AppRoutes.cardMatching,
            titleKey: 'card_matching.title',
            imagePath: 'assets/images/home_screen/card-match.jpg',
            category: GameCategory.alphabet,
            ageGroups: const {AgeGroup.years1to3, AgeGroup.years3to5, AgeGroup.years5plus},
          ),
          homeGameEntry(
            route: AppRoutes.bubblePop,
            titleKey: 'bubble_pop.title',
            imagePath: 'assets/images/home_screen/bubble-pop2.jpg',
            category: GameCategory.alphabet,
            ageGroups: const {AgeGroup.years1to3},
            arguments: 'en',
          ),
          homeGameEntry(
            route: AppRoutes.letterBingo,
            titleKey: 'letter_bingo.title',
            imagePath: 'assets/images/home_screen/letter-bingo.jpg',
            category: GameCategory.alphabet,
            ageGroups: const {AgeGroup.years1to3, AgeGroup.years3to5},
            arguments: 'en',
          ),
          homeGameEntry(
            route: AppRoutes.numberRace,
            titleKey: 'number_race.title',
            imagePath: 'assets/images/home_screen/number-race.png',
            category: GameCategory.numeracy,
            ageGroups: const {AgeGroup.years1to3, AgeGroup.years3to5},
            arguments: 'en',
          ),
          homeGameEntry(
            route: AppRoutes.countingGame,
            titleKey: 'counting_game.title',
            imagePath: 'assets/images/home_screen/counting-game.jpg',
            category: GameCategory.numeracy,
            ageGroups: const {AgeGroup.years1to3, AgeGroup.years3to5},
            arguments: 'en',
          ),
          homeGameEntry(
            route: AppRoutes.numberLineGame,
            titleKey: 'number_line.title',
            imagePath: 'assets/images/home_screen/make10.jpg',
            category: GameCategory.numeracy,
            ageGroups: const {AgeGroup.years1to3, AgeGroup.years3to5},
          ),
          homeGameEntry(
            route: AppRoutes.moreLessGame,
            titleKey: 'more_or_less.title',
            imagePath: 'assets/images/home_screen/more-or-Less.png',
            category: GameCategory.numeracy,
            ageGroups: const {AgeGroup.years1to3, AgeGroup.years3to5},
          ),
          homeGameEntry(
            route: AppRoutes.bslMaths,
            titleKey: 'bsl_maths.title',
            imagePath: 'assets/images/home_screen/bsl-maths.jpg',
            category: GameCategory.numeracy,
            ageGroups: const {AgeGroup.years3to5, AgeGroup.years5plus},
            arguments: 'en',
          ),
          homeGameEntry(
            route: AppRoutes.bslNumberBuilder,
            titleKey: 'bsl_number_builder.title',
            imagePath: 'assets/images/home_screen/bsl-number-builder.jpg',
            category: GameCategory.numeracy,
            ageGroups: const {AgeGroup.years3to5, AgeGroup.years5plus},
            arguments: 'en',
          ),
          homeGameEntry(
            route: AppRoutes.bubbleShooter,
            titleKey: 'bubble_shooter.title',
            imagePath: 'assets/images/home_screen/bubble-shoot.jpg',
            category: GameCategory.vocabulary,
            ageGroups: const {
              AgeGroup.years1to3,
              AgeGroup.years3to5,
              AgeGroup.years5plus,
            },
            arguments: 'en',
          ),
          homeGameEntry(
            route: AppRoutes.bslSprint,
            titleKey: 'bsl_sprint.title',
            imagePath: 'assets/images/home_screen/speed-run.png',
            category: GameCategory.alphabet,
            ageGroups: const {AgeGroup.years3to5, AgeGroup.years5plus},
            arguments: 'en',
          ),
          homeGameEntry(
            route: AppRoutes.letterQuest,
            titleKey: 'letter_quest.title',
            imagePath: 'assets/images/home_screen/letter-quest.jpg',
            category: GameCategory.alphabet,
            ageGroups: const {AgeGroup.years3to5, AgeGroup.years5plus},
            arguments: 'en',
          ),
          homeGameEntry(
            route: AppRoutes.clothesLine,
            titleKey: 'clothes_line.title',
            imagePath: 'assets/images/home_screen/clothesline-home.jpg',
            category: GameCategory.vocabulary,
            ageGroups: const {AgeGroup.years1to3, AgeGroup.years3to5},
          ),
          homeGameEntry(
            route: AppRoutes.colouring,
            titleKey: 'colouring.title',
            imagePath: 'assets/images/home_screen/colouring.jpg',
            category: GameCategory.vocabulary,
            ageGroups: const {AgeGroup.years1to3},
          ),
          homeGameEntry(
            route: AppRoutes.characterId,
            titleKey: 'character_id.title',
            imagePath: 'assets/images/home_screen/who-am-i.jpg',
            category: GameCategory.vocabulary,
            ageGroups: const {AgeGroup.years1to3, AgeGroup.years3to5},
          ),
          homeGameEntry(
            route: AppRoutes.sudoku,
            titleKey: 'sudoku.title',
            imagePath: 'assets/images/home_screen/sudoku.jpg',
            category: GameCategory.numeracy,
            ageGroups: const {AgeGroup.years5plus},
          ),
          homeGameEntry(
            route: AppRoutes.wordSearch,
            titleKey: 'word_whirl.title',
            imagePath: 'assets/images/home_screen/word-search.jpg',
            category: GameCategory.vocabulary,
            ageGroups: const {AgeGroup.years3to5, AgeGroup.years5plus},
          ),
          homeGameEntry(
            route: AppRoutes.zoo,
            titleKey: 'zoo.title',
            imagePath: 'assets/images/home_screen/zoo.png',
            category: GameCategory.vocabulary,
            ageGroups: const {AgeGroup.years1to3, AgeGroup.years3to5},
            arguments: 'en',
          ),
          homeGameEntry(
            route: AppRoutes.schoolExplorer,
            titleKey: 'school_explorer.title',
            icon: Icons.school,
            category: GameCategory.vocabulary,
            ageGroups: const {AgeGroup.years1to3, AgeGroup.years3to5},
            arguments: 'en',
          ),
        ];

        final gameTiles = buildGameTiles(context, allGames, settings, localizer);

        if (gameTiles.isEmpty) {
          return SizedBox(
            height: 200,
            child: Center(
              child: Text(
                localizer('home.no_games_match'),
                style: const TextStyle(
                  fontFamily: 'Quicksand',
                  fontSize: 16,
                  color: Colors.white70,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        // Pad the last row with the logo so the grid stays even.
        final remainder = gameTiles.length % crossAxisCount;
        if (remainder != 0) {
          gameTiles.add(
            Padding(
              padding: const EdgeInsets.all(AppSizes.paddingSmall),
              child: Image.asset(
                'assets/logos/english/Catrin_Abi_Logo_Eng_600x600.png',
                fit: BoxFit.contain,
              ),
            ),
          );
        }

        return GridView.count(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: gameGridSpacing,
          mainAxisSpacing: gameGridSpacing,
          childAspectRatio: gameGridChildAspectRatio,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: gameTiles,
        );
      },
    );
  }
}
