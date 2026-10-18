import 'package:flutter/material.dart';

/// Rota üzerindeki kritik rampa ve dağ geçitlerinin detayları
class CriticalPassDetail {
  final String name;
  final String elevation;
  final String grade;
  final String escapeRamp;
  final String riskType;
  final String recommendation;
  final String severity; // 'Kritik', 'Yüksek', 'Orta'

  const CriticalPassDetail({
    required this.name,
    required this.elevation,
    required this.grade,
    required this.escapeRamp,
    required this.riskType,
    required this.recommendation,
    this.severity = 'Orta',
  });
}

/// Rota üzerindeki kritik viyadükler ve köprüler
class ViaductDetail {
  final String name;
  final String lengthOrHeight;
  final String windRisk;
  final String dorseRisk;
  final String recommendation;

  const ViaductDetail({
    required this.name,
    required this.lengthOrHeight,
    required this.windRisk,
    required this.dorseRisk,
    required this.recommendation,
  });
}

/// Rota üzerindeki hava ve yol zemin riskleri
class RoadWeatherRisk {
  final String category; // 'Buzlanma', 'Sis', 'Rüzgar', 'Aşırı Isınma', 'Kritik Eğim'
  final String title;
  final String description;
  final String severity; // 'Kritik', 'Uyarı', 'Bilgi'

  const RoadWeatherRisk({
    required this.category,
    required this.title,
    required this.description,
    this.severity = 'Uyarı',
  });
}

/// Yapay Zeka Destekli Rota Güvenlik Analizi Raporu
class AiRouteSafetyReport {
  final String origin;
  final String destination;
  final int overallSafetyScore; // 0 - 100
  final String riskLevel; // 'Düşük Risk', 'Orta Risk', 'Yüksek Risk / Dikkat'
  final Color riskColor;
  final String summaryText;
  final List<CriticalPassDetail> passes;
  final List<ViaductDetail> viaducts;
  final List<RoadWeatherRisk> weatherAndRoadRisks;
  final List<String> captainDirectives;
  final DateTime analyzedAt;

  const AiRouteSafetyReport({
    required this.origin,
    required this.destination,
    required this.overallSafetyScore,
    required this.riskLevel,
    required this.riskColor,
    required this.summaryText,
    required this.passes,
    required this.viaducts,
    required this.weatherAndRoadRisks,
    required this.captainDirectives,
    required this.analyzedAt,
  });
}
