class DatasetModel {
  final String id;
  final String name;
  final String description;
  final List<String> wordLabels;
  final int sampleCount;
  final String status;
  final double qualityScore;
  final String formatInfo;
  final DateTime lastUpdated;

  const DatasetModel({
    required this.id,
    required this.name,
    required this.description,
    required this.wordLabels,
    required this.sampleCount,
    required this.status,
    required this.qualityScore,
    required this.formatInfo,
    required this.lastUpdated,
  });

  DatasetModel copyWith({
    String? id,
    String? name,
    String? description,
    List<String>? wordLabels,
    int? sampleCount,
    String? status,
    double? qualityScore,
    String? formatInfo,
    DateTime? lastUpdated,
  }) {
    return DatasetModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      wordLabels: wordLabels ?? this.wordLabels,
      sampleCount: sampleCount ?? this.sampleCount,
      status: status ?? this.status,
      qualityScore: qualityScore ?? this.qualityScore,
      formatInfo: formatInfo ?? this.formatInfo,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}
