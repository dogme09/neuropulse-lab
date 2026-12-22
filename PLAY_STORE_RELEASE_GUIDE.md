# Google Play Store & AdMob Release Guide — NeuroPulse Lab (Kuralgames)

> **Package ID:** `com.kuralgames.neuropulselab`  
> **Developer:** Kuralgames  
> **Target SDK:** Android API 35 (`minSdk 23`)

---

## 1. Switch Google AdMob from Test Mode to Production

Currently, NeuroPulse Lab uses **Google's official Android test AdMob IDs** so QA and development never trigger invalid-traffic suspensions. Before uploading to Google Play Console:

1. Create an Android app in [Google AdMob](https://apps.admob.com) named **NeuroPulse Lab** (`com.kuralgames.neuropulselab`).
2. Create three Ad Units:
   - **Banner** (Home & Atlas bottom banner)
   - **Interstitial** (Frequency-capped between shifts)
   - **Rewarded** (Refill Hearts, Clinical Hint, 2x Shift XP)
3. Update `android/app/src/main/AndroidManifest.xml`:
   Replace `ca-app-pub-3940256099942544~3347511713` with your production **AdMob App ID**.
4. Update `lib/config/ad_config.dart`:
   - Fill `_prodAndroidBannerId`, `_prodAndroidInterstitialId`, and `_prodAndroidRewardedId`.
   - Set `static const bool useTestAds = false;`.
5. Host an `app-ads.txt` file on Kuralgames' developer website domain listed in Google Play Console.

---

## 2. Create Your Upload Keystore & Build Signed `.aab`

Generate a Play App Signing upload keystore once (store it safely outside Git):

```bash
keytool -genkey -v -keystore upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias kuralgames-upload
```

Copy `android/key.properties.example` to `android/key.properties` and fill your passwords/path, then build the signed Google Play App Bundle:

```bash
flutter build appbundle --release
```

Upload `build/app/outputs/bundle/release/app-release.aab` to Google Play Console.

---

## 3. Adding New Languages (Beyond English & Turkish)

NeuroPulse Lab uses English (`en`) as its canonical base:

1. Copy `assets/i18n/en.json` to `assets/i18n/<iso_code>.json` (e.g., `de.json`, `es.json`, `ar.json`).
2. Translate the values while keeping JSON keys unchanged.
3. Add a `SupportedLanguage` entry to `SupportedLanguage.all` in `lib/l10n/app_localizations.dart`.

Missing keys automatically fall back to English.

---

## 4. Google Play Store Listing Copy (EN & TR)

### English (Default Store Listing)
- **Title:** `NeuroPulse Lab: EEG & EMG Game`
- **Short Description:** `Interactive EEG, 10-20, EMG/NCS & PSG training game for ENP techs by Kuralgames.`
- **Full Description:**
  Master clinical electroneurophysiology through interactive simulations! Designed by **Kuralgames** for ENP students, hospital technicians, and board exam candidates (R.EEG T., R.NCS.T., RPSGT).
  - **10-20 Electrode Placement Lab:** Tap exact scalp landmarks with optional Pro Mode.
  - **Live EEG Waveform & Artifact Lab:** Read real-time animated alpha, beta, theta, delta, 3 Hz spike-and-wave, K-complex/spindles, eye blink, 60 Hz mains, EMG, EKG & electrode pop traces.
  - **EMG, Nerve Conduction (NCS) & Evoked Potentials:** Practice NCV calculations, Carpal Tunnel, conduction block, fibrillations, VEP P100, H-reflex & BAEP.
  - **PSG & Lab Safety:** Score AASM sleep stages, apneas, bipolar phase reversal, filter effects & electrical safety.
  - **Pocket Clinical Atlas:** Quick-study formulas & diagnostic rules.

### Turkish (Türkçe Mağaza Metni)
- **Başlık:** `NeuroPulse Lab: EEG & EMG Oyunu`
- **Kısa Açıklama:** `Elektronörofizyoloji teknikerleri için EEG, 10-20, EMG & PSG eğitim oyunu.`
- **Tam Açıklama:**
  **Kuralgames** tarafından elektronörofizyoloji (ENF) öğrencileri ve klinik teknikerleri için geliştirilen etkileşimli mobil eğitim oyunu!
  - **10-20 Elektrot Yerleşim Laboratuvarı:** Anatomik baş haritası üzerinde dokunarak pratik yapın (Pro Mod destekli).
  - **Canlı EEG Dalga & Artefakt Labı:** Alfa, Beta, Teta, Delta, 3 Hz diken-dalga, uyku iğciği/K-kompleks, göz kırpma, 50/60 Hz parazit, EMG, EKG ve elektrot pop traselerini canlı okuyun.
  - **EMG, Sinir İletim (SİÇ) & Uyarılmış Potansiyeller:** SİH hesaplama, Karpal Tünel, iletim bloğu, fibrilasyon, VEP P100, H-refleksi ve BAEP vakaları.
  - **PSG & Klinik Güvenlik:** AASM uyku evrelemesi, obstrüktif/santral apne, faz terslenmesi, filtre ve empedans yönetimi.

---

## 5. Google Play Data Safety & Policy Checklist
- **Ads:** Declare "Yes, my app contains ads" (Google AdMob SDK).
- **Data Safety:** Disclose Advertising ID / Device ID collected by Google Mobile Ads SDK for advertising & analytics; encrypted in transit. No personal health information (PHI) is collected.
- **Medical Disclaimer:** Clearly noted in-app under Settings → About that NeuroPulse Lab is an educational training simulator, not a diagnostic medical device.
