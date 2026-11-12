# 💊 İlaç ve Vitamin Hatırlatıcısı

Flutter ile yazılmış, **iOS görünümlü**, **Türkçe / İngilizce** ve **koyu mod** destekli
ilaç & vitamin hatırlatıcısı. Tek bir kod tabanı ile **Android** ve **iOS** üzerinde çalışır.

> Bu depo uygulamanın kaynak kodunu içerir. `android/` ve `ios/` klasörleri Flutter
> tarafından üretildiği için depoya eklenmedi; `tool/setup.sh` bunları senin makinende
> oluşturur ve bildirim için gereken ayarları otomatik uygular.

---

## ✨ Özellikler

| | |
|---|---|
| 📲 **İzin ekranı** | İlk açılışta bildirim ve alarm izinleri tek ekranda istenir |
| 💊 **İlaç / vitamin ekleme** | İsim, doz (örn. “1 tablet”), tür (hap, şurup, damla, iğne, vitamin…), not |
| ⏰ **Saat belirleme** | Bir ilaca birden fazla saat ekleyebilirsin (örn. 08:00 ve 20:00) |
| 🔁 **Kullanım sıklığı** | **Her gün** veya **belirli günler** (Pzt…Paz) |
| 🔔 **Zamanında bildirim** | Seçtiğin saatlerde cihazın kendi bildirim sistemi ile hatırlatma |
| ✅ **Günlük takip** | Bugünkü dozları “alındı / atlandı” olarak işaretleme, ilerleme halkası |
| 🌙 **Koyu mod** | Sistem / Açık / Koyu seçimi + iOS koyu paleti |
| 🌍 **Türkçe & İngilizce** | Sistem dilini takip eder, istersen sabit dil seçebilirsin |
| 🕐 **Saat biçimi** | 24 saat formatı açık/kapalı (AM/PM) |
| 📱 **iOS arayüzü** | Cupertino bileşenleri, büyük başlıklar, gruplu kartlar, haptik geri bildirim |

Bildirim izni ilk ilaç kaydedildiğinde istenir; “Ayarlar” ekranından tekrar isteyebilir,
test bildirimi gönderebilirsin.

---

## 📲 APK indir (telefonda dene)

Her kod değişikliğinde GitHub Actions bir **release APK** üretir ve
`apk-latest` etiketli release'e yükler (imza: Flutter'ın varsayılan debug
anahtarı — Play Store için aşağıdaki App Bundle bölümüne bak).

* Release sayfası: <https://github.com/CemilKorkmaz/Ilac-Hatirlaticisi/releases/tag/apk-latest>
* Doğrudan dosya: `.../releases/download/apk-latest/ilac-hatirlatici.apk`

> Depo **private** ise indirirken GitHub hesabınla giriş yapmış olman gerekir.

Kurulum (Android):

1. APK'yı telefona indir.
2. Dosyayı aç → "bilinmeyen kaynaklara izin ver" uyarısını onayla.
3. Play Protect "bilinmeyen geliştirici" uyarısı verebilir (kendi derlemen olduğu için normaldir) → **Yine de kur**.
4. İlk açılışta bildirim iznini ver, bir ilaç ekle ve saati 2-3 dakika sonrasına kur; bildirim gelecek.

Sorun çıkarsa: **Ayarlar → Uygulamalar → İlaç Hatırlatıcı → Alarmlar ve
hatırlatıcılar** iznini ver, pil optimizasyonundan muaf tut (Xiaomi/Samsung'da şart).

---

## 🛒 Google Play için App Bundle (.aab)

Aynı GitHub Actions iş akışı APK'dan sonra bir **App Bundle** da derler.
Play Console debug anahtarıyla imzalı bundle kabul etmediği için bundle bir
**yükleme anahtarıyla** imzalanır; anahtar depoda değil, repo secret'ında durur.

1. **Settings → Secrets and variables → Actions → New repository secret**
   * Name: `PLAY_UPLOAD_KEY`
   * Secret: `<keystore parolası>:<base64 PKCS12 keystore>` (tek satır; anahtarın
     takma adı `upload` olmalı)
2. İş akışını çalıştır (yeni bir push ya da Actions → **Android APK** → *Run workflow*).
3. Bundle'ı indir: <https://github.com/CemilKorkmaz/Ilac-Hatirlaticisi/releases/tag/aab-latest>

Secret tanımlı değilse bundle yalnızca geçici bir test anahtarıyla derlenir
(iş akışını sınamak için) ve yayımlanmaz.

Play her yüklemede daha büyük bir **sürüm kodu** ister: yeni sürüm çıkarırken
`pubspec.yaml` içindeki `version: 1.0.0+3` satırında `+` sonrasındaki sayıyı artır.

Kendi bilgisayarında derlemek için `android/key.properties` dosyasını oluştur
(`storeFile`, `storePassword`, `keyAlias`, `keyPassword`) ve
`flutter build appbundle --release` çalıştır.

### Mağaza görselleri

`store/play/` klasöründe Play Console'a yüklenecek görseller durur:

| Dosya | Alan |
|---|---|
| `icon-512.png` | Uygulama simgesi (512 × 512) |
| `feature-graphic-tr.png`, `feature-graphic-en.png` | Özellik grafiği (1024 × 500) |
| `screenshots/tr-*.png`, `screenshots/en-*.png` | Telefon ekran görüntüleri (1080 × 1920) |

Ekran görüntüleri uygulamanın kendi ekranlarından üretilir: **Store screenshots**
iş akışı `tool/screenshots/store_screenshots_test.dart` ile ekranları örnek
verilerle çizip `store/play/screenshots/raw/` klasörüne kaydeder,
`tool/screenshots/compose.py` de bunları başlıklı telefon çerçevesine yerleştirir.
Arayüz değişince iş akışını (Actions → *Store screenshots* → *Run workflow*)
ve ardından `compose.py` betiğini yeniden çalıştır.

---

## 🚀 Hızlı başlangıç

```bash
git clone <bu-repo>
cd Ilac-Hatirlaticisi

bash tool/setup.sh     # platform klasörleri + bildirim ayarları + pub get
flutter run            # cihazında / emülatöründe çalıştır
```

`setup.sh` şunları yapar:

1. Flutter kurulu mu kontrol eder,
2. `android/` ve `ios/` yoksa `flutter create` ile üretir (senin `lib/`, `pubspec.yaml`,
   `test/` dosyalarına dokunmaz — önce yedekler, sonra geri koyar),
3. `tool/apply_platform_config.py` ile Android tarafına bildirim izinlerini,
   desugaring ayarını ve release imza ayarını (`android/key.properties`) ekler,
4. `flutter pub get` çalıştırır.

Testler:

```bash
flutter test
flutter analyze
```

### Gereksinimler

* Flutter **3.29+** (Dart 3.7+), kararlı sürüm (`flutter_timezone` 5.x, `meta` 1.16 ister)
* Android: `compileSdk` **35+**, Android Gradle Plugin **8.6+** (script kontrol eder)
* iOS: Xcode 15+, CocoaPods (`cd ios && pod install`)

---

## 📱 Ekranlar

1. **Bugün** — tarih/selamlama, günlük ilerleme halkası, sıradaki doz kartı (tek dokunuşla
   “Aldım”), saat sırasına göre doz listesi. Bir doza **uzun basınca** “alındı / atlandı /
   geri al” menüsü açılır.
2. **İlaçlar** — tüm ilaçların kartları: tür ikonu, saatler, sıklık, açma/kapama anahtarı.
   Karta dokun → düzenle, **sola kaydır** → sil.
3. **Ayarlar** — dil, görünüm, saat biçimi, bildirim izni + test bildirimi, kesin alarm izni
   (Android), verileri sıfırlama, sürüm ve tıbbi sorumluluk notu.

`preview/index.html` dosyası aynı arayüzün **tarayıcıda çalışan** bir önizlemesidir
(Flutter kurmadan tasarımı görmek için): `python3 -m http.server -d preview 8000`.

---

## 🎨 Uygulama ikonu

Simge dosyaları:

| Dosya | Kullanım |
|---|---|
| `assets/icon/app_icon.png` | iOS + eski Android sürümleri (1024×1024, opak) |
| `assets/icon/app_icon_foreground.png` | Android 8+ adaptive icon ön katmanı (şeffaf) |
| `assets/icon/app_icon_small.png` | Uygulama içi tanıtım ekranı (256×256) |

Launcher ikonları `tool/setup.sh` sırasında otomatik üretilir
(`flutter_launcher_icons` dev bağımlılığı + `flutter_launcher_icons.yaml`).
Elle çalıştırmak için:

```bash
dart run flutter_launcher_icons
```

---

## 🗂 Mimari

```
lib/
├── main.dart                     # başlatma: prefs, ayarlar, bildirimler, provider'lar
├── app.dart                      # CupertinoApp: tema, dil, yerelleştirme delegeleri
├── core/
│   ├── app_theme.dart            # iOS paleti (açık/koyu) + tipografi + CupertinoTheme
│   ├── formatters.dart           # saat/tarih biçimlendirme, selamlama
│   ├── haptics.dart              # dokunma titreşimleri
│   └── schedule_math.dart        # saf tarih matematiği (birim testli)
├── data/
│   ├── medication.dart           # Medication modeli (+ JSON)
│   ├── dose_log.dart             # günlük "aldım/atladım" kayıtları
│   └── repositories.dart         # shared_preferences depoları
├── notifications/
│   └── notification_service.dart # flutter_local_notifications sarmalayıcısı
├── state/
│   ├── settings_controller.dart  # dil, tema, 24s, bildirim izni
│   └── medication_controller.dart# ilaçlar + doz kayıtları + yeniden zamanlama
├── l10n/app_strings.dart         # TR/EN sözlük + LocalizationsDelegate
├── screens/                      # home_shell, today, medications, form, settings
└── widgets/                      # kart, halka, rozet, takvim seçici, toast…

assets/icon/app_icon.png           # uygulama ikonu (launcher için)
docs/privacy/index.html            # gizlilik politikası (GitHub Pages ile yayımlanır)
preview/index.html                 # tarayıcıda çalışan tasarım önizlemesi
```

**Durum yönetimi:** `provider` (ChangeNotifier). **Kalıcılık:** `shared_preferences`
(JSON). Kod üretimi (build_runner) yok — `flutter pub get` sonrası doğrudan çalışır.

### Bildirimler nasıl çalışıyor?

* Her ilaç için `(zaman, gün)` ikilisi başına **tekrarlayan** bir yerel bildirim kurulur:
  * her gün → `matchDateTimeComponents: DateTimeComponents.time`
  * belirli günler → gün başına `DateTimeComponents.dayOfWeekAndTime`
* Bildirim kimlikleri ilaç kimliğinden türetilir (`id * 100 + timeIndex * 8 + weekday`),
  böylece güncelleme/silmede çakışma olmaz.
* İlaç eklendiğinde, düzenlendiğinde, silindiğinde veya dil değiştiğinde tüm hatırlatmalar
  yeniden kurulur (bildirim metni de seçilen dilde olur).
* Android’de **kesin alarm** izni yoksa uygulama otomatik olarak “yaklaşık” moda düşer;
  izni Ayarlar → “Kesin alarm izni” ile verebilirsin.

### Yeni bir dil eklemek

1. `lib/l10n/app_strings.dart` içindeki `_en` haritasını kopyala (örn. `_de`),
2. `supportedLocales` listesine `Locale('de')` ekle,
3. `t()` içindeki tablo seçimine yeni dili ekle.

`test/localization_test.dart` iki dilin anahtar kümesinin aynı olduğunu doğrular —
yeni dil eklerken aynı testi genişletmen yeterli.

---

## 🛠 Platform notları

`tool/apply_platform_config.py` Android tarafında şunları ekler:

* `AndroidManifest.xml`: `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM` izinleri,
  `ScheduledNotificationReceiver` ve `ScheduledNotificationBootReceiver` alıcıları
  (cihaz yeniden başladığında hatırlatmalar geri kurulsun diye),
* `android/app/build.gradle(.kts)`: `coreLibraryDesugaringEnabled = true` +
  `com.android.tools:desugar_jdk_libs:2.1.4`,
* `compileSdk` 35’in altındaysa yükseltir.

iOS’ta ek izin/ayar gerekmez; bildirim izni çalışma anında sorulur. (iOS’ta uygulama
açıkken de bildirim balonu görmek istiyorsan `ios/Runner/AppDelegate.swift` içine
`UNUserNotificationCenter.current().delegate` ataması eklenebilir — zorunlu değil.)

### Bilinen sınırlar

* iOS aynı anda en fazla **64** bekleyen bildirim tutar; bu uygulama ilaç/gün başına tek
  tekrarlayan bildirim kurduğu için normal kullanımda bu sınıra yaklaşmaz.
* Bazı Android üreticileri (Xiaomi, Huawei…) pil tasarrufu nedeniyle arka plan
  alarmlarını geciktirebilir → https://dontkillmyapp.com
* Uygulama **tıbbi tavsiye vermez**; doz ve saatleri hekiminle/eczacınla belirle.

---

## ⚙️ Sürümler

`pubspec.yaml` içindeki sürümler bilinçli olarak sabitlendi (API uyumu için):

| Paket | Sürüm | Ne için |
|---|---|---|
| `flutter_local_notifications` | `^19.0.0` | yerel bildirimler + zamanlama |
| `flutter_timezone` | `^5.0.0` | cihazın saat dilimi (08:00 gerçekten 08:00 olsun) |
| `timezone` | `^0.10.0` | `TZDateTime` |
| `provider` | `^6.1.2` | durum yönetimi |
| `shared_preferences` | `^2.3.2` | kalıcılık |

Yükseltirken `flutter_local_notifications` API’si sürümler arasında değişebiliyor
(`zonedSchedule` parametreleri); yükseltmeden sonra `flutter analyze` çalıştır.

---

## 🇬🇧 English

A medicine & vitamin reminder built with Flutter: iOS-style Cupertino UI, Turkish/English
localisation, dark mode, multiple daily times and weekday schedules, and real local
notifications.

```bash
bash tool/setup.sh
flutter run
```

Everything lives in `lib/`; `tool/setup.sh` generates the platform folders and applies the
Android notification permissions/desugaring automatically. `preview/index.html` is a
static mockup of the UI you can open in any browser.
