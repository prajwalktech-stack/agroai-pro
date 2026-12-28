// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../chatbot/services/gemini_service.dart';
import '/app/local_store.dart';
import '../user_profiles/user_profiles_screen.dart';
import 'dart:developer' as developer;
import '/services/weather/weather_facade.dart';
import '/services/weather/models.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '/services/translation/translation_mixin.dart';

class PestForecastingScreen extends StatefulWidget {
  const PestForecastingScreen({super.key});

  @override
  State<PestForecastingScreen> createState() => _PestForecastingScreenState();
}

class _PestForecastingScreenState extends State<PestForecastingScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  late TabController _tabController;
  String _location = 'Loading...';
  final FlutterTts _flutterTts = FlutterTts();
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadUserProfile();
    _initializeTts();
    _preloadPestForecastingTranslations();
  }

  void _preloadPestForecastingTranslations() {
    preloadTranslations([
      // Screen title & main tabs
      'Smart Pest Management',
      'Pest Management',
      'Pest Control',
      'Integrated Pest Management',
      'AI Detection', 'AI Pest Detection', 'Image Detection', 'Photo Analysis',
      'Dashboard', 'Overview', 'Summary', 'Risk Dashboard',
      'Treatment', 'Treatment Guide', 'Pest Treatment', 'Control Methods',
      'Prevention',
      'Prevention Calendar',
      'Preventive Measures',
      'Pest Prevention',
      'Organic', 'Organic Control', 'Natural Methods', 'Eco-Friendly Control',

      // AppBar actions
      'Detection History', 'History', 'Past Detections', 'Previous Results',
      'View your past pest detections and treatments here.',
      'Access your detection history',
      'How to Use', 'User Guide', 'Help', 'Instructions',
      'Close', 'Dismiss', 'OK', 'Done',
      'Got it!', 'Understood', 'I understand', 'Clear',

      // Tab 1: AI Detection
      'AI-Powered Pest Detection', 'Instant Pest ID', 'Smart Detection',
      'Instant pest identification with treatment recommendations',
      'Identify pests and diseases instantly',
      '95% Accuracy', 'High Accuracy', 'Accurate Results', 'Reliable Detection',
      'Instant Results',
      'Real-time Analysis',
      'Quick Results',
      'Fast Detection',
      'Take Photo', 'Camera', 'Capture', 'Take Picture',
      'Gallery', 'Choose Photo', 'Select Image', 'Photo Library',

      // Analysis states
      'Analyzing image...',
      'Processing...',
      'AI analyzing...',
      'Detecting pests...',
      'AI is identifying pests and diseases',
      'Our AI is analyzing your image',
      'Identifying pests and diseases',
      'Analysis Results', 'Detection Results', 'AI Analysis', 'Findings',

      // Error messages
      'Loading...', 'Please wait...', 'Loading data',
      'Error taking photo:', 'Camera error:', 'Photo error:',
      'Error picking image:', 'Gallery error:', 'Image selection error:',
      'Failed to speak:', 'TTS error:', 'Speech error:',

      // Voice features
      'Stop reading', 'Stop', 'Pause reading', 'Stop speech',
      'Read analysis aloud', 'Read aloud', 'Speak results', 'Voice output',

      // How to Use guide
      '1. AI Detection', 'Step 1: Detection', 'First: Take Photo',
      'Take photos of affected plants for instant pest identification.',
      'Capture images of damaged plants',
      '2. Dashboard', 'Step 2: Monitor', 'Second: Check Dashboard',
      'Monitor pest risk levels and get alerts.',
      'Track pest activity and risk levels',
      '3. Treatment Guide', 'Step 3: Treat', 'Third: Apply Treatment',
      'Get treatment recommendations for common pests.',
      'Learn how to treat pest problems',
      '4. Prevention Calendar', 'Step 4: Prevent', 'Fourth: Plan Prevention',
      'Follow seasonal pest prevention schedule.',
      'Seasonal pest prevention tips',
      '5. Organic Control', 'Step 5: Natural', 'Fifth: Use Organic',
      'Learn natural pest control methods.',
      'Natural and organic solutions',

      // How It Works steps
      'How It Works', 'Process', 'Steps', 'Method',
      'Capture Image', 'Take Photo', 'Step 1', 'Photo Capture',
      'Take a clear photo of the affected plant parts',
      'Photograph damaged leaves, stems, or fruits',
      'AI Analysis', 'Smart Analysis', 'Step 2', 'Detection',
      'Our AI identifies pests, diseases, and damage severity',
      'AI analyzes and identifies problems',
      'Get Treatment', 'Treatment Advice', 'Step 3', 'Solutions',
      'Receive instant treatment and prevention recommendations',
      'Get actionable treatment recommendations',

      // Tab 2: Dashboard
      'Current Pest Risk Level', 'Risk Level', 'Pest Risk', 'Threat Level',
      'Based on current weather conditions',
      'Weather-based risk assessment',
      'Real-time risk evaluation',
      'Detections', 'Total Detections', 'Pest Detections', 'Identified Pests',
      'Alerts', 'Warnings', 'Risk Alerts', 'Notifications',
      'Treatments', 'Applied Treatments', 'Treatment Count', 'Actions Taken',
      'This Week', 'Weekly', 'Last 7 Days', 'Recent',

      // Pest forecasts
      'Seasonal Pests in Your Area',
      'Common Pests',
      'Area Pests',
      'Local Threats',
      'AI Pest Forecast - Real-time', 'Live Forecast', 'Current Threats',
      'Loading real-time data...', 'Fetching data...', 'Loading forecast...',

      // Common pests
      'Fall Armyworm', 'Armyworm', 'Spodoptera frugiperda',
      'Leaf Folder', 'Rice Leaf Folder', 'Cnaphalocrocis medinalis',
      'Stem Borer', 'Rice Stem Borer', 'Scirpophaga incertulas',
      'Aphids', 'Plant Lice', 'Aphid Infestation',
      'Whitefly', 'White Fly', 'Bemisia tabaci',
      'Thrips', 'Thrip', 'Thunder Flies',
      'Pod Borer', 'Helicoverpa', 'Pod Borer Caterpillar',
      'Leaf Miner', 'Liriomyza', 'Mining Fly',
      'Late Blight', 'Phytophthora', 'Potato Blight',

      // Severity levels
      'High', 'High Risk', 'Critical', 'Severe',
      'Medium', 'Medium Risk', 'Moderate', 'Average',
      'Low', 'Low Risk', 'Minor', 'Minimal',
      'HIGH', 'MEDIUM', 'LOW', 'CRITICAL',
      'Severity:', 'Risk:', 'Level:', 'Priority:',

      // Crops
      'Affected:', 'Target Crops:', 'Crops:', 'Plants:',
      'Maize, Rice', 'Maize and Rice', 'Corn, Paddy',
      'Rice, Wheat', 'Paddy, Wheat', 'Rice and Wheat',
      'Rice, Sugarcane', 'Paddy, Sugarcane',
      'Tomato, Cotton', 'Tomato and Cotton',
      'Tomato, Chili', 'Tomato and Chili', 'Tomato, Pepper',
      'Onion, Cotton', 'Onion and Cotton',
      'Wheat, Mustard', 'Wheat and Mustard',
      'Chickpea, Pigeon pea', 'Gram, Arhar',
      'Tomato, Potato', 'Tomato and Potato',

      // Weather impact
      'Weather Impact',
      'Weather Effect',
      'Climate Impact',
      'Weather Conditions',
      'Temperature:', 'Temp:', 'Current Temperature:', 'Temperature',
      'Humidity:', 'RH:', 'Relative Humidity:', 'Moisture',
      'Wind:', 'Wind Speed:', 'Wind Velocity:', 'Breeze',
      'Loading weather data...',
      'Fetching weather...',
      'Getting climate data...',

      // Weather alerts
      'High humidity and warm temperature - Ideal for fungal diseases. Apply preventive fungicides.',
      'Fungal disease risk high due to weather',
      'Very high humidity increases pest and disease risk. Monitor crops closely.',
      'High humidity alert - increased pest risk',
      'Recent heavy rain may increase pest activity. Inspect crops for damage.',
      'Rain alert - check crops for pest damage',
      'High winds detected. Delay pesticide application to avoid drift.',
      'Windy conditions - postpone spraying',
      'Very high temperature may stress crops. Maintain adequate irrigation.',
      'Heat stress alert - irrigate crops',
      'Dry conditions with low wind - Good time for pesticide application.',
      'Ideal spraying conditions',
      'Weather conditions are favorable. Continue regular crop monitoring.',
      'Good weather - maintain monitoring',

      // Tab 3: Treatment Guide
      'Common Pest Treatments',
      'Treatment Options',
      'Pest Solutions',
      'Control Methods',

      // Aphids treatment
      'Curled leaves, sticky honeydew, stunted growth',
      'Leaf curling and honeydew secretion',
      'Imidacloprid 17.8% SL @ 0.3 ml/liter',
      'Imidacloprid insecticide',
      'Neem oil spray @ 5 ml/liter',
      'Organic neem oil treatment',
      'Yellow sticky traps, remove affected parts',
      'Trap and prune affected areas',

      // Whitefly treatment
      'Yellow leaves, sooty mold, premature leaf drop',
      'Yellowing and sooty mold growth',
      'Thiamethoxam 25% WG @ 0.2 gm/liter',
      'Thiamethoxam insecticide',
      'Garlic-chili spray, neem cake',
      'Garlic and chili organic spray',
      'Use sticky traps, maintain field hygiene',
      'Traps and sanitation',

      // Fall Armyworm treatment
      'Holes in leaves, frass presence, damaged fruits',
      'Leaf holes and caterpillar droppings',
      'Chlorantraniliprole 18.5% SC @ 0.3 ml/liter',
      'Chlorantraniliprole insecticide',
      'Bt spray, bird perches, hand picking',
      'Bacillus thuringiensis spray',
      'Early sowing, pheromone traps',
      'Cultural and pheromone control',

      // Late Blight treatment
      'Water-soaked lesions, white mold, rapid spread',
      'Water-soaked spots and white fungal growth',
      'Mancozeb 75% WP @ 2.5 gm/liter',
      'Mancozeb fungicide',
      'Bordeaux mixture, proper drainage',
      'Bordeaux mixture and water management',
      'Remove infected plants, avoid overhead irrigation',
      'Sanitation and irrigation management',

      // Treatment categories
      '💊 Chemical Treatment',
      'Chemical Control',
      'Pesticide Treatment',
      'Chemical Solution',
      '🌱 Organic Treatment',
      'Organic Control',
      'Natural Treatment',
      'Bio-Control',
      '🛡️ Preventive Measures',
      'Prevention',
      'Preventive Steps',
      'Protective Measures',

      // Tab 4: Prevention Calendar
      'Seasonal Pest Prevention Schedule',
      'Prevention Calendar',
      'Seasonal Guide',
      'Annual Plan',

      // Rabi season (Winter)
      'January - March (Rabi Season)',
      'Winter Season',
      'Rabi Period',
      'Jan-Mar',
      'Install yellow sticky traps for whitefly monitoring',
      'Set up sticky traps for whiteflies',
      'Apply neem cake @ 200 kg/ha before sowing',
      'Neem cake application before planting',
      'Deep plowing to expose hibernating pests',
      'Deep tillage to kill overwintering pests',
      'Remove crop residues to reduce pest breeding',
      'Clear crop debris to prevent pest buildup',

      // Summer season
      'April - June (Summer)', 'Summer Season', 'Zaid Period', 'Apr-Jun',
      'Deep summer plowing to kill soil pests',
      'Summer tillage for pest control',
      'Clean field borders and remove weeds',
      'Field sanitation and weed removal',
      'Store seeds with neem leaves',
      'Neem leaves for seed storage',
      'Set up light traps for moth monitoring',
      'Install light traps for moths',

      // Kharif season (Monsoon)
      'July - September (Kharif/Monsoon)',
      'Monsoon Season',
      'Kharif Period',
      'Jul-Sep',
      'Install pheromone traps @ 12/ha',
      'Set up pheromone traps',
      'Weekly scouting for pest eggs and larvae',
      'Regular field inspection',
      'Apply Bt spray for caterpillar control',
      'Bacillus thuringiensis application',
      'Maintain proper drainage to reduce diseases',
      'Good drainage prevents diseases',

      // Post-Monsoon season
      'October - December (Post-Monsoon)', 'Post-Monsoon Season', 'Oct-Dec',
      'Harvest crop residues immediately',
      'Quick removal of crop debris',
      'Spray Bordeaux mixture for disease prevention',
      'Bordeaux mixture spray',
      'Set up bird perches @ 25/ha',
      'Install bird perches',
      'Apply organic mulch to suppress weeds',
      'Mulching for weed control',

      // Tab 5: Organic Control
      'Natural Pest Control Methods',
      'Organic Solutions',
      'Eco-Friendly Methods',
      'Natural Control',

      // Neem-based solutions
      'Neem-Based Solutions',
      'Neem Products',
      'Neem Control',
      'Azadirachtin Solutions',
      'Neem oil spray', 'Neem oil treatment', 'Azadirachtin spray',
      '• Mix 5 ml neem oil + 1 ml liquid soap per liter\n• Shake well before use',
      'Mix neem oil with soap and water',
      'Spray early morning or evening on both sides of leaves',
      'Apply during cooler hours',
      'Effective against aphids, whitefly, mites',
      'Controls sucking pests',
      'Apply every 7-10 days',
      'Weekly to 10-day interval',

      // Botanical extracts
      'Botanical Extracts',
      'Plant Extracts',
      'Herbal Solutions',
      'Natural Extracts',
      'Garlic-Chili spray', 'Garlic-Pepper spray', 'Spicy deterrent',
      '• Crush 100g garlic + 100g green chili\n• Soak in 1 liter water overnight\n• Strain and dilute 1:10',
      'Prepare garlic-chili extract',
      'Spray directly on pests',
      'Direct application on insects',
      'Repels aphids, caterpillars, beetles',
      'Deters various pests',
      'Weekly application',
      'Apply once per week',

      // Biological control
      'Biological Control',
      'Bio-Control',
      'Natural Enemies',
      'Beneficial Organisms',
      'Beneficial insects', 'Natural predators', 'Helpful insects',
      '• Introduce ladybugs for aphid control\n• Use Trichogramma wasps for egg parasitism\n• Attract lacewings with flowering plants',
      'Release beneficial insects',
      'Release during early morning',
      'Morning release recommended',
      'Long-term pest suppression',
      'Sustained pest control',
      'Release at pest onset',
      'Release when pests appear',

      // Cultural practices
      'Cultural Practices',
      'Farming Practices',
      'Agronomic Methods',
      'Field Management',
      'Trap cropping & intercropping', 'Companion planting', 'Mixed cropping',
      '• Plant marigold borders\n• Intercrop with coriander, fennel\n• Use mustard as trap crop',
      'Border plants and intercrops',
      'Plant at field borders',
      'Border planting',
      'Diverts pests from main crop',
      'Protects main crop',
      'Every season',
      'Each cropping season',

      // Physical controls
      'Physical Controls',
      'Mechanical Control',
      'Physical Barriers',
      'Manual Methods',
      'Traps and barriers', 'Physical traps', 'Barrier methods',
      '• Yellow sticky traps @ 12/ha\n• Light traps for night-flying moths\n• Bird perches @ 25/ha',
      'Various trap types',
      'Install before pest emergence',
      'Early installation',
      'Reduces pest population',
      'Lowers pest numbers',
      'Replace weekly',
      'Weekly replacement',

      // Method details icons
      '🔬 Preparation', 'Preparation', 'How to Prepare', 'Mixing Instructions',
      '🎯 Application', 'Application', 'How to Apply', 'Usage Method',
      '✅ Effectiveness', 'Effectiveness', 'Efficacy', 'Results',
      '📅 Frequency', 'Frequency', 'How Often', 'Application Schedule',

      // General terms
      'Symptoms', 'Signs', 'Indicators', 'Visual Symptoms',
      'Damage', 'Injury', 'Harm', 'Plant Damage',
      'Control', 'Management', 'Treatment', 'Solution',
      'Prevention', 'Preventive Care', 'Prophylaxis', 'Avoidance',
      'Monitoring', 'Scouting', 'Inspection', 'Surveillance',
      'Application', 'Spray', 'Treatment', 'Use',
      'Dosage', 'Rate', 'Concentration', 'Amount',
      'Safety', 'Precautions', 'Safety Measures', 'Protection',

      // Pest lifecycle
      'Egg', 'Eggs', 'Egg Stage', 'Oviposition',
      'Larva', 'Larvae', 'Caterpillar', 'Grub',
      'Pupa', 'Pupae', 'Cocoon', 'Chrysalis',
      'Adult', 'Mature', 'Imago', 'Fully Grown',

      // Damage types
      'Leaf damage', 'Leaf injury', 'Foliar damage',
      'Stem damage', 'Stem borer', 'Stem injury',
      'Root damage', 'Root injury', 'Underground damage',
      'Fruit damage', 'Fruit injury', 'Produce damage',
      'Flower damage', 'Bud damage', 'Bloom injury',

      // Control methods
      'Chemical control', 'Pesticide', 'Insecticide', 'Fungicide',
      'Organic control', 'Natural control', 'Bio-pesticide',
      'Cultural control', 'Agronomic control', 'Field practices',
      'Biological control', 'Natural enemies', 'Predators',
      'Physical control', 'Mechanical control', 'Manual removal',
      'Integrated control', 'IPM', 'Integrated Pest Management',

      // Common actions
      'Spray', 'Apply', 'Use', 'Treat',
      'Monitor', 'Check', 'Inspect', 'Scout',
      'Remove', 'Eliminate', 'Destroy', 'Discard',
      'Install', 'Set up', 'Place', 'Deploy',
      'Release', 'Introduce', 'Add', 'Deploy',
      'Plant', 'Sow', 'Grow', 'Cultivate',

      // Time periods
      'Daily', 'Every day', 'Each day', 'Per day',
      'Weekly', 'Every week', 'Each week', 'Per week',
      'Bi-weekly', 'Every two weeks', 'Fortnightly',
      'Monthly', 'Every month', 'Each month', 'Per month',
      'Seasonal', 'Each season', 'Per season', 'Seasonally',
      'Annual', 'Yearly', 'Each year', 'Per year',

      // Weather terms
      'Temperature', 'Heat', 'Warmth', 'Thermal',
      'Humidity', 'Moisture', 'Relative humidity', 'Dampness',
      'Rainfall', 'Rain', 'Precipitation', 'Shower',
      'Wind', 'Breeze', 'Air movement', 'Gust',
      'Sunlight', 'Sun', 'Solar radiation', 'Light',

      // Common phrases
      'Yes', 'No', 'OK', 'Cancel', 'Confirm',
      'Save', 'Delete', 'Edit', 'Update', 'Add',
      'Remove', 'Clear', 'Reset', 'Undo',
      'Next', 'Previous', 'Continue', 'Skip',
      'Done', 'Finish', 'Complete', 'Submit',
      'Back', 'Return', 'Go Back', 'Exit',
      'Refresh', 'Reload', 'Update', 'Sync',
    ]);
    debugPrint('✅ Pest Forecasting Screen: All translations preloaded');
  }

  @override
  void dispose() {
    _tabController.dispose();
    _flutterTts.stop();
    super.dispose();
  }

  Future<void> _initializeTts() async {
    try {
      await _flutterTts.setLanguage("en-US");
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      _flutterTts.setCompletionHandler(() {
        if (mounted) {
          setState(() => _isSpeaking = false);
        }
      });

      _flutterTts.setErrorHandler((msg) {
        if (mounted) {
          setState(() => _isSpeaking = false);
        }
      });
    } catch (e) {
      developer.log('Error initializing TTS: $e');
    }
  }

  Future<void> _loadUserProfile() async {
    try {
      final profileJson = await LocalStore.loadProfile();
      if (profileJson != null) {
        final profile = UserProfile.fromJson(profileJson);
        setState(() {
          _location = '${profile.village}, ${profile.district}';
        });
      }
    } catch (e) {
      developer.log('Error loading profile: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Row(
          children: [
            const Icon(Icons.bug_report, color: Colors.orange),
            const SizedBox(width: 8),
            Text(tr('Smart Pest Management')),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => _showHistoryDialog(),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showInfoDialog(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: [
            Tab(icon: const Icon(Icons.camera_alt), text: tr('AI Detection')),
            Tab(icon: const Icon(Icons.dashboard), text: tr('Dashboard')),
            Tab(icon: const Icon(Icons.healing), text: tr('Treatment')),
            Tab(icon: const Icon(Icons.calendar_month), text: tr('Prevention')),
            Tab(icon: const Icon(Icons.eco), text: tr('Organic')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _AIDetectionTab(location: _location),
          _DashboardTab(location: _location),
          _TreatmentGuideTab(),
          _PreventionCalendarTab(),
          _OrganicControlTab(),
        ],
      ),
    );
  }

  void _showHistoryDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.history, color: Colors.orange),
            const SizedBox(width: 8),
            Text(tr('Detection History')),
          ],
        ),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr('View your past pest detections and treatments here.')),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Close')),
          ),
        ],
      ),
    );
  }

  void _showInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.info, color: Colors.blue),
            const SizedBox(width: 8),
            Text(tr('How to Use')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('1. AI Detection'),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tr(
                  'Take photos of affected plants for instant pest identification.',
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tr('2. Dashboard'),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(tr('Monitor pest risk levels and get alerts.')),
              const SizedBox(height: 12),
              Text(
                tr('3. Treatment Guide'),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(tr('Get treatment recommendations for common pests.')),
              const SizedBox(height: 12),
              Text(
                tr('4. Prevention Calendar'),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(tr('Follow seasonal pest prevention schedule.')),
              const SizedBox(height: 12),
              Text(
                tr('5. Organic Control'),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(tr('Learn natural pest control methods.')),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Got it!')),
          ),
        ],
      ),
    );
  }
}

// ————————————————————————————————————————————————
// Tab 1: AI-Powered Pest Detection
// ————————————————————————————————————————————————

class _AIDetectionTab extends StatefulWidget {
  final String location;

  const _AIDetectionTab({required this.location});

  @override
  State<_AIDetectionTab> createState() => _AIDetectionTabState();
}

class _AIDetectionTabState extends State<_AIDetectionTab>
    with TranslationMixin {
  bool _isAnalyzing = false;
  String? _analysisResult;
  String? _imagePath;

  Future<void> _takePestPhoto() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _imagePath = image.path;
          _isAnalyzing = true;
          _analysisResult = null;
        });

        await _analyzePestImage();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${tr('Error taking photo:')} $e')),
        );
      }
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _imagePath = image.path;
          _isAnalyzing = true;
          _analysisResult = null;
        });

        await _analyzePestImage();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${tr('Error picking image:')} $e')),
        );
      }
    }
  }

  Future<void> _analyzePestImage() async {
    try {
      if (_imagePath == null) {
        setState(() {
          _isAnalyzing = false;
          _analysisResult =
              '❌ No image selected. Please take or select a photo first.';
        });
        return;
      }

      final geminiService = GeminiService();

      // Load and set user language
      try {
        final prefs = await SharedPreferences.getInstance();
        final languageCode = prefs.getString('selected_language') ?? 'en';
        geminiService.setLanguage(languageCode);
        debugPrint(
          '🌐 PEST FORECASTING: GeminiService language set to: $languageCode',
        );
      } catch (e) {
        debugPrint('⚠️ PEST FORECASTING: Failed to set language: $e');
      }

      final imageFile = File(_imagePath!);

      final prompt =
          '''
You are an expert agricultural entomologist and plant pathologist. Analyze this plant image for pest and disease identification.

Location: ${widget.location}

Provide analysis in this format:

🔍 IDENTIFICATION:
- Pest/Disease Name: [Common and scientific name]
- Severity Level: [Low/Medium/High/Critical]
- Affected Plant Part: [Leaves/Stems/Fruits/Roots]

📊 DAMAGE ASSESSMENT:
- Current Stage: [Early/Moderate/Advanced]
- Expected Damage: [Estimated yield loss %]
- Spread Risk: [Low/Medium/High]

⚠️ SYMPTOMS OBSERVED:
[List visible symptoms: spots, holes, discoloration, wilting, etc.]

💊 IMMEDIATE TREATMENT:
1. [First action - within 24 hours]
2. [Second action - within 3 days]
3. [Follow-up action - within 1 week]

🛡️ CHEMICAL CONTROL (if needed):
- Recommended Pesticide: [Name and dosage]
- Application Method: [Spray/Dust/Soil treatment]
- Safety Period: [Days before harvest]
- Precautions: [Safety measures]

🌱 ORGANIC ALTERNATIVES:
1. [Natural remedy 1]
2. [Natural remedy 2]
3. [Natural remedy 3]

🔄 PREVENTION FOR FUTURE:
- [Preventive measure 1]
- [Preventive measure 2]
- [Preventive measure 3]

📅 MONITORING SCHEDULE:
- Check plants every [X] days
- Watch for [specific signs]
- Expected recovery time: [X] weeks

Keep response practical and actionable for Indian farmers.
''';

      final response = await geminiService.analyzeImageWithQuery(
        imageFile,
        prompt,
      );
      final cleanedResponse = _cleanMarkdownFormatting(response);

      setState(() {
        _analysisResult = cleanedResponse;
        _isAnalyzing = false;
      });

      // Save to history
      await _saveToHistory(cleanedResponse);
    } catch (e) {
      setState(() {
        _isAnalyzing = false;
        _analysisResult = '❌ Error analyzing image: $e\n\nPlease try again.';
      });
    }
  }

  Future<void> _saveToHistory(String analysis) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('pest_detections')
            .doc(user.uid)
            .collection('detections')
            .add({
              'type': 'AI Detection',
              'result': analysis,
              'imagePath': _imagePath,
              'location': widget.location,
              'timestamp': FieldValue.serverTimestamp(),
            });
      }
    } catch (e) {
      developer.log('Error saving to history: $e');
    }
  }

  String _cleanMarkdownFormatting(String text) {
    // Remove markdown formatting symbols for better readability
    String cleaned = text;

    // Remove bold markers
    cleaned = cleaned.replaceAll(RegExp(r'\*\*([^*]+)\*\*'), r'$1');

    // Remove italic markers
    cleaned = cleaned.replaceAll(RegExp(r'\*([^*]+)\*'), r'$1');

    // Remove header markers
    cleaned = cleaned.replaceAll(RegExp(r'^#{1,6}\s+', multiLine: true), '');

    // Remove code block markers
    cleaned = cleaned.replaceAll(RegExp(r'```[^\n]*\n'), '');
    cleaned = cleaned.replaceAll('```', '');

    // Remove inline code markers
    cleaned = cleaned.replaceAll(RegExp(r'`([^`]+)`'), r'$1');

    // Remove horizontal rules
    cleaned = cleaned.replaceAll(RegExp(r'^---+$', multiLine: true), '');
    cleaned = cleaned.replaceAll(RegExp(r'^\*\*\*+$', multiLine: true), '');

    // Replace bullet points with simple dash
    cleaned = cleaned.replaceAll(
      RegExp(r'^[\*\-\+]\s+', multiLine: true),
      '- ',
    );

    // Clean up multiple blank lines
    cleaned = cleaned.replaceAll(RegExp(r'\n{3,}'), '\n\n');

    return cleaned.trim();
  }

  Future<void> _speakAnalysis(String text) async {
    final parentState = context
        .findAncestorStateOfType<_PestForecastingScreenState>();
    if (parentState == null) return;

    if (parentState._isSpeaking) {
      await parentState._flutterTts.stop();
      parentState.setState(() => parentState._isSpeaking = false);
      return;
    }

    parentState.setState(() => parentState._isSpeaking = true);

    try {
      // Clean the text for better speech
      final cleanedText = _cleanMarkdownFormatting(text);

      // Remove emojis for speech (they don't sound good)
      final speechText = cleanedText.replaceAll(
        RegExp(
          r'[\u{1F300}-\u{1F9FF}]|[\u{2600}-\u{26FF}]|[\u{2700}-\u{27BF}]',
          unicode: true,
        ),
        '',
      );

      await parentState._flutterTts.speak(speechText);
    } catch (e) {
      parentState.setState(() => parentState._isSpeaking = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${tr('Failed to speak:')} $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hero Card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF6B35), Color(0xFFFF8C42)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.orange.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                const Icon(Icons.camera_enhance, size: 48, color: Colors.white),
                const SizedBox(height: 12),
                Text(
                  tr('AI-Powered Pest Detection'),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    'Instant pest identification with treatment recommendations',
                  ),
                  style: const TextStyle(fontSize: 14, color: Colors.white70),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      tr('95% Accuracy'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Icon(Icons.speed, color: Colors.white, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      tr('Instant Results'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isAnalyzing ? null : _takePestPhoto,
                  icon: const Icon(Icons.camera_alt),
                  label: Text(tr('Take Photo')),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isAnalyzing ? null : _pickFromGallery,
                  icon: const Icon(Icons.photo_library),
                  label: Text(tr('Gallery')),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Image Preview
          if (_imagePath != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(_imagePath!),
                height: 300,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),

          if (_imagePath != null) const SizedBox(height: 24),

          // Analysis Progress
          if (_isAnalyzing)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(
                      tr('Analyzing image...'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr('AI is identifying pests and diseases'),
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            ),

          // Analysis Results
          if (_analysisResult != null && !_isAnalyzing)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.assessment, color: Colors.green),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tr('Analysis Results'),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Builder(
                          builder: (context) {
                            final parentState = context
                                .findAncestorStateOfType<
                                  _PestForecastingScreenState
                                >();
                            final isSpeaking =
                                parentState?._isSpeaking ?? false;

                            return IconButton(
                              icon: Icon(
                                isSpeaking
                                    ? Icons.stop_circle
                                    : Icons.volume_up,
                                color: isSpeaking ? Colors.red : Colors.blue,
                              ),
                              onPressed: () => _speakAnalysis(_analysisResult!),
                              tooltip: isSpeaking
                                  ? tr('Stop reading')
                                  : tr('Read analysis aloud'),
                            );
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.download),
                          onPressed: () {
                            // Save report
                          },
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    SelectableText(
                      _analysisResult!,
                      style: const TextStyle(fontSize: 14, height: 1.6),
                    ),
                  ],
                ),
              ),
            ),

          // How It Works
          if (_analysisResult == null && !_isAnalyzing) ...[
            const SizedBox(height: 24),
            Text(
              tr('How It Works'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _HowItWorksStep(
              number: '1',
              title: tr('Capture Image'),
              description: tr('Take a clear photo of the affected plant parts'),
            ),
            _HowItWorksStep(
              number: '2',
              title: tr('AI Analysis'),
              description: tr(
                'Our AI identifies pests, diseases, and damage severity',
              ),
            ),
            _HowItWorksStep(
              number: '3',
              title: tr('Get Treatment'),
              description: tr(
                'Receive instant treatment and prevention recommendations',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HowItWorksStep extends StatelessWidget {
  final String number;
  final String title;
  final String description;

  const _HowItWorksStep({
    required this.number,
    required this.title,
    required this.description,
  });

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: Colors.orange,
            child: Text(number, style: const TextStyle(color: Colors.white)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ————————————————————————————————————————————————
// Tab 2: Dashboard
// ————————————————————————————————————————————————

class _DashboardTab extends StatefulWidget {
  final String location;

  const _DashboardTab({required this.location});

  @override
  State<_DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<_DashboardTab> with TranslationMixin {
  bool _isLoading = true;
  bool _isLoadingPests = true;
  WeatherBundle? _weather;
  final Map<String, dynamic> _stats = {
    'detections': 0,
    'alerts': 0,
    'treatments': 0,
    'thisWeek': 0,
  };
  double _riskLevel = 0.0;
  String _riskLabel = 'LOW';
  Color _riskColor = const Color(0xFF4CAF50);
  List<Map<String, dynamic>> _aiPestForecasts = [];
  String _pestForecastError = '';

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);

    try {
      // Load weather data
      final profileJson = await LocalStore.loadProfile();
      double lat = 12.9716; // Default: Bangalore
      double lon = 77.5946;

      if (profileJson != null) {
        if (profileJson['lat'] != null && profileJson['lon'] != null) {
          lat = profileJson['lat'] as double;
          lon = profileJson['lon'] as double;
        }
      }

      final weather = await WeatherFacade.fetchSmart(lat: lat, lon: lon);

      // Load detection stats from Firebase
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final snapshot = await FirebaseFirestore.instance
            .collection('pest_detections')
            .doc(user.uid)
            .collection('detections')
            .get();

        final now = DateTime.now();
        final weekAgo = now.subtract(const Duration(days: 7));

        final detections = snapshot.docs;
        final thisWeek = detections.where((doc) {
          final timestamp = (doc.data()['timestamp'] as Timestamp?)?.toDate();
          return timestamp != null && timestamp.isAfter(weekAgo);
        }).length;

        setState(() {
          _stats['detections'] = detections.length;
          _stats['thisWeek'] = thisWeek;
        });
      }

      // Calculate pest risk based on weather
      final riskData = _calculatePestRisk(weather);

      if (!mounted) return;
      setState(() {
        _weather = weather;
        _riskLevel = riskData['level'];
        _riskLabel = riskData['label'];
        _riskColor = riskData['color'];
        _isLoading = false;
      });

      // Load AI pest forecasts after weather is available
      await _loadAIPestForecasts();
    } catch (e) {
      developer.log('Error loading dashboard data: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Map<String, dynamic> _calculatePestRisk(WeatherBundle weather) {
    // Use current weather (first hourly entry)
    final current = weather.hourly.isNotEmpty ? weather.hourly.first : null;
    if (current == null) {
      return {
        'level': 0.5,
        'label': 'MEDIUM',
        'color': const Color(0xFFFF9800),
      };
    }

    final temp = current.temperatureC;
    final humidity = current.humidityPct;
    final wind = current.windKmh;
    final rain = current.precipitationMm;

    int score = 0;

    // Temperature factors
    if (temp > 30) score += 2;
    if (temp > 35) score += 1;

    // Humidity factors (high humidity = more pests)
    if (humidity > 70) score += 2;
    if (humidity > 85) score += 1;

    // Wind factors (low wind = more pests)
    if (wind < 5) score += 1;

    // Rain factors (recent rain = more pests)
    if (rain > 0) score += 2;

    double level;
    String label;
    Color color;

    if (score >= 6) {
      level = 0.85;
      label = tr('HIGH');
      color = const Color(0xFFFF6B6B);
    } else if (score >= 4) {
      level = 0.65;
      label = tr('MEDIUM');
      color = const Color(0xFFFF9800);
    } else {
      level = 0.35;
      label = tr('LOW');
      color = const Color(0xFF4CAF50);
    }

    return {'level': level, 'label': label, 'color': color};
  }

  Future<void> _loadAIPestForecasts() async {
    if (_weather == null || _weather!.hourly.isEmpty) {
      setState(() {
        _isLoadingPests = false;
        _pestForecastError = 'Weather data not available';
      });
      return;
    }

    setState(() => _isLoadingPests = true);

    try {
      final geminiService = GeminiService();

      // Load and set user language
      try {
        final prefs = await SharedPreferences.getInstance();
        final languageCode = prefs.getString('selected_language') ?? 'en';
        geminiService.setLanguage(languageCode);
        debugPrint(
          '🌐 PEST FORECASTING: GeminiService language set to: $languageCode',
        );
      } catch (e) {
        debugPrint('⚠️ PEST FORECASTING: Failed to set language: $e');
      }

      final current = _weather!.hourly.first;
      final month = DateTime.now().month;

      String season = 'Winter';
      if (month >= 6 && month <= 9) {
        season = 'Monsoon (Kharif)';
      } else if (month >= 3 && month <= 5) {
        season = 'Summer (Zaid)';
      } else {
        season = 'Winter (Rabi)';
      }

      final prompt =
          '''
You are an expert agricultural entomologist specializing in pest forecasting for Indian farmers.

Analyze current conditions and provide a real-time pest risk forecast:

Location: ${widget.location}
Current Season: $season
Month: ${DateTime.now().month}
Temperature: ${current.temperatureC.toStringAsFixed(1)}°C
Humidity: ${current.humidityPct.toInt()}%
Wind Speed: ${current.windKmh.toStringAsFixed(1)} km/h
Precipitation: ${current.precipitationMm} mm

Based on these REAL-TIME weather conditions and the current season in India, identify the TOP 5 most likely pest threats RIGHT NOW in this region.

Consider:
- Current temperature and humidity favor which pests?
- What pests are naturally active in this season?
- Wind and rain patterns affecting pest movement
- Common crops grown in this season

Provide your response in EXACTLY this format (one pest per line):

PEST_NAME | SEVERITY | AFFECTED_CROPS

Where:
- PEST_NAME: Common name of the pest
- SEVERITY: Either "High", "Medium", or "Low"
- AFFECTED_CROPS: 2-3 main crops affected (comma-separated)

Example format:
Fall Armyworm | High | Maize, Rice, Sorghum
Aphids | Medium | Tomato, Cotton, Wheat

Provide exactly 5 pests, one per line, no additional text or explanation.
''';

      developer.log('🌱 Requesting AI pest forecast...');
      final response = await geminiService.sendChatMessage(prompt);
      developer.log('✅ Received AI pest forecast');

      if (response.isEmpty ||
          response.contains('Sorry, I encountered an error')) {
        throw Exception('AI service error');
      }

      // Parse the response
      final List<Map<String, dynamic>> forecasts = [];
      final lines = response.trim().split('\n');

      for (final line in lines) {
        if (line.trim().isEmpty || !line.contains('|')) continue;

        final parts = line.split('|').map((e) => e.trim()).toList();
        if (parts.length != 3) continue;

        final severity = parts[1];
        Color color;
        if (severity.toLowerCase() == 'high') {
          color = Colors.red;
        } else if (severity.toLowerCase() == 'medium') {
          color = Colors.orange;
        } else {
          color = Colors.green;
        }

        forecasts.add({
          'name': parts[0],
          'severity': severity,
          'crop': parts[2],
          'color': color,
        });

        if (forecasts.length >= 5) break;
      }

      if (!mounted) return;

      if (forecasts.isEmpty) {
        throw Exception('No valid pest data received');
      }

      setState(() {
        _aiPestForecasts = forecasts;
        _isLoadingPests = false;
        _pestForecastError = '';
      });

      developer.log('✅ Loaded ${forecasts.length} AI pest forecasts');
    } catch (e) {
      developer.log('❌ Error loading AI pest forecasts: $e');

      if (!mounted) return;
      setState(() {
        _isLoadingPests = false;
        _pestForecastError = 'Failed to load pest forecast';
        // Fallback to basic seasonal data
        _aiPestForecasts = _getFallbackPests();
      });
    }
  }

  List<Map<String, dynamic>> _getFallbackPests() {
    // Fallback if AI fails
    final month = DateTime.now().month;
    if (month >= 6 && month <= 9) {
      return [
        {
          'name': 'Fall Armyworm',
          'severity': 'High',
          'crop': 'Maize, Rice',
          'color': Colors.red,
        },
        {
          'name': 'Leaf Folder',
          'severity': 'Medium',
          'crop': 'Rice, Wheat',
          'color': Colors.orange,
        },
      ];
    } else if (month >= 3 && month <= 5) {
      return [
        {
          'name': 'Aphids',
          'severity': 'High',
          'crop': 'Tomato, Cotton',
          'color': Colors.red,
        },
        {
          'name': 'Whitefly',
          'severity': 'High',
          'crop': 'Tomato, Chili',
          'color': Colors.red,
        },
      ];
    } else {
      return [
        {
          'name': 'Aphids',
          'severity': 'Medium',
          'crop': 'Wheat, Mustard',
          'color': Colors.orange,
        },
        {
          'name': 'Pod Borer',
          'severity': 'Medium',
          'crop': 'Chickpea, Pigeon pea',
          'color': Colors.orange,
        },
      ];
    }
  }

  String _getWeatherAlert() {
    if (_weather == null || _weather!.hourly.isEmpty) {
      return tr('Loading weather data...');
    }

    final current = _weather!.hourly.first;
    final humidity = current.humidityPct;
    final temp = current.temperatureC;
    final wind = current.windKmh;
    final rain = current.precipitationMm;

    if (humidity > 85 && temp > 25 && temp < 30) {
      return tr(
        'High humidity and warm temperature - Ideal for fungal diseases. Apply preventive fungicides.',
      );
    } else if (humidity > 85) {
      return tr(
        'Very high humidity increases pest and disease risk. Monitor crops closely.',
      );
    } else if (rain > 5) {
      return tr(
        'Recent heavy rain may increase pest activity. Inspect crops for damage.',
      );
    } else if (wind > 15) {
      return tr(
        'High winds detected. Delay pesticide application to avoid drift.',
      );
    } else if (temp > 35) {
      return tr(
        'Very high temperature may stress crops. Maintain adequate irrigation.',
      );
    } else if (humidity < 40 && wind < 5) {
      return tr(
        'Dry conditions with low wind - Good time for pesticide application.',
      );
    } else {
      return tr(
        'Weather conditions are favorable. Continue regular crop monitoring.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(tr('Loading real-time data...')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadDashboardData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Risk Alert Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_riskColor, _riskColor.withValues(alpha: 0.8)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Text(
                  tr('Current Pest Risk Level'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      height: 120,
                      width: 120,
                      child: CircularProgressIndicator(
                        value: _riskLevel,
                        strokeWidth: 12,
                        backgroundColor: Colors.white.withValues(alpha: 0.3),
                        valueColor: const AlwaysStoppedAnimation(Colors.white),
                      ),
                    ),
                    Column(
                      children: [
                        Text(
                          '${(_riskLevel * 100).toInt()}%',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          _riskLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  tr('Based on current weather conditions'),
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Quick Stats
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.bug_report,
                  label: tr('Detections'),
                  value: '${_stats['detections']}',
                  color: Colors.orange,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.warning,
                  label: tr('Alerts'),
                  value: _riskLabel == tr('HIGH')
                      ? '${_stats['detections']}'
                      : '0',
                  color: Colors.red,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.healing,
                  label: tr('Treatments'),
                  value: '${_stats['detections']}',
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.calendar_today,
                  label: tr('This Week'),
                  value: '${_stats['thisWeek']}',
                  color: Colors.blue,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // AI-Powered Pest Forecasts
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.psychology,
                        color: Colors.purple,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tr('AI Pest Forecast - Real-time'),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (_isLoadingPests)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Based on current weather conditions',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 12),
                  if (_isLoadingPests)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Analyzing weather patterns...',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  else if (_pestForecastError.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.warning,
                            color: Colors.amber,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Using seasonal forecast (AI unavailable)',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ..._aiPestForecasts.map(
                    (pest) => _PestItem(
                      name: pest['name'],
                      severity: pest['severity'],
                      crop: pest['crop'],
                      color: pest['color'],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Weather Impact
          if (_weather != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.wb_cloudy, color: Colors.blue),
                        const SizedBox(width: 8),
                        Text(
                          tr('Weather Impact'),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${tr('Temperature:')} ${_weather!.hourly.first.temperatureC.toStringAsFixed(1)}°C | '
                      '${tr('Humidity:')} ${_weather!.hourly.first.humidityPct.toInt()}% | '
                      '${tr('Wind:')} ${_weather!.hourly.first.windKmh.toStringAsFixed(1)} km/h',
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.amber),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, color: Colors.amber),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _getWeatherAlert(),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}

class _PestItem extends StatefulWidget {
  final String name;
  final String severity;
  final String crop;
  final Color color;

  const _PestItem({
    required this.name,
    required this.severity,
    required this.crop,
    required this.color,
  });

  @override
  State<_PestItem> createState() => _PestItemState();
}

class _PestItemState extends State<_PestItem> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 40,
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                Text(
                  '${tr('Severity:')} ${widget.severity} | ${tr('Affected:')} ${widget.crop}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ————————————————————————————————————————————————
// Tab 3: Treatment Guide
// ————————————————————————————————————————————————

class _TreatmentGuideTab extends StatefulWidget {
  const _TreatmentGuideTab();

  @override
  State<_TreatmentGuideTab> createState() => _TreatmentGuideTabState();
}

class _TreatmentGuideTabState extends State<_TreatmentGuideTab>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          tr('Common Pest Treatments'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        _TreatmentCard(
          pest: tr('Aphids'),
          symptoms: tr('Curled leaves, sticky honeydew, stunted growth'),
          chemicalTreatment: tr('Imidacloprid 17.8% SL @ 0.3 ml/liter'),
          organicTreatment: tr('Neem oil spray @ 5 ml/liter'),
          preventiveMeasures: tr('Yellow sticky traps, remove affected parts'),
          icon: Icons.bug_report,
          color: Colors.red,
        ),
        const SizedBox(height: 12),
        _TreatmentCard(
          pest: tr('Whitefly'),
          symptoms: tr('Yellow leaves, sooty mold, premature leaf drop'),
          chemicalTreatment: tr('Thiamethoxam 25% WG @ 0.2 gm/liter'),
          organicTreatment: tr('Garlic-chili spray, neem cake'),
          preventiveMeasures: tr('Use sticky traps, maintain field hygiene'),
          icon: Icons.pest_control,
          color: Colors.orange,
        ),
        const SizedBox(height: 12),
        _TreatmentCard(
          pest: tr('Fall Armyworm'),
          symptoms: tr('Holes in leaves, frass presence, damaged fruits'),
          chemicalTreatment: tr('Chlorantraniliprole 18.5% SC @ 0.3 ml/liter'),
          organicTreatment: tr('Bt spray, bird perches, hand picking'),
          preventiveMeasures: tr('Early sowing, pheromone traps'),
          icon: Icons.coronavirus,
          color: Colors.brown,
        ),
        const SizedBox(height: 12),
        _TreatmentCard(
          pest: tr('Late Blight'),
          symptoms: tr('Water-soaked lesions, white mold, rapid spread'),
          chemicalTreatment: tr('Mancozeb 75% WP @ 2.5 gm/liter'),
          organicTreatment: tr('Bordeaux mixture, proper drainage'),
          preventiveMeasures: tr(
            'Remove infected plants, avoid overhead irrigation',
          ),
          icon: Icons.water_damage,
          color: Colors.purple,
        ),
      ],
    );
  }
}

class _TreatmentCard extends StatefulWidget {
  final String pest;
  final String symptoms;
  final String chemicalTreatment;
  final String organicTreatment;
  final String preventiveMeasures;
  final IconData icon;
  final Color color;

  const _TreatmentCard({
    required this.pest,
    required this.symptoms,
    required this.chemicalTreatment,
    required this.organicTreatment,
    required this.preventiveMeasures,
    required this.icon,
    required this.color,
  });

  @override
  State<_TreatmentCard> createState() => _TreatmentCardState();
}

class _TreatmentCardState extends State<_TreatmentCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: widget.color.withValues(alpha: 0.2),
          child: Icon(widget.icon, color: widget.color),
        ),
        title: Text(
          widget.pest,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(widget.symptoms),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TreatmentSection(
                  title: tr('💊 Chemical Treatment'),
                  content: widget.chemicalTreatment,
                ),
                const SizedBox(height: 12),
                _TreatmentSection(
                  title: tr('🌱 Organic Treatment'),
                  content: widget.organicTreatment,
                ),
                const SizedBox(height: 12),
                _TreatmentSection(
                  title: tr('🛡️ Preventive Measures'),
                  content: widget.preventiveMeasures,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TreatmentSection extends StatelessWidget {
  final String title;
  final String content;

  const _TreatmentSection({required this.title, required this.content});

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 4),
        Text(content, style: const TextStyle(fontSize: 13)),
      ],
    );
  }
}

// ————————————————————————————————————————————————
// Tab 4: Prevention Calendar
// ————————————————————————————————————————————————

class _PreventionCalendarTab extends StatefulWidget {
  const _PreventionCalendarTab();

  @override
  State<_PreventionCalendarTab> createState() => _PreventionCalendarTabState();
}

class _PreventionCalendarTabState extends State<_PreventionCalendarTab>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          tr('Seasonal Pest Prevention Schedule'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        _SeasonCard(
          season: tr('January - March (Rabi Season)'),
          color: const Color(0xFFE3F2FD),
          activities: [
            tr('Install yellow sticky traps for whitefly monitoring'),
            tr('Apply neem cake @ 200 kg/ha before sowing'),
            tr('Deep plowing to expose hibernating pests'),
            tr('Remove crop residues to reduce pest breeding'),
          ],
        ),
        const SizedBox(height: 12),
        _SeasonCard(
          season: tr('April - June (Summer)'),
          color: const Color(0xFFFFF3E0),
          activities: [
            tr('Deep summer plowing to kill soil pests'),
            tr('Clean field borders and remove weeds'),
            tr('Store seeds with neem leaves'),
            tr('Set up light traps for moth monitoring'),
          ],
        ),
        const SizedBox(height: 12),
        _SeasonCard(
          season: tr('July - September (Kharif/Monsoon)'),
          color: const Color(0xFFE8F5E9),
          activities: [
            tr('Install pheromone traps @ 12/ha'),
            tr('Weekly scouting for pest eggs and larvae'),
            tr('Apply Bt spray for caterpillar control'),
            tr('Maintain proper drainage to reduce diseases'),
          ],
        ),
        const SizedBox(height: 12),
        _SeasonCard(
          season: tr('October - December (Post-Monsoon)'),
          color: const Color(0xFFFCE4EC),
          activities: [
            tr('Harvest crop residues immediately'),
            tr('Spray Bordeaux mixture for disease prevention'),
            tr('Set up bird perches @ 25/ha'),
            tr('Apply organic mulch to suppress weeds'),
          ],
        ),
      ],
    );
  }
}

class _SeasonCard extends StatelessWidget {
  final String season;
  final Color color;
  final List<String> activities;

  const _SeasonCard({
    required this.season,
    required this.color,
    required this.activities,
  });

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              season,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 20),
            ...activities.map(
              (activity) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      size: 20,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(activity)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ————————————————————————————————————————————————
// Tab 5: Organic Pest Control
// ————————————————————————————————————————————————

class _OrganicControlTab extends StatefulWidget {
  const _OrganicControlTab();

  @override
  State<_OrganicControlTab> createState() => _OrganicControlTabState();
}

class _OrganicControlTabState extends State<_OrganicControlTab>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          tr('Natural Pest Control Methods'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        _OrganicMethodCard(
          title: tr('Neem-Based Solutions'),
          icon: Icons.local_florist,
          color: Colors.green,
          method: tr('Neem oil spray'),
          preparation: tr(
            '• Mix 5 ml neem oil + 1 ml liquid soap per liter\n• Shake well before use',
          ),
          application: tr(
            'Spray early morning or evening on both sides of leaves',
          ),
          effectiveness: tr('Effective against aphids, whitefly, mites'),
          frequency: tr('Apply every 7-10 days'),
        ),
        const SizedBox(height: 12),
        _OrganicMethodCard(
          title: tr('Botanical Extracts'),
          icon: Icons.eco,
          color: Colors.teal,
          method: tr('Garlic-Chili spray'),
          preparation: tr(
            '• Crush 100g garlic + 100g green chili\n• Soak in 1 liter water overnight\n• Strain and dilute 1:10',
          ),
          application: tr('Spray directly on pests'),
          effectiveness: tr('Repels aphids, caterpillars, beetles'),
          frequency: tr('Weekly application'),
        ),
        const SizedBox(height: 12),
        _OrganicMethodCard(
          title: tr('Biological Control'),
          icon: Icons.pets,
          color: Colors.orange,
          method: tr('Beneficial insects'),
          preparation: tr(
            '• Introduce ladybugs for aphid control\n• Use Trichogramma wasps for egg parasitism\n• Attract lacewings with flowering plants',
          ),
          application: tr('Release during early morning'),
          effectiveness: tr('Long-term pest suppression'),
          frequency: tr('Release at pest onset'),
        ),
        const SizedBox(height: 12),
        _OrganicMethodCard(
          title: tr('Cultural Practices'),
          icon: Icons.agriculture,
          color: Colors.brown,
          method: tr('Trap cropping & intercropping'),
          preparation: tr(
            '• Plant marigold borders\n• Intercrop with coriander, fennel\n• Use mustard as trap crop',
          ),
          application: tr('Plant at field borders'),
          effectiveness: tr('Diverts pests from main crop'),
          frequency: tr('Every season'),
        ),
        const SizedBox(height: 12),
        _OrganicMethodCard(
          title: tr('Physical Controls'),
          icon: Icons.catching_pokemon,
          color: Colors.purple,
          method: tr('Traps and barriers'),
          preparation: tr(
            '• Yellow sticky traps @ 12/ha\n• Light traps for night-flying moths\n• Bird perches @ 25/ha',
          ),
          application: tr('Install before pest emergence'),
          effectiveness: tr('Reduces pest population'),
          frequency: tr('Replace weekly'),
        ),
      ],
    );
  }
}

class _OrganicMethodCard extends StatefulWidget {
  final String title;
  final IconData icon;
  final Color color;
  final String method;
  final String preparation;
  final String application;
  final String effectiveness;
  final String frequency;

  const _OrganicMethodCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.method,
    required this.preparation,
    required this.application,
    required this.effectiveness,
    required this.frequency,
  });

  @override
  State<_OrganicMethodCard> createState() => _OrganicMethodCardState();
}

class _OrganicMethodCardState extends State<_OrganicMethodCard>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: widget.color.withValues(alpha: 0.2),
          child: Icon(widget.icon, color: widget.color),
        ),
        title: Text(
          widget.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(widget.method),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MethodDetail(
                  title: tr('🔬 Preparation'),
                  content: widget.preparation,
                ),
                const SizedBox(height: 12),
                _MethodDetail(
                  title: tr('🎯 Application'),
                  content: widget.application,
                ),
                const SizedBox(height: 12),
                _MethodDetail(
                  title: tr('✅ Effectiveness'),
                  content: widget.effectiveness,
                ),
                const SizedBox(height: 12),
                _MethodDetail(
                  title: tr('📅 Frequency'),
                  content: widget.frequency,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MethodDetail extends StatelessWidget {
  final String title;
  final String content;

  const _MethodDetail({required this.title, required this.content});

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 4),
        Text(content, style: const TextStyle(fontSize: 13)),
      ],
    );
  }
}
