import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants/app_colors.dart';
import '../../providers/sync_provider.dart';
import '../../l10n/l10n_ext.dart';

/// Compact sync status indicator chip shown in the dashboard action bar.
class SyncStatusIndicator extends ConsumerWidget {
  const SyncStatusIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncProvider);
    final isOnline = ref.watch(isOnlineProvider);
    final l = context.l10n;

    final (color, icon, label) = switch (syncState.status) {
      SyncStatus.syncing => (
          AppColors.accent,
          Icons.sync_rounded,
          l.syncSyncing
        ),
      SyncStatus.success => (
          AppColors.safe,
          Icons.cloud_done_rounded,
          l.syncSynced
        ),
      SyncStatus.failed => (
          AppColors.critical,
          Icons.cloud_off_rounded,
          l.syncFailedShort
        ),
      SyncStatus.offline => (
          AppColors.warning,
          Icons.wifi_off_rounded,
          syncState.queueLength > 0
              ? l.syncOfflineQueued(syncState.queueLength)
              : l.syncOffline
        ),
      _ => isOnline
          ? (
              AppColors.safe,
              Icons.cloud_done_rounded,
              l.syncSynced
            )
          : (
              AppColors.warning,
              Icons.wifi_off_rounded,
              l.syncOffline
            ),
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          syncState.status == SyncStatus.syncing
              ? SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    color: color,
                    strokeWidth: 1.5,
                  ),
                )
              : Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.jetBrainsMono(
              color: color,
              fontSize: 10,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}
