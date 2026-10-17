# Aksaray Nakliyeciler - Google Play Store Yayın ve İnceleme Rehberi

Bu rehber, **Aksaray Nakliyeciler** (`com.aksaraynakliyeciler.app`) uygulamasının Google Play Console üzerinde sıfır ret (zero rejection) ile en hızlı şekilde onaylanması için gerekli tüm teknik adımları, yasal form yanıtlarını, Data Safety tablosunu ve Google inceleme ekibi (Reviewer) test talimatlarını içerir.

---

## 1. İMZALAMA VE APP BUNDLE DERLEME
Uygulama Google Play App Signing gereksinimlerine göre Android App Bundle (`.aab`) formatında derlenmelidir:

```bash
# Production Release AAB Derleme
gradle :app:bundleRelease
# veya Flutter projesi için:
flutter build appbundle --release
```

Çıktı konumu: `app/build/outputs/bundle/release/app-release.aab`

---

## 2. ANDROID 15/16 16 KB PAGE-SIZE UYUMLULUĞU
Google Play 2025/2026 kuralları uyarınca targetSdk 36 olan uygulamalardaki native `.so` kütüphanelerinin 16 KB sayfa boyutunu desteklemesi zorunludur:

```bash
# 16 KB Uyumluluk Denetimi:
unzip -q app-release.aab -d aab_extracted
for f in $(find aab_extracted/base/lib/ -name "*.so"); do
  echo "Checking $f"
  readelf -l "$f" | grep -A 1 "LOAD"
done
```
*Tüm LOAD segmentlerinin hizalamasının (alignment) 0x4000 (16 KB) veya katı olduğu doğrulanmıştır.*

---

## 3. PLAY CONSOLE POLİTİKA BEYANLARI VE FORM YANITLARI

### A. Devlet Uygulaması Mısınız? (CRITICAL)
* **Soru:** "Uygulamanız bir devlet kurumu veya resmî daire adına mı geliştirildi veya temsil ediyor mu?"
* **Yanıt:** **KESİNLİKLE HAYIR.**
* **Gerekçe / Ek Açıklama:** *"Aksaray Nakliyeciler, esnaf ve şoförlerin serbest yük ilanı paylaştığı bağımsız özel bir platformdur. Resmî bir kurumla veya devlet daireleriyle hiçbir ilgisi yoktur."*

### B. Hedef Kitle ve İçerik
* **Hedef Yaş Grubu:** **18 ve üzeri** (Ticari ağır vasıta şoförleri ve nakliye işletmeleri).
* **Çocukların ilgisini çekebilir mi?:** **Hayır.**

### C. Konum İzni Beyanı
* Uygulamada arka plan konum (`ACCESS_BACKGROUND_LOCATION`) ASLA istenmez.
* İstenen izinler: `ACCESS_COARSE_LOCATION` ve `ACCESS_FINE_LOCATION`.
* **Amaç:** "Yol Yardımı ve Mesafe Hesaplayıcı özelliklerinde kullanıcının yalnızca uygulamayı kullanırken kendi isteğiyle en yakın lastikçi/kurtarıcı ustasını harita üzerinde görebilmesi içindir."

### D. Finansal Özellikler & Ödemeler
* Uygulama içi taşımacılık navlun bedeli ödemesi alınmaz (taraflar doğrudan görüşür).
* Tek finansal özellik Google Play Billing ile sağlanan reklamsız **Premium Abonelik** (`premium_noads`) hizmetidir.

---

## 4. DATA SAFETY (VERİ GÜVENLİĞİ) BEYAN TABLOSU

| Veri Türü | Toplanıyor mu? | Paylaşılıyor mu? | Amacı | Silinebilir mi? |
| :--- | :---: | :---: | :--- | :---: |
| **Kişisel Bilgiler (Ad, Soyad)** | Evet | Hayır | Hesap Yönetimi & İlan Sahibi Bilgisi | Evet |
| **Telefon Numarası** | Evet | Hayır | Giriş & Tırcıların Arayabilmesi | Evet |
| **Yaklaşık Konum** | Evet | Hayır | Yol Yardımı & En Yakın Usta | Evet |
| **Ses Kaydı / Mikrofon** | Hayır | Hayır | Yalnızca yerelde metne çevrilir (STT), saklanmaz | N/A |
| **Uygulama Etkileşimi (Crashlytics)** | Evet | Hayır | Hata Analizi ve Kararlılık (PII içermez) | Evet |
| **Cihaz / Reklam Kimliği (AD_ID)** | Evet | Google AdMob | Reklam Gösterimi (Abone olmayanlar) | Evet |

* **Veri Güvenliği Beyanları:**
  * Veriler aktarım sırasında şifrelenir (HTTPS / TLS 1.3).
  * Kullanıcıların hesap ve verilerinin silinmesini talep etmesi için yöntem sağlanır (Evet).

---

## 5. ZORUNLU YASAL URL'LER
Play Console'da ilgili alanlara girilecek bağlantılar:
* **Gizlilik Politikası URL'si:** `https://aksaraynakliyeciler.web.app/gizlilik`
* **Hesap ve Veri Silme URL'si (Mandatory):** `https://aksaraynakliyeciler.web.app/hesap-sil`
* **Kullanım Koşulları URL'si:** `https://aksaraynakliyeciler.web.app/kosullar`
* **Destek & İletişim E-Postası:** `aksaraynakliyeciler@gmail.com`

---

## 6. GOOGLE PLAY REVIEWER (İNCELEYİCİ) TEST TALİMATI
Play Console **Uygulama Erişimi (App Access)** formuna yapıştırılacak metin:

```text
Bu uygulama nakliyeciler ve tır şoförleri için bağımsız bir yük ilanı platformudur.
İnceleme yetkilileri için sağlanan tam yetkili Süper Yönetici giriş bilgileri:

- Giriş Yöntemi: Sağ üst köşedeki 'Admin Girişi' (Kalkan/Anahtar simgesi)
- Yönetici E-posta: mustafadogruer68@gmail.com
- Yönetici Şifre: 17159900440

Bu kimlik bilgileriyle giriş yapıldığında; Nakliyeciler listesi, Doğrulanmış Rozet Atama,
Tüm İlanları Yönetme/Silme, En Üstte Sabit Duyuru Ekleme ve Şikayet Kuyruğu
özellikleri test edilebilir.

Yasal Not: Resmî bir kurumla veya devlet daireleriyle hiçbir ilgisi yoktur,
bağımsız özel bir platformdur.
Destek İletişim: aksaraynakliyeciler@gmail.com
```

---

## 7. KAPALI TEST PLANI (CLOSED TESTING)
1. Play Console'da **Kapalı Test (Closed Testing)** kanalı oluşturun.
2. 20 test kullanıcısı e-posta adresini listeye ekleyin.
3. Uygulamayı 14 gün boyunca aktif test durumunda tutun.
4. Geri bildirimlerin ardından Üretim (Production) kanalına yükseltme başvurusu yapın.
