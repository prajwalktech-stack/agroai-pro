class CropData {
  final String name;
  final String emoji;
  final String category;
  final String season;
  final String duration;
  final String waterRequirement;
  final String difficulty;
  final String expectedYield;
  final String soilType;
  final String temperature;
  final String spacing;
  final NPKRequirement npk;
  final List<String> growthStages;
  final List<String> commonDiseases;
  final List<String> tips;

  const CropData({
    required this.name,
    required this.emoji,
    required this.category,
    required this.season,
    required this.duration,
    required this.waterRequirement,
    required this.difficulty,
    required this.expectedYield,
    required this.soilType,
    required this.temperature,
    required this.spacing,
    required this.npk,
    required this.growthStages,
    required this.commonDiseases,
    required this.tips,
  });
}

class NPKRequirement {
  final String nitrogen; // N
  final String phosphorus; // P
  final String potassium; // K
  final String timing;
  final String organic;

  const NPKRequirement({
    required this.nitrogen,
    required this.phosphorus,
    required this.potassium,
    required this.timing,
    required this.organic,
  });
}
