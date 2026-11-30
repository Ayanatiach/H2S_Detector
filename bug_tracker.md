# H₂S Detector — Bug Tracker

Full-app audit: 2026-11-30 · Scope: `lib/`, `test/`, Android/iOS config, README

**Status legend:** ✅ Fixed in working tree · 🔶 Open, needs a product/backend decision · 🔍 Needs on-device verification

> ✅ **Compiled and tested** on 2026-11-30 with Flutter 3.50.1 / Dart 3.14.0:
> - `flutter analyze`: 0 errors, 0 warnings. The 32 infos are all the framework-wide `package:flutter/material.dart is deprecated` notice (Flutter ≥ 3.47), not caused by these fixes.
> - `flutter test`: 40 passed, 1 skipped (the opt-in live Supabase test). Each test file also passes when run on its own.
> - `flutter build ios --simulator --debug`: builds.
>
> **Not covered:** an Android build (no Android SDK on the audit machine) and on-device behaviour. Use the [device checklist](#verification-checklist).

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
| [OPEN-01](#open-01) | Critical | Map | "BROADCAST ORDER" evacuation alerts nobody | 🔶 |
| [OPEN-02](#open-02) | High | Map / Team / LOGS | Simulated data is presented as live telemetry | 🔶 |
| [OPEN-03](#open-03) | High | Backend | No auth; RLS setup in README is incomplete | 🔶 |
| [OPEN-04](#open-04) | High | Calibration | Any strip is accepted as the "unexposed" baseline | 🔶 |
| [OPEN-05](#open-05) | High | Vision | Auto exposure / white balance drift between calibration and scan | 🔶 |
| [OPEN-06](#open-06) | Medium | Domain | 10 ppm vs 20 ppm OSHA limits used inconsistently | 🔶 |
| [OPEN-07](#open-07) | Medium | Data | Reading history is lost on app restart | 🔶 |
| [OPEN-08](#open-08) | Medium | Map | Location permission requested at launch but not used | 🔶 |
| [OPEN-09](#open-09) | Medium | Sync | Sync status isn't shown anywhere in the live UI | 🔶 |
| [OPEN-10](#open-10) | Low | Code health | Unreachable screens and a duplicate vision pipeline | 🔶 |
| [OPEN-11](#open-11) | Low | Map | Map tile attribution missing (Esri / CARTO / OSM) | 🔶 |
| [OPEN-12](#open-12) | Low | UI | Light theme only partially applied | 🔶 |
| [OPEN-13](#open-13) | Low | Android | Release build signed with the debug key | 🔶 |
| [OPEN-14](#open-14) | High | iOS | `permission_handler` may report camera as denied on iOS | 🔍 |
| [OPEN-15](#open-15) | Low | Team | "Shift dose ppm·h" is a moving average, not a dose | 🔶 |
| [OPEN-16](#open-16) | Low | Docs | README describes an uncalibrated fallback the app blocks | 🔶 |
| [OPEN-17](#open-17) | Low | Performance | Full-resolution capture decoded just to average a small patch | 🔶 |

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

---

## Open — needs a decision

### OPEN-01
**"BROADCAST ORDER" evacuation alerts nobody** · Critical · 🔶

- **Where:** `requestSectorEvacuation` in [lib/features/map/providers/facility_map_provider.dart](lib/features/map/providers/facility_map_provider.dart), [lib/features/map/widgets/zone_bottom_sheet.dart](lib/features/map/widgets/zone_bottom_sheet.dart)
- **Problem:** The dialog says *"Broadcast mandatory evacuation alarm… All N on-site personnel will be commanded to evacuate"*. The action only changes local state on this phone: no network call, no push, no other device notified. In a real emergency that is dangerous.
- **Decide:** implement a real broadcast (Supabase Realtime / push), or relabel it as a simulation, or remove it.

### OPEN-02
**Simulated data presented as live** · High · 🔶

- **Map:** fixed zones in Houston, four fake co-workers, a dose rate that jitters every 4 s (`_tickTelemetry`), "RTK INDUSTRIAL LOCK (±0.4m)", hard-coded scrubber flows and badge counts.
- **Team:** eight hard-coded workers, and their statuses contradict the app's thresholds (S. Chen at 0.15 ppm, D. Vance at 0.62, A. Kowalski at 0.58 are all "WARN", but < 1 ppm is SAFE). The map and team rosters also list different people.
- **LOGS:** SENSOR TEMP 24.2 °C, HUMIDITY 48 %, BATTERY 87 %, "SENSOR PAIRED", "H2S SENSOR OK", "#H2S-9418 · NDIR", "RAD-NET LIVE". The phone has none of these sensors.
- **Decide:** label them clearly as demo data, wire them to real sources, or remove them. Note that [test/kinetic_ui_test.dart](test/kinetic_ui_test.dart) asserts several of these strings.

### OPEN-03
**No auth; README's RLS setup is incomplete** · High · 🔶

- **Where:** [lib/core/constants/app_strings.dart](lib/core/constants/app_strings.dart), [README.md](README.md) §3
- **Problem:** `worker_id` is a client-generated UUID with no authentication. Uploads use `upsert` by `id`. The publishable key in source is fine by design, but it means:
  - If RLS is **off**, anyone with the key can read every worker's readings and overwrite any row.
  - If RLS is **on** as the README instructs, it defines **no policies**, so every insert fails and BUG-001's sync will report failures.
- **Decide:** add Supabase Auth (or at least policies: anon `insert` only, no `update`/`select` of other workers), then switch `upsert` to `insert` with conflict-ignore if updates aren't allowed.

### OPEN-04
**Any strip is accepted as the baseline** · High · 🔶

- **Where:** calibration path in [lib/features/scanner/scanner_screen.dart](lib/features/scanner/scanner_screen.dart)
- **Problem:** Nothing checks that the calibration sample looks like an unexposed substrate. Calibrating on an already-exposed strip makes later exposure read as SAFE. BUG-005 now rejects dark frames, but not discoloured strips.
- **Decide:** reject baselines too far (ΔE) from the factory substrate (95 / 0 / 5), with a threshold set empirically.

### OPEN-05
**Camera auto exposure / white balance drift** · High · 🔶

- **Where:** [lib/providers/camera_provider.dart](lib/providers/camera_provider.dart)
- **Problem:** Auto exposure normalises brightness and auto white balance shifts colour between captures. ΔE between calibration and a later scan therefore includes camera adjustments, not just strip colour change. The ppm curve itself is a placeholder (as the README states).
- **Decide:** lock exposure/focus after calibration, add a printed reference patch on the badge for per-scan correction, and replace the linear curve with chamber-validated data.

### OPEN-06
**10 ppm vs 20 ppm limits used inconsistently** · Medium · 🔶

- **Where:** [lib/models/exposure_status.dart](lib/models/exposure_status.dart), [lib/features/scanner/scan_result_screen.dart](lib/features/scanner/scan_result_screen.dart), LOGS screen, zone cards
- **Problem:** Status tiers use 20 ppm as the OSHA ceiling (critical ≥ 20), but the result screen's "OSHA PEL SCORE", "Within OSHA 8-hr PEL limit", the LOGS "OSHA PEL: 10.0 PPM" and the zone cards use 10 ppm. A 12 ppm scan shows **ELEVATED** and **"PEL EXCEEDED — action required"** at the same time.
- **Decide:** pick the governing standard (OSHA general industry 20 ppm ceiling / 50 ppm peak; NIOSH, ACGIH and OSHA construction use 10 ppm) and use it everywhere.

### OPEN-07
**Reading history lost on restart** · Medium · 🔶

- **Where:** [lib/providers/readings_provider.dart](lib/providers/readings_provider.dart), [lib/providers/sync_provider.dart](lib/providers/sync_provider.dart)
- **Problem:** `readingsHistoryProvider` lives only in memory. After a restart the LOGS screen, trend chart and shift stats are empty. Uploaded readings are never fetched back: `readingsProvider` is a stub returning `[]`, and `SupabaseService.fetchReadings` / `readingsStream` are unused.
- **Decide:** persist the shift's readings locally and/or load them from Supabase on start.

### OPEN-08
**Location requested at launch for no visible reason** · Medium · 🔶

- **Where:** `_tryGetRealLocation` in [lib/features/map/providers/facility_map_provider.dart](lib/features/map/providers/facility_map_provider.dart)
- **Problem:** The ZONES tab is built eagerly by the shell's `IndexedStack`, so the location prompt appears at startup. The fix only changes a status string; the worker's marker never uses the real position.
- **Decide:** use the position, or drop the request.

### OPEN-09
**Sync status isn't shown in the live UI** · Medium · 🔶

- **Where:** [lib/features/dashboard/sync_status_indicator.dart](lib/features/dashboard/sync_status_indicator.dart)
- **Problem:** `SyncStatusIndicator` is only used by the unreachable `DashboardScreen`. Workers can't see that readings are queued or failing, even though the README promises this.
- **Decide:** add the indicator to the LOGS header.

### OPEN-10
**Unreachable screens and a duplicate pipeline** · Low · 🔶

- **Unreachable from the app:** `DashboardScreen`, `StatusHeaderCard`, `ExposureChartCard`, `SyncStatusIndicator`.
- **Duplicate pipeline:** `CIELabEngine` (white baseline, 50 px crop) duplicates `ColorSpaceConverter` + `DeltaECalculator`. The app uses the latter, but the functional tests exercise the former, which gives false confidence.
- **Other duplicates:** `KineticTheme` duplicates the themes built in `app.dart`. `GhostButton` is unused.

### OPEN-11
**Map tile attribution missing** · Low · 🔶

- **Where:** [lib/features/map/views/facility_map.dart](lib/features/map/views/facility_map.dart)
- **Problem:** The Esri World Imagery and CARTO / OpenStreetMap tiles require visible attribution, and the map shows none. It needs placing above the bottom navigation bar.

### OPEN-12
**Light theme only partially applied** · Low · 🔶

- **Problem:** The map, scanner, scan result, dialogs and zone sheet use the fixed dark `AppColors` palette. Toggling to light mode changes only the LOGS and TEAM tabs.

### OPEN-13
**Release build signed with the debug key** · Low · 🔶

- **Where:** [android/app/build.gradle.kts](android/app/build.gradle.kts)
- **Problem:** `release` uses `signingConfigs.getByName("debug")`. Configure a release keystore before distributing.

### OPEN-14
**`permission_handler` on iOS** · High · 🔍

- **Problem:** `permission_handler` needs its permission macros (`PERMISSION_CAMERA=1`, `PERMISSION_LOCATION=1`) enabled for iOS builds, or `Permission.camera.request()` reports denied and the scanner never opens. This project builds iOS through Swift Package Manager and has no Podfile in the repo.
- **Status:** the iOS simulator build succeeds through Swift Package Manager without CocoaPods, so the plugin compiles. Whether the permission *prompt* works can only be checked at runtime.
- **Verify:** run on a real iPhone. If the camera reports "permanently denied" without ever prompting, configure the macros.

### OPEN-15
**"Shift dose" is a moving average** · Low · 🔶

- **Where:** `_updateCurrentWorkerReading` in [lib/features/team/providers/team_provider.dart](lib/features/team/providers/team_provider.dart)
- **Problem:** `shiftDosePpmH = old × 0.8 + ppm × 0.2` is an exponential moving average of concentration, not a time-integrated dose in ppm·h.

### OPEN-16
**README describes a fallback the app blocks** · Low · 🔶

- **Problem:** The README says uncalibrated scans fall back to the factory baseline (95 / 0 / 5). The app hard-blocks scanning until calibrated. Update one or the other.

### OPEN-17
**Full-resolution capture for a small patch** · Low · 🔶

- **Problem:** `ResolutionPreset.max` produces 12 MP+ JPEGs that take seconds to decode in pure Dart. BUG-013 moved this off the UI thread, but `ResolutionPreset.veryHigh`, or decoding a downscaled image, would make scans much faster with no loss for a patch average.

---

## Verification checklist

1. ✅ `flutter analyze`: no errors or warnings.
2. ✅ `flutter test`: 40 passed; the live Supabase group is reported as *skipped*.
3. ⬜ `flutter build apk`: not yet run (needs an Android SDK).
4. ⬜ On an Android phone **and** an iPhone:
   - First launch with no scans: LOGS shows `--` / "NO READING". The location prompt still appears (OPEN-08).
   - Calibrate in a dark room: rejected with LOW LIGHT. Calibrate in good light: snackbar shows L*a*b*.
   - Scan: the preview is not stretched; the strip on the calibrate point is what gets measured; the UI stays responsive while processing.
   - Double-tap SAVE: one reading in the trend chart.
   - Background the app on the scanner, then return: the preview resumes. Leave the scanner: the camera indicator turns off, and the app stays portrait.
   - Airplane mode → save → reconnect: the row appears in `dosimeter_logs` (requires OPEN-03 policies if RLS is on).
   - Switch the timeframe filter: the chart and time labels change.
