class MarineProtectedArea {
  MarineProtectedArea.fromJson(
    Map<String, dynamic> data, {
    String language = "id",
  }) : id = data['id'] as String,
       healthScore = data['healthScore'] as int,
       healthTrend = data['healthTrend'] as String,
       lastSurvey = DateTime.parse(data['lastSurvey'] as String),
       pressureLevel = data['pressureLevel'] as String,
       name = data['name'] as String,
       region = data['region'] as String,
       lat = (data['lat'] as num).toDouble(),
       lng = (data['lng'] as num).toDouble(),
       areaKm2 = (data['areaKm2'] as num).toDouble(),
       zoneType = data['zoneType'] as String,
       ecosystems = List<String>.from(data['ecosystems'] as List),
       description =
           data[language == 'en' ? 'descriptionEn' : 'description'] as String,
       allowed = List<String>.from(
         data[language == 'en' ? 'allowedEn' : 'allowed'] as List,
       ),
       prohibited = List<String>.from(
         data[language == 'en' ? 'prohibitedEn' : 'prohibited'] as List,
       ),
       threats = List<String>.from(
         data[language == 'en' ? 'threatsEn' : 'threats'] as List,
       ),
       patrolStatus =
           data[language == 'en' ? 'patrolStatusEn' : 'patrolStatus'] as String,
       projectIds = List<String>.from(data['projectIds'] as List);

  final int healthScore;
  final String healthTrend;
  final DateTime lastSurvey;
  final String pressureLevel;
  final String id;
  final String name;
  final String region;
  final double lat;
  final double lng;
  final double areaKm2;
  final String zoneType;
  final List<String> ecosystems;
  final String description;
  final List<String> allowed;
  final List<String> prohibited;
  final List<String> threats;
  final String patrolStatus;
  final List<String> projectIds;
}

class MpaResults {
  MpaResults(
    List<MarineProtectedArea> areas, {
    String query = '',
    String zone = '',
    String ecosystem = '',
  }) {
    final term = query.trim().toLowerCase();
    items = areas
        .where(
          (area) =>
              (zone.isEmpty || area.zoneType == zone) &&
              (ecosystem.isEmpty || area.ecosystems.contains(ecosystem)) &&
              (area.name.toLowerCase().contains(term) ||
                  area.region.toLowerCase().contains(term)),
        )
        .toList();
  }

  late final List<MarineProtectedArea> items;
  double? get average => items.isEmpty
      ? null
      : items.fold<int>(0, (sum, a) => sum + a.healthScore) / items.length;
  double get totalKm2 =>
      items.fold<double>(0, (sum, area) => sum + area.areaKm2);
}

String healthBand(int score) => score < 50
    ? 'risk'
    : score < 70
    ? 'watch'
    : 'healthy';
