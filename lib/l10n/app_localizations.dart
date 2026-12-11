import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi')
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'H₂S Detector'**
  String get appName;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'RETRY'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'CANCEL'**
  String get cancel;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'BACK'**
  String get back;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'OPEN SETTINGS'**
  String get openSettings;

  /// No description provided for @turnOn.
  ///
  /// In en, this message translates to:
  /// **'TURN ON'**
  String get turnOn;

  /// No description provided for @grantPermission.
  ///
  /// In en, this message translates to:
  /// **'GRANT PERMISSION'**
  String get grantPermission;

  /// No description provided for @calibrate.
  ///
  /// In en, this message translates to:
  /// **'CALIBRATE'**
  String get calibrate;

  /// No description provided for @broadcast.
  ///
  /// In en, this message translates to:
  /// **'BROADCAST'**
  String get broadcast;

  /// No description provided for @allClear.
  ///
  /// In en, this message translates to:
  /// **'ALL CLEAR'**
  String get allClear;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'SAVE'**
  String get save;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'CLOSE'**
  String get close;

  /// No description provided for @navZones.
  ///
  /// In en, this message translates to:
  /// **'ZONES'**
  String get navZones;

  /// No description provided for @navTeam.
  ///
  /// In en, this message translates to:
  /// **'TEAM'**
  String get navTeam;

  /// No description provided for @navLogs.
  ///
  /// In en, this message translates to:
  /// **'LOGS'**
  String get navLogs;

  /// No description provided for @navScan.
  ///
  /// In en, this message translates to:
  /// **'SCAN'**
  String get navScan;

  /// No description provided for @statusSafe.
  ///
  /// In en, this message translates to:
  /// **'SAFE'**
  String get statusSafe;

  /// No description provided for @statusElevated.
  ///
  /// In en, this message translates to:
  /// **'ELEVATED'**
  String get statusElevated;

  /// No description provided for @statusDanger.
  ///
  /// In en, this message translates to:
  /// **'DANGER'**
  String get statusDanger;

  /// No description provided for @statusWarnShort.
  ///
  /// In en, this message translates to:
  /// **'WARN'**
  String get statusWarnShort;

  /// No description provided for @noteSafe.
  ///
  /// In en, this message translates to:
  /// **'Below 1 ppm — within exposure limits'**
  String get noteSafe;

  /// No description provided for @noteWarning.
  ///
  /// In en, this message translates to:
  /// **'Approaching the 10 ppm limit — monitor closely'**
  String get noteWarning;

  /// No description provided for @noteCritical.
  ///
  /// In en, this message translates to:
  /// **'10 ppm limit REACHED — leave the area & report'**
  String get noteCritical;

  /// No description provided for @logsStatusNormal.
  ///
  /// In en, this message translates to:
  /// **'NORMAL / SAFE'**
  String get logsStatusNormal;

  /// No description provided for @logsStatusElevated.
  ///
  /// In en, this message translates to:
  /// **'ELEVATED / WARN'**
  String get logsStatusElevated;

  /// No description provided for @logsStatusCritical.
  ///
  /// In en, this message translates to:
  /// **'CRITICAL / EVAC'**
  String get logsStatusCritical;

  /// No description provided for @noReading.
  ///
  /// In en, this message translates to:
  /// **'NO READING'**
  String get noReading;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'PROFILE'**
  String get profileTitle;

  /// No description provided for @profileTooltip.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTooltip;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'LANGUAGE'**
  String get languageTitle;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Phone language'**
  String get languageSystem;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageHindi.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी (Hindi)'**
  String get languageHindi;

  /// No description provided for @youSuffix.
  ///
  /// In en, this message translates to:
  /// **'YOU'**
  String get youSuffix;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'CHANGE PHOTO'**
  String get changePhoto;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseFromGallery;

  /// No description provided for @photoPending.
  ///
  /// In en, this message translates to:
  /// **'Photo waiting for your supervisor\'s approval. Your team sees your initials until it is approved.'**
  String get photoPending;

  /// No description provided for @photoApproved.
  ///
  /// In en, this message translates to:
  /// **'Photo approved — your team can see it.'**
  String get photoApproved;

  /// No description provided for @photoRejected.
  ///
  /// In en, this message translates to:
  /// **'Your supervisor did not approve this photo. Choose a different one.'**
  String get photoRejected;

  /// No description provided for @photoUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading photo…'**
  String get photoUploading;

  /// No description provided for @photoUploaded.
  ///
  /// In en, this message translates to:
  /// **'Photo sent for approval.'**
  String get photoUploaded;

  /// No description provided for @photoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t upload the photo. Check your internet and try again.'**
  String get photoFailed;

  /// No description provided for @photoNeedsLink.
  ///
  /// In en, this message translates to:
  /// **'Link your worker profile first to add a photo.'**
  String get photoNeedsLink;

  /// No description provided for @nameLockedNote.
  ///
  /// In en, this message translates to:
  /// **'Your name is set by your supervisor and can\'t be changed here.'**
  String get nameLockedNote;

  /// No description provided for @employeeId.
  ///
  /// In en, this message translates to:
  /// **'EMPLOYEE ID'**
  String get employeeId;

  /// No description provided for @notLinkedTitle.
  ///
  /// In en, this message translates to:
  /// **'NOT LINKED TO A WORKER YET'**
  String get notLinkedTitle;

  /// No description provided for @notLinkedBody.
  ///
  /// In en, this message translates to:
  /// **'Ask your supervisor for your claim code and enter it below. Your name will then show to your team.'**
  String get notLinkedBody;

  /// No description provided for @claimCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'CLAIM CODE'**
  String get claimCodeLabel;

  /// No description provided for @linkAction.
  ///
  /// In en, this message translates to:
  /// **'LINK'**
  String get linkAction;

  /// No description provided for @linking.
  ///
  /// In en, this message translates to:
  /// **'Linking…'**
  String get linking;

  /// No description provided for @claimInvalid.
  ///
  /// In en, this message translates to:
  /// **'That code wasn\'t recognised. Check it with your supervisor.'**
  String get claimInvalid;

  /// No description provided for @claimTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in a few minutes.'**
  String get claimTooMany;

  /// No description provided for @claimNoNetwork.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Linking needs the internet.'**
  String get claimNoNetwork;

  /// No description provided for @claimFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t link right now. Try again.'**
  String get claimFailed;

  /// No description provided for @claimSuccess.
  ///
  /// In en, this message translates to:
  /// **'Linked as {name}'**
  String claimSuccess(String name);

  /// No description provided for @profileOfflineNote.
  ///
  /// In en, this message translates to:
  /// **'Offline — showing your last saved profile.'**
  String get profileOfflineNote;

  /// No description provided for @workerFallback.
  ///
  /// In en, this message translates to:
  /// **'Worker'**
  String get workerFallback;

  /// No description provided for @evacDefaultMessage.
  ///
  /// In en, this message translates to:
  /// **'H₂S hazard — evacuate now. Go upwind to your muster point. / H₂S खतरा — तुरंत बाहर निकलें। हवा के विपरीत दिशा में अपने मस्टर पॉइंट पर जाएँ।'**
  String get evacDefaultMessage;

  /// No description provided for @evacConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'BROADCAST EVACUATION?'**
  String get evacConfirmTitle;

  /// No description provided for @evacConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Every worker running this app with a network connection will get an evacuation alarm with your location.\n\nIt does NOT sound site alarms and does NOT reach people without the app. Follow your site emergency procedure as well.'**
  String get evacConfirmBody;

  /// No description provided for @evacBroadcastOk.
  ///
  /// In en, this message translates to:
  /// **'Evacuation order broadcast to all connected workers.'**
  String get evacBroadcastOk;

  /// No description provided for @evacBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'EVACUATION ORDER'**
  String get evacBannerTitle;

  /// No description provided for @evacBannerTitleCount.
  ///
  /// In en, this message translates to:
  /// **'EVACUATION ORDER ({n} ACTIVE)'**
  String evacBannerTitleCount(int n);

  /// No description provided for @evacAllClearButton.
  ///
  /// In en, this message translates to:
  /// **'ALL\nCLEAR'**
  String get evacAllClearButton;

  /// No description provided for @evacIssuedByYou.
  ///
  /// In en, this message translates to:
  /// **'ISSUED BY YOU AT {time}'**
  String evacIssuedByYou(String time);

  /// No description provided for @evacIssuedBy.
  ///
  /// In en, this message translates to:
  /// **'ISSUED BY {who} AT {time}'**
  String evacIssuedBy(String who, String time);

  /// No description provided for @evacSendAllClearTitle.
  ///
  /// In en, this message translates to:
  /// **'SEND ALL CLEAR?'**
  String get evacSendAllClearTitle;

  /// No description provided for @evacSendAllClearBody.
  ///
  /// In en, this message translates to:
  /// **'Only do this once the area has been confirmed safe.'**
  String get evacSendAllClearBody;

  /// No description provided for @msgLowLight.
  ///
  /// In en, this message translates to:
  /// **'⚠ LOW LIGHT — Improve lighting for accurate reading'**
  String get msgLowLight;

  /// No description provided for @msgAnalysisFailed.
  ///
  /// In en, this message translates to:
  /// **'Color analysis failed. Ensure the dosimeter strip is well-lit.'**
  String get msgAnalysisFailed;

  /// No description provided for @msgBaselineRejected.
  ///
  /// In en, this message translates to:
  /// **'This strip doesn\'t look unexposed. Calibrate with a fresh, clean strip in good light.'**
  String get msgBaselineRejected;

  /// No description provided for @msgCameraPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Camera permission denied.\nGrant access in Settings to scan dosimeters.'**
  String get msgCameraPermissionDenied;

  /// No description provided for @msgCameraPermanentlyDenied.
  ///
  /// In en, this message translates to:
  /// **'Camera access permanently denied. Enable it in Settings > H₂S Detector.'**
  String get msgCameraPermanentlyDenied;

  /// No description provided for @msgCameraPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Camera permission is required to scan dosimeter strips.'**
  String get msgCameraPermissionRequired;

  /// No description provided for @msgCameraDeniedInSettings.
  ///
  /// In en, this message translates to:
  /// **'Camera permission denied. Grant access in device Settings.'**
  String get msgCameraDeniedInSettings;

  /// No description provided for @msgNoCameraHardware.
  ///
  /// In en, this message translates to:
  /// **'No camera hardware found on this device.'**
  String get msgNoCameraHardware;

  /// No description provided for @msgCameraError.
  ///
  /// In en, this message translates to:
  /// **'Camera error. Try again.'**
  String get msgCameraError;

  /// No description provided for @msgStorageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Local storage unavailable — reading not queued'**
  String get msgStorageUnavailable;

  /// No description provided for @msgSyncNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync is not set up — readings are stored on this phone.'**
  String get msgSyncNotConfigured;

  /// No description provided for @msgOfflineOwnOnly.
  ///
  /// In en, this message translates to:
  /// **'Offline — showing your readings only'**
  String get msgOfflineOwnOnly;

  /// No description provided for @msgTeamLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load team readings'**
  String get msgTeamLoadFailed;

  /// No description provided for @msgEvacCloudNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Cloud connection not configured — the order was NOT sent.'**
  String get msgEvacCloudNotConfigured;

  /// No description provided for @msgEvacNoNetwork.
  ///
  /// In en, this message translates to:
  /// **'No network connection — the order was NOT sent. Use your radio or site alarm.'**
  String get msgEvacNoNetwork;

  /// No description provided for @msgEvacBroadcastFailed.
  ///
  /// In en, this message translates to:
  /// **'Broadcast failed — the order was NOT sent.'**
  String get msgEvacBroadcastFailed;

  /// No description provided for @msgCloudNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Cloud connection not configured.'**
  String get msgCloudNotConfigured;

  /// No description provided for @msgEvacClearFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not clear the order.'**
  String get msgEvacClearFailed;

  /// No description provided for @msgEvacFeedUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Evacuation feed unavailable.'**
  String get msgEvacFeedUnavailable;

  /// No description provided for @logsTitle.
  ///
  /// In en, this message translates to:
  /// **'H2S GAS DETECTOR'**
  String get logsTitle;

  /// No description provided for @themeToLight.
  ///
  /// In en, this message translates to:
  /// **'Switch to Light Theme'**
  String get themeToLight;

  /// No description provided for @themeToDark.
  ///
  /// In en, this message translates to:
  /// **'Switch to Dark Theme'**
  String get themeToDark;

  /// No description provided for @calibratedChip.
  ///
  /// In en, this message translates to:
  /// **'CALIBRATED'**
  String get calibratedChip;

  /// No description provided for @notCalibratedChip.
  ///
  /// In en, this message translates to:
  /// **'NOT CALIBRATED'**
  String get notCalibratedChip;

  /// No description provided for @colorimetricBadge.
  ///
  /// In en, this message translates to:
  /// **'COLORIMETRIC BADGE'**
  String get colorimetricBadge;

  /// No description provided for @hydrogenSulfide.
  ///
  /// In en, this message translates to:
  /// **'HYDROGEN SULFIDE [H₂S]'**
  String get hydrogenSulfide;

  /// No description provided for @percentOfLimit.
  ///
  /// In en, this message translates to:
  /// **'{pct}% OF LIMIT'**
  String percentOfLimit(String pct);

  /// No description provided for @percentOfLimitNone.
  ///
  /// In en, this message translates to:
  /// **'--% OF LIMIT'**
  String get percentOfLimitNone;

  /// No description provided for @limitLine.
  ///
  /// In en, this message translates to:
  /// **'Limit: 10 ppm'**
  String get limitLine;

  /// No description provided for @exposureLimitBar.
  ///
  /// In en, this message translates to:
  /// **'EXPOSURE LIMIT: 10 PPM'**
  String get exposureLimitBar;

  /// No description provided for @alertFromBar.
  ///
  /// In en, this message translates to:
  /// **'ALERT FROM 1 PPM'**
  String get alertFromBar;

  /// No description provided for @concentrationTrend.
  ///
  /// In en, this message translates to:
  /// **'CONCENTRATION TREND'**
  String get concentrationTrend;

  /// No description provided for @pastTelemetry.
  ///
  /// In en, this message translates to:
  /// **'PAST {tf} TELEMETRY'**
  String pastTelemetry(String tf);

  /// No description provided for @alarmLevel.
  ///
  /// In en, this message translates to:
  /// **'1.00 PPM ALARM LVL 1'**
  String get alarmLevel;

  /// No description provided for @noScansInPast.
  ///
  /// In en, this message translates to:
  /// **'NO SCANS IN PAST {tf}'**
  String noScansInPast(String tf);

  /// No description provided for @latestPpm.
  ///
  /// In en, this message translates to:
  /// **'{value} PPM (LATEST)'**
  String latestPpm(String value);

  /// No description provided for @noScansYet.
  ///
  /// In en, this message translates to:
  /// **'NO SCANS YET'**
  String get noScansYet;

  /// No description provided for @scans12h.
  ///
  /// In en, this message translates to:
  /// **'SCANS (12H)'**
  String get scans12h;

  /// No description provided for @savedOnDevice.
  ///
  /// In en, this message translates to:
  /// **'{count} SAVED ON DEVICE'**
  String savedOnDevice(int count);

  /// No description provided for @peak12h.
  ///
  /// In en, this message translates to:
  /// **'PEAK (12H)'**
  String get peak12h;

  /// No description provided for @noScansShort.
  ///
  /// In en, this message translates to:
  /// **'NO SCANS'**
  String get noScansShort;

  /// No description provided for @limitReached.
  ///
  /// In en, this message translates to:
  /// **'LIMIT REACHED'**
  String get limitReached;

  /// No description provided for @cloudSync.
  ///
  /// In en, this message translates to:
  /// **'CLOUD SYNC'**
  String get cloudSync;

  /// No description provided for @calibrationTile.
  ///
  /// In en, this message translates to:
  /// **'CALIBRATION'**
  String get calibrationTile;

  /// No description provided for @syncUploading.
  ///
  /// In en, this message translates to:
  /// **'UPLOADING'**
  String get syncUploading;

  /// No description provided for @syncQueuedFailed.
  ///
  /// In en, this message translates to:
  /// **'QUEUED · SYNC FAILED'**
  String get syncQueuedFailed;

  /// No description provided for @syncQueuedOffline.
  ///
  /// In en, this message translates to:
  /// **'QUEUED · OFFLINE'**
  String get syncQueuedOffline;

  /// No description provided for @syncQueued.
  ///
  /// In en, this message translates to:
  /// **'QUEUED'**
  String get syncQueued;

  /// No description provided for @syncAllUploaded.
  ///
  /// In en, this message translates to:
  /// **'ALL UPLOADED'**
  String get syncAllUploaded;

  /// No description provided for @calNotCal.
  ///
  /// In en, this message translates to:
  /// **'NOT CAL'**
  String get calNotCal;

  /// No description provided for @calTapToCalibrate.
  ///
  /// In en, this message translates to:
  /// **'TAP TO CALIBRATE'**
  String get calTapToCalibrate;

  /// No description provided for @calOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get calOk;

  /// No description provided for @calValid.
  ///
  /// In en, this message translates to:
  /// **'VALID {h}H {m}M'**
  String calValid(int h, int m);

  /// No description provided for @tf15m.
  ///
  /// In en, this message translates to:
  /// **'15M'**
  String get tf15m;

  /// No description provided for @tf1h.
  ///
  /// In en, this message translates to:
  /// **'1H'**
  String get tf1h;

  /// No description provided for @tf8h.
  ///
  /// In en, this message translates to:
  /// **'8H'**
  String get tf8h;

  /// No description provided for @tf24h.
  ///
  /// In en, this message translates to:
  /// **'24H'**
  String get tf24h;

  /// No description provided for @syncSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get syncSynced;

  /// No description provided for @syncSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncSyncing;

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get syncOffline;

  /// No description provided for @syncOfflineQueued.
  ///
  /// In en, this message translates to:
  /// **'Offline ({count} queued)'**
  String syncOfflineQueued(int count);

  /// No description provided for @syncFailedShort.
  ///
  /// In en, this message translates to:
  /// **'Sync failed. Reading stored locally.'**
  String get syncFailedShort;

  /// No description provided for @scannerCalibrationComplete.
  ///
  /// In en, this message translates to:
  /// **'Calibration complete  •  L*={l}  a*={a}  b*={b}'**
  String scannerCalibrationComplete(String l, String a, String b);

  /// No description provided for @scannerInitializing.
  ///
  /// In en, this message translates to:
  /// **'INITIALIZING CAMERA…'**
  String get scannerInitializing;

  /// No description provided for @scannerCalibrationBanner.
  ///
  /// In en, this message translates to:
  /// **'CALIBRATION MODE — Center an UNEXPOSED strip directly on the CALIBRATE POINT'**
  String get scannerCalibrationBanner;

  /// No description provided for @scannerChipCalibrateFirst.
  ///
  /// In en, this message translates to:
  /// **'CALIBRATE FIRST'**
  String get scannerChipCalibrateFirst;

  /// No description provided for @scannerChipCalibrationMode.
  ///
  /// In en, this message translates to:
  /// **'CALIBRATION MODE'**
  String get scannerChipCalibrationMode;

  /// No description provided for @scannerChipOpticalLink.
  ///
  /// In en, this message translates to:
  /// **'OPTICAL LINK ACTIVE'**
  String get scannerChipOpticalLink;

  /// No description provided for @scannerCaptureCalibration.
  ///
  /// In en, this message translates to:
  /// **'CAPTURE CALIBRATION ZERO'**
  String get scannerCaptureCalibration;

  /// No description provided for @scannerCapture.
  ///
  /// In en, this message translates to:
  /// **'CAPTURE & ANALYZE'**
  String get scannerCapture;

  /// No description provided for @scannerProcessing.
  ///
  /// In en, this message translates to:
  /// **'PROCESSING SAMPLE…'**
  String get scannerProcessing;

  /// No description provided for @scannerCameraAccessRequired.
  ///
  /// In en, this message translates to:
  /// **'CAMERA ACCESS REQUIRED'**
  String get scannerCameraAccessRequired;

  /// No description provided for @scannerCameraPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'Camera permission is needed to photograph\nthe dosimeter strip for H₂S analysis.'**
  String get scannerCameraPermissionBody;

  /// No description provided for @overlayCalibrationTarget.
  ///
  /// In en, this message translates to:
  /// **'CALIBRATION TARGET POINT'**
  String get overlayCalibrationTarget;

  /// No description provided for @overlayCalibratePoint.
  ///
  /// In en, this message translates to:
  /// **'CALIBRATE POINT'**
  String get overlayCalibratePoint;

  /// No description provided for @overlayAlign.
  ///
  /// In en, this message translates to:
  /// **'ALIGN DOSIMETER STRIP WITHIN FRAME'**
  String get overlayAlign;

  /// No description provided for @overlayKeepLit.
  ///
  /// In en, this message translates to:
  /// **'Keep strip illuminated & level'**
  String get overlayKeepLit;

  /// No description provided for @resultNone.
  ///
  /// In en, this message translates to:
  /// **'No result available.'**
  String get resultNone;

  /// No description provided for @resultTitle.
  ///
  /// In en, this message translates to:
  /// **'SCAN RESULT'**
  String get resultTitle;

  /// No description provided for @resultHazard.
  ///
  /// In en, this message translates to:
  /// **'HAZARD CLASSIFICATION'**
  String get resultHazard;

  /// No description provided for @resultDeltaE.
  ///
  /// In en, this message translates to:
  /// **'ΔE COLOR SHIFT'**
  String get resultDeltaE;

  /// No description provided for @resultEstExposure.
  ///
  /// In en, this message translates to:
  /// **'EST. EXPOSURE'**
  String get resultEstExposure;

  /// No description provided for @resultTime.
  ///
  /// In en, this message translates to:
  /// **'TIME'**
  String get resultTime;

  /// No description provided for @resultOfLimit.
  ///
  /// In en, this message translates to:
  /// **'OF 10 PPM LIMIT'**
  String get resultOfLimit;

  /// No description provided for @resultCielab.
  ///
  /// In en, this message translates to:
  /// **'CIELAB SPECTRAL VALUES'**
  String get resultCielab;

  /// No description provided for @resultSave.
  ///
  /// In en, this message translates to:
  /// **'SAVE READING'**
  String get resultSave;

  /// No description provided for @resultDiscard.
  ///
  /// In en, this message translates to:
  /// **'DISCARD'**
  String get resultDiscard;

  /// No description provided for @resultSaved.
  ///
  /// In en, this message translates to:
  /// **'Reading saved & queued for sync'**
  String get resultSaved;

  /// No description provided for @calDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'CALIBRATION REQUIRED'**
  String get calDialogTitle;

  /// No description provided for @calDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Dosimeter strip has not been calibrated yet. To ensure accurate ΔE and H₂S ppm measurements, please calibrate with an unexposed (clean) strip first.'**
  String get calDialogBody;

  /// No description provided for @calDialogWarning.
  ///
  /// In en, this message translates to:
  /// **'Without calibration, ΔE colour shifts cannot be accurately mapped to ppm — readings may be unreliable.'**
  String get calDialogWarning;

  /// No description provided for @teamTitle.
  ///
  /// In en, this message translates to:
  /// **'TEAM SAFETY'**
  String get teamTitle;

  /// No description provided for @teamLast12h.
  ///
  /// In en, this message translates to:
  /// **'LAST 12 H'**
  String get teamLast12h;

  /// No description provided for @teamFilterAll.
  ///
  /// In en, this message translates to:
  /// **'ALL MEMBERS ({n})'**
  String teamFilterAll(int n);

  /// No description provided for @teamFilterWarning.
  ///
  /// In en, this message translates to:
  /// **'WARNING ({n})'**
  String teamFilterWarning(int n);

  /// No description provided for @teamFilterSafe.
  ///
  /// In en, this message translates to:
  /// **'SAFE ({n})'**
  String teamFilterSafe(int n);

  /// No description provided for @teamScannedThisShift.
  ///
  /// In en, this message translates to:
  /// **'SCANNED THIS SHIFT'**
  String get teamScannedThisShift;

  /// No description provided for @teamWorkers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 Worker} other{{count} Workers}}'**
  String teamWorkers(int count);

  /// No description provided for @teamTileSafe.
  ///
  /// In en, this message translates to:
  /// **'Safe'**
  String get teamTileSafe;

  /// No description provided for @teamTileWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get teamTileWarning;

  /// No description provided for @teamTilePeak.
  ///
  /// In en, this message translates to:
  /// **'Peak ppm'**
  String get teamTilePeak;

  /// No description provided for @teamWorkersLatest.
  ///
  /// In en, this message translates to:
  /// **'WORKERS — LATEST SCAN'**
  String get teamWorkersLatest;

  /// No description provided for @teamEmptyCloud.
  ///
  /// In en, this message translates to:
  /// **'No scans in the last 12 hours.\nWorkers appear here once they save a reading.'**
  String get teamEmptyCloud;

  /// No description provided for @teamEmptyLocal.
  ///
  /// In en, this message translates to:
  /// **'No scans in the last 12 hours.\nCloud sync is not configured, so only this device is shown.'**
  String get teamEmptyLocal;

  /// No description provided for @teamThisDeviceOnly.
  ///
  /// In en, this message translates to:
  /// **'THIS DEVICE ONLY'**
  String get teamThisDeviceOnly;

  /// No description provided for @teamOfflineRetry.
  ///
  /// In en, this message translates to:
  /// **'OFFLINE · TAP TO RETRY'**
  String get teamOfflineRetry;

  /// No description provided for @teamLoading.
  ///
  /// In en, this message translates to:
  /// **'LOADING TEAM…'**
  String get teamLoading;

  /// No description provided for @teamUpdated.
  ///
  /// In en, this message translates to:
  /// **'UPDATED {time}'**
  String teamUpdated(String time);

  /// No description provided for @teamMemberYou.
  ///
  /// In en, this message translates to:
  /// **'{name} (YOU)'**
  String teamMemberYou(String name);

  /// No description provided for @teamScanCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 SCAN} other{{count} SCANS}}'**
  String teamScanCount(int count);

  /// No description provided for @teamPeakThisShift.
  ///
  /// In en, this message translates to:
  /// **'Peak {ppm} ppm this shift'**
  String teamPeakThisShift(String ppm);

  /// No description provided for @teamLastScan.
  ///
  /// In en, this message translates to:
  /// **'LAST SCAN {time}'**
  String teamLastScan(String time);

  /// No description provided for @mapEvacIssuedHere.
  ///
  /// In en, this message translates to:
  /// **'Evacuation order issued here'**
  String get mapEvacIssuedHere;

  /// No description provided for @mapRecenter.
  ///
  /// In en, this message translates to:
  /// **'Recenter on my position'**
  String get mapRecenter;

  /// No description provided for @mapZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get mapZoomIn;

  /// No description provided for @mapZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get mapZoomOut;

  /// No description provided for @mapToDark.
  ///
  /// In en, this message translates to:
  /// **'Satellite view (tap for dark map)'**
  String get mapToDark;

  /// No description provided for @mapToSatellite.
  ///
  /// In en, this message translates to:
  /// **'Dark map (tap for satellite)'**
  String get mapToSatellite;

  /// No description provided for @mapEvacuateButton.
  ///
  /// In en, this message translates to:
  /// **'EVACUATE'**
  String get mapEvacuateButton;

  /// No description provided for @locPermissionOffNotice.
  ///
  /// In en, this message translates to:
  /// **'Location permission is off, so your position can\'t be shown or attached to an evacuation broadcast.'**
  String get locPermissionOffNotice;

  /// No description provided for @locServicesOffNotice.
  ///
  /// In en, this message translates to:
  /// **'Location services are turned off on this device.'**
  String get locServicesOffNotice;

  /// No description provided for @locUnavailableNotice.
  ///
  /// In en, this message translates to:
  /// **'Your position is unavailable.'**
  String get locUnavailableNotice;

  /// No description provided for @locWaitingNotice.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a GPS fix…'**
  String get locWaitingNotice;

  /// No description provided for @locStatusIdle.
  ///
  /// In en, this message translates to:
  /// **'LOCATION OFF'**
  String get locStatusIdle;

  /// No description provided for @locStatusSearching.
  ///
  /// In en, this message translates to:
  /// **'ACQUIRING GPS…'**
  String get locStatusSearching;

  /// No description provided for @locStatusLive.
  ///
  /// In en, this message translates to:
  /// **'GPS LIVE'**
  String get locStatusLive;

  /// No description provided for @locStatusServiceOff.
  ///
  /// In en, this message translates to:
  /// **'LOCATION SERVICES OFF'**
  String get locStatusServiceOff;

  /// No description provided for @locStatusDenied.
  ///
  /// In en, this message translates to:
  /// **'LOCATION PERMISSION DENIED'**
  String get locStatusDenied;

  /// No description provided for @locStatusError.
  ///
  /// In en, this message translates to:
  /// **'LOCATION UNAVAILABLE'**
  String get locStatusError;

  /// No description provided for @locAccuracy.
  ///
  /// In en, this message translates to:
  /// **'GPS ±{m} m'**
  String locAccuracy(String m);

  /// No description provided for @hotspotNone.
  ///
  /// In en, this message translates to:
  /// **'NO LOCATED READINGS YET'**
  String get hotspotNone;

  /// No description provided for @hotspotSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 READING} other{{count} READINGS}} · 12 H · PEAK {ppm} PPM'**
  String hotspotSummary(int count, String ppm);

  /// No description provided for @hotspotSemantics.
  ///
  /// In en, this message translates to:
  /// **'{ppm} ppm, {status}, tap for details'**
  String hotspotSemantics(String ppm, String status);

  /// No description provided for @hotspotAgeNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get hotspotAgeNow;

  /// No description provided for @hotspotAgeMin.
  ///
  /// In en, this message translates to:
  /// **'{m} min ago'**
  String hotspotAgeMin(int m);

  /// No description provided for @hotspotAgeHour.
  ///
  /// In en, this message translates to:
  /// **'{h} h ago'**
  String hotspotAgeHour(int h);

  /// No description provided for @hotspotAgeHourMin.
  ///
  /// In en, this message translates to:
  /// **'{h} h {m} min ago'**
  String hotspotAgeHourMin(int h, int m);

  /// No description provided for @hotspotCaveat.
  ///
  /// In en, this message translates to:
  /// **'Where the scan was taken, not a map of the gas itself.'**
  String get hotspotCaveat;

  /// No description provided for @hotspotAccuracyShort.
  ///
  /// In en, this message translates to:
  /// **'GPS ±{m} m'**
  String hotspotAccuracyShort(String m);

  /// No description provided for @doseBackToLogs.
  ///
  /// In en, this message translates to:
  /// **'Back to LOGS'**
  String get doseBackToLogs;

  /// No description provided for @doseMyExposure.
  ///
  /// In en, this message translates to:
  /// **'MY EXPOSURE'**
  String get doseMyExposure;

  /// No description provided for @doseNoScanYet.
  ///
  /// In en, this message translates to:
  /// **'NO SCAN YET'**
  String get doseNoScanYet;

  /// No description provided for @doseLastScan.
  ///
  /// In en, this message translates to:
  /// **'LAST SCAN {time}'**
  String doseLastScan(String time);

  /// No description provided for @doseScanPrompt.
  ///
  /// In en, this message translates to:
  /// **'Scan your badge to record an exposure reading'**
  String get doseScanPrompt;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
