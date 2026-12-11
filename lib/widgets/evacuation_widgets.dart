import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_palette.dart';

import '../core/constants/app_colors.dart';
import '../features/map/providers/facility_map_provider.dart';
import '../models/evacuation_order.dart';
import '../providers/evacuation_provider.dart';
import '../providers/worker_provider.dart';

const String defaultEvacuationMessage =
    'H₂S hazard — evacuate now. Go upwind to your muster point.';

/// Confirms and sends an evacuation broadcast. Shows the result in a
/// snackbar; failures say plainly that the order was NOT sent.
Future<void> confirmAndBroadcastEvacuation(
    BuildContext context, WidgetRef ref) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: context.palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.critical, width: 1.5),
      ),
      title: Row(
        children: [
          const Icon(Icons.campaign_rounded,
              color: AppColors.critical, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'BROADCAST EVACUATION?',
              style: GoogleFonts.jetBrainsMono(
                color: context.palette.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      content: Text(
        'Every worker running this app with a network connection will get an '
        'evacuation alarm with your location.\n\n'
        'It does NOT sound site alarms and does NOT reach people without the '
        'app. Follow your site emergency procedure as well.',
        style: GoogleFonts.inter(
          color: context.palette.textSecondary,
          fontSize: 13,
          height: 1.5,
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text('CANCEL',
              style: GoogleFonts.jetBrainsMono(color: context.palette.textSecondary)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.critical,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(
            'BROADCAST',
            style: GoogleFonts.jetBrainsMono(
                fontWeight: FontWeight.bold, letterSpacing: 0.5),
          ),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  final position = ref.read(facilityMapProvider).position;
  final error = await ref.read(evacuationProvider.notifier).broadcast(
        message: defaultEvacuationMessage,
        latitude: position?.latitude,
        longitude: position?.longitude,
      );
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    backgroundColor: error == null ? context.palette.surface : AppColors.critical,
    duration: Duration(seconds: error == null ? 4 : 8),
    content: Text(
      error ?? 'Evacuation order broadcast to all connected workers.',
      style: GoogleFonts.inter(color: Colors.white, fontSize: 13),
    ),
  ));
}

/// Full-width alarm banner shown on every tab while an order is active.
class EvacuationAlarmBanner extends ConsumerWidget {
  const EvacuationAlarmBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final evac = ref.watch(evacuationProvider);
    final active = evac.activeOrders;
    if (active.isEmpty) return const SizedBox.shrink();
    final order = active.first;
    final mine = evac.isMine(order);

    return SafeArea(
      bottom: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        decoration: BoxDecoration(
          color: AppColors.critical,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: AppColors.critical.withValues(alpha: 0.5),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.emergency_rounded, color: Colors.white, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    active.length > 1
                        ? 'EVACUATION ORDER (${active.length} ACTIVE)'
                        : 'EVACUATION ORDER',
                    style: GoogleFonts.jetBrainsMono(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    order.message,
                    style: GoogleFonts.inter(
                        color: Colors.white, fontSize: 12, height: 1.3),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _issuedBy(order, mine),
                    style: GoogleFonts.jetBrainsMono(
                        color: Colors.white70, fontSize: 9),
                  ),
                ],
              ),
            ),
            if (mine)
              TextButton(
                onPressed: () => _confirmClear(context, ref, order),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: Text(
                  'ALL\nCLEAR',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.jetBrainsMono(
                      fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static String _issuedBy(EvacuationOrder o, bool mine) {
    final t = o.issuedAt;
    final hhmm =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    return mine
        ? 'ISSUED BY YOU AT $hhmm'
        : 'ISSUED BY ${workerLabel(o.workerId)} AT $hhmm';
  }

  Future<void> _confirmClear(
      BuildContext context, WidgetRef ref, EvacuationOrder order) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.palette.surface,
        title: Text('SEND ALL CLEAR?',
            style: GoogleFonts.jetBrainsMono(
                color: context.palette.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.bold)),
        content: Text(
          'Only do this once the area has been confirmed safe.',
          style: GoogleFonts.inter(color: context.palette.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('ALL CLEAR'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final error = await ref.read(evacuationProvider.notifier).clear(order);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }
}
