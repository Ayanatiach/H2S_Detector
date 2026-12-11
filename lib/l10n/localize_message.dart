import '../core/constants/app_strings.dart';
import 'app_localizations.dart';

/// Translates the English status/error messages that providers put in their
/// state (camera, sync, scan analysis, team, evacuation) into the current
/// language. Unknown text is returned unchanged, so an untranslated message
/// is shown in English rather than lost.
///
/// The providers keep producing English so their logic and tests don't
/// depend on the language; `test/l10n_test.dart` checks that every message
/// they produce is covered here.
String localizeMessage(AppLocalizations l, String raw) {
  final m = raw.trim();

  final exact = <String, String>{
    AppStrings.lowLightWarning: l.msgLowLight,
    AppStrings.errorAnalysis: l.msgAnalysisFailed,
    AppStrings.baselineRejected: l.msgBaselineRejected,
    AppStrings.errorCameraPermission: l.msgCameraPermissionDenied,
    AppStrings.errorSyncFailed: l.syncFailedShort,
    'Camera access permanently denied. Enable it in Settings > H₂S Detector.':
        l.msgCameraPermanentlyDenied,
    'Camera permission is required to scan dosimeter strips.':
        l.msgCameraPermissionRequired,
    'Camera permission denied. Grant access in device Settings.':
        l.msgCameraDeniedInSettings,
    'No camera hardware found on this device.': l.msgNoCameraHardware,
    'Local storage unavailable — reading not queued': l.msgStorageUnavailable,
    'Offline — showing your readings only': l.msgOfflineOwnOnly,
    'Could not load team readings': l.msgTeamLoadFailed,
    'Cloud connection not configured — the order was NOT sent.':
        l.msgEvacCloudNotConfigured,
    'No network connection — the order was NOT sent. Use your radio or site alarm.':
        l.msgEvacNoNetwork,
    'Cloud connection not configured.': l.msgCloudNotConfigured,
    'Evacuation order broadcast to all connected workers.': l.evacBroadcastOk,
    AppStrings.syncStatusOffline: l.syncOffline,
    AppStrings.syncStatusOnline: l.syncSynced,
    AppStrings.syncStatusSyncing: l.syncSyncing,
  };
  final hit = exact[m];
  if (hit != null) return hit;

  // Messages that end in a technical detail (an exception, a count). The
  // detail is dropped in translation: it means nothing to a worker.
  final prefixes = <String, String>{
    'Cloud sync not configured': l.msgSyncNotConfigured,
    'Broadcast failed — the order was NOT sent': l.msgEvacBroadcastFailed,
    'Could not clear the order': l.msgEvacClearFailed,
    'Evacuation feed unavailable': l.msgEvacFeedUnavailable,
    'Camera error': l.msgCameraError,
    AppStrings.errorSyncFailed: l.syncFailedShort,
  };
  for (final e in prefixes.entries) {
    if (m.startsWith(e.key)) return e.value;
  }
  return raw;
}
