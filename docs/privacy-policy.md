# Gizlilik Politikası / Privacy Policy

**Uygulama:** İlaç Hatırlatıcı (İlaç ve Vitamin Hatırlatıcısı)
**Paket:** `com.ceko.ilac.ilac_hatirlaticisi`
**Son güncelleme / Last updated:** 12 Kasım 2026

---

## 🇹🇷 Türkçe

### Kısa özet
İlaç Hatırlatıcı **hiçbir kişisel veri toplamaz, hiçbir sunucuya göndermez ve üçüncü taraflarla paylaşmaz**.
Uygulamaya girdiğin her şey yalnızca senin telefonunda kalır.

### 1. Hangi veriler işleniyor?
Yalnızca senin girdiğin bilgiler, cihazın yerel depolamasında (`shared_preferences`) tutulur:

- İlaç / vitamin adı, doz bilgisi, türü
- Hatırlatma saatleri, kullanım sıklığı (her gün / seçili günler)
- Notlar ve "alındı" işaretleri
- Uygulama tercihleri (dil, tema, 24 saat biçimi)

Bu veriler cihazından **hiçbir zaman çıkmaz**. Uygulamanın sunucusu, hesabı veya bulut senkronizasyonu yoktur.

### 2. Toplanmayan veriler
- Ad, e-posta, telefon numarası, adres gibi kimlik bilgileri
- Konum, kişiler, fotoğraflar, kamera, mikrofon
- Reklam kimliği (Advertising ID) veya cihaz parmak izi
- Kullanım istatistikleri, çökme raporları, analitik olaylar

Uygulama **internet izni istemez** (Android manifestinde `INTERNET` izni yoktur) ve içinde hiçbir
analitik, reklam veya izleme SDK'sı bulunmaz.

### 3. İzinler ve kullanım amaçları
| İzin | Amaç |
|---|---|
| Bildirimler (`POST_NOTIFICATIONS`) | İlaç saatin geldiğinde hatırlatma göstermek |
| Alarmlar ve hatırlatıcılar (`SCHEDULE_EXACT_ALARM`) | Hatırlatmanın pil tasarrufu nedeniyle gecikmemesi |
| Yeniden başlatma sonrası (`RECEIVE_BOOT_COMPLETED`) | Telefon kapanıp açıldığında hatırlatmaların yeniden kurulması |

Bu izinler yalnızca hatırlatma işlevi için kullanılır; izin verilmezse uygulama diğer işlevleriyle çalışmaya devam eder.

### 4. Üçüncü taraflar
Veri paylaşımı yoktur, veri satışı yoktur. Uygulama hiçbir üçüncü taraf hizmetine (reklam ağı, analitik,
bulut, yapay zekâ servisi) bağlanmaz.

### 5. Saklama ve silme
Veriler, uygulamayı silene kadar cihazında kalır.
- **Ayarlar → Verileri sıfırla** tüm ilaçları ve doz kayıtlarını siler.
- Uygulamayı kaldırmak, tüm verileri işletim sistemiyle birlikte siler.
- Yedekleme kapalıysa veriler başka bir yere kopyalanmaz.

### 6. Çocuklar
Uygulama 13 yaş altı çocuklardan bilerek veri toplamaz (zaten hiç veri toplamıyor). Ebeveyn gözetiminde
kullanılabilir.

### 7. Tıbbi sorumluluk reddi
Uygulama **tıbbi tavsiye vermez**, teşhis veya tedavi amacı taşımaz; yalnızca hatırlatma yapar.
Doz ve tedaviyle ilgili her konuda doktoruna veya eczacına danış.

### 8. Değişiklikler
Politika değişirse bu sayfa güncellenir ve uygulama içindeki **Gizlilik Politikası** ekranında yayınlanır.

### 9. İletişim
Sorular için: <https://github.com/CemilKorkmaz/Ilac-Hatirlaticisi/issues>

---

## 🇬🇧 English

### Summary
Medicine Reminder **collects no personal data, sends nothing to any server, and shares nothing with third parties**.
Everything you enter stays on your phone.

### 1. What is processed?
Only the information you type, stored locally on your device (`shared_preferences`):

- Medication / vitamin name, dosage, kind
- Reminder times, frequency (daily / selected weekdays)
- Notes and "taken" marks
- App preferences (language, theme, 24-hour format)

This data **never leaves your device**. There is no account, no backend, no cloud sync.

### 2. What is never collected
- Identity data (name, email, phone number, address)
- Location, contacts, photos, camera, microphone
- Advertising ID or device fingerprint
- Usage analytics, crash reports, telemetry

The app **requests no internet permission** (no `INTERNET` permission in the Android manifest) and ships
no analytics, advertising or tracking SDK.

### 3. Permissions and why
| Permission | Purpose |
|---|---|
| Notifications (`POST_NOTIFICATIONS`) | Show a reminder when a dose is due |
| Alarms & reminders (`SCHEDULE_EXACT_ALARM`) | Deliver the reminder on time instead of delaying it to save battery |
| Boot completed (`RECEIVE_BOOT_COMPLETED`) | Re-schedule reminders after a restart |

These are used only for the reminder feature. Denying them leaves the rest of the app usable.

### 4. Third parties
No data sharing, no data selling. The app connects to no third-party service (no ads, analytics, cloud or AI service).

### 5. Retention and deletion
Data stays on your device until you delete it.
- **Settings → Reset data** deletes all medications and dose records.
- Uninstalling the app removes all data with the operating system.
- With device backup disabled, nothing is copied anywhere else.

### 6. Children
The app does not knowingly collect data from children under 13 (it collects no data at all).
It may be used under parental supervision.

### 7. Medical disclaimer
This app **does not provide medical advice**, diagnosis or treatment. It only reminds you.
Always confirm doses and treatment with your doctor or pharmacist.

### 8. Changes
If this policy changes, this page is updated and the in-app **Privacy Policy** screen reflects it.

### 9. Contact
Questions: <https://github.com/CemilKorkmaz/Ilac-Hatirlaticisi/issues>
