// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations
import 'package:flutter/material.dart';
import 'dart:async';
import '/app/local_store.dart';
import '/app/app_routes.dart';
import '/app/student_root_scaffold.dart';
import '/l10n/app_localizations.dart';
import '/widgets/slogan_rotator.dart';
import '/widgets/profile_button.dart';
import 'services/student_home_service.dart';
import '/services/translation/translation_mixin.dart';
import '/services/youtube_service.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

// Comprehensive map of medicinal crops with emojis (matching medical_crop_selection_screen)
const Map<String, String> _medEmoji = {
  // Roots & Rhizomes
  'Ashwagandha': '🌿',
  'Shatavari': '🌿',
  'Aloe Vera': '🌵',
  'Ginger': '🫚',
  'Turmeric': '🟧',
  'Garlic': '🧄',
  'Onion': '🧅',
  'Liquorice': '🍬',

  // Leaves
  'Tulsi': '🌿',
  'Mint': '🌱',
  'Neem': '🍃',
  'Eucalyptus': '🌿',
  'Coriander': '🌿',
  'Curry Leaf': '🌿',

  // Flowers
  'Chamomile': '🌼',
  'Hibiscus': '🌺',
  'Marigold': '🌼',
  'Rose': '🌹',
  'Chrysanthemum': '🌸',

  // Fruits & Seeds
  'Amla': '🍏',
  'Bael': '🍊',
  'Fenugreek': '🟡',
  'Black Pepper': '⚫',
  'Cardamom': '🟢',
  'Cinnamon': '🌿',
  'Clove': '🌸',
  'Nutmeg': '🌰',

  // Tree-based
  'Arjuna': '🌳',
  'Sandalwood': '🌲',
  'Teak': '🌳',
  'Moringa': '🌿',
  'Indian Kino': '🌳',

  // Plantation/Herbal
  'Tea': '🍵',
  'Coffee': '☕',
  'Cocoa': '🍫',
  'Stevia': '🍃',
};

class StudentHomeDashboard extends StatefulWidget {
  const StudentHomeDashboard({super.key});

  @override
  State<StudentHomeDashboard> createState() => _StudentHomeDashboardState();
}

class _StudentHomeDashboardState extends State<StudentHomeDashboard>
    with TranslationMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final StudentHomeService _homeService = StudentHomeService();

  Map<String, dynamic>? _profile;
  bool _researchToolsEnabled = false;

  // AI recommendation
  String _aiRecommendation = '';

  // Researcher features data
  List<Map<String, dynamic>> _developerSuggestions = [];
  List<Map<String, dynamic>> _aiSuggestions = [];
  bool _loadingAiSuggestions = false;

  @override
  void initState() {
    super.initState();
    _preloadStudentHomeDashboardTranslations();
    _loadProfile();
    _loadAIRecommendation();
    _loadDeveloperSuggestions();
  }

  void _preloadStudentHomeDashboardTranslations() {
    // Main sections
    tr('Welcome to AgroAI Pro');
    tr('Smart Agriculture Learning for Students and Researchers');
    tr('Smart Farming Made Simple with Your Voice.');

    // Plant Doctor AI Section
    tr('AI-Powered Plant Analysis');
    tr('Plant Doctor AI');
    tr('Instant Disease Detection');
    tr('Get instant AI-powered diagnosis of plant diseases');
    tr('Medicinal Information');
    tr('Discover traditional and modern medicinal uses');
    tr('Market Value Analysis');
    tr('Know the current market value and demand');
    tr('Research Applications');
    tr('Explore research opportunities and applications');
    tr('Analyze Plant Now');
    tr('Take a photo or upload image for instant analysis');

    // Plant Information Section
    tr('Plant Information');
    tr('Plant Encyclopedia');
    tr('Comprehensive database of plant species');
    tr('Identification guide');
    tr('Growth requirements');
    tr('Care instructions');

    // Educational Videos Section
    tr('Educational Videos');
    tr('Learn from expert agricultural tutorials');
    tr('Curated educational content for agricultural students');
    tr('View All');
    tr('Updated');
    tr('just now');
    tr('m ago');
    tr('h ago');
    tr('d ago');
    tr('Loading educational videos...');
    tr('Search educational videos...');
    tr('No videos found');
    tr('Refreshing videos...');
    tr('Select language');
    tr('Sort by');
    tr('Refresh videos');
    tr('Relevance');
    tr('Date');
    tr('View Count');
    tr('English 🇬🇧');
    tr('हिंदी 🇮🇳');
    tr('తెలుగు 🇮🇳');
    tr('தமிழ் 🇮🇳');
    tr('ಕನ್ನಡ 🇮🇳');

    // Video categories
    tr('All');
    tr('Crop Science');
    tr('Soil Health');
    tr('Pest Management');
    tr('Irrigation');
    tr('Organic Farming');
    tr('Plant Breeding');
    tr('Agricultural Economics');
    tr('Biotechnology');

    // Video actions
    tr('Watch Video');
    tr('Bookmark');
    tr('Share');
    tr('Save for later');
    tr('views');
    tr('Retry');

    // Collaboration Section
    tr('Collaboration');
    tr('Study Groups');
    tr('Find & join groups');
    tr('Join active study groups');
    tr('Community');
    tr('Ask questions');
    tr('Connect with peers');

    // Knowledge Base Section
    tr('Knowledge Base');
    tr('Pest & Disease Database');
    tr('Comprehensive encyclopedia of pests and diseases');
    tr('500+ pest species');
    tr('Symptom checker');
    tr('Treatment comparison');
    tr('Research Resources');
    tr('Access scientific papers');
    tr('Latest research');
    tr('Citations');
    tr('References');

    // Career Development Section
    tr('Career Development');
    tr('Internships');
    tr('Find opportunities');
    tr('Browse internship listings');
    tr('Scholarships');
    tr('Find funding');
    tr('Discover scholarship opportunities');
    tr('Career guidance');
    tr('Job portal');

    // Researcher Tools Section
    tr('Researcher Tools');
    tr('✨ Advanced research features unlocked');
    tr('Literature Review Manager');
    tr('Organize papers, tags, citations, and mind maps');
    tr('Organize by topic');
    tr('Tag & categorize');
    tr('Track citations');
    tr('Literature Review Manager coming soon!');

    tr('Hypothesis Testing Tool');
    tr('Formulate hypotheses and design experiments');
    tr('Statistical calculators');
    tr('Experiment protocols');
    tr('Null hypothesis validator');
    tr('Hypothesis Testing Tool coming soon!');

    tr('Field Trial Designer');
    tr('Create randomized block designs and plot layouts');
    tr('RCBD, CRD designs');
    tr('Plot layouts');
    tr('Sample size calculator');
    tr('Field Trial Designer coming soon!');

    // Data & Analysis Section
    tr('📊 Data & Analysis');
    tr('Statistical Analysis');
    tr('Run tests & models');
    tr('ANOVA, regression');
    tr('Data visualization');
    tr('Data Collection');
    tr('Field data tools');
    tr('Mobile forms');
    tr('GPS mapping');

    // Documentation Section
    tr('📝 Documentation');
    tr('Thesis Writing Assistant');
    tr('Chapter guides, grammar checker, citations');
    tr('Writing guide');
    tr('Citation formatter');
    tr('Plagiarism checker');
    tr('Thesis Writing Assistant coming soon!');

    // Research Contribution Section
    tr('🎯 Contribute to AgroAI Pro');
    tr('Share your knowledge, datasets, and models to help farmers worldwide');
    tr('Open Contribution Hub');
    tr('Upload Datasets');
    tr('Share agricultural datasets');
    tr('Submit Trained Models');
    tr('Contribute ML/AI models');
    tr('Publish Research Papers');
    tr('Share your findings');
    tr('Make an Impact');
    tr(
      'Your contributions help millions of farmers access better agricultural technology',
    );

    // Developer Suggestions Section
    tr('💡 Priority Research Requests');
    tr('AgroAI developers need your expertise in these critical areas');
    tr('Rice Blast Disease Detection Model');
    tr(
      'Develop a CNN model to detect rice blast disease. Indian rice farmers lose 30% crops annually to this disease. Urgent need for early detection.',
    );
    tr('Multi-State Cotton Pest Dataset');
    tr(
      'Create comprehensive dataset of cotton pests across Maharashtra, Gujarat, and Telangana. Include pink bollworm, whitefly, and aphids with regional variations.',
    );
    tr('Wheat Yield Prediction Algorithm');
    tr(
      'Develop ML model for wheat yield prediction using soil data, weather patterns, and historical records. Target accuracy >90% for Punjab and Haryana regions.',
    );
    tr('Crop Water Stress Detection');
    tr(
      'Build image-based model to detect water stress in crops before visible symptoms. Critical for water-scarce regions like Rajasthan and Karnataka.',
    );
    tr('Locust Swarm Prediction Model');
    tr(
      'Create prediction model for locust swarm movements using weather, migration patterns, and satellite data. Essential for desert regions.',
    );

    // Priority and tags
    tr('High');
    tr('Medium');
    tr('Low');
    tr('Critical');
    tr('Rice');
    tr('Disease Detection');
    tr('CNN');
    tr('High Impact');
    tr('Cotton');
    tr('Pest Identification');
    tr('Dataset');
    tr('Multi-Region');
    tr('Wheat');
    tr('Yield Prediction');
    tr('Regression');
    tr('North India');
    tr('Water Management');
    tr('Computer Vision');
    tr('Drought');
    tr('Locust');
    tr('Time Series');
    tr('Satellite Data');
    tr('Prediction');

    // AI Research Recommendations Section
    tr('🤖 AI Research Recommendations');
    tr(
      'AI-generated research opportunities based on current agricultural trends',
    );
    tr('Refresh suggestions');
    tr('No AI suggestions available');
    tr('Climate-Resilient Crop Varieties');
    tr('Plant Breeding');
    tr(
      'Develop drought-tolerant and heat-resistant crop varieties for changing climate conditions',
    );
    tr('Precision Irrigation Systems');
    tr('Water Management');
    tr(
      'Create IoT-based irrigation systems that optimize water usage based on soil moisture and weather',
    );
    tr('Integrated Pest Management');
    tr('Pest Control');
    tr(
      'Research biological pest control methods that reduce chemical pesticide dependency',
    );

    // Medicinal crops
    tr('Your Medicinal Crops');
    tr('Add crops');
    tr('Ashwagandha');
    tr('Shatavari');
    tr('Aloe Vera');
    tr('Ginger');
    tr('Turmeric');
    tr('Garlic');
    tr('Onion');
    tr('Liquorice');
    tr('Tulsi');
    tr('Mint');
    tr('Neem');
    tr('Eucalyptus');
    tr('Coriander');
    tr('Curry Leaf');
    tr('Chamomile');
    tr('Hibiscus');
    tr('Marigold');
    tr('Rose');
    tr('Chrysanthemum');
    tr('Amla');
    tr('Bael');
    tr('Fenugreek');
    tr('Black Pepper');
    tr('Cardamom');
    tr('Cinnamon');
    tr('Clove');
    tr('Nutmeg');
    tr('Arjuna');
    tr('Sandalwood');
    tr('Teak');
    tr('Moringa');
    tr('Indian Kino');
    tr('Tea');
    tr('Coffee');
    tr('Cocoa');
    tr('Stevia');

    // Field of study
    tr('Agriculture');
    tr('Agricultural Engineering');
    tr('Horticulture');
    tr('Animal Husbandry');
    tr('Veterinary Science');
    tr('Forestry');
    tr('Fisheries');
    tr('Agricultural Economics');
    tr('Agronomy');
    tr('Soil Science');
    tr('Plant Pathology');
    tr('Entomology');
    tr('Plant Breeding');
    tr('Biotechnology');

    // Error messages
    tr('Failed to load');
    tr('Unable to load videos. Please try again later.');
    tr('Error');
    tr('Success');
    tr('Try again');
    tr('Loading...');

    // Common UI elements
    tr('Close');
    tr('Cancel');
    tr('OK');
    tr('Save');
    tr('Delete');
    tr('Edit');
    tr('Back');
    tr('Next');
    tr('Previous');
    tr('Submit');
    tr('Search');
    tr('Filter');
    tr('Clear');
    tr('Apply');

    debugPrint('✅ Student Home Dashboard: All translations preloaded');
  }

  Future<void> _loadProfile() async {
    final profile = await LocalStore.loadProfile();

    if (mounted) {
      setState(() {
        _profile = profile;
        _researchToolsEnabled = false;
      });
    }
  }

  /// Load AI-powered recommendation
  Future<void> _loadAIRecommendation() async {
    try {
      final recommendation = await _homeService.generateDailyRecommendation();
      if (mounted) {
        setState(() => _aiRecommendation = recommendation);
      }
    } catch (e) {
      // Fallback recommendation
      if (mounted) {
        setState(
          () => _aiRecommendation = '🌱 Start your learning journey today!',
        );
      }
    }
  }

  /// Refresh all data
  Future<void> _refreshDashboard() async {
    await Future.wait([_loadProfile(), _loadAIRecommendation()]);
  }

  /// Show Research Contribution Hub
  void _showContributionHub() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr('Feature is currently unavailable'))),
    );
  }

  /// Load developer-curated priority suggestions
  void _loadDeveloperSuggestions() {
    setState(() {
      _developerSuggestions = [];
    });
  }

  /// Load AI-generated research suggestions from Gemini
  Future<void> _loadAiSuggestions() async {
    if (!mounted) return;
    setState(() {
      _aiSuggestions = [];
      _loadingAiSuggestions = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => studentScaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text('AgroAI Pro'),
        actions: [
          ProfileButton(
            onPressed: () =>
                Navigator.of(context).pushNamed('/student-profile'),
            showName: false,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshDashboard,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Green "Welcome to AgroAI Pro" label
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Welcome to AgroAI Pro',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.green[800],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 2. Static headline
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: Text(
                    'Smart Agriculture Learning for Students and Researchers',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      height: 1.08,
                      letterSpacing: 0.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // 3. Rotating slogans
              (() {
                final l10n = AppLocalizations.of(context);
                final studentSlogans = [
                  '${l10n.sloganStudentEmoji1} ${l10n.sloganStudent1}',
                  '${l10n.sloganStudentEmoji2} ${l10n.sloganStudent2}',
                  '${l10n.sloganStudentEmoji3} ${l10n.sloganStudent3}',
                  '${l10n.sloganStudentEmoji4} ${l10n.sloganStudent4}',
                ];
                final studentRoleLines = [
                  '${l10n.roleStudentEmoji1} ${l10n.roleStudentLine1}',
                  '${l10n.roleStudentEmoji2} ${l10n.roleStudentLine2}',
                  '${l10n.roleStudentEmoji3} ${l10n.roleStudentLine3}',
                  '${l10n.roleStudentEmoji4} ${l10n.roleStudentLine4}',
                  '${l10n.roleStudentEmoji5} ${l10n.roleStudentLine5}',
                ];
                final slogans = [
                  ...studentSlogans,
                  ...studentRoleLines,
                ].where((s) => s.trim().isNotEmpty).toList();

                if (slogans.isEmpty) {
                  return Center(
                    child: Text(
                      'Smart Farming Made Simple with Your Voice.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: SloganRotator(
                      slogans: slogans,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                      interval: const Duration(seconds: 3),
                    ),
                  ),
                );
              })(),
              const SizedBox(height: 24),

              // 4. Medicinal crops list
              (() {
                final crops =
                    ((_profile?['medicalCrops'] as List<dynamic>?)
                        ?.whereType<String>()
                        .toList()) ??
                    ['Aloe Vera', 'Tulsi', 'Neem', 'Ashwagandha'];

                if (crops.isEmpty) return const SizedBox.shrink();

                const Map<String, String> medAsset = {
                  'Mint': 'assets/images/plants/mint.jpg',
                  'Basil': 'assets/images/plants/basil.jpg',
                  'Tomato': 'assets/images/plants/tomato.jpg',
                  'Lettuce': 'assets/images/plants/lettuce.jpg',
                };

                return SizedBox(
                  height: 80,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    scrollDirection: Axis.horizontal,
                    itemCount: crops.length + 1,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 10),
                    itemBuilder: (ctx, i) {
                      if (i < crops.length) {
                        final name = crops[i];
                        final emoji = _medEmoji[name] ?? '🌿';
                        final asset =
                            medAsset[name] ??
                            'assets/images/plants/${name.toLowerCase().replaceAll(' ', '')}.jpg';

                        return GestureDetector(
                          onTap: () async {
                            await Navigator.of(
                              context,
                            ).pushNamed(AppRoutes.medicalCropSelection);
                            // Reload profile after returning from crop selection
                            if (mounted) {
                              _loadProfile();
                            }
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surface,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.outlineVariant,
                                  ),
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    asset,
                                    fit: BoxFit.cover,
                                    errorBuilder: (ctx, err, st) => Container(
                                      color: Colors.transparent,
                                      child: Center(
                                        child: Text(
                                          emoji,
                                          style: const TextStyle(fontSize: 26),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              SizedBox(
                                width: 68,
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      // Add button to navigate to crop selection
                      return IconButton.filledTonal(
                        onPressed: () async {
                          await Navigator.of(
                            context,
                          ).pushNamed(AppRoutes.medicalCropSelection);
                          // Reload profile after returning from crop selection
                          if (mounted) {
                            _loadProfile();
                          }
                        },
                        icon: const Icon(Icons.add),
                      );
                    },
                  ),
                );
              })(),
              const SizedBox(height: 24),

              // AI Daily Recommendation Card
              if (_aiRecommendation.isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.deepPurple.shade400,
                        Colors.purple.shade300,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.deepPurple.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.lightbulb,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AI Recommendation',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _aiRecommendation,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // 5. Plant Doctor AI - Prominent Feature
              Text(
                '🏥 AI-Powered Plant Analysis',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              // Plant Doctor Card - Large and Prominent
              GestureDetector(
                onTap: () {
                  Navigator.of(context).pushNamed('/plant-doctor');
                },
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.green.shade600, Colors.teal.shade500],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.green.withValues(alpha: 0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // Background pattern
                      Positioned(
                        right: -20,
                        bottom: -20,
                        child: Icon(
                          Icons.local_hospital,
                          size: 150,
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                      ),
                      // Content
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Icon(
                                    Icons.medical_services,
                                    color: Colors.white,
                                    size: 40,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tr('Plant Doctor AI'),
                                        style: theme.textTheme.headlineSmall
                                            ?.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        tr('Powered by Gemini AI'),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: Colors.white.withValues(
                                                alpha: 0.9,
                                              ),
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Text(
                              tr('Comprehensive Plant Analysis'),
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _buildPlantDoctorFeature(
                              context,
                              Icons.bug_report,
                              tr('Disease Detection & Treatment'),
                            ),
                            const SizedBox(height: 8),
                            _buildPlantDoctorFeature(
                              context,
                              Icons.medication,
                              tr('Medicinal Uses & Properties'),
                            ),
                            const SizedBox(height: 8),
                            _buildPlantDoctorFeature(
                              context,
                              Icons.trending_up,
                              tr('Current Market Value & Trends'),
                            ),
                            const SizedBox(height: 8),
                            _buildPlantDoctorFeature(
                              context,
                              Icons.school,
                              tr('Research Topics & Studies'),
                            ),
                            const SizedBox(height: 20),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.camera_alt,
                                    color: Colors.green.shade700,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    tr('Take or Upload Photo'),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: Colors.green.shade700,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.arrow_forward,
                                    color: Colors.green.shade700,
                                    size: 20,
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
              const SizedBox(height: 32),

              // 6. Plant Information
              Text(
                '🌿 Plant Information',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              _buildFeatureCard(
                context: context,
                icon: Icons.info_outline,
                iconColor: Colors.green,
                title: 'Plant Encyclopedia',
                subtitle: 'Comprehensive database of plant species',
                features: [
                  'Identification guide',
                  'Growth requirements',
                  'Care instructions',
                ],
                onTap: () {
                  Navigator.of(context).pushNamed('/plant-encyclopedia');
                },
              ),
              const SizedBox(height: 32),

              // 7. Educational Videos Section
              _EducationalVideosSection(),
              const SizedBox(height: 32),

              // 8. Collaboration Section
              Text(
                '🤝 Collaboration',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              // Study Groups
              _buildCompactFeatureCard(
                context: context,
                icon: Icons.groups_outlined,
                iconColor: Colors.orange,
                title: 'Study Groups',
                subtitle: 'Find & join groups',
                onTap: () {
                  Navigator.of(context).pushNamed('/study-groups');
                },
              ),
              const SizedBox(height: 32),

              // 9. Knowledge Section
              Text(
                '🌱 Knowledge Base',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              // Pest & Disease Database
              _buildFeatureCard(
                context: context,
                icon: Icons.bug_report_outlined,
                iconColor: Colors.red,
                title: 'Pest & Disease Database',
                subtitle: 'Comprehensive encyclopedia of pests and diseases',
                features: [
                  '500+ pest species',
                  'Symptom checker',
                  'Treatment comparison',
                ],
                onTap: () {
                  Navigator.of(context).pushNamed('/pest-disease-database');
                },
              ),
              const SizedBox(height: 32),

              // 10. Career Section
              Text(
                '💼 Career Development',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              // Career tools in a grid
              Row(
                children: [
                  Expanded(
                    child: _buildCompactFeatureCard(
                      context: context,
                      icon: Icons.work_outline,
                      iconColor: Colors.indigo,
                      title: 'Internships',
                      subtitle: 'Find opportunities',
                      onTap: () {
                        Navigator.of(context).pushNamed('/internships');
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildCompactFeatureCard(
                      context: context,
                      icon: Icons.school_outlined,
                      iconColor: Colors.amber,
                      title: 'Scholarships',
                      subtitle: 'Find funding',
                      onTap: () {
                        Navigator.of(context).pushNamed('/scholarships');
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Researcher Features Section (Only when research tools are enabled)
              if (_researchToolsEnabled) ...[
                const SizedBox(height: 16),
                Text(
                  '🔬 Researcher Tools',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple[50],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '✨ Advanced research features unlocked',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.deepPurple[800],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Literature Review Manager
                _buildFeatureCard(
                  context: context,
                  icon: Icons.library_books,
                  iconColor: Colors.indigo,
                  title: tr('Literature Review Manager'),
                  subtitle: tr(
                    'Organize papers, tags, citations, and mind maps',
                  ),
                  features: [
                    tr('Organize by topic'),
                    tr('Tag & categorize'),
                    tr('Track citations'),
                  ],
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          tr('Literature Review Manager coming soon!'),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Hypothesis Testing Tool
                _buildFeatureCard(
                  context: context,
                  icon: Icons.psychology,
                  iconColor: Colors.deepPurple,
                  title: tr('Hypothesis Testing Tool'),
                  subtitle: tr('Formulate hypotheses and design experiments'),
                  features: [
                    tr('Statistical calculators'),
                    tr('Experiment protocols'),
                    tr('Null hypothesis validator'),
                  ],
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          tr('Hypothesis Testing Tool coming soon!'),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Field Trial Designer
                _buildFeatureCard(
                  context: context,
                  icon: Icons.grid_on,
                  iconColor: Colors.teal,
                  title: tr('Field Trial Designer'),
                  subtitle: tr(
                    'Create randomized block designs and plot layouts',
                  ),
                  features: [
                    tr('RCBD, CRD designs'),
                    tr('Plot layouts'),
                    tr('Sample size calculator'),
                  ],
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(tr('Field Trial Designer coming soon!')),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 32),

                // Data & Analysis Tools
                Text(
                  tr('📊 Data & Analysis'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: _buildCompactFeatureCard(
                        context: context,
                        icon: Icons.calculate,
                        iconColor: Colors.blue,
                        title: tr('Statistical Analysis'),
                        subtitle: tr('ANOVA, Regression'),
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                tr('Statistical Analysis coming soon!'),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildCompactFeatureCard(
                        context: context,
                        icon: Icons.smart_toy,
                        iconColor: Colors.deepOrange,
                        title: tr('ML Playground'),
                        subtitle: tr('Train models'),
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(tr('ML Playground coming soon!')),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                // Documentation
                Text(
                  tr('📝 Documentation'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),

                _buildFeatureCard(
                  context: context,
                  icon: Icons.description,
                  iconColor: Colors.brown,
                  title: tr('Thesis Writing Assistant'),
                  subtitle: tr('Chapter guides, grammar checker, citations'),
                  features: [
                    tr('Writing guide'),
                    tr('Citation formatter'),
                    tr('Plagiarism checker'),
                  ],
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          tr('Thesis Writing Assistant coming soon!'),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 48),

                // Research Contribution Section
                Text(
                  tr('🎯 Contribute to AgroAI Pro'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    'Share your knowledge, datasets, and models to help farmers worldwide',
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),

                // Contribution Card
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: InkWell(
                    onTap: () => _showContributionHub(),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient(
                          colors: [
                            Colors.green.shade700,
                            Colors.green.shade500,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.volunteer_activism,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tr('Research Contribution Hub'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  tr('Share papers, datasets & models'),
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios,
                            color: Colors.white,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 48),

                // Developer Suggestions Section
                Text(
                  tr('💡 Priority Research Requests'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    'AgroAI developers need your expertise in these critical areas',
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),

                if (_developerSuggestions.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32.0),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else
                  ..._developerSuggestions.map(
                    (suggestion) => Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.orange.shade200),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            suggestion['icon'] as IconData,
                            color: Colors.orange.shade700,
                            size: 28,
                          ),
                        ),
                        title: Text(
                          suggestion['title'] as String,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 8),
                            Text(suggestion['description'] as String),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: (suggestion['tags'] as List<String>)
                                  .map(
                                    (tag) => Chip(
                                      label: Text(
                                        tag,
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                      backgroundColor: Colors.orange.shade100,
                                      padding: EdgeInsets.zero,
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: suggestion['priority'] == 'High'
                                ? Colors.red.shade50
                                : Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            suggestion['priority'] as String,
                            style: TextStyle(
                              color: suggestion['priority'] == 'High'
                                  ? Colors.red.shade700
                                  : Colors.orange.shade700,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                const SizedBox(height: 48),

                // AI-Powered Suggestions Section
                Row(
                  children: [
                    Text(
                      tr('🤖 AI Research Recommendations'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    if (_loadingAiSuggestions)
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      IconButton(
                        icon: const Icon(Icons.refresh),
                        onPressed: _loadAiSuggestions,
                        tooltip: tr('Refresh suggestions'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    'AI-generated research opportunities based on current agricultural trends',
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),

                if (_loadingAiSuggestions && _aiSuggestions.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32.0),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_aiSuggestions.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Center(
                        child: Text(tr('No AI suggestions available')),
                      ),
                    ),
                  )
                else
                  ..._aiSuggestions.map(
                    (suggestion) => Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.blue.shade200),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            suggestion['icon'] as IconData,
                            color: Colors.blue.shade700,
                            size: 28,
                          ),
                        ),
                        title: Text(
                          suggestion['title'] as String,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              suggestion['category'] as String,
                              style: TextStyle(
                                color: Colors.blue.shade700,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(suggestion['description'] as String),
                          ],
                        ),
                      ),
                    ),
                  ),

                const SizedBox(height: 16),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // Feature Card Builder (Full Width)
  Widget _buildFeatureCard({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required List<String> features,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: iconColor, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: features.map((feature) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle, size: 14, color: iconColor),
                        const SizedBox(width: 4),
                        Text(feature, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Compact Feature Card Builder (Half Width)
  Widget _buildCompactFeatureCard({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Build Plant Doctor feature item
  Widget _buildPlantDoctorFeature(
    BuildContext context,
    IconData icon,
    String text,
  ) {
    return Row(
      children: [
        Icon(icon, color: Colors.white.withValues(alpha: 0.9), size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.95),
            ),
          ),
        ),
      ],
    );
  }
}

// Educational Videos Section
class _EducationalVideosSection extends StatefulWidget {
  const _EducationalVideosSection();

  @override
  State<_EducationalVideosSection> createState() =>
      _EducationalVideosSectionState();
}

class _EducationalVideosSectionState extends State<_EducationalVideosSection>
    with TranslationMixin {
  String _selectedCategory = 'All';
  String _searchQuery = '';
  String _userLanguage = 'en';
  final Set<String> _bookmarkedVideos = {};
  String _sortBy = 'relevance'; // relevance, date, viewCount

  List<VideoInfo> _videos = [];
  bool _isLoading = true;
  String? _errorMessage;
  final YouTubeService _youtubeService = YouTubeService();
  Timer? _autoRefreshTimer;
  DateTime? _lastRefreshTime;

  final Map<String, String> _languageOptions = {
    'en': 'English 🇬🇧',
    'hi': 'हिंदी 🇮🇳',
    'te': 'తెలుగు 🇮🇳',
    'ta': 'தமிழ் 🇮🇳',
    'kn': 'ಕನ್ನಡ 🇮🇳',
  };

  List<VideoInfo> get _filteredVideos {
    var filtered = _videos.where((video) {
      final matchesCategory =
          _selectedCategory == 'All' || video.category == _selectedCategory;
      final matchesSearch =
          _searchQuery.isEmpty ||
          video.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          video.channelTitle.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();

    if (_sortBy == 'viewCount') {
      filtered.sort((a, b) => b.viewCount.compareTo(a.viewCount));
    } else if (_sortBy == 'date') {
      // Already sorted by date from API
    }

    return filtered;
  }

  List<String> get _categories => [
    'All',
    ..._videos.map((v) => v.category).toSet(),
  ];

  @override
  void initState() {
    super.initState();
    _loadUserLanguageAndVideos();
    _startAutoRefresh();
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  void _startAutoRefresh() {
    _autoRefreshTimer = Timer.periodic(
      const Duration(minutes: 15),
      (_) => _refreshVideos(silent: true),
    );
  }

  Future<void> _loadUserLanguageAndVideos() async {
    final locale = await LocalStore.loadLocale();
    if (locale != null && mounted) {
      setState(() => _userLanguage = locale.languageCode);
    }
    await _fetchVideos();
  }

  Future<void> _fetchVideos() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      debugPrint(
        '🎓 Fetching educational agricultural videos for language: $_userLanguage, sort: $_sortBy',
      );

      // Search for educational agricultural videos
      final result = await _youtubeService.searchEducationalVideos(
        query: _buildEducationalQuery(),
        languageCode: _userLanguage,
        maxResults: 20,
        order: _sortBy,
      );

      if (result['success'] == true) {
        final videosList = result['videos'] as List<VideoInfo>;

        if (mounted) {
          setState(() {
            _videos = videosList;
            _isLoading = false;
            _lastRefreshTime = DateTime.now();
          });
        }

        debugPrint('✅ Loaded ${videosList.length} educational videos');
      } else {
        throw Exception(result['error'] ?? 'Failed to load videos');
      }
    } catch (e) {
      debugPrint('❌ Error fetching educational videos: $e');

      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Unable to load videos. Please try again later.';
          _videos = [];
        });
      }
    }
  }

  String _buildEducationalQuery() {
    // Educational agricultural keywords based on language
    switch (_userLanguage) {
      case 'hi':
        return 'कृषि शिक्षा पाठ्यक्रम प्रशिक्षण';
      case 'te':
        return 'వ్యవసాయ విద్య శిక్షణ కోర్సు';
      case 'ta':
        return 'விவசாய கல்வி பயிற்சி பாடநெறி';
      case 'kn':
        return 'ಕೃಷಿ ಶಿಕ್ಷಣ ತರಬೇತಿ ಕೋರ್ಸ್';
      default:
        return 'agriculture education tutorial course learning student';
    }
  }

  Future<void> _refreshVideos({bool silent = false}) async {
    if (!silent && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Refreshing videos...'),
          duration: Duration(seconds: 1),
        ),
      );
    }
    await _fetchVideos();
  }

  Future<void> _changeLanguage(String languageCode) async {
    if (_userLanguage == languageCode) return;

    setState(() {
      _userLanguage = languageCode;
      _selectedCategory = 'All';
    });

    await _fetchVideos();
  }

  Future<void> _changeSortOrder(String sortBy) async {
    if (_sortBy == sortBy) return;

    setState(() => _sortBy = sortBy);
    await _fetchVideos();
  }

  String _formatTimeSince(DateTime time) {
    final difference = DateTime.now().difference(time);
    if (difference.inMinutes < 1) {
      return 'just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '📚 Educational Videos',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  // Language selector
                  PopupMenuButton<String>(
                    icon: Icon(Icons.language, size: 20, color: cs.primary),
                    tooltip: 'Select language',
                    onSelected: _changeLanguage,
                    itemBuilder: (context) => _languageOptions.entries
                        .map(
                          (entry) => PopupMenuItem(
                            value: entry.key,
                            child: Row(
                              children: [
                                if (entry.key == _userLanguage)
                                  Icon(Icons.check, size: 16, color: cs.primary)
                                else
                                  const SizedBox(width: 16),
                                const SizedBox(width: 8),
                                Text(entry.value),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  // Sort menu
                  PopupMenuButton<String>(
                    icon: Icon(Icons.sort, size: 20, color: cs.primary),
                    tooltip: 'Sort by',
                    onSelected: _changeSortOrder,
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'relevance',
                        child: Row(
                          children: [
                            if (_sortBy == 'relevance')
                              Icon(Icons.check, size: 16, color: cs.primary)
                            else
                              const SizedBox(width: 16),
                            const SizedBox(width: 8),
                            const Text('Most Relevant'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'date',
                        child: Row(
                          children: [
                            if (_sortBy == 'date')
                              Icon(Icons.check, size: 16, color: cs.primary)
                            else
                              const SizedBox(width: 16),
                            const SizedBox(width: 8),
                            const Text('Most Recent'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'viewCount',
                        child: Row(
                          children: [
                            if (_sortBy == 'viewCount')
                              Icon(Icons.check, size: 16, color: cs.primary)
                            else
                              const SizedBox(width: 16),
                            const SizedBox(width: 8),
                            const Text('Most Popular'),
                          ],
                        ),
                      ),
                    ],
                  ),
                  // Refresh button
                  if (!_isLoading)
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Refresh videos',
                      onPressed: () => _refreshVideos(),
                      iconSize: 20,
                    ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pushNamed(AppRoutes.videoLibrary);
                    },
                    child: const Text('View All'),
                  ),
                ],
              ),
              // Last refresh time
              if (_lastRefreshTime != null && !_isLoading)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    'Updated ${_formatTimeSince(_lastRefreshTime!)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              // Info banner
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.school, size: 16, color: Colors.blue.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Educational videos in ${_languageOptions[_userLanguage]?.split(' ').first ?? 'English'} • Auto-updates every 15 min',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.blue.shade900,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Search bar
              TextField(
                decoration: InputDecoration(
                  hintText: 'Search educational videos...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: cs.outline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: cs.outline),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: cs.primary),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
                enabled: !_isLoading,
              ),
              const SizedBox(height: 8),
              // Category filter
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _categories.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final category = _categories[index];
                    final isSelected = category == _selectedCategory;
                    return FilterChip(
                      label: Text(category),
                      selected: isSelected,
                      onSelected: _isLoading
                          ? null
                          : (selected) {
                              setState(() => _selectedCategory = category);
                            },
                      backgroundColor: cs.surface,
                      selectedColor: cs.primaryContainer,
                      checkmarkColor: cs.onPrimaryContainer,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Videos list
        SizedBox(
          height: 260,
          child: _isLoading
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: cs.primary),
                      const SizedBox(height: 12),
                      Text(
                        'Loading educational videos...',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, color: cs.error, size: 48),
                      const SizedBox(height: 12),
                      Text(
                        _errorMessage!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: cs.error,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _refreshVideos,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _filteredVideos.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.video_library_outlined,
                        color: cs.onSurfaceVariant,
                        size: 48,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No videos found',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  scrollDirection: Axis.horizontal,
                  itemBuilder: (context, i) {
                    final video = _filteredVideos[i];

                    return SizedBox(
                      width: 280,
                      child: Material(
                        color: cs.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: cs.outlineVariant),
                        ),
                        child: InkWell(
                          onTap: () =>
                              _playVideo(context, video.id, video.title),
                          borderRadius: BorderRadius.circular(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Video thumbnail
                              SizedBox(
                                height: 120,
                                child: Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(12),
                                      ),
                                      child: video.thumbnailUrl.isNotEmpty
                                          ? Image.network(
                                              video.thumbnailUrl,
                                              width: double.infinity,
                                              height: 120,
                                              fit: BoxFit.cover,
                                              errorBuilder: (c, e, s) =>
                                                  Container(
                                                    width: double.infinity,
                                                    height: 120,
                                                    color: cs
                                                        .surfaceContainerHighest,
                                                    child: Icon(
                                                      Icons.play_circle_outline,
                                                      size: 48,
                                                      color:
                                                          cs.onSurfaceVariant,
                                                    ),
                                                  ),
                                            )
                                          : Container(
                                              width: double.infinity,
                                              height: 120,
                                              color: cs.surfaceContainerHighest,
                                              child: Icon(
                                                Icons.play_circle_outline,
                                                size: 48,
                                                color: cs.onSurfaceVariant,
                                              ),
                                            ),
                                    ),
                                    // Duration badge
                                    if (video.duration.isNotEmpty)
                                      Positioned(
                                        bottom: 8,
                                        right: 8,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(
                                              alpha: 0.7,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            video.duration,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ),
                                    // Bookmark button
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(
                                            alpha: 0.5,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                        child: IconButton(
                                          icon: Icon(
                                            _bookmarkedVideos.contains(video.id)
                                                ? Icons.bookmark
                                                : Icons.bookmark_border,
                                            color:
                                                _bookmarkedVideos.contains(
                                                  video.id,
                                                )
                                                ? cs.primary
                                                : Colors.white,
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              if (_bookmarkedVideos.contains(
                                                video.id,
                                              )) {
                                                _bookmarkedVideos.remove(
                                                  video.id,
                                                );
                                              } else {
                                                _bookmarkedVideos.add(video.id);
                                              }
                                            });
                                          },
                                          iconSize: 20,
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(
                                            minWidth: 32,
                                            minHeight: 32,
                                          ),
                                        ),
                                      ),
                                    ),
                                    // Play button
                                    Center(
                                      child: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(
                                            alpha: 0.7,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.play_arrow,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Video info
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        video.title,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14,
                                            ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        video.channelTitle,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: cs.onSurfaceVariant,
                                              fontSize: 12,
                                            ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 6),
                                      // Category and educational badge
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.blue.shade50,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.school,
                                                  size: 12,
                                                  color: Colors.blue.shade700,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  video.category,
                                                  style: TextStyle(
                                                    color: Colors.blue.shade700,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          if (video.viewCount > 50000)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.green.shade100,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.trending_up,
                                                    size: 12,
                                                    color:
                                                        Colors.green.shade700,
                                                  ),
                                                  const SizedBox(width: 2),
                                                  Text(
                                                    'Popular',
                                                    style: TextStyle(
                                                      color:
                                                          Colors.green.shade700,
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 12),
                  itemCount: _filteredVideos.length,
                ),
        ),
      ],
    );
  }

  void _playVideo(BuildContext context, String videoId, String title) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        builder: (context, scrollController) {
          return YoutubePlayerBuilder(
            player: YoutubePlayer(
              controller: YoutubePlayerController(
                initialVideoId: videoId,
                flags: const YoutubePlayerFlags(autoPlay: true, mute: false),
              ),
              showVideoProgressIndicator: true,
              progressIndicatorColor: Theme.of(context).colorScheme.primary,
              progressColors: ProgressBarColors(
                playedColor: Theme.of(context).colorScheme.primary,
                handleColor: Theme.of(context).colorScheme.primary,
              ),
            ),
            builder: (context, player) {
              return Column(
                children: [
                  AppBar(
                    backgroundColor: Colors.black,
                    title: Text(
                      title,
                      style: const TextStyle(color: Colors.white),
                    ),
                    leading: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  Expanded(child: player),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
