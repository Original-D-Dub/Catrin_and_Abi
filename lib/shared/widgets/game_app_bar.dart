import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/theme/app_theme.dart';
import '../services/audio_service.dart';
import 'back_arrow_icon.dart';

/// Transparent AppBar used on game screens.
///
/// Renders a transparent, zero-elevation AppBar with a white back arrow and
/// a centred [AppTheme.title] (Quicksand) title — the standard style across
/// all game screens.
class GameAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback onBack;

  const GameAppBar({
    super.key,
    required this.title,
    required this.onBack,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      title: Text(
        title,
        style: AppTheme.title.copyWith(
          fontSize: AppSizes.fontSizeLarge,
          color: AppColors.accentWhite,
        ),
      ),
      leadingWidth: 64,
      leading: IconButton(
        padding: EdgeInsets.zero,
        icon: const BackArrowIcon(size: 52),
        tooltip: 'Home',
        onPressed: () {
          AudioService.stopAll();
          onBack();
        },
      ),
    );
  }
}
