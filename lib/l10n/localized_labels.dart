import '../features/map/providers/facility_map_provider.dart';
import '../models/exposure_status.dart';
import 'app_localizations.dart';

/// Language-aware versions of the labels on [ExposureStatus]. The English
/// getters on the enum stay for logic and tests; screens use these.
extension ExposureStatusL10n on ExposureStatus {
  String localizedLabel(AppLocalizations l) => switch (this) {
        ExposureStatus.safe => l.statusSafe,
        ExposureStatus.warning => l.statusElevated,
        ExposureStatus.critical => l.statusDanger,
      };

  /// Short form for tight spaces ("WARN").
  String localizedShortLabel(AppLocalizations l) => switch (this) {
        ExposureStatus.safe => l.statusSafe,
        ExposureStatus.warning => l.statusWarnShort,
        ExposureStatus.critical => l.statusDanger,
      };

  String localizedNote(AppLocalizations l) => switch (this) {
        ExposureStatus.safe => l.noteSafe,
        ExposureStatus.warning => l.noteWarning,
        ExposureStatus.critical => l.noteCritical,
      };

  /// LOGS headline ("NORMAL / SAFE").
  String localizedLogsLabel(AppLocalizations l) => switch (this) {
        ExposureStatus.safe => l.logsStatusNormal,
        ExposureStatus.warning => l.logsStatusElevated,
        ExposureStatus.critical => l.logsStatusCritical,
      };
}

extension LocationStatusL10n on LocationStatus {
  String localizedLabel(AppLocalizations l) => switch (this) {
        LocationStatus.idle => l.locStatusIdle,
        LocationStatus.searching => l.locStatusSearching,
        LocationStatus.live => l.locStatusLive,
        LocationStatus.serviceDisabled => l.locStatusServiceOff,
        LocationStatus.permissionDenied => l.locStatusDenied,
        LocationStatus.error => l.locStatusError,
      };
}
