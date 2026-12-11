// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'H₂S Detector';

  @override
  String get retry => 'RETRY';

  @override
  String get cancel => 'CANCEL';

  @override
  String get back => 'BACK';

  @override
  String get openSettings => 'OPEN SETTINGS';

  @override
  String get turnOn => 'TURN ON';

  @override
  String get grantPermission => 'GRANT PERMISSION';

  @override
  String get calibrate => 'CALIBRATE';

  @override
  String get broadcast => 'BROADCAST';

  @override
  String get allClear => 'ALL CLEAR';

  @override
  String get save => 'SAVE';

  @override
  String get close => 'CLOSE';

  @override
  String get navZones => 'ZONES';

  @override
  String get navTeam => 'TEAM';

  @override
  String get navLogs => 'LOGS';

  @override
  String get navScan => 'SCAN';

  @override
  String get statusSafe => 'SAFE';

  @override
  String get statusElevated => 'ELEVATED';

  @override
  String get statusDanger => 'DANGER';

  @override
  String get statusWarnShort => 'WARN';

  @override
  String get noteSafe => 'Below 1 ppm — within exposure limits';

  @override
  String get noteWarning => 'Approaching the 10 ppm limit — monitor closely';

  @override
  String get noteCritical => '10 ppm limit REACHED — leave the area & report';

  @override
  String get logsStatusNormal => 'NORMAL / SAFE';

  @override
  String get logsStatusElevated => 'ELEVATED / WARN';

  @override
  String get logsStatusCritical => 'CRITICAL / EVAC';

  @override
  String get noReading => 'NO READING';

  @override
  String get profileTitle => 'PROFILE';

  @override
  String get profileTooltip => 'Profile';

  @override
  String get languageTitle => 'LANGUAGE';

  @override
  String get languageSystem => 'Phone language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHindi => 'हिन्दी (Hindi)';

  @override
  String get youSuffix => 'YOU';

  @override
  String get changePhoto => 'CHANGE PHOTO';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String get photoPending =>
      'Photo waiting for your supervisor\'s approval. Your team sees your initials until it is approved.';

  @override
  String get photoApproved => 'Photo approved — your team can see it.';

  @override
  String get photoRejected =>
      'Your supervisor did not approve this photo. Choose a different one.';

  @override
  String get photoUploading => 'Uploading photo…';

  @override
  String get photoUploaded => 'Photo sent for approval.';

  @override
  String get photoFailed =>
      'Couldn\'t upload the photo. Check your internet and try again.';

  @override
  String get photoNeedsLink => 'Link your worker profile first to add a photo.';

  @override
  String get nameLockedNote =>
      'Your name is set by your supervisor and can\'t be changed here.';

  @override
  String get employeeId => 'EMPLOYEE ID';

  @override
  String get notLinkedTitle => 'NOT LINKED TO A WORKER YET';

  @override
  String get notLinkedBody =>
      'Ask your supervisor for your claim code and enter it below. Your name will then show to your team.';

  @override
  String get claimCodeLabel => 'CLAIM CODE';

  @override
  String get linkAction => 'LINK';

  @override
  String get linking => 'Linking…';

  @override
  String get claimInvalid =>
      'That code wasn\'t recognised. Check it with your supervisor.';

  @override
  String get claimTooMany => 'Too many attempts. Try again in a few minutes.';

  @override
  String get claimNoNetwork =>
      'No internet connection. Linking needs the internet.';

  @override
  String get claimFailed => 'Couldn\'t link right now. Try again.';

  @override
  String claimSuccess(String name) {
    return 'Linked as $name';
  }

  @override
  String get profileOfflineNote => 'Offline — showing your last saved profile.';

  @override
  String get workerFallback => 'Worker';

  @override
  String get evacDefaultMessage =>
      'H₂S hazard — evacuate now. Go upwind to your muster point. / H₂S खतरा — तुरंत बाहर निकलें। हवा के विपरीत दिशा में अपने मस्टर पॉइंट पर जाएँ।';

  @override
  String get evacConfirmTitle => 'BROADCAST EVACUATION?';

  @override
  String get evacConfirmBody =>
      'Every worker running this app with a network connection will get an evacuation alarm with your location.\n\nIt does NOT sound site alarms and does NOT reach people without the app. Follow your site emergency procedure as well.';

  @override
  String get evacBroadcastOk =>
      'Evacuation order broadcast to all connected workers.';

  @override
  String get evacBannerTitle => 'EVACUATION ORDER';

  @override
  String evacBannerTitleCount(int n) {
    return 'EVACUATION ORDER ($n ACTIVE)';
  }

  @override
  String get evacAllClearButton => 'ALL\nCLEAR';

  @override
  String evacIssuedByYou(String time) {
    return 'ISSUED BY YOU AT $time';
  }

  @override
  String evacIssuedBy(String who, String time) {
    return 'ISSUED BY $who AT $time';
  }

  @override
  String get evacSendAllClearTitle => 'SEND ALL CLEAR?';

  @override
  String get evacSendAllClearBody =>
      'Only do this once the area has been confirmed safe.';

  @override
  String get msgLowLight =>
      '⚠ LOW LIGHT — Improve lighting for accurate reading';

  @override
  String get msgAnalysisFailed =>
      'Color analysis failed. Ensure the dosimeter strip is well-lit.';

  @override
  String get msgBaselineRejected =>
      'This strip doesn\'t look unexposed. Calibrate with a fresh, clean strip in good light.';

  @override
  String get msgCameraPermissionDenied =>
      'Camera permission denied.\nGrant access in Settings to scan dosimeters.';

  @override
  String get msgCameraPermanentlyDenied =>
      'Camera access permanently denied. Enable it in Settings > H₂S Detector.';

  @override
  String get msgCameraPermissionRequired =>
      'Camera permission is required to scan dosimeter strips.';

  @override
  String get msgCameraDeniedInSettings =>
      'Camera permission denied. Grant access in device Settings.';

  @override
  String get msgNoCameraHardware => 'No camera hardware found on this device.';

  @override
  String get msgCameraError => 'Camera error. Try again.';

  @override
  String get msgStorageUnavailable =>
      'Local storage unavailable — reading not queued';

  @override
  String get msgSyncNotConfigured =>
      'Cloud sync is not set up — readings are stored on this phone.';

  @override
  String get msgOfflineOwnOnly => 'Offline — showing your readings only';

  @override
  String get msgTeamLoadFailed => 'Could not load team readings';

  @override
  String get msgEvacCloudNotConfigured =>
      'Cloud connection not configured — the order was NOT sent.';

  @override
  String get msgEvacNoNetwork =>
      'No network connection — the order was NOT sent. Use your radio or site alarm.';

  @override
  String get msgEvacBroadcastFailed =>
      'Broadcast failed — the order was NOT sent.';

  @override
  String get msgCloudNotConfigured => 'Cloud connection not configured.';

  @override
  String get msgEvacClearFailed => 'Could not clear the order.';

  @override
  String get msgEvacFeedUnavailable => 'Evacuation feed unavailable.';

  @override
  String get logsTitle => 'H2S GAS DETECTOR';

  @override
  String get themeToLight => 'Switch to Light Theme';

  @override
  String get themeToDark => 'Switch to Dark Theme';

  @override
  String get calibratedChip => 'CALIBRATED';

  @override
  String get notCalibratedChip => 'NOT CALIBRATED';

  @override
  String get colorimetricBadge => 'COLORIMETRIC BADGE';

  @override
  String get hydrogenSulfide => 'HYDROGEN SULFIDE [H₂S]';

  @override
  String percentOfLimit(String pct) {
    return '$pct% OF LIMIT';
  }

  @override
  String get percentOfLimitNone => '--% OF LIMIT';

  @override
  String get limitLine => 'Limit: 10 ppm';

  @override
  String get exposureLimitBar => 'EXPOSURE LIMIT: 10 PPM';

  @override
  String get alertFromBar => 'ALERT FROM 1 PPM';

  @override
  String get concentrationTrend => 'CONCENTRATION TREND';

  @override
  String pastTelemetry(String tf) {
    return 'PAST $tf TELEMETRY';
  }

  @override
  String get alarmLevel => '1.00 PPM ALARM LVL 1';

  @override
  String noScansInPast(String tf) {
    return 'NO SCANS IN PAST $tf';
  }

  @override
  String latestPpm(String value) {
    return '$value PPM (LATEST)';
  }

  @override
  String get noScansYet => 'NO SCANS YET';

  @override
  String get scans12h => 'SCANS (12H)';

  @override
  String savedOnDevice(int count) {
    return '$count SAVED ON DEVICE';
  }

  @override
  String get peak12h => 'PEAK (12H)';

  @override
  String get noScansShort => 'NO SCANS';

  @override
  String get limitReached => 'LIMIT REACHED';

  @override
  String get cloudSync => 'CLOUD SYNC';

  @override
  String get calibrationTile => 'CALIBRATION';

  @override
  String get syncUploading => 'UPLOADING';

  @override
  String get syncQueuedFailed => 'QUEUED · SYNC FAILED';

  @override
  String get syncQueuedOffline => 'QUEUED · OFFLINE';

  @override
  String get syncQueued => 'QUEUED';

  @override
  String get syncAllUploaded => 'ALL UPLOADED';

  @override
  String get calNotCal => 'NOT CAL';

  @override
  String get calTapToCalibrate => 'TAP TO CALIBRATE';

  @override
  String get calOk => 'OK';

  @override
  String calValid(int h, int m) {
    return 'VALID ${h}H ${m}M';
  }

  @override
  String get tf15m => '15M';

  @override
  String get tf1h => '1H';

  @override
  String get tf8h => '8H';

  @override
  String get tf24h => '24H';

  @override
  String get syncSynced => 'Synced';

  @override
  String get syncSyncing => 'Syncing…';

  @override
  String get syncOffline => 'Offline';

  @override
  String syncOfflineQueued(int count) {
    return 'Offline ($count queued)';
  }

  @override
  String get syncFailedShort => 'Sync failed. Reading stored locally.';

  @override
  String scannerCalibrationComplete(String l, String a, String b) {
    return 'Calibration complete  •  L*=$l  a*=$a  b*=$b';
  }

  @override
  String get scannerInitializing => 'INITIALIZING CAMERA…';

  @override
  String get scannerCalibrationBanner =>
      'CALIBRATION MODE — Center an UNEXPOSED strip directly on the CALIBRATE POINT';

  @override
  String get scannerChipCalibrateFirst => 'CALIBRATE FIRST';

  @override
  String get scannerChipCalibrationMode => 'CALIBRATION MODE';

  @override
  String get scannerChipOpticalLink => 'OPTICAL LINK ACTIVE';

  @override
  String get scannerCaptureCalibration => 'CAPTURE CALIBRATION ZERO';

  @override
  String get scannerCapture => 'CAPTURE & ANALYZE';

  @override
  String get scannerProcessing => 'PROCESSING SAMPLE…';

  @override
  String get scannerCameraAccessRequired => 'CAMERA ACCESS REQUIRED';

  @override
  String get scannerCameraPermissionBody =>
      'Camera permission is needed to photograph\nthe dosimeter strip for H₂S analysis.';

  @override
  String get overlayCalibrationTarget => 'CALIBRATION TARGET POINT';

  @override
  String get overlayCalibratePoint => 'CALIBRATE POINT';

  @override
  String get overlayAlign => 'ALIGN DOSIMETER STRIP WITHIN FRAME';

  @override
  String get overlayKeepLit => 'Keep strip illuminated & level';

  @override
  String get resultNone => 'No result available.';

  @override
  String get resultTitle => 'SCAN RESULT';

  @override
  String get resultHazard => 'HAZARD CLASSIFICATION';

  @override
  String get resultDeltaE => 'ΔE COLOR SHIFT';

  @override
  String get resultEstExposure => 'EST. EXPOSURE';

  @override
  String get resultTime => 'TIME';

  @override
  String get resultOfLimit => 'OF 10 PPM LIMIT';

  @override
  String get resultCielab => 'CIELAB SPECTRAL VALUES';

  @override
  String get resultSave => 'SAVE READING';

  @override
  String get resultDiscard => 'DISCARD';

  @override
  String get resultSaved => 'Reading saved & queued for sync';

  @override
  String get calDialogTitle => 'CALIBRATION REQUIRED';

  @override
  String get calDialogBody =>
      'Dosimeter strip has not been calibrated yet. To ensure accurate ΔE and H₂S ppm measurements, please calibrate with an unexposed (clean) strip first.';

  @override
  String get calDialogWarning =>
      'Without calibration, ΔE colour shifts cannot be accurately mapped to ppm — readings may be unreliable.';

  @override
  String get teamTitle => 'TEAM SAFETY';

  @override
  String get teamLast12h => 'LAST 12 H';

  @override
  String teamFilterAll(int n) {
    return 'ALL MEMBERS ($n)';
  }

  @override
  String teamFilterWarning(int n) {
    return 'WARNING ($n)';
  }

  @override
  String teamFilterSafe(int n) {
    return 'SAFE ($n)';
  }

  @override
  String get teamScannedThisShift => 'SCANNED THIS SHIFT';

  @override
  String teamWorkers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Workers',
      one: '1 Worker',
    );
    return '$_temp0';
  }

  @override
  String get teamTileSafe => 'Safe';

  @override
  String get teamTileWarning => 'Warning';

  @override
  String get teamTilePeak => 'Peak ppm';

  @override
  String get teamWorkersLatest => 'WORKERS — LATEST SCAN';

  @override
  String get teamEmptyCloud =>
      'No scans in the last 12 hours.\nWorkers appear here once they save a reading.';

  @override
  String get teamEmptyLocal =>
      'No scans in the last 12 hours.\nCloud sync is not configured, so only this device is shown.';

  @override
  String get teamThisDeviceOnly => 'THIS DEVICE ONLY';

  @override
  String get teamOfflineRetry => 'OFFLINE · TAP TO RETRY';

  @override
  String get teamLoading => 'LOADING TEAM…';

  @override
  String teamUpdated(String time) {
    return 'UPDATED $time';
  }

  @override
  String teamMemberYou(String name) {
    return '$name (YOU)';
  }

  @override
  String teamScanCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count SCANS',
      one: '1 SCAN',
    );
    return '$_temp0';
  }

  @override
  String teamPeakThisShift(String ppm) {
    return 'Peak $ppm ppm this shift';
  }

  @override
  String teamLastScan(String time) {
    return 'LAST SCAN $time';
  }

  @override
  String get mapEvacIssuedHere => 'Evacuation order issued here';

  @override
  String get mapRecenter => 'Recenter on my position';

  @override
  String get mapZoomIn => 'Zoom in';

  @override
  String get mapZoomOut => 'Zoom out';

  @override
  String get mapToDark => 'Satellite view (tap for dark map)';

  @override
  String get mapToSatellite => 'Dark map (tap for satellite)';

  @override
  String get mapEvacuateButton => 'EVACUATE';

  @override
  String get locPermissionOffNotice =>
      'Location permission is off, so your position can\'t be shown or attached to an evacuation broadcast.';

  @override
  String get locServicesOffNotice =>
      'Location services are turned off on this device.';

  @override
  String get locUnavailableNotice => 'Your position is unavailable.';

  @override
  String get locWaitingNotice => 'Waiting for a GPS fix…';

  @override
  String get locStatusIdle => 'LOCATION OFF';

  @override
  String get locStatusSearching => 'ACQUIRING GPS…';

  @override
  String get locStatusLive => 'GPS LIVE';

  @override
  String get locStatusServiceOff => 'LOCATION SERVICES OFF';

  @override
  String get locStatusDenied => 'LOCATION PERMISSION DENIED';

  @override
  String get locStatusError => 'LOCATION UNAVAILABLE';

  @override
  String locAccuracy(String m) {
    return 'GPS ±$m m';
  }

  @override
  String get hotspotNone => 'NO LOCATED READINGS YET';

  @override
  String hotspotSummary(int count, String ppm) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count READINGS',
      one: '1 READING',
    );
    return '$_temp0 · 12 H · PEAK $ppm PPM';
  }

  @override
  String hotspotSemantics(String ppm, String status) {
    return '$ppm ppm, $status, tap for details';
  }

  @override
  String get hotspotAgeNow => 'just now';

  @override
  String hotspotAgeMin(int m) {
    return '$m min ago';
  }

  @override
  String hotspotAgeHour(int h) {
    return '$h h ago';
  }

  @override
  String hotspotAgeHourMin(int h, int m) {
    return '$h h $m min ago';
  }

  @override
  String get hotspotCaveat =>
      'Where the scan was taken, not a map of the gas itself.';

  @override
  String hotspotAccuracyShort(String m) {
    return 'GPS ±$m m';
  }

  @override
  String get doseBackToLogs => 'Back to LOGS';

  @override
  String get doseMyExposure => 'MY EXPOSURE';

  @override
  String get doseNoScanYet => 'NO SCAN YET';

  @override
  String doseLastScan(String time) {
    return 'LAST SCAN $time';
  }

  @override
  String get doseScanPrompt => 'Scan your badge to record an exposure reading';
}
