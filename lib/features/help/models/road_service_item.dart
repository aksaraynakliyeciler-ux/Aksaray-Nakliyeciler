import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Türkiye Geneli Ağır Vasıta Yol Yardımı ve Servis Modeli
class RoadServiceItem {
  final String id;
  final String name;
  final String category; // Çekici & Vinç, Nöbetçi Lastikçi, Fren & Körük, Motor & Tamirhane, Elektrik & Takograf
  final String region; // İç Anadolu, Marmara, Ege, Akdeniz, Karadeniz, Güneydoğu, Doğu Anadolu
  final String city; // İl
  final String district; // İlçe veya Mevkii (Örn: Pozantı Rampası, Bolu Dağı, Kazan Lojistik Üssü)
  final String address;
  final String phone;
  final double latitude;
  final double longitude;
  final String badge;
  final bool is24Hours;
  final IconData icon;
  double? distanceKm;

  RoadServiceItem({
    required this.id,
    required this.name,
    required this.category,
    required this.region,
    required this.city,
    required this.district,
    required this.address,
    required this.phone,
    required this.latitude,
    required this.longitude,
    required this.badge,
    this.is24Hours = true,
    this.icon = Icons.build_circle,
    this.distanceKm,
  });

  factory RoadServiceItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return RoadServiceItem(
      id: doc.id,
      name: data['name'] ?? data['title'] ?? 'Yetkili Ağır Vasıta Servisi',
      category: data['category'] ?? 'Genel Yol Yardımı',
      region: data['region'] ?? 'İç Anadolu',
      city: data['city'] ?? 'Aksaray',
      district: data['district'] ?? 'Merkez',
      address: data['address'] ?? data['location'] ?? 'Sanayi Sitesi',
      phone: data['phone'] ?? '05300000000',
      latitude: (data['latitude'] as num?)?.toDouble() ?? 38.3687,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 34.0370,
      badge: data['badge'] ?? 'Onaylı Usta',
      is24Hours: data['is24Hours'] ?? true,
      icon: getCategoryIcon(data['category'] ?? ''),
    );
  }

  static IconData getCategoryIcon(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('çekici') || lower.contains('vinç') || lower.contains('kurtarıcı')) {
      return Icons.rv_hookup;
    } else if (lower.contains('lastik') || lower.contains('jant')) {
      return Icons.tire_repair;
    } else if (lower.contains('fren') || lower.contains('körük') || lower.contains('hava')) {
      return Icons.build_circle;
    } else if (lower.contains('elektrik') || lower.contains('takograf')) {
      return Icons.electrical_services;
    } else {
      return Icons.car_repair;
    }
  }
}
