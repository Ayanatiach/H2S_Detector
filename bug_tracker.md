# H₂S Detector — Bug Tracker

Full-app audit: 2026-11-30 · Open items resolved 2026-12-01 · Scope: `lib/`, `test/`, Android/iOS config, Supabase, README

**Status legend:** ✅ Fixed · ⏳ Fixed in the app, waiting for the Supabase migration to be applied · 🔶 Open · 🔍 Needs on-device verification

> ✅ **Compiled and tested** on 2026-12-01 with Flutter 3.50.1 / Dart 3.14.0, after resolving the OPEN items:
> - `flutter analyze`: no issues.
> - `flutter test`: 46 passed, 1 skipped (the opt-in live Supabase test). Each test file also passes on its own.
> - `flutter build ios --simulator --debug`: builds.
>
> ✅ **Release build pass (2026-12-12), v1.0.0:** `flutter build apk --release` (Android SDK 36, AGP 9.1.1) and `flutter build ios --release --no-codesign` both build; the APK is signed with the release key; the iOS app launches in the simulator. Two Android-only bugs surfaced (BUG-028, BUG-029).
>
> ✅ **v1.1.0 (2026-12-12): team exposure hotspots on the map.** Readings now carry `latitude`, `longitude` and `accuracy_m` (migration [`20261212120000_reading_locations.sql`](supabase/migrations/20261212120000_reading_locations.sql), applied; nullable, so v1.0.0 clients and old rows keep working). 61 tests pass (15 new in `test/hotspot_test.dart`), `flutter analyze` is clean. Found while testing it: with no GPS fix the centred "waiting for GPS / permission off" notice sat on top of the map and the camera stayed on the whole world, which would have hidden every hotspot; fixed (the notice moves into the legend, the camera frames the hotspots). New limitations: [OPEN-20](#open-20), [OPEN-21](#open-21).
>
> ✅ **Migration applied** to the live project: [`supabase/migrations/20261201120000_auth_rls_and_evacuations.sql`](supabase/migrations/20261201120000_auth_rls_and_evacuations.sql) (security advisor: no issues). *Allow anonymous sign-ins* must be enabled in the dashboard or cloud sync, TEAM and EVACUATE report an error (nothing is faked).
>
> **Not covered:** on-device behaviour (real camera, real colour readings, permission prompts on a physical iPhone and Android phone). Use the [device checklist](#verification-checklist).

## Summary

| ID | Sev. | Area | Title | Status |
|---|---|---|---|---|
| [BUG-001](#bug-001) | Critical | Sync | Readings are never uploaded to Supabase | ✅ |
| [BUG-002](#bug-002) | Critical | Scanner | Failed scan re-shows / saves the *previous* result, incl. as calibration | ✅ |
| [BUG-003](#bug-003) | Critical | LOGS | Home screen shows a fake "0.08 PPM — NORMAL / SAFE" before any scan | ✅ |
| [BUG-004](#bug-004) | High | LOGS | Trend chart is a hard-coded drawing; timeframe filter does nothing | ✅ |
| [BUG-005](#bug-005) | High | Vision | Documented low-light guard is never invoked | ✅ |
| [BUG-006](#bug-006) | High | Vision | Sampled pixels don't match the on-screen targeting frame | ✅ |
| [BUG-007](#bug-007) | High | Scanner | Camera preview is stretched on modern tall phones | ✅ |
| [BUG-008](#bug-008) | High | Scanner | Camera never released; re-entering opens a second controller | ✅ |
| [BUG-009](#bug-009) | High | Scanner | No app-lifecycle handling for the camera | ✅ |
| [BUG-010](#bug-010) | High | Tests | `flutter test` writes to the live production database | ✅ |
| [BUG-011](#bug-011) | Medium | Sync | Connectivity unknown at startup → app assumes offline | ✅ |
| [BUG-012](#bug-012) | Medium | Scanner | Leaving the scanner unlocks landscape for the whole app | ✅ |
| [BUG-013](#bug-013) | Medium | Scanner | Image analysis blocks the UI thread for seconds | ✅ |
| [BUG-014](#bug-014) | Medium | Result | SAVE can be triggered repeatedly → duplicate readings | ✅ |
| [BUG-015](#bug-015) | Medium | Calibration | 12-hour calibration expiry only checked at app start | ✅ |
| [BUG-016](#bug-016) | Medium | Team | CRITICAL workers are labelled "ELEVATED" | ✅ |
| [BUG-017](#bug-017) | Medium | Map | Evacuation banner names the wrong zone | ✅ |
| [BUG-018](#bug-018) | Medium | Tests | Two calibration widget tests look for text that doesn't exist | ✅ |
| [BUG-019](#bug-019) | Low | Map | Your own badge opens the wrong zone card | ✅ |
| [BUG-020](#bug-020) | Low | Scanner | Unsupported focus/exposure mode takes the camera down | ✅ |
| [BUG-021](#bug-021) | Low | Scanner | Zoom chip colour / zoom range go stale | ✅ |
| [BUG-022](#bug-022) | Low | Math | `deltaEFromPpm` is non-monotonic between 0.9 and 1.0 ppm | ✅ |
| [BUG-023](#bug-023) | Low | UI | ΔE gauge doesn't repaint when its scale changes | ✅ |
| [BUG-024](#bug-024) | Low | Calibration | Baseline load can crash without storage or overwrite a fresh calibration | ✅ |
| [BUG-025](#bug-025) | Medium | Tests | Calibration widget tests hang 10 min unless another group runs first | ✅ |
| [BUG-026](#bug-026) | Critical | Build | App doesn't compile after the `material_ui` migration | ✅ |
| [BUG-027](#bug-027) | Medium | Sync | Uploaded timestamps had no timezone (shifted by the phone's UTC offset) | ✅ |
| [BUG-028](#bug-028) | Critical | Build | Android release build fails: AGP 9.1.0 is below Flutter's minimum | ✅ |
| [BUG-029](#bug-029) | Low | Android | APK requested microphone and storage permissions it never uses | ✅ |
| [OPEN-01](#open-01) | Critical | Map | "BROADCAST ORDER" evacuation alerted nobody | ✅ |
| [OPEN-02](#open-02) | High | Map / Team / LOGS | Simulated data presented as live telemetry | ✅ |
| [OPEN-03](#open-03) | High | Backend | No auth; anyone with the key could read and overwrite all readings | ✅ |
| [OPEN-04](#open-04) | High | Calibration | Any strip was accepted as the "unexposed" baseline | ✅ |
| [OPEN-05](#open-05) | High | Vision | Auto exposure / white balance drift between calibration and scan | 🔶 |
| [OPEN-06](#open-06) | Medium | Domain | 10 ppm vs 20 ppm limits used inconsistently | ✅ |
| [OPEN-07](#open-07) | Medium | Data | Reading history lost on app restart | ✅ |
| [OPEN-08](#open-08) | Medium | Map | Location requested at launch but not used | ✅ |
| [OPEN-09](#open-09) | Medium | Sync | Sync status not shown in the live UI | ✅ |
| [OPEN-10](#open-10) | Low | Code health | Unreachable screens and a duplicate vision pipeline | ✅ |
| [OPEN-11](#open-11) | Low | Map | Map tile attribution missing | ✅ |
| [OPEN-12](#open-12) | Low | UI | Light theme only partially applied | ✅ |
| [OPEN-13](#open-13) | Low | Android | Release build signed with the debug key | ✅ |
| [OPEN-14](#open-14) | High | iOS | `permission_handler` may report camera as denied on iOS | 🔍 |
| [OPEN-15](#open-15) | Low | Team | "Shift dose ppm·h" was a moving average | ✅ |
| [OPEN-16](#open-16) | Low | Docs | README described an uncalibrated fallback the app blocks | ✅ |
| [OPEN-17](#open-17) | Low | Performance | Full-resolution capture decoded to average a small patch | ✅ |
| [OPEN-18](#open-18) | Medium | Backend | Any app session can broadcast or see evacuation orders | 🔶 |
| [OPEN-19](#open-19) | Low | Data | Reinstalling the app starts a new identity (fixed for workers who link a profile) | ✅/🔶 |
| [OPEN-20](#open-20) | Medium | Privacy | Teammates see where each worker scanned, for 12 hours | 🔶 |
| [OPEN-21](#open-21) | Medium | Map | A hotspot is where the worker stood, not where the gas is; GPS accuracy varies | 🔶 |
| [OPEN-22](#open-22) | Medium | i18n | Hindi translations are unreviewed by a native speaker | 🔶 |
| [OPEN-23](#open-23) | Medium | Backend | Profile limits: leaked claim codes, dashboard-only photo review, no site scoping | 🔶 |

---

## Fixed

### BUG-001
**Readings are never uploaded to Supabase** · Critical · ✅

- **Where:** [lib/providers/sync_provider.dart](lib/providers/sync_provider.dart), [lib/main.dart](lib/main.dart)
- **Problem:** `SyncNotifier._flushQueue()` returns immediately when `_supabase == null`, and `attachSupabase()` was never called anywhere. Every reading sat in the local queue forever. `onConnectivityRestored()` was also never wired, so nothing flushed on reconnect. Because the status stayed `idle`, the indicator logic showed **"Synced"**.
- **Fix:** The notifier now binds to `Supabase.instance.client`, listens to `isOnlineProvider` (firing immediately) to flush whenever the device is online, and is started in `main()` so last session's queue uploads at launch. If Supabase isn't configured, status is `failed` with "Cloud sync not configured", not "Synced". Concurrent flushes are guarded, the upload no longer blocks the SAVE button, and synced readings update their `synced` flag in history.

### BUG-002
**Failed scan re-shows / saves the previous result** · Critical · ✅

- **Where:** [lib/providers/scan_provider.dart](lib/providers/scan_provider.dart), [lib/features/scanner/scanner_screen.dart](lib/features/scanner/scanner_screen.dart)
- **Problem:** On error, `analyzeCapture` kept the old `latestResult`. The scanner then (a) opened the result screen with the **previous** reading as if it were new, or (b) in calibration mode, **stored the previous reading's LAB as the new baseline**. The error itself was never shown.
- **Fix:** The result is cleared when analysis starts. On failure the scanner shows the error (e.g. low light) and changes nothing. The calibration capture is cleared after it is stored so it can't linger as a "reading".

### BUG-003
**Fake reading on the home screen** · Critical · ✅

- **Where:** [lib/features/dashboard/views/gas_detector_graph_screen.dart](lib/features/dashboard/views/gas_detector_graph_screen.dart)
- **Problem:** The LOGS tab (the app's start screen) defaulted to `0.08 ppm` and "NORMAL / SAFE" when no scan had been taken. A worker could read that as a real all-clear. The "% OSHA PEL" badge was also always green, even at 100 %.
- **Fix:** It now shows `--`, "NO READING" and `--% OSHA PEL` until a scan exists. The PEL badge goes green / amber / red with the value.

### BUG-004
**Trend chart is a hard-coded drawing** · High · ✅

- **Where:** [lib/features/dashboard/views/gas_detector_graph_screen.dart](lib/features/dashboard/views/gas_detector_graph_screen.dart) (`_TrendGraphPainter`)
- **Problem:**
  - The curve was five fixed points; only the end-point moved with the latest ppm.
  - 15M / 1H / 8H / 24H changed only the caption.
  - Time labels were fixed at 14:00–15:00.
  - The "1.00 PPM ALARM" line was drawn where ~2 ppm would plot.
  - The value was labelled "(LIVE)" although it is a one-off scan.
- **Fix:** The chart plots the session's actual scans inside the selected window. Labels show real times, the alarm line sits at 1 ppm on a scale with headroom, and dots are coloured by status. An empty window says "NO SCANS IN PAST …" and the pill reads "(LATEST)".

### BUG-005
**Low-light guard never runs** · High · ✅

- **Where:** [lib/providers/scan_provider.dart](lib/providers/scan_provider.dart), [lib/core/vision/lighting_analyzer.dart](lib/core/vision/lighting_analyzer.dart)
- **Problem:** The README promises a BT.601 low-light check, but `LightingAnalyzer` and `AppStrings.lowLightWarning` were never called. Dark captures were accepted. That includes calibration, where a dark baseline makes real exposure look closer to "clean".
- **Fix:** Every capture's luminance is checked on a downscaled copy. Frames below `minAcceptableLuminance` are rejected with the LOW LIGHT message. The README now describes this per-capture check, not a per-preview-frame banner.

### BUG-006
**Sampled pixels don't match the on-screen frame** · High · ✅

- **Where:** [lib/core/vision/color_extractor.dart](lib/core/vision/color_extractor.dart), [lib/features/scanner/scanner_overlay.dart](lib/features/scanner/scanner_overlay.dart)
- **Problem:** The overlay drew a 72 %-wide × 22 %-tall frame shifted 4 % **above** centre and told the worker to centre the strip on its calibrate point. The engine averaged the central 35 % × 35 % of the image. On a tall phone that region is narrower and much taller than the frame, so background above and below the strip was mixed into ΔE.
- **Fix:** The ROI is now a centred square, 20 % of the image's short side. That fits inside the frame on common aspect ratios and isn't affected by EXIF-rotated JPEGs. The overlay frame is centred, so the calibrate point is where the pixels are sampled. README updated.

### BUG-007
**Stretched camera preview** · High · ✅

- **Where:** `_buildCameraPreview` in [lib/features/scanner/scanner_screen.dart](lib/features/scanner/scanner_screen.dart)
- **Problem:** On any phone taller than 4:3, the preview box was sized to the screen ratio. That forced tight constraints on `CameraPreview`, stretching the image about 1.6× vertically, so strip alignment was off.
- **Fix:** The preview gets its natural size (`width × aspectRatio`), and `BoxFit.cover` fills the screen.

### BUG-008
**Camera never released / leaked controllers** · High · ✅

- **Where:** [lib/providers/camera_provider.dart](lib/providers/camera_provider.dart)
- **Problem:** `cameraProvider` was global and the scanner never released it. The camera stayed open after leaving the scanner (privacy indicator on, battery drain). Re-opening the scanner created a second `CameraController` without disposing the first, which fails with "camera in use" on many Android devices.
- **Fix:** The provider is now `autoDispose`. `initialize()` disposes any previous controller first and clears state before disposal, so a disposed controller is never rendered. A session counter stops an overtaken initialisation from publishing a released controller.

### BUG-009
**No app-lifecycle handling for the camera** · High · ✅

- **Where:** [lib/features/scanner/scanner_screen.dart](lib/features/scanner/scanner_screen.dart)
- **Problem:** The camera plugin requires releasing the controller when the app goes inactive and re-creating it on resume. Without that, the preview freezes or errors after backgrounding.
- **Fix:** A `WidgetsBindingObserver` releases a running camera on inactive/paused and re-initialises it on resume. It skips the permission-prompt case, where the app also goes inactive.

### BUG-010
**Test suite writes to production** · High · ✅

- **Where:** [test/app_functional_test.dart](test/app_functional_test.dart), group 4
- **Problem:** Every `flutter test` upserted a fixed-UUID row into the live `dosimeter_logs` table. It is only cleaned up if a secret key is exported, and the test fails offline.
- **Fix:** The group is skipped unless `RUN_LIVE_SUPABASE_TESTS=1` is set.

### BUG-011
**Connectivity unknown at startup** · Medium · ✅

- **Where:** `connectivityProvider` in [lib/providers/sync_provider.dart](lib/providers/sync_provider.dart)
- **Problem:** The provider only used `onConnectivityChanged`, which doesn't guarantee an initial event. The app treated itself as offline until the network changed.
- **Fix:** It emits `checkConnectivity()` first, then the change stream.

### BUG-012
**Landscape unlocked app-wide** · Medium · ✅

- **Where:** `ScannerScreen.dispose` in [lib/features/scanner/scanner_screen.dart](lib/features/scanner/scanner_screen.dart)
- **Problem:** Leaving the scanner restored `DeviceOrientation.values`, overriding the portrait lock in `main.dart`.
- **Fix:** It restores portrait up/down.

### BUG-013
**Analysis blocks the UI thread** · Medium · ✅

- **Where:** [lib/providers/scan_provider.dart](lib/providers/scan_provider.dart)
- **Problem:** A full-resolution JPEG (`ResolutionPreset.max`) was decoded in pure Dart on the main isolate. The UI, including the "processing" spinner, froze for seconds.
- **Fix:** Decode, ROI sampling and the lighting check run through `compute()`.

### BUG-014
**Duplicate saves** · Medium · ✅

- **Where:** [lib/features/scanner/scan_result_screen.dart](lib/features/scanner/scan_result_screen.dart), [lib/widgets/industrial_button.dart](lib/widgets/industrial_button.dart), [lib/providers/readings_provider.dart](lib/providers/readings_provider.dart)
- **Problem:** SAVE stayed tappable while the save was awaited, adding and enqueueing the same reading several times and skewing shift stats. `IndustrialButton` also still fired `onPressed` while `isLoading` was true.
- **Fix:** A saving guard and spinner on the button, DISCARD disabled during the save, loading buttons ignore taps, and history ignores duplicate ids.

### BUG-015
**Calibration expiry only checked at app start** · Medium · ✅

- **Where:** [lib/providers/baseline_provider.dart](lib/providers/baseline_provider.dart), [lib/features/shell/main_shell.dart](lib/features/shell/main_shell.dart), [lib/features/scanner/scanner_screen.dart](lib/features/scanner/scanner_screen.dart)
- **Problem:** The 12-hour "new shift, recalibrate" rule ran only in `_load()`. An app left open across shifts kept the old baseline. The LOGS calibration tile also showed a fixed "99.2 % — CALIBRATED TODAY".
- **Fix:** Added `BaselineState.isExpired` and `expireIfStale()`, checked when opening the scanner and before each capture. The tile shows the calibration time and remaining validity.

### BUG-016
**CRITICAL shown as "ELEVATED"** · Medium · ✅

- **Where:** `TeamMember.statusLabel` in [lib/features/team/models/team_member.dart](lib/features/team/models/team_member.dart)
- **Problem:** Critical mapped to "ELEVATED", which is the app's label for the warning tier, so a ceiling breach was understated.
- **Fix:** Critical now reads "DANGER".

### BUG-017
**Evacuation banner names the wrong zone** · Medium · ✅

- **Where:** [lib/features/map/views/facility_map.dart](lib/features/map/views/facility_map.dart)
- **Problem:** The banner used `selectedZone`, so tapping another sector relabelled the active evacuation.
- **Fix:** It looks up `evacuatedZoneId`.

### BUG-018
**Widget tests look for text that doesn't exist** · Medium · ✅

- **Where:** [test/app_functional_test.dart](test/app_functional_test.dart), both dashboard calibration tests
- **Problem:** The tests searched for `'Back'` / `'Calibrate'`, but the dialog renders `'BACK'` / `'CALIBRATE'`.
- **Fix:** The expectations now match the UI.

### BUG-019
**Own badge opens the wrong zone** · Low · ✅

- **Where:** [lib/features/map/providers/facility_map_provider.dart](lib/features/map/providers/facility_map_provider.dart), [lib/features/map/views/facility_map.dart](lib/features/map/views/facility_map.dart)
- **Problem:** The current worker was hard-coded to `zone_03` while positioned inside zone 02's polygon. A badge with no zone fell back to zone 1.
- **Fix:** Each badge's zone is derived from the polygon that contains it. A badge outside every zone clears the selection.

### BUG-020
**Unsupported focus/exposure mode kills the camera** · Low · ✅

- **Where:** [lib/providers/camera_provider.dart](lib/providers/camera_provider.dart)
- **Problem:** If `setFocusMode` / `setExposureMode` threw, the whole initialisation failed even though the camera worked.
- **Fix:** Those calls are now best-effort.

### BUG-021
**Zoom UI goes stale** · Low · ✅

- **Where:** [lib/features/scanner/scanner_screen.dart](lib/features/scanner/scanner_screen.dart)
- **Problem:** The zoom chip colour followed `widget.isCalibrationMode`, the mode the screen opened with, not the live mode. The zoom range was never re-read after the camera re-initialised.
- **Fix:** Both are fixed.

### BUG-022
**`deltaEFromPpm` non-monotonic** · Low · ✅

- **Where:** [lib/core/constants/exposure_thresholds.dart](lib/core/constants/exposure_thresholds.dart)
- **Problem:** For 0.9 ≤ ppm < 1.0 (a gap the forward curve never produces), the inverse returned ΔE slightly below 5, dropping below the value returned just under 0.9.
- **Fix:** That gap snaps to ΔE = 5.0.

### BUG-023
**ΔE gauge doesn't repaint on rescale** · Low · ✅

- **Where:** `_ArcPainter.shouldRepaint` in [lib/widgets/delta_e_meter.dart](lib/widgets/delta_e_meter.dart)
- **Problem:** `shouldRepaint` ignored `maxValue`.
- **Fix:** It now compares it.

### BUG-024
**Baseline load crash / race** · Low · ✅

- **Where:** [lib/providers/baseline_provider.dart](lib/providers/baseline_provider.dart)
- **Problem:** `_load()` threw if `SharedPreferences` was unavailable. A slow load could also overwrite a calibration made moments earlier.
- **Fix:** Load errors are caught, and the load is skipped once the user has calibrated or reset.

### BUG-025
**Calibration widget tests depend on test order** · Medium · ✅

- **Where:** [test/app_functional_test.dart](test/app_functional_test.dart), group 5
- **Problem:** Group 5 never installed a `SharedPreferences` mock; it relied on group 3 having done so earlier in the same run. Running group 5 on its own (e.g. `--plain-name`, or an IDE "run test") made "Calibrated worker sees calibrated status…" wait on `SharedPreferences` until the 10-minute test timeout.
- **Fix:** Group 5 sets fresh in-memory prefs in `setUp`. Verified: group 5 alone now passes in under a second.

### BUG-026
**App doesn't compile after the `material_ui` migration** · Critical · ✅

- **Where:** [lib/app.dart](lib/app.dart), [pubspec.yaml](pubspec.yaml)
- **Problem:** Commit `36e4bb8` switched imports to `package:material_ui`, which defines its own `TextTheme`. `GoogleFonts.interTextTheme()` still returns the `flutter/material.dart` `TextTheme`, so passing it to `ThemeData(textTheme:)` was a type error (4 analyzer errors) and the app didn't build. `material_ui` was also declared as `any`.
- **Fix (`d9ea306`):** an `_interTextTheme()` helper applies `GoogleFonts.inter(textStyle:)` to each of the 15 styles, which keeps material_ui's type and gives the same fonts. `material_ui` is pinned to `^1.11.1`.

---

### BUG-027
**Uploaded timestamps had no timezone** · Medium · ✅

- **Where:** `toJson` in [lib/models/dosimeter_reading.dart](lib/models/dosimeter_reading.dart)
- **Problem:** `createdAt.toIso8601String()` on a local `DateTime` has no offset, so Postgres stored it as UTC. On a phone in India (UTC+5:30) every reading was 5½ hours off in the database.
- **Fix:** sent as UTC (`…Z`) and converted back to local time when read. Covered by a test.

### BUG-028
**Android release build failed** · Critical · ✅

- **Where:** [android/settings.gradle.kts](android/settings.gradle.kts)
- **Problem:** the first real Android build (the earlier audit had no Android SDK) stopped with "Android Gradle Plugin 9.1.0 is lower than Flutter's minimum 9.1.1".
- **Fix:** AGP bumped to 9.1.1. `flutter build apk --release` now produces a 57.8 MB APK.

### BUG-029
**Unused microphone and storage permissions** · Low · ✅

- **Where:** [android/app/src/main/AndroidManifest.xml](android/app/src/main/AndroidManifest.xml)
- **Problem:** plugin manifests merged `RECORD_AUDIO` and `READ/WRITE_EXTERNAL_STORAGE` into the APK although the scanner takes stills only (`enableAudio: false`) and never touches shared storage.
- **Fix:** removed with `tools:node="remove"`. The APK now asks only for camera, network state, internet, vibrate and location.

---

## Resolved 2026-12-01 (were "needs a decision")

Decisions taken: real evacuation broadcast via Supabase, remove all simulated data, 10 ppm limit everywhere, Supabase Auth (anonymous sign-in).

### OPEN-01
**"BROADCAST ORDER" evacuation alerted nobody** · Critical · ✅

- **Was:** the dialog promised to command all on-site personnel to evacuate, but only changed local state on the phone that pressed it.
- **Now:** **EVACUATE** on the map inserts a row in `evacuation_orders` (with the issuer's GPS position, if available). Every running app subscribes via Supabase Realtime ([lib/providers/evacuation_provider.dart](lib/providers/evacuation_provider.dart)) and shows a red alarm banner on every tab, with a vibration and system alert sound for new orders. The issuer can send "ALL CLEAR". The confirmation dialog states that it reaches only devices with the app and a connection and does not sound site alarms. If it can't be sent (offline, cloud not configured, error), the user is told the order was **NOT** sent.
- **Migration applied.** Needs *Allow anonymous sign-ins* enabled. See OPEN-18 for who may broadcast.

### OPEN-02
**Simulated data presented as live** · High · ✅

- **Map:** the five Houston zones, four fictional co-workers, movement trail, jittering dose rate and "RTK INDUSTRIAL LOCK" are removed. The map shows your real GPS position with its accuracy circle and your latest reading, plus where active evacuation orders were issued.
- **Team:** the eight invented workers are removed. The roster is built from real readings: everyone who uploaded a scan in the last 12 h (refreshed every minute while the tab is open), plus your own local readings so you are listed offline.
- **LOGS:** "RAD-NET LIVE", "SENSOR PAIRED", "H2S SENSOR OK", "#H2S-9418 · NDIR" and the SENSOR TEMP / HUMIDITY / BATTERY tiles are replaced by the sync status, calibration state, your worker label, and SCANS (12H), PEAK (12H) and CLOUD SYNC tiles.

### OPEN-03
**No auth; anyone with the key could read and overwrite all readings** · High · ✅

- **Found live (2026-12-01):** RLS on, with policies `Allow anon select / insert / update` all `true`, so anyone with the public key could read every worker's readings and overwrite any row.
- **Now (app):** each device signs in anonymously on its first sync; uploads use insert-with-ignore-duplicates, so a re-sent reading never overwrites one on the server.
- **Now (migration):** `user_id uuid default auth.uid()` on `dosimeter_logs`; `anon` loses all access; `authenticated` may insert only as itself (and not post-dated) and read its own rows plus everyone's last 12 h (TEAM tab); no update or delete.
- **Applied** to the live project with `supabase db push`; the old anon policies are gone. Still needed in the dashboard: enable *Allow anonymous sign-ins*.

### OPEN-04
**Any strip was accepted as the baseline** · High · ✅

- A calibration sample more than ΔE 20 from the factory substrate (95 / 0 / 5) is rejected with "This strip doesn't look unexposed…". The threshold (`maxBaselineDeviationDeltaE`) is provisional: tune it with real strips.

### OPEN-05
**Camera auto exposure / white balance drift** · High · 🔶 (partly fixed)

- **Done:** exposure and focus are metered on the measured centre patch instead of the whole frame.
- **Still open:** white balance can't be locked through the `camera` plugin, and the ppm curve is a placeholder. Needs a printed reference patch on the badge for per-scan colour correction, and chamber-validated calibration data.

### OPEN-06
**10 ppm vs 20 ppm limits used inconsistently** · Medium · ✅

- One limit, 10 ppm (`ExposureThresholds.exposureLimitPpm`), everywhere. Tiers: SAFE < 1 ppm, ELEVATED 1–10 ppm, DANGER ≥ 10 ppm (ΔE 11.5 on the existing curve). The result screen shows "% of 10 ppm limit", LOGS shows "EXPOSURE LIMIT: 10 PPM", and the "CEILING: 20.0 PPM" label is gone.

### OPEN-07
**Reading history lost on restart** · Medium · ✅

- History is stored on the device (last 30 days, up to 500 readings) and, once per run, merged with this device's readings fetched back from Supabase.

### OPEN-08
**Location requested at launch for no visible reason** · Medium · ✅

- GPS starts only when the ZONES tab is opened and stops when you leave it. The position is now used (map marker, evacuation location). Denied permission or disabled location services are explained on the map, with a button to fix them. iOS usage strings were updated to match.

### OPEN-09
**Sync status not shown in the live UI** · Medium · ✅

- `SyncStatusIndicator` is in the LOGS header, and a CLOUD SYNC tile shows the queue.

### OPEN-10
**Unreachable screens and a duplicate pipeline** · Low · ✅

- Deleted `DashboardScreen`, `StatusHeaderCard`, `ExposureChartCard`, `CIELabEngine` and `GhostButton`. The functional tests now exercise the app's real pipeline (`decodeAndSampleFrame` → `DeltaECalculator`). `KineticTheme` is now the single theme source, used by `app.dart`.

### OPEN-11
**Map tile attribution missing** · Low · ✅

- Esri or CARTO / OpenStreetMap attribution (matching the selected layer) is shown above the navigation bar.

### OPEN-12
**Light theme only partially applied** · Low · ✅

- The scan result screen, calibration dialog, evacuation dialogs and ΔE gauge follow the theme (`AppPalette`). The scanner and map overlays stay dark on purpose: they sit on a camera feed or satellite imagery.

### OPEN-13
**Release build signed with the debug key** · Low · ✅

- `android/app/build.gradle.kts` signs release builds with `android/key.properties` (git-ignored) when it exists. Without it, the build warns that it is debug-signed and must not be distributed. **You still need to create the keystore.**

### OPEN-14
**`permission_handler` on iOS** · High · 🔍

- Unchanged: the simulator build succeeds via Swift Package Manager; whether the camera permission *prompt* works needs a real iPhone.

### OPEN-15
**"Shift dose" was a moving average** · Low · ✅

- Removed with the fake roster. TEAM shows each worker's real latest and peak reading this shift instead.

### OPEN-16
**README described a fallback the app blocks** · Low · ✅

- README rewritten: calibration is required, expires after 12 h, and is sanity-checked. The README also covers the 10 ppm limit, the Supabase setup and the new tabs.

### OPEN-17
**Full-resolution capture for a small patch** · Low · ✅

- Capture uses `ResolutionPreset.high` (720p), still a ~144 px patch.

---

## Open

### OPEN-18
**Any app session can broadcast or see evacuation orders** · Medium · 🔶

- Anonymous sign-in has no notion of a site or role, so anyone who installs the app (anywhere) can broadcast an order that every user sees, and see recent orders with the issuer's location.
- **Decide:** site membership (e.g. a site code or invite) and/or a supervisor role for broadcasting. Enable CAPTCHA on anonymous sign-ins and consider rate-limiting inserts.

### OPEN-19
**Reinstalling the app starts a new identity** · Low · ✅ for linked workers, 🔶 otherwise

- The worker id and the anonymous session live on the device. After a reinstall, earlier cloud readings belong to the old session and are not restored to LOGS.
- **v1.2.0:** a worker who has linked a profile (claim code) re-enters the code after a reinstall; their name and photo return and their old readings stay attributed to them in TEAM, the map and evacuation banners (each device id is registered to the worker). LOGS on the new install still starts empty, because readings are only readable by the session that wrote them.
- **Decide:** link anonymous accounts to a real login (email / SSO) if LOGS history must follow the worker.

---

## Verification checklist

1. ✅ `flutter analyze`: no issues.
2. ✅ `flutter test`: 46 passed; the live Supabase group is reported as *skipped*.
3. ⬜ Apply the Supabase migration and enable anonymous sign-ins, then run `RUN_LIVE_SUPABASE_TESTS=1 flutter test test/app_functional_test.dart`.
4. ⬜ `flutter build apk`: not yet run (needs an Android SDK).
5. ⬜ On an Android phone **and** an iPhone:
   - First launch: no location prompt until ZONES is opened; LOGS shows `--` / "NO READING".
   - Calibrate on a used (discoloured) strip: rejected. In a dark room: LOW LIGHT. A clean strip in good light: accepted.
   - Scan: the preview isn't stretched; the UI stays responsive; double-tapping SAVE stores one reading.
   - Kill and reopen the app: the reading is still in LOGS.
   - Airplane mode → save → reconnect: the row appears in `dosimeter_logs` with the right time.
   - Two phones: a scan on one appears in the other's TEAM tab within a minute; EVACUATE on one shows the banner on the other; ALL CLEAR removes it.
   - Toggle light theme: the scan result screen and dialogs follow it.

### OPEN-20
**Teammates can see where each worker scanned** · Medium · 🔶

- Located readings are readable by every signed-in session for 12 hours (the same window as the TEAM tab), identified by a short device label (`WRK-XXXX`), not a name. The iOS permission text and the release notes say so. Workers who deny location are simply not on the map. No per-site or per-team scoping exists yet (see OPEN-18).

### OPEN-21
**Hotspots show where the worker stood, not the gas** · Medium · 🔶

- Each marker is a GPS fix at scan time. The circle radius is the fix's reported accuracy (8–50 m on screen). Indoors or among tall structures, GPS can be off by tens of metres, and a worker may carry a strip across a site before scanning it. Treat the map as "where readings were taken", never as a plume or exclusion zone.
- The first scan on a device asks for location permission (once), because the position is captured at scan time. A scan never waits on or fails because of GPS: it uses a fresh fix within ~4 s, else a cached one under 2 minutes old, else none.

### OPEN-22
**Hindi translations are unreviewed** · Medium · 🔶

- All Hindi strings (`lib/l10n/app_hi.arb`, 213 keys) were written by an AI model. Terminology for the safety-critical text (DANGER → खतरा, SAFE → सुरक्षित, the 10 ppm note, the evacuation order and its default bilingual message) should be confirmed by a native speaker who knows mining safety vocabulary. Mixed-script text (English units and device codes inside Hindi sentences) and Devanagari in the monospace headings, which use wider letter spacing than is ideal, were only checked on an iOS simulator.
- **Decide:** have a Hindi-speaking safety officer review `app_hi.arb`; consider shipping a Devanagari font so appearance doesn't depend on the phone.

### OPEN-23
**Profile security limits** · Medium · 🔶

- Claim codes are 10 hex digits (~10¹²) with a per-device and a global attempt limit, but anyone who learns a code can claim that identity (the previous phone is then unlinked). Rotate a leaked code in the dashboard.
- Names can't be edited in the app, and a device can't file readings or evacuation orders under an id that another phone has claimed. A device that has not linked any profile can still use any unclaimed id, as before (OPEN-18).
- The global attempt limit means a determined attacker could temporarily block everyone's claiming (anonymous sign-ins are free).
- Photos: the supervisor reviews them in the dashboard; there is no in-app review screen. Photos are not cached on disk for offline viewing by teammates (they reload when online). A worker can't delete their own photo; a supervisor sets `photo_status = removed`.
- Photos and names are visible to every signed-in session (all workers on this backend), not scoped per site.
