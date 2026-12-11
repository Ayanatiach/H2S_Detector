import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_palette.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/exposure_thresholds.dart';
import '../../models/dosimeter_reading.dart';
import '../../models/exposure_status.dart';
import '../../providers/scan_provider.dart';
import '../../providers/sync_provider.dart';
import '../../providers/readings_provider.dart';
import '../../widgets/industrial_button.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/delta_e_meter.dart';
import '../../l10n/l10n_ext.dart';
import '../../l10n/localized_labels.dart';

/// Displays the result of a dosimeter scan with LAB values, ΔE gauge,
/// estimated ppm, and Save/Discard actions.
class ScanResultScreen extends ConsumerWidget {
  const ScanResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scanState = ref.watch(scanProvider);
    final reading = scanState.latestResult;

    if (reading == null) {
      return Scaffold(
        backgroundColor: context.palette.background,
        body: Center(
          child: Text(context.l10n.resultNone,
              style: GoogleFonts.inter(color: context.palette.textSecondary)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: context.palette.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(context),
              const SizedBox(height: 32),
              _StatusSection(reading: reading),
              const SizedBox(height: 28),
              _GaugeSection(reading: reading),
              const SizedBox(height: 28),
              _LabValuesCard(reading: reading),
              const SizedBox(height: 28),
              _RegulatoryNote(reading: reading),
              const SizedBox(height: 40),
              _ActionBar(reading: reading),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.context);
  final BuildContext context;

  @override
  Widget build(BuildContext ctx) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: context.palette.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: context.palette.border),
            ),
            child: Icon(Icons.arrow_back_ios_new,
                color: context.palette.textPrimary, size: 16),
          ),
        ),
        const SizedBox(width: 16),
        Text(
          ctx.l10n.resultTitle,
          style: GoogleFonts.jetBrainsMono(
            color: context.palette.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }
}

class _StatusSection extends StatelessWidget {
  const _StatusSection({required this.reading});
  final DosimeterReading reading;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.resultHazard,
          style: GoogleFonts.jetBrainsMono(
            color: context.palette.textSecondary,
            fontSize: 10,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 12),
        StatusBadge(status: reading.status, large: true),
        const SizedBox(height: 8),
        Text(
          reading.status.localizedNote(context.l10n),
          style: GoogleFonts.inter(
            color: context.palette.textSecondary,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

class _GaugeSection extends StatelessWidget {
  const _GaugeSection({required this.reading});
  final DosimeterReading reading;

  /// Reading as a percentage of the 10 ppm exposure limit. Was an inverted
  /// "OSHA PEL score" whose colours didn't match the status tiers.
  double get _limitPercent =>
      (reading.estimatedPpm / ExposureThresholds.exposureLimitPpm * 100.0)
          .clamp(0.0, 999.0);

  Color get _limitColor => reading.status.color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        DeltaEMeter(deltaE: reading.deltaE, size: 160),
        const SizedBox(width: 24),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _MetricTile(
                label: context.l10n.resultDeltaE,
                value: reading.deltaE.toStringAsFixed(2),
                color: reading.status.color,
              ),
              const SizedBox(height: 16),
              _MetricTile(
                label: context.l10n.resultEstExposure,
                value: '${reading.estimatedPpm.toStringAsFixed(1)} ppm',
                color: reading.status.color,
              ),
              const SizedBox(height: 16),
              _MetricTile(
                label: context.l10n.resultTime,
                value: _formatTime(reading.createdAt),
                color: context.palette.textSecondary,
              ),
              const SizedBox(height: 16),

              // ── Share of the 10 ppm exposure limit ─────────────────
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.resultOfLimit,
                    style: GoogleFonts.jetBrainsMono(
                      color: context.palette.textSecondary,
                      fontSize: 9,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        '${_limitPercent.toStringAsFixed(0)}%',
                        style: GoogleFonts.jetBrainsMono(
                          color: _limitColor,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: (_limitPercent / 100.0).clamp(0.0, 1.0),
                            minHeight: 5,
                            backgroundColor: context.palette.border,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(_limitColor),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    reading.status.localizedNote(context.l10n),
                    style: GoogleFonts.inter(
                      color: _limitColor.withValues(alpha: 0.8),
                      fontSize: 9,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.jetBrainsMono(
            color: context.palette.textSecondary,
            fontSize: 9,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.jetBrainsMono(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _LabValuesCard extends StatelessWidget {
  const _LabValuesCard({required this.reading});
  final DosimeterReading reading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.resultCielab,
            style: GoogleFonts.jetBrainsMono(
              color: context.palette.textSecondary,
              fontSize: 10,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _LabChannel(
                  label: 'L*',
                  value: reading.labL,
                  color: const Color(0xFFE0E0E0)),
              _LabChannel(
                  label: 'a*',
                  value: reading.labA,
                  color: const Color(0xFFEF5350)),
              _LabChannel(
                  label: 'b*',
                  value: reading.labB,
                  color: const Color(0xFFFFD600)),
            ],
          ),
        ],
      ),
    );
  }
}

class _LabChannel extends StatelessWidget {
  const _LabChannel(
      {required this.label, required this.value, required this.color});
  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label,
            style: GoogleFonts.jetBrainsMono(
                color: context.palette.textSecondary,
                fontSize: 11,
                letterSpacing: 1)),
        const SizedBox(height: 6),
        Text(
          value.toStringAsFixed(1),
          style: GoogleFonts.jetBrainsMono(
            color: color,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _RegulatoryNote extends StatelessWidget {
  const _RegulatoryNote({required this.reading});
  final DosimeterReading reading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: reading.status.backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: reading.status.color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(reading.status.icon, color: reading.status.color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              reading.status.localizedNote(context.l10n),
              style: GoogleFonts.inter(
                color: reading.status.color,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionBar extends ConsumerStatefulWidget {
  const _ActionBar({required this.reading});
  final DosimeterReading reading;

  @override
  ConsumerState<_ActionBar> createState() => _ActionBarState();
}

class _ActionBarState extends ConsumerState<_ActionBar> {
  /// Guards against double-taps while the reading is being saved, which used
  /// to add / enqueue the same reading several times.
  bool _isSaving = false;

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    final reading = widget.reading;
    // Save to history + local queue; the upload continues in the background.
    ref.read(readingsHistoryProvider.notifier).add(reading);
    await ref.read(syncProvider.notifier).saveAndSync(reading);
    if (!mounted) return;
    ref.read(scanProvider.notifier).clearResult();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.resultSaved,
            style: GoogleFonts.inter(color: Colors.black)),
        backgroundColor: AppColors.safe,
        duration: const Duration(seconds: 2),
      ),
    );
    // Pop back to dashboard
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        IndustrialButton(
          label: context.l10n.resultSave,
          icon: Icons.save_rounded,
          isLoading: _isSaving,
          onPressed: _isSaving ? null : _save,
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _isSaving
                ? null
                : () {
                    ref.read(scanProvider.notifier).clearResult();
                    Navigator.of(context).pop();
                  },
            style: OutlinedButton.styleFrom(
              side: BorderSide(
                  color: context.palette.textSecondary.withValues(alpha: 0.3)),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              context.l10n.resultDiscard,
              style: GoogleFonts.jetBrainsMono(
                color: context.palette.textSecondary,
                letterSpacing: 1.5,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
