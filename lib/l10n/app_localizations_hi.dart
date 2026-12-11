// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appName => 'H₂S डिटेक्टर';

  @override
  String get retry => 'फिर से कोशिश करें';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get back => 'वापस';

  @override
  String get openSettings => 'सेटिंग्स खोलें';

  @override
  String get turnOn => 'चालू करें';

  @override
  String get grantPermission => 'अनुमति दें';

  @override
  String get calibrate => 'कैलिब्रेट करें';

  @override
  String get broadcast => 'प्रसारित करें';

  @override
  String get allClear => 'सब सुरक्षित';

  @override
  String get save => 'सहेजें';

  @override
  String get close => 'बंद करें';

  @override
  String get navZones => 'क्षेत्र';

  @override
  String get navTeam => 'टीम';

  @override
  String get navLogs => 'रिकॉर्ड';

  @override
  String get navScan => 'स्कैन';

  @override
  String get statusSafe => 'सुरक्षित';

  @override
  String get statusElevated => 'सावधान';

  @override
  String get statusDanger => 'खतरा';

  @override
  String get statusWarnShort => 'सावधान';

  @override
  String get noteSafe => '1 ppm से कम — सुरक्षित सीमा के भीतर';

  @override
  String get noteWarning => '10 ppm सीमा के करीब — ध्यान से निगरानी करें';

  @override
  String get noteCritical =>
      '10 ppm सीमा पूरी हो गई — क्षेत्र छोड़ें और सूचना दें';

  @override
  String get logsStatusNormal => 'सामान्य / सुरक्षित';

  @override
  String get logsStatusElevated => 'बढ़ा हुआ / चेतावनी';

  @override
  String get logsStatusCritical => 'गंभीर / बाहर निकलें';

  @override
  String get noReading => 'कोई रीडिंग नहीं';

  @override
  String get profileTitle => 'प्रोफ़ाइल';

  @override
  String get profileTooltip => 'प्रोफ़ाइल';

  @override
  String get languageTitle => 'भाषा';

  @override
  String get languageSystem => 'फ़ोन की भाषा';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get youSuffix => 'आप';

  @override
  String get changePhoto => 'फ़ोटो बदलें';

  @override
  String get takePhoto => 'फ़ोटो खींचें';

  @override
  String get chooseFromGallery => 'गैलरी से चुनें';

  @override
  String get photoPending =>
      'फ़ोटो आपके सुपरवाइज़र की मंज़ूरी का इंतज़ार कर रही है। मंज़ूरी मिलने तक आपकी टीम को आपके नाम के अक्षर दिखेंगे।';

  @override
  String get photoApproved => 'फ़ोटो मंज़ूर हो गई — आपकी टीम को दिख रही है।';

  @override
  String get photoRejected =>
      'आपके सुपरवाइज़र ने यह फ़ोटो मंज़ूर नहीं की। कोई दूसरी फ़ोटो चुनें।';

  @override
  String get photoUploading => 'फ़ोटो अपलोड हो रही है…';

  @override
  String get photoUploaded => 'फ़ोटो मंज़ूरी के लिए भेज दी गई।';

  @override
  String get photoFailed =>
      'फ़ोटो अपलोड नहीं हो सकी। इंटरनेट जाँचें और फिर कोशिश करें।';

  @override
  String get photoNeedsLink =>
      'फ़ोटो जोड़ने के लिए पहले अपनी कर्मचारी प्रोफ़ाइल जोड़ें।';

  @override
  String get nameLockedNote =>
      'आपका नाम आपके सुपरवाइज़र ने तय किया है, इसे यहाँ नहीं बदला जा सकता।';

  @override
  String get employeeId => 'कर्मचारी आईडी';

  @override
  String get notLinkedTitle => 'अभी किसी कर्मचारी से जुड़ा नहीं है';

  @override
  String get notLinkedBody =>
      'अपने सुपरवाइज़र से क्लेम कोड लें और नीचे डालें। इसके बाद आपका नाम आपकी टीम को दिखेगा।';

  @override
  String get claimCodeLabel => 'क्लेम कोड';

  @override
  String get linkAction => 'जोड़ें';

  @override
  String get linking => 'जोड़ा जा रहा है…';

  @override
  String get claimInvalid => 'यह कोड सही नहीं है। अपने सुपरवाइज़र से जाँच लें।';

  @override
  String get claimTooMany =>
      'बहुत ज़्यादा कोशिशें हो गईं। कुछ मिनट बाद फिर कोशिश करें।';

  @override
  String get claimNoNetwork => 'इंटरनेट नहीं है। जोड़ने के लिए इंटरनेट चाहिए।';

  @override
  String get claimFailed => 'अभी जोड़ा नहीं जा सका। फिर कोशिश करें।';

  @override
  String claimSuccess(String name) {
    return '$name के रूप में जुड़ गया';
  }

  @override
  String get profileOfflineNote =>
      'इंटरनेट नहीं है — आपकी आखिरी सहेजी प्रोफ़ाइल दिख रही है।';

  @override
  String get workerFallback => 'कर्मचारी';

  @override
  String get evacDefaultMessage =>
      'H₂S hazard — evacuate now. Go upwind to your muster point. / H₂S खतरा — तुरंत बाहर निकलें। हवा के विपरीत दिशा में अपने मस्टर पॉइंट पर जाएँ।';

  @override
  String get evacConfirmTitle => 'निकासी का आदेश भेजें?';

  @override
  String get evacConfirmBody =>
      'इस ऐप पर नेटवर्क से जुड़े हर कर्मचारी को आपकी लोकेशन के साथ निकासी अलार्म मिलेगा।\n\nयह साइट के अलार्म नहीं बजाता और जिनके पास ऐप नहीं है उन तक नहीं पहुँचता। साथ में अपनी साइट की आपातकालीन प्रक्रिया भी अपनाएँ।';

  @override
  String get evacBroadcastOk =>
      'निकासी का आदेश सभी जुड़े कर्मचारियों को भेज दिया गया।';

  @override
  String get evacBannerTitle => 'निकासी आदेश';

  @override
  String evacBannerTitleCount(int n) {
    return 'निकासी आदेश ($n चालू)';
  }

  @override
  String get evacAllClearButton => 'सब\nसुरक्षित';

  @override
  String evacIssuedByYou(String time) {
    return 'आपने $time बजे जारी किया';
  }

  @override
  String evacIssuedBy(String who, String time) {
    return '$who ने $time बजे जारी किया';
  }

  @override
  String get evacSendAllClearTitle => '\'सब सुरक्षित\' भेजें?';

  @override
  String get evacSendAllClearBody =>
      'यह तभी करें जब क्षेत्र के सुरक्षित होने की पुष्टि हो गई हो।';

  @override
  String get msgLowLight => '⚠ रोशनी कम है — सही रीडिंग के लिए रोशनी बढ़ाएँ';

  @override
  String get msgAnalysisFailed =>
      'रंग की जाँच नहीं हो सकी। पक्का करें कि डोसीमीटर स्ट्रिप पर अच्छी रोशनी हो।';

  @override
  String get msgBaselineRejected =>
      'यह स्ट्रिप बिना इस्तेमाल वाली नहीं लगती। अच्छी रोशनी में नई, साफ़ स्ट्रिप से कैलिब्रेट करें।';

  @override
  String get msgCameraPermissionDenied =>
      'कैमरे की अनुमति नहीं मिली।\nडोसीमीटर स्कैन करने के लिए सेटिंग्स में अनुमति दें।';

  @override
  String get msgCameraPermanentlyDenied =>
      'कैमरे की अनुमति हमेशा के लिए बंद है। सेटिंग्स > H₂S डिटेक्टर में इसे चालू करें।';

  @override
  String get msgCameraPermissionRequired =>
      'डोसीमीटर स्ट्रिप स्कैन करने के लिए कैमरे की अनुमति ज़रूरी है।';

  @override
  String get msgCameraDeniedInSettings =>
      'कैमरे की अनुमति नहीं मिली। फ़ोन की सेटिंग्स में अनुमति दें।';

  @override
  String get msgNoCameraHardware => 'इस फ़ोन में कैमरा नहीं मिला।';

  @override
  String get msgCameraError => 'कैमरे में गड़बड़ी। फिर कोशिश करें।';

  @override
  String get msgStorageUnavailable =>
      'फ़ोन की मेमोरी उपलब्ध नहीं — रीडिंग कतार में नहीं जुड़ी';

  @override
  String get msgSyncNotConfigured =>
      'क्लाउड सिंक चालू नहीं है — रीडिंग इसी फ़ोन में सहेजी जा रही हैं।';

  @override
  String get msgOfflineOwnOnly =>
      'इंटरनेट नहीं है — सिर्फ़ आपकी रीडिंग दिख रही हैं';

  @override
  String get msgTeamLoadFailed => 'टीम की रीडिंग लोड नहीं हो सकीं';

  @override
  String get msgEvacCloudNotConfigured =>
      'क्लाउड कनेक्शन तय नहीं है — आदेश भेजा नहीं गया।';

  @override
  String get msgEvacNoNetwork =>
      'नेटवर्क नहीं है — आदेश भेजा नहीं गया। अपना रेडियो या साइट का अलार्म इस्तेमाल करें।';

  @override
  String get msgEvacBroadcastFailed => 'प्रसारण विफल — आदेश भेजा नहीं गया।';

  @override
  String get msgCloudNotConfigured => 'क्लाउड कनेक्शन तय नहीं है।';

  @override
  String get msgEvacClearFailed => 'आदेश हटाया नहीं जा सका।';

  @override
  String get msgEvacFeedUnavailable => 'निकासी की सूचनाएँ अभी उपलब्ध नहीं हैं।';

  @override
  String get logsTitle => 'H2S गैस डिटेक्टर';

  @override
  String get themeToLight => 'लाइट थीम पर जाएँ';

  @override
  String get themeToDark => 'डार्क थीम पर जाएँ';

  @override
  String get calibratedChip => 'कैलिब्रेटेड';

  @override
  String get notCalibratedChip => 'कैलिब्रेट नहीं हुआ';

  @override
  String get colorimetricBadge => 'रंग-आधारित बैज';

  @override
  String get hydrogenSulfide => 'हाइड्रोजन सल्फाइड [H₂S]';

  @override
  String percentOfLimit(String pct) {
    return 'सीमा का $pct%';
  }

  @override
  String get percentOfLimitNone => 'सीमा का --%';

  @override
  String get limitLine => 'सीमा: 10 ppm';

  @override
  String get exposureLimitBar => 'एक्सपोज़र सीमा: 10 PPM';

  @override
  String get alertFromBar => '1 PPM से चेतावनी';

  @override
  String get concentrationTrend => 'सांद्रता का रुझान';

  @override
  String pastTelemetry(String tf) {
    return 'पिछले $tf का डेटा';
  }

  @override
  String get alarmLevel => '1.00 PPM अलार्म स्तर 1';

  @override
  String noScansInPast(String tf) {
    return 'पिछले $tf में कोई स्कैन नहीं';
  }

  @override
  String latestPpm(String value) {
    return '$value PPM (नवीनतम)';
  }

  @override
  String get noScansYet => 'अभी तक कोई स्कैन नहीं';

  @override
  String get scans12h => 'स्कैन (12 घं)';

  @override
  String savedOnDevice(int count) {
    return 'फ़ोन में $count सहेजे गए';
  }

  @override
  String get peak12h => 'उच्चतम (12 घं)';

  @override
  String get noScansShort => 'कोई स्कैन नहीं';

  @override
  String get limitReached => 'सीमा पूरी हो गई';

  @override
  String get cloudSync => 'क्लाउड सिंक';

  @override
  String get calibrationTile => 'कैलिब्रेशन';

  @override
  String get syncUploading => 'अपलोड हो रहा है';

  @override
  String get syncQueuedFailed => 'कतार में · सिंक विफल';

  @override
  String get syncQueuedOffline => 'कतार में · ऑफ़लाइन';

  @override
  String get syncQueued => 'कतार में';

  @override
  String get syncAllUploaded => 'सब अपलोड हो गया';

  @override
  String get calNotCal => 'कैलिब्रेट नहीं';

  @override
  String get calTapToCalibrate => 'कैलिब्रेट करने के लिए दबाएँ';

  @override
  String get calOk => 'ठीक';

  @override
  String calValid(int h, int m) {
    return '$h घं $m मि मान्य';
  }

  @override
  String get tf15m => '15 मि';

  @override
  String get tf1h => '1 घं';

  @override
  String get tf8h => '8 घं';

  @override
  String get tf24h => '24 घं';

  @override
  String get syncSynced => 'सिंक हो गया';

  @override
  String get syncSyncing => 'सिंक हो रहा है…';

  @override
  String get syncOffline => 'ऑफ़लाइन';

  @override
  String syncOfflineQueued(int count) {
    return 'ऑफ़लाइन ($count कतार में)';
  }

  @override
  String get syncFailedShort => 'सिंक विफल रहा। रीडिंग फ़ोन में सहेजी गई है।';

  @override
  String scannerCalibrationComplete(String l, String a, String b) {
    return 'कैलिब्रेशन पूरा  •  L*=$l  a*=$a  b*=$b';
  }

  @override
  String get scannerInitializing => 'कैमरा शुरू हो रहा है…';

  @override
  String get scannerCalibrationBanner =>
      'कैलिब्रेशन मोड — बिना इस्तेमाल वाली स्ट्रिप को सीधे कैलिब्रेट बिंदु पर रखें';

  @override
  String get scannerChipCalibrateFirst => 'पहले कैलिब्रेट करें';

  @override
  String get scannerChipCalibrationMode => 'कैलिब्रेशन मोड';

  @override
  String get scannerChipOpticalLink => 'ऑप्टिकल लिंक चालू';

  @override
  String get scannerCaptureCalibration => 'कैलिब्रेशन ज़ीरो लें';

  @override
  String get scannerCapture => 'फ़ोटो लें और जाँचें';

  @override
  String get scannerProcessing => 'नमूने की जाँच हो रही है…';

  @override
  String get scannerCameraAccessRequired => 'कैमरे की अनुमति ज़रूरी है';

  @override
  String get scannerCameraPermissionBody =>
      'H₂S की जाँच के लिए डोसीमीटर स्ट्रिप की\nफ़ोटो लेने हेतु कैमरे की अनुमति चाहिए।';

  @override
  String get overlayCalibrationTarget => 'कैलिब्रेशन लक्ष्य बिंदु';

  @override
  String get overlayCalibratePoint => 'कैलिब्रेट बिंदु';

  @override
  String get overlayAlign => 'डोसीमीटर स्ट्रिप को फ़्रेम के भीतर रखें';

  @override
  String get overlayKeepLit => 'स्ट्रिप पर रोशनी रखें और उसे सीधा रखें';

  @override
  String get resultNone => 'कोई नतीजा उपलब्ध नहीं।';

  @override
  String get resultTitle => 'स्कैन का नतीजा';

  @override
  String get resultHazard => 'ख़तरे का वर्गीकरण';

  @override
  String get resultDeltaE => 'ΔE रंग बदलाव';

  @override
  String get resultEstExposure => 'अनुमानित एक्सपोज़र';

  @override
  String get resultTime => 'समय';

  @override
  String get resultOfLimit => '10 PPM सीमा का';

  @override
  String get resultCielab => 'CIELAB वर्णक्रम मान';

  @override
  String get resultSave => 'रीडिंग सहेजें';

  @override
  String get resultDiscard => 'हटाएँ';

  @override
  String get resultSaved => 'रीडिंग सहेजी गई और सिंक के लिए कतार में है';

  @override
  String get calDialogTitle => 'कैलिब्रेशन ज़रूरी है';

  @override
  String get calDialogBody =>
      'डोसीमीटर स्ट्रिप अभी कैलिब्रेट नहीं हुई है। सही ΔE और H₂S ppm माप के लिए पहले बिना इस्तेमाल वाली (साफ़) स्ट्रिप से कैलिब्रेट करें।';

  @override
  String get calDialogWarning =>
      'कैलिब्रेशन के बिना ΔE रंग-बदलाव को सही ppm में नहीं बदला जा सकता — रीडिंग भरोसेमंद नहीं हो सकती।';

  @override
  String get teamTitle => 'टीम की सुरक्षा';

  @override
  String get teamLast12h => 'पिछले 12 घंटे';

  @override
  String teamFilterAll(int n) {
    return 'सभी सदस्य ($n)';
  }

  @override
  String teamFilterWarning(int n) {
    return 'चेतावनी ($n)';
  }

  @override
  String teamFilterSafe(int n) {
    return 'सुरक्षित ($n)';
  }

  @override
  String get teamScannedThisShift => 'इस शिफ्ट में स्कैन किया';

  @override
  String teamWorkers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count कर्मचारी',
    );
    return '$_temp0';
  }

  @override
  String get teamTileSafe => 'सुरक्षित';

  @override
  String get teamTileWarning => 'चेतावनी';

  @override
  String get teamTilePeak => 'उच्चतम ppm';

  @override
  String get teamWorkersLatest => 'कर्मचारी — आखिरी स्कैन';

  @override
  String get teamEmptyCloud =>
      'पिछले 12 घंटे में कोई स्कैन नहीं।\nकर्मचारी रीडिंग सहेजते ही यहाँ दिखेंगे।';

  @override
  String get teamEmptyLocal =>
      'पिछले 12 घंटे में कोई स्कैन नहीं।\nक्लाउड सिंक चालू नहीं है, इसलिए सिर्फ़ यही फ़ोन दिख रहा है।';

  @override
  String get teamThisDeviceOnly => 'सिर्फ़ यह फ़ोन';

  @override
  String get teamOfflineRetry => 'ऑफ़लाइन · फिर कोशिश के लिए दबाएँ';

  @override
  String get teamLoading => 'टीम लोड हो रही है…';

  @override
  String teamUpdated(String time) {
    return '$time पर अपडेट हुआ';
  }

  @override
  String teamMemberYou(String name) {
    return '$name (आप)';
  }

  @override
  String teamScanCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count स्कैन',
    );
    return '$_temp0';
  }

  @override
  String teamPeakThisShift(String ppm) {
    return 'इस शिफ्ट में उच्चतम $ppm ppm';
  }

  @override
  String teamLastScan(String time) {
    return 'आखिरी स्कैन $time';
  }

  @override
  String get mapEvacIssuedHere => 'यहाँ से निकासी आदेश जारी हुआ';

  @override
  String get mapRecenter => 'मेरी जगह पर लौटें';

  @override
  String get mapZoomIn => 'ज़ूम बढ़ाएँ';

  @override
  String get mapZoomOut => 'ज़ूम घटाएँ';

  @override
  String get mapToDark => 'सैटेलाइट व्यू (डार्क मैप के लिए दबाएँ)';

  @override
  String get mapToSatellite => 'डार्क मैप (सैटेलाइट के लिए दबाएँ)';

  @override
  String get mapEvacuateButton => 'बाहर निकलें';

  @override
  String get locPermissionOffNotice =>
      'लोकेशन की अनुमति बंद है, इसलिए आपकी जगह दिखाई नहीं जा सकती और निकासी आदेश के साथ भेजी भी नहीं जा सकती।';

  @override
  String get locServicesOffNotice => 'इस फ़ोन में लोकेशन सेवा बंद है।';

  @override
  String get locUnavailableNotice => 'आपकी जगह का पता नहीं चल रहा।';

  @override
  String get locWaitingNotice => 'GPS का इंतज़ार है…';

  @override
  String get locStatusIdle => 'लोकेशन बंद';

  @override
  String get locStatusSearching => 'GPS खोज रहे हैं…';

  @override
  String get locStatusLive => 'GPS चालू';

  @override
  String get locStatusServiceOff => 'लोकेशन सेवा बंद';

  @override
  String get locStatusDenied => 'लोकेशन की अनुमति नहीं';

  @override
  String get locStatusError => 'लोकेशन उपलब्ध नहीं';

  @override
  String locAccuracy(String m) {
    return 'GPS ±$m मी';
  }

  @override
  String get hotspotNone => 'अभी कोई लोकेशन वाली रीडिंग नहीं';

  @override
  String hotspotSummary(int count, String ppm) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count रीडिंग',
    );
    return '$_temp0 · 12 घं · उच्चतम $ppm PPM';
  }

  @override
  String hotspotSemantics(String ppm, String status) {
    return '$ppm ppm, $status, ब्योरे के लिए दबाएँ';
  }

  @override
  String get hotspotAgeNow => 'अभी';

  @override
  String hotspotAgeMin(int m) {
    return '$m मिनट पहले';
  }

  @override
  String hotspotAgeHour(int h) {
    return '$h घंटे पहले';
  }

  @override
  String hotspotAgeHourMin(int h, int m) {
    return '$h घंटे $m मिनट पहले';
  }

  @override
  String get hotspotCaveat => 'यह स्कैन की जगह है, गैस का नक्शा नहीं।';

  @override
  String hotspotAccuracyShort(String m) {
    return 'GPS ±$m मी';
  }

  @override
  String get doseBackToLogs => 'रिकॉर्ड पर वापस';

  @override
  String get doseMyExposure => 'मेरा एक्सपोज़र';

  @override
  String get doseNoScanYet => 'अभी तक कोई स्कैन नहीं';

  @override
  String doseLastScan(String time) {
    return 'आखिरी स्कैन $time';
  }

  @override
  String get doseScanPrompt =>
      'एक्सपोज़र रीडिंग दर्ज करने के लिए अपना बैज स्कैन करें';
}
