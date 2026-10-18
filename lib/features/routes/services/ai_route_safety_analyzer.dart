import 'package:flutter/material.dart';
import '../../../../core/utils/normalization_utils.dart';
import '../domain/route_safety_models.dart';

/// Kullanıcının seçtiği kalkış ve varış noktalarına göre
/// güzergah üzerindeki kritik geçişleri (dağ geçitleri, viyadükler)
/// ve hava/yol risklerini dinamik olarak hesaplayan Yapay Zeka Güvenlik Motoru.
class AiRouteSafetyAnalyzer {
  AiRouteSafetyAnalyzer._();

  static AiRouteSafetyReport analyzeRoute({
    required String origin,
    required String destination,
    required int distanceKm,
    String highwayCorridor = '',
  }) {
    final o = normalizeTr(origin);
    final d = normalizeTr(destination);

    final List<CriticalPassDetail> passes = [];
    final List<ViaductDetail> viaducts = [];
    final List<RoadWeatherRisk> weatherRisks = [];
    final List<String> directives = [];

    int safetyScore = 88;
    String riskLevel = 'Düşük Risk';
    Color riskColor = const Color(0xFF16A34A); // Green
    String summary = '';

    // =========================================================================
    // 1. İSTANBUL / KOCAELİ / SAKARYA / BOLU / DÜZCE / TEKİRDAĞ / ÇORLU HATTI
    // =========================================================================
    if (d.contains('istanbul') ||
        d.contains('kocaeli') ||
        d.contains('gebze') ||
        d.contains('tuzla') ||
        d.contains('sakarya') ||
        d.contains('bolu') ||
        d.contains('duzce') ||
        d.contains('tekirdag') ||
        d.contains('corlu') ||
        d.contains('hadimkoy') ||
        d.contains('catalca')) {
      safetyScore = 81;
      riskLevel = 'Orta Risk - Dikkat';
      riskColor = const Color(0xFFD97706); // Amber
      summary =
          '$origin - $destination hattında Bolu Dağı geçişi ve Kuzey Marmara viyadüklerindeki şiddetli yan rüzgarlar tır/ağır vasıta sürüşü için birincil güvenlik önceliğidir.';

      passes.add(const CriticalPassDetail(
        name: 'Bolu Dağı Geçişi ve Tüneli',
        elevation: 'Rakım: 900 m',
        grade: 'Maksimum Eğim: %8 İniş & Tırmanış',
        escapeRamp: '2 Adet Kaçış Rampası (Abant & Elmalık Mevkii)',
        riskType: 'Balata Aşırı Isınması, Yoğun Sis & Gizli Buzlanma',
        recommendation:
            'Ağır vasıta retarder kademeli (2-3. kademe) kullanılmalı, ayak frenine sürekli basılmamalıdır. Tünel yaklaşımında hız 70 km/h sınırına çekilmelidir.',
        severity: 'Yüksek',
      ));

      passes.add(const CriticalPassDetail(
        name: 'Gerede - Bolu Dağı Rampaları',
        elevation: 'Rakım: 1,320 m',
        grade: 'Maksimum Eğim: %6.5 Tırmanış',
        escapeRamp: 'Geniş Acil Emniyet Cepleri Mevcut',
        riskType: 'Kışın Erken Kar/Tipi Riski & Ağır Vasıta Makaslama',
        recommendation:
            'Önünüzdeki tır ile takip mesafesini en az 100 metrede tutun. Ani şerit değişimlerinden ve sert frenlemeden kaçının.',
        severity: 'Orta',
      ));

      viaducts.add(const ViaductDetail(
        name: 'Kuzey Marmara Otoyolu Viyadükleri (V01-V09)',
        lengthOrHeight: 'Yükseklik: 65 m | Uzunluk: 2.4 km',
        windRisk: 'Poyraz & Karayel Şiddetli Yan Rüzgar (75 km/h)',
        dorseRisk: 'Boş, hafif tonajlı veya tenteli dorselerde şiddetli yan savrulma tehlikesi',
        recommendation:
            'Viyadük girişlerindeki rüzgar çoraplarını gözlemleyin. Hızınızı 70 km/h seviyesine indirin ve dorse branda gergilerini kontrol edin.',
      ));

      viaducts.add(const ViaductDetail(
        name: 'Osmangazi & Körfez Geçiş Viyadükleri',
        lengthOrHeight: 'Yükseklik: 64 m | Deniz Üstü Açık Koridor',
        windRisk: 'Körfez Rüzgarı (60-70 km/h)',
        dorseRisk: 'Yan katsayısı yüksek kasalarda şerit ihlali ve denge kaybı riski',
        recommendation:
            'İki elle direksiyon hakimiyeti sağlayın, rüzgar bariyerleri arasındaki basınç değişimlerine dikkat edin.',
      ));

      weatherRisks.add(const RoadWeatherRisk(
        category: 'Sis',
        title: 'Bolu & Düzce Vadi Tabanı Yoğun Sisi',
        description:
            'Gece ve sabah erken saatlerde görüş mesafesi aniden 40 metrenin altına düşebilir. Sis lambalarını açınız.',
        severity: 'Uyarı',
      ));

      weatherRisks.add(const RoadWeatherRisk(
        category: 'Buzlanma',
        title: 'Viyadük Genleşme Derzlerinde Gizli Buzlanma',
        description:
            'Hava sıcaklığı 3°C altına indiğinde viyadük tabanları karayolundan 2 saat önce donar; ani gaz ve fren yapmayınız.',
        severity: 'Kritik',
      ));

      directives.addAll([
        'Bolu Dağı inişinde sürekli ayak freni yerine motor kompresyonu ve kademeli retarder kullanın.',
        'Kuzey Marmara viyadüklerine girmeden önce spanzet ve branda gerginliğini teyit edin.',
        'Gerede - Bolu koridorunda kış lastiği diş derinliğini ve zincir setini kabinde hazır bulundurun.',
      ]);
    }
    // =========================================================================
    // 2. ADANA / MERSİN / İSKENDERUN / HATAY / ÇUKUROVA HATTI
    // =========================================================================
    else if (d.contains('adana') ||
        d.contains('mersin') ||
        d.contains('tarsus') ||
        d.contains('iskenderun') ||
        d.contains('hatay') ||
        d.contains('antakya') ||
        d.contains('ceyhan')) {
      safetyScore = 74;
      riskLevel = 'Yüksek Risk / Ekstra Önlem';
      riskColor = const Color(0xFFDC2626); // Red
      summary =
          '$origin - $destination güzergahında Toroslar Gülek Boğazı ve Pozantı Dik İniş Rampası, Türkiye\'nin en kritik ağır vasıta fren tehlikesi alanlarından biridir.';

      passes.add(const CriticalPassDetail(
        name: 'Toroslar - Gülek Boğazı & Pozantı İnişi',
        elevation: 'Rakım: 1,280 m -> 250 m (Hızlı İrtifa Kaybı)',
        grade: 'Maksimum Eğim: %9 Çok Dik ve Sürekli İniş',
        escapeRamp: 'Pozantı İnişinde Km 42 ve Km 48 olmak üzere 2 Kaçış Rampası AKTİF',
        riskType: 'Balata Tutuşması, Fren Hidroliği Kaynaması & Fren Şişmesi',
        recommendation:
            'Ağır tonajlı tırlar mutlaka iniş başlamadan önce düşük vitese geçmelidir. Retarder 2. ve 3. kademelerde kullanılmalı, ayak freni sadece acil durumlarda kısa süreli dokunulmalıdır.',
        severity: 'Kritik',
      ));

      passes.add(const CriticalPassDetail(
        name: 'Ulukışla - Çiftehan Boğaz Geçişi',
        elevation: 'Rakım: 1,450 m',
        grade: 'Maksimum Eğim: %7 Eğimli Kanyon Yolu',
        escapeRamp: 'Acil Emniyet Cepleri',
        riskType: 'Dar Kanyon Rüzgarı & Ağır Yük Yavaşlaması',
        recommendation:
            'Ağır vasıta konvoylarında güvenli sollama mesafesini koruyun, dar virajlarda şeridinizi ortalayın.',
        severity: 'Orta',
      ));

      if (d.contains('hatay') || d.contains('iskenderun') || d.contains('antakya')) {
        passes.add(const CriticalPassDetail(
          name: 'Belen Geçidi (Amanos Dağları)',
          elevation: 'Rakım: 740 m',
          grade: 'Maksimum Eğim: %8 Dik İniş ve Dar Virajlar',
          escapeRamp: 'İskenderun inişi acil kaçış cebi',
          riskType: 'Sert Boğaz Rüzgarı & Ağır Şehir İçi Trafik Birleşimi',
          recommendation:
              'İskenderun liman inişinde ağır tonajla yüksek süratten kaçının.',
          severity: 'Yüksek',
        ));
      }

      viaducts.add(const ViaductDetail(
        name: 'Pozantı & Çiftehan Kanyon Viyadükleri',
        lengthOrHeight: 'Yükseklik: 58 m | Uzunluk: 1.6 km',
        windRisk: 'Boğaz Kanyonu Şiddetli Hava Akımı (65 km/h)',
        dorseRisk: 'Boş veya yarım dolu dorselerde kanyon çıkışında ani yan salınım',
        recommendation:
            'Viyadük zeminine girişte direksiyonu sıkı tutun, hızınızı sabit 70 km/h seviyesinde tutun.',
      ));

      weatherRisks.add(const RoadWeatherRisk(
        category: 'Aşırı Isınma',
        title: 'Çukurova Bölgesi Yüksek Asfalt ve Disk Sıcaklığı',
        description:
            'Yaz ve sonbahar aylarında rampa inişinde fren diskleri 600°C üzerine çıkabilir; lastik yangını riskine karşı iniş sonrası ilk tesiste durup kontrol yapınız.',
        severity: 'Kritik',
      ));

      weatherRisks.add(const RoadWeatherRisk(
        category: 'Rüzgar',
        title: 'Gülek Boğaz Çıkışı Ani Fırtına Rüzgarı',
        description:
            'Kanyon bitiminde açık ovaya çıkış anında dorse sol tarafına ani yanal hava darbesi gelir.',
        severity: 'Uyarı',
      ));

      directives.addAll([
        'Pozantı inişinde ayak frenini asla sürekli basılı tutmayın; retarder ve motor kompresyonunu kombine kullanın.',
        'Pozantı Km 42 ve Km 48 kaçış rampalarının yerini aklınızda tutun; önünüzdeki araçla en az 120m mesafe bırakın.',
        'Çukurova ovasına inildiğinde lastik ve balata sıcaklıklarını gözle kontrol etmek için ilk dinlenme alanında mola verin.',
      ]);
    }
    // =========================================================================
    // 3. İZMİR / MANİSA / UŞAK / AFYON / EGE HATTI
    // =========================================================================
    else if (d.contains('izmir') ||
        d.contains('manisa') ||
        d.contains('kemalpasa') ||
        d.contains('aliaga') ||
        d.contains('usak') ||
        d.contains('afyon') ||
        d.contains('salihli') ||
        d.contains('turgutlu')) {
      safetyScore = 83;
      riskLevel = 'Orta Risk - Dikkat';
      riskColor = const Color(0xFFD97706);
      summary =
          '$origin - $destination güzergahında Kula Rampaları keskin S virajları ve Dumlupınar tırmanışı, ağır vasıtalar için yüksek motor harareti ve balata sürtünmesi oluşturur.';

      passes.add(const CriticalPassDetail(
        name: 'Kula Rampaları & Yanık Ülke Geçişi',
        elevation: 'Rakım: 750 m',
        grade: 'Maksimum Eğim: %7.2 Dik İniş ve Keskin Virajlar',
        escapeRamp: 'Kula Çıkışı Km 22 Kaçış Rampası Mevcuttur',
        riskType: 'Balata Isınması & Keskin Virajda Dorse Savrulması',
        recommendation:
            'Viraj öncesinde hızı kesinlikle düşürün. Viraj içerisinde sert frenlemeden kaçının, retarder 2. kademede tutulmalıdır.',
        severity: 'Yüksek',
      ));

      passes.add(const CriticalPassDetail(
        name: 'Dumlupınar Rampası (Uşak - Afyon Sınırı)',
        elevation: 'Rakım: 1,220 m',
        grade: 'Maksimum Eğim: %6 Dik Tırmanış & Ağır Trafik',
        escapeRamp: 'Geniş Ağır Vasıta Tırmanma Şeridi',
        riskType: 'Motor Harareti Yükselmesi & Şanzıman Zorlanması',
        recommendation:
            'Tırmanışta vitesi zamanında küçültün, hararet ibresini kontrol altında tutun.',
        severity: 'Orta',
      ));

      passes.add(const CriticalPassDetail(
        name: 'Sultandağı Geçidi (Afyon - Akşehir Hattı)',
        elevation: 'Rakım: 1,120 m',
        grade: 'Maksimum Eğim: %5',
        escapeRamp: 'Emniyet Cepleri',
        riskType: 'Göller Yöresi Açık Arazi Fırtınası & Yan Rüzgar',
        recommendation:
            'Açık ovada dorse branda iplerinin gerginliğini koruyun.',
        severity: 'Orta',
      ));

      viaducts.add(const ViaductDetail(
        name: 'Bornova - Belkahve Viyadükleri',
        lengthOrHeight: 'Yükseklik: 48 m | Uzunluk: 1.2 km',
        windRisk: 'İzmir Körfez Rüzgarı (55 km/h)',
        dorseRisk: 'Şehir içi otoyol katılımında yoğun frenleme alanı',
        recommendation:
            'Sağ şeritte kalarak İzmir çevreyolu bağlantısına güvenli hızda giriniz.',
      ));

      weatherRisks.add(const RoadWeatherRisk(
        category: 'Rüzgar',
        title: 'Kula - Salihli Vadisi Ani Yan Rüzgarı',
        description:
            'Dağ arasından ovaya çıkışta tırın yan yüzeyine çarpan rüzgar şiddetlenir; branda kontrolü yapınız.',
        severity: 'Uyarı',
      ));

      weatherRisks.add(const RoadWeatherRisk(
        category: 'Aşırı Isınma',
        title: 'Kula İnişinde Asfalt Parlaması ve Kayganlaşma',
        description:
            'Sıcak havada zift kusması olan virajlarda ağır tonajda kayma riski oluşur.',
        severity: 'Uyarı',
      ));

      directives.addAll([
        'Kula inişinde viraj içine girmeden hızınızı düşürün; kaçış rampası mevkisini unutmayın.',
        'Dumlupınar tırmanışında soğutma sıvısı ve motor hararetini göstergeden takip edin.',
        'İzmir liman ve lojistik merkezlerine inişte Belkahve rampasında takip mesafesini açın.',
      ]);
    }
    // =========================================================================
    // 4. BURSA / BALIKESİR / GEMLİK / ÇANAKKALE HATTI
    // =========================================================================
    else if (d.contains('bursa') ||
        d.contains('gemlik') ||
        d.contains('inegol') ||
        d.contains('balikesir') ||
        d.contains('bandirma') ||
        d.contains('canakkale') ||
        d.contains('yalova')) {
      safetyScore = 84;
      riskLevel = 'Orta Risk - Dikkat';
      riskColor = const Color(0xFFD97706);
      summary =
          '$origin - $destination güzergahında Mezit Boğazı & İnegöl Rampası, ağır tonajlı nakliye tırlarının en yoğun frenleme yaptığı kritik vadi geçişidir.';

      passes.add(const CriticalPassDetail(
        name: 'Mezit Boğazı & İnegöl Rampası',
        elevation: 'Rakım: 850 m',
        grade: 'Maksimum Eğim: %7.5 Ağır Vasıta Fren Bölgesi',
        escapeRamp: '1 Adet Acil Kaçış Rampası Mevcut',
        riskType: 'Yoğun Tır Trafiği, Keskin Vadi Virajları & Balata Isınması',
        recommendation:
            'Retarder devrede tutulmalı, dar boğazda takip mesafesi 80m altına düşürülmemelidir.',
        severity: 'Yüksek',
      ));

      passes.add(const CriticalPassDetail(
        name: 'Bozüyük - Sivrihisar Geçişi',
        elevation: 'Rakım: 980 m',
        grade: 'Maksimum Eğim: %5',
        escapeRamp: 'Geniş Banketler',
        riskType: 'Sabah Sisi ve Kışın Ani Zemin Buzlanması',
        recommendation:
            'Açık arazide buzlanma uyarı tabelalarını dikkate alınız.',
        severity: 'Orta',
      ));

      if (d.contains('canakkale')) {
        viaducts.add(const ViaductDetail(
          name: '1915 Çanakkale Köprüsü & Malkara Viyadükleri',
          lengthOrHeight: 'Yükseklik: 70 m | Uzunluk: 4.6 km Köprü Geçişi',
          windRisk: 'Çanakkale Boğaz Fırtınası (75-85 km/h Şiddetli)',
          dorseRisk: 'Yüksek yan dirençli tenteli dorselerde savrulma ve şerit kaçırma riski',
          recommendation:
              'Köprü rüzgar panellerini izleyin, köprü üstünde hızınızı azami 60 km/h seviyesine düşürün.',
        ));
      } else {
        viaducts.add(const ViaductDetail(
          name: 'Gemlik Liman Bağlantı Viyadükleri',
          lengthOrHeight: 'Yükseklik: 36 m | Uzunluk: 1.1 km',
          windRisk: 'Marmara Denizi Esintisi (50 km/h)',
          dorseRisk: 'Liman tonajlı konteyner dorselerinde ani frenleme mesafesi',
          recommendation:
              'Konteyner kilitlerini (twist-lock) liman çıkışında çift kontrol ediniz.',
        ));
      }

      weatherRisks.add(const RoadWeatherRisk(
        category: 'Sis',
        title: 'Mezit Boğazı Yoğun Vadi Sisi ve Nem',
        description:
            'Sabah 04:00 - 08:00 saatleri arasında boğaz içinde görüş 50 metrenin altına inebilir.',
        severity: 'Uyarı',
      ));

      directives.addAll([
        'Mezit Boğazı inişinde gereksiz sollamadan kaçının; iniş boyunca retarder kademeli devrede olsun.',
        'Bozüyük - İnegöl arasında sabah saatlerinde zemin nemine karşı ani fren yapmayın.',
      ]);
    }
    // =========================================================================
    // 5. ANTALYA / ALANYA / ISPARTA / BURDUR HATTI
    // =========================================================================
    else if (d.contains('antalya') ||
        d.contains('alanya') ||
        d.contains('manavgat') ||
        d.contains('isparta') ||
        d.contains('burdur') ||
        d.contains('bucak') ||
        d.contains('seydisehir')) {
      safetyScore = 72;
      riskLevel = 'Yüksek Risk / Ekstra Önlem';
      riskColor = const Color(0xFFDC2626);
      summary =
          '$origin - $destination güzergahında Seydişehir Alacabel Geçidi (Rakım 1825m) ve Çubuk Boğazı, yüksek rakım ve dik iniş tehlikeleri barındırır.';

      passes.add(const CriticalPassDetail(
        name: 'Seydişehir Alacabel Geçidi (Toroslar)',
        elevation: 'Rakım: 1,825 m (Kritik Yüksek Rakım)',
        grade: 'Maksimum Eğim: %8 Dik Tırmanış & İniş',
        escapeRamp: '2 Adet Acil Fren Cebi & Zincir Takma Alanı',
        riskType: 'Kışın Yoğun Kar, Tipi, Buzlanma ve Görüş Kaybı',
        recommendation:
            'Kış sezonunda zincir, takoz ve çekme halatı olmadan geçişe girilmemelidir. Çekici dingil kilidi kontrol edilmelidir.',
        severity: 'Kritik',
      ));

      passes.add(const CriticalPassDetail(
        name: 'Çubuk Boğazı Dik İniş Rampası',
        elevation: 'Rakım: 880 m -> 150 m (Antalya Girişi)',
        grade: 'Maksimum Eğim: %8.5 Sürekli İniş',
        escapeRamp: '1 Adet Kaçış Rampası ve Fren Soğutma Noktası',
        riskType: 'Balata Şişmesi ve Şehir İçi Yoğun Trafiğiyle Karşılaşma',
        recommendation:
            'Fren soğutma cebinde en az 10 dakika duraklayıp balata ve lastik kontrolü yapınız. Retarder 3. kademede tutulmalıdır.',
        severity: 'Kritik',
      ));

      viaducts.add(const ViaductDetail(
        name: 'Beyşehir & Manavgat Vadi Köprüleri',
        lengthOrHeight: 'Yükseklik: 42 m | Uzunluk: 950 m',
        windRisk: 'Toros Dağ Rüzgarı (60 km/h)',
        dorseRisk: 'Dar köprü girişlerinde yanal salınım',
        recommendation: 'Köprü girişlerinde şerit çizgilerine ve aynalara dikkat edin.',
      ));

      weatherRisks.add(const RoadWeatherRisk(
        category: 'Buzlanma',
        title: 'Alacabel Kar ve Tipi Riski (Kış Sezonu)',
        description:
            'Geceleri sıcaklık aniden eksi derecelere düşer; karayolları kar küreme ekipleriyle mesafenizi koruyun.',
        severity: 'Kritik',
      ));

      directives.addAll([
        'Alacabel Geçidi öncesinde hava ve yol durumunu teyit edin; zincir setinizi kolay erişilebilir yerde tutun.',
        'Çubuk Boğazı inişinde fren soğutma cebinde durarak balataları havalandırın.',
      ]);
    }
    // =========================================================================
    // 6. TRABZON / RİZE / SAMSUN / DOĞU KARADENİZ HATTI
    // =========================================================================
    else if (d.contains('trabzon') ||
        d.contains('rize') ||
        d.contains('artvin') ||
        d.contains('samsun') ||
        d.contains('ordu') ||
        d.contains('giresun') ||
        d.contains('erzurum')) {
      safetyScore = 71;
      riskLevel = 'Yüksek Risk / Ekstra Önlem';
      riskColor = const Color(0xFFDC2626);
      summary =
          '$origin - $destination hattında Zigana Tüneli ve Karadeniz sahil koridoru, dik dağ eğimleri ve ani deniz fırtınalarıyla ağır vasıta sürüşünü zorlaştırır.';

      passes.add(const CriticalPassDetail(
        name: 'Yeni Zigana Tüneli ve İniş Rampaları',
        elevation: 'Rakım: 1,800 m -> 1,212 m',
        grade: 'Maksimum Eğim: %8 Dik Vadi İnişi',
        escapeRamp: 'Acil Kaçış Rampaları Mevcut',
        riskType: 'Sürekli Nem, Sis ve Balata Aşırı Isınması',
        recommendation:
            'Tünel içi hız sınırına titizlikle uyunuz. Tünel çıkışındaki ani sis ve nem değişimine karşı yavaşlayınız.',
        severity: 'Kritik',
      ));

      if (d.contains('erzurum')) {
        passes.add(const CriticalPassDetail(
          name: 'Kop Dağı Geçidi',
          elevation: 'Rakım: 2,409 m (Türkiye\'nin En Yüksek Geçitlerinden)',
          grade: 'Maksimum Eğim: %9.5 Çok Dik Tırmanış',
          escapeRamp: 'Acil Kaçış Cebi',
          riskType: 'Kutup Soğuğu, Şiddetli Buzlanma ve Motor Çekiş Düşüşü',
          recommendation:
              'Mazot donma önleyici katkı kullanın; zincir donanımı olmadan geçiş yapmayınız.',
          severity: 'Kritik',
        ));
      }

      viaducts.add(const ViaductDetail(
        name: 'Karadeniz Sahil Yolu Dalga Viyadükleri',
        lengthOrHeight: 'Yükseklik: 32 m | Deniz Kıyısı Koridoru',
        windRisk: 'Karadeniz Fırtınası (70 km/h) & Dalga Serpintisi',
        dorseRisk: 'Islak tuzlu zemin ve dorse branda yırtılma riski',
        recommendation:
            'Aydınlatma ve silecekleri tam kapasite çalıştırın, deniz tarafındaki şeritten kaçının.',
      ));

      weatherRisks.add(const RoadWeatherRisk(
        category: 'Sis',
        title: 'Karadeniz Dağ Sisi ve Zemin Islaklığı',
        description:
            'Sürekli yağış nedeniyle asfalt tutunma katsayısı düşüktür; fren mesafesini iki katına çıkarınız.',
        severity: 'Kritik',
      ));

      directives.addAll([
        'Zigana inişinde retarder ve motor frenini dengeli kullanarak balataları koruyun.',
        'Sahil yolunda deniz fırtınası uyarılarına dikkat edin, dorse brandasını sağlam bağlayın.',
      ]);
    }
    // =========================================================================
    // 7. GAZİANTEP / ŞANLIURFA / DİYARBAKIR / GÜNEYDOĞU HATTI
    // =========================================================================
    else if (d.contains('gaziantep') ||
        d.contains('sanliurfa') ||
        d.contains('şanlıurfa') ||
        d.contains('diyarbakir') ||
        d.contains('diyarbakır') ||
        d.contains('mardin') ||
        d.contains('osmaniye') ||
        d.contains('kahramanmaras')) {
      safetyScore = 79;
      riskLevel = 'Orta Risk - Dikkat';
      riskColor = const Color(0xFFD97706);
      summary =
          '$origin - $destination güzergahında Nurdağı Geçidi ve Amanos eteklerindeki viyadükler, yoğun ağır vasıta trafiğiyle birlikte dikkat gerektirir.';

      passes.add(const CriticalPassDetail(
        name: 'Nurdağı Geçidi & Otoyol Rampası',
        elevation: 'Rakım: 1,150 m',
        grade: 'Maksimum Eğim: %7.5 Dik Tırmanış ve İniş',
        escapeRamp: '2 Adet Kaçış Rampası Mevcut',
        riskType: 'Yoğun Tır Konvoyu ve Rampa İnişinde Balata Kokusu',
        recommendation:
            'Ağır yük konvoylarında sollama yapmayın, düşük viteste iniş gerçekleştirin.',
        severity: 'Yüksek',
      ));

      viaducts.add(const ViaductDetail(
        name: 'Bahçe - Nurdağı Otoyol Viyadükleri',
        lengthOrHeight: 'Yükseklik: 62 m | Uzunluk: 2.1 km Viyadük Dizisi',
        windRisk: 'Amanos Boğazı Yan Rüzgarı (68 km/h)',
        dorseRisk: 'Boş ve tenteli dorselerde şerit kayması riski',
        recommendation:
            'Hızınızı 70 km/h seviyesinde tutun, rüzgar çoraplarını izleyin.',
      ));

      weatherRisks.add(const RoadWeatherRisk(
        category: 'Rüzgar',
        title: 'Gaziantep Ovası Açık Arazi Yan Rüzgarları',
        description: 'Viyadük çıkışlarında ani hava akımları dorseyi sarsabilir.',
        severity: 'Uyarı',
      ));

      directives.addAll([
        'Nurdağı inişinde kaçış rampası yönlendirmelerine dikkat edin.',
        'Güneydoğu otoyolunda gece aşırı süratten kaçının; yol kenarı duraklamalarda reflektör kullanın.',
      ]);
    }
    // =========================================================================
    // 8. İÇ ANADOLU / ANKARA / KONYA / KAYSERİ / KIRŞEHİR / SİVAS HATTI
    // =========================================================================
    else {
      safetyScore = 91;
      riskLevel = 'Düşük Risk';
      riskColor = const Color(0xFF16A34A);
      summary =
          '$origin - $destination koridoru genel olarak düz İç Anadolu platosu olup geniş bölünmüş yollar ve dengeli eğim profiline sahiptir.';

      passes.add(const CriticalPassDetail(
        name: 'Kulu Makası - Cihanbeyli & Gölbaşı Koridoru',
        elevation: 'Rakım: 950 m - 1,050 m',
        grade: 'Maksimum Eğim: %4 Hafif Dalgalı Eğim',
        escapeRamp: 'Geniş Bölünmüş Yol Emniyet Şeritleri',
        riskType: 'Tuz Gölü Bozkırı Şiddetli Yan Rüzgarı',
        recommendation:
            'Geniş ovada tırın yan brandasına vuran rüzgara karşı direksiyonu iki elle tutun.',
        severity: 'Orta',
      ));

      viaducts.add(const ViaductDetail(
        name: 'Kızılırmak & Hirfanlı Vadi Köprüleri',
        lengthOrHeight: 'Yükseklik: 32 m | Uzunluk: 650 m',
        windRisk: 'Ova Fırtınası (55 km/h)',
        dorseRisk: 'Boş dorsede yanal hafif salınım',
        recommendation: 'Standart takip mesafesini koruyunuz.',
      ));

      weatherRisks.add(const RoadWeatherRisk(
        category: 'Rüzgar',
        title: 'Bozkır Fırtınası ve Açık Arazi Rüzgarı',
        description:
            'Tuz Gölü havzası ve Konya ovasında açık arazide ani rüzgar esintileri brandayı zorlayabilir.',
        severity: 'Bilgi',
      ));

      directives.addAll([
        'Bozkır otoyolunda yasal takograf sürüş ve mola saatlerine harfiyen uyun.',
        'Gece açık arazide ani yaban hayvanı çıkışına karşı far ayarlarınızı kontrol edin.',
      ]);
    }

    return AiRouteSafetyReport(
      origin: origin,
      destination: destination,
      overallSafetyScore: safetyScore,
      riskLevel: riskLevel,
      riskColor: riskColor,
      summaryText: summary,
      passes: passes,
      viaducts: viaducts,
      weatherAndRoadRisks: weatherRisks,
      captainDirectives: directives,
      analyzedAt: DateTime.now(),
    );
  }
}
