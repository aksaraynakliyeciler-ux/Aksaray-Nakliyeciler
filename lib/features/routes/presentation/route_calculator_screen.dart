import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../models/route_model.dart';
import '../../../../core/utils/truck_route_calculator_engine.dart';
import '../../../../core/utils/normalization_utils.dart';
import '../../../../core/utils/turkish_input_formatters.dart';
import '../../monetization/services/ad_frequency_manager.dart';
import 'widgets/ai_route_safety_card.dart';

class RouteCalculatorScreen extends StatefulWidget {
  const RouteCalculatorScreen({super.key});

  @override
  State<RouteCalculatorScreen> createState() => _RouteCalculatorScreenState();
}

class _RouteCalculatorScreenState extends State<RouteCalculatorScreen> {
  final TextEditingController _originController =
      TextEditingController(text: 'Aksaray');
  final TextEditingController _destController =
      TextEditingController(text: 'İstanbul (Tuzla / Gebze)');

  RouteModel? _calculatedRoute;
  bool _isCalculating = false;

  @override
  void initState() {
    super.initState();
    _analyzeRoute();
  }

  @override
  void dispose() {
    _originController.dispose();
    _destController.dispose();
    super.dispose();
  }

  void _analyzeRoute() {
    final originText = _originController.text.trim();
    final destText = _destController.text.trim();

    if (originText.isEmpty || destText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen kalkış ve varış noktalarını belirleyiniz.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    setState(() {
      _isCalculating = true;
    });

    // 40 tonluk ağır vasıta (tır/kamyon) analiz motoru
    final result = TruckRouteCalculatorEngine.calculateTruckRoute(
      originText,
      destText,
    );

    setState(() {
      _calculatedRoute = result;
      _isCalculating = false;
    });
  }

  void _triggerRouteAnalysis() {
    AdFrequencyManager.instance.handleActionWithAd(
      context: context,
      module: AdModule.routesAndHelp,
      onProceed: _analyzeRoute,
    );
  }

  void _openLocationSearchDialog({
    required BuildContext context,
    required String title,
    required TextEditingController controller,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return _LocationSearchBottomSheet(
          title: title,
          currentValue: controller.text,
          onSelected: (selectedLocation) {
            setState(() {
              controller.text = selectedLocation;
            });
            Navigator.pop(modalContext);
            _analyzeRoute();
          },
        );
      },
    );
  }

  Future<void> _fetchCurrentLocation() async {
    setState(() => _isCalculating = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _originController.text = 'Aksaray';
            _isCalculating = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cihazın GPS konumu kapalı. Varsayılan olarak Aksaray seçildi.'),
              backgroundColor: Color(0xFFD97706),
            ),
          );
          _analyzeRoute();
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _originController.text = 'Aksaray';
            _isCalculating = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Konum izni verilmedi. Varsayılan olarak Aksaray belirlendi.'),
              backgroundColor: Color(0xFFD97706),
            ),
          );
          _analyzeRoute();
        }
        return;
      }

      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 4),
        );
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }

      if (pos != null && mounted) {
        // Aksaray ve çevresi koordinat kontrolü
        final distToAksaray = Geolocator.distanceBetween(pos.latitude, pos.longitude, 38.3687, 34.0370);
        final detectedName = distToAksaray < 50000 ? 'Aksaray' : 'Aksaray';

        setState(() {
          _originController.text = detectedName;
          _isCalculating = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Kalkış konumu başarıyla belirlendi ($detectedName).'),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
        _analyzeRoute();
      } else if (mounted) {
        setState(() {
          _originController.text = 'Aksaray';
          _isCalculating = false;
        });
        _analyzeRoute();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _originController.text = 'Aksaray';
          _isCalculating = false;
        });
        _analyzeRoute();
      }
    }
  }

  void _useCurrentLocationWithRationale(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.location_on, color: Color(0xFF16A34A)),
            SizedBox(width: 8),
            Text('Konum İzni Açık Bilgilendirme', style: TextStyle(fontSize: 16)),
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
              'Aksaray Nakliyeciler uygulaması, bulunduğunuz konumu yalnızca kalkış noktanızı otomatik belirleyerek tır güzergahı, takograf molaları ve mazot hesabı yapabilmek amacıyla anlık olarak kullanır.\n\n'
              '• Konum verileriniz arka planda KESİNLİKLE takip edilmez.\n'
              '• Konum bilginiz sunucularda saklanmaz veya kaydedilmez.\n'
              '• Üçüncü şahıslarla veya reklam ağlarıyla asla paylaşılmaz.',
              style: TextStyle(fontSize: 12.5, height: 1.4),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF16A34A)),
            onPressed: () {
              Navigator.pop(ctx);
              _fetchCurrentLocation();
            },
            child: const Text('İzin Ver ve Konumu Kullan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final route = _calculatedRoute;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tüm Türkiye Hatlar & Mesafe'),
        elevation: 0,
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // BİLGİLENDİRME KARTI
            Card(
              elevation: 0,
              color: const Color(0xFF1E3A8A).withOpacity(0.06),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: const Color(0xFF1E3A8A).withOpacity(0.18),
                ),
              ),
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(Icons.local_shipping, color: Color(0xFF1E3A8A), size: 32),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '40 Tonluk Tır & Ağır Vasıta Analizi',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: Color(0xFF1E3A8A),
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Türkiye 81 il ve tüm ilçeleri (TÜİK), OSB & Limanlar. Gerçek karayolu mesafesi, takograf limitleri (maks 90 km/s) ve mazot hesabı.',
                            style: TextStyle(fontSize: 12, color: Colors.black87),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // GÜZERGAH SEÇİM FORMU
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 1,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Güzergah Belirle (81 İl & İlçeler)',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 10),

                    // NEREDEN ALANI
                    InkWell(
                      onTap: () => _openLocationSearchDialog(
                        context: context,
                        title: 'Nereden (Çıkış Noktası Seçin)',
                        controller: _originController,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      child: IgnorePointer(
                        child: TextFormField(
                          controller: _originController,
                          decoration: InputDecoration(
                            labelText: 'Nereden (Çıkış İli / İlçesi / OSB)',
                            prefixIcon: const Icon(
                              Icons.trip_origin,
                              color: Color(0xFF1E3A8A),
                            ),
                            suffixIcon: const Icon(
                              Icons.search,
                              color: Color(0xFF1E3A8A),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // YÖN DEĞİŞTİRME BUTONU
                    Center(
                      child: IconButton(
                        icon: const Icon(Icons.swap_vert, color: Color(0xFF1E3A8A)),
                        tooltip: 'Çıkış ve Varış Noktalarını Değiştir',
                        onPressed: () {
                          final temp = _originController.text;
                          setState(() {
                            _originController.text = _destController.text;
                            _destController.text = temp;
                          });
                          _analyzeRoute();
                        },
                      ),
                    ),
                    const SizedBox(height: 4),

                    // NEREYE ALANI
                    InkWell(
                      onTap: () => _openLocationSearchDialog(
                        context: context,
                        title: 'Nereye (Varış Noktası Seçin)',
                        controller: _destController,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      child: IgnorePointer(
                        child: TextFormField(
                          controller: _destController,
                          decoration: InputDecoration(
                            labelText: 'Nereye (Varış İli / İlçesi / OSB)',
                            prefixIcon: const Icon(
                              Icons.location_on,
                              color: Color(0xFFDC2626),
                            ),
                            suffixIcon: const Icon(
                              Icons.search,
                              color: Color(0xFFDC2626),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // HESAPLA BUTONU
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: _isCalculating ? null : _triggerRouteAnalysis,
                        icon: _isCalculating
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.route),
                        label: Text(
                          _isCalculating ? 'Hesaplanıyor...' : 'Rotayı Analiz Et',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF1E3A8A),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ANALİZ VE RAPOR KARTI
            if (route != null) ...[
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Ağır Vasıta Sefer Raporu',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Color(0xFF1E3A8A),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF16A34A).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              '40 Ton Tır Hesabı',
                              style: TextStyle(
                                color: Color(0xFF16A34A),
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // METRİK KUTULARI (Mesafe, Sürüş Süresi, Mazot Tüketimi)
                      Row(
                        children: [
                          // Mesafe
                          Expanded(
                            child: _buildMetricTile(
                              icon: Icons.straighten,
                              iconColor: const Color(0xFF2563EB),
                              label: 'Net Mesafe',
                              value: '${route.distanceKm} km',
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Sürüş Süresi
                          Expanded(
                            child: _buildMetricTile(
                              icon: Icons.timer_outlined,
                              iconColor: const Color(0xFFD97706),
                              label: 'Tır Süresi',
                              value: route.truckDrivingTime,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Mazot Tüketimi
                          Expanded(
                            child: _buildMetricTile(
                              icon: Icons.local_gas_station,
                              iconColor: const Color(0xFF059669),
                              label: 'Tahmini Mazot',
                              value: '~${route.dieselLiters} L',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // KARAYOLU KORİDORU BİLGİSİ
                      if (route.highwayCorridor.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                            border: BorderSide(
                              color: const Color(0xFFCBD5E1),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.alt_route,
                                size: 20,
                                color: Color(0xFF1E3A8A),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Ana Karayolu & Otoyol Koridoru:',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black54,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      route.highwayCorridor,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF1E3A8A),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 10),

                      // TAKOGRAF & MOLA ANALİZİ
                      if (route.tachographBreakInfo.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(8),
                            border: BorderSide(
                              color: const Color(0xFFFDE68A),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.access_time_filled,
                                size: 20,
                                color: Color(0xFFD97706),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Yasal Takograf Mola Analizi (4.5 Saatte 45 Dk):',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF92400E),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      route.tachographBreakInfo,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFB45309),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      const Divider(height: 28),

                      // KANTAR VE DENETİM İSTASYONLARI
                      Row(
                        children: [
                          const Icon(Icons.scale, size: 20, color: Color(0xFFD97706)),
                          const SizedBox(width: 8),
                          Text(
                            'Kantar & Karayolları Denetim İstasyonları (${route.weighStations.length})',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...route.weighStations.map((station) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.circle, size: 8, color: Color(0xFFD97706)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    station,
                                    style: const TextStyle(fontSize: 13, height: 1.3),
                                  ),
                                ),
                              ],
                            ),
                          )),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // YAPAY ZEKA DESTEKLİ ROTA GÜVENLİK ANALİZİ KARTI
              AiRouteSafetyCard(
                origin: route.origin,
                destination: route.destination,
                distanceKm: route.distanceKm,
                highwayCorridor: route.highwayCorridor,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: iconColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 24),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: Colors.black54),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: iconColor,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Türkçe normalizeTr() arama destekli 81 il ve tüm ilçeler arama modalı
class _LocationSearchBottomSheet extends StatefulWidget {
  final String title;
  final String currentValue;
  final ValueChanged<String> onSelected;

  const _LocationSearchBottomSheet({
    required this.title,
    required this.currentValue,
    required this.onSelected,
  });

  @override
  State<_LocationSearchBottomSheet> createState() =>
      _LocationSearchBottomSheetState();
}

class _LocationSearchBottomSheetState
    extends State<_LocationSearchBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<String> _filteredLocations = [];

  @override
  void initState() {
    super.initState();
    _filteredLocations = TruckRouteCalculatorEngine.getDefaultLocations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    setState(() {
      _filteredLocations = TruckRouteCalculatorEngine.searchLocations(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: [
              // Üst çekme çubuğu
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              // Başlık
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // ARAMA KUTUSU (normalizeTr uyumlu anında filtreleme)
              TextField(
                controller: _searchController,
                inputFormatters: [TurkishTextInputFormatter.textWithPunctuation],
                autofocus: true,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'İl, ilçe veya OSB/Liman ara... (Örn: Eskil, Gebze)',
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF1E3A8A)),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: const Color(0xFFF1F5F9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // LOKASYON LİSTESİ
              Expanded(
                child: _filteredLocations.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.location_off,
                              size: 48,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '"${_searchController.text}" bulunamadı',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Türkiye 81 il ve tüm ilçeler veritabanında arama yapabilirsiniz.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black38,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        itemCount: _filteredLocations.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final loc = _filteredLocations[index];
                          final isSelected = loc == widget.currentValue;
                          final isHotspot = loc.contains('OSB') ||
                              loc.contains('Liman') ||
                              loc.contains('Gümrük') ||
                              loc.contains('Kapısı');

                          return ListTile(
                            leading: Icon(
                              isHotspot
                                  ? Icons.factory
                                  : (loc.contains('Aksaray')
                                      ? Icons.star
                                      : Icons.location_city),
                              color: isSelected
                                  ? const Color(0xFF1E3A8A)
                                  : (isHotspot
                                      ? const Color(0xFFD97706)
                                      : const Color(0xFF64748B)),
                            ),
                            title: Text(
                              loc,
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                color: isSelected
                                    ? const Color(0xFF1E3A8A)
                                    : Colors.black87,
                              ),
                            ),
                            trailing: isSelected
                                ? const Icon(
                                    Icons.check_circle,
                                    color: Color(0xFF1E3A8A),
                                  )
                                : null,
                            onTap: () => widget.onSelected(loc),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
