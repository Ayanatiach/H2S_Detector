import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../models/dosimeter_reading.dart';
import '../../../../models/exposure_status.dart';
import '../../../../providers/worker_provider.dart';
import '../providers/hotspot_provider.dart';

/// Smallest and largest radius (metres) a hotspot circle is drawn with. The
/// circle shows the GPS accuracy of the fix, within these bounds so a
/// perfect fix is still visible and a poor one doesn't swamp the map.
const double hotspotMinRadiusM = 8;
const double hotspotMaxRadiusM = 50;

/// The flutter_map layers for [hotspots]: a translucent circle per reading
/// (sized by GPS accuracy, faded by age) and a ppm pill you can tap.
///
/// Hotter readings are drawn on top so they are never hidden by a safe one
/// taken at the same spot.
List<Widget> buildHotspotLayers({
  required List<DosimeterReading> hotspots,
  required String myWorkerId,
  required DateTime now,
  required void Function(DosimeterReading) onTap,
}) {
  if (hotspots.isEmpty) return const [];
  final ordered = [...hotspots]
    ..sort((a, b) => a.estimatedPpm.compareTo(b.estimatedPpm));

  return [
    CircleLayer(
      circles: [
        for (final r in ordered)
          CircleMarker(
            point: LatLng(r.latitude!, r.longitude!),
            radius: (r.accuracyM ?? hotspotMinRadiusM)
                .clamp(hotspotMinRadiusM, hotspotMaxRadiusM),
            useRadiusInMeter: true,
            color: r.status.color.withValues(
                alpha: 0.35 * hotspotFreshness(now.difference(r.createdAt))),
            borderColor: r.status.color.withValues(
                alpha: 0.9 * hotspotFreshness(now.difference(r.createdAt))),
            borderStrokeWidth: 1.5,
          ),
      ],
    ),
    MarkerLayer(
      markers: [
        for (final r in ordered)
          Marker(
            point: LatLng(r.latitude!, r.longitude!),
            width: 64,
            height: 28,
            child: HotspotPill(
              reading: r,
              isMine: r.workerId == myWorkerId,
              opacity: hotspotFreshness(now.difference(r.createdAt)),
              onTap: () => onTap(r),
            ),
          ),
      ],
    ),
  ];
}

/// The small "12.3" label on the map for one reading.
class HotspotPill extends StatelessWidget {
  const HotspotPill({
    super.key,
    required this.reading,
    required this.isMine,
    required this.opacity,
    required this.onTap,
  });

  final DosimeterReading reading;
  final bool isMine;
  final double opacity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = reading.status.color;
    return Semantics(
      button: true,
      label: '${reading.estimatedPpm.toStringAsFixed(1)} ppm, '
          '${reading.status.label}, tap for details',
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: opacity.clamp(0.5, 1.0),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.background.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: color, width: isMine ? 2.5 : 1.5),
            ),
            child: Text(
              reading.estimatedPpm.toStringAsFixed(1),
              style: GoogleFonts.jetBrainsMono(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Colour key and summary shown over the map.
class HotspotLegend extends StatelessWidget {
  const HotspotLegend({super.key, required this.state, this.footer});

  final HotspotState state;

  /// Extra line under the key, e.g. why there is no GPS position.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final hottest = state.hottest;
    final summary = state.hotspots.isEmpty
        ? 'NO LOCATED READINGS YET'
        : '${state.hotspots.length} READING'
            '${state.hotspots.length == 1 ? '' : 'S'} · 12 H'
            ' · PEAK ${hottest!.estimatedPpm.toStringAsFixed(1)} PPM';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            summary,
            style: GoogleFonts.jetBrainsMono(
              color: AppColors.textPrimary,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              for (final s in ExposureStatus.values)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                          color: s.color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${s.label} ${s.ppmRange}',
                      style: GoogleFonts.inter(
                          color: AppColors.textSecondary, fontSize: 9),
                    ),
                  ],
                ),
            ],
          ),
          if (footer != null) ...[
            const SizedBox(height: 4),
            footer!,
          ],
          if (state.error != null) ...[
            const SizedBox(height: 4),
            Text(
              state.error!,
              style: GoogleFonts.inter(
                  color: AppColors.warning, fontSize: 9),
            ),
          ],
        ],
      ),
    );
  }
}

/// "5 min ago" style age, for the details sheet.
String hotspotAgeLabel(Duration age) {
  if (age.inMinutes < 1) return 'just now';
  if (age.inMinutes < 60) return '${age.inMinutes} min ago';
  final h = age.inHours;
  final m = age.inMinutes % 60;
  return m == 0 ? '$h h ago' : '$h h $m min ago';
}

/// Bottom sheet with everything known about one located reading.
Future<void> showHotspotDetails(
  BuildContext context, {
  required DosimeterReading reading,
  required String myWorkerId,
}) {
  final isMine = reading.workerId == myWorkerId;
  final status = reading.status;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(status.icon, color: status.color, size: 22),
                const SizedBox(width: 8),
                Text(
                  isMine ? 'YOU' : workerLabel(reading.workerId),
                  style: GoogleFonts.jetBrainsMono(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const Spacer(),
                Text(
                  hotspotAgeLabel(DateTime.now().difference(reading.createdAt)),
                  style: GoogleFonts.inter(
                      color: AppColors.textSecondary, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  reading.estimatedPpm.toStringAsFixed(1),
                  style: GoogleFonts.jetBrainsMono(
                    color: status.color,
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('PPM',
                      style: GoogleFonts.jetBrainsMono(
                          color: AppColors.textSecondary, fontSize: 14)),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    status.label,
                    style: GoogleFonts.jetBrainsMono(
                      color: status.color,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              status.regulatoryNote,
              style: GoogleFonts.inter(
                  color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 14),
            Text(
              '${reading.latitude!.toStringAsFixed(5)}, '
              '${reading.longitude!.toStringAsFixed(5)}'
              '${reading.accuracyM == null ? '' : '  ·  GPS ±${reading.accuracyM!.toStringAsFixed(0)} m'}',
              style: GoogleFonts.jetBrainsMono(
                  color: AppColors.textSecondary, fontSize: 11),
            ),
            const SizedBox(height: 6),
            Text(
              'Where the scan was taken, not a map of the gas itself.',
              style: GoogleFonts.inter(
                  color: AppColors.textDisabled, fontSize: 11),
            ),
          ],
        ),
      ),
    ),
  );
}
