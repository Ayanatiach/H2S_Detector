import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/worker_provider.dart';
import 'profile_screen.dart';
import 'worker_avatar.dart';

/// The round profile picture at the top right of LOGS and TEAM. Opens the
/// profile screen (language, photo, claim code).
class ProfileButton extends ConsumerWidget {
  const ProfileButton({
    super.key,
    this.radius = 17,
    this.backgroundColor,
    this.iconColor,
  });

  final double radius;
  final Color? backgroundColor;
  final Color? iconColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(workerIdProvider);
    return Semantics(
      button: true,
      label: context.l10n.profileTooltip,
      child: Tooltip(
        message: context.l10n.profileTooltip,
        child: InkResponse(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
          ),
          radius: radius + 8,
          child: WorkerAvatar(
            workerId: id,
            radius: radius,
            backgroundColor: backgroundColor,
            foregroundColor: iconColor ?? Colors.white,
            fallback: Icon(Icons.person_rounded,
                color: iconColor, size: radius + 1),
          ),
        ),
      ),
    );
  }
}
