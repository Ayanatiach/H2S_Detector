import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/kinetic_colors.dart';
import '../../../../models/dosimeter_reading.dart';
import '../../../../models/exposure_status.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../l10n/localized_labels.dart';

/// Top-anchored card on the map: the worker's latest real reading and the
/// real GPS state.
///
/// Previously showed a simulated, jittering "ACTIVE WORKER DOSE" in ppm·h,
/// an "RTK INDUSTRIAL LOCK (±0.4m)" label and a fixed compliance string.
class DoseAdvisoryCard extends StatelessWidget {
  const DoseAdvisoryCard({
    super.key,
    required this.latestReading,
    required this.gpsLabel,
    required this.isGpsLive,
    required this.onBack,
  });

  final DosimeterReading? latestReading;
  final String gpsLabel;
  final bool isGpsLive;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final reading = latestReading;
    final status = reading?.status;
    final isAlert = status == ExposureStatus.critical;
    final statusColor = status?.color ?? AppColors.textSecondary;
    final gpsColor = isGpsLive ? AppColors.reticle : AppColors.warning;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isAlert
              ? AppColors.critical.withValues(alpha: 0.6)
              : AppColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 18),
                tooltip: context.l10n.doseBackToLogs,
                onPressed: onBack,
              ),
              Text(
                'H₂S ',
                style: GoogleFonts.barlowCondensed(
                  color: KineticColors.blazeOrange,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Expanded(
                child: Text(
                  context.l10n.doseMyExposure,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.jetBrainsMono(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: gpsColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: gpsColor.withValues(alpha: 0.35)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isGpsLive
                          ? Icons.gps_fixed_rounded
                          : Icons.gps_not_fixed_rounded,
                      size: 11,
                      color: gpsColor,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      gpsLabel,
                      style: GoogleFonts.jetBrainsMono(
                        color: gpsColor,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                reading == null
                    ? '--'
                    : reading.estimatedPpm.toStringAsFixed(2),
                style: GoogleFonts.jetBrainsMono(
                  color: AppColors.textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'PPM',
                style: GoogleFonts.jetBrainsMono(
                  color: AppColors.accent,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
              const Spacer(),
              Text(
                reading == null
                    ? context.l10n.doseNoScanYet
                    : context.l10n.doseLastScan(_hhmm(reading.createdAt)),
                style: GoogleFonts.inter(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: statusColor.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                Icon(status?.icon ?? Icons.qr_code_scanner_rounded,
                    color: statusColor, size: 14),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    status?.localizedNote(context.l10n) ??
                        context.l10n.doseScanPrompt,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.jetBrainsMono(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _hhmm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}
