import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../shared/services/audio_service.dart';
import '../../../shared/services/auth_provider.dart';
import '../../../shared/services/game_stats_service.dart';
import '../../../shared/widgets/button.dart';
import '../../../shared/widgets/game_level_map.dart';
import '../../profile/models/profile_catalog.dart';
import '../../profile/providers/profile_provider.dart';
import '../providers/vowel_hand_provider.dart';
import 'badge_award_dialog.dart';
import 'vowel_hand_level_select.dart';

/// The ages 1–3 level map: the eight toddler-and-CCVC levels along a
/// winding path, each tagged with its name, with treasure chests guarding
/// profile badges — the Vowels badge at level 4, the Spelling badge at
/// level 8 — and a Play (next level) button along the bottom, as in Bubble
/// Shooter.
///
/// Watches the player's stats itself, for the chests' opened state, so a
/// change there rebuilds only the map.
class VowelHandLevelMap extends StatelessWidget {
  const VowelHandLevelMap({
    super.key,
    required this.provider,
    required this.localizer,
    required this.highestCompleted,
    required this.movedFromLevel,
    required this.onStartLevel,
  });

  final VowelHandProvider provider;
  final AppLocalizations localizer;

  /// Highest map level completed (0 if none) — done levels show gold and
  /// the character stands on the next one.
  final int highestCompleted;

  /// The level just finished, when it moved the player on — the character
  /// then walks from it to the next one.
  final int? movedFromLevel;

  /// Starts a level, by map position (from 1).
  final ValueChanged<int> onStartLevel;

  static const int vowelsChestLevel = 4;
  static const int spellingChestLevel = 8;

  /// The badge guarded by the chest on [level].
  static ProfileBadge _chestBadge(int level) =>
      badgeById(level == spellingChestLevel ? 'spelling' : 'vowels');

  /// The `player_stats` game id that records opening the chest on [level].
  static String _chestBadgeGameId(int level) =>
      level == spellingChestLevel ? spellingBadgeGameId : vowelsBadgeGameId;

  /// The award-dialog heading for the chest on [level].
  static String _chestBadgeHeadingKey(int level) => level == spellingChestLevel
      ? 'vowel_hand.spelling_badge_won'
      : 'vowel_hand.badge_won';

  /// Whether the badge guarded by the chest on [level] has been earned.
  static bool _chestBadgeEarned(int level, List<Map<String, dynamic>> stats) =>
      _chestBadge(level).isEarned(stats);

  @override
  Widget build(BuildContext context) {
    final stats = context.watch<ProfileProvider>().stats;
    // Each stop is tagged with its level's name; screen readers hear it
    // after "Play level N".
    String levelName(int level) => vowelLevelText(
      localizer,
      provider.signSystem,
      provider.availableLevels[level - 1],
      'name',
    );
    String playLevel(int level) =>
        localizer('vowel_hand.play_level').replaceAll('{n}', '$level');
    String playLabel(int level) => '${playLevel(level)}: ${levelName(level)}';
    final levelCount = provider.availableLevels.length;
    final nextLevel = math.min(highestCompleted + 1, levelCount);

    return Stack(
      children: [
        GameLevelMap(
          levelCount: levelCount,
          highestCompleted: highestCompleted,
          characterThumb: 'assets/images/characters/abi_thumb.png',
          characterLabel: 'Abi',
          isChestLevel: (level) =>
              level == vowelsChestLevel || level == spellingChestLevel,
          chestState: (level) {
            if (_chestBadgeEarned(level, stats)) return ChestState.opened;
            return highestCompleted >= level
                ? ChestState.ready
                : ChestState.locked;
          },
          onLevelSelected: onStartLevel,
          onChestTapped: (level) => _onChestTapped(context, level),
          levelLabel: playLabel,
          stopName: levelName,
          movedFromLevel: movedFromLevel,
          chestLabel: (level) =>
              '${playLabel(level)}, ${localizer('vowel_hand.chest_title')}',
        ),
        Positioned(
          left: AppSizes.paddingMedium,
          right: AppSizes.paddingMedium,
          bottom: AppSizes.paddingMedium,
          child: PrimaryButton(
            label: playLevel(nextLevel),
            icon: Icons.play_arrow,
            expanded: true,
            onPressed: () => onStartLevel(nextLevel),
          ),
        ),
      ],
    );
  }

  /// A chest level: once the level is finished and its badge not yet
  /// earned, opens the chest (awarding the profile badge); once open — or
  /// still locked — plays the level, like any other level.
  Future<void> _onChestTapped(BuildContext context, int level) async {
    final profile = context.read<ProfileProvider>();
    if (_chestBadgeEarned(level, profile.stats) || highestCompleted < level) {
      onStartLevel(level);
      return;
    }
    final auth = context.read<AuthProvider>();
    if (auth.userId == null || auth.isAnonymous) {
      await showBadgeMapMessage(
        context,
        message: localizer('general.sign_in_to_save_scores'),
        localizer: localizer,
      );
      return;
    }
    // The badge award is a player_stats row under the chest's game id —
    // the same store every profile badge reads its earned state from.
    await GameStatsService().recordGameResult(_chestBadgeGameId(level), 1);
    await profile.refresh();
    if (!context.mounted) return;
    AudioService.playOpenChest();
    await showBadgeAwardDialog(
      context,
      badge: _chestBadge(level),
      heading: localizer(_chestBadgeHeadingKey(level)),
      localizer: localizer,
    );
  }
}
