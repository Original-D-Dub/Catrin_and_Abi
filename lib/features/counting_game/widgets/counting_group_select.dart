import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../features/home/models/home_game_entry.dart'
    show gameGridTileHeight;
import '../../../shared/widgets/champion_rosette.dart';
import '../../../shared/widgets/level_select_screen.dart';
import '../../../shared/widgets/paper_texture_overlay.dart';
import '../../../shared/widgets/torn_paper_panel.dart';
import '../providers/counting_game_provider.dart';

/// The two level groups shown as tiles on the choose-a-level screen.
/// Patterns lists canonical levels 1-6; Random lists canonical 7-13
/// (renumbered 1-7 on screen — see [CountingGameProvider.displayLevelNumber]).
enum CountingLevelGroup { patterns, random }

/// Stage 1 of the choose-a-level screen: the subtitle (with the Champion
/// rosette once unlocked) over the Patterns and Random group tiles.
class CountingGroupSelect extends StatelessWidget {
  const CountingGroupSelect({
    super.key,
    required this.provider,
    required this.localizer,
    required this.onGroupSelected,
  });

  final CountingGameProvider provider;
  final AppLocalizations localizer;
  final ValueChanged<CountingLevelGroup> onGroupSelected;

  @override
  Widget build(BuildContext context) {
    // Same sizing as the home screens' "Learn BSL trail" banner tile:
    // full content width, height matched to the game grid via
    // [gameGridTileHeight], inside the same 8px page padding.
    //
    // Overlay.wrap gives the Champion rosette an overlay of this screen's
    // own to draw in — see [TitleWithBadge].
    return Overlay.wrap(
      clipBehavior: Clip.none,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.spacingSmall),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final tileHeight = gameGridTileHeight(
              context,
              constraints.maxWidth,
            );
            return Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.paddingMedium,
                      ),
                      child: TitleWithBadge(
                        badge: provider.isChampionModeUnlocked
                            ? ChampionRosette(
                                value: provider.championMode,
                                onChanged: provider.setChampionMode,
                                localizer: localizer,
                              )
                            : null,
                        text: localizer('counting_game.subtitle'),
                        style: const TextStyle(
                          fontFamily: 'Quicksand',
                          fontSize: AppSizes.fontSizeLarge,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSizes.spacingMedium),
                    _GroupTile(
                      title: localizer('counting_game.group.patterns'),
                      textureOffset: const Offset(0.2, 0.3),
                      height: tileHeight,
                      onTap: () => onGroupSelected(CountingLevelGroup.patterns),
                    ),
                    const SizedBox(height: AppSizes.spacingMedium),
                    _GroupTile(
                      title: localizer('counting_game.group.random'),
                      textureOffset: const Offset(0.8, 0.7),
                      height: tileHeight,
                      onTap: () => onGroupSelected(CountingLevelGroup.random),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// One of the two group tiles (Patterns / Random) on the choose-a-level
/// screen — full width and sized to match the home screens' "Learn BSL
/// trail" banner tile (see [gameGridTileHeight]). White paper with torn
/// left and right edges and the group's title centred on top in the
/// success page's heading style.
class _GroupTile extends StatelessWidget {
  final String title;

  /// Which patch of the paper texture this tile shows (see
  /// [PaperTextureOverlay.textureOffset]), so the two tiles don't look
  /// identical.
  final Offset textureOffset;

  /// Tile height — pass [gameGridTileHeight] so the tile matches the
  /// home screens' trail banner tile.
  final double height;
  final VoidCallback onTap;

  const _GroupTile({
    required this.title,
    required this.textureOffset,
    required this.height,
    required this.onTap,
  });

  /// The success page's heading size, and its outline/drop-shadow blue.
  static const double _titleFontSize = 48;
  static const Color _darkBlue = Color(0xFF002D97);

  @override
  Widget build(BuildContext context) {
    final titleStyle = AppTheme.celebrationAt(
      _titleFontSize,
    ).copyWith(fontWeight: FontWeight.bold);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: TornPaperPanel(
        texture: PaperTextureOverlay(
          textureOffset: textureOffset,
          blendMode: BlendMode.srcATop,
        ),
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.paddingSmall,
              ),
              // Shrinks to fit on one line rather than wrapping (the
              // Welsh may be longer).
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Stack(
                  children: [
                    // As on the success page: a dark-blue 2px stroke and
                    // solid drop shadow (2px right, 4px down) behind the
                    // fill — here light blue rather than white, on white paper.
                    Text(
                      title,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: titleStyle.copyWith(
                        foreground: Paint()
                          ..style = PaintingStyle.stroke
                          ..strokeWidth = 2
                          ..color = _darkBlue,
                        shadows: const [
                          Shadow(color: _darkBlue, offset: Offset(2, 4)),
                        ],
                      ),
                    ),
                    Text(
                      title,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: titleStyle.copyWith(color: AppColors.catrinBlue),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
