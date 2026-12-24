# NeuroPulse Lab — Google Play Billing (IAP), AdMob Mediation & `app-ads.txt` Kurulum Rehberi

Bu rehber, **Kuralgames** tarafından geliştirilen **NeuroPulse Lab** (`com.kuralgames.neuropulselab`) uygulamasında gerçek reklam gelirlerini, uygulama içi satın almaları (IAP) ve abonelikleri Google Play Console üzerinden dakikalar içinde canlıya almanız için hazırlanmıştır.

---

## 1. Google Play Console — Uygulama İçi Ürünler & Abonelikler (Exact Product IDs)

Google Play Console → **Monetize with Play (Para Kazanın)** bölümünde aşağıdaki **tam olarak aynı SKU / Ürün Kimliklerini** tanımlayın:

### A) Abonelikler (Subscriptions)
| Product ID | Tür | Önerilen Fiyat | Uygulama İçi Avantajlar |
| :--- | :--- | :--- | :--- |
| `neuropulse_pro_yearly` | Yıllık Abonelik | `\$19.99 / yıl` (~699 TL) | Reklamsız (Banner + Geçiş + Anında VIP Ödüller), Sınırsız Kalp (`∞`), Kalıcı `+%50 XP`, `PRO VIP` Rozeti |
| `neuropulse_pro_monthly` | Aylık Abonelik | `\$2.99 / ay` (~99 TL) | Tüm Pro VIP avantajları, esnek aylık plan |

### B) Tek Seferlik ve Tüketilebilir Ürünler (In-app products)
| Product ID | Tür | Önerilen Fiyat | Uygulama İçi Teslimat |
| :--- | :--- | :--- | :--- |
| `remove_ads_forever` | Non-consumable (Tek Seferlik) | `\$4.99` (~179 TL) | Tüm Banner ve Geçiş (Interstitial) reklamlarını kalıcı olarak kaldırır |
| `np_coins_500` | Consumable (Tüketilebilir) | `\$1.99` (~69 TL) | Hesaba anında `+500 NP Coin` ekler |
| `np_coins_2000` | Consumable (Tüketilebilir) | `\$4.99` (~179 TL) | Hesaba anında `+2.000 NP Coin` ekler |

> **Yasal & Politika Notu:** Uygulama içinde `Restore Purchases` (Satın Almaları Geri Yükle), şeffaf abonelik yenileme/iptal bildirimi ve COPPA 13 yaş altı veli uyarısı yerleşik olarak aktiftir.

---

## 2. Gerçek AdMob Gelirlerini & `app-ads.txt` Doğrulamasını Açma

GitHub deposunda **Settings → Secrets and variables → Actions** menüsünden aşağıdaki gizli anahtarları (Repository Secrets) ekleyin:

1. `ADMOB_PUBLISHER_ID` → `pub-XXXXXXXXXXXXXXXX` (GitHub Pages'de `app-ads.txt` dosyasını otomatik canlıya alır)
2. `ADMOB_APP_ID` → `ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY`
3. `ADMOB_BANNER_ID` → `ca-app-pub-XXXXXXXXXXXXXXXX/BBBBBBBBBB`
4. `ADMOB_INTERSTITIAL_ID` → `ca-app-pub-XXXXXXXXXXXXXXXX/IIIIIIIIII`
5. `ADMOB_REWARDED_ID` → `ca-app-pub-XXXXXXXXXXXXXXXX/RRRRRRRRRR`
6. *(İsteğe bağlı)* `APP_ADS_EXTRA_LINES` → AdMob Uyumlaştırma (Mediation) iş ortaklarının ek `app-ads.txt` satırları

### Önemli: Google Play Store Geliştirici Web Sitesi
- Google Play Console → **Store settings** → **Website** alanına `https://dogme09.github.io/neuropulse-lab/` (veya özel domaininiz `https://kuralgames.com`) girin.
- AdMob tarayıcısı `app-ads.txt` dosyasını kök dizinden (`https://dogme09.github.io/app-ads.txt` veya özel domaininizde `https://kuralgames.com/app-ads.txt`) okur.
- Özel bir domain (ör. `kuralgames.com`) kullanırsanız, `build/web/app-ads.txt` dosyasını doğrudan kök dizinde yayınlamanız yeterlidir.

---

## 3. AdMob Open Bidding (Uyumlaştırma) ile eCPM'yi %30–%60 Artırma

AdMob Konsolu → **Mediation → Bidding** bölümünden uygulama kodunu değiştirmeden veya ilgili adaptörleri ekleyerek şu ağları açık artırmaya bağlayabilirsiniz:
- **Meta Audience Network**
- **AppLovin**
- **Unity Ads**
- **ironSource / LevelPlay**

Bu sayede özellikle **Günlük Bonus Çarkı**, **3/3 Mega Sandık** ve **Hasta Stabilizasyon** Ödüllü Reklamlarında birden fazla reklam ağı aynı anda teklif vererek bin gösterim başı geliri (eCPM) yükseltir.
