import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/yarn_frame.dart';

/// Yarn-edged purple frame matching the game play areas: a strand of
/// woollen yarn around a [AppColors.headerBackground] inside. Used to frame
/// character images on the zoo pick-a-player screen.
class ZooFramedBox extends StatelessWidget {
  final Widget child;

  const ZooFramedBox({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return YarnFrame(
      color: AppColors.headerBackground,
      borderRadius: 18,
      padding: const EdgeInsets.all(2),
      clipChild: true,
      child: child,
    );
  }
}
