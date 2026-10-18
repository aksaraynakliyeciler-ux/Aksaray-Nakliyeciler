import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data/turkey_road_services.dart';
import 'models/road_service_item.dart';
import '../monetization/services/ad_frequency_manager.dart';
import '../../core/utils/normalization_utils.dart';
import '../../core/utils/turkish_input_formatters.dart';

/// Türkiye Geneli Yol Yardımı ve Ağır Vasıta Usta Rehberi
class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  // Seçili İl (Açılır Menü)
  String _selectedCity = 'Tüm Türkiye';

  // Seçili Kategori
  String _selectedCategory = 'Tümü';

  // Arama Sorgusu
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // Canlı GPS Konum Durumu
  bool _isLocationActive = false;
  Position? _currentPosition;
  bool _isLoadingLocation = false;
  String? _detectedLocationInfo;
  bool _isGpsDisabled = false;
  bool _isPermissionPermanentlyDenied = false;
  bool _locationDisclosureAccepted = false;

  // Servis Listeleri
  List<RoadServiceItem> _allServices = [];
  List<RoadServiceItem> _displayedServices = [];

  // Türkiye İller Listesi (Açılır Menü / Dropdown için)
  final List<String> _cities = [
    'Tüm Türkiye',
    'Aksaray',
    'Adana',
    'Afyonkarahisar',
    'Ağrı',
    'Ankara',
    'Antalya',
    'Artvin',
    'Bolu',
    'Bursa',
    'Çorum',
    'Edirne',
    'Erzincan',
    'Erzurum',
    'Gaziantep',
    'Hatay',
    'İstanbul',
    'İzmir',
    'Kayseri',
    'Kocaeli',
    'Konya',
    'Malatya',
    'Mardin',
    'Mersin',
    'Niğde',
    'Sakarya',
    'Samsun',
    'Şanlıurfa',
    'Şırnak',
    'Trabzon',
  ];

  // Kategoriler
  final List<String> _categories = [
    'Tümü',
    'Çekici & Vinç',
    'Nöbetçi Lastikçi',
    'Fren & Körük',
    'Motor & Tamirhane',
    'Elektrik & Takograf',
  ];

  @override
  void initState() {
    super.initState();
    _loadInitialServices();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Verileri yükle
  void _loadInitialServices() {
    _allServices = TurkeyRoadServicesData.getVerifiedServices();
    _applyFilterAndSort();
  }

  /// Google Play Politikaları Uyarınca Şeffaf Konum Bilgilendirme (Rationale Dialog)
  void _promptLocationRationale() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.location_on, color: Color(0xFF16A34A)),
            SizedBox(width: 8),
            Text('Konum İzni Açık Bilgilendirme', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Google Play Politikaları Uyarınca Şeffaf Bilgilendirme:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF16A34A)),
            ),
            SizedBox(height: 8),
            Text(
              'Aksaray Nakliyeciler uygulaması, bulunduğunuz konumu YALNIZCA en yakındaki tır çekicilerini, nöbetçi lastikçileri ve ağır vasıta tamircilerini mesafelerine (km) göre listelemek amacıyla anlık olarak kullanır.\n\n'
              '• Konumunuz arka planda KESİNLİKLE takip edilmez.\n'
              '• Konum verisi sunucularda saklanmaz veya kaydedilmez.\n'
              '• Üçüncü şahıslarla veya reklam ağlarıyla asla paylaşılmaz.\n'
              '• İzin vermeden de il seçimi yaparak (Aksaray, Ankara, Konya vb.) tüm servisleri listeleyebilirsiniz.',
              style: TextStyle(fontSize: 12.5, height: 1.4),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç (İl Seçimi Yap)'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF16A34A)),
            onPressed: () {
              Navigator.pop(ctx);
              _locationDisclosureAccepted = true;
              _activateLocation();
            },
            child: const Text('İzin Ver ve Konumu Kullan'),
          ),
        ],
      ),
    );
  }

  void _requestLocationWithDisclosure() {
    if (_locationDisclosureAccepted) {
      _activateLocation();
    } else {
      _promptLocationRationale();
    }
  }

  /// Konum İzni İste ve En Yakın Servisleri Sırala
  Future<void> _activateLocation() async {
    if (!mounted) return;
    setState(() {
      _isLoadingLocation = true;
      _isGpsDisabled = false;
      _isPermissionPermanentlyDenied = false;
    });

    try {
      // 1. Cihaz Konum Servisi Kontrolü
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _isLoadingLocation = false;
          _isGpsDisabled = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cihazınızın GPS konumu kapalı. Lütfen GPS servisini açınız veya ilden seçim yapınız.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
        return;
      }

      // 2. İzin İsteme
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (!mounted) return;
          setState(() {
            _isLoadingLocation = false;
            _isLocationActive = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Konum izni verilmedi. Standart liste gösteriliyor.'),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _isLoadingLocation = false;
          _isPermissionPermanentlyDenied = true;
        });
        return;
      }

      // 3. Konum Al (4 saniye fail-safe timeLimit)
      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 4),
        );
      } catch (_) {
        position = await Geolocator.getLastKnownPosition();
      }

      if (position != null) {
        _currentPosition = position;
        _isLocationActive = true;

        // 4. Türkiye genelindeki tüm servislere mesafeyi hesapla
        for (var service in _allServices) {
          final distanceInMeters = Geolocator.distanceBetween(
            position.latitude,
            position.longitude,
            service.latitude,
            service.longitude,
          );
          service.distanceKm = double.parse((distanceInMeters / 1000.0).toStringAsFixed(1));
        }

        // En yakından en uzağa sırala
        _allServices.sort((a, b) {
          final distA = a.distanceKm ?? 999999.0;
          final distB = b.distanceKm ?? 999999.0;
          return distA.compareTo(distB);
        });

        // En yakın il bilgisini tespit et
        if (_allServices.isNotEmpty) {
          final nearest = _allServices.first;
          _detectedLocationInfo = '${nearest.city} / ${nearest.district} (${nearest.distanceKm} km)';
          // Otomatik olarak tüm Türkiye genelinde en yakından sıralanır
          _selectedCity = 'Tüm Türkiye';
        }

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Konumunuz alındı: En yakındaki ustalar listelendi.'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('GPS sinyali alınamadı. Lütfen tekrar deneyiniz.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Konum hatası: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoadingLocation = false);
        _applyFilterAndSort();
      }
    }
  }

  /// Konumu Kapat
  void _deactivateLocation() {
    setState(() {
      _isLocationActive = false;
      _currentPosition = null;
      _detectedLocationInfo = null;
      for (var s in _allServices) {
        s.distanceKm = null;
      }
      _applyFilterAndSort();
    });
  }

  /// Filtreleme ve Sıralama
  void _applyFilterAndSort() {
    setState(() {
      _displayedServices = _allServices.where((service) {
        // 1. İl Filtresi (Dropdown)
        bool matchesCity = true;
        if (_selectedCity != 'Tüm Türkiye') {
          matchesCity = normalizeTr(service.city) == normalizeTr(_selectedCity);
        }

        // 2. Kategori Filtresi
        bool matchesCategory = true;
        if (_selectedCategory == 'Çekici & Vinç') {
          matchesCategory = service.category.contains('Çekici') || service.category.contains('Vinç');
        } else if (_selectedCategory == 'Nöbetçi Lastikçi') {
          matchesCategory = service.category.contains('Lastik');
        } else if (_selectedCategory == 'Fren & Körük') {
          matchesCategory = service.category.contains('Fren') || service.category.contains('Körük');
        } else if (_selectedCategory == 'Motor & Tamirhane') {
          matchesCategory = service.category.contains('Tamir') || service.category.contains('Motor');
        } else if (_selectedCategory == 'Elektrik & Takograf') {
          matchesCategory = service.category.contains('Elektrik') || service.category.contains('Takograf');
        }

        // 3. Arama Sorgusu (İlçe, Adres, Firma Adı, Usta Adı)
        bool matchesSearch = true;
        if (_searchQuery.isNotEmpty) {
          matchesSearch = containsTr(service.name, _searchQuery) ||
              containsTr(service.city, _searchQuery) ||
              containsTr(service.district, _searchQuery) ||
              containsTr(service.address, _searchQuery) ||
              containsTr(service.region, _searchQuery);
        }

        return matchesCity && matchesCategory && matchesSearch;
      }).toList();
    });
  }

  /// Doğrudan Telefonla Arama Başlatma (`url_launcher` - tel: protokolü)
  Future<void> _callServicePhone(String phone) async {
    AdFrequencyManager.instance.handleActionWithAd(
      context: context,
      module: AdModule.routesAndHelp,
      onProceed: () => _executePhoneCall(phone),
    );
  }

  Future<void> _executePhoneCall(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri.parse('tel:$cleanPhone');

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Arama başlatılamadı: $phone'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    }
  }

  /// WhatsApp Mesajı ile Ulaşma
  Future<void> _messageOnWhatsApp(RoadServiceItem service) async {
    final cleanPhone = service.phone.replaceAll(RegExp(r'[^0-9]'), '');
    final intlPhone = cleanPhone.startsWith('0') ? '9$cleanPhone' : '90$cleanPhone';

    String locationNote = '';
    if (_currentPosition != null) {
      locationNote = ' (Enlem: ${_currentPosition!.latitude.toStringAsFixed(4)}, Boylam: ${_currentPosition!.longitude.toStringAsFixed(4)})';
    }

    final message =
        'Selamünaleyküm usta, Aksaray Nakliyeciler yol yardımı uygulamasından ulaşıyorum. Tır/Kamyonum arıza yaptı, yol yardımına ihtiyacım var.$locationNote';

    final uri = Uri.parse('https://wa.me/$intlPhone?text=${Uri.encodeComponent(message)}');

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _callServicePhone(service.phone);
      }
    } catch (_) {
      _callServicePhone(service.phone);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '7/24 Türkiye Geneli Yol Yardımı',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        centerTitle: false,
      ),
      body: Column(
        children: [
          // 1. ÜST BİLGİLENDİRME VE 112 ACİL BUTONU
          _buildEmergencyBanner(context),

          // 2. ÜSTTE "KONUMU AÇ" BUTONU / DURUM KARTI
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: _buildLocationStatusCard(isDark),
          ),

          // 3. İL SEÇİMİ (AÇILIR MENÜ / DROPDOWN) VE ARAMA ÇUBUĞU
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
            child: Row(
              children: [
                // İl Açılır Menüsü (Dropdown)
                Expanded(
                  flex: 5,
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedCity,
                        isExpanded: true,
                        icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF2563EB)),
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black84,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        items: _cities.map((city) {
                          return DropdownMenuItem<String>(
                            value: city,
                            child: Row(
                              children: [
                                Icon(
                                  city == 'Tüm Türkiye' ? Icons.public : Icons.location_on,
                                  size: 16,
                                  color: const Color(0xFF2563EB),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    city,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (newCity) {
                          if (newCity != null) {
                            setState(() {
                              _selectedCity = newCity;
                              _applyFilterAndSort();
                            });
                          }
                        },
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                // Arama Kutusu (İlçe, Mevkii, Usta Adı)
                Expanded(
                  flex: 6,
                  child: SizedBox(
                    height: 48,
                    child: TextField(
                      controller: _searchController,
                      inputFormatters: [TurkishTextInputFormatter.textWithPunctuation],
                      decoration: InputDecoration(
                        hintText: 'İlçe, mevkii veya usta...',
                        hintStyle: const TextStyle(fontSize: 12),
                        prefixIcon: const Icon(Icons.search, size: 18),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 16),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _searchQuery = '';
                                    _applyFilterAndSort();
                                  });
                                },
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                        filled: true,
                        fillColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                          ),
                        ),
                      ),
                      onChanged: (val) {
                        setState(() {
                          _searchQuery = val.trim();
                          _applyFilterAndSort();
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 4. KATEGORİ FİLTRE ÇİPLERİ (Yatay Kaydırılabilir)
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final cat = _categories[index];
                final isSelected = _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(cat, style: const TextStyle(fontSize: 11.5)),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = cat;
                        _applyFilterAndSort();
                      });
                    },
                    selectedColor: const Color(0xFF2563EB).withOpacity(0.15),
                    checkmarkColor: const Color(0xFF2563EB),
                    labelStyle: TextStyle(
                      color: isSelected ? const Color(0xFF2563EB) : (isDark ? Colors.white70 : Colors.black84),
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                );
              },
            ),
          ),

          // 5. LİSTE BAŞLIĞI VE SONUÇ SAYISI
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _selectedCity == 'Tüm Türkiye' ? 'Tüm Türkiye Servisleri' : '$_selectedCity Ustaları & Servisleri',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Text(
                  '${_displayedServices.length} kayıtlı usta',
                  style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                ),
              ],
            ),
          ),

          // 6. SERVİS LİSTESİ (KARTLAR)
          Expanded(
            child: _displayedServices.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.search_off, size: 48, color: Colors.grey),
                        const SizedBox(height: 10),
                        Text(
                          '$_selectedCity için kriterlere uygun servis bulunamadı.',
                          style: const TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _selectedCity = 'Tüm Türkiye';
                              _selectedCategory = 'Tümü';
                              _searchController.clear();
                              _searchQuery = '';
                              _applyFilterAndSort();
                            });
                          },
                          child: const Text('Tüm Türkiye Listesine Dön'),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                    itemCount: _displayedServices.length,
                    itemBuilder: (context, index) {
                      final service = _displayedServices[index];
                      return KeyedSubtree(
                        key: ValueKey('service_${service.id}'),
                        child: _buildServiceCard(context, service, isDark),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  /// 112 Acil Yardım Kartı
  Widget _buildEmergencyBanner(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      child: InkWell(
        onTap: () => _callServicePhone('112'),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFEF4444).withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.25)),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 18),
              SizedBox(width: 8),
              Text(
                'Kaza veya Can Güvenliği Durumunda: 112 Acil Çağrı',
                style: TextStyle(
                  color: Color(0xFFDC2626),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Üst Konum Durumu / "Konumu Aç" Butonu
  Widget _buildLocationStatusCard(bool isDark) {
    if (_isLoadingLocation) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF2563EB).withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF2563EB).withOpacity(0.3)),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2563EB)),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Konumunuz alınıyor ve en yakın ustalar sıralanıyor...',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF2563EB)),
              ),
            ),
          ],
        ),
      );
    }

    if (_isGpsDisabled) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFEF4444).withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.location_off, color: Color(0xFFDC2626), size: 20),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Cihazın GPS konumu kapalı.',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFDC2626)),
              ),
            ),
            ElevatedButton(
              onPressed: () => Geolocator.openLocationSettings(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
              ),
              child: const Text('GPS Aç'),
            ),
          ],
        ),
      );
    }

    if (_isPermissionPermanentlyDenied) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF2563EB).withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF2563EB).withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.settings, color: Color(0xFF2563EB), size: 20),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Konum izni kapalı. Yakındaki ustalar için açınız.',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2563EB)),
              ),
            ),
            ElevatedButton(
              onPressed: () => Geolocator.openAppSettings(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
              ),
              child: const Text('İzin Aç'),
            ),
          ],
        ),
      );
    }

    // Konum Açıkken Gösterilecek Canlı Kart
    if (_isLocationActive && _currentPosition != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF16A34A).withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF16A34A).withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Konum Açık • En Yakından Sıralandı',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF15803D)),
                  ),
                  if (_detectedLocationInfo != null)
                    Text(
                      '📍 $_detectedLocationInfo',
                      style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : Colors.black84),
                    ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh, color: Color(0xFF16A34A), size: 18),
              onPressed: _requestLocationWithDisclosure,
              tooltip: 'Konumu Yenile',
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.grey, size: 18),
              onPressed: _deactivateLocation,
              tooltip: 'Kapat',
            ),
          ],
        ),
      );
    }

    // Konum Henüz Açılmamış: Belirgin "Konumu Aç" Butonu
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF2563EB).withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB).withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.my_location, color: Color(0xFF2563EB), size: 20),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Size En Yakın Ustaları Bulun',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                ),
                Text(
                  'Bulunduğunuz yere en yakın servisleri km ile sıralar.',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            onPressed: _requestLocationWithDisclosure,
            icon: const Icon(Icons.near_me, size: 15),
            label: const Text('Konumu Aç', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16A34A),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }

  /// Servis Kartı (İşletme adı, adres, mesafe, telefon ve Ustayı Ara)
  Widget _buildServiceCard(BuildContext context, RoadServiceItem service, bool isDark) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Üst Rozetler (Kategori, İl/İlçe, Onay Rozeti)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2563EB).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(service.icon, color: const Color(0xFF2563EB), size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2563EB).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              service.category,
                              style: const TextStyle(
                                color: Color(0xFF2563EB),
                                fontWeight: FontWeight.bold,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.grey.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '${service.city} / ${service.district}',
                              style: TextStyle(
                                color: isDark ? Colors.white70 : Colors.black84,
                                fontWeight: FontWeight.w600,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                          if (service.badge.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF16A34A).withOpacity(0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                service.badge,
                                style: const TextStyle(
                                  color: Color(0xFF16A34A),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10.5,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        service.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Adres Bilgisi
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_outlined, size: 15, color: Colors.grey),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    service.address,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white70 : Colors.black84,
                    ),
                  ),
                ),
              ],
            ),

            // Mesafe Bilgisi (Konum açıkken gösterilir)
            if (service.distanceKm != null) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF16A34A).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFF16A34A).withOpacity(0.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.near_me, size: 13, color: Color(0xFF16A34A)),
                    const SizedBox(width: 4),
                    Text(
                      'Bulunduğunuz Noktaya Mesafe: ${service.distanceKm} km',
                      style: const TextStyle(
                        color: Color(0xFF16A34A),
                        fontWeight: FontWeight.bold,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const Divider(height: 18),

            // Alt Kısım: Telefon Numarası & HIZLI ARAMA BUTONU ("Ustayı Ara")
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Doğrulanmış Telefon',
                        style: TextStyle(fontSize: 10.5, color: Colors.grey),
                      ),
                      Text(
                        service.phone,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),

                // WhatsApp Butonu
                IconButton(
                  onPressed: () => _messageOnWhatsApp(service),
                  tooltip: 'WhatsApp ile Konum Bildir',
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366).withOpacity(0.12),
                    foregroundColor: const Color(0xFF128C7E),
                  ),
                  icon: const Icon(Icons.message_outlined, size: 18),
                ),

                const SizedBox(width: 6),

                // HIZLI ARAMA BUTONU: "Ustayı Ara"
                ElevatedButton.icon(
                  onPressed: () => _callServicePhone(service.phone),
                  icon: const Icon(Icons.phone_in_talk, size: 16),
                  label: const Text(
                    'Ustayı Ara',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    elevation: 1,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
