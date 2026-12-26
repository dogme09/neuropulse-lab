# NeuroPulse Lab — Electroneurophysiology (ENP) Educational Mobile Game Plan

> **Developer / Geliştirici:** Developed by **Kuralgames** (*Kuralgames tarafından geliştirildi*)  
> **Target Platform:** Android (Google Play Store — AAB/APK) + Cross-platform Flutter architecture  
> **Package / Application ID:** `com.kuralgames.neuropulselab`  
> **Primary Base Language:** English (`en`) with modular JSON localization (initial languages: **English `en`** & **Turkish `tr`**)  
> **Monetization:** Google AdMob (Adaptive Banner, Frequency-Capped Interstitial, Opt-in Rewarded Ads + UMP Consent Architecture)

---

## 1. Vision & Educational Purpose

**NeuroPulse Lab** is an interactive, clinically grounded mobile educational game built specifically for **Electroneurophysiology (ENP / ENF) technicians and students**. Rather than being a passive flashcard app, it combines realistic live-rendered neurodiagnostic visuals (animated EEG/PSG polygraph traces, CMAP/SNAP oscilloscopes, and an interactive International 10-20 Scalp Electrode Map) with rewarding arcade-clinical game mechanics.

### Target Audience
- Electroneurophysiology (Elektronörofizyoloji) university students
- Hospital EEG / EMG / PSG technicians sharpening daily clinical pattern recognition
- Candidates preparing for certification / licensing exams (ABRET R.EEG T., R.NCS.T., RPSGT, KPSS ENF)

---

## 2. Core Game Architecture & Four Clinical Modules

### Module 1: 10-20 Electrode Placement Lab (`ten_twenty`)
- **Interactive Gameplay:** Top-down anatomical head canvas (Nasion, Inion, A1/A2 preauricular landmarks, 10% and 20% longitudinal/transverse lines, 21 standard electrodes: `Fp1`, `Fp2`, `F7`, `F3`, `Fz`, `F4`, `F8`, `A1`, `T3/T7`, `C3`, `Cz`, `C4`, `T4/T8`, `A2`, `T5/P7`, `P3`, `Pz`, `P4`, `T6/P8`, `O1`, `O2`).
- **Challenge Modes:**
  - Direct Electrode Targeting (tap exact scalp coordinate)
  - Anatomical / Clinical Clue Targeting (e.g., "Left central motor strip" → `C3`; "Midline vertex landmark" → `Cz`)
  - Progressive difficulty: labels fade on higher streaks for authentic clinical recall.
- **Educational Feedback:** Explains Odd = Left hemisphere, Even = Right hemisphere, `z` = Midline, lobe anatomy, and measurement landmarks.

### Module 2: Live EEG Waveform & Artifact Lab (`eeg_lab`)
- **Live Animated Oscilloscope:** Real-time multi-channel custom-painted EEG polygraph with clinical 1-second grid divisions, channel labels (Longitudinal Bipolar / Double Banana montage), sensitivity (`7 µV/mm`), and sweep speed (`30 mm/s`).
- **Clinical Patterns & Artifacts Covered:**
  1. Posterior Dominant Alpha Rhythm (8–13 Hz)
  2. Frontocentral Beta Activity (14–30 Hz)
  3. Drowsiness Theta Activity (4–7 Hz)
  4. Slow-Wave Delta Activity (0.5–3.5 Hz)
  5. 3 Hz Generalized Spike-and-Wave (Absence Seizure)
  6. Sleep Spindles (12–14 Hz) & K-Complexes (N2)
  7. Eye Blink Artifact (Fp1/Fp2 slow vertical deflection)
  8. 50/60 Hz Line Noise (High-impedance mains interference)
  9. EMG / Muscle Artifact (High-frequency temporal spikes)
  10. EKG Artifact (Time-locked periodic QRS spikes)
  11. Electrode Pop Artifact (Single-channel abrupt transient)
- **Gameplay:** Observe scrolling waveforms, optionally unlock a clinical filter/frequency hint, and diagnose rapidly for streak multipliers.

### Module 3: EMG, Nerve Conduction (NCS) & Evoked Potentials (`emg_ncs`)
- **Live Waveform & Formula Canvas:** Visualizes CMAP/SNAP compound potentials (distal vs. proximal stimulation latency, amplitude, conduction block) and Needle EMG / Evoked Potential traces.
- **Topics Covered:**
  - Motor & Sensory Nerve Conduction Velocity calculations (`NCV = Δd / Δt`)
  - Carpal Tunnel Syndrome (Median distal motor latency prolongation)
  - Ulnar neuropathy across the elbow (focal slowing / conduction block)
  - F-Wave & H-Reflex physiology
  - Needle EMG spontaneous activity (Fibrillations, Positive Sharp Waves, Fasciculations) & MUAP morphology (Neuropathic vs. Myopathic)
  - Evoked Potentials: VEP (`P100`), BAEP/ABR (`Waves I–V`), SSEP (`N20`)

### Module 4: Polysomnography (PSG) & Clinical Lab Safety (`psg_safety`)
- **Multi-Channel Mini-PSG Display:** Synchronized EEG + EOG + Chin EMG + Airflow/Effort traces.
- **Topics Covered:**
  - AASM Sleep Staging (`W`, `N1`, `N2`, `N3`, `REM`)
  - Obstructive vs. Central Sleep Apnea & Hypopnea differentiation
  - Amplifier polarity rule (Input 1 negative → Upward deflection)
  - High-Frequency / Low-Frequency / Notch Filter clinical effects
  - Electrode impedance standards (`< 5 kΩ`) & patient electrical safety (single ground / microshock prevention)

### Bonus Modes & Study Tools
- **Clinical Exam Mode (Mixed Shift):** 10 randomized timed questions spanning all 4 modules with pass/fail clinical grade (A+ to C) and XP bonus.
- **Pocket Clinical Atlas (Reference Guide):** Quick-study reference cards for 10-20 rules, EEG frequency bands, NCS normal ranges, filter formulas, and AASM sleep criteria.

---

## 3. Gamification, Progression & Retention Loop

- **Hearts / Shift Stamina:** Players start with 5 Hearts. Mistakes cost 1 Heart in Quiz/Exam sessions. Hearts regenerate passively over time OR instantly via an opt-in **Rewarded Ad**.
- **XP & Technician Ranks:**
  1. `ENP Intern` (0 XP)
  2. `Junior EEG Technician` (250 XP)
  3. `Clinical Neuro Tech` (600 XP)
  4. `Senior ENP Specialist` (1,200 XP)
  5. `Chief Neurodiagnostics Technologist` (2,500 XP)
- **Combo Multiplier & Accuracy Tracking:** Consecutive correct answers boost XP (`x1.5`, `x2.0`, `x3.0`). Per-module mastery percentages and best scores persist locally (`SharedPreferences`).
- **Clinical Badges / Achievements:** Earned for first perfect shift, 10-20 mastery, artifact hunter, NCV master, and multi-module competence.

---

## 4. Extensible English-First Localization Architecture (i18n)

- **Canonical Base Language:** English (`en`) is the authoritative source of all UI strings, clinical questions, hints, explanations, and atlas entries.
- **Modular Asset Files:**
  - `assets/i18n/en.json` — Complete English source dictionary
  - `assets/i18n/tr.json` — Complete Turkish translation
- **How to Add a New Language (Zero Code Friction):**
  1. Duplicate `assets/i18n/en.json` → `assets/i18n/<code_iso>.json` (e.g., `de.json`, `es.json`, `ar.json`).
  2. Translate the string values while keeping keys intact.
  3. Register one `SupportedLanguage` entry in `lib/l10n/app_localizations.dart`.
- **Automatic Fallback:** Any untranslated key gracefully falls back to English (`en`) so partial community translations never crash or show raw keys.
- **Live Switching:** Players can toggle `EN` / `TR` immediately from the top bar or Settings screen, with preference persisted locally.

---

## 5. Google AdMob Monetization Plan

### Ad Placements (Policy-Compliant & Non-Intrusive)
1. **Adaptive Banner Ad:** Displayed cleanly at the bottom of the Home Screen and Study Atlas. Hidden during precision interactive tasks (e.g., tapping electrodes) to prevent accidental clicks (strictly honoring AdMob policy).
2. **Interstitial Ad (Frequency-Capped):** Shown at natural transition points (after completing a Clinical Shift / Exam), capped at max 1 per 2 completed games and minimum 90-second cooldown.
3. **Rewarded Video Ad (High eCPM, Player-Friendly):**
   - **Restore Hearts (+5 Hearts):** When hearts run low or out.
   - **Clinical Hint Unlock:** Reveals frequency/montage/formula clue during difficult cases.
   - **Double Shift XP (2x XP):** Optional button on the Session Summary screen.

### Technical AdMob Configuration
- Package: `google_mobile_ads` (official Google Flutter plugin).
- Android Manifest: Includes `com.google.android.gms.permission.AD_ID` and `<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" ... />`.
- **Safe Test IDs Built-In:** Configured with Google's official Android test App ID & Ad Unit IDs so development/testing never risks invalid traffic policy violations.
- **Production Switch:** Centralized in `lib/config/ad_config.dart` (`useTestAds = false` + production Ad Unit IDs + `AndroidManifest.xml` App ID).
- **Consent (UMP):** Includes consent status check and privacy settings option for EEA/UK/US compliance.

---

## 6. Visual Design & Branding ("Kuralgames")

- **Aesthetic Direction:** Precision Clinical MedTech — dark slate/deep navy diagnostic monitor theme paired with crisp medical teal (`#00D1B2`), phosphor oscilloscope green (`#2EE59D`), amber alert (`#FFB020`), and coral error (`#FF5A6E`), inspired by modern Nihon Kohden / Natus neurodiagnostic workstations.
- **Typography:** Clean legible sans-serif UI + monospace numeric readouts for latencies (`ms`), amplitudes (`µV`/`mV`), frequencies (`Hz`), and impedance (`kΩ`).
- **Kuralgames Branding:**
  - Animated Splash Screen: NeuroPulse EEG wave trace + **"Developed by Kuralgames"** / **"Kuralgames tarafından geliştirildi"**
  - Home Screen Footer: Subtle developer credit badge
  - About & Credits Modal: Studio info, app version, medical education disclaimer, privacy & AdMob notice.

---

## 7. Google Play Store Release Architecture

- **Application ID:** `com.kuralgames.neuropulselab`
- **Android SDK Targets:** `compileSdk 35`, `targetSdk 35`, `minSdk 23` (Android 6.0+ — meets Google Play 2025/2026 API level requirements).
- **Release Optimization:** R8/ProGuard enabled with AdMob & Flutter keep rules (`android/app/proguard-rules.pro`).
- **Signing Setup:** Ready for `android/key.properties` keystore configuration (`key.properties.example` included).
- **Build Outputs:**
  - Google Play Store Upload Bundle: `flutter build appbundle --release` (`.aab`)
  - Direct Test APK: `flutter build apk --release` (`.apk`)
- **Store Metadata Template:** Pre-prepared English & Turkish Google Play Store title, short description, full description, and privacy/data-safety checklist in `PLAY_STORE_METADATA.md`.

---

## 8. Implementation Roadmap

1. **Phase 1 — Project & Android/Play Store Scaffold:** Create Flutter project (`com.kuralgames.neuropulselab`), configure `pubspec.yaml`, Android Gradle (`targetSdk 35`, ProGuard, AdMob manifest metadata), and custom app icon assets.
2. **Phase 2 — Extensible Localization (`en` + `tr`):** Build `AppLocalizations` loader with fallback engine and author complete `assets/i18n/en.json` and `assets/i18n/tr.json` datasets.
3. **Phase 3 — Core Data Models & Persistence:** Implement `GameStateProvider` (XP, ranks, hearts, heart regen timer, streaks, module mastery, badges, settings) backed by `SharedPreferences`.
4. **Phase 4 — AdMob Service Layer:** Build `AdService` supporting real `google_mobile_ads` on Android/iOS (Banner, Interstitial with cooldown, Rewarded) and safe web/test simulation mode.
5. **Phase 5 — Interactive Clinical Modules & Custom Painters:**
   - Interactive 10-20 Head Map Painter & Hit-Testing Engine
   - Real-time Animated EEG Polygraph Painter (11 clinically accurate waveform generators)
   - EMG / NCS / EP Waveform & Formula Visualizer
   - Mini-PSG Multi-Channel Trace Visualizer
6. **Phase 6 — Full UI Screens, Study Atlas & Kuralgames Branding:** Splash screen, Home dashboard, Module Play screens, Exam Mode, Session Summary (with 2x XP Rewarded Ad), Clinical Atlas, Settings/About.
7. **Phase 7 — Verification & Packaging:** Run `flutter analyze`, unit & widget tests (`flutter test`), build verified Android APK/AAB and Web preview build, and document final Play Store publishing steps.


---

## 9. Phase 2 — v1.1 Production & Play Store Launch Upgrades

1. **Google AdMob UMP Consent SDK Integration:**
   - Wire `ConsentInformation.instance.requestConsentInfoUpdate` & `ConsentForm.loadAndShowConsentFormIfRequired` (bundled in `google_mobile_ads`) during app startup on Android/iOS.
   - Add a live **"Ad Privacy Options"** trigger in Settings (`ConsentForm.showPrivacyOptionsForm`) for GDPR/EEA/UK compliance.
2. **Daily Clinical Challenge & Streak System:**
   - Deterministic date-seeded 5-case **Daily Clinical Shift** (same global challenge per day) awarding bonus XP (+100 XP completion reward) and tracking daily streak (`days in a row`) in `SharedPreferences`.
3. **Interactive EEG Filter, Sensitivity & Impedance Sandbox:**
   - Hands-on neurodiagnostic amplifier simulator where ENP technicians adjust **LFF (0.1–5 Hz)**, **HFF (15–70 Hz)**, **50/60 Hz Notch Filter**, **Sensitivity (5–30 µV/mm)**, and **Electrode Impedance (2–30 kΩ)** in real time and observe exact waveform effects (spike blunting at HFF 15 Hz, slow-wave attenuation at LFF 5 Hz, 50/60 Hz mains intrusion above 10 kΩ).
4. **Google Play Store Listing Assets & Legal Compliance:**
   - Export `store_assets/play_store_icon_512.png` (512×512 PNG) and `store_assets/feature_graphic_1024x500.png` (1024×500 PNG).
   - Generate ready-to-host bilingual (EN/TR) Privacy Policy page (`docs/privacy-policy.html`) required by Google Play Console and AdMob.
5. **End-to-End Verification:**
   - Expanded unit & widget test suite (`flutter analyze` + `flutter test`), mobile viewport visual inspection, and Android release packaging verification.


---

## 10. Phase 3 — v1.2 Clinical Mastery, Polarity Lab & Release Repo Readiness

1. **Interactive Bipolar Phase Reversal & Polarity Lab (`montage_lab_screen.dart`):**
   - Live 4-channel Longitudinal Bipolar ("Double Banana") chain (`Fp1-F3`, `F3-C3`, `C3-P3`, `P3-O1`).
   - Synthesizes true electrographic negative foci at `Fp1`, `F3`, `C3`, `P3`, or `O1` following strict ACNS polarity (`Input 1 negative → Upward`, `Input 2 negative → Downward`, including end-of-chain localization).
   - Provides channel-by-channel `G1 - G2` explanation and awards XP into Technician Career.
2. **Post-Shift Case-by-Case Review (`ShiftReviewItem`):**
   - Captures every completed case (correct & missed) across Quiz, Daily Shift, Exam, and 10-20 Lab and renders an expandable review list with clinical pearls on the Shift Summary screen.
3. **Extensible i18n Developer Utility (`tools/i18n_tool.py`):**
   - Validates 100% key parity across `assets/i18n/*.json` and scaffolds new language files (`python3 tools/i18n_tool.py scaffold <iso_code>`) from the English base in one command.
4. **Release Repository & GitHub Pages Automation:**
   - Adds `.github/workflows/deploy_pages.yml` to host `docs/privacy-policy.html` & `app-ads.txt`, writes a complete studio `README.md`, and initializes a clean Git repository ready for remote push and CI Play Store builds.


---

## 11. Phase 4 — v1.3 Expanded Clinical Bank, NCS Velocity Lab & ICU Stat Blitz

1. **Expanded High-Yield Case Bank (27 → 39 Clinical Cases):**
   - **EEG (+4):** Hypsarrhythmia (West Syndrome), Burst-Suppression, Triphasic Waves (Metabolic Encephalopathy), Sensorimotor Mu Rhythm.
   - **EMG / NCS / EP (+4):** 3 Hz RNS Decrement (Myasthenia Gravis), LEMS Facilitation, Median SSEP (`N20`), Axonal vs. Demyelinating Polyneuropathy.
   - **PSG & Lab Safety (+4):** PLMS (Periodic Limb Movements), Cheyne-Stokes Respiration, Photoparoxysmal Response safety protocol, Hyperventilation contraindications.
   - Every new case includes a dedicated live-animated mathematical waveform generator in `neuro_waveform_canvas.dart`.
2. **Interactive NCS Velocity & Diagnosis Lab (`ncs_lab_screen.dart`):**
   - Visual dual-trace Distal/Proximal CMAP & SNAP oscilloscope displaying distance (`mm`), `DL`, `PL`, and amplitudes.
   - Hands-on velocity calculation (`NCV = Distance / (PL - DL)`) and neurodiagnostic classification with step-by-step math explanations.
3. **ICU Stat Blitz — 90-Second Timed Arcade Mode (`blitz_shift_screen.dart`):**
   - Rapid-fire timed shift (`+5s` on correct answer, `-5s` on error, up to `x3.0` combo), persistent `bestBlitzScore` in `GameState`, new `badge_blitz` achievement, and opt-in Rewarded Ad for `+30s Overtime`.


---

## 12. Phase 5 — v1.4 Policy-Safe AdMob Revenue Optimization & US / EU / Türkiye Legal Compliance

### A. Policy-Safe AdMob Revenue Optimization (Zero Invalid-Traffic Risk)
- **Anchored Adaptive Banner:** Upgraded `AdBannerSlot` to use `AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize` with clear visual separation from touch targets to maximize viewability & eCPM while preventing accidental clicks.
- **High-Value Opt-In Rewarded Ad Placements:**
  1. **50/50 Diagnostic Elimination** inside `ClinicalQuizScreen` (eliminates 2 incorrect options via opt-in Rewarded Ad).
  2. **Daily Clinical Supply Drop** on the Lab Hub (4-hour cooldown opt-in Rewarded Ad granting `+100 XP` & `5/5 Hearts`).
  3. Existing high-value Rewarded placements: **+5 Hearts Refill**, **Clinical Hint**, **2x Shift XP**, and **+30s Blitz Overtime**.
- **Strict Policy Guardrails:** Zero misleading click prompts, zero forced clicks, 90-second interstitial cooldown, and strict UMP `canRequestAds()` gating before initializing production MobileAds.

### B. Multi-Jurisdiction Regulatory Compliance (USA + EU/EEA/UK + Türkiye)
1. **EU/EEA/UK (GDPR, ePrivacy, IAB TCF v2.2):**
   - Google UMP SDK runs before `MobileAds.initialize()`; production ads do not initialize until `canRequestAds()` is permitted.
   - Revocable consent button (`ConsentForm.showPrivacyOptionsForm`), non-personalized ads toggle, and local data deletion ("Right to be Forgotten").
2. **United States (CCPA/CPRA, State Privacy Laws, COPPA, FTC/FDA):**
   - Neutral First-Launch Age & Legal Gate (`LegalOnboardingDialog`): users declaring under-16 / minor status automatically trigger COPPA & GDPR Art. 8 protection (`TagForChildDirectedTreatment.yes`, `TagForUnderAgeOfConsent.yes`, `MaxAdContentRating.g`, `nonPersonalizedAds = true`).
   - Explicit **"Do Not Sell or Share My Personal Information" / Non-Personalized Ads** toggle in Settings & Legal Center.
   - FDA / EU MDR / TİTCK Non-Medical-Device educational simulation disclaimer.
3. **Türkiye (6698 Sayılı KVKK Md. 9, 10, 11 & TİTCK):**
   - Dedicated Turkish **KVKK Aydınlatma Metni** (`docs/kvkk.html` + in-app Legal Center) detailing Data Controller (Kuralgames), technical ad identifiers (`AD_ID`), abroad transfer disclosure (Md. 9 — Google LLC/USA with non-personalized option), and all Md. 11 rights.
   - Hosted legal pages at `docs/privacy-policy.html`, `docs/kvkk.html`, and `docs/terms-of-use.html`.

---

## 13. Phase 6 Expansion Plan (v1.5 — Firebase Auth, Cloud Save & Global Leaderboard) — ✅ Completed

1. **Firebase Project & Android/Web Provisioning (`inspirational-fragment-p6t0w`):**
   - Dedicated **Google Cloud / Firebase** project in **`europe-west1`** (EU data residency for GDPR/KVKK alignment).
   - Registered **Android App** (`com.kuralgames.neuropulselab`, `android/app/google-services.json`, `com.google.gms.google-services` Gradle plugin) and **Web App** (`lib/firebase_options.dart`).
   - Named **Cloud Firestore** database (`neuropulse-lab-db`) with strict least-privilege `firestore.rules` independently audited (Score **4/5**) and deployed.
2. **Optional Google Sign-In & Cross-Device Cloud Sync (`FirebaseCloudService`):**
   - Offline-first experience preserved (zero login wall); technicians can optionally sign in with Google via Firebase Auth on Android & Web.
   - Automatic background sync + manual **Sync Now** to `/technicians/{uid}`, with conflict-safe `mergeFromCloud()` ensuring offline progress is never lost.
3. **PII-Free Global ENP Technician Leaderboard (`LeaderboardScreen`):**
   - Live real-time Firestore rankings split by **Clinical XP** and **ICU Stat Blitz 90s**.
   - Strictly PII-free `/leaderboard/{uid}` projection (sanitized display name without emails, rank index, XP, Blitz score, accuracy only).
4. **GDPR Art. 17 / CCPA / KVKK Md. 11 Cloud Erasure:**
   - Legal & Privacy Center's **Delete All Local & Cloud Data** deletes both local `SharedPreferences` and Firebase Firestore `/technicians/{uid}` + `/leaderboard/{uid}` records in one tap.

---

## 14. Phase 7 Expansion Plan (v1.6 — 3-Channel PSG Hypnogram Lab, 45 Clinical Cases & Daily Quests) — ✅ Completed

1. **Interactive 3-Channel PSG Sleep Staging & Live Hypnogram Lab (`PsgStagingLabScreen`):**
   - Real-time scrolling 3-channel polysomnography monitor displaying simultaneous **EEG (`C4-M1`)**, **EOG (`LOC/ROC`)**, and **Chin EMG**.
   - Live overnight **AASM Hypnogram** (`W / R / N1 / N2 / N3`) with highlighted REM bars that constructs itself across an 8-epoch overnight clinical sleep study (`22:30` → `04:30`).
   - Opt-in Rewarded Ad **AASM Scoring Cue** and new **`badge_psg_scorer`** (*AASM Sleep Scorer* / *AASM Uyku Skorlayıcı*) badge (9 total badges).
2. **Clinical Board Case Bank Expansion (39 → 45 High-Yield Cases + Custom Waveforms):**
   - **EEG (+2):** Benign Epilepsy with Centrotemporal Spikes (BECTS / Rolandic Spikes), Lateralized Periodic Discharges (LPDs / PLEDs).
   - **EMG/NCS (+2):** Myotonic Discharges ("Dive-Bomber"), Prolonged/Absent F-Waves (Early Guillain-Barré / AIDP).
   - **PSG/Safety (+2):** REM Sleep Behavior Disorder (RBD — REM Without Atonia), ACNS Electrocerebral Inactivity (ECI / Brain Death) Recording Protocol.
3. **Daily Clinical Quests Retention & Policy-Safe Ad Loop (`_DailyQuestsCard`):**
   - 3 daily quests reset per calendar day (Complete 1 Shift, Score ≥80% Accuracy, Complete 1 Interactive Lab).
   - Completing 3/3 unlocks **+100 XP Daily Lab Master Bonus** or optional **2x (+200 XP — Watch Ad)** Rewarded Ad bonus synced directly to Firebase Cloud.

---

## 15. Phase 8 Expansion Plan (v1.7 — Mistake Review Notebook, EP/Acoustics Atlas & Zero-Code Play Release Pipeline) — ✅ Completed

1. **Clinical Mistake Notebook & Spaced-Repetition Drill (`MistakeReviewScreen`):**
   - Automatically records any missed clinical case across all quiz modes and ICU Stat Blitz (`GameState.recordMissedQuestion`).
   - Provides expandable waveform + answer study cards and a focused **Mistake Mastery Drill** that removes mastered cases (`clearMissedQuestion`), awards +25 Bonus XP per cleared case, and unlocks **`badge_error_crusher`** (*Clinical Perfectionist* / *Klinik Hata Avcısı*, 10th badge).
2. **Atlas Expansion with Live Waveform Monitors (`AtlasScreen`):**
   - Added **Evoked Potentials (BAEP E-C-O-L-I, VEP P100, SSEP N9/N13/N20/P37 IONM criteria)** and **Needle EMG Loudspeaker Acoustics & ACNS ECI Brain Death Protocol** with embedded live `NeuroWaveformMonitor` traces.
3. **Zero-Code Production AdMob & Google Play Store Signing Pipeline:**
   - `AdConfig` reads `--dart-define=ADMOB_USE_PROD` and production Banner/Interstitial/Rewarded unit IDs with automatic Google Test ID safety fallback.
   - `.github/workflows/android_release.yml` injects optional GitHub Secrets (`KEYSTORE_*` and `ADMOB_*`) to produce Play Store–signed production `.aab` & `.apk` artifacts without touching source code.
   - Added `tools/prepare_play_release.sh` helper script for generating the RSA-2048 upload keystore and printing SHA-1/SHA-256 fingerprints for Firebase Console + GitHub Secrets.

---

## 16. Phase 9 Expansion Plan (v1.8 — Full German `DE` Localization, Smart Recommendation & Play Store Submission Kit) — ✅ Completed

1. **Full German (`de.json` — Deutsch) Clinical Language Pack (3 Languages: EN / TR / DE):**
   - 100% key and placeholder parity across all **684** canonical clinical ENP keys (`Entwickelt von Kuralgames`), opening the high-eCPM DACH (*MT-F Funktionsdiagnostik*) market and validating the extensible JSON localization architecture.
2. **Smart Next-Shift Recommendation Banner (`HomeShell` + `GameState.weakestModule`):**
   - Dynamically prioritizes pending Mistake Notebook cases or the lowest-mastery clinical module with a 1-tap **Train Now** CTA.
3. **Complete Google Play Store Submission, ASO & Data Safety Kit (`PLAY_STORE_SUBMISSION_KIT.md`):**
   - Ready-to-paste EN/TR/DE store listings, 1:1 Data Safety table, IARC/Health/Ads declarations, and step-by-step AdMob + Keystore Go-Live checklist.

---

## 17. Phase 10 Expansion Plan (v1.9 — Clinical Visualization Overhaul Inspired by MNE-Python, OpenBCI GUI & Visbrain) — ✅ Completed

1. **`NeuroWaveformMonitor` (OpenBCI GUI / PiEEG / EDFbrowser Style):**
   - Dual-layer phosphor CRT outer bloom glow + razor-sharp oscilloscope core + luminous terminal dot & subtle vertical sweep scanline.
   - Precision 200 ms minor / 1 s major clinical EEG grid with `0s..4s` time ticks and right-hand L-shaped calibration bracket (`50 µV • 1s` for EEG/PSG, `5 mV • 5 ms` for NCS/EP).
   - Live animated **5-Band FFT Spectral Power Strip (`δ θ α β γ/EMG`)** matching each of the 45 clinical waveform patterns.
2. **`TenTwentyHeadMap` (MNE-Python `plot_topomap` / EEGLAB Style):**
   - Curved anatomical pinnae & Nasion nose bridge, subtle cortical lobe shading (Frontal/Temporal/Occipital), and Double Banana longitudinal montage chain lines.
   - Live radial **Isopotential Topomap Heatmap & Contour Rings** centered over revealed/selected scalp electrodes.
3. **`PsgStagingLabScreen` & `MontageLabScreen` (Visbrain / EDFbrowser Pro):**
   - Color-filled AASM sleep hypnogram with glowing coral REM blocks, phosphor-glow 3-channel PSG monitor with `75 µV • 1s` N3 reference scale, and phosphor-glow Double Banana phase reversal monitor.

---

## 18. Phase 11 Expansion Plan (v2.0 — Clinical Precision Workstation & Interactive Diagnostics) — ✅ Completed

1. **Interactive Clinical Caliper, Freeze/Resume & Quick Sensitivity Gain (`NeuroWaveformMonitor`):**
   - Added one-tap **`LIVE` / `FREEZE`** waveform pause toggle, **`5 µV / 7 µV / 10 µV`** quick sensitivity cycling (dynamically scaling waveform amplitude and calibration bracket), and horizontal drag-to-measure **Clinical Caliper** (`Δt ms • Hz` for EEG/PSG, `Δt ms` for NCS/EP) with clear button (`×`) and double-tap reset.
   - Automatically shown on full clinical monitors (`height ≥ 165`) while keeping compact Atlas/Splash previews clean.
2. **Real-Time Logarithmic Filter Transfer (Bode) Curve & Phosphor Upgrade (`FilterSandboxScreen`):**
   - Added live logarithmic **Bandpass + Notch Frequency Response (`0.2 Hz → 120 Hz`)** transfer curve with `-3 dB` reference line, LFF/HFF roll-off shading, and sharp 55/60 Hz Notch dip directly beneath the 2-channel EEG monitor.
   - Upgraded `FilterSandboxScreen` traces with 200ms/1s medical grid, dual-layer phosphor CRT glow, and dynamic `50 µV @ $_sensitivityUvMm µV/mm` calibration bracket.
3. **10-20 Anatomical Landmarks & 4-Axis Clinical Competency Radar (`TenTwentyHeadMap` & `CareerScreen`):**
   - Added crisp **`A1`/`A2`** auricular reference labels, midline **`10%–20%`** sagittal measurement ticks, and localized cortical lobe + odd/even hemisphere legend strip (`EN`/`TR`/`DE`).
   - Added glowing **4-Axis Clinical ENP Competency Radar Chart** (`10-20`, `EEG`, `EMG/NCS`, `PSG`) inside the Career screen's Module Mastery card.

---

## 19. Phase 12 Expansion Plan (v2.1 — Complete ENP Curriculum: EP, IONM, Autonomic, VNG, SFEMG, TMS & Neonatal EEG) — ✅ Completed

1. **New 5th Dedicated Clinical Module (`GameModuleId.epIonm` — EP, IONM & Specialized ENP):**
   - Expanded clinical question bank from **45 → 61 cases** with **16 brand-new interactive cases** and **16 dedicated phosphor-glow waveforms** in `NeuroWaveformMonitor`:
     - **Evoked Potentials (+4):** BAEP Retrocochlear / Acoustic Neuroma (prolonged I–III IPL), BAEP Click Polarity & Cochlear Microphonic cancellation, Flash ERG (`a-wave`/`b-wave`), SSEP Signal Averaging ($\text{SNR} \propto \sqrt{N}$).
     - **Intraoperative Neuromonitoring (+4):** TcMEP & TIVA/Bite-Block safety, L4 Pedicle Screw tEMG (`<8 mA` cortical breach), Central Sulcus `N20/P20` Phase Reversal Mapping, CN VII Facial Nerve `A-train` neurotonic bursts.
     - **Autonomic & Cranial Reflexes (+3):** Blink Reflex (`CN V1 → CN VII` R1/R2), Sympathetic Skin Response (`SSR` sudomotor C-fibers), R-R Interval Variation (`RRIV` deep-breathing cardiovagal tone).
     - **Vestibular, Neuromuscular, Neonatal & Sleep (+5):** VNG/ENG Bithermal Caloric (`COWS` rule), Single-Fiber EMG (`SFEMG` MCD Jitter & Blocking), Transcranial Magnetic Stimulation (`TMS` CMCT), Neonatal EEG (`Tracé Alternant` & Delta Brushes), Daytime `MSLT` Narcolepsy criteria (`MSL ≤8 min & ≥2 SOREMPs`).
2. **New Interactive Lab #5 (`IonmAlarmLabScreen` — IONM OR Alarm Lab):**
   - Dual-overlay **Baseline Reference vs Live Current** 3-channel OR monitor (`SSEP`, `TcMEP`, `Free/tEMG`) with real-time vitals strip (`MAP`, `TEMP`, `TIVA/MAC`, `TOF 4/4`) and 6 realistic intraoperative alarm triage scenarios.
   - Unlocks **`badge_or_guardian`** (12th Career badge alongside **`badge_ionm`**) and counts toward Daily Clinical Lab Quests while keeping Firestore `moduleMastery` 100% schema-compatible with live `firestore.rules`.
3. **Atlas Expansion (+4 Live-Waveform Clinical Reference Categories):**
   - Added **IONM**, **Autonomic & Cranial Reflexes**, **Vestibular VNG/ENG & MSLT**, and **SFEMG, TMS & Neonatal EEG** with 11 embedded live waveform monitors across **EN / TR / DE (887 canonical keys)**.

---

## 20. Phase 13 Expansion Plan (v2.2 — Gamified Core Loop Inspired by Duolingo, Full Code & Trivia Crack) — ✅ Completed

1. **Clinical Coins Economy (`NP Coins`), Streak Freeze Shields, 2× XP Boosters & 5 Competitive Leagues (`GameState` + `LabShopSheet`):**
   - Players earn **NP Coins (`🪙`)** from shifts, ICU Blitz, Daily Shifts, Supply Drops, and Patient Case workups (plus an optional **+50 NP Coins** Rewarded Ad Chest).
   - **Lab Supply Shop (`LabShopSheet`)** accessible from the Home AppBar Coins pill lets players buy **Streak Freeze Shields** (auto-protects a 1-day missed Daily Streak), **2× XP Shift Boosters**, **50:50 Clinical Filter Packs (×3)**, and **Full Heart Refills**.
   - **5 Competitive ENP League Tiers** (`Bronze → Silver → Gold → Platinum → Diamond Chief League`) displayed on the Home Hub status strip.
2. **3-Stage Hospital Patient Case Simulator (`PatientCaseSimScreen` — Full Code / Prognosis Style):**
   - 5 unfolding clinical storylines (Pediatric Absence EEG, Carpal Tunnel NCS, Severe OSA PSG, Myasthenia Gravis RNS/SFEMG, Vestibular Schwannoma BAEP/IONM) with **Diagnostic Stability (`100%` HP bar)**, embedded live `NeuroWaveformMonitor` stages, **1–3 Star Ratings (`★★★`)**, **+XP/+Coins**, and the **13th Career Badge (`badge_case_master`)**.
3. **Quiz Lifelines & Combo Fever Mode (`ClinicalQuizScreen`):**
   - Upgraded **`50:50` Lifeline** to consume stored kits or 25 NP Coins immediately (with optional Rewarded Ad fallback), plus **Combo Fever (`FEVER 2.5× 🔥`)** flame styling at streak ≥ 3 and live **`2× XP`** booster indicators across **1,007 localized keys (`EN` / `TR` / `DE`)**.

---

## 21. Phase 14 Expansion Plan (v2.3 — Real Recorded CC0 1.0 Audio Effects System) — ✅ Completed

1. **8 Real Pre-Recorded CC0 1.0 Audio Files (`assets/audio/*.mp3`, 68 KB total, zero procedural/code synthesis):**
   - Bundled universal Android + Web `.mp3` studio recordings from Kenney, Freesound, and OpenGameArt under Public Domain **CC0 1.0** (`assets/audio/ATTRIBUTION.md`) for zero Google Play copyright risk:
     - `sfx_click.mp3` (UI tap), `sfx_correct.mp3` (clinical confirmation chime), `sfx_wrong.mp3` (soft error thud), `sfx_fever.mp3` (Combo Fever streak power-up), `sfx_coin.mp3` (NP Coin chime), `sfx_victory.mp3` (Shift / Patient Case completion fanfare), `sfx_lifeline.mp3` (50:50 lifeline / OR cue), and `sfx_alarm.mp3` (IONM OR alarm & ICU Blitz 10s warning).
2. **Cross-Platform `SoundService` (`lib/services/sound_service.dart` + `audioplayers ^6.1.0`):**
   - 2-player round-robin `AudioPlayer` pool (`PlayerMode.lowLatency` on Android, `PlayerMode.mediaPlayer` on Web) with graceful headless-test and browser-autoplay safety.
   - Persisted `GameState.soundEnabled` preference and live **`Real Audio Effects (CC0)`** toggle in `SettingsScreen` (`EN` / `TR` / `DE` — **1,009 canonical keys**).
3. **Full Gameplay & Lab Audio Integration:**
   - Wired authentic sound cues across `ClinicalQuizScreen`, `TenTwentyGameScreen`, `PatientCaseSimScreen`, `IonmAlarmLabScreen`, `PsgStagingLabScreen`, `BlitzShiftScreen`, `LabShopSheet`, and `ShiftSummaryScreen`.

---

## 22. Phase 15 Expansion Plan (v2.4 — Open-Source Ecosystem Features: Anki/FSRS, EDFbrowser/MNE/YASA & Study Heatmap) — ✅ Completed

1. **Anki / Open Spaced Repetition (`FSRS`) Active-Recall Flashcard Deck (`SrsFlashcardScreen` + `SrsCardState`):**
   - Full FSRS-inspired Stability ($S$), Difficulty ($D$), Repetitions, and Lapses scheduler persisted in `GameState` covering all **61 clinical ENP cases** with live `NeuroWaveformMonitor` front cards and **Again (`1m`) / Hard / Good / Easy** rating buttons.
   - In-session `Again` re-queueing, `+15 XP` & `+5 NP Coins` per reviewed card, real CC0 sound cues, and the **14th Career Badge (`badge_srs_master` — FSRS Recall Scholar)**.
2. **EDFbrowser / MNE-Python / YASA Multi-Channel EEG Montage, Live TFR Spectrogram & EDF+ Annotation Workstation (`EdfWorkstationScreen`):**
   - Real mathematical 7-electrode scalp voltage synthesizer with instant live re-referencing between **Longitudinal Bipolar ("Double Banana")**, **Referential (`A1` Ear)**, and **Common Average Reference (`CAR`)** showing true polarity inversion and CAR contamination.
   - Live `15/30/60 mm/s` timebase, `5/7/10/15 µV/mm` sensitivity, `LIVE/FREEZE` toggle, scrolling `0.5–32 Hz` **Time-Frequency Spectrogram (`inferno` TFR Heatmap)**, and interactive **EDF+ Clinical Event Annotation** challenges (`F7 Spike Focus`, `10 Hz Alpha Burst`, `Fp1 Eye Blink`, `3 Hz Absence`) with an EDF+ Annotation Editor Log.
3. **12-Week (84-Day) Study Consistency Heatmap (`CareerScreen` — Anki Review Heatmap & GitHub Style):**
   - Persisted daily study intensity log (`np_activity_log`) across shifts, Blitz, interactive labs, Patient Cases, and FSRS reviews visualized as an 84-day glowing phosphor activity grid across **1,060 localized keys (`EN` / `TR` / `DE`)**.

---

## 23. Phase 16 Expansion Plan (v2.5 — Policy-Safe AdMob Revenue & Impression Multipliers) — ✅ Completed

1. **Daily Clinical Bonus Wheel (`DailySpinSheet` + `HomeShell` Hub Card):**
   - Animated 8-wedge clinical prize wheel giving **1 Free Daily Spin** + up to **3 Opt-In Rewarded Ad Spins/day** (`+25/+50/+75/+120 NP Coins`, `+100 XP`, `50:50 Filter Pack`, `2× XP Booster`, `Streak Freeze Shield`), powered by real CC0 audio (`sfx_click`, `sfx_coin`, `sfx_victory`) and persisted daily counters in `GameState`.
2. **3-Step Daily Ad Milestone Mega Chest (`LabShopSheet`):**
   - Watching up to 3 opt-in Rewarded Ads/day in the Lab Supply Shop awards `+50 NP Coins` each AND fills a `0/3 → 3/3` progress meter that unlocks the **Mega Clinical Chest (`+150 NP + 1 Streak Freeze + 1 2× XP Booster`)**, dramatically increasing rewarded ad completion rate per DAU.
3. **Safe Anchored Adaptive Banner Expansion (`AdBannerSlot` across 10 High-Dwell Screens):**
   - Anchored cleanly inside `Scaffold.bottomNavigationBar` wrapped in `SafeArea(top: false)` (zero overlap with interactive buttons, 100% Google AdMob accidental-click policy compliant) across `SrsFlashcardScreen`, `EdfWorkstationScreen`, `PatientCaseSimScreen` (Ward, Workup & Summary), `ClinicalQuizScreen`, `ShiftSummaryScreen`, `FilterSandboxScreen`, `PsgStagingLabScreen`, `IonmAlarmLabScreen`, `NcsLabScreen`, and `MontageLabScreen`.
4. **High-Converting Opt-In Rewarded Ad Touchpoints & Interstitial Cadence Tuning:**
   - Added **"Watch Ad: 2× XP & 2× NP Coins"** on `SrsFlashcardScreen` summary (+ policy-safe Interstitial on full deck finish), **"Montage & TFR Hint (Watch Ad)"** inside `EdfWorkstationScreen`, and **"Stabilize Patient (+40% HP — Watch Ad)"** inside `PatientCaseSimScreen` to rescue 3-star ratings.
   - Tuned `AdConfig.interstitialCooldown` from `90s` to `60s` while strictly preserving natural transition gating, UMP/GDPR/CCPA/KVKK consent, and COPPA child-directed compliance across **1,077 localized keys (`EN` / `TR` / `DE`)**.
5. **Next Monetization Phase Roadmap (Google Play Console Setup Required):**
   - **Hybrid IAP + Subscriptions (`in_app_purchase`):** `Remove Ads Forever ($4.99)`, `NeuroPulse Pro ENP Exam Pass ($2.99/mo or $19.99/yr)` with unlimited hearts/hints & ad-free mode, and NP Coin bundles.
   - **AdMob Open Bidding Mediation:** Enable Meta Audience Network, AppLovin, Unity Ads, and ironSource bidding inside AdMob Console to raise rewarded & interstitial eCPM by 30–60% without changing app UX.

---

## 24. Phase 17 Expansion Plan (v2.6 — Google Play Billing IAP, NeuroPulse Pro Subscriptions & `app-ads.txt` Automation) — ✅ Completed

1. **Official Google Play Billing Integration (`in_app_purchase ^3.2.0` + `BillingConfig` + `BillingService`):**
   - Full Play Billing purchase stream, localized currency pricing (`localizedPriceFor`), `completePurchase` acknowledgement, mandatory `restorePurchases`, and idempotent transaction tracking (`_processedTxIds`) preventing duplicate consumable grants.
   - 5 production-ready Play Store SKUs: `neuropulse_pro_yearly` (`\$19.99/yr`), `neuropulse_pro_monthly` (`\$2.99/mo`), `remove_ads_forever` (`\$4.99` one-time), `np_coins_500` (`+500 NP`), and `np_coins_2000` (`+2,000 NP`).
2. **Real Entitlement Enforcement & Pro VIP Perks (`GameState` + `AdService` + `AdBannerSlot`):**
   - **`isAdFree` (`hasRemoveAds || isProSubscriber`):** Immediately hides all `AdBannerSlot` widgets across all 11+ screens via reactive `ValueNotifier` and skips all Interstitial ads.
   - **`NeuroPulse Pro` VIP Perks:** **Unlimited Clinical Hearts (`∞` in AppBar)**, **Instant VIP 2× Rewards (zero waiting on Rewarded Ad touchpoints)**, **Permanent `+50% XP` Career Boost**, and **`PRO VIP` status badges**.
   - Paid entitlements strictly survive `GameState.resetAllProgress()` per Google Play Billing policy.
3. **Storefront UI & Regulatory Compliance (`ProStoreSheet`, `HomeShell`, `LabShopSheet`, `SettingsScreen`):**
   - Accessible from Home Hub (`PRO` gold pill), Lab Supply Shop upgrade banner, and Settings screen (plus dedicated **Restore Purchases** action).
   - Displays transparent US FTC / EU Consumer Rights / Türkiye 6502 TKHK subscription auto-renewal & cancellation terms plus a COPPA guardian reminder for minor-protected profiles.
4. **`app-ads.txt` CI Automation & Monetization Guide:**
   - Added [docs/app-ads.txt](docs/app-ads.txt), automatic `ADMOB_PUBLISHER_ID` + `APP_ADS_EXTRA_LINES` publishing inside `.github/workflows/deploy_pages.yml`, and [docs/PLAY_STORE_MONETIZATION_GUIDE.md](docs/PLAY_STORE_MONETIZATION_GUIDE.md) across **1,114 localized keys (`EN` / `TR` / `DE`)**.

---

## 25. Phase 18 Expansion Plan (v2.7 — Upgraded Clinical Settings Center & 6-Language Expansion) — ✅ Completed

1. **6-Language Global Localization (`EN` / `TR` / `DE` / `ES` / `FR` / `AR` with Native RTL):**
   - Expanded `SupportedLanguage.all` from 3 to **6 languages** (`English`, `Türkçe`, `Deutsch`, `Español`, `Français`, `العربية`) with `1,139` verified keys per locale (`python3 tools/i18n_tool.py check`), full RTL support for Arabic, and one-tap **Match Device Language** detection.
2. **Flagship 6-Card Clinical Settings Center (`SettingsScreen` + `GameState` + `SoundService` + `NeuroWaveformMonitor`):**
   - **Technician Account & Cloud Sync Card:** Shows Rank, XP, Active Plan badge (`PRO VIP` / `AD-FREE` / `FREE`), and one-tap Firebase Cloud Sync / Google Sign-In.
   - **Language & Region Grid:** 2-column 6-language selector grid with active indicator, RTL badge, and `Match Device Language` shortcut.
   - **Audio & Haptics:** Real CC0 sound toggle + **Master Volume Slider (`20%–100%`)** synced live to `SoundService` + **Test Sound** button + haptic feedback toggle.
   - **Clinical Display & Study Goal:** **Daily Clinical Goal (`5/10/20`)** with live daily progress bar, **Clinical Text Readability Scale (`100% / 115% / 125%`)** wired into `MaterialApp.builder`, **High-Contrast Waveform Grid** wired into `NeuroWaveformMonitor._drawMedicalGrid`, and 10-20 Pro Mode.
   - **Progress Export:** One-tap **Copy Clinical Progress Report** to clipboard alongside Kuralgames branding & privacy controls.



