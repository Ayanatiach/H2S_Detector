import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart';
import '../../../../models/exposure_status.dart';
import '../../../../core/constants/app_colors.dart';

/// Data for the current worker's marker on the map.
class WorkerMarkerData {
  const WorkerMarkerData({
    required this.badgeId,
    required this.position,
    this.estimatedPpm,
    this.status,
    this.isCurrentUser = true,
  });

  final String badgeId;
  final LatLng position;

  /// Latest reading, or null before the first scan.
  final double? estimatedPpm;
  final ExposureStatus? status;
  final bool isCurrentUser;

  Color get statusColor => switch (status) {
        ExposureStatus.safe => AppColors.safe,
        ExposureStatus.warning => AppColors.warning,
        ExposureStatus.critical => AppColors.critical,
        null => AppColors.textSecondary,
      };

  String get ppmLabel => estimatedPpm == null
      ? '-- ppm'
      : '${estimatedPpm!.toStringAsFixed(1)} ppm';
}
