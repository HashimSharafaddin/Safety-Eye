class Detection {
  final String id;
  final DateTime date;
  final bool hasFireDetected;
  final String imagePath;
  final String labelsCsv;

  Detection({
    required this.id,
    required this.date,
    required this.hasFireDetected,
    required this.imagePath,
    this.labelsCsv = '',
  });

  bool get hasFireOrSmoke =>
      hasFireDetected ||
      labelsCsv.split(',').any((s) {
        final t = s.trim().toLowerCase();
        return t == 'fire' || t == 'smoke';
      });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'hasFireDetected': hasFireDetected,
      'imagePath': imagePath,
      'labelsCsv': labelsCsv,
    };
  }

  factory Detection.fromJson(Map<String, dynamic> json) {
    return Detection(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      hasFireDetected: json['hasFireDetected'] as bool,
      imagePath: json['imagePath'] as String,
      labelsCsv: json['labelsCsv'] as String? ?? '',
    );
  }
}
