class PredictionItem {
  final String label;
  final double confidence;

  const PredictionItem({required this.label, required this.confidence});
}

class RockInfo {
  final String key;
  final String vnName;
  final String hardness;
  final String composition;
  final String formation;
  final String distribution;

  const RockInfo({
    required this.key,
    required this.vnName,
    required this.hardness,
    required this.composition,
    required this.formation,
    required this.distribution,
  });

  factory RockInfo.fromJson(String key, Map<String, dynamic> json) {
    return RockInfo(
      key: key,
      vnName: json['vn_name'] ?? key,
      hardness: json['hardness'] ?? 'Chưa cập nhật',
      composition: json['composition'] ?? 'Chưa cập nhật',
      formation: json['formation'] ?? 'Chưa cập nhật',
      distribution: json['distribution'] ?? 'Chưa cập nhật',
    );
  }
}

class RockSample {
  final String? id;
  final DateTime createdAt;
  final String predictedLabel;
  final double confidence;
  final String finalLabel;
  final bool isUncertain;
  final double lat;
  final double lng;
  final double altitude;
  final String? imageUrl;
  final String? notes;

  const RockSample({
    this.id,
    required this.createdAt,
    required this.predictedLabel,
    required this.confidence,
    required this.finalLabel,
    required this.isUncertain,
    required this.lat,
    required this.lng,
    this.altitude = 0.0,
    this.imageUrl,
    this.notes,
  });

  Map<String, dynamic> toInsertMap() {
    return {
      'predicted_label': predictedLabel,
      'confidence': confidence,
      'final_label': finalLabel,
      'is_uncertain': isUncertain,
      'lat': lat,
      'lng': lng,
      'altitude': altitude,
      'image_url': imageUrl,
      'notes': notes,
    };
  }

  factory RockSample.fromMap(Map<String, dynamic> map) {
    return RockSample(
      id: map['id']?.toString(),
      createdAt: DateTime.tryParse(map['created_at'] ?? '') ?? DateTime.now(),
      predictedLabel: map['predicted_label'] ?? 'Unknown',
      confidence: (map['confidence'] as num?)?.toDouble() ?? 0.0,
      finalLabel: map['final_label'] ?? 'Unknown',
      isUncertain: map['is_uncertain'] as bool? ?? false,
      lat: (map['lat'] as num?)?.toDouble() ?? 21.0285,
      lng: (map['lng'] as num?)?.toDouble() ?? 105.8412,
      altitude: (map['altitude'] as num?)?.toDouble() ?? 0.0,
      imageUrl: map['image_url'] as String?,
      notes: map['notes'] as String?,
    );
  }
}
