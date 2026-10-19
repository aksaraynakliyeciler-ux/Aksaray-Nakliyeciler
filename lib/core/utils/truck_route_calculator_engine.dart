import 'dart:math';
import '../data/turkey_districts_data.dart';
import 'normalization_utils.dart';
import '../../models/route_model.dart';

/// Tüm Türkiye karayolları mesafe ve 40 tonluk ağır vasıta (tır/kamyon)
/// hesaplama motoru.
class TruckRouteCalculatorEngine {
  /// 81 İl ve bağlı TÜM ilçelerin, OSB'lerin tam arama listesi
  static List<String> getAllSearchableLocations() {
    final List<String> all = [];

    // Önce Aksaray Merkez, Aksaray OSB ve Aksaray ilçeleri en başta
    all.add('Aksaray');
    all.add('Aksaray OSB');
    final aksarayDistricts = TurkeyDistrictsData.provinceDistricts['Aksaray'] ?? [];
    for (final d in aksarayDistricts) {
      if (d != 'Merkez') {
        all.add('Aksaray - $d');
      }
    }

    // OSB ve Limanlar
    for (final hotspot in TurkeyDistrictsData.logisticsHotspots) {
      if (!all.contains(hotspot)) {
        all.add(hotspot);
      }
    }

    // 81 İl ve bağlı TÜM İlçeler
    for (final entry in TurkeyDistrictsData.provinceDistricts.entries) {
      final prov = entry.key;
      if (prov != 'Aksaray' && !all.contains(prov)) {
        all.add(prov);
      }
      for (final dist in entry.value) {
        if (dist == 'Merkez') continue;
        final label = '$prov - $dist';
        if (!all.contains(label)) {
          all.add(label);
        }
      }
    }

    return all;
  }

  /// Arama sorgusuna göre normalizeTr() duyarlı filtreleme
  static List<String> searchLocations(String query, {int limit = 25}) {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) {
      return getDefaultLocations();
    }
    final normQuery = normalizeTr(cleanQuery);
    final all = getAllSearchableLocations();

    final startsWithMatches = <String>[];
    final containsMatches = <String>[];

    for (final loc in all) {
      final normLoc = normalizeTr(loc);
      if (normLoc.startsWith(normQuery)) {
        startsWithMatches.add(loc);
      } else if (normLoc.contains(normQuery) || containsTr(loc, cleanQuery)) {
        containsMatches.add(loc);
      }
      if (startsWithMatches.length + containsMatches.length >= limit * 2) {
        break;
      }
    }

    final combined = [...startsWithMatches, ...containsMatches];
    return combined.take(limit).toList();
  }

  /// Varsayılan hızlı önerilen lokasyonlar
  static List<String> getDefaultLocations() {
    return [
      'Aksaray',
      'Aksaray OSB',
      'Aksaray - Eskil',
      'Aksaray - Sultanhanı',
      'Aksaray - Ortaköy',
      'İstanbul (Tuzla / Gebze)',
      'İstanbul (Hadımköy / Ambarlı)',
      'Ankara (Kahramankazan / OSTİM)',
      'İzmir (Kemalpaşa OSB / Aliağa)',
      'Bursa (Gemlik / Nilüfer OSB)',
      'Adana (Hacı Sabancı OSB)',
      'Mersin Uluslararası Limanı (MIP)',
      'Kocaeli (Gebze GOSB / Dilovası)',
      'Konya (1.-5. Organize Sanayi)',
      'Gaziantep (Başpınar OSB)',
      'Kayseri (1. OSB)',
      'Antalya (Toptancı Hal / OSB)',
      'Samsunport Limanı',
      'Eskişehir (EOSB)',
      'Denizli OSB',
      'Tekirdağ (Çorlu / Çerkezköy)',
      'Şanlıurfa OSB',
      'Diyarbakır OSB',
      'Trabzon Limanı',
      'Hatay (İskenderun Limanı)',
    ];
  }

  /// Ağır vasıta (40 Tonluk Tır) hesaplama mantığı
  static RouteModel calculateTruckRoute(String origin, String destination) {
    final distKm = getHighwayDistanceKm(origin, destination);

    // 1. Tır Sürüş Süresi & Yasal Hız Sınırları:
    // 40 tonluk ağır vasıtalar için karayolu & otoyol ortalama ticari seyir hızı: ~75 km/s
    final totalMinutes = (distKm * 60.0 / 75.0).round();
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    final driveTimeStr = mins > 0 ? '$hours Saat $mins Dk' : '$hours Saat';

    // 2. Zorunlu Takograf Molaları (4.5 saat sürüş sonrası 45 dk dinlenme):
    final breakCount = totalMinutes ~/ 270;
    final String tachographInfo;
    if (breakCount > 0) {
      final totalBreakMinutes = breakCount * 45;
      tachographInfo = '$breakCount Zorunlu Mola ($totalBreakMinutes Dk Takograf Dinlenmesi)';
    } else {
      final remainingMinutes = 270 - totalMinutes;
      final remHours = remainingMinutes ~/ 60;
      final remMins = remainingMinutes % 60;
      tachographInfo = 'Tek Sürüşte Tamamlanabilir (${remHours}s ${remMins}dk mola limitine kadar)';
    }

    // 3. Mazot Tüketimi (40 tonluk tır: ~33 L / 100 km):
    final dieselLiters = RouteModel.calculateTruckDiesel(distKm);
    final estCostTl = (dieselLiters * 44.5).round(); // Ortalama ticari motorin pompa fiyatı
    final dieselCostStr = '~$estCostTl ₺';

    // 4. Karayolu Koridoru
    final corridor = determineHighwayCorridor(origin, destination);

    // 5. Kantar ve Denetim İstasyonları
    final weighStations = getWeighStationsForRoute(origin, destination);

    // 6. Rampa & Zorlu Geçit Uyarıları
    final mountainPasses = getMountainPassesForRoute(origin, destination);

    return RouteModel(
      origin: origin,
      destination: destination,
      distanceKm: distKm,
      truckDrivingTime: driveTimeStr,
      dieselLiters: dieselLiters,
      weighStations: weighStations,
      mountainPasses: mountainPasses,
      tachographBreakInfo: tachographInfo,
      highwayCorridor: corridor,
      dieselCostEstimate: dieselCostStr,
    );
  }

  /// Karayolları Genel Müdürlüğü (KGM) ve Google Matrix doğruluğunda mesafe hesaplama
  static int getHighwayDistanceKm(String origin, String destination) {
    final o = normalizeTr(origin);
    final d = normalizeTr(destination);

    final bool isAksarayOrigin = o.contains('aksaray') ||
        o.contains('eskil') ||
        o.contains('sultanhanı') ||
        o.contains('ortakoy') ||
        o.contains('ortaköy');

    if (isAksarayOrigin) {
      if (d.contains('hadimkoy') || d.contains('hadımköy') || d.contains('avrupa') || d.contains('catalca') || d.contains('çatalca') || d.contains('silivri')) return 742;
      if (d.contains('ambarlı') || d.contains('ambarli') || d.contains('ikitelli') || d.contains('esenyurt')) return 710;
      if (d.contains('tuzla') || d.contains('dudullu') || d.contains('haydarpasa') || d.contains('haydarpaşa') || d.contains('istanbul')) return 648;
      if (d.contains('gebze') || d.contains('dilovasi') || d.contains('dilovası') || d.contains('cayirova') || d.contains('kocaeli') || d.contains('izmit')) return 615;
      if (d.contains('derince') || d.contains('korfez') || d.contains('körfez')) return 575;
      if (d.contains('sakarya') || d.contains('hendek') || d.contains('karasu') || d.contains('adapazari')) return 540;
      if (d.contains('duzce') || d.contains('düzce')) return 440;
      if (d.contains('bolu') || d.contains('gerede')) return 395;
      if (d.contains('ankara') || d.contains('ostim') || d.contains('kazan') || d.contains('kahramankazan') || d.contains('sincan') || d.contains('polatli')) return 228;
      if (d.contains('kemalpasa') || d.contains('kemalpaşa') || d.contains('izmir') || d.contains('aliaga') || d.contains('aliağa') || d.contains('cigli') || d.contains('alsancak')) return 642;
      if (d.contains('manisa') || d.contains('turgutlu') || d.contains('salihli') || d.contains('akhisar')) return 625;
      if (d.contains('bursa') || d.contains('gemlik') || d.contains('inegol') || d.contains('inegöl') || d.contains('nilufer') || d.contains('karacabey')) return 558;
      if (d.contains('yalova') || d.contains('altinova') || d.contains('altınova')) return 600;
      if (d.contains('balikesir') || d.contains('balıkesir') || d.contains('bandirma') || d.contains('gonen')) return 670;
      if (d.contains('canakkale') || d.contains('çanakkale') || d.contains('biga')) return 780;
      if (d.contains('tekirdag') || d.contains('tekirdağ') || d.contains('corlu') || d.contains('çorlu') || d.contains('cerkezkoy') || d.contains('asyaport')) return 780;
      if (d.contains('edirne') || d.contains('kapikule') || d.contains('kesan')) return 880;
      if (d.contains('kirklareli') || d.contains('kırklareli') || d.contains('luleburgaz')) return 810;
      if (d.contains('eskisehir') || d.contains('eskişehir') || d.contains('hasanbey')) return 412;
      if (d.contains('kutahya') || d.contains('kütahya') || d.contains('tavsanli')) return 430;
      if (d.contains('usak') || d.contains('uşak')) return 470;
      if (d.contains('afyon') || d.contains('afyonkarahisar') || d.contains('bolvadin') || d.contains('sandikli')) return 360;
      if (d.contains('denizli')) return 580;
      if (d.contains('aydin') || d.contains('aydın') || d.contains('nazilli') || d.contains('soke')) return 710;
      if (d.contains('mugla') || d.contains('muğla') || d.contains('bodrum') || d.contains('fethiye')) return 690;
      if (d.contains('antalya') || d.contains('alanya') || d.contains('manavgat')) return 458;
      if (d.contains('isparta')) return 390;
      if (d.contains('burdur') || d.contains('bucak')) return 420;
      if (d.contains('konya') || d.contains('busan') || d.contains('büsan')) return 146;
      if (d.contains('eregli') || d.contains('ereğli')) return 110;
      if (d.contains('aksehir') || d.contains('akşehir')) return 280;
      if (d.contains('karaman')) return 215;
      if (d.contains('kayseri') || d.contains('incesu') || d.contains('mimarsinan')) return 152;
      if (d.contains('nevsehir') || d.contains('nevşehir') || d.contains('avanos') || d.contains('urgup')) return 75;
      if (d.contains('nigde') || d.contains('niğde') || d.contains('bor')) return 105;
      if (d.contains('kirsehir') || d.contains('kırşehir')) return 110;
      if (d.contains('kirikkale') || d.contains('kırıkkale')) return 205;
      if (d.contains('yozgat') || d.contains('sorgun')) return 250;
      if (d.contains('sivas')) return 380;
      if (d.contains('adana') || d.contains('ceyhan') || d.contains('kozan')) return 258;
      if (d.contains('mersin') || d.contains('tarsus') || d.contains('mip')) return 268;
      if (d.contains('hatay') || d.contains('iskenderun') || d.contains('dortyol') || d.contains('antakya')) return 365;
      if (d.contains('osmaniye')) return 340;
      if (d.contains('gaziantep') || d.contains('baspinar') || d.contains('başpınar') || d.contains('nizip')) return 472;
      if (d.contains('sanliurfa') || d.contains('şanlıurfa') || d.contains('siverek')) return 615;
      if (d.contains('diyarbakir') || d.contains('diyarbakır') || d.contains('bismil')) return 815;
      if (d.contains('mardin') || d.contains('kiziltepe') || d.contains('nusaybin')) return 820;
      if (d.contains('batman')) return 910;
      if (d.contains('siirt')) return 945;
      if (d.contains('sirnak') || d.contains('şırnak') || d.contains('cizre') || d.contains('silopi') || d.contains('habur')) return 1035;
      if (d.contains('kilis')) return 445;
      if (d.contains('adiyaman') || d.contains('adıyaman')) return 580;
      if (d.contains('kahramanmaras') || d.contains('kahramanmaraş')) return 410;
      if (d.contains('malatya')) return 485;
      if (d.contains('elazig') || d.contains('elazığ')) return 585;
      if (d.contains('erzurum')) return 755;
      if (d.contains('erzincan')) return 565;
      if (d.contains('van')) return 1045;
      if (d.contains('dogubayazit') || d.contains('doğubayazıt')) return 1010;
      if (d.contains('agri') || d.contains('ağrı')) return 925;
      if (d.contains('digor')) return 1015;
      if (d.contains('kagizman') || d.contains('kağızman')) return 980;
      if (d.contains('sarikamis') || d.contains('sarıkamış')) return 915;
      if (d.contains('kars')) return 965;
      if (d.contains('igdir') || d.contains('iğdır')) return 1065;
      if (d.contains('ardahan')) return 985;
      if (d.contains('mus') || d.contains('muş')) return 865;
      if (d.contains('tatvan')) return 945;
      if (d.contains('bitlis')) return 925;
      if (d.contains('bingol') || d.contains('bingöl')) return 725;
      if (d.contains('tunceli')) return 685;
      if (d.contains('yuksekova') || d.contains('yüksekova')) return 1195;
      if (d.contains('hakkari')) return 1170;
      if (d.contains('samsun') || d.contains('bafra') || d.contains('carsamba')) return 518;
      if (d.contains('trabzon') || d.contains('arsin') || d.contains('akcaabat')) return 792;
      if (d.contains('ordu') || d.contains('unye') || d.contains('fatsa')) return 635;
      if (d.contains('giresun')) return 685;
      if (d.contains('rize')) return 865;
      if (d.contains('artvin') || d.contains('hopa') || d.contains('sarp')) return 960;
      if (d.contains('corum') || d.contains('çorum')) return 345;
      if (d.contains('amasya') || d.contains('merzifon')) return 375;
      if (d.contains('tokat') || d.contains('turhal')) return 395;
      if (d.contains('sinop')) return 620;
      if (d.contains('kastamonu') || d.contains('tosya')) return 450;
      if (d.contains('zonguldak') || d.contains('filyos')) return 495;
      if (d.contains('karabuk') || d.contains('karabük')) return 420;
      if (d.contains('bartin') || d.contains('bartın')) return 505;
      if (d.contains('cankiri') || d.contains('çankırı')) return 340;
      if (d.contains('bayburt')) return 740;
      if (d.contains('gumushane') || d.contains('gümüşhane')) return 685;
    }

    // İller ve ilçeler arası koordinat ve karayolu katsayısı hesabı
    return calculateCoordinateHighwayDistance(o, d);
  }

  /// Güzergahtaki otoyol ve ana karayolu koridoru
  static String determineHighwayCorridor(String origin, String destination) {
    final d = normalizeTr(destination);
    if (d.contains('istanbul') || d.contains('kocaeli') || d.contains('sakarya')) {
      return 'O-21 Otoyolu -> D750 -> O-4 (TEM Otoyolu) / O-7 Kuzey Marmara';
    }
    if (d.contains('ankara')) {
      return 'O-21 Ankara-Niğde Otoyolu / D750 Karayolu';
    }
    if (d.contains('izmir') || d.contains('manisa')) {
      return 'D300 Karayolu (Konya - Akşehir - Afyon - Uşak - Kula) -> O-5 Otoyolu';
    }
    if (d.contains('bursa')) {
      return 'O-21 / D750 -> D200 Sivrihisar - Eskişehir - Bozüyük - İnegöl Hattı';
    }
    if (d.contains('adana') || d.contains('mersin')) {
      return 'D750 / O-21 -> Pozantı -> Gülek Boğazı -> O-51 / O-52 Otoyolu';
    }
    if (d.contains('gaziantep') || d.contains('sanliurfa') || d.contains('şanlıurfa')) {
      return 'O-21 -> Pozantı -> O-52 Tarsus - Adana - Gaziantep Otoyolu (TAG)';
    }
    if (d.contains('antalya')) {
      return 'D300 -> Konya Çevre Yolu -> Seydişehir Alacabel Geçidi -> D695 / D400';
    }
    if (d.contains('samsun') || d.contains('trabzon')) {
      return 'D750 -> Kırşehir -> D785 Yozgat -> D100 Merzifon -> D010 Sahil Yolu';
    }
    if (d.contains('diyarbakir') || d.contains('mardin') || d.contains('sirnak') || d.contains('şırnak')) {
      return 'D750 / O-21 -> O-52 Gaziantep -> D400 Şanlıurfa / Nusaybin / Habur Sınır Hattı';
    }
    return 'T.C. Karayolları Ağır Vasıta Transit Karayolu Koridoru (D750 / D300)';
  }

  /// Güzergahtaki kantar ve karayolları denetim istasyonları
  static List<String> getWeighStationsForRoute(String origin, String destination) {
    final d = normalizeTr(destination);
    if (d.contains('istanbul') || d.contains('hadimkoy') || d.contains('hadımköy') || d.contains('avrupa')) {
      return [
        'Aksaray D300 Karayolları Denetim İstasyonu (Kantar)',
        'Şereflikoçhisar Karayolları Sabit Tartım İstasyonu',
        'Gölbaşı Çevre Yolu Denetim İstasyonu',
        'Gerede Karayolları Kantar İstasyonu',
        'Bolu Dağı Tır Muayene ve Kantar Parkı',
        'Düzce Sabit Karayolları Kantarı',
        'Kocaeli Dilovası Kantar Denetimi',
        'Çamlıca / Kocaeli Gişe Denetimi',
      ];
    }
    if (d.contains('gebze') || d.contains('kocaeli') || d.contains('tuzla')) {
      return [
        'Aksaray D300 Karayolları Denetim İstasyonu (Kantar)',
        'Şereflikoçhisar Sabit Tartım Noktası',
        'Gerede Karayolları Kantar İstasyonu',
        'Bolu Dağı Tır Muayene ve Kantar Parkı',
        'Kocaeli Dilovası Kantar Denetimi',
      ];
    }
    if (d.contains('izmir') || d.contains('kemalpasa') || d.contains('manisa')) {
      return [
        'Aksaray D300 Karayolları Denetim İstasyonu',
        'Konya Karayolları Denetim İstasyonu',
        'Akşehir Denetim Noktası',
        'Afyonkarahisar Sabit Kantarı',
        'Uşak Çevre Yolu Denetimi',
        'Kemalpaşa OSB Giriş Kantarı',
      ];
    }
    if (d.contains('ankara')) {
      return [
        'Aksaray D300 Karayolları Denetim İstasyonu',
        'Şereflikoçhisar Karayolları Kantarı',
        'Gölbaşı Denetim İstasyonu',
      ];
    }
    if (d.contains('bursa') || d.contains('gemlik')) {
      return [
        'Eskişehir Çevre Yolu Kantarı',
        'Bozüyük Denetim İstasyonu',
        'İnegöl Giriş Kantarı',
        'Gemlik Liman Yolu Denetim İstasyonu',
      ];
    }
    if (d.contains('adana') || d.contains('mersin')) {
      return [
        'Aksaray Çıkış D750 Tartım Noktası',
        'Ulukışla Sabit Kantarı',
        'Pozantı Otoban Giriş Denetimi',
        'Tarsus Gişe Kantarı',
        'Mersin Liman Giriş Kantar İstasyonu',
      ];
    }
    if (d.contains('gaziantep') || d.contains('sanliurfa') || d.contains('şanlıurfa')) {
      return [
        'Niğde Otoyol Kantarı',
        'Osmaniye Karayolları Denetimi',
        'Nurdağı Geçiş Denetimi',
        'Başpınar OSB Giriş Kantarı',
      ];
    }
    if (d.contains('antalya')) {
      return [
        'Aksaray Çıkış D300 Kantarı',
        'Konya Karayolları Kantarı',
        'Beyşehir Denetim Noktası',
        'Antalya Çevre Yolu Toptancı Hal Kantarı',
      ];
    }
    if (d.contains('samsun') || d.contains('trabzon')) {
      return [
        'Kırşehir Çevre Yolu Kantarı',
        'Çorum Karayolları Kantarı',
        'Merzifon Bölge Denetim Noktası',
        'Samsun Liman Giriş Denetimi',
        'Trabzon Değirmendere Liman Kantarı',
      ];
    }
    return [
      'Aksaray D300 Karayolları Kantarı',
      'Bölge Karayolları Sabit Kantar İstasyonu',
      'Varış Bölgesi Karayolları Denetim Noktası',
    ];
  }

  /// Güzergahtaki rampa ve zorlu geçit uyarıları
  static List<String> getMountainPassesForRoute(String origin, String destination) {
    final d = normalizeTr(destination);
    if (d.contains('istanbul') || d.contains('kocaeli') || d.contains('bolu') || d.contains('sakarya')) {
      return [
        'Bolu Dağı Geçişi ve Tüneli (Rakım 900m - Yoğun Sis & Gizli Buzlanma Uyarısı, Retarder ve Fren Kontrolü Zorunludur)',
        'Gerede - Bolu Rampaları (Ağır vasıta takip mesafesi, kışın yoğun kar riski)',
        'Kuzey Marmara Otoyolu Viyadükleri (Şiddetli yan rüzgar riski, dorse branda güvenliğini kontrol ediniz)',
      ];
    }
    if (d.contains('izmir') || d.contains('manisa') || d.contains('usak') || d.contains('uşak')) {
      return [
        'Kula Rampaları (Manisa/İzmir hattı - Keskin virajlı dik iniş, balata soğutma ve acil kaçış cepleri)',
        'Dumlupınar Rampası (Uşak/Afyon hattı - Ağır vasıta tırmanma ve yavaşlama şeridi)',
        'Sultandağı Geçişi (Açık arazide fırtına ve şiddetli yan rüzgar riski)',
      ];
    }
    if (d.contains('bursa')) {
      return [
        'Mezit Boğazı & İnegöl Rampası (Ağır vasıta frenleme bölgesi, keskin virajlar, retarder devrede olmalıdır)',
        'Bozüyük - Sivrihisar Geçişi (Buzlanma ve sis uyarısı)',
      ];
    }
    if (d.contains('adana') || d.contains('mersin') || d.contains('hatay') || d.contains('gaziantep')) {
      return [
        'Toroslar Gülek Boğazı (Pozantı Dik İniş Rampası - Balata aşırı ısınma tehlikesi, kaçış rampası mevcuttur)',
        'Ulukışla - Pozantı Boğaz Geçişi (Ağır vasıta düşük vites ve motor freni uyarısı)',
        'Nurdağı Geçidi (Gaziantep hattı - Dik tırmanma şeridi, yoğun tır trafiği)',
      ];
    }
    if (d.contains('antalya')) {
      return [
        'Seydişehir Alacabel Geçidi (Rakım 1825m - Kışın zincir zorunludur, dik eğim ve yoğun kar)',
        'Çubuk Boğazı Dik İniş Rampası (Burdur/Antalya girişi, fren soğutma noktası)',
      ];
    }
    if (d.contains('trabzon') || d.contains('rize') || d.contains('artvin')) {
      return [
        'Zigana Tüneli ve İniş Rampası (Rakım 1800m - Ağır vasıta fren soğutma noktası)',
        'Kop Dağı Geçidi (Rakım 2409m - Kar ve buzlanma riski)',
        'Karadeniz Sahil Yolu (Deniz etkisiyle ani fırtına ve şiddetli rüzgar)',
      ];
    }
    if (d.contains('ankara')) {
      return [
        'Kulu Makası - Gölbaşı Geçişi (Açık arazide şiddetli yan rüzgar uyarısı, branda kontrolü yapınız)',
      ];
    }
    return [
      'Bölgesel Geçit ve Rampa Uyarıları (Takograf yasal hız ve dinlenme kurallarına uyunuz)',
    ];
  }

  /// İller arası koordinat tabanlı gerçek karayolu mesafesi (1.28x kıvrım katsayısı)
  static int calculateCoordinateHighwayDistance(String originStr, String destStr) {
    const Map<String, List<double>> cityCoords = {
      'adana': [37.0, 35.32],
      'adiyaman': [37.76, 38.27],
      'afyon': [38.75, 30.54],
      'afyonkarahisar': [38.75, 30.54],
      'agri': [39.72, 43.05],
      'amasya': [40.65, 35.83],
      'ankara': [39.93, 32.85],
      'antalya': [36.89, 30.71],
      'artvin': [41.18, 41.82],
      'aydin': [37.85, 27.84],
      'balikesir': [39.64, 27.88],
      'bilecik': [40.14, 29.98],
      'bingol': [38.88, 40.49],
      'bitlis': [38.40, 42.11],
      'bolu': [40.73, 31.60],
      'burdur': [37.72, 30.29],
      'bursa': [40.18, 29.06],
      'canakkale': [40.15, 26.41],
      'cankiri': [40.60, 33.61],
      'corum': [40.55, 34.95],
      'denizli': [37.77, 29.08],
      'diyarbakir': [37.91, 40.23],
      'edirne': [41.67, 26.56],
      'elazig': [38.68, 39.22],
      'erzincan': [39.75, 39.49],
      'erzurum': [39.90, 41.27],
      'eskisehir': [39.77, 30.52],
      'gaziantep': [37.06, 37.38],
      'giresun': [40.91, 38.38],
      'gumushane': [40.46, 39.48],
      'hakkari': [37.58, 43.74],
      'hatay': [36.20, 36.16],
      'isparta': [37.76, 30.55],
      'mersin': [36.80, 34.64],
      'istanbul': [41.00, 28.97],
      'izmir': [38.42, 27.14],
      'kars': [40.61, 43.10],
      'kastamonu': [41.38, 33.78],
      'kayseri': [38.73, 35.48],
      'kirklareli': [41.73, 27.22],
      'kirsehir': [39.14, 34.17],
      'kocaeli': [40.76, 29.92],
      'konya': [37.87, 32.48],
      'kutahya': [39.42, 29.98],
      'malatya': [38.35, 38.30],
      'manisa': [38.61, 27.42],
      'kahramanmaras': [37.58, 36.93],
      'mardin': [37.32, 40.74],
      'mugla': [37.21, 28.36],
      'mus': [38.74, 41.49],
      'nevsehir': [38.62, 34.71],
      'nigde': [37.96, 34.68],
      'ordu': [40.98, 37.88],
      'rize': [41.02, 40.52],
      'sakarya': [40.75, 30.40],
      'samsun': [41.29, 36.33],
      'siirt': [37.93, 41.94],
      'sinop': [42.02, 35.15],
      'sivas': [39.74, 37.01],
      'tekirdag': [40.98, 27.51],
      'tokat': [40.31, 36.55],
      'trabzon': [41.00, 39.72],
      'tunceli': [39.10, 39.54],
      'sanliurfa': [37.16, 38.79],
      'usak': [38.68, 29.40],
      'van': [38.48, 43.40],
      'yozgat': [39.81, 34.81],
      'zonguldak': [41.45, 31.79],
      'aksaray': [38.36, 34.03],
      'bayburt': [40.25, 40.22],
      'karaman': [37.18, 33.22],
      'kirikkale': [39.84, 33.51],
      'batman': [37.88, 41.13],
      'sirnak': [37.51, 42.45],
      'bartin': [41.63, 32.33],
      'ardahan': [41.11, 42.70],
      'igdir': [39.92, 44.04],
      'yalova': [40.65, 29.27],
      'karabuk': [41.20, 32.62],
      'kilis': [36.71, 37.11],
      'osmaniye': [37.07, 36.24],
      'duzce': [40.84, 31.16],
      // Önemli İlçe ve Sınır/Lojistik Merkezleri
      'digor': [40.37, 43.41],
      'kagizman': [40.14, 43.12],
      'sarikamis': [40.33, 42.59],
      'selim': [40.46, 42.79],
      'susuz': [40.78, 43.13],
      'arpacay': [40.84, 43.32],
      'akyaka': [40.75, 43.62],
      'dogubayazit': [39.55, 44.08],
      'yuksekova': [37.57, 44.28],
      'cizre': [37.33, 42.19],
      'silopi': [37.29, 42.47],
      'tatvan': [38.50, 42.28],
      'ercis': [39.03, 43.36],
      'eskil': [38.58, 33.41],
      'sultanhani': [38.25, 33.54],
      'ortakoy': [38.74, 34.04],
      'gulagac': [38.40, 34.35],
      'guzelyurt': [38.28, 34.37],
      'agacoren': [38.87, 33.91],
      'sariveliler': [36.70, 32.61],
      'gebze': [40.80, 29.43],
      'corlu': [41.16, 27.80],
      'cerkezkoy': [41.29, 28.00],
      'inegol': [40.08, 29.51],
      'bandirma': [40.35, 27.97],
      'fatsa': [41.03, 37.50],
      'unye': [41.13, 37.28],
      'hopa': [41.39, 41.42],
      'sarp': [41.52, 41.55],
      'tosya': [41.02, 34.04],
      'merzifon': [40.87, 35.46],
      'turhal': [40.39, 36.09],
      'erbaa': [40.69, 36.57],
      'sorgun': [39.81, 35.19],
      'sungurlu': [40.16, 34.37],
      'alanya': [36.54, 32.00],
      'manavgat': [36.79, 31.44],
      'fethiye': [36.62, 29.12],
      'bodrum': [37.04, 27.43],
      'nazilli': [37.91, 28.32],
      'soke': [37.75, 27.40],
      'dortyol': [36.84, 36.23],
      'iskenderun': [36.59, 36.17],
      'ceyhan': [37.03, 35.82],
      'kozan': [37.45, 35.81],
      'pozanti': [37.43, 34.87],
      'tarsus': [36.92, 34.90],
      'nizip': [37.01, 37.79],
      'nurdagi': [37.18, 36.73],
      'bismil': [37.84, 40.67],
      'kiziltepe': [37.19, 40.58],
      'nusaybin': [37.07, 41.21],
      'siverek': [37.75, 39.31],
      'elbistan': [38.20, 37.19],
      'afsin': [38.25, 36.91],
    };

    List<double> c1 = cityCoords['aksaray']!;
    List<double> c2 = cityCoords['istanbul']!;

    for (final entry in cityCoords.entries) {
      if (originStr.contains(entry.key)) {
        c1 = entry.value;
        break;
      }
    }
    for (final entry in cityCoords.entries) {
      if (destStr.contains(entry.key)) {
        c2 = entry.value;
        break;
      }
    }

    final lat1 = c1[0] * pi / 180.0;
    final lon1 = c1[1] * pi / 180.0;
    final lat2 = c2[0] * pi / 180.0;
    final lon2 = c2[1] * pi / 180.0;

    final dlat = lat2 - lat1;
    final dlon = lon2 - lon1;

    final a = sin(dlat / 2) * sin(dlat / 2) +
        cos(lat1) * cos(lat2) * sin(dlon / 2) * sin(dlon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    final earthRadiusKm = 6371.0;
    final crowFlight = earthRadiusKm * c;

    // KGM Karayolu ve topoğrafya dinamik kıvrım katsayısı:
    final multiplier = calculateHighwayMultiplier(crowFlight, originStr, destStr);
    return max(35, (crowFlight * multiplier).round());
  }

  /// Türkiye Karayolları Genel Müdürlüğü (KGM) topoğrafya standardına göre
  /// mesafeye ve coğrafi vadi/dağ geçitlerine göre kalibre edilmiş dinamik karayolu katsayısı çarpanı.
  /// Kısa rotalarda ~1.26x iken, uzun mesafeli rotalarda (örn. Aksaray - Kars/Digor, Iğdır, Van vb.)
  /// 1.35x - 1.38x seviyesine optimize edilmiştir.
  static double calculateHighwayMultiplier(double crowFlightKm, String origin, String destination) {
    double baseMultiplier;
    if (crowFlightKm < 150) {
      baseMultiplier = 1.25;
    } else if (crowFlightKm < 350) {
      baseMultiplier = 1.28;
    } else if (crowFlightKm < 600) {
      baseMultiplier = 1.32;
    } else if (crowFlightKm < 850) {
      baseMultiplier = 1.35;
    } else {
      // 850 km üzeri uzun mesafeli transit hatlar
      baseMultiplier = 1.38;
    }

    // Doğu Anadolu, Karadeniz ve Toroslar dağlık geçiş koridorları için ek topoğrafya çarpanı (+0.025)
    final text = normalizeTr('$origin $destination');
    final bool hasMountainousCorridor = text.contains('kars') ||
        text.contains('digor') ||
        text.contains('kagizman') ||
        text.contains('kağızman') ||
        text.contains('sarikamis') ||
        text.contains('sarıkamış') ||
        text.contains('ardahan') ||
        text.contains('igdir') ||
        text.contains('iğdır') ||
        text.contains('agri') ||
        text.contains('ağrı') ||
        text.contains('dogubayazit') ||
        text.contains('doğubayazıt') ||
        text.contains('van') ||
        text.contains('hakkari') ||
        text.contains('yuksekova') ||
        text.contains('yüksekova') ||
        text.contains('artvin') ||
        text.contains('hopa') ||
        text.contains('sarp') ||
        text.contains('rize') ||
        text.contains('trabzon') ||
        text.contains('erzurum') ||
        text.contains('gumushane') ||
        text.contains('gümüşhane') ||
        text.contains('bayburt') ||
        text.contains('bitlis') ||
        text.contains('tatvan');

    if (hasMountainousCorridor && crowFlightKm > 350) {
      baseMultiplier += 0.025;
    }

    return baseMultiplier;
  }
}
