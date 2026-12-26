# NeuroPulse Lab — Google Play Store Yayına Hazırlık & Mağaza Kiti (`v2.8.0`)

**Geliştirici:** Kuralgames  
**Paket Adı (Application ID):** `com.kuralgames.neuropulselab`  
**Hedef SDK:** Android 16 (`targetSdk = 36`, `compileSdk = 36`) — Google Play Ağustos 2026 politikasıyla %100 uyumlu  
**Desteklenen Diller (6):** İngilizce (`en-US`), Türkçe (`tr-TR`), Almanca (`de-DE`), İspanyolca (`es-ES`), Fransızca (`fr-FR`), Arapça RTL (`ar`)

---

## 1. Canlı Yasal & Web URL'leri (Play Console'a Doğrudan Yapıştırın)

| Play Console Alanı | Canlı URL |
| :--- | :--- |
| **Gizlilik Politikası (Privacy Policy URL)** | `https://dogme09.github.io/neuropulse-lab/privacy-policy.html` |
| **Hesap & Veri Silme URL'si (Delete Account URL)** | `https://dogme09.github.io/neuropulse-lab/account-deletion.html` |
| **KVKK Aydınlatma Metni (Türkiye)** | `https://dogme09.github.io/neuropulse-lab/kvkk.html` |
| **Kullanım Şartları & Tıbbi Uyarı** | `https://dogme09.github.io/neuropulse-lab/terms-of-use.html` |
| **Geliştirici Web Sitesi (Store Settings → Website)** | `https://dogme09.github.io/neuropulse-lab/` |
| **Canlı `app-ads.txt`** | `https://dogme09.github.io/neuropulse-lab/app-ads.txt` |

---

## 2. Hazır Mağaza Görselleri (`docs/store-assets/`)

Play Console → **Grow → Store presence → Main store listing** alanına doğrudan yüklenebilir:
- **Uygulama İkonu (`512×512` PNG):** `docs/store-assets/play_store_icon_512x512.png`
- **Özellik Grafiği / Feature Graphic (`1024×500` PNG):** `docs/store-assets/play_store_feature_graphic_1024x500.png`
- **Ekran Görüntüleri:** Canlı Web uygulamasını (`https://dogme09.github.io/neuropulse-lab/`) veya Android emülatör/cihazı `1080×1920` (9:16) boyutta açıp en az 4 ekran görüntüsü alın:
  1. Ana Vardiya & Günlük Görevler Ekranı
  2. 10-20 Elektrot Yerleştirme & Kortikal Harita
  3. Canlı EEG Dalga Formu / Filtre / EDF+ İş İstasyonu
  4. PSG Uyku Evreleme / IONM Ameliyathane Alarm Labı

---

## 3. 6 Dilde Mağaza Metinleri (Play Console Store Listings)

### English (`en-US`) — Default Language
- **App Name (≤30):** `NeuroPulse Lab: EEG & ENP Sim`
- **Short Description (≤80):** `Master EEG, 10-20 placement, EMG/NCS, PSG & IONM with interactive clinical labs.`
- **Full Description:**
```text
NeuroPulse Lab — Developed by Kuralgames — is the interactive clinical simulator and training game built for Electroneurophysiology (ENP) students, neurodiagnostic technologists (R. EEG T., CNIM, RPSGT), and neurology learners.

HANDS-ON CLINICAL LABS (10 INTERACTIVE SIMULATORS)
• 10-20 International Electrode Placement Lab with cortical lobes & odd/even hemisphere rules
• Live Multi-Channel EEG Monitor with Freeze/Resume, Gain (5/7/10 µV/mm), and Drag-to-Measure Clinical Calipers
• Interactive EEG Filter & Impedance Sandbox with real-time LFF/HFF/60 Hz Notch & Bode Transfer Curve
• Double Banana Bipolar Polarity & Phase Reversal Lab (ACNS G1–G2 rules)
• EDF+ Clinical Workstation with live montage switching & event annotation
• EMG / NCS Nerve Conduction Velocity Calculator & Waveform Lab
• PSG Polysomnography Sleep Staging Lab (3-channel EOG/EEG/EMG + Hypnogram)
• IONM Intraoperative Alarm Lab (SSEP/MEP/EMG & OR vitals response)
• Multi-Stage Hospital Patient Case Simulator with 3-star clinical grading
• FSRS Spaced Repetition Flashcards, 90-Second Blitz Shift & Mistake Mastery Notebook

STUDY SMART & COMPETE
• 6 Languages built-in: English, Türkçe, Deutsch, Español, Français & العربية (full RTL)
• Daily Clinical Shifts, 3/3 Quests, 84-Day Study Heatmap & 4-Axis Competency Radar
• Optional Google Sign-In for EU (europe-west1) Cloud Sync & Global ENP Leaderboard
• 100% playable offline — no account required

MEDICAL DISCLAIMER
NeuroPulse Lab by Kuralgames is strictly an educational training simulator. It is NOT an FDA-cleared or CE-marked medical device and must never be used for real patient diagnosis or clinical decision-making.
```

### Türkçe (`tr-TR`)
- **Uygulama Adı (≤30):** `NeuroPulse Lab: EEG & ENF`
- **Kısa Açıklama (≤80):** `EEG, 10-20 elektrot, EMG/NCS, PSG ve IONM eğitimi için interaktif klinik oyun.`
- **Tam Açıklama:**
```text
Kuralgames tarafından geliştirilen NeuroPulse Lab; Elektronörofizyoloji (ENF) öğrencileri, teknikerleri ve nörodiagnostik alanında kendini geliştirmek isteyenler için tasarlanmış interaktif bir klinik eğitim simülatörü ve oyunudur.

10 İNTERAKTİF KLİNİK LABORATUVAR
• 10-20 Uluslararası Elektrot Yerleştirme ve kortikal lob haritası
• Canlı Çok Kanallı EEG Monitörü: Dondur/Devam, Kazanç (5/7/10 µV/mm) ve Sürükle-Ölç Kumpas
• İnteraktif EEG Filtre & Empedans Laboratuvarı (LFF/HFF/60 Hz Çentik + Bode Eğrisi)
• Bipolar Montaj & Faz Terslenmesi (Double Banana G1–G2 kuralları)
• EDF+ Klinik İş İstasyonu (canlı montaj değiştirme ve olay işaretleme)
• EMG / NCS Sinir İleti Hızı Hesaplayıcı ve Dalga Formu Labı
• PSG Uyku Evreleme Laboratuvarı (EEG/EOG/EMG + Hipnogram)
• IONM Ameliyathane Alarm Labı (SSEP/MEP/EMG ve vital takip)
• Çok Aşamalı Hastane Vaka Simülatörü (3 yıldızlı klinik değerlendirme)
• FSRS Aralıklı Tekrar Kartları, 90 Saniye Hızlı Vardiya ve Hata Defteri

AKILLI ÇALIŞ & YARIŞ
• 6 Dil Desteği: Türkçe, İngilizce, Almanca, İspanyolca, Fransızca ve Arapça (tam RTL)
• Günlük Klinik Vardiyalar, 84 Günlük Çalışma Isı Haritası ve 4 Eksenli Yetkinlik Radarı
• İsteğe bağlı Google Girişi ile Avrupa (europe-west1) Bulut Eşitleme ve Küresel Liderlik Tablosu
• Hesap açmadan %100 çevrimdışı oynanabilir

TIBBİ CİHAZ UYARISI
Kuralgames yapımı NeuroPulse Lab yalnızca eğitim simülasyonudur. Tıbbi cihaz değildir (TİTCK/FDA/CE onaylı tanı aracı değildir); gerçek hasta tanı ve tedavisinde kesinlikle kullanılamaz.
```

### Deutsch (`de-DE`)
- **App-Name (≤30):** `NeuroPulse Lab: EEG & MT-F`
- **Kurzbeschreibung (≤80):** `EEG, 10-20-System, EMG/NLG, PSG & IONM interaktiv im Klinik-Simulator trainieren.`
- **Vollständige Beschreibung:**
```text
NeuroPulse Lab von Kuralgames ist der interaktive Lernsimulator für MT-F-Auszubildende, Neurophysiologie-Fachkräfte und Studierende. Trainiere 10-20-Elektrodenplatzierung, Live-EEG-Wellenformen mit Messzirkel, LFF/HFF-Filter & Bode-Diagramm, Phasenumkehr, EDF+-Montagen, EMG/NLG-Leitgeschwindigkeit, PSG-Schlafstadien, IONM-OP-Alarme, Krankenhausfälle und FSRS-Lernkarten in 6 Sprachen (DE/EN/TR/ES/FR/AR). Komplett offline nutzbar; optionaler Google-Cloud-Sync (EU europe-west1). Nur zu Bildungszwecken — kein Medizinprodukt nach EU MDR.
```

### Español (`es-ES`)
- **Nombre (≤30):** `NeuroPulse Lab: EEG y ENP`
- **Descripción corta (≤80):** `Domina EEG, sistema 10-20, EMG/VCN, PSG e IONM con simuladores clínicos.`
- **Descripción completa:**
```text
NeuroPulse Lab de Kuralgames es el simulador educativo interactivo para estudiantes y técnicos de Electroneurofisiología. Practica colocación 10-20, monitor EEG en vivo con calibrador, filtros LFF/HFF y curva de Bode, inversión de fase bipolar, estación EDF+, velocidad de conducción nerviosa EMG/VCN, estadificación del sueño PSG, alarmas quirúrgicas IONM, casos clínicos y tarjetas FSRS en 6 idiomas. Funciona sin conexión; sincronización opcional en Google Cloud (UE europe-west1). Solo uso educativo — no es un dispositivo médico.
```

### Français (`fr-FR`)
- **Nom (≤30):** `NeuroPulse Lab : EEG & ENP`
- **Brève description (≤80):** `Maîtrisez EEG, 10-20, EMG/VCN, PSG et IONM grâce à 10 laboratoires cliniques.`
- **Description complète:**
```text
NeuroPulse Lab de Kuralgames est le simulateur pédagogique interactif dédié aux étudiants et techniciens en électroneurophysiologie. Entraînez-vous au placement 10-20, au moniteur EEG en direct avec pied à coulisse, aux filtres LFF/HFF et courbe de Bode, à l'inversion de phase, au poste EDF+, aux vitesses EMG/VCN, au sommeil PSG, aux alarmes IONM, aux cas patients et aux cartes FSRS en 6 langues. Jouable hors ligne ; synchronisation cloud UE (europe-west1) facultative. Simulation éducative uniquement — pas un dispositif médical.
```

### العربية (`ar`)
- **الاسم (≤30):** `NeuroPulse Lab: محاكي EEG`
- **وصف قصير (≤80):** `تدرّب على EEG ونظام 10-20 وEMG/NCS وPSG وIONM عبر مختبرات سريرية تفاعلية.`
- **الوصف الكامل:**
```text
تطبيق NeuroPulse Lab من Kuralgames هو محاكي تعليمي تفاعلي لطلاب وفنيي الفسيولوجيا العصبية السريرية. تدرّب على وضع أقطاب 10-20، ومراقب EEG المباشر مع أداة القياس، ومختبر المرشحات ومنحنى بود، وانعكاس الطور، ومحطة EDF+، وسرعة التوصيل العصبي EMG/NCS، وتصنيف مراحل النوم PSG، وإنذارات العمليات IONM، والحالات السريرية، وبطاقات FSRS بـ 6 لغات مع دعم كامل للغة العربية (RTL). يعمل دون اتصال مع مزامنة سحابية اختيارية في أوروبا (europe-west1). للتعليم فقط — ليس جهازاً طبياً.
```

---

## 4. Google Play Console — Zorunlu Beyan Cevapları (App Content)

### A) Data Safety (Veri Güvenliği Formu)
- **Does your app collect or share any of the required user data types?** → **Yes**
- **Is all of the user data collected by your app encrypted in transit?** → **Yes** (HTTPS / TLS — Firebase & AdMob)
- **Account creation:** Users can optionally sign in with Google (`Firebase Auth`), and playing offline without an account is supported.
- **Delete account URL:** `https://dogme09.github.io/neuropulse-lab/account-deletion.html`
- **Collected / Shared Data Types:**
  - **Device or other IDs (Advertising ID):** Collected & Shared (by Google AdMob SDK) → Purpose: Advertising or marketing, Fraud prevention / analytics → Optional (users can opt out via Non-Personalized Ads / UMP).
  - **Personal info → Name / User IDs (Google Display Name & Firebase UID):** Collected ONLY if user optionally signs in with Google → Not shared with third-party advertisers → Purpose: App functionality (Cloud Sync & anonymized Leaderboard).
  - **App activity / App interactions / Crash & Diagnostics:** Collected by AdMob / Google Play Billing → Purpose: Analytics, Advertising, App functionality.
  - **Financial info → Purchase history:** Collected by Google Play Billing → Purpose: App functionality (entitlements: Pro VIP, Remove Ads, NP Coins).
  - **Health and fitness:** **NO** (zero real patient data / PHI is ever collected).

### B) Ads, Target Audience, IARC & Health Declarations
- **Contains Ads?** → **Yes** (Google AdMob Banner, Interstitial, Rewarded)
- **Target Age Group:** **16–17** and **18 and over** (Üniversite öğrencileri & klinik teknikerler; ayrıca uygulama içinde 16 yaş altı seçilirse COPPA korumalı G-dereceli kişiselleştirilmemiş reklam modu otomatik açılır).
- **Content Rating (IARC):** Eğitim / Simülasyon, şiddet/kumar/uygunsuz içerik yok → **PEGI 3 / Everyone (E)**.
- **Health Apps Declaration:** **My app does not have any health features** VEYA **Medical Reference and Education** (yalnızca eğitim simülasyonu, gerçek hasta teşhis/tedavisi yok).
- **Category & Tags:** `Education` (veya `Medical` — Education kategorisi keşfedilebilirlik ve daha hızlı inceleme için önerilir).

---

## 5. Tek Seferlik Üretim Kurulumu (Sadece Sizin Hesap Bilgilerinizle Yapılacak 4 Adım)

Kod tabanı, yasal belgeler, görseller ve CI hattı **%100 hazır**. Play Console'a son yüklemeden önce sadece kendi kişisel hesap anahtarlarınızı bağlamanız gerekir:

### Adım 1 — Yükleme Anahtarı (Upload Keystore) Oluşturun
Bilgisayarınızda (veya güvenli bir terminalde) aşağıdaki yardımcı betiği çalıştırın:
```bash
bash tools/generate_keystore.sh
```
Bu betik `upload-keystore.jks` dosyasını oluşturur, **SHA-1 / SHA-256 parmak izlerini** (Firebase Console için) ve GitHub'a yapıştıracağınız **`KEYSTORE_BASE64`** değerini ekrana yazar. `upload-keystore.jks` dosyasını asla Git'e göndermeyin; şifreli bir yedekte saklayın.

### Adım 2 — GitHub Repository Secrets Ekleyin (`dogme09/neuropulse-lab` → Settings → Secrets → Actions)
| Secret Adı | Değer |
| :--- | :--- |
| `KEYSTORE_BASE64` | `generate_keystore.sh` çıktısındaki tek satır base64 metin |
| `KEYSTORE_PASSWORD` | Keystore parolanız |
| `KEY_PASSWORD` | Anahtar parolanız |
| `KEY_ALIAS` | `upload` (veya seçtiğiniz alias) |
| `ADMOB_PUBLISHER_ID` | `pub-XXXXXXXXXXXXXXXX` (canlı `app-ads.txt` için) |
| `ADMOB_APP_ID` | `ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY` |
| `ADMOB_BANNER_ID` | `ca-app-pub-XXXXXXXXXXXXXXXX/BBBBBBBBBB` |
| `ADMOB_INTERSTITIAL_ID` | `ca-app-pub-XXXXXXXXXXXXXXXX/IIIIIIIIII` |
| `ADMOB_REWARDED_ID` | `ca-app-pub-XXXXXXXXXXXXXXXX/RRRRRRRRRR` |

### Adım 3 — Üretim AAB'sini GitHub Actions ile Üretin
GitHub → **Actions → Build Android Play Store AAB & APK → Run workflow** ekranında **`require_production_secrets = true`** seçip çalıştırın:
- Tüm 8 imzalama + AdMob sırrının eksiksiz olduğu doğrulanır (eksik varsa test/debug derlemesini yanlışlıkla Play Store'a yüklemenizi önlemek için derlemeyi durdurur).
- İmzalı `neuropulse-lab-playstore-aab` (`.aab`) + **Play Vitals çökme çözümleme dosyası** (`neuropulse-lab-proguard-mapping` → `mapping.txt`) otomatik üretilir!

### Adım 4 — Play Console Son Kontrol & Kapalı Test / Yayın
1. **Play App Signing SHA-1 & SHA-256:** İlk `.aab` yüklemesinden sonra Play Console → **Setup → App signing** sayfasındaki **App signing key certificate** SHA-1 ve SHA-256 parmak izlerini Firebase Console → Project Settings → Android App (`com.kuralgames.neuropulselab`) altına ekleyin (Google Sign-In'in Play Store'dan inen sürümde çalışması için şarttır!).
2. **Google Play Billing 5 SKU:** `docs/PLAY_STORE_MONETIZATION_GUIDE.md` içindeki 5 ürün kimliğini (`neuropulse_pro_yearly`, `neuropulse_pro_monthly`, `remove_ads_forever`, `np_coins_500`, `np_coins_2000`) Play Console → Monetize altında aktifleştirin.
3. **Kişisel Play Hesabı Kapalı Test Kuralı:** Kişisel geliştirici hesabınız 13 Kasım 2023 sonrası açıldıysa Google Play, üretime geçmeden önce **en az 12 test kullanıcısının 14 gün boyunca** kapalı test kanalına katılmasını ister; `app-release.aab` dosyasını önce **Closed testing** kanalına yükleyip ardından Production'a geçirin.
