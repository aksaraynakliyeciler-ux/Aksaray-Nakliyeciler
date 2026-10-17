class RouteModel {
  final String origin;
  final String destination;
  final int distanceKm;
  final String truckDrivingTime;
  final int dieselLiters;
  final List<String> weighStations; // Kantar ve denetim istasyonları
  final List<String> mountainPasses; // Rampa & Zorlu Geçit Uyarıları
  final String tachographBreakInfo; // Zorunlu takograf mola detayları
  final String highwayCorridor; // Kullanılan ana karayolu/otoyol koridoru
  final String dieselCostEstimate; // Tahmini mazot maliyeti TL

  RouteModel({
    required this.origin,
    required this.destination,
    required this.distanceKm,
    required this.truckDrivingTime,
    required this.dieselLiters,
    required this.weighStations,
    required this.mountainPasses,
    this.tachographBreakInfo = '',
    this.highwayCorridor = '',
    this.dieselCostEstimate = '',
  });

  /// 40 tonluk yüklü tır / kamyon tüketim katsayısı:
  /// Ortalama 33 Litre / 100 km (0.33 L/km)
  static int calculateTruckDiesel(int distanceKm) {
    return (distanceKm * 0.33).round();
  }

  Map<String, dynamic> toMap() {
    return {
      'origin': origin,
      'destination': destination,
      'distanceKm': distanceKm,
      'truckDrivingTime': truckDrivingTime,
      'dieselLiters': dieselLiters,
      'weighStations': weighStations,
      'mountainPasses': mountainPasses,
      'tachographBreakInfo': tachographBreakInfo,
      'highwayCorridor': highwayCorridor,
      'dieselCostEstimate': dieselCostEstimate,
    };
  }

  factory RouteModel.fromMap(Map<String, dynamic> map) {
    return RouteModel(
      origin: map['origin'] as String? ?? '',
      destination: map['destination'] as String? ?? '',
      distanceKm: map['distanceKm'] as int? ?? 0,
      truckDrivingTime: map['truckDrivingTime'] as String? ?? '',
      dieselLiters: map['dieselLiters'] as int? ?? 0,
      weighStations: List<String>.from(map['weighStations'] ?? []),
      mountainPasses: List<String>.from(map['mountainPasses'] ?? []),
      tachographBreakInfo: map['tachographBreakInfo'] as String? ?? '',
      highwayCorridor: map['highwayCorridor'] as String? ?? '',
      dieselCostEstimate: map['dieselCostEstimate'] as String? ?? '',
    );
  }
}
