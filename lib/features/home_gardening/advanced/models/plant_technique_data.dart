/// Plant data for advanced gardening techniques
class PlantTechniqueData {
  final String name;
  final String emoji;
  final double minPH;
  final double maxPH;
  final bool hydroponicCompatible;
  final String hydroponicSystem; // DWC, NFT, Ebb & Flow
  final bool verticalCompatible;
  final String verticalMethod; // Trellis, Tower, Pocket, A-Frame
  final String difficulty; // Easy, Medium, Hard
  final int daysToHarvest;
  final String lightRequirement; // Full Sun, Partial Shade, Shade
  final String wateringNeeds; // Low, Medium, High
  final List<String> commonIssues;
  final String aiPromptContext;

  const PlantTechniqueData({
    required this.name,
    required this.emoji,
    required this.minPH,
    required this.maxPH,
    required this.hydroponicCompatible,
    required this.hydroponicSystem,
    required this.verticalCompatible,
    required this.verticalMethod,
    required this.difficulty,
    required this.daysToHarvest,
    required this.lightRequirement,
    required this.wateringNeeds,
    required this.commonIssues,
    required this.aiPromptContext,
  });

  String get phRange =>
      '${minPH.toStringAsFixed(1)}-${maxPH.toStringAsFixed(1)}';

  bool isPhIdeal(double ph) => ph >= minPH && ph <= maxPH;
}

/// Comprehensive plant database for advanced techniques
class PlantDatabase {
  static const List<PlantTechniqueData> plants = [
    // Tomatoes
    PlantTechniqueData(
      name: 'Tomatoes',
      emoji: '🍅',
      minPH: 6.0,
      maxPH: 7.0,
      hydroponicCompatible: true,
      hydroponicSystem: 'DWC, NFT, Ebb & Flow',
      verticalCompatible: true,
      verticalMethod: 'Trellis, Tower',
      difficulty: 'Medium',
      daysToHarvest: 60,
      lightRequirement: 'Full Sun (8-10 hours)',
      wateringNeeds: 'High',
      commonIssues: ['Blossom end rot', 'Leaf curl', 'Aphids', 'pH imbalance'],
      aiPromptContext:
          'Tomatoes need consistent watering, full sun, and support structures. pH critical for calcium uptake.',
    ),

    // Lettuce
    PlantTechniqueData(
      name: 'Lettuce',
      emoji: '🥬',
      minPH: 6.0,
      maxPH: 7.0,
      hydroponicCompatible: true,
      hydroponicSystem: 'NFT, DWC',
      verticalCompatible: true,
      verticalMethod: 'Tower, Pocket Planters',
      difficulty: 'Easy',
      daysToHarvest: 30,
      lightRequirement: 'Partial Shade (4-6 hours)',
      wateringNeeds: 'Medium',
      commonIssues: ['Bolting in heat', 'Tip burn', 'Aphids'],
      aiPromptContext:
          'Lettuce is perfect for beginners, grows quickly in hydroponics and vertical systems. Prefers cool weather.',
    ),

    // Basil
    PlantTechniqueData(
      name: 'Basil',
      emoji: '🌿',
      minPH: 5.5,
      maxPH: 6.5,
      hydroponicCompatible: true,
      hydroponicSystem: 'DWC, NFT',
      verticalCompatible: true,
      verticalMethod: 'Pocket Planters, Tower',
      difficulty: 'Easy',
      daysToHarvest: 21,
      lightRequirement: 'Full Sun (6-8 hours)',
      wateringNeeds: 'Medium',
      commonIssues: ['Fungal diseases', 'Aphids', 'Temperature stress'],
      aiPromptContext:
          'Basil thrives in warm conditions, excellent for hydroponics and vertical gardens. Pinch regularly for bushier growth.',
    ),

    // Cucumbers
    PlantTechniqueData(
      name: 'Cucumbers',
      emoji: '🥒',
      minPH: 6.0,
      maxPH: 7.0,
      hydroponicCompatible: true,
      hydroponicSystem: 'Ebb & Flow, DWC',
      verticalCompatible: true,
      verticalMethod: 'Trellis, A-Frame',
      difficulty: 'Medium',
      daysToHarvest: 50,
      lightRequirement: 'Full Sun (8-10 hours)',
      wateringNeeds: 'High',
      commonIssues: ['Powdery mildew', 'Cucumber beetles', 'Blossom end rot'],
      aiPromptContext:
          'Cucumbers need vertical support, consistent moisture, and warm temperatures. Excellent hydroponic plant.',
    ),

    // Strawberries
    PlantTechniqueData(
      name: 'Strawberries',
      emoji: '🍓',
      minPH: 5.5,
      maxPH: 6.5,
      hydroponicCompatible: true,
      hydroponicSystem: 'NFT, Tower',
      verticalCompatible: true,
      verticalMethod: 'Tower, Pocket Planters',
      difficulty: 'Medium',
      daysToHarvest: 90,
      lightRequirement: 'Full Sun (6-8 hours)',
      wateringNeeds: 'Medium',
      commonIssues: ['Gray mold', 'Slugs', 'Root rot'],
      aiPromptContext:
          'Strawberries are perfect for vertical towers. Need acidic soil/nutrients and good drainage.',
    ),

    // Peppers
    PlantTechniqueData(
      name: 'Peppers',
      emoji: '🌶️',
      minPH: 6.0,
      maxPH: 7.0,
      hydroponicCompatible: true,
      hydroponicSystem: 'DWC, Ebb & Flow',
      verticalCompatible: true,
      verticalMethod: 'Trellis (for tall varieties)',
      difficulty: 'Medium',
      daysToHarvest: 70,
      lightRequirement: 'Full Sun (8-10 hours)',
      wateringNeeds: 'Medium',
      commonIssues: ['Blossom drop', 'Aphids', 'Calcium deficiency'],
      aiPromptContext:
          'Peppers need warm conditions, consistent nutrients, and support for heavy fruit. pH affects calcium uptake.',
    ),

    // Spinach
    PlantTechniqueData(
      name: 'Spinach',
      emoji: '🥬',
      minPH: 6.5,
      maxPH: 7.5,
      hydroponicCompatible: true,
      hydroponicSystem: 'NFT, DWC',
      verticalCompatible: true,
      verticalMethod: 'Pocket Planters, Tower',
      difficulty: 'Easy',
      daysToHarvest: 40,
      lightRequirement: 'Partial Shade (4-6 hours)',
      wateringNeeds: 'Medium',
      commonIssues: ['Bolting', 'Leaf miners', 'Downy mildew'],
      aiPromptContext:
          'Spinach is a cool-season crop, perfect for spring/fall. Grows well in hydroponics with proper temperature control.',
    ),

    // Herbs - Mint
    PlantTechniqueData(
      name: 'Mint',
      emoji: '🌿',
      minPH: 6.0,
      maxPH: 7.0,
      hydroponicCompatible: true,
      hydroponicSystem: 'DWC, NFT',
      verticalCompatible: true,
      verticalMethod: 'Pocket Planters',
      difficulty: 'Easy',
      daysToHarvest: 30,
      lightRequirement: 'Partial Shade (4-6 hours)',
      wateringNeeds: 'High',
      commonIssues: ['Invasive growth', 'Rust fungus', 'Aphids'],
      aiPromptContext:
          'Mint is extremely vigorous and easy to grow. Contains growth well in hydroponics or containers.',
    ),

    // Kale
    PlantTechniqueData(
      name: 'Kale',
      emoji: '🥬',
      minPH: 6.0,
      maxPH: 7.5,
      hydroponicCompatible: true,
      hydroponicSystem: 'NFT, DWC',
      verticalCompatible: true,
      verticalMethod: 'Tower',
      difficulty: 'Easy',
      daysToHarvest: 55,
      lightRequirement: 'Full Sun (6-8 hours)',
      wateringNeeds: 'Medium',
      commonIssues: ['Aphids', 'Cabbage worms', 'Leaf spot'],
      aiPromptContext:
          'Kale is cold-hardy and nutrient-dense. Grows well in hydroponics year-round indoors.',
    ),

    // Carrots
    PlantTechniqueData(
      name: 'Carrots',
      emoji: '🥕',
      minPH: 5.5,
      maxPH: 7.0,
      hydroponicCompatible: false,
      hydroponicSystem: 'Not recommended (root crop)',
      verticalCompatible: false,
      verticalMethod: 'Ground only',
      difficulty: 'Medium',
      daysToHarvest: 70,
      lightRequirement: 'Full Sun (6-8 hours)',
      wateringNeeds: 'Medium',
      commonIssues: [
        'Carrot rust fly',
        'Forked roots from rocks',
        'pH too high',
      ],
      aiPromptContext:
          'Carrots need deep, loose soil with proper pH. Not suitable for hydroponics but excellent for testing pH techniques.',
    ),

    // Blueberries
    PlantTechniqueData(
      name: 'Blueberries',
      emoji: '🫐',
      minPH: 4.5,
      maxPH: 5.5,
      hydroponicCompatible: false,
      hydroponicSystem: 'Not typically used',
      verticalCompatible: false,
      verticalMethod: 'Bush form only',
      difficulty: 'Hard',
      daysToHarvest: 365,
      lightRequirement: 'Full Sun (6-8 hours)',
      wateringNeeds: 'Medium',
      commonIssues: ['Chlorosis from high pH', 'Birds', 'Mummy berry'],
      aiPromptContext:
          'Blueberries require very acidic soil (4.5-5.5 pH). Excellent example for pH management techniques.',
    ),

    // Peas
    PlantTechniqueData(
      name: 'Peas',
      emoji: '🫛',
      minPH: 6.0,
      maxPH: 7.5,
      hydroponicCompatible: true,
      hydroponicSystem: 'NFT, Ebb & Flow',
      verticalCompatible: true,
      verticalMethod: 'Trellis, A-Frame',
      difficulty: 'Easy',
      daysToHarvest: 60,
      lightRequirement: 'Full Sun (6-8 hours)',
      wateringNeeds: 'Medium',
      commonIssues: ['Powdery mildew', 'Aphids', 'Pea weevils'],
      aiPromptContext:
          'Peas are cool-season crops that need vertical support. Nitrogen-fixing, great for crop rotation.',
    ),

    // Green Beans
    PlantTechniqueData(
      name: 'Green Beans',
      emoji: '🫘',
      minPH: 6.0,
      maxPH: 7.0,
      hydroponicCompatible: true,
      hydroponicSystem: 'Ebb & Flow, DWC',
      verticalCompatible: true,
      verticalMethod: 'Trellis (pole beans)',
      difficulty: 'Easy',
      daysToHarvest: 55,
      lightRequirement: 'Full Sun (6-8 hours)',
      wateringNeeds: 'Medium',
      commonIssues: ['Bean beetles', 'Rust', 'Mosaic virus'],
      aiPromptContext:
          'Pole beans are excellent for vertical gardening. Bush beans stay compact. Both grow well with proper support.',
    ),

    // Cilantro
    PlantTechniqueData(
      name: 'Cilantro',
      emoji: '🌿',
      minPH: 6.0,
      maxPH: 7.0,
      hydroponicCompatible: true,
      hydroponicSystem: 'NFT, DWC',
      verticalCompatible: true,
      verticalMethod: 'Pocket Planters',
      difficulty: 'Easy',
      daysToHarvest: 30,
      lightRequirement: 'Partial Shade (4-6 hours)',
      wateringNeeds: 'Medium',
      commonIssues: ['Bolting in heat', 'Aphids', 'Leaf spot'],
      aiPromptContext:
          'Cilantro bolts quickly in heat. Perfect for hydroponics with temperature control and continuous succession planting.',
    ),

    // Arugula
    PlantTechniqueData(
      name: 'Arugula',
      emoji: '🥬',
      minPH: 6.0,
      maxPH: 7.0,
      hydroponicCompatible: true,
      hydroponicSystem: 'NFT, DWC',
      verticalCompatible: true,
      verticalMethod: 'Tower, Pocket Planters',
      difficulty: 'Easy',
      daysToHarvest: 25,
      lightRequirement: 'Partial Shade (4-6 hours)',
      wateringNeeds: 'Medium',
      commonIssues: ['Flea beetles', 'Bolting', 'Aphids'],
      aiPromptContext:
          'Arugula is one of the fastest-growing salad greens. Excellent for hydroponic systems and continuous harvest.',
    ),
  ];

  static PlantTechniqueData? getPlantByName(String name) {
    try {
      return plants.firstWhere(
        (plant) => plant.name.toLowerCase() == name.toLowerCase(),
      );
    } catch (e) {
      return null;
    }
  }

  static List<PlantTechniqueData> getHydroponicPlants() {
    return plants.where((p) => p.hydroponicCompatible).toList();
  }

  static List<PlantTechniqueData> getVerticalPlants() {
    return plants.where((p) => p.verticalCompatible).toList();
  }

  static List<PlantTechniqueData> getPlantsByDifficulty(String difficulty) {
    return plants.where((p) => p.difficulty == difficulty).toList();
  }
}
