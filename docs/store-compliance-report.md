# Play Store + App Store uyumluluk denetimi

**Tarih:** 2026-11-12 · **Araç:** [`mjmirza/app-store-compliance`](https://github.com/mjmirza/app-store-compliance) guard + playbook
**Proje:** İlaç Hatırlatıcı · **Paket:** `com.ceko.ilac.ilac_hatirlaticisi` · **Sürüm:** 1.0.0+3

## Denetim nasıl yapıldı

```
bash app-store-compliance-guard.sh <proje>
```

Depoda `android/` ve `ios/` klasörleri **yok** (CI'da `tool/setup.sh` → `flutter create` ile üretiliyor).
Bu yüzden tarama önce yalnızca web katmanını gördü ve mağaza kontrollerini atladı:

```
Coverage. incomplete ios=0 android=0 web=1 reason=no iOS or Android project found
```

Doğru sonuç almak için `flutter create` çıktısının birebir kopyası (Flutter şablonu + `tool/apply_platform_config.py`
yamaları) geçici bir dizinde üretilip tarama tekrarlandı:

```
Platforms. iOS=1 Android=1 Web=0
Frameworks. Flutter=1
Summary. critical=1 high=5 medium=3
Coverage. complete ios=1 android=1 web=0
VERDICT. BLOCKED
```

> Sınır: guard'ın kural veri klasörü yoktu ("rule pack unknown"), bu yüzden kural tarihleri gösterilemedi.
> Tarama yalnızca kod/manifest seviyesini görür; demo hesap, mağaza metinleri, ekran görüntüleri gibi
> "insan" kontrolleri kapsamaz.

---

## 1. Bulgular ve durum

| # | Öncelik | Bulgu | Bizde var mı? | Düzeltme |
|---|---|---|---|---|
| 1 | **CRITICAL** | `FLUTTER-PRIVACY-MANIFEST-MISSING` — `PrivacyInfo.xcprivacy` yok | ❌ **Evet, gerçek** | `ios/Runner/PrivacyInfo.xcprivacy` ekle |
| 2 | HIGH | `APPLE-5.1.1-MISSING-PRIVACY-POLICY` — gizlilik politikası yok | ❌ **Evet, gerçek** | Politika yayınla + App Store Connect'e gir + uygulama içinden linkle |
| 3 | HIGH | `GOOGLE-MISSING-PRIVACY-POLICY` — aynısı Play için | ❌ **Evet, gerçek** | Play Console → Store listing → Privacy policy URL |
| 4 | HIGH | `APPLE-EXPORT-COMPLIANCE-MISSING` — `ITSAppUsesNonExemptEncryption` yok | ❌ **Evet, gerçek** | `Info.plist`'e `false` ekle (yoksa TestFlight "Missing Compliance"da takılır) |
| 5 | HIGH | `ANDROID-R8-OPTIMIZATION-MISSING` — release'de `minifyEnabled` yok | ❌ Evet | `build.gradle` release bloğuna `isMinifyEnabled = true` |
| 6 | HIGH | `ANDROID-RUNTIME-PERMISSIONS` — izinler runtime'da doğrulanmıyor (`notification_service.dart:122`) | ⚠️ **Kısmen yanlış pozitif** | İzin zaten onboarding + ayarlarda isteniyor, sonuç saklanıyor. İyileştirme: kalıcı reddedildiğinde "Ayarlar'a git" yönlendirmesi |
| 7 | MEDIUM | `APPLE-ACCESSIBILITY-HAPTICS` — dokunmada titreşim yok (`medications_screen.dart:31`) | ⚠️ Kısmen | Uygulamada 9 yerde `Haptics` var; yalnızca "+" butonu eksik |
| 8 | MEDIUM | `APPLE-2.3-AGE-RATING-2026` — yaş derecelendirmesi formu | ➖ Manuel | App Store Connect'te yeni formu doldur ("Medical/Treatment Information" = Yes) |
| 9 | MEDIUM | `GOOGLE-12-TESTER-RULE` — kapalı test şartı | ➖ Manuel | Yeni **kişisel** Play hesabı: 12 test kullanıcısı × 14 gün kapalı test → sonra üretim |

Araç ayrıca `preview/index.html:273` için `WEB-LOCAL-STORAGE` uyarısı verdi — bu dosya tasarım önizlemesi,
APK'ya hiç girmiyor. **Yanlış pozitif**, aksiyon gerekmiyor.

---

## 2. Playbook'tan çıkan, araçta olmayan mağaza kuralları

Bunlar kod taramasıyla yakalanmaz ama yayını doğrudan etkiler:

| Konu | Durum | Not |
|---|---|---|
| **Play: sağlık uygulamalarında organizasyon hesabı** | ⚠️ Kontrol et | 30 Eylül 2026'dan itibaren sağlık/finans/VPN uygulamaları için **organizasyon hesabı + D-U-N-S** isteniyor. Uygulamayı "Medical" veya "Health & Fitness" kategorisine koyarsan kişisel hesapla yayınlayamayabilirsin |
| **Play: Android developer verification** | ⚠️ Yapılmalı | 30 Eylül 2026'dan itibaren her `applicationId` Play Console'da kayıtlı olmalı |
| **İmzalama** | ❌ Şu an debug | Release derlemesi `signingConfigs.getByName("debug")` kullanıyor. Play/App Store için kendi upload key + dağıtım sertifikası gerekli |
| **Data Safety / Privacy Nutrition** | ✅ Kolay | Release manifestte **`INTERNET` izni yok**, hiçbir SDK/analitik yok, tüm veriler cihazda (`shared_preferences`) → "No data collected / No data shared" beyanı gerçeğe uyuyor |
| **Sağlık iddiaları** | ✅ Uygun | Uygulama içinde tıbbi tavsiye olmadığına dair uyarı var (`disclaimerBody`); mağaza metninde de "teşhis/tedavi etmez" vurgulanmalı (Apple 1.4.1, Google health policy) |
| **`SCHEDULE_EXACT_ALARM`** | ✅ Sorun yok | Kısıtlı izin değil (`USE_EXACT_ALARM` olsaydı gerekçe beyanı gerekirdi), kullanıcı izniyle çalışıyor |
| **`POST_NOTIFICATIONS`** | ✅ Var | `flutter_local_notifications` kendi manifestinden getiriyor (+ `VIBRATE`) |
| **iOS simge** | ✅ Uygun | `remove_alpha_ios: true` — App Store şeffaflık kabul etmez |
| **iOS kullanım açıklamaları** | ✅ Gerekmiyor | Kamera/konum/kişiler gibi API yok |
| **Dark mode, TR/EN** | ✅ Artı | Mağaza ekran görüntülerinde iki dili de göstermek incelemede işi kolaylaştırır |

---

## 3. Öncelikli aksiyon planı

**Kod tarafı (bu dalda yapılabilir, ~15 dk):**
1. `ios/Runner/PrivacyInfo.xcprivacy` — `NSPrivacyTracking=false`, toplanan veri yok, `NSPrivacyAccessedAPITypes`:
   `UserDefaults` (`CA92.1`) + `FileTimestamp` (`C617.1`)
2. `Info.plist` → `ITSAppUsesNonExemptEncryption = false`
3. `build.gradle` release → R8 aç (minify + shrinkResources)
4. `medications_screen.dart` "+" butonuna haptik
5. İzin kalıcı reddedildiğinde "Ayarlar'ı aç" bağlantısı
6. `docs/privacy-policy.md` taslağı (GitHub Pages ile ücretsiz yayınlanabilir)

**Console tarafı (senin yapman gereken):**
1. Gizlilik politikası URL'si → Play Console + App Store Connect
2. Upload keystore (`keytool`) + `flutter build appbundle --release`
3. Play: organizasyon hesabı gerekliliğini netleştir, 12 test kullanıcısı × 14 gün kapalı test
4. 512×512 simge, en az 2 ekran görüntüsü, 1024×500 feature graphic
5. Yaş derecelendirmesi formu (App Store 2026 sürümü) + Data Safety formu

**Verdikt:** Şu hâliyle **yayına hazır değil** — 1 kritik (iOS gizlilik manifesti) + 5 yüksek öncelikli madde var.
Kod tarafı düzeltmeler bir sonraki derlemede APK/AAB'ye girebilir.

---

## 4. Uygulanan düzeltmeler (2026-11-12, sürüm 1.0.0+4)

| # | Bulgu | Durum | Nerede |
|---|---|---|---|
| 1 | Privacy manifest yok | ✅ **Düzeltildi** | `tool/apply_platform_config.py` → `ios/Runner/PrivacyInfo.xcprivacy` üretir + `project.pbxproj`'a Resources olarak ekler (`NSPrivacyTracking=false`, `UserDefaults CA92.1`) |
| 2-3 | Gizlilik politikası yok | ✅ **Hazır** | `docs/privacy-policy.md` (TR+EN) + uygulama içi **Ayarlar → Gizlilik Politikası** ekranı |
| 4 | Export compliance | ✅ **Düzeltildi** | `Info.plist` → `ITSAppUsesNonExemptEncryption = false` |
| 5 | R8 kapalı | ✅ **Düzeltildi** | release buildType → `isMinifyEnabled` + `isShrinkResources` + `proguard-rules.pro` (Gson/bildirim keep kuralları) |
| 6 | İzin reddi sonrası yönlendirme | ✅ **Düzeltildi** | İzin reddedilirse "Ayarları aç" diyaloğu (`app_settings` paketi) — onboarding + ayarlar |
| 7 | "+" butonunda haptik yok | ✅ **Düzeltildi** | `medications_screen.dart` |
| 8-9 | Yaş derecelendirme / 12 tester | ⏳ **Console işi** | Aşağıdaki adımlar |

### Gizlilik politikası URL'si (GitHub Pages)
1. Repo → Settings → **Pages** → Source: `Deploy from a branch` → Branch: `main`, Folder: `/docs` → Save
2. Yayın adresi: `https://cemilkorkmaz.github.io/Ilac-Hatirlaticisi/privacy-policy`
   (GitHub, `.md` dosyalarını Jekyll ile HTML'e çevirir)
3. Bu URL'yi **Play Console → Store listing → Privacy policy** ve **App Store Connect → App Privacy → Privacy Policy URL** alanlarına gir

### Kalan console adımları
- Play: organizasyon hesabı gerekliliği (sağlık kategorisi), 12 tester × 14 gün kapalı test
- Upload keystore + `flutter build appbundle --release`
- 512×512 simge, 2+ ekran görüntüsü, 1024×500 feature graphic, yaş derecelendirme formu

---

## 5. Düzeltmeler sonrası yeniden tarama (aynı guard, aynı simülasyon)

```
ÖNCE ... critical=1 high=5 medium=3   VERDICT: BLOCKED
SONRA .. critical=0 high=1 medium=4   VERDICT: CLEAR
Coverage. complete ios=1 android=1 web=0
```

Kalan uyarılar:

| Uyarı | Değerlendirme |
|---|---|
| `ANDROID-RUNTIME-PERMISSIONS` (`notification_service.dart:122`) | Heuristik, kısmen yanlış pozitif: izin `requestPermissions()` ile isteniyor, sonucu `SettingsController`'da saklanıyor, reddedilirse **"Ayarları aç"** diyaloğu çıkıyor. Tarayıcı, `flutter_local_notifications` çağrısını "doğrulama yok" sanıyor |
| `APPLE-ACCESSIBILITY-HAPTICS` (`medications_screen.dart:31`) | "+" butonunda artık `Haptics.select()` var; tarayıcı `HapticFeedback.` çağrısını aradığı için sarmalayıcıyı görmüyor |
| `APPLE-2.3-AGE-RATING-2026` · `GOOGLE-12-TESTER-RULE` | Kodla ilgisi yok, Console'da yapılacak |

**Sonuç:** Kod tarafında yayına engel bir bulgu kalmadı. Kalan işler mağaza konsolu + imzalama + mağaza görselleri.
