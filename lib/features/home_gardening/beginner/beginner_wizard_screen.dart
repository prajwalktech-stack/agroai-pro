import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import '/services/weather/weather_facade.dart';
import '/services/translation/translation_mixin.dart';

/// Beginner-Friendly Wizard Screen
/// "Start Your First Garden" onboarding wizard with easy-to-grow plants,
/// glossary, troubleshooting guide, and step-by-step instructions
class BeginnerWizardScreen extends StatefulWidget {
  const BeginnerWizardScreen({super.key});

  @override
  State<BeginnerWizardScreen> createState() => _BeginnerWizardScreenState();
}

class _BeginnerWizardScreenState extends State<BeginnerWizardScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  late TabController _tabController;
  bool _hasCompletedWizard = false;
  String? _currentSeason;
  double? _currentTemp;
  bool _isLoadingWeather = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _checkWizardCompletion();
    _fetchWeatherData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _checkWizardCompletion() async {
    final sp = await SharedPreferences.getInstance();
    setState(() {
      _hasCompletedWizard = sp.getBool('garden_wizard_completed_v1') ?? false;
    });
  }

  Future<void> _fetchWeatherData() async {
    setState(() {
      _isLoadingWeather = true;
    });

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 5),
        ),
      );

      final weather = await WeatherFacade.fetch(
        lat: position.latitude,
        lon: position.longitude,
      );

      // Determine season based on temperature and month
      final now = DateTime.now();
      final month = now.month;
      final tempC = weather.hourly.isNotEmpty
          ? weather.hourly.first.temperatureC
          : 21.0; // Default fallback (70°F)
      final temp = (tempC * 9 / 5) + 32; // Convert C to F

      String season;
      if (month >= 3 && month <= 5) {
        season = 'Spring';
      } else if (month >= 6 && month <= 8) {
        season = 'Summer';
      } else if (month >= 9 && month <= 11) {
        season = 'Fall';
      } else {
        season = 'Winter';
      }

      setState(() {
        _currentSeason = season;
        _currentTemp = temp;
        _isLoadingWeather = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingWeather = false;
        _currentSeason = 'Unknown';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildTabBar()),
          SliverFillRemaining(
            child: TabBarView(
              controller: _tabController,
              children: [
                const WizardTab(),
                EasyPlantsTab(
                  currentSeason: _currentSeason,
                  currentTemp: _currentTemp,
                  isLoading: _isLoadingWeather,
                ),
                const GlossaryTab(),
                const TroubleshootingTab(),
                const CommonMistakesTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 160,
      pinned: true,
      backgroundColor: const Color(0xFF4CAF50),
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          tr('Beginner\'s Guide'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [const Color(0xFF4CAF50), const Color(0xFF2E7D32)],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.school, size: 60, color: Colors.white30),
                if (_hasCompletedWizard)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Chip(
                      label: Text(
                        tr('Wizard Completed ✓'),
                        style: const TextStyle(fontSize: 12),
                      ),
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        labelColor: const Color(0xFF2E7D32),
        unselectedLabelColor: Colors.grey,
        indicatorColor: const Color(0xFF2E7D32),
        tabs: [
          Tab(text: tr('Start Here'), icon: const Icon(Icons.rocket_launch)),
          Tab(text: tr('Easy Plants'), icon: const Icon(Icons.eco)),
          Tab(text: tr('Glossary'), icon: const Icon(Icons.book)),
          Tab(text: tr('Troubleshoot'), icon: const Icon(Icons.build)),
          Tab(text: tr('Mistakes'), icon: const Icon(Icons.warning_amber)),
        ],
      ),
    );
  }
}

// WIZARD TAB - Step-by-step onboarding
class WizardTab extends StatefulWidget {
  const WizardTab({super.key});

  @override
  State<WizardTab> createState() => _WizardTabState();
}

class _WizardTabState extends State<WizardTab> {
  String tr(String key) => AppTranslations().get(key);

  int _currentStep = 0;
  final Map<int, bool> _stepsCompleted = {};

  List<WizardStep> get _steps => [
    WizardStep(
      title: tr('Choose Your Space'),
      icon: Icons.location_on,
      description: tr(
        'Decide where you\'ll garden: balcony, patio, backyard, or windowsill.',
      ),
      tips: [
        tr('Measure your available space'),
        tr('Check sunlight hours (4-6 hours minimum)'),
        tr('Consider water access'),
        tr('Think about wind exposure'),
      ],
      action: tr('Mark Complete'),
    ),
    WizardStep(
      title: tr('Select Easy Plants'),
      icon: Icons.grass,
      description: tr(
        'Start with beginner-friendly plants that forgive mistakes.',
      ),
      tips: [
        tr('Try herbs like basil, mint, or cilantro'),
        tr('Leafy greens grow quickly'),
        tr('Cherry tomatoes are easier than full-size'),
        tr('Radishes are ready in 3-4 weeks'),
      ],
      action: tr('View Easy Plants'),
    ),
    WizardStep(
      title: tr('Gather Supplies'),
      icon: Icons.shopping_bag,
      description: tr('Get the essential tools and materials for gardening.'),
      tips: [
        tr('Containers with drainage holes'),
        tr('Quality potting soil'),
        tr('Small hand trowel'),
        tr('Watering can or hose'),
        tr('Seeds or seedlings'),
        tr('Fertilizer (organic recommended)'),
      ],
      action: tr('Shopping List'),
    ),
    WizardStep(
      title: tr('Plant Your Seeds'),
      icon: Icons.spa,
      description: tr('Follow proper planting techniques for success.'),
      tips: [
        tr('Read seed packet instructions carefully'),
        tr('Plant at correct depth (usually 2x seed size)'),
        tr('Keep soil consistently moist until germination'),
        tr('Label your plants'),
        tr('Thin seedlings if overcrowded'),
      ],
      action: tr('Watch Tutorial'),
    ),
    WizardStep(
      title: tr('Create Care Schedule'),
      icon: Icons.calendar_today,
      description: tr('Set up reminders for watering and maintenance.'),
      tips: [
        tr('Check soil moisture daily at first'),
        tr('Water in morning for best results'),
        tr('Start fertilizing 2-3 weeks after planting'),
        tr('Watch for pests weekly'),
        tr('Harvest regularly to encourage growth'),
      ],
      action: tr('Set Reminders'),
    ),
    WizardStep(
      title: tr('Join Community'),
      icon: Icons.people,
      description: tr('Connect with other gardeners for support and tips.'),
      tips: [
        tr('Ask questions without hesitation'),
        tr('Share your progress photos'),
        tr('Learn from others\' experiences'),
        tr('Celebrate your first harvest!'),
      ],
      action: tr('Join Now'),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Progress indicator
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      tr('Your Progress'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${_stepsCompleted.length}/${_steps.length}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: _stepsCompleted.length / _steps.length,
                  backgroundColor: Colors.grey[200],
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF4CAF50)),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Welcome message
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF4CAF50).withValues(alpha: 0.1),
                const Color(0xFF2E7D32).withValues(alpha: 0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              const Icon(
                Icons.emoji_nature,
                size: 48,
                color: Color(0xFF4CAF50),
              ),
              const SizedBox(height: 12),
              Text(
                tr('Welcome to Gardening!'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                tr(
                  'Follow these 6 simple steps to start your first garden with confidence. Complete each step at your own pace.',
                ),
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        // Steps
        ...List.generate(_steps.length, (index) {
          final step = _steps[index];
          final isCompleted = _stepsCompleted[index] == true;
          final isCurrent = index == _currentStep;

          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Card(
              elevation: isCurrent ? 4 : 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: isCurrent
                    ? const BorderSide(color: Color(0xFF4CAF50), width: 2)
                    : BorderSide.none,
              ),
              child: ExpansionTile(
                leading: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? const Color(0xFF4CAF50)
                        : isCurrent
                        ? const Color(0xFF4CAF50).withValues(alpha: 0.2)
                        : Colors.grey[200],
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isCompleted ? Icons.check : step.icon,
                    color: isCompleted
                        ? Colors.white
                        : isCurrent
                        ? const Color(0xFF4CAF50)
                        : Colors.grey,
                  ),
                ),
                title: Text(
                  tr('Step {num}: {title}')
                      .replaceAll('{num}', '${index + 1}')
                      .replaceAll('{title}', step.title),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isCompleted ? Colors.grey : Colors.black,
                    decoration: isCompleted
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
                subtitle: Text(
                  step.description,
                  style: TextStyle(
                    color: isCompleted ? Colors.grey : Colors.black87,
                  ),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...step.tips.map(
                          (tip) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.check_circle_outline,
                                  size: 20,
                                  color: Color(0xFF4CAF50),
                                ),
                                const SizedBox(width: 8),
                                Expanded(child: Text(tip)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: isCompleted
                                ? null
                                : () {
                                    setState(() {
                                      _stepsCompleted[index] = true;
                                      if (index < _steps.length - 1) {
                                        _currentStep = index + 1;
                                      }
                                    });
                                  },
                            icon: Icon(
                              isCompleted ? Icons.done : Icons.check_circle,
                            ),
                            label: Text(
                              isCompleted ? tr('Completed') : step.action,
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isCompleted
                                  ? Colors.grey
                                  : const Color(0xFF4CAF50),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

// EASY PLANTS TAB
class EasyPlantsTab extends StatelessWidget {
  final String? currentSeason;
  final double? currentTemp;
  final bool isLoading;

  const EasyPlantsTab({
    super.key,
    this.currentSeason,
    this.currentTemp,
    this.isLoading = false,
  });

  String tr(String key) => AppTranslations().get(key);

  @override
  Widget build(BuildContext context) {
    final easyPlants = [
      EasyPlant(
        name: tr('Basil'),
        emoji: '🌿',
        difficulty: tr('Very Easy'),
        daysToHarvest: tr('60-90 days'),
        whyEasy: tr('Grows quickly, forgiving with watering, thrives indoors'),
        tips: [
          tr('Pinch off flowers for more leaves'),
          tr('Harvest frequently to encourage growth'),
          tr('Place in sunny window'),
        ],
        bestSeasons: [tr('Spring'), tr('Summer')],
        minTemp: 50,
      ),
      EasyPlant(
        name: tr('Lettuce'),
        emoji: '🥬',
        difficulty: tr('Very Easy'),
        daysToHarvest: tr('30-60 days'),
        whyEasy: tr(
          'Fast growing, tolerates partial shade, continuous harvest',
        ),
        tips: [
          tr('Plant every 2 weeks for fresh supply'),
          tr('Harvest outer leaves first'),
          tr('Keep soil consistently moist'),
        ],
        bestSeasons: [tr('Spring'), tr('Fall')],
        minTemp: 40,
      ),
      EasyPlant(
        name: tr('Radish'),
        emoji: '🥕',
        difficulty: tr('Very Easy'),
        daysToHarvest: tr('20-30 days'),
        whyEasy: tr('Quickest vegetable to harvest, hard to fail'),
        tips: [
          tr('Perfect for kids - fast results!'),
          tr('Thin seedlings to 1-2 inches apart'),
          tr('Harvest promptly when ready'),
        ],
        bestSeasons: [tr('Spring'), tr('Fall')],
        minTemp: 40,
      ),
      EasyPlant(
        name: tr('Cherry Tomatoes'),
        emoji: '🍅',
        difficulty: tr('Easy'),
        daysToHarvest: tr('60-70 days'),
        whyEasy: tr('More forgiving than full-size, prolific producer'),
        tips: [
          tr('Stake or cage for support'),
          tr('Water regularly at base'),
          tr('Harvest when fully colored'),
        ],
        bestSeasons: [tr('Spring'), tr('Summer')],
        minTemp: 60,
      ),
      EasyPlant(
        name: tr('Green Onions'),
        emoji: '🧅',
        difficulty: tr('Very Easy'),
        daysToHarvest: tr('60-80 days'),
        whyEasy: tr('Regrows from grocery store roots, continuous harvest'),
        tips: [
          tr('Can even grow in water!'),
          tr('Cut and come again'),
          tr('Plant closely for best results'),
        ],
        bestSeasons: [tr('Spring'), tr('Summer'), tr('Fall')],
        minTemp: 32,
      ),
      EasyPlant(
        name: tr('Mint'),
        emoji: '🌱',
        difficulty: tr('Very Easy'),
        daysToHarvest: tr('60-90 days'),
        whyEasy: tr('Nearly impossible to kill, grows vigorously'),
        tips: [
          tr('Grow in container to control spread'),
          tr('Tolerates shade'),
          tr('Perfect for tea'),
        ],
        bestSeasons: [tr('Spring'), tr('Summer'), tr('Fall')],
        minTemp: 55,
      ),
      EasyPlant(
        name: tr('Spinach'),
        emoji: '🥬',
        difficulty: tr('Easy'),
        daysToHarvest: tr('40-50 days'),
        whyEasy: tr('Cold hardy, quick growing, nutrient dense'),
        tips: [
          tr('Best in cool weather'),
          tr('Harvest outer leaves'),
          tr('Shade in summer heat'),
        ],
        bestSeasons: [tr('Spring'), tr('Fall'), tr('Winter')],
        minTemp: 35,
      ),
      EasyPlant(
        name: tr('Zucchini'),
        emoji: '🥒',
        difficulty: tr('Easy'),
        daysToHarvest: tr('45-60 days'),
        whyEasy: tr('Extremely productive, grows quickly'),
        tips: [
          tr('One plant is usually enough!'),
          tr('Harvest when 6-8 inches'),
          tr('Check daily when fruiting'),
        ],
        bestSeasons: [tr('Spring'), tr('Summer')],
        minTemp: 60,
      ),
    ];

    // Filter plants by season and temperature
    List<EasyPlant> recommendedPlants = easyPlants;
    if (currentSeason != null && currentTemp != null) {
      recommendedPlants = easyPlants.where((plant) {
        final seasonMatch = plant.bestSeasons.contains(currentSeason);
        final tempMatch = currentTemp! >= plant.minTemp;
        return seasonMatch && tempMatch;
      }).toList();
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (isLoading)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(width: 16),
                  Text(tr('Loading weather-based recommendations...')),
                ],
              ),
            ),
          )
        else if (currentSeason != null && currentTemp != null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF4CAF50).withValues(alpha: 0.2),
                  const Color(0xFF2E7D32).withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _getSeasonIcon(currentSeason!),
                      color: const Color(0xFF4CAF50),
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('🌡️ Current Conditions'),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            '$currentSeason • ${currentTemp!.toStringAsFixed(0)}°F',
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  tr(
                    '✅ {count} plants perfect for planting now!',
                  ).replaceAll('{count}', '${recommendedPlants.length}'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.lightbulb, color: Color(0xFF4CAF50), size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    tr(
                      'Start with these beginner-friendly plants that are forgiving and rewarding!',
                    ),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        ...(currentSeason != null && currentTemp != null
                ? recommendedPlants
                : easyPlants)
            .map(
              (plant) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: ExpansionTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFE8F5E9),
                      child: Text(
                        plant.emoji,
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                    title: Text(
                      plant.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${plant.difficulty} • ${plant.daysToHarvest}',
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('Why It\'s Easy:'),
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Text(plant.whyEasy),
                            const SizedBox(height: 16),
                            Text(
                              tr('Quick Tips:'),
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            ...plant.tips.map(
                              (tip) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('• '),
                                    Expanded(child: Text(tip)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }

  IconData _getSeasonIcon(String season) {
    switch (season) {
      case 'Spring':
        return Icons.local_florist;
      case 'Summer':
        return Icons.wb_sunny;
      case 'Fall':
        return Icons.park;
      case 'Winter':
        return Icons.ac_unit;
      default:
        return Icons.eco;
    }
  }
}

// GLOSSARY TAB
class GlossaryTab extends StatelessWidget {
  const GlossaryTab({super.key});

  String tr(String key) => AppTranslations().get(key);

  @override
  Widget build(BuildContext context) {
    final terms = [
      GlossaryTerm(
        term: tr('Bolting'),
        definition: tr(
          'When a plant prematurely produces flowers and seeds, usually due to stress or heat. Common in lettuce and cilantro.',
        ),
        example: tr('Your spinach bolted because of the hot weather.'),
      ),
      GlossaryTerm(
        term: tr('Hardening Off'),
        definition: tr(
          'Gradually acclimating indoor seedlings to outdoor conditions before transplanting.',
        ),
        example: tr(
          'Harden off seedlings by placing them outside for a few hours each day, increasing exposure over 7-10 days.',
        ),
      ),
      GlossaryTerm(
        term: tr('Germination'),
        definition: tr(
          'The process of a seed sprouting and beginning to grow into a plant.',
        ),
        example: tr('Basil seeds typically germinate within 5-10 days.'),
      ),
      GlossaryTerm(
        term: tr('Transplanting'),
        definition: tr(
          'Moving a plant from one location to another, such as from a small pot to the garden.',
        ),
        example: tr(
          'Transplant tomato seedlings when they have 2-3 true leaves.',
        ),
      ),
      GlossaryTerm(
        term: tr('Mulch'),
        definition: tr(
          'Material placed on soil surface to retain moisture, suppress weeds, and regulate temperature.',
        ),
        example: tr(
          'Apply 2-3 inches of straw mulch around your tomato plants.',
        ),
      ),
      GlossaryTerm(
        term: tr('Companion Planting'),
        definition: tr(
          'Growing certain plants together for mutual benefit, such as pest control or improved growth.',
        ),
        example: tr('Plant basil near tomatoes to repel pests.'),
      ),
      GlossaryTerm(
        term: tr('True Leaves'),
        definition: tr(
          'The second set of leaves that appear on a seedling, after the cotyledons (seed leaves).',
        ),
        example: tr('Wait for true leaves before transplanting.'),
      ),
      GlossaryTerm(
        term: tr('Pinching'),
        definition: tr(
          'Removing the growing tip of a plant to encourage bushy growth.',
        ),
        example: tr('Pinch basil stems above leaf nodes for more branches.'),
      ),
      GlossaryTerm(
        term: tr('Thinning'),
        definition: tr(
          'Removing excess seedlings to give remaining plants proper spacing.',
        ),
        example: tr('Thin carrot seedlings to 2-3 inches apart.'),
      ),
      GlossaryTerm(
        term: tr('Succession Planting'),
        definition: tr(
          'Planting crops at intervals to ensure continuous harvest throughout the season.',
        ),
        example: tr('Plant lettuce every 2 weeks for steady supply.'),
      ),
      GlossaryTerm(
        term: tr('Hilling'),
        definition: tr(
          'Mounding soil around the base of plants, commonly done with potatoes.',
        ),
        example: tr('Hill potatoes when stems are 6-8 inches tall.'),
      ),
      GlossaryTerm(
        term: tr('Deadheading'),
        definition: tr('Removing spent flowers to encourage more blooms.'),
        example: tr('Deadhead marigolds regularly for continuous flowering.'),
      ),
      GlossaryTerm(
        term: tr('Damping Off'),
        definition: tr(
          'A fungal disease that causes seedlings to collapse at soil level.',
        ),
        example: tr(
          'Prevent damping off by not overwatering and ensuring good air circulation.',
        ),
      ),
      GlossaryTerm(
        term: tr('NPK'),
        definition: tr(
          'Nitrogen (N), Phosphorus (P), and Potassium (K) - the three main nutrients in fertilizers.',
        ),
        example: tr('A 10-10-10 fertilizer contains equal parts NPK.'),
      ),
      GlossaryTerm(
        term: tr('pH'),
        definition: tr(
          'A measure of soil acidity or alkalinity. Most vegetables prefer 6.0-7.0.',
        ),
        example: tr('Test your soil pH before amending.'),
      ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.menu_book, color: Colors.blue, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr(
                    'Learn essential gardening terms to understand guides and tips better',
                  ),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...terms.map(
          (term) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: ExpansionTile(
                title: Text(
                  term.term,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          term.definition,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.lightbulb_outline,
                                size: 20,
                                color: Colors.orange,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  term.example,
                                  style: const TextStyle(
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// TROUBLESHOOTING TAB
class TroubleshootingTab extends StatelessWidget {
  const TroubleshootingTab({super.key});

  String tr(String key) => AppTranslations().get(key);

  @override
  Widget build(BuildContext context) {
    final problems = [
      TroubleshootingItem(
        problem: tr('Seedlings Won\'t Germinate'),
        causes: [
          tr('Seeds too old or improperly stored'),
          tr('Soil too cold or too wet'),
          tr('Planted too deep'),
          tr('Not enough moisture'),
        ],
        solutions: [
          tr('Check seed packet for germination rate'),
          tr('Wait for soil to warm (60°F+)'),
          tr('Plant at correct depth (2x seed width)'),
          tr('Keep soil consistently moist but not soggy'),
          tr('Cover with plastic to retain moisture'),
        ],
      ),
      TroubleshootingItem(
        problem: tr('Yellow Leaves'),
        causes: [
          tr('Overwatering or poor drainage'),
          tr('Nutrient deficiency (nitrogen)'),
          tr('Natural aging of lower leaves'),
          tr('Too much direct sunlight'),
        ],
        solutions: [
          tr('Check soil moisture before watering'),
          tr('Ensure containers have drainage holes'),
          tr('Apply balanced fertilizer'),
          tr('Remove old lower leaves'),
          tr('Provide afternoon shade if needed'),
        ],
      ),
      TroubleshootingItem(
        problem: tr('Plants Growing Slowly'),
        causes: [
          tr('Insufficient sunlight'),
          tr('Poor soil quality'),
          tr('Overcrowding'),
          tr('Temperature too cold'),
        ],
        solutions: [
          tr('Ensure 6-8 hours of sunlight'),
          tr('Add compost or fertilizer'),
          tr('Thin seedlings properly'),
          tr('Wait for warmer weather'),
          tr('Check for pest damage'),
        ],
      ),
      TroubleshootingItem(
        problem: tr('Holes in Leaves'),
        causes: [
          tr('Caterpillars or beetles'),
          tr('Slugs or snails'),
          tr('Leaf-cutter bees (circular holes)'),
        ],
        solutions: [
          tr('Handpick pests in morning'),
          tr('Use row covers'),
          tr('Apply organic pest control'),
          tr('Set beer traps for slugs'),
          tr('Encourage beneficial insects'),
        ],
      ),
      TroubleshootingItem(
        problem: tr('Wilting Plants'),
        causes: [
          tr('Underwatering'),
          tr('Root damage'),
          tr('Pest attack on roots'),
          tr('Disease (wilt)'),
        ],
        solutions: [
          tr('Check soil moisture depth'),
          tr('Water deeply and thoroughly'),
          tr('Shade plants temporarily'),
          tr('Inspect roots for damage'),
          tr('Remove severely affected plants'),
        ],
      ),
      TroubleshootingItem(
        problem: tr('No Flowers or Fruit'),
        causes: [
          tr('Too much nitrogen fertilizer'),
          tr('Insufficient sunlight'),
          tr('Plants too young'),
          tr('Extreme temperatures'),
        ],
        solutions: [
          tr('Switch to bloom-booster fertilizer'),
          tr('Ensure 6-8 hours sun'),
          tr('Be patient - wait for maturity'),
          tr('Hand-pollinate if needed'),
          tr('Reduce watering slightly'),
        ],
      ),
      TroubleshootingItem(
        problem: tr('White Powder on Leaves'),
        causes: [
          tr('Powdery mildew fungus'),
          tr('Poor air circulation'),
          tr('High humidity'),
        ],
        solutions: [
          tr('Improve air circulation'),
          tr('Water at base, not leaves'),
          tr('Apply baking soda spray (1 tsp/quart)'),
          tr('Remove severely affected leaves'),
          tr('Space plants properly'),
        ],
      ),
      TroubleshootingItem(
        problem: tr('Blossom End Rot (Tomatoes)'),
        causes: [
          tr('Calcium deficiency'),
          tr('Inconsistent watering'),
          tr('Soil pH issues'),
        ],
        solutions: [
          tr('Water deeply and regularly'),
          tr('Mulch to retain moisture'),
          tr('Add calcium (crushed eggshells)'),
          tr('Don\'t over-fertilize with nitrogen'),
          tr('Test and adjust soil pH'),
        ],
      ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.orange.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.healing, color: Colors.orange, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr('Quick solutions to common gardening problems'),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...problems.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: ExpansionTile(
                leading: const Icon(
                  Icons.error_outline,
                  color: Colors.orange,
                  size: 28,
                ),
                title: Text(
                  item.problem,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Possible Causes:'),
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        ...item.causes.map(
                          (cause) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('• '),
                                Expanded(child: Text(cause)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          tr('Solutions:'),
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                        ),
                        const SizedBox(height: 8),
                        ...item.solutions.map(
                          (solution) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.check_circle,
                                  size: 18,
                                  color: Colors.green,
                                ),
                                const SizedBox(width: 8),
                                Expanded(child: Text(solution)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// COMMON MISTAKES TAB
class CommonMistakesTab extends StatelessWidget {
  const CommonMistakesTab({super.key});

  String tr(String key) => AppTranslations().get(key);

  @override
  Widget build(BuildContext context) {
    final mistakes = [
      CommonMistake(
        mistake: tr('Overwatering'),
        why: tr(
          'Most common killer of plants. Roots need oxygen, not just water.',
        ),
        howToAvoid: [
          tr('Check soil moisture before watering'),
          tr('Stick finger 2 inches into soil'),
          tr('Water only when top inch is dry'),
          tr('Ensure pots have drainage holes'),
          tr('Water deeply but infrequently'),
        ],
      ),
      CommonMistake(
        mistake: tr('Planting Too Close'),
        why: tr('Crowded plants compete for nutrients, water, and sunlight.'),
        howToAvoid: [
          tr('Follow spacing on seed packets'),
          tr('Thin seedlings even if it hurts'),
          tr('Consider mature plant size'),
          tr('Provide air circulation'),
        ],
      ),
      CommonMistake(
        mistake: tr('Starting Too Big'),
        why: tr(
          'Beginners get overwhelmed and give up when they try to grow everything at once.',
        ),
        howToAvoid: [
          tr('Start with 3-5 easy plants'),
          tr('Master basics before expanding'),
          tr('Choose location you\'ll visit daily'),
          tr('Build confidence with successes'),
        ],
      ),
      CommonMistake(
        mistake: tr('Ignoring Sun Requirements'),
        why: tr('Plants won\'t thrive without proper light conditions.'),
        howToAvoid: [
          tr('Observe your space throughout day'),
          tr('Most vegetables need 6-8 hours sun'),
          tr('Match plants to your conditions'),
          tr('Start indoors if needed'),
        ],
      ),
      CommonMistake(
        mistake: tr('Using Wrong Soil'),
        why: tr('Garden soil is too heavy for containers, compacts easily.'),
        howToAvoid: [
          tr('Use potting mix for containers'),
          tr('Add compost to garden soil'),
          tr('Ensure good drainage'),
          tr('Don\'t reuse old potting soil'),
        ],
      ),
      CommonMistake(
        mistake: tr('Planting at Wrong Time'),
        why: tr(
          'Plants are temperature sensitive and won\'t grow if it\'s too cold or hot.',
        ),
        howToAvoid: [
          tr('Know your frost dates'),
          tr('Cool season: lettuce, peas, spinach'),
          tr('Warm season: tomatoes, peppers, basil'),
          tr('Check seed packet timing'),
        ],
      ),
      CommonMistake(
        mistake: tr('Neglecting Pests Early'),
        why: tr('Small pest problems become infestations quickly.'),
        howToAvoid: [
          tr('Inspect plants weekly'),
          tr('Act immediately when spotted'),
          tr('Handpick pests in morning'),
          tr('Use preventive measures'),
          tr('Encourage beneficial insects'),
        ],
      ),
      CommonMistake(
        mistake: tr('Over-Fertilizing'),
        why: tr('Too many nutrients burn plants and can prevent flowering.'),
        howToAvoid: [
          tr('Start with compost-rich soil'),
          tr('Wait 2-3 weeks before fertilizing'),
          tr('Follow package directions'),
          tr('Less is often more'),
        ],
      ),
      CommonMistake(
        mistake: tr('Giving Up Too Soon'),
        why: tr(
          'Gardening has a learning curve. First season is for learning.',
        ),
        howToAvoid: [
          tr('Expect some failures'),
          tr('Learn from mistakes'),
          tr('Keep a garden journal'),
          tr('Ask for help in community'),
          tr('Remember: even experts lose plants'),
        ],
      ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.warning_amber, color: Colors.red, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr(
                    'Avoid these common beginner mistakes to increase your success rate',
                  ),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...mistakes.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            color: Colors.red,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item.mistake,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        tr(
                          'Why it\'s a problem: {reason}',
                        ).replaceAll('{reason}', item.why),
                        style: const TextStyle(fontStyle: FontStyle.italic),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tr('How to Avoid:'),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...item.howToAvoid.map(
                      (tip) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.check_circle,
                              size: 18,
                              color: Colors.green,
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(tip)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// DATA MODELS
class WizardStep {
  final String title;
  final IconData icon;
  final String description;
  final List<String> tips;
  final String action;

  WizardStep({
    required this.title,
    required this.icon,
    required this.description,
    required this.tips,
    required this.action,
  });
}

class EasyPlant {
  final String name;
  final String emoji;
  final String difficulty;
  final String daysToHarvest;
  final String whyEasy;
  final List<String> tips;
  final List<String> bestSeasons;
  final double minTemp;

  EasyPlant({
    required this.name,
    required this.emoji,
    required this.difficulty,
    required this.daysToHarvest,
    required this.whyEasy,
    required this.tips,
    this.bestSeasons = const ['Spring', 'Summer', 'Fall', 'Winter'],
    this.minTemp = 32,
  });
}

class GlossaryTerm {
  final String term;
  final String definition;
  final String example;

  GlossaryTerm({
    required this.term,
    required this.definition,
    required this.example,
  });
}

class TroubleshootingItem {
  final String problem;
  final List<String> causes;
  final List<String> solutions;

  TroubleshootingItem({
    required this.problem,
    required this.causes,
    required this.solutions,
  });
}

class CommonMistake {
  final String mistake;
  final String why;
  final List<String> howToAvoid;

  CommonMistake({
    required this.mistake,
    required this.why,
    required this.howToAvoid,
  });
}
