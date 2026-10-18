import 'dart:async';
import 'package:flutter/material.dart';
import '../../domain/route_safety_models.dart';
import '../../services/ai_route_safety_analyzer.dart';

/// Yapay Zeka Destekli Rota Güvenlik Analizi Kartı
/// Kullanıcının seçtiği kalkış ve varış noktalarına göre o rota üzerindeki
/// kritik geçişleri (dağ geçitleri, viyadükler) ve hava/yol risklerini
/// dinamik olarak analiz edip listeler.
class AiRouteSafetyCard extends StatefulWidget {
  final String origin;
  final String destination;
  final int distanceKm;
  final String highwayCorridor;

  const AiRouteSafetyCard({
    super.key,
    required this.origin,
    required this.destination,
    required this.distanceKm,
    this.highwayCorridor = '',
  });

  @override
  State<AiRouteSafetyCard> createState() => _AiRouteSafetyCardState();
}

class _AiRouteSafetyCardState extends State<AiRouteSafetyCard>
    with SingleTickerProviderStateMixin {
  late AiRouteSafetyReport _report;
  bool _isReanalyzing = false;
  int _selectedTab = 0; // 0: Geçitler, 1: Viyadükler, 2: Hava/Yol, 3: Kaptan Brifingi

  @override
  void initState() {
    super.initState();
    _computeReport();
  }

  @override
  void didUpdateWidget(covariant AiRouteSafetyCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.origin != widget.origin ||
        oldWidget.destination != widget.destination ||
        oldWidget.distanceKm != widget.distanceKm) {
      _computeReport();
    }
  }

  void _computeReport() {
    _report = AiRouteSafetyAnalyzer.analyzeRoute(
      origin: widget.origin,
      destination: widget.destination,
      distanceKm: widget.distanceKm,
      highwayCorridor: widget.highwayCorridor,
    );
  }

  Future<void> _refreshAnalysis() async {
    setState(() {
      _isReanalyzing = true;
    });

    // Simüle edilen dinamik yapay zeka sensör ve karayolları telemetri taraması
    await Future.delayed(const Duration(milliseconds: 650));

    if (mounted) {
      setState(() {
        _computeReport();
        _isReanalyzing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: const [
              Icon(Icons.auto_awesome, color: Colors.amber, size: 18),
              SizedBox(width: 8),
              Text('Yapay Zeka rota güvenlik analizi güncellendi.'),
            ],
          ),
          duration: const Duration(seconds: 2),
          backgroundColor: const Color(0xFF1E293B),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF6366F1).withOpacity(0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ÜST BAŞLIK VE AI ETİKETİ
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF1E1B4B), // Gece laciverti
                  const Color(0xFF312E81), // Koyu indigo
                  const Color(0xFF1E293B),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.auto_awesome,
                        color: Color(0xFFFBBF24), // Gold AI star
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Yapay Zeka Destekli Rota Güvenlik Analizi',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                              // Yeniden Tara Butonu
                              InkWell(
                                onTap: _isReanalyzing ? null : _refreshAnalysis,
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.18),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (_isReanalyzing)
                                        const SizedBox(
                                          width: 12,
                                          height: 12,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                    Colors.white),
                                          ),
                                        )
                                      else
                                        const Icon(
                                          Icons.refresh,
                                          color: Colors.white,
                                          size: 14,
                                        ),
                                      const SizedBox(width: 4),
                                      Text(
                                        _isReanalyzing ? 'Taranıyor...' : 'Yenile',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Kalkış: ${widget.origin} → Varış: ${widget.destination}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withOpacity(0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // GÜVENLİK SKORU VE RİSK GÖSTERGESİ
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.28),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.12),
                    ),
                  ),
                  child: Row(
                    children: [
                      // Skor Dairesi
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _report.riskColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _report.riskColor,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          '%${_report.overallSafetyScore}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: _report.riskColor == const Color(0xFF16A34A)
                                ? const Color(0xFF4ADE80)
                                : (_report.riskColor == const Color(0xFFDC2626)
                                    ? const Color(0xFFF87171)
                                    : const Color(0xFFFBBF24)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _report.riskLevel,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: _report.riskColor == const Color(0xFF16A34A)
                                    ? const Color(0xFF4ADE80)
                                    : (_report.riskColor == const Color(0xFFDC2626)
                                        ? const Color(0xFFF87171)
                                        : const Color(0xFFFBBF24)),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _report.summaryText,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.white.withOpacity(0.85),
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // SEKME ÇUBUĞU (GEÇİTLER, VİYADÜKLER, HAVA & YOL, KAPTAN BRİFİNGİ)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                _buildTabChip(
                  index: 0,
                  label: 'Dağ Geçitleri (${_report.passes.length})',
                  icon: Icons.terrain_rounded,
                ),
                const SizedBox(width: 8),
                _buildTabChip(
                  index: 1,
                  label: 'Viyadükler (${_report.viaducts.length})',
                  icon: Icons.view_column_rounded,
                ),
                const SizedBox(width: 8),
                _buildTabChip(
                  index: 2,
                  label: 'Hava & Yol (${_report.weatherAndRoadRisks.length})',
                  icon: Icons.thunderstorm_outlined,
                ),
                const SizedBox(width: 8),
                _buildTabChip(
                  index: 3,
                  label: 'Kaptan Brifingi (${_report.captainDirectives.length})',
                  icon: Icons.shield_outlined,
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // SEÇİLEN SEKME İÇERİĞİ
          Padding(
            padding: const EdgeInsets.all(14),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _buildSelectedTabContent(),
            ),
          ),

          // ALT BİLGİ DİPNOTU
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(14)),
              border: Border(
                top: BorderSide(
                  color: Colors.grey.withOpacity(0.2),
                ),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_user,
                  size: 15,
                  color: Color(0xFF6366F1),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'KGM Ağır Vasıta Standartları & Topografik Verilerle Canlı Analiz Edilmektedir.',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabChip({
    required int index,
    required String label,
    required IconData icon,
  }) {
    final isSelected = _selectedTab == index;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedTab = index;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF312E81)
              : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF4338CA)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected ? Colors.white : const Color(0xFF475569),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? Colors.white : const Color(0xFF334155),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedTabContent() {
    switch (_selectedTab) {
      case 0:
        return _buildPassesContent();
      case 1:
        return _buildViaductsContent();
      case 2:
        return _buildWeatherContent();
      case 3:
      default:
        return _buildDirectivesContent();
    }
  }

  // 1. DAĞ GEÇİTLERİ İÇERİĞİ
  Widget _buildPassesContent() {
    if (_report.passes.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            'Bu hat üzerinde kritik dağ geçidi veya riskli rampa bulunmamaktadır.',
            style: TextStyle(fontSize: 12.5, color: Colors.grey),
          ),
        ),
      );
    }

    return Column(
      key: const ValueKey('passes_content'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _report.passes.map((pass) {
        final isCritical = pass.severity == 'Kritik';
        final cardColor = isCritical
            ? const Color(0xFFFEF2F2)
            : const Color(0xFFFFFBEB);
        final borderColor = isCritical
            ? const Color(0xFFFCA5A5)
            : const Color(0xFFFDE68A);
        final titleColor = isCritical
            ? const Color(0xFF991B1B)
            : const Color(0xFF92400E);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Başlık & İrtifa
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isCritical ? Icons.report_problem : Icons.warning_rounded,
                    size: 18,
                    color: isCritical
                        ? const Color(0xFFDC2626)
                        : const Color(0xFFD97706),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      pass.name,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: titleColor,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: isCritical
                          ? const Color(0xFFDC2626)
                          : const Color(0xFFD97706),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      pass.elevation,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Eğim & Kaçış Rampası Rozetleri
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _buildMiniBadge(
                    icon: Icons.trending_down,
                    text: pass.grade,
                    bgColor: Colors.white,
                    textColor: titleColor,
                  ),
                  _buildMiniBadge(
                    icon: Icons.alt_route,
                    text: pass.escapeRamp,
                    bgColor: Colors.white,
                    textColor: const Color(0xFF047857),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Risk Tanımı
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Risk:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      pass.riskType,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF475569),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Yapay Zeka Tavsiyesi
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.tips_and_updates,
                      size: 14,
                      color: Color(0xFF4F46E5),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        pass.recommendation,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF1E293B),
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // 2. VİYADÜKLER & RÜZGAR KORİDORLARI İÇERİĞİ
  Widget _buildViaductsContent() {
    if (_report.viaducts.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            'Bu güzergahta yan rüzgar riski taşıyan yüksek viyadük kaydı bulunmamaktadır.',
            style: TextStyle(fontSize: 12.5, color: Colors.grey),
          ),
        ),
      );
    }

    return Column(
      key: const ValueKey('viaducts_content'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _report.viaducts.map((viaduct) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFBBF7D0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.air,
                    size: 18,
                    color: Color(0xFF059669),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      viaduct.name,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF065F46),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                viaduct.lengthOrHeight,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF047857),
                ),
              ),
              const SizedBox(height: 8),

              // Yan Rüzgar ve Dorse Savrulma Riski
              _buildMetricDetailRow(
                label: 'Yan Rüzgar:',
                value: viaduct.windRisk,
                iconColor: const Color(0xFF0D9488),
              ),
              const SizedBox(height: 4),
              _buildMetricDetailRow(
                label: 'Dorse Riski:',
                value: viaduct.dorseRisk,
                iconColor: const Color(0xFFDC2626),
              ),
              const SizedBox(height: 8),

              // Öneri
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.security,
                      size: 14,
                      color: Color(0xFF059669),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        viaduct.recommendation,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF1E293B),
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // 3. HAVA & YOL RİSKLERİ İÇERİĞİ
  Widget _buildWeatherContent() {
    return Column(
      key: const ValueKey('weather_content'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _report.weatherAndRoadRisks.map((risk) {
        final isCritical = risk.severity == 'Kritik';
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isCritical
                ? const Color(0xFFFEF2F2)
                : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isCritical
                  ? const Color(0xFFFECACA)
                  : const Color(0xFFE2E8F0),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                risk.category == 'Buzlanma'
                    ? Icons.ac_unit
                    : (risk.category == 'Sis'
                        ? Icons.cloud
                        : (risk.category == 'Aşırı Isınma'
                            ? Icons.local_fire_department
                            : Icons.air)),
                size: 20,
                color: isCritical
                    ? const Color(0xFFDC2626)
                    : const Color(0xFF475569),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            risk.title,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: isCritical
                                  ? const Color(0xFF991B1B)
                                  : const Color(0xFF1E293B),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isCritical
                                ? const Color(0xFFDC2626)
                                : const Color(0xFF64748B),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            risk.severity,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      risk.description,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF475569),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // 4. KAPTAN BRİFİNGİ (YAPAY ZEKA DİREKTİFLERİ)
  Widget _buildDirectivesContent() {
    return Column(
      key: const ValueKey('directives_content'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFC7D2FE)),
          ),
          child: Row(
            children: const [
              Icon(Icons.psychology, size: 20, color: Color(0xFF4338CA)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Yapay Zeka Kaptan Direktifleri: Araç tonajı, eğim profili ve hava koridoru baz alınarak hazırlanmıştır.',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF3730A3),
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ..._report.captainDirectives.asMap().entries.map((entry) {
          final index = entry.key + 1;
          final directive = entry.value;

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFF312E81),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$index',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    directive,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF1E293B),
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildMiniBadge({
    required IconData icon,
    required String text,
    required Color bgColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: textColor.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: textColor),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricDetailRow({
    required String label,
    required String value,
    required Color iconColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Color(0xFF334155),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: iconColor,
            ),
          ),
        ),
      ],
    );
  }
}
