# H₂S Detector

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.47.0-02569B?style=for-the-badge&logo=flutter&logoColor=white" />
  <img src="https://img.shields.io/badge/Dart-3.13.0-0175C2?style=for-the-badge&logo=dart&logoColor=white" />
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Web-success?style=for-the-badge" />
  <img src="https://img.shields.io/badge/SIH%202026-Problem%20SIH26118-orange?style=for-the-badge" />
  <img src="https://img.shields.io/badge/License-MIT-blue?style=for-the-badge" />
</p>

<p align="center">
  <strong>AI-based quantitative colorimetric dosimeter reader for industrial H₂S safety monitoring.</strong><br/>
  A Smart India Hackathon 2026 solution for problem statement <strong>SIH26118</strong>, sponsored by <strong>Mangalore Refinery and Petrochemicals Limited (MRPL)</strong>.
</p>

---

## Table of Contents

- [Problem Statement — SIH26118](#problem-statement--sih26118)
- [Our Solution](#our-solution)
- [How It Works](#how-it-works)
- [Features](#features)
- [Tech Stack](#tech-stack)
- [Architecture](#architecture)
- [Getting Started](#getting-started)
- [Configuration](#configuration)
- [Exposure Limits](#exposure-limits)
- [Project Structure](#project-structure)
- [Running Tests](#running-tests)

---

## Problem Statement — SIH26118

**Title:** Passive Colorimetric H₂S Exposure-Dosimeter Wristband with AI-Based Quantitative Reading

**Sponsored by:** Mangalore Refinery and Petrochemicals Limited (MRPL)

**Track:** Hardware · **Theme:** Miscellaneous

### Background

Hydrogen Sulfide (H₂S) is an extremely hazardous gas encountered in petroleum refineries, sewage treatment plants, paper mills, and natural gas operations. It is colourless, heavier than air, and carries a distinctive smell of rotten eggs at low concentrations — but critically, **it paralyses the olfactory nerve at concentrations above ~100 ppm**, meaning workers can no longer smell it just when it becomes most dangerous.

MRPL workers are exposed to H₂S during routine operations, maintenance, and emergency situations. Conventional active gas detectors are:

- Expensive (require battery replacement, calibration services, and periodic certification)
- Bulky (not comfortable for continuous wear across an 8–12 hour shift)
- Single-point (measure instantaneous concentration, not cumulative dosage)

### The Challenge

Design a **passive wearable wristband** incorporating a colorimetric H₂S dosimeter strip — a chemically treated paper that permanently darkens in proportion to cumulative H₂S dose — and pair it with a **smartphone application** that:

1. Photographs the dosimeter strip through the device camera
2. Quantitatively interprets the colour change using computer vision
3. Maps the measured colour shift to an estimated H₂S exposure in **parts per million (ppm)**
4. Classifies the result against a single 10 ppm exposure limit (see [Exposure Limits](#exposure-limits))
5. Logs readings with timestamps to a cloud backend for safety officer review
6. Operates reliably in offline / intermittent-connectivity field environments

### Why It Is Hard

The problem is classified **"high risk, high reward"** by SIH evaluators because it requires:

- **Chemical domain expertise** — the dosimeter formulation must react reproducibly to H₂S within the 1–50 ppm range of interest and resist interference from humidity, temperature, and other gases.
- **Photometric precision** — colour readings are highly sensitive to ambient lighting, camera white balance, and strip angle. A naïve approach produces wildly inconsistent readings.
- **Calibration mathematics** — a pixel-accurate colour space conversion (sRGB → CIE XYZ → CIELAB) followed by a perceptually-uniform distance metric (ΔE*) is required to produce stable, reproducible results across different smartphones and lighting conditions.
- **Regulatory mapping** — the estimated ppm must be traceable to OSHA ceiling limits and communicated clearly to non-technical workers.

---

## Our Solution

The **H₂S Detector** app is the mobile software half of the SIH26118 system. It is built in **Flutter** for cross-platform deployment (Android and iOS) and implements a full colorimetric analysis pipeline entirely on-device — no GPU server or external AI API is needed.

### Key Design Decisions

| Decision | Rationale |
|---|---|
| **CIELAB colour space** | Perceptually uniform — equal ΔE values correspond to equal perceived colour differences, independent of hue. Critical for accurate ppm mapping. |
| **CIE76 ΔE metric** | Standard, well-understood, computationally cheap. Provides sufficient accuracy for ppm ranges of interest without CIEDE2000 complexity. |
| **Centred ROI crop** | Eliminates edge artefacts and background contamination from the strip holder. Only the reaction zone is sampled. |
| **BT.601 luminance check** | Detects insufficient ambient lighting before capture, preventing systematic low-light errors. |
| **Offline-first sync** | Supabase writes are queued locally (SharedPreferences JSON) when offline and flushed when connectivity is restored. No readings are ever lost. |
| **Worker ID isolation** | Each device generates a persistent UUID identifying the worker. Readings are tagged so safety officers can filter by individual. |

---

## How It Works

### End-to-End Pipeline

```
Worker wears dosimeter wristband during shift
           │
           ▼
Worker opens H₂S Detector app (any time during shift)
           │
           ▼
┌──────────────────────────────────────────────┐
│            DOSIMETER SCANNER                 │
│                                              │
│  Camera preview ──► Lighting check (BT.601)  │
│                           │                  │
│              Low light? ──► Warning banner    │
│                           │                  │
│              OK ──► Worker taps CAPTURE       │
└──────────────────────────────────────────────┘
           │
           ▼
┌──────────────────────────────────────────────┐
│            VISION PIPELINE (on-device)       │
│                                              │
│  1. Capture JPEG frame from rear camera      │
│  2. Crop central 35×35% ROI                  │
│  3. Average all pixel R, G, B channels       │
│  4. Convert sRGB → XYZ → CIELAB (D65)        │
│  5. Compute ΔE*₇₆ vs. calibrated baseline    │
│  6. Map ΔE → estimated ppm (calibration curve)│
│  7. Classify ppm vs. the 10 ppm limit        │
└──────────────────────────────────────────────┘
           │
           ▼
┌──────────────────────────────────────────────┐
│            SCAN RESULT SCREEN                │
│                                              │
│  • Status badge: SAFE / ELEVATED / DANGER    │
│  • ΔE gauge (0 – 30 scale)                   │
│  • Estimated ppm                             │
│  • CIELAB (L*, a*, b*) raw values            │
│  • Exposure-limit note                       │
│  • SAVE or DISCARD                           │
└──────────────────────────────────────────────┘
           │
           ▼
┌──────────────────────────────────────────────┐
│            SYNC ENGINE                       │
│                                              │
│  Online  ──► Upload to Supabase immediately  │
│  Offline ──► Enqueue locally (JSON queue)    │
│  Reconnect ──► Auto-flush queue to Supabase  │
└──────────────────────────────────────────────┘
           │
           ▼
┌──────────────────────────────────────────────┐
│            SAFETY DASHBOARD                  │
│                                              │
│  • Latest reading status card                │
│  • Shift exposure timeline chart             │
│  • Full reading history list                 │
│  • Sync status indicator                     │
└──────────────────────────────────────────────┘
```

### The Colour Science in Detail

#### Step 1 — Region of Interest (ROI) Extraction

The camera frame is cropped to a centred square whose side is **20% of the frame's shorter edge**, centred on the scanner's calibrate point and contained within the on-screen targeting frame. This ensures only the coloured reaction zone of the dosimeter strip contributes to the measurement — not the white strip border, wristband, or background.

#### Step 2 — Colour Space Conversion (sRGB → CIELAB)

Raw camera pixels are in sRGB, which is a non-linear, device-dependent colour space. To get a perceptually uniform measurement:

1. **Linearise sRGB** — reverse the gamma curve: if C ≤ 0.04045 then `C/12.92`, else `((C+0.055)/1.055)^2.4`
2. **Convert to CIE XYZ** — multiply by the sRGB-to-XYZ matrix (D65 illuminant)
3. **Convert XYZ to CIELAB** — using the CIE standard cube-root approximation with D65 white point (X_n=95.047, Y_n=100.000, Z_n=108.883)

#### Step 3 — ΔE Calculation (CIE76)

The Euclidean colour difference from the unexposed baseline is computed as:

```
ΔE*₇₆ = √[ (L*_scan − L*_baseline)² + (a*_scan − a*_baseline)² + (b*_scan − b*_baseline)² ]
```

The **baseline** is a calibration scan of a fresh, unexposed strip, taken at the start of each shift (it expires after 12 hours). Scanning is blocked until a valid calibration exists. A calibration sample more than ΔE 20 from the factory substrate colour (L\*=95, a\*=0, b\*=5) is rejected as probably already exposed.

#### Step 4 — ppm Estimation (Calibration Curve)

A piecewise-linear mapping translates ΔE to estimated cumulative H₂S exposure:

| ΔE Range | ppm Range | Zone |
|---|---|---|
| 0 – 5 | 0 – 0.9 ppm | SAFE |
| 5 – 11.5 | 1 – 10 ppm | ELEVATED |
| ≥ 11.5 | ≥ 10 ppm | DANGER |

The curve itself is piecewise linear (ΔE 5 → 1 ppm, ΔE 18 → 20 ppm, then 2.5 ppm per ΔE); the DANGER boundary at ΔE 11.5 is where it crosses 10 ppm.

> **Note:** This calibration curve is a simplified linear model for demonstration. Production deployment requires an empirical polynomial fit derived from controlled H₂S exposure chamber experiments with the specific dosimeter formulation used.

---

## Features

### 📷 Dosimeter Scanner

The live camera scanner screen is the primary interface for taking readings.

- **Live camera preview** — Rear camera at 720p, metered and focused on the centre patch that is measured
- **Targeting reticle** — An animated overlay guides the worker to align the dosimeter strip within the measurement zone
- **Lighting analysis** — Each captured frame is assessed for luminance using BT.601 perceptual weighting; if lighting is insufficient the capture is rejected with a `⚠ LOW LIGHT` message to prevent inaccurate readings (including bad calibrations)
- **One-tap capture** — A single "CAPTURE & ANALYZE" button triggers the entire vision pipeline
- **Haptic feedback** — Medium-intensity vibration confirms capture on supported devices
- **Calibration mode** — A secondary calibration flow allows scanning a clean (unexposed) dosimeter to set a device-specific baseline, correcting for camera colour temperature variations

### 📊 Scan Result Screen

Detailed breakdown of every individual reading immediately after capture.

- **Status badge** — Large, colour-coded badge displaying `SAFE`, `ELEVATED`, or `DANGER`
- **ΔE gauge** — Animated arc gauge showing the raw CIE76 colour difference on a 0–30 scale
- **Estimated ppm** — Translated exposure estimate in parts per million
- **CIELAB values** — Raw L\*, a\*, b\* values for quality assurance and advanced analysis
- **Limit note** — The reading as a percentage of the 10 ppm limit, with a note for its tier
- **Save or Discard** — Worker can review the result before committing it to the database

### 📈 LOGS (home screen)

- **Latest reading** against the 10 ppm limit, or `--` / "NO READING" before the first scan (no placeholder values)
- **Concentration trend** — Your scans plotted over the last 15 min / 1 h / 8 h / 24 h
- **Shift tiles** — Scans and peak reading in the last 12 h, cloud-sync queue, calibration time and remaining validity
- **Sync status** — Synced, syncing, offline (with queue size) or failed
- **History survives restarts** — Readings are stored on the device (last 30 days, up to 500) and merged with your readings in the cloud

### 🗺️ Map (ZONES)

- Your **real GPS position** (requested only when the tab is opened) with your latest reading
- **Exposure hotspots** — every scan taken with a GPS fix, from the whole team, for the last 12 hours. Each shows as a circle (sized by the fix's accuracy, fading as it ages) and a ppm label coloured SAFE / ELEVATED / DANGER; tap one for who, when, ppm and coordinates. Refreshes every 30 s while the tab is open. A hotspot is where the worker *stood* when scanning, **not** a measurement of where the gas is, and indoor GPS can be off by tens of metres. Scans without a fix (location off or denied) are saved but have no marker.
- **EVACUATE** — Broadcasts an evacuation order with your location to every device running the app (Supabase Realtime). Every tab then shows a red alarm banner, and the issuer can send "ALL CLEAR". It does **not** trigger site alarms or reach people without the app.

### 👥 Team

- Every worker who saved a scan in the last 12 hours: latest reading, status, peak, scan count. Refreshes every minute while open.
- Workers are anonymous (`WRK-1A2B` = first digits of the device id).

### ☁️ Offline-First Cloud Sync

Designed for industrial environments where connectivity is unreliable.

- **Immediate upload** — When the device is online, a reading is pushed to Supabase (PostgreSQL) immediately after saving
- **Offline queue** — When offline, readings are serialised to a local JSON queue in SharedPreferences and never lost
- **Auto-flush** — When connectivity is restored, the queue is automatically drained and all pending readings are uploaded
- **Sync status transparency** — The LOGS screen always shows how many readings are pending upload
- **Duplicate-safe** — Re-sending a reading (e.g. after a dropped response) is ignored by the server, never overwrites it

### 🔧 Baseline Calibration

Accounts for real-world variability in camera hardware and ambient colour temperature.

- **Custom calibration scan** — Scan a fresh (unexposed) dosimeter strip to capture the true baseline colour for this specific device and lighting environment
- **Persistent calibration** — The calibrated baseline (L\*, a\*, b\*) is saved to device storage and survives app restarts
- **Required** — Scanning is blocked until the strip is calibrated; calibration expires after 12 hours
- **Sanity check** — A discoloured (already exposed) or badly lit strip is rejected as a baseline

### 🌐 Hindi (हिन्दी) and English

- The whole app is available in **English and Hindi**. Tap the profile picture at the top right of LOGS or TEAM → **Language** → *Phone language* / *English* / *हिन्दी*. The choice is remembered; *Phone language* follows the device.
- Strings live in `lib/l10n/app_en.arb` and `app_hi.arb` (Flutter `gen-l10n`); `test/l10n_test.dart` fails if a key is missing in either language or a placeholder differs.
- Evacuation orders are sent to every device, so the default message is **bilingual** (English / Hindi) whatever language the sender uses.
- ⚠️ The Hindi text was written by an AI model and **has not been reviewed by a native speaker**. Have a Hindi-speaking safety officer check it — especially `statusDanger`, `noteCritical` and the evacuation strings — before use on site.

### 👷 Worker Identification and Profiles

- Each installation has a **device id** (random UUID) used to tag its readings, and signs in to Supabase **anonymously**; every row is tied to that session (`user_id = auth.uid()`) by Row Level Security.
- **Names are set by the supervisor, never by the worker.** A supervisor adds the worker in the Supabase dashboard; the worker enters a one-time **claim code** in the app (profile picture → *Link*). From then on teammates see the supervisor's name (English, or Hindi when the app is in Hindi). The app has no write access to the `workers` table, and the claim code is not readable by the app.
- **Profile photos:** the worker takes or picks a photo (cropped to a 256 px square). They always see it; teammates see initials until a supervisor **approves** it.
- Re-entering the code after a reinstall or on a new phone restores the name and photo, and old readings stay attributed to the same person.

#### For supervisors (Supabase dashboard → Table Editor → `workers`)

| To… | Do this |
|---|---|
| Add a worker | Insert a row with `employee_id`, `name` and (optional) `name_hi`. A `claim_code` such as `3F9A1-0C7D2` is generated; give it to the worker privately. |
| Approve a photo | Rows with `photo_status = pending` have a photo waiting. Preview it in Storage → `worker-photos` → *(the worker's id)* / *(photo_path)*. Set `photo_status` to `approved` to show it to the team, or `rejected` to ask for another. |
| Take a photo down | Set `photo_status = removed`; it disappears from teammates at once. |
| Rename a worker | Edit `name` / `name_hi`; the app picks it up the next time the TEAM tab refreshes. |
| Move a worker to a new phone | Nothing; they enter the same claim code on the new phone (the old phone is unlinked). To invalidate a leaked code, set `claim_code` to a new value (e.g. run `select public.new_claim_code()`). |
| Remove a worker | Set `active = false`. |

---

## Architecture

The app follows a **layered architecture** with clear separation of concerns:

```
lib/
├── main.dart                         # App entry point, Supabase init, orientation lock
├── app.dart                          # Root widget, OLED theme, MaterialApp
│
├── core/
│   ├── constants/
│   │   ├── app_colors.dart           # OLED-optimised colour palette
│   │   ├── app_strings.dart          # All user-facing strings, Supabase config keys
│   │   └── exposure_thresholds.dart  # ΔE thresholds, ppm curve, 10 ppm limit
│   └── vision/
│       ├── color_extractor.dart      # ROI cropping, pixel averaging
│       ├── color_space_converter.dart # sRGB → XYZ → CIELAB conversion
│       ├── delta_e_calculator.dart   # CIE76 ΔE computation + ppm mapping
│       └── lighting_analyzer.dart    # BT.601 luminance / low-light detection
│
├── models/
│   ├── dosimeter_reading.dart        # Data model + JSON serialisation (Supabase schema)
│   ├── evacuation_order.dart         # Evacuation broadcast model
│   └── exposure_status.dart          # Status tiers (SAFE / ELEVATED / DANGER)
│
├── providers/
│   ├── camera_provider.dart          # Camera lifecycle (init, capture, release)
│   ├── scan_provider.dart            # Scan pipeline orchestration
│   ├── baseline_provider.dart        # Calibration baseline (persist + reset)
│   ├── readings_provider.dart        # Reading history (persisted on device)
│   ├── evacuation_provider.dart      # Realtime evacuation orders
│   ├── sync_provider.dart            # Cloud sync, offline queue, connectivity
│   └── worker_provider.dart          # Worker UUID
│
├── features/
│   ├── dashboard/                    # LOGS screen + sync status indicator
│   ├── map/                          # ZONES tab: GPS position, team hotspots, evacuation
│   ├── scanner/                      # Camera UI, overlay reticle, scan result
│   ├── shell/                        # 4-tab shell + evacuation alarm banner
│   ├── team/                         # TEAM tab (real readings, last 12 h)
│   └── sync/                         # Supabase service, offline queue service
│
└── widgets/                          # Shared: IndustrialButton, StatusBadge, ΔE gauge
```

---

## Getting Started

### Prerequisites

- Flutter SDK **3.47+** (`flutter --version`)
- Android Studio (for Android emulator) or Xcode (for iOS simulator)
- A [Supabase](https://supabase.com) project (free tier is sufficient)

### 1. Clone the repository

```bash
git clone https://github.com/Ayanatiach/H2S_Detector.git
cd H2S_Detector
```

### 2. Install dependencies

```bash
flutter pub get
```

### 3. Configure Supabase

1. Put your project URL and **publishable** key in `lib/core/constants/app_strings.dart` (`supabaseUrl`, `supabaseAnonKey`). The publishable key is meant to be in the app; access is enforced by Row Level Security.
2. In the dashboard, enable **Authentication → Sign In / Providers → Allow anonymous sign-ins**. The app signs each device in anonymously on its first sync.
3. Create the `dosimeter_logs` table (if new), then apply the migration in [`supabase/migrations/`](supabase/migrations/) (SQL editor, or `supabase db push`). It:
   - ties every reading to `auth.uid()` and makes readings **insert-only**;
   - lets a device read its own readings, and everyone's readings from the last 12 hours (TEAM tab);
   - creates `evacuation_orders` (readable for 24 h, issued as yourself, cleared only by the issuer) and adds it to Realtime.

```sql
create table dosimeter_logs (
  id            uuid primary key,
  worker_id     text not null,
  delta_e       numeric not null,
  estimated_ppm numeric not null,
  status        text not null,   -- 'safe' | 'warning' | 'critical'
  lab_l         numeric,
  lab_a         numeric,
  lab_b         numeric,
  created_at    timestamptz default now()
);
```

> Consider enabling CAPTCHA for anonymous sign-ins in production: anyone with the app can create a session, and any session can broadcast an evacuation order.

### 4. Run the app

**Android emulator:**

```bash
flutter emulators --launch medium_phone   # start emulator
flutter run -d emulator-5554
```

**Physical Android device** (USB debugging enabled):

```bash
flutter run
```

**iOS Simulator:**

```bash
flutter emulators --launch apple_ios_simulator
flutter run -d iPhone
```

---

## Configuration

### Exposure Thresholds

Thresholds are defined in [`lib/core/constants/exposure_thresholds.dart`](lib/core/constants/exposure_thresholds.dart) and can be adjusted to match a different dosimeter formulation:

| Constant | Default | Meaning |
|---|---|---|
| `exposureLimitPpm` | `10.0` | The one limit every screen reports against |
| `safeMaxDeltaE` | `5.0` | ΔE below this → SAFE (< 1 ppm) |
| `warningMaxDeltaE` | `11.5` | ΔE at or above this → DANGER (≥ 10 ppm) |
| `maxBaselineDeviationDeltaE` | `20.0` | Calibration samples further than this from the factory substrate are rejected |
| `baselineL` | `95.0` | Default unexposed strip L\* value |
| `baselineA` | `0.0` | Default unexposed strip a\* value |
| `baselineB` | `5.0` | Default unexposed strip b\* value |
| `minAcceptableLuminance` | `60.0` | Minimum frame luminance for valid capture |

### ROI Fraction

Defined in [`lib/core/vision/color_extractor.dart`](lib/core/vision/color_extractor.dart):

```dart
static const double roiFraction = 0.2;  // centred square, 20 % of the short side
```

Adjust this if the dosimeter reaction zone occupies a different proportion of the frame.

---

## Exposure Limits

The app reports against a single **10 ppm** limit: the NIOSH REL ceiling and the OSHA construction / shipyard PEL. It is more protective than the OSHA general-industry 20 ppm ceiling (29 CFR 1910.1000 Table Z-2). The 1 ppm alert level matches the ACGIH TLV-TWA.

| Tier | ΔE Range | Estimated ppm | Note |
|---|---|---|---|
| 🟢 **SAFE** | 0 – 5 | < 1 ppm | Within exposure limits |
| 🟡 **ELEVATED** | 5 – 11.5 | 1 – 10 ppm | Approaching the 10 ppm limit — monitor closely |
| 🔴 **DANGER** | ≥ 11.5 | ≥ 10 ppm | **Limit reached — leave the area & report** |

---

## Project Structure

```
H2S Detector/
├── android/          # Android platform project
├── ios/              # iOS platform project
├── web/              # Web platform assets & manifest
├── lib/              # Dart source code (see Architecture above)
├── supabase/migrations/  # Auth / RLS policies, evacuation_orders table, reading locations
├── test/
│   ├── app_functional_test.dart # Pipeline, offline queue, history, screens
│   ├── facility_map_test.dart   # GPS states, evacuation orders, map card
│   ├── hotspot_test.dart        # Scan geotagging, hotspot filtering/fade, map hotspots
│   ├── kinetic_ui_test.dart     # Theme, TEAM roster, LOGS, shell
│   ├── vision_engine_test.dart  # sRGB→CIELAB, ΔE, status tiers
│   └── widget_test.dart         # App smoke test
├── pubspec.yaml      # Dependencies
└── README.md         # This file
```

---

## Running Tests

```bash
flutter test
```

The test suite covers:

- `sRGB → XYZ → CIELAB` colour space conversion and inverse gamma expansion
- `ΔE*₇₆` calculation accuracy and zero-delta baseline behaviour
- Monotonic ppm estimation across exposure thresholds
- Status tiers against the single 10 ppm limit, and baseline rejection
- Reading history persistence and UTC timestamps
- Real-location map states, evacuation orders, the TEAM roster from real readings
- The live Supabase test (RLS, insert-only) runs only with `RUN_LIVE_SUPABASE_TESTS=1`
- `DosimeterReading` JSON serialization / deserialization integrity for offline queuing
- Widget tests for LOGS, TEAM, the shell's calibration gate and the scan result screen

---

## Disclaimer

This application is a **research and demonstration prototype** developed for the Smart India Hackathon 2026. The ppm calibration curve is a simplified linear model and **must be replaced** with empirically validated data from controlled H₂S exposure chamber tests before use in any real industrial safety context. Always comply with your organisation's safety protocols and use certified instrumentation for life-safety decisions.

---

<p align="center">
  Built for <strong>Smart India Hackathon 2026</strong> · Problem Statement <strong>SIH26118</strong><br/>
  Sponsored by <strong>Mangalore Refinery and Petrochemicals Limited (MRPL)</strong>
</p>
