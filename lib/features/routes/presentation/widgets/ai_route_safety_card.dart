import 'package:flutter/material.dart';
import '../../domain/route_safety_models.dart';
import '../../services/ai_route_safety_analyzer.dart';

/// Sadeleştirilmiş Yapay Zeka Destekli Rota Güvenlik Analizi Kartı.
/// Sekmeler ve karmaşık yüzde göstergeleri kaldırılmış;
/// sürücünün doğrudan okuyabileceği 2-3 maddelik net ve akıcı uyarı listesi sunar.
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

class _AiRouteSafetyCardState extends State<AiRouteSafetyCard> {
  late AiRouteSafetyReport _report;
  bool _isReanalyzing = false;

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

    await Future.delayed(const Duration(milliseconds: 400));

    if (mounted) {
      setState(() {
        _computeReport();
        _isReanalyzing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.auto_awesome, color: Colors.amber, size: 18),
              SizedBox(width: 8),
              Text('Rota güvenlik analizi güncellendi.'),
            ],
          ),
          duration: Duration(seconds: 2),
          backgroundColor: Color(0xFF1E293B),
        ),
      );
    }
  }

  /// Sürücünün anında görebileceği 2-3 maddelik net uyarı ve tavsiye listesi
  List<_SafetyListItem> _getTopCriticalItems() {
    final items = <_SafetyListItem>[];

    // 1. Kritik Geçit / İniş Rampası
    if (_report.passes.isNotEmpty) {
      final pass = _report.passes.first;
      items.add(
        _SafetyListItem(
          icon: Icons.terrain_rounded,
          iconColor: const Color(0xFFDC2626),
          iconBgColor: const Color(0xFFFEE2E2),
          title: pass.name,
          subtitle: '${pass.elevation} • ${pass.grade}',
          description: '${pass.riskType}: ${pass.recommendation}',
          badgeText: pass.severity.isNotEmpty ? pass.severity : 'Dikkat',
          badgeColor: const Color(0xFFDC2626),
        ),
      );
    }

    // 2. Viyadük & Yan Rüzgar veya Hava/Zemin Riski
    if (_report.viaducts.isNotEmpty) {
      final v = _report.viaducts.first;
      items.add(
        _SafetyListItem(
          icon: Icons.air_rounded,
          iconColor: const Color(0xFF2563EB),
          iconBgColor: const Color(0xFFDBEAFE),
          title: v.name,
          subtitle: v.specs,
          description: '${v.windRisk}. ${v.recommendation}',
          badgeText: 'Yan Rüzgar',
          badgeColor: const Color(0xFF2563EB),
        ),
      );
    } else if (_report.weatherAndRoadRisks.isNotEmpty) {
      final w = _report.weatherAndRoadRisks.first;
      items.add(
        _SafetyListItem(
          icon: Icons.thunderstorm_outlined,
          iconColor: const Color(0xFFD97706),
          iconBgColor: const Color(0xFFFEF3C7),
          title: w.title,
          subtitle: w.category,
          description: w.description,
          badgeText: w.severity,
          badgeColor: const Color(0xFFD97706),
        ),
      );
    }

    // 3. Sürücü & Balata / Takograf Tavsiyesi
    if (_report.captainDirectives.isNotEmpty) {
      items.add(
        _SafetyListItem(
          icon: Icons.shield_outlined,
          iconColor: const Color(0xFF16A34A),
          iconBgColor: const Color(0xFFDCFCE7),
          title: 'Sürücü Brifingi & Fren Güvenliği',
          subtitle: 'KGM Ağır Vasıta Tavsiyesi',
          description: _report.captainDirectives.first,
          badgeText: 'Tavsiye',
          badgeColor: const Color(0xFF16A34A),
        ),
      );
    }

    return items.take(3).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topItems = _getTopCriticalItems();

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. SADELEŞTİRİLMİŞ ÜST BAŞLIK BÖLÜMÜ
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E3A8A).withOpacity(0.09),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: Color(0xFF2563EB),
                    size: 19,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Yapay Zeka Rota Güvenlik Analizi',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E3A8A),
                          letterSpacing: 0.1,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '${widget.origin} → ${widget.destination}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isDark ? Colors.white70 : const Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // Risk Rozeti (Yüzdesiz, doğrudan net durum)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: _report.riskColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _report.riskColor.withOpacity(0.4),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    _report.riskLevel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: _report.riskColor,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: _isReanalyzing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh, size: 19),
                  tooltip: 'Yenile',
                  color: Colors.grey.shade600,
                  onPressed: _isReanalyzing ? null : _refreshAnalysis,
                ),
              ],
            ),
          ),

          // 2. KISA ROTA ÖZETİ
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              _report.summaryText,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.35,
                color: isDark ? Colors.white70 : const Color(0xFF475569),
              ),
            ),
          ),

          const SizedBox(height: 12),
          const Divider(height: 1),

          // 3. TEK AKIŞLI LİSTE (SEKMELER KALDIRILDI, DOĞRUDAN 2-3 MADDE)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              children: topItems.map((item) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF0F172A)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark
                            ? Colors.white10
                            : const Color(0xFFE2E8F0),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // İkon Kutusu
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: item.iconBgColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            item.icon,
                            size: 18,
                            color: item.iconColor,
                          ),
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
                                      item.title,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: isDark
                                            ? Colors.white
                                            : const Color(0xFF1E293B),
                                      ),
                                    ),
                                  ),
                                  if (item.badgeText.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: item.badgeColor.withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        item.badgeText,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: item.badgeColor,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              if (item.subtitle.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  item.subtitle,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: isDark
                                        ? Colors.white54
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 5),
                              Text(
                                item.description,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                  color: isDark
                                      ? Colors.white90
                                      : const Color(0xFF334155),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // 4. MİNİMAL ALT BİLGİ
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF0F172A)
                  : const Color(0xFFF1F5F9).withOpacity(0.6),
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(13)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified,
                  size: 14,
                  color: Color(0xFF2563EB),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'KGM Ağır Vasıta & Canlı Topoğrafya Kılavuzu',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white54 : const Color(0xFF64748B),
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
}

class _SafetyListItem {
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String title;
  final String subtitle;
  final String description;
  final String badgeText;
  final Color badgeColor;

  const _SafetyListItem({
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.title,
    required this.subtitle,
    required this.description,
    this.badgeText = '',
    this.badgeColor = const Color(0xFF2563EB),
  });
}
