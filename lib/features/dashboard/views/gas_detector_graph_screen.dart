import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/exposure_thresholds.dart';
import '../../../core/theme/kinetic_colors.dart';
import '../../../models/dosimeter_reading.dart';
import '../../../models/exposure_status.dart';
import '../../../providers/baseline_provider.dart';
import '../../../providers/readings_provider.dart';
import '../../../providers/sync_provider.dart';
import '../../../providers/theme_provider.dart';
import '../../../providers/worker_provider.dart';
import '../sync_status_indicator.dart';
import '../../scanner/scanner_screen.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../l10n/localized_labels.dart';
import '../../profile/profile_button.dart';
import '../../profile/profile_provider.dart';

enum TimeframeFilter {
  m15('15M', Duration(minutes: 15)),
  h1('1H', Duration(hours: 1)),
  h8('8H', Duration(hours: 8)),
  h24('24H', Duration(hours: 24));

  const TimeframeFilter(this.label, this.window);
  final String label;

  /// How far back the trend chart looks.
  final Duration window;
}

String _hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Full screen implementation of stitch_ai_h2s_gas_detector_graph (Dark & Light).
class GasDetectorGraphScreen extends ConsumerStatefulWidget {
  const GasDetectorGraphScreen({super.key});

  @override
  ConsumerState<GasDetectorGraphScreen> createState() =>
      _GasDetectorGraphScreenState();
}

class _GasDetectorGraphScreenState
    extends ConsumerState<GasDetectorGraphScreen> {
  TimeframeFilter _selectedTimeframe = TimeframeFilter.h1;

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final latestReading = ref.watch(latestReadingProvider);
    final history = ref.watch(readingsHistoryProvider);
    final baseline = ref.watch(baselineProvider);
    final isCalibrated = baseline.isCalibrated && !baseline.isExpired;

    // No fabricated values: before the first scan this used to show a fake
    // 0.08 ppm "NORMAL / SAFE" reading on the home screen.
    final hasReading = latestReading != null;
    final currentPpm = latestReading?.estimatedPpm ?? 0.0;
    final currentStatus = latestReading?.status ?? ExposureStatus.safe;
    const limitPpm = ExposureThresholds.exposureLimitPpm;
    final limitPercent = (currentPpm / limitPpm * 100).clamp(0, 999);
    final sync = ref.watch(syncProvider);
    final l = context.l10n;
    final workerId = ref.watch(workerIdProvider);

    final cardBg = isDark ? KineticColors.darkCard : KineticColors.lightCard;
    final borderCol = isDark
        ? KineticColors.darkBorderSubtle
        : KineticColors.lightBorderSubtle;
    final textCol =
        isDark ? KineticColors.darkTextPrimary : KineticColors.lightTextPrimary;
    final secondaryText = isDark
        ? KineticColors.darkTextSecondary
        : KineticColors.lightTextSecondary;

    final statusColor =
        hasReading ? _getStatusColor(currentStatus) : secondaryText;
    final calColor =
        isCalibrated ? KineticColors.emeraldSafe : KineticColors.amber;
    final statusLabel =
        hasReading ? currentStatus.localizedLogsLabel(l) : l.noReading;
    // Same tiers as the status label (was a separate 5 / 10 ppm scale).
    final pelColor = hasReading ? statusColor : secondaryText;

    // Trend chart data: this used to be a hard-coded curve with fixed
    // 14:00–15:00 labels, and the timeframe filter changed nothing.
    final now = DateTime.now();
    final window = _selectedTimeframe.window;
    final windowStart = now.subtract(window);
    final windowReadings = history
        .where((r) => !r.createdAt.isBefore(windowStart))
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    // Shift statistics (last 12 h) for the tiles below.
    final shiftStart = now.subtract(const Duration(hours: 12));
    final shiftReadings =
        history.where((r) => r.createdAt.isAfter(shiftStart)).toList();
    final shiftPeak = shiftReadings.fold<double>(
        0.0, (acc, r) => r.estimatedPpm > acc ? r.estimatedPpm : acc);
    final (String syncValue, String syncSubtext, Color syncColor) =
        switch (sync.status) {
      SyncStatus.syncing => ('…', l.syncUploading, KineticColors.cyanAlt),
      SyncStatus.failed => (
          '${sync.queueLength}',
          l.syncQueuedFailed,
          KineticColors.dangerRed
        ),
      SyncStatus.offline => (
          '${sync.queueLength}',
          l.syncQueuedOffline,
          KineticColors.amber
        ),
      _ => sync.queueLength > 0
          ? ('${sync.queueLength}', l.syncQueued, KineticColors.amber)
          : ('0', l.syncAllUploaded, KineticColors.emeraldSafe),
    };

    final calibratedAt = baseline.calibratedAt;
    final String calibrationValue;
    final String calibrationSubtext;
    if (!isCalibrated) {
      calibrationValue = l.calNotCal;
      calibrationSubtext = l.calTapToCalibrate;
    } else if (calibratedAt == null) {
      calibrationValue = l.calOk;
      calibrationSubtext = l.calibratedChip;
    } else {
      final remaining =
          BaselineState.shiftValidity - now.difference(calibratedAt);
      calibrationValue = _hhmm(calibratedAt);
      calibrationSubtext =
          l.calValid(remaining.inHours, remaining.inMinutes.remainder(60));
    }

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── Top Bar Header ──────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top row: cloud sync status (OPEN-09), theme switch.
                    // Replaces fake "RAD-NET LIVE" / "SENSOR PAIRED" pills.
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Flexible(child: SyncStatusIndicator()),
                        const SizedBox(width: 8),

                        // Action buttons
                        Row(
                          children: [
                            IconButton(
                              onPressed: () => ref
                                  .read(themeModeProvider.notifier)
                                  .toggleTheme(),
                              icon: Icon(
                                isDark
                                    ? Icons.wb_sunny_rounded
                                    : Icons.nightlight_round,
                                color: isDark
                                    ? KineticColors.cautionYellow
                                    : KineticColors.darkCard,
                                size: 20,
                              ),
                              tooltip: isDark
                                  ? l.themeToLight
                                  : l.themeToDark,
                              style: IconButton.styleFrom(
                                backgroundColor: isDark
                                    ? KineticColors.darkSurfaceContainer
                                    : Colors.white,
                              ),
                            ),
                            const SizedBox(width: 8),
                            ProfileButton(
                              radius: 17,
                              backgroundColor: isDark
                                  ? KineticColors.darkSurfaceHigh
                                  : KineticColors.lightSurfaceHigh,
                              iconColor: textCol,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Title & Status
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            l.logsTitle,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.barlowCondensed(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.2,
                              color: textCol,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: calColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: calColor.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: calColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              // Was a fixed "H2S SENSOR OK"; the phone has
                              // no H₂S sensor. Calibration is the real state.
                              Text(
                                isCalibrated ? l.calibratedChip : l.notCalibratedChip,
                                style: GoogleFonts.barlowCondensed(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: calColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ── Identity Strip ──────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: borderCol),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: KineticColors.cyanAlt,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            ref.watch(workerNamesProvider).labelOf(workerId,
                                Localizations.localeOf(context).languageCode),
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: borderCol),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.sensors_rounded,
                              size: 12, color: secondaryText),
                          const SizedBox(width: 5),
                          Text(
                            l.colorimetricBadge,
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Primary Metric Hero Card ────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: borderCol),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Card subhead
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.science_rounded,
                                  size: 16, color: KineticColors.cyanAlt),
                              const SizedBox(width: 6),
                              Text(
                                l.hydrogenSulfide,
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                  color: secondaryText,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: statusColor.withValues(alpha: 0.4)),
                            ),
                            child: Text(
                              statusLabel,
                              style: GoogleFonts.barlowCondensed(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                                color: statusColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Giant readout
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                hasReading
                                    ? currentPpm.toStringAsFixed(2)
                                    : '--',
                                style: GoogleFonts.barlowCondensed(
                                  fontSize: 52,
                                  fontWeight: FontWeight.w900,
                                  color: textCol,
                                  height: 1.0,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'PPM',
                                style: GoogleFonts.barlowCondensed(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.0,
                                  color: secondaryText,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: pelColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                      color: pelColor.withValues(alpha: 0.3)),
                                ),
                                child: Text(
                                  hasReading
                                      ? l.percentOfLimit(
                                          limitPercent.toStringAsFixed(0))
                                      : l.percentOfLimitNone,
                                  style: GoogleFonts.jetBrainsMono(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: pelColor,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l.limitLine,
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 9,
                                  color: secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Progress toward the 10 ppm exposure limit
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark
                              ? KineticColors.darkCardAlt
                              : KineticColors.lightCardAlt,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: borderCol),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  l.exposureLimitBar,
                                  style: GoogleFonts.jetBrainsMono(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: secondaryText,
                                  ),
                                ),
                                Text(
                                  l.alertFromBar,
                                  style: GoogleFonts.jetBrainsMono(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: KineticColors.blazeOrange,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: hasReading
                                    ? (currentPpm / limitPpm).clamp(0.02, 1.0)
                                    : 0.0,
                                minHeight: 7,
                                backgroundColor: isDark
                                    ? KineticColors.darkSurfaceContainer
                                    : Colors.grey.shade300,
                                valueColor: AlwaysStoppedAnimation(
                                  hasReading &&
                                          currentStatus != ExposureStatus.safe
                                      ? statusColor
                                      : KineticColors.cyanAlt,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Live H2S Concentration Trend Card ───────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: borderCol),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header with Timeframe filters
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.show_chart_rounded,
                                    size: 18, color: textCol),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    l.concentrationTrend,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.barlowCondensed(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.5,
                                      color: textCol,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? KineticColors.darkCardAlt
                                  : KineticColors.lightCardAlt,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: TimeframeFilter.values.map((tf) {
                                final isSelected = tf == _selectedTimeframe;
                                return GestureDetector(
                                  onTap: () =>
                                      setState(() => _selectedTimeframe = tf),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? KineticColors.blazeOrange
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Text(
                                      _tfLabel(l, tf),
                                      style: GoogleFonts.barlowCondensed(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: isSelected
                                            ? Colors.white
                                            : secondaryText,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Threshold Alert Subhead
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            l.pastTelemetry(_tfLabel(l, _selectedTimeframe)),
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: secondaryText,
                            ),
                          ),
                          Row(
                            children: [
                              Container(
                                width: 12,
                                height: 2,
                                color: KineticColors.blazeOrange,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                l.alarmLevel,
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: KineticColors.blazeOrange,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Visual Graph Box
                      Container(
                        height: 170,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: isDark
                              ? KineticColors.darkBg
                              : const Color(0xFFE8DFD7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: borderCol),
                        ),
                        child: Stack(
                          children: [
                            // Custom Painter Graph
                            CustomPaint(
                              size: const Size(double.infinity, 170),
                              painter: _TrendGraphPainter(
                                readings: windowReadings,
                                windowStart: windowStart,
                                windowEnd: now,
                                isDark: isDark,
                              ),
                            ),

                            if (windowReadings.isEmpty)
                              Positioned.fill(
                                child: Center(
                                  child: Text(
                                    l.noScansInPast(_tfLabel(l, _selectedTimeframe)),
                                    style: GoogleFonts.jetBrainsMono(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.6,
                                      color: secondaryText,
                                    ),
                                  ),
                                ),
                              ),

                            // Live Pill overlay on graph
                            Positioned(
                              top: 10,
                              right: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: cardBg.withValues(alpha: 0.9),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: borderCol),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        color: KineticColors.cyanAlt,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      // A camera scan is a point-in-time
                                      // reading, not a live sensor stream.
                                      hasReading
                                          ? l.latestPpm(
                                              currentPpm.toStringAsFixed(2))
                                          : l.noScansYet,
                                      style: GoogleFonts.jetBrainsMono(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        color: textCol,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // Bottom time axis labels
                            Positioned(
                              bottom: 6,
                              left: 12,
                              right: 12,
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                // Real window boundaries (were fixed
                                // 14:00–15:00 labels).
                                children: List<Widget>.generate(4, (i) {
                                  final isNow = i == 3;
                                  final t = isNow
                                      ? now
                                      : windowStart.add(window * (i / 3));
                                  return Text(
                                    _hhmm(t),
                                    style: GoogleFonts.jetBrainsMono(
                                      fontSize: 9,
                                      fontWeight: isNow
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      color: isNow
                                          ? KineticColors.cyanAlt
                                          : secondaryText,
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── 2x2 Environmental & Sensor Diagnostics Grid ─────────────────
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              sliver: SliverGrid.count(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.45,
                children: [
                  // Real shift data — replaces fixed SENSOR TEMP 24.2 °C,
                  // HUMIDITY 48 % and BATTERY 87 % tiles (the phone has
                  // none of those sensors).
                  _buildDiagnosticTile(
                    title: l.scans12h,
                    value: '${shiftReadings.length}',
                    unit: '',
                    subtext: l.savedOnDevice(history.length),
                    subtextColor: KineticColors.cyanAlt,
                    icon: Icons.qr_code_scanner_rounded,
                    isDark: isDark,
                    cardBg: cardBg,
                    borderCol: borderCol,
                    textCol: textCol,
                    secondaryText: secondaryText,
                  ),
                  _buildDiagnosticTile(
                    title: l.peak12h,
                    value: shiftReadings.isEmpty
                        ? '--'
                        : shiftPeak.toStringAsFixed(2),
                    unit: shiftReadings.isEmpty ? '' : 'PPM',
                    subtext: shiftReadings.isEmpty
                        ? l.noScansShort
                        : shiftPeak >= limitPpm
                            ? l.limitReached
                            : l.percentOfLimit((shiftPeak / limitPpm * 100)
                                .toStringAsFixed(0)),
                    subtextColor: shiftReadings.isEmpty
                        ? secondaryText
                        : _getStatusColor(
                            ExposureThresholds.statusFromDeltaE(
                                ExposureThresholds.deltaEFromPpm(shiftPeak))),
                    icon: Icons.trending_up_rounded,
                    isDark: isDark,
                    cardBg: cardBg,
                    borderCol: borderCol,
                    textCol: textCol,
                    secondaryText: secondaryText,
                  ),
                  _buildDiagnosticTile(
                    title: l.cloudSync,
                    value: syncValue,
                    unit: '',
                    subtext: syncSubtext,
                    subtextColor: syncColor,
                    icon: Icons.cloud_upload_rounded,
                    isDark: isDark,
                    cardBg: cardBg,
                    borderCol: borderCol,
                    textCol: textCol,
                    secondaryText: secondaryText,
                  ),
                  _buildDiagnosticTile(
                    title: l.calibrationTile,
                    // Real calibration time / remaining validity (was a fixed
                    // "99.2 % — CALIBRATED TODAY").
                    value: calibrationValue,
                    unit: '',
                    subtext: calibrationSubtext,
                    subtextColor: isCalibrated
                        ? KineticColors.emeraldSafe
                        : KineticColors.amber,
                    icon: Icons.verified_rounded,
                    isDark: isDark,
                    cardBg: cardBg,
                    borderCol: borderCol,
                    textCol: textCol,
                    secondaryText: secondaryText,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              const ScannerScreen(isCalibrationMode: true),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDiagnosticTile({
    required String title,
    required String value,
    required String unit,
    required String subtext,
    required Color subtextColor,
    required IconData icon,
    required bool isDark,
    required Color cardBg,
    required Color borderCol,
    required Color textCol,
    required Color secondaryText,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderCol),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                    color: secondaryText,
                  ),
                ),
                Icon(icon, size: 15, color: subtextColor),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: GoogleFonts.barlowCondensed(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: textCol,
                  ),
                ),
                if (unit.isNotEmpty) ...[
                  const SizedBox(width: 3),
                  Text(
                    unit,
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: secondaryText,
                    ),
                  ),
                ],
              ],
            ),
            Row(
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: subtextColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  subtext,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: subtextColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(ExposureStatus status) {
    switch (status) {
      case ExposureStatus.safe:
        return KineticColors.emeraldSafe;
      case ExposureStatus.warning:
        return KineticColors.amber;
      case ExposureStatus.critical:
        return KineticColors.dangerRed;
    }
  }

  String _tfLabel(AppLocalizations l, TimeframeFilter tf) => switch (tf) {
        TimeframeFilter.m15 => l.tf15m,
        TimeframeFilter.h1 => l.tf1h,
        TimeframeFilter.h8 => l.tf8h,
        TimeframeFilter.h24 => l.tf24h,
      };
}

/// Plots the session's scans (ppm over time) inside the selected window.
///
/// Replaces a hard-coded decorative curve whose only live input was the
/// end-point, and whose "1.00 PPM" alarm line sat at a fixed height that
/// actually corresponded to ~2 ppm.
class _TrendGraphPainter extends CustomPainter {
  const _TrendGraphPainter({
    required this.readings,
    required this.windowStart,
    required this.windowEnd,
    required this.isDark,
  });

  /// Readings inside the window, oldest first.
  final List<DosimeterReading> readings;
  final DateTime windowStart;
  final DateTime windowEnd;
  final bool isDark;

  /// ppm level of the dashed alarm line ("1.00 PPM ALARM LVL 1").
  static const double alarmPpm = 1.0;

  static Color _statusColor(ExposureStatus status) {
    switch (status) {
      case ExposureStatus.safe:
        return KineticColors.emeraldSafe;
      case ExposureStatus.warning:
        return KineticColors.amber;
      case ExposureStatus.critical:
        return KineticColors.dangerRed;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Plot area — leave room for the pill (top) and the time axis (bottom).
    final top = h * 0.18;
    final bottom = h * 0.82;
    const left = 10.0;
    final right = math.max(left + 1, w - 10.0);

    // Keep the alarm line on-scale and leave ~20 % headroom above the peak.
    final peak =
        readings.fold<double>(0.0, (m, r) => math.max(m, r.estimatedPpm));
    final maxPpm = math.max(alarmPpm * 4, peak * 1.2);

    double yFor(double ppm) =>
        bottom - (ppm.clamp(0.0, maxPpm) / maxPpm) * (bottom - top);

    final spanMs =
        math.max(1, windowEnd.difference(windowStart).inMilliseconds);
    double xFor(DateTime t) {
      final f =
          (t.difference(windowStart).inMilliseconds / spanMs).clamp(0.0, 1.0);
      return left + f * (right - left);
    }

    // Grid lines
    final gridPaint = Paint()
      ..color = isDark ? Colors.white10 : Colors.black12
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(0, bottom), Offset(w, bottom), gridPaint);
    canvas.drawLine(Offset(0, (top + bottom) / 2),
        Offset(w, (top + bottom) / 2), gridPaint);

    // Alarm threshold dashed line at its real ppm position
    final dashPaint = Paint()
      ..color = KineticColors.blazeOrange.withValues(alpha: 0.7)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final alarmY = yFor(alarmPpm);
    for (double x = 0; x < w; x += 8) {
      canvas.drawLine(Offset(x, alarmY), Offset(x + 4, alarmY), dashPaint);
    }

    if (readings.isEmpty) return;

    final points = [
      for (final r in readings) Offset(xFor(r.createdAt), yFor(r.estimatedPpm)),
    ];

    if (points.length > 1) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 0; i < points.length - 1; i++) {
        final p0 = points[i];
        final p1 = points[i + 1];
        final midX = (p0.dx + p1.dx) / 2;
        path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }

      // Fill gradient
      final fillPath = Path.from(path)
        ..lineTo(points.last.dx, bottom)
        ..lineTo(points.first.dx, bottom)
        ..close();
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            KineticColors.cyanAlt.withValues(alpha: 0.35),
            KineticColors.blazeOrange.withValues(alpha: 0.08),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h));
      canvas.drawPath(fillPath, fillPaint);

      // Stroke line
      final strokePaint = Paint()
        ..color = KineticColors.cyanAlt
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(path, strokePaint);
    }

    // One dot per scan, coloured by its hazard status
    final ringColor = isDark ? KineticColors.darkBg : Colors.white;
    for (int i = 0; i < points.length; i++) {
      final color = _statusColor(readings[i].status);
      final isLatest = i == points.length - 1;
      if (isLatest) {
        canvas.drawCircle(
            points[i], 6.0, Paint()..color = color.withValues(alpha: 0.3));
      }
      canvas.drawCircle(points[i], 3.5, Paint()..color = color);
      canvas.drawCircle(
        points[i],
        3.5,
        Paint()
          ..color = ringColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrendGraphPainter oldDelegate) {
    return oldDelegate.readings != readings ||
        oldDelegate.windowStart != windowStart ||
        oldDelegate.windowEnd != windowEnd ||
        oldDelegate.isDark != isDark;
  }
}
