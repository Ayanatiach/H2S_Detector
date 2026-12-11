import 'package:material_ui/material_ui.dart';
import '../../../models/exposure_status.dart';
import '../../../core/theme/kinetic_colors.dart';

/// A worker who has scanned during the current shift window, summarised
/// from their real readings.
class TeamMember {
  const TeamMember({
    required this.workerId,
    required this.label,
    required this.isCurrentUser,
    required this.latestPpm,
    required this.peakPpm,
    required this.status,
    required this.lastScanAt,
    required this.scanCount,
  });

  final String workerId;

  /// Display label, e.g. `WRK-1A2B` (workers are anonymous device ids).
  final String label;
  final bool isCurrentUser;
  final double latestPpm;

  /// Highest reading in the shift window.
  final double peakPpm;

  /// Status of the latest reading.
  final ExposureStatus status;
  final DateTime lastScanAt;
  final int scanCount;

  Color get statusColor {
    switch (status) {
      case ExposureStatus.safe:
        return KineticColors.emeraldSafe;
      case ExposureStatus.warning:
        return KineticColors.amber;
      case ExposureStatus.critical:
        return KineticColors.dangerRed;
    }
  }

  String get statusLabel {
    switch (status) {
      case ExposureStatus.safe:
        return 'SAFE';
      case ExposureStatus.warning:
        return 'WARN';
      case ExposureStatus.critical:
        return 'DANGER';
    }
  }
}
