# NeuroPulse Lab — Electroneurophysiology (ENP) Educational Mobile Game

**Developed by Kuralgames** (*Kuralgames tarafından geliştirildi*)  
Google Play Store Package ID: `com.kuralgames.neuropulselab`

NeuroPulse Lab is an interactive clinical training mobile game built with **Flutter** for Electroneurophysiology (ENP / ENF) students, hospital technicians, and board exam candidates (R.EEG T., R.NCS.T., RPSGT, KPSS ENF).

---

## Key Clinical Modules & Interactive Labs

1. **10-20 Scalp Electrode Placement Lab:** Interactive anatomical head diagram with Nasion/Inion/A1/A2 landmarks, 19 standard 10-20 positions, anatomical clue rounds, and Pro Mode (hidden labels).
2. **Live EEG Waveform & Artifact Lab:** Real-time animated multi-channel oscilloscope covering Alpha, Beta, Theta, Delta, 3 Hz Spike-and-Wave, Sleep Spindles & K-Complexes, Eye Blink, 50/60 Hz Mains, EMG Muscle, EKG, and Electrode Pop artifacts.
3. **EMG, Nerve Conduction (NCS) & Evoked Potentials:** Motor NCV calculation, Carpal Tunnel Syndrome, Ulnar Conduction Block, Needle EMG Fibrillations & Myopathic MUAPs, VEP P100, H-Reflex, and BAEP (Waves I–V).
4. **PSG & Lab Safety:** AASM sleep staging (`N3`, `REM`), Obstructive vs. Central Apnea, bipolar polarity rules, HFF filter distortion, impedance standards (`<5 kΩ`), and ICU electrical safety.
5. **Interactive EEG Filter & Impedance Sandbox:** Live raw vs. filtered oscilloscope with interactive `LFF`, `HFF`, `50/60 Hz Notch`, `Sensitivity (µV/mm)`, and `Electrode Impedance (kΩ)` controls.
6. **Interactive Bipolar Phase Reversal (Polarity) Lab:** Live 4-channel Double Banana chain (`Fp1-F3`, `F3-C3`, `C3-P3`, `P3-O1`) teaching ACNS `G1 - G2` localization and end-of-chain phenomena.
7. **Daily Clinical Shift, Board Exam Shift, Case-by-Case Review & Pocket Clinical Atlas.**

---

## English-First Extensible Localization (`en` + `tr`)

English (`assets/i18n/en.json`) is the canonical base dictionary with automatic fallback.

```bash
# Validate key & placeholder parity across all language packs
python3 tools/i18n_tool.py check

# Scaffold a new language (e.g. German 'de' or Spanish 'es')
python3 tools/i18n_tool.py scaffold de
```

Then add one `SupportedLanguage` entry to `SupportedLanguage.all` in `lib/l10n/app_localizations.dart`.

---

## Google AdMob & Play Store Release

- Monetization powered by `google_mobile_ads` (Adaptive Banner, cooldown-guarded Interstitial, Rewarded Ads for Hearts / Hints / 2x XP) plus **Google UMP Consent SDK**.
- Switch from test IDs to production in `lib/config/ad_config.dart` and `android/app/src/main/AndroidManifest.xml`.
- Full launch checklist, keystore instructions, and EN/TR Play Store descriptions are in [`PLAY_STORE_RELEASE_GUIDE.md`](PLAY_STORE_RELEASE_GUIDE.md).
- Automated Android `.aab`/`.apk` CI workflow: [`.github/workflows/android_release.yml`](.github/workflows/android_release.yml).
- Bilingual Privacy Policy & `app-ads.txt` template: [`docs/privacy-policy.html`](docs/privacy-policy.html).

---

## Quick Development Commands

```bash
flutter pub get
flutter analyze
flutter test
flutter build appbundle --release
```
