// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import '/services/weather/weather_facade.dart';
import '/services/weather/models.dart';
import '/app/local_store.dart';
import '/services/translation/translation_mixin.dart';

class PestsDiseasesAlertsScreen extends StatefulWidget {
  const PestsDiseasesAlertsScreen({super.key});

  @override
  State<PestsDiseasesAlertsScreen> createState() =>
      _PestsDiseasesAlertsScreenState();
}

class _PestsDiseasesAlertsScreenState extends State<PestsDiseasesAlertsScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  late TabController _tabController;

  WeatherBundle? _weatherData;
  String _selectedCrop = 'Rice';
  String _selectedPestGuide = '';

  final Map<String, List<String>> _cropPests = {
    'Rice': [
      'Brown Planthopper',
      'Stem Borer',
      'Leaf Folder',
      'Blast Disease',
      'Bacterial Blight',
    ],
    'Wheat': ['Aphids', 'Rust', 'Smut', 'Karnal Bunt', 'Termites'],
    'Cotton': ['Bollworm', 'Whitefly', 'Jassids', 'Aphids', 'Red Cotton Bug'],
    'Maize': [
      'Fall Armyworm',
      'Stem Borer',
      'Cutworm',
      'Aphids',
      'Downy Mildew',
    ],
    'Sugarcane': [
      'Early Shoot Borer',
      'Pyrilla',
      'Whitefly',
      'Red Rot',
      'Smut',
    ],
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _fetchWeatherData();
    _preloadPestsDiseasesAlertsTranslations();
  }

  void _preloadPestsDiseasesAlertsTranslations() {
    preloadTranslations([
      // Screen title & main tabs
      'Pest & Disease Management',
      'Pest Management',
      'Disease Control',
      'Crop Protection',
      'Active Alerts', 'Current Alerts', 'Risk Alerts', 'Warnings',
      'Pest Library', 'Pest Database', 'Pest Guide', 'Pest Information',
      'Treatment Guide',
      'Treatment Options',
      'Control Methods',
      'Management Guide',
      'Prevention', 'Prevention Tips', 'Preventive Measures', 'Precautions',

      // Tab 1: Active Alerts - Risk Assessment
      'Current Risk Level', 'Risk Level', 'Threat Level', 'Alert Status',
      'Temperature', 'Temp', 'Heat', 'Thermal Conditions',
      'Humidity', 'Moisture', 'Relative Humidity', 'RH',
      'Wind', 'Wind Speed', 'Air Movement', 'Breeze',
      'No active weather alerts. Conditions are favorable.',
      'Weather is good for crop health',
      'Favorable weather conditions',

      // Weather-based alerts
      'Weather-Based Alerts',
      'Climate Alerts',
      'Weather Warnings',
      'Meteorological Alerts',
      'Seasonal Alerts', 'Season Warnings', 'Seasonal Risks', 'Periodic Alerts',
      'Quick Actions', 'Actions', 'Quick Links', 'Shortcuts',

      // Risk levels
      'High risk conditions detected. Immediate monitoring recommended.',
      'Critical risk - monitor crops immediately',
      'High risk alert - take action now',
      'Moderate risk. Regular field scouting advised.',
      'Medium risk - regular monitoring needed',
      'Moderate conditions - stay vigilant',
      'Low risk. Continue routine monitoring.',
      'Low risk - maintain regular checks',
      'Minimal risk - routine monitoring sufficient',

      // Weather conditions
      'Weather Data Loading', 'Loading Weather', 'Fetching Data', 'Please Wait',
      'Fetching weather information for your location...',
      'Getting weather data for your area',
      'Loading meteorological information',

      // Weather alerts
      'High Humidity Alert',
      'Humidity Warning',
      'Moisture Alert',
      'Dampness Warning',
      'Humidity above 85%. Increased risk of fungal diseases like blast and sheath blight.',
      'Very high humidity - fungal disease risk',
      'Excessive moisture increases disease risk',

      'Heavy Rain Expected',
      'Rain Alert',
      'Rainfall Warning',
      'Precipitation Alert',
      'Significant rainfall expected in next 24 hours. Delay pesticide application.',
      'Heavy rain forecast - postpone spraying',
      'Rain coming - avoid pesticide use',

      'High Temperature', 'Heat Alert', 'Temperature Warning', 'Hot Weather',
      'Temperature above 35°C. Thrips and mites activity may increase.',
      'Very hot - pest activity may rise',
      'High heat increases pest reproduction',

      'Windy Conditions', 'Wind Alert', 'Strong Winds', 'Breezy Weather',
      'High wind speed. Not ideal for pesticide spraying.',
      'Too windy for spraying pesticides',
      'Wind conditions unfavorable for application',

      'Favorable Conditions',
      'Good Weather',
      'Ideal Conditions',
      'Perfect Weather',
      'Weather conditions are currently favorable for crop health.',
      'Weather is good for farming',
      'Conditions support crop growth',

      // Seasonal warnings
      'Peak season for stem borer. Monitor for dead hearts and egg masses.',
      'Stem borer season - check for damage',
      'Monsoon season increases BPH risk. Check for hopper burn symptoms.',
      'Brown planthopper risk high in monsoon',
      'Favorable conditions for leaf folder. Inspect folded leaves regularly.',
      'Leaf folder active - check leaves',
      'Winter season favorable for aphids. Monitor young plants closely.',
      'Aphid season - watch young plants',
      'Secondary peak for stem borer. Continue monitoring.',
      'Second wave of stem borer possible',
      'Summer heat can increase thrips population. Check leaf undersides.',
      'Thrips active in summer heat',
      'Dry conditions may favor mite buildup. Maintain field hygiene.',
      'Mites thrive in dry weather',

      // Tab 2: Pest Library - Crop Selection
      'Select Your Crop', 'Choose Crop', 'Pick Your Crop', 'Crop Selection',
      'Common Pests & Diseases in ',
      'Pests in ',
      'Major Pests of ',
      'Diseases affecting ',
      'Tap to view detailed information',
      'Click for details',
      'Touch for info',
      'View details',
      'View Treatment Options',
      'Treatment Info',
      'Control Methods',
      'See Treatments',

      // Crops
      'Rice', 'Paddy', 'Dhan',
      'Wheat', 'Gehun',
      'Cotton', 'Kapas',
      'Maize', 'Corn', 'Makka',
      'Sugarcane', 'Ganna', 'Ikshu',

      // Common pests
      'Brown Planthopper', 'BPH', 'Brown Plant Hopper', 'Hopper',
      'Stem Borer', 'Yellow Stem Borer', 'Borer',
      'Leaf Folder', 'Rice Leaf Folder', 'Folder',
      'Blast Disease', 'Rice Blast', 'Blast',
      'Bacterial Blight', 'Bacterial Disease', 'Blight',
      'Aphids', 'Plant Lice', 'Aphid',
      'Rust', 'Leaf Rust', 'Stem Rust',
      'Smut', 'Loose Smut', 'Covered Smut',
      'Karnal Bunt', 'Partial Bunt', 'Wheat Bunt',
      'Termites', 'White Ants', 'Termite',
      'Bollworm', 'Cotton Bollworm', 'American Bollworm',
      'Whitefly', 'White Fly', 'Bemisia',
      'Jassids', 'Leafhopper', 'Jassid',
      'Red Cotton Bug', 'Cotton Bug', 'Red Bug',
      'Fall Armyworm', 'Armyworm', 'FAW',
      'Cutworm', 'Cut Worm', 'Surface Caterpillar',
      'Downy Mildew', 'False Mildew', 'Downy Disease',
      'Early Shoot Borer', 'Shoot Borer', 'ESB',
      'Pyrilla', 'Sugarcane Pyrilla', 'Leaf Hopper',
      'Red Rot', 'Collar Rot', 'Red Disease',

      // Pest information sections
      'Identification', 'ID', 'How to Identify', 'Recognition',
      'Symptoms & Damage', 'Symptoms', 'Damage', 'Signs',
      'Peak Season', 'Season', 'When Active', 'Activity Period',
      'Economic Threshold', 'ETL', 'Threshold Level', 'Action Threshold',

      // Pest identification descriptions
      'Small brown insects (3-4mm) found on lower stem. Nymphs are greenish-white, adults have dark brown color.',
      'Tiny brown bugs on stem base',
      'Look for dead heart in early stage or white ear in later stages. Moth lays eggs on leaf blades.',
      'Dead heart or white ear symptoms',
      'Longitudinal leaf folding with white streaks. Small greenish caterpillars inside folded leaves.',
      'Folded leaves with caterpillars inside',
      'Small soft-bodied insects (1-2mm) in clusters on leaves and stems. Colors vary from green to black.',
      'Tiny soft insects in clusters',
      'Large caterpillars (30-40mm) feeding on bolls. Look for circular holes in bolls with entry/exit points.',
      'Large caterpillars with holes in cotton bolls',
      'Large caterpillars with distinctive inverted Y on head. Feed on leaves creating ragged holes.',
      'Caterpillars with Y-mark on head',
      'Visual inspection required for accurate identification.',
      'Check visually for accurate ID',

      // Pest symptoms
      'Yellowing and drying of plants (hopper burn). Stunted growth. Plants appear burnt from bottom.',
      'Hopper burn - plants look burnt',
      'Dead heart in vegetative stage, white ear in reproductive stage. Stem tunneling visible on splitting.',
      'Dead heart or white ear damage',
      'Longitudinal folding of leaves. White transparent patches on leaves. Reduced photosynthesis.',
      'Folded leaves with white patches',
      'Leaf curling and yellowing. Sticky honeydew secretion. Stunted plant growth. Transmits viral diseases.',
      'Curled yellow leaves with honeydew',
      'Damaged bolls with holes. Shedding of squares and bolls. Reduced yield and quality.',
      'Holes in bolls - yield loss',
      'Ragged holes in leaves. Defoliation in severe cases. Frass (caterpillar droppings) visible.',
      'Irregular holes and leaf loss',
      'Monitor for abnormal plant behavior.',
      'Watch for unusual plant signs',

      // Pest seasons
      'Peak during monsoon (July-September). Builds up in warm humid weather.',
      'Monsoon season peak',
      'All seasons but peaks in July-August and November-December.',
      'Year-round with two peaks',
      'Peak during vegetative stage (July-September). Favored by high humidity.',
      'Active in humid vegetative stage',
      'Winter and spring (November-March). Populations increase in cooler weather.',
      'Winter-spring season',
      'Peak during flowering and boll formation (August-October).',
      'Active during flowering',
      'Year-round but peaks in monsoon (June-September). Rapid multiplication in warm weather.',
      'Monsoon peak with year-round activity',
      'Monitor throughout growing season.',
      'Check throughout crop season',

      // Economic thresholds
      'ETL: 10-15 hoppers per hill. Monitor weekly during vulnerable stages.',
      '10-15 hoppers per hill',
      'ETL: 5% dead hearts or 2 egg masses per sq meter. Early action prevents damage.',
      '5% dead hearts or 2 egg masses/m²',
      'ETL: 1-2 fresh damaged leaves per hill. Monitor at tillering and flowering.',
      '1-2 damaged leaves per hill',
      'ETL: 50-60 aphids per plant or presence on 10% plants. Check young plants regularly.',
      '50-60 aphids per plant',
      'ETL: 8-10 larvae per 100 plants or 10% damaged squares/bolls. Critical at flowering.',
      '8-10 larvae per 100 plants',
      'ETL: 5% plants with fresh damage or 1 larva per 10 plants. Early detection crucial.',
      '5% plants damaged or 1 larva/10 plants',
      'Consult local agricultural expert for threshold levels.',
      'Ask local expert for ETL values',

      // Identification tips
      'Pest Identification Tips',
      'ID Tips',
      'Recognition Guide',
      'How to Identify',
      'Check the underside of leaves for eggs and larvae',
      'Look under leaves for eggs',
      'Look for feeding damage patterns on leaves and stems',
      'Check for feeding marks',
      'Observe plant wilting or discoloration',
      'Watch for wilting or color change',
      'Take photos for comparison with pest guides',
      'Take photos to compare',
      'Monitor at different times (morning, evening)',
      'Check morning and evening',
      'Use sticky traps for small flying insects',
      'Use traps for flying pests',

      // Scouting schedule
      'Field Scouting Schedule',
      'Scouting Plan',
      'Monitoring Schedule',
      'Inspection Timetable',
      'Seedling Stage', 'Seedling', 'Early Stage', 'Initial Stage',
      'Scout twice per week', '2 times per week', 'Twice weekly', '2x per week',
      'Vegetative Stage', 'Vegetative', 'Growing Stage', 'Growth Phase',
      'Scout 2-3 times per week', '2-3 times weekly', '2-3x per week',
      'Flowering Stage', 'Flowering', 'Bloom Stage', 'Blossom Phase',
      'Scout daily (critical period)',
      'Daily monitoring',
      'Check daily',
      'Every day',
      'Grain Filling', 'Grain Fill', 'Grain Development', 'Maturation',
      'Scout 3 times per week',
      '3 times weekly',
      '3x per week',
      'Thrice weekly',
      'Best time: Early morning (6-9 AM) or late evening (4-6 PM)',
      'Scout in morning or evening',
      'Best times: 6-9 AM or 4-6 PM',

      // Tab 3: Treatment Guide
      'Showing treatments for: ',
      'Treatments for: ',
      'Control options for: ',
      'Managing: ',
      'Treatment Methods',
      'Control Methods',
      'Management Options',
      'Treatment Options',
      'Choose the right treatment based on severity and preferences',
      'Select treatment based on pest severity',
      'Pick method matching infestation level',

      // Cultural control
      'Cultural Control',
      'Cultural Methods',
      'Agronomic Control',
      'Farm Practices',
      'Crop rotation to break pest life cycles',
      'Rotate crops to break pest cycle',
      'Proper field sanitation and weed removal',
      'Clean field and remove weeds',
      'Maintain optimal plant spacing for air circulation',
      'Space plants for air flow',
      'Remove and destroy infected plants',
      'Remove diseased plants',
      'Use certified disease-free seeds',
      'Use certified clean seeds',
      'Adjust planting time to avoid peak pest periods',
      'Plant at right time to avoid pests',
      'Best for: Prevention and long-term management',
      'Best for prevention',
      'Good for long-term control',

      // Biological control
      'Biological Control', 'Bio-Control', 'Natural Control', 'Biocontrol',
      'Release natural predators (ladybugs, parasitic wasps)',
      'Use natural enemies like ladybugs',
      'Use Bacillus thuringiensis (Bt) for caterpillars',
      'Apply Bt for caterpillar control',
      'Apply Trichoderma for soil-borne diseases',
      'Use Trichoderma for soil diseases',
      'Introduce beneficial nematodes',
      'Add helpful nematodes',
      'Use neem-based products',
      'Apply neem products',
      'Apply bio-pesticides from agricultural stores',
      'Use organic pesticides',
      'Best for: Organic farming and early-stage infestations',
      'Best for organic farming',
      'Good for early pest problems',

      // Chemical control
      'Chemical Control',
      'Pesticide Use',
      'Chemical Treatment',
      'Synthetic Control',
      'Use only when pest population exceeds economic threshold',
      'Use only above threshold level',
      'Follow recommended dosage strictly',
      'Use exact recommended dose',
      'Rotate different chemical groups to avoid resistance',
      'Rotate pesticides to prevent resistance',
      'Spray during early morning or late evening',
      'Spray in morning or evening',
      'Observe Pre-Harvest Interval (PHI) period',
      'Follow PHI before harvest',
      'Wear protective equipment during application',
      'Use safety gear when spraying',
      'Best for: Severe infestations requiring quick action',
      'Best for severe pest problems',
      'Good for emergency control',
      'Always consult agricultural expert before chemical use',
      'Consult expert before using chemicals',
      'Get advice before pesticide use',

      // Integrated Pest Management
      'Integrated Pest Management (IPM)',
      'IPM',
      'Integrated Control',
      'Combined Approach',
      'Recommended Sequence:',
      'Suggested Steps:',
      'Follow This Order:',
      'Step-by-Step:',
      'Start with cultural control methods',
      'Begin with farm practices',
      'Add biological control if needed',
      'Try bio-control next',
      'Use chemicals only as last resort',
      'Chemicals as final option',
      'Monitor effectiveness and adjust',
      'Check results and adapt',
      '💡 Tip: Combining methods is more effective than relying on one approach',
      'Tip: Use multiple methods together',
      'Combined methods work better',

      // Safety guidelines
      'Safety Guidelines', 'Safety Rules', 'Precautions', 'Safety Tips',
      'Wear protective gear (mask, gloves, long sleeves)',
      'Use mask, gloves, and long sleeves',
      'Never eat, drink, or smoke during application',
      'No eating or drinking while spraying',
      'Store pesticides safely away from children and animals',
      'Store chemicals safely away from kids',
      'Dispose of empty containers properly',
      'Throw away empty bottles correctly',
      'Follow label instructions exactly',
      'Read and follow label directions',
      'Observe re-entry intervals after spraying',
      'Wait before entering sprayed field',
      'Wash hands and clothes thoroughly after use',
      'Wash well after pesticide use',

      // Tab 4: Prevention
      'Prevention & Best Practices',
      'Prevention Guide',
      'Best Practices',
      'Preventive Care',
      'Proactive measures to keep your crops healthy',
      'Steps to prevent pest problems',
      'Keep crops healthy with prevention',

      // IPM prevention
      'Monitor crops regularly for early pest detection',
      'Check crops often for pests',
      'Use biological control methods when possible',
      'Try natural control first',
      'Rotate crops to break pest cycles',
      'Change crops each season',
      'Maintain field hygiene and remove crop residues',
      'Keep field clean',
      'Use resistant crop varieties',
      'Plant resistant varieties',

      // Weather-based precautions
      'Weather-Based Precautions',
      'Weather Tips',
      'Climate Precautions',
      'Weather Awareness',
      'High humidity increases fungal disease risk',
      'Humidity causes fungal problems',
      'Warm temperatures favor pest reproduction',
      'Heat increases pest breeding',
      'Avoid irrigation before rain to reduce moisture',
      "Don't water before rain",
      'Check weather forecasts before spraying',
      'Check forecast before pesticide use',
      'Increase vigilance during favorable pest conditions',
      'Watch closely in pest-friendly weather',

      // Field scouting tips
      'Field Scouting Tips',
      'Monitoring Tips',
      'Inspection Guide',
      'Scouting Advice',
      'Scout fields at least twice per week',
      'Check fields 2 times weekly',
      'Check different areas, not just field edges',
      'Inspect whole field, not just borders',
      'Look for early symptoms and pest egg masses',
      'Find pests and eggs early',
      'Use pheromone traps for monitoring',
      'Set up pheromone traps',
      'Keep detailed records with photos',
      'Take notes and photos',

      // Treatment guidelines
      'Treatment Guidelines',
      'Treatment Rules',
      'Control Guidelines',
      'Application Guide',
      'Identify the pest/disease accurately before treatment',
      'Identify pest correctly first',
      'Use recommended pesticide doses only',
      'Use correct pesticide amount',
      'Follow safety precautions and PHI periods',
      'Follow safety rules and PHI',
      'Prefer organic options when infestation is low',
      'Try organic for minor problems',
      'Monitor treatment effectiveness',
      'Check if treatment worked',

      // Seasonal calendar
      'Seasonal Pest Calendar',
      'Pest Calendar',
      'Seasonal Guide',
      'Year-Round Plan',
      'Monsoon (Jun-Sep)', 'Monsoon Season', 'Rainy Season', 'Kharif Season',
      'High risk Fungal diseases, stem borers, leaf folders',
      'High risk: Fungi, borers, folders',
      'Winter (Oct-Feb)', 'Winter Season', 'Rabi Season', 'Cool Season',
      'Monitor Aphids, mites, bacterial diseases',
      'Watch for: Aphids, mites, bacteria',
      'Summer (Mar-May)', 'Summer Season', 'Zaid Season', 'Hot Season',
      'Watch for Thrips, whiteflies, viral diseases',
      'Watch for: Thrips, whiteflies, viruses',

      // General pest terms
      'Pest', 'Insect', 'Bug', 'Insect Pest',
      'Disease', 'Infection', 'Pathogen', 'Illness',
      'Control', 'Management', 'Treatment', 'Eradication',
      'Monitor', 'Check', 'Inspect', 'Scout',
      'Infestation', 'Attack', 'Outbreak', 'Invasion',
      'Damage', 'Injury', 'Harm', 'Loss',
      'Prevention', 'Precaution', 'Protection', 'Prophylaxis',

      // Action verbs
      'Apply', 'Use', 'Spray', 'Treat',
      'Remove', 'Destroy', 'Eliminate', 'Eradicate',
      'Monitor', 'Check', 'Inspect', 'Observe',
      'Rotate', 'Alternate', 'Change', 'Switch',
      'Maintain', 'Keep', 'Preserve', 'Sustain',

      // Plant parts
      'Leaf', 'Leaves', 'Foliage', 'Blade',
      'Stem', 'Stalk', 'Shoot', 'Branch',
      'Root', 'Root System', 'Underground', 'Rhizome',
      'Flower', 'Blossom', 'Bloom', 'Inflorescence',
      'Fruit', 'Grain', 'Seed', 'Produce',
      'Boll', 'Pod', 'Capsule', 'Square',

      // Symptoms
      'Yellowing', 'Chlorosis', 'Yellow Leaves',
      'Wilting', 'Drooping', 'Sagging',
      'Stunted', 'Dwarf', 'Reduced Growth',
      'Spots', 'Lesions', 'Marks', 'Patches',
      'Holes', 'Perforations', 'Damage',
      'Curling', 'Rolling', 'Twisting',
      'Drying', 'Withering', 'Dying',

      // Weather terms
      'Weather', 'Climate', 'Conditions', 'Meteorology',
      'Rain', 'Rainfall', 'Precipitation', 'Shower',
      'Hot', 'Heat', 'High Temperature', 'Warm',
      'Cold', 'Cool', 'Low Temperature', 'Chill',
      'Humid', 'Moisture', 'Damp', 'Wet',
      'Dry', 'Arid', 'Low Humidity', 'Drought',

      // Time periods
      'Early', 'Beginning', 'Initial', 'Start',
      'Late', 'End', 'Final', 'Maturity',
      'Daily', 'Every Day', 'Each Day',
      'Weekly', 'Every Week', 'Each Week',
      'Monthly', 'Every Month', 'Each Month',
      'Seasonal', 'Season-wise', 'Per Season',

      // Severity levels
      'Severe', 'Critical', 'Extreme', 'Serious',
      'Moderate', 'Medium', 'Average', 'Fair',
      'Mild', 'Low', 'Minor', 'Light',

      // Measurements
      'High', 'Above Normal', 'Elevated', 'Increased',
      'Low', 'Below Normal', 'Reduced', 'Decreased',
      'Normal', 'Average', 'Typical', 'Standard',

      // Common UI elements
      'Yes', 'No', 'OK', 'Cancel', 'Confirm',
      'Continue', 'Next', 'Previous', 'Back',
      'Close', 'Done', 'Finish', 'Complete',
      'View', 'See', 'Show', 'Display',
      'Edit', 'Modify', 'Change', 'Update',
      'Delete', 'Remove', 'Clear', 'Erase',
      'Save', 'Store', 'Keep', 'Preserve',
      'Share', 'Send', 'Forward', 'Export',
      'Refresh', 'Reload', 'Update', 'Sync',
      'Search', 'Find', 'Look', 'Query',
      'Filter', 'Sort', 'Arrange', 'Organize',

      // Status messages
      'Loading...', 'Please wait...', 'Processing...',
      'Success', 'Successful', 'Completed', 'Done',
      'Error', 'Failed', 'Unsuccessful', 'Problem',
      'Warning', 'Caution', 'Alert', 'Notice',
      'Info', 'Information', 'Note', 'Message',
    ]);
    debugPrint('✅ Pests Diseases Alerts Screen: All translations preloaded');
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchWeatherData() async {
    try {
      final profile = await LocalStore.loadProfile();
      final lat = (profile?['lat'] ?? profile?['latitude']) as num? ?? 28.7041;
      final lon = (profile?['lon'] ?? profile?['longitude']) as num? ?? 77.1025;

      final weather = await WeatherFacade.fetchSmart(
        lat: lat.toDouble(),
        lon: lon.toDouble(),
      );
      if (mounted) {
        setState(() => _weatherData = weather);
      }
    } catch (e) {
      debugPrint('Weather fetch error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          tr('Pest & Disease Management'),
          style: TextStyle(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.green.shade700,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Colors.green.shade700,
          labelStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          tabs: [
            Tab(text: tr('Active Alerts')),
            Tab(text: tr('Pest Library')),
            Tab(text: tr('Treatment Guide')),
            Tab(text: tr('Prevention')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildActiveAlertsTab(),
          _buildPestLibraryTab(),
          _buildTreatmentGuideTab(),
          _buildPreventionTab(),
        ],
      ),
    );
  }

  // Tab 1: Active Alerts - Weather-based real-time pest/disease alerts
  Widget _buildActiveAlertsTab() {
    return RefreshIndicator(
      onRefresh: _fetchWeatherData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Current Risk Assessment
            _buildRiskAssessmentCard(),
            const SizedBox(height: 16),

            // Weather-based Alerts
            _buildWeatherBasedAlerts(),
            const SizedBox(height: 16),

            // Seasonal Pest Warnings
            _buildSeasonalWarnings(),
            const SizedBox(height: 16),

            // Quick Actions
            _buildQuickActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildRiskAssessmentCard() {
    final riskLevel = _calculateOverallRiskLevel();
    final riskColor = _getRiskColor(riskLevel);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: riskColor, size: 28),
                const SizedBox(width: 12),
                Text(
                  tr('Current Risk Level'),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: riskColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          riskLevel.toUpperCase(),
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: riskColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getRiskDescription(riskLevel),
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _getRiskIcon(riskLevel),
                      color: riskColor,
                      size: 32,
                    ),
                  ),
                ],
              ),
            ),
            if (_weatherData != null) ...[
              const SizedBox(height: 12),
              _buildWeatherSummary(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildWeatherSummary() {
    if (_weatherData == null || _weatherData!.hourly.isEmpty) {
      return const SizedBox();
    }
    final current = _weatherData!.hourly.first;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildWeatherStat(
          Icons.thermostat,
          '${current.temperatureC.toStringAsFixed(0)}°C',
          'Temperature',
        ),
        _buildWeatherStat(
          Icons.water_drop,
          '${current.humidityPct.toStringAsFixed(0)}%',
          'Humidity',
        ),
        _buildWeatherStat(
          Icons.air,
          '${current.windKmh.toStringAsFixed(0)} km/h',
          'Wind',
        ),
      ],
    );
  }

  Widget _buildWeatherStat(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.green.shade600, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        Text(
          tr(label),
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  Widget _buildWeatherBasedAlerts() {
    final alerts = _generateWeatherAlerts();

    if (alerts.isEmpty) {
      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green.shade600, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr('No active weather alerts. Conditions are favorable.'),
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('Weather-Based Alerts'),
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...alerts.map(
          (alert) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _buildAlertCard(
              alert['title']!,
              alert['description']!,
              alert['severity']!,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAlertCard(String title, String description, String severity) {
    Color color;
    IconData icon;

    switch (severity) {
      case 'high':
        color = Colors.red;
        icon = Icons.error;
        break;
      case 'medium':
        color = Colors.orange;
        icon = Icons.warning;
        break;
      default:
        color = Colors.blue;
        icon = Icons.info;
    }

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(title),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr(description),
                    style: const TextStyle(fontSize: 14, color: Colors.black87),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeasonalWarnings() {
    final warnings = _getSeasonalWarnings();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('Seasonal Alerts'),
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...warnings.map(
          (warning) => Card(
            elevation: 1,
            margin: const EdgeInsets.only(bottom: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.bug_report, color: Colors.orange.shade700),
              ),
              title: Text(
                tr(warning['pest']!),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(tr(warning['message']!)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showPestDetails(warning['pest']!),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionButtons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('Quick Actions'),
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                tr('Pest Library'),
                Icons.menu_book,
                Colors.green.shade600,
                () {
                  _tabController.animateTo(1); // Go to Pest Library tab
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                tr('Treatment Guide'),
                Icons.medical_services,
                Colors.blue.shade600,
                () {
                  _tabController.animateTo(2); // Go to Treatment Guide tab
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(height: 8),
              Text(
                tr(label),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Tab 2: Pest Library - Comprehensive pest information by crop
  Widget _buildPestLibraryTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Crop Selector
          Text(
            tr('Select Your Crop'),
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _buildCropSelector(),
          const SizedBox(height: 24),

          // Common Pests for Selected Crop
          Text(
            tr('Common Pests & Diseases in ') + _selectedCrop,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          ...(_cropPests[_selectedCrop] ?? []).map(
            (pest) => _buildPestCard(pest, _selectedCrop),
          ),

          const SizedBox(height: 24),

          // Pest Identification Tips
          _buildIdentificationTipsCard(),

          const SizedBox(height: 16),

          // When to Scout
          _buildScoutingScheduleCard(),
        ],
      ),
    );
  }

  Widget _buildCropSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _cropPests.keys.map((crop) {
        final isSelected = crop == _selectedCrop;
        return FilterChip(
          label: Text(crop),
          selected: isSelected,
          onSelected: (selected) {
            if (selected) {
              setState(() => _selectedCrop = crop);
            }
          },
          selectedColor: Colors.green.shade100,
          checkmarkColor: Colors.green.shade700,
          labelStyle: TextStyle(
            color: isSelected ? Colors.green.shade700 : Colors.grey.shade700,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPestCard(String pest, String crop) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.red.shade50,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(Icons.bug_report, color: Colors.red.shade700, size: 24),
        ),
        title: Text(
          pest,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
        subtitle: Text(
          tr('Tap to view detailed information'),
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildPestDetailSection(
                  '🔍 Identification',
                  _getPestIdentification(pest),
                ),
                const Divider(height: 24),
                _buildPestDetailSection(
                  '⚠️ Symptoms & Damage',
                  _getPestSymptoms(pest),
                ),
                const Divider(height: 24),
                _buildPestDetailSection('📅 Peak Season', _getPestSeason(pest)),
                const Divider(height: 24),
                _buildPestDetailSection(
                  '💰 Economic Threshold',
                  _getPestThreshold(pest),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() => _selectedPestGuide = pest);
                    _tabController.animateTo(2); // Go to Treatment Guide
                  },
                  icon: const Icon(Icons.medical_services),
                  label: Text(tr('View Treatment Options')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 44),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPestDetailSection(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          content,
          style: const TextStyle(
            fontSize: 14,
            height: 1.5,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildIdentificationTipsCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
                    color: Colors.blue.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.lightbulb, color: Colors.blue.shade700),
                ),
                const SizedBox(width: 12),
                Text(
                  tr('Pest Identification Tips'),
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildTipItem('Check the underside of leaves for eggs and larvae'),
            _buildTipItem(
              'Look for feeding damage patterns on leaves and stems',
            ),
            _buildTipItem('Observe plant wilting or discoloration'),
            _buildTipItem('Take photos for comparison with pest guides'),
            _buildTipItem('Monitor at different times (morning, evening)'),
            _buildTipItem('Use sticky traps for small flying insects'),
          ],
        ),
      ),
    );
  }

  Widget _buildScoutingScheduleCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
                    color: Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.calendar_today,
                    color: Colors.orange.shade700,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  tr('Field Scouting Schedule'),
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildScheduleItem(
              tr('Seedling Stage'),
              tr('Scout twice per week'),
            ),
            _buildScheduleItem(
              tr('Vegetative Stage'),
              tr('Scout 2-3 times per week'),
            ),
            _buildScheduleItem(
              tr('Flowering Stage'),
              tr('Scout daily (critical period)'),
            ),
            _buildScheduleItem(
              tr('Grain Filling'),
              tr('Scout 3 times per week'),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.orange.shade700,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr(
                        'Best time: Early morning (6-9 AM) or late evening (4-6 PM)',
                      ),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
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
  }

  Widget _buildTipItem(String tip) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: Colors.blue.shade600,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(tip, style: const TextStyle(fontSize: 14, height: 1.4)),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleItem(String stage, String frequency) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(Icons.check_circle, color: Colors.orange.shade600, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 14, color: Colors.black87),
                children: [
                  TextSpan(
                    text: '$stage: ',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: frequency),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Tab 3: Treatment Guide - Detailed treatment methods
  Widget _buildTreatmentGuideTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_selectedPestGuide.isNotEmpty) ...[
            Card(
              elevation: 2,
              color: Colors.green.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.green.shade700),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tr('Showing treatments for: ') + _selectedPestGuide,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.green.shade900,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => _selectedPestGuide = ''),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          Text(
            tr('Treatment Methods'),
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            tr('Choose the right treatment based on severity and preferences'),
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 20),

          // Cultural Control
          _buildTreatmentMethodCard(
            tr('Cultural Control'),
            Icons.agriculture,
            Colors.green,
            [
              tr('Crop rotation to break pest life cycles'),
              tr('Proper field sanitation and weed removal'),
              tr('Maintain optimal plant spacing for air circulation'),
              tr('Remove and destroy infected plants'),
              tr('Use certified disease-free seeds'),
              tr('Adjust planting time to avoid peak pest periods'),
            ],
            tr('Best for: Prevention and long-term management'),
          ),

          const SizedBox(height: 16),

          // Biological Control
          _buildTreatmentMethodCard(
            tr('Biological Control'),
            Icons.pets,
            Colors.blue,
            [
              tr('Release natural predators (ladybugs, parasitic wasps)'),
              tr('Use Bacillus thuringiensis (Bt) for caterpillars'),
              tr('Apply Trichoderma for soil-borne diseases'),
              tr('Introduce beneficial nematodes'),
              tr('Use neem-based products'),
              tr('Apply bio-pesticides from agricultural stores'),
            ],
            tr('Best for: Organic farming and early-stage infestations'),
          ),

          const SizedBox(height: 16),

          // Chemical Control
          _buildTreatmentMethodCard(
            tr('Chemical Control'),
            Icons.science,
            Colors.orange,
            [
              tr('Use only when pest population exceeds economic threshold'),
              tr('Follow recommended dosage strictly'),
              tr('Rotate different chemical groups to avoid resistance'),
              tr('Spray during early morning or late evening'),
              tr('Observe Pre-Harvest Interval (PHI) period'),
              tr('Wear protective equipment during application'),
            ],
            tr('Best for: Severe infestations requiring quick action'),
            isChemical: true,
          ),

          const SizedBox(height: 16),

          // Integrated Approach
          _buildIntegratedApproachCard(),

          const SizedBox(height: 16),

          // Safety Guidelines
          _buildSafetyGuidelinesCard(),
        ],
      ),
    );
  }

  Widget _buildTreatmentMethodCard(
    String title,
    IconData icon,
    Color color,
    List<String> methods,
    String bestFor, {
    bool isChemical = false,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...methods.map(
              (method) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle, color: color, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        method,
                        style: const TextStyle(fontSize: 14, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  Icon(Icons.stars, color: color, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      bestFor,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (isChemical) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning, color: Colors.red.shade700, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tr(
                          'Always consult agricultural expert before chemical use',
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildIntegratedApproachCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.purple.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.auto_awesome,
                    color: Colors.purple.shade700,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  tr('Integrated Pest Management (IPM)'),
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              tr('Recommended Sequence:'),
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            _buildIPMStep(1, tr('Start with cultural control methods')),
            _buildIPMStep(2, tr('Add biological control if needed')),
            _buildIPMStep(3, tr('Use chemicals only as last resort')),
            _buildIPMStep(4, tr('Monitor effectiveness and adjust')),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.purple.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                tr(
                  '💡 Tip: Combining methods is more effective than relying on one approach',
                ),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.purple.shade900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIPMStep(int number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Colors.purple.shade700,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$number',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSafetyGuidelinesCard() {
    return Card(
      elevation: 2,
      color: Colors.red.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.red.shade200, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.health_and_safety,
                  color: Colors.red.shade700,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Text(
                  tr('Safety Guidelines'),
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildSafetyItem(
              'Wear protective gear (mask, gloves, long sleeves)',
            ),
            _buildSafetyItem('Never eat, drink, or smoke during application'),
            _buildSafetyItem(
              'Store pesticides safely away from children and animals',
            ),
            _buildSafetyItem('Dispose of empty containers properly'),
            _buildSafetyItem('Follow label instructions exactly'),
            _buildSafetyItem('Observe re-entry intervals after spraying'),
            _buildSafetyItem('Wash hands and clothes thoroughly after use'),
          ],
        ),
      ),
    );
  }

  Widget _buildSafetyItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning, color: Colors.red.shade700, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  // Tab 4: Prevention Guide
  Widget _buildPreventionTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Prevention & Best Practices'),
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            tr('Proactive measures to keep your crops healthy'),
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 20),

          // Integrated Pest Management
          _buildPreventionCard(
            tr('Integrated Pest Management (IPM)'),
            Icons.eco,
            Colors.green,
            [
              tr('Monitor crops regularly for early pest detection'),
              tr('Use biological control methods when possible'),
              tr('Rotate crops to break pest cycles'),
              tr('Maintain field hygiene and remove crop residues'),
              tr('Use resistant crop varieties'),
            ],
          ),
          const SizedBox(height: 16),

          // Weather-Based Precautions
          _buildPreventionCard(
            tr('Weather-Based Precautions'),
            Icons.cloud,
            Colors.blue,
            [
              tr('High humidity increases fungal disease risk'),
              tr('Warm temperatures favor pest reproduction'),
              tr('Avoid irrigation before rain to reduce moisture'),
              tr('Check weather forecasts before spraying'),
              tr('Increase vigilance during favorable pest conditions'),
            ],
          ),
          const SizedBox(height: 16),

          // Field Scouting Tips
          _buildPreventionCard(
            tr('Field Scouting Tips'),
            Icons.search,
            Colors.orange,
            [
              tr('Scout fields at least twice per week'),
              tr('Check different areas, not just field edges'),
              tr('Look for early symptoms and pest egg masses'),
              tr('Use pheromone traps for monitoring'),
              tr('Keep detailed records with photos'),
            ],
          ),
          const SizedBox(height: 16),

          // Treatment Guidelines
          _buildPreventionCard(
            tr('Treatment Guidelines'),
            Icons.medical_services,
            Colors.red,
            [
              tr('Identify the pest/disease accurately before treatment'),
              tr('Use recommended pesticide doses only'),
              tr('Follow safety precautions and PHI periods'),
              tr('Prefer organic options when infestation is low'),
              tr('Monitor treatment effectiveness'),
            ],
          ),
          const SizedBox(height: 16),

          // Seasonal Calendar
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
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
                          color: Colors.purple.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.calendar_month,
                          color: Colors.purple.shade700,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        tr('Seasonal Pest Calendar'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildSeasonalItem(
                    tr('Monsoon (Jun-Sep)'),
                    tr('High risk Fungal diseases, stem borers, leaf folders'),
                  ),
                  _buildSeasonalItem(
                    tr('Winter (Oct-Feb)'),
                    tr('Monitor Aphids, mites, bacterial diseases'),
                  ),
                  _buildSeasonalItem(
                    tr('Summer (Mar-May)'),
                    tr('Watch for Thrips, whiteflies, viral diseases'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreventionCard(
    String title,
    IconData icon,
    Color color,
    List<String> points,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
                    color: color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...points.map(
              (point) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle, color: color, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        point,
                        style: const TextStyle(fontSize: 14, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeasonalItem(String season, String pests) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.circle, size: 8, color: Colors.purple.shade700),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 14, color: Colors.black87),
                children: [
                  TextSpan(
                    text: '$season - ',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: pests),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============= Helper Methods =============

  // Pest Information Methods
  String _getPestIdentification(String pest) {
    final identifications = {
      'Brown Plant Hopper': tr(
        'Small brown insects (3-4mm) found on lower stem. Nymphs are greenish-white, adults have dark brown color.',
      ),
      'Stem Borer': tr(
        'Look for dead heart in early stage or white ear in later stages. Moth lays eggs on leaf blades.',
      ),
      'Leaf Folder': tr(
        'Longitudinal leaf folding with white streaks. Small greenish caterpillars inside folded leaves.',
      ),
      'Aphids': tr(
        'Small soft-bodied insects (1-2mm) in clusters on leaves and stems. Colors vary from green to black.',
      ),
      'Bollworm': tr(
        'Large caterpillars (30-40mm) feeding on bolls. Look for circular holes in bolls with entry/exit points.',
      ),
      'Fall Armyworm': tr(
        'Large caterpillars with distinctive inverted Y on head. Feed on leaves creating ragged holes.',
      ),
    };
    return identifications[pest] ??
        tr('Visual inspection required for accurate identification.');
  }

  String _getPestSymptoms(String pest) {
    final symptoms = {
      'Brown Plant Hopper': tr(
        'Yellowing and drying of plants (hopper burn). Stunted growth. Plants appear burnt from bottom.',
      ),
      'Stem Borer': tr(
        'Dead heart in vegetative stage, white ear in reproductive stage. Stem tunneling visible on splitting.',
      ),
      'Leaf Folder': tr(
        'Longitudinal folding of leaves. White transparent patches on leaves. Reduced photosynthesis.',
      ),
      'Aphids': tr(
        'Leaf curling and yellowing. Sticky honeydew secretion. Stunted plant growth. Transmits viral diseases.',
      ),
      'Bollworm': tr(
        'Damaged bolls with holes. Shedding of squares and bolls. Reduced yield and quality.',
      ),
      'Fall Armyworm': tr(
        'Ragged holes in leaves. Defoliation in severe cases. Frass (caterpillar droppings) visible.',
      ),
    };
    return symptoms[pest] ?? tr('Monitor for abnormal plant behavior.');
  }

  String _getPestSeason(String pest) {
    final seasons = {
      'Brown Plant Hopper': tr(
        'Peak during monsoon (July-September). Builds up in warm humid weather.',
      ),
      'Stem Borer': tr(
        'All seasons but peaks in July-August and November-December.',
      ),
      'Leaf Folder': tr(
        'Peak during vegetative stage (July-September). Favored by high humidity.',
      ),
      'Aphids': tr(
        'Winter and spring (November-March). Populations increase in cooler weather.',
      ),
      'Bollworm': tr(
        'Peak during flowering and boll formation (August-October).',
      ),
      'Fall Armyworm': tr(
        'Year-round but peaks in monsoon (June-September). Rapid multiplication in warm weather.',
      ),
    };
    return seasons[pest] ?? tr('Monitor throughout growing season.');
  }

  String _getPestThreshold(String pest) {
    final thresholds = {
      'Brown Plant Hopper': tr(
        'ETL: 10-15 hoppers per hill. Monitor weekly during vulnerable stages.',
      ),
      'Stem Borer': tr(
        'ETL: 5% dead hearts or 2 egg masses per sq meter. Early action prevents damage.',
      ),
      'Leaf Folder': tr(
        'ETL: 1-2 fresh damaged leaves per hill. Monitor at tillering and flowering.',
      ),
      'Aphids': tr(
        'ETL: 50-60 aphids per plant or presence on 10% plants. Check young plants regularly.',
      ),
      'Bollworm': tr(
        'ETL: 8-10 larvae per 100 plants or 10% damaged squares/bolls. Critical at flowering.',
      ),
      'Fall Armyworm': tr(
        'ETL: 5% plants with fresh damage or 1 larva per 10 plants. Early detection crucial.',
      ),
    };
    return thresholds[pest] ??
        tr('Consult local agricultural expert for threshold levels.');
  }

  // Risk Assessment Methods
  String _calculateOverallRiskLevel() {
    if (_weatherData == null || _weatherData!.hourly.isEmpty) return 'low';

    final current = _weatherData!.hourly.first;
    int riskScore = 0;

    if (current.temperatureC > 30) riskScore += 2;
    if (current.temperatureC > 35) riskScore += 1;
    if (current.humidityPct > 70) riskScore += 2;
    if (current.humidityPct > 85) riskScore += 1;
    if (current.windKmh < 5) riskScore += 1;

    final recentRain = _weatherData!.hourly
        .take(6)
        .where((h) => h.precipitationMm > 0)
        .length;
    if (recentRain >= 3) riskScore += 2;

    if (riskScore >= 6) return 'high';
    if (riskScore >= 3) return 'medium';
    return 'low';
  }

  Color _getRiskColor(String riskLevel) {
    switch (riskLevel) {
      case 'high':
        return Colors.red.shade400;
      case 'medium':
        return Colors.orange.shade400;
      case 'low':
      default:
        return Colors.green.shade400;
    }
  }

  IconData _getRiskIcon(String riskLevel) {
    switch (riskLevel) {
      case 'high':
        return Icons.warning;
      case 'medium':
        return Icons.info;
      case 'low':
      default:
        return Icons.check_circle;
    }
  }

  String _getRiskDescription(String riskLevel) {
    switch (riskLevel) {
      case 'high':
        return tr(
          'High risk conditions detected. Immediate monitoring recommended.',
        );
      case 'medium':
        return tr('Moderate risk. Regular field scouting advised.');
      case 'low':
      default:
        return tr('Low risk. Continue routine monitoring.');
    }
  }

  // Weather Alert Generation
  List<Map<String, String>> _generateWeatherAlerts() {
    final alerts = <Map<String, String>>[];

    if (_weatherData == null || _weatherData!.hourly.isEmpty) {
      alerts.add({
        'severity': 'low',
        'title': tr('Weather Data Loading'),
        'description': tr('Fetching weather information for your location...'),
      });
      return alerts;
    }

    final current = _weatherData!.hourly.first;

    if (current.humidityPct > 85) {
      alerts.add({
        'severity': 'high',
        'title': tr('High Humidity Alert'),
        'description': tr(
          'Humidity above 85%. Increased risk of fungal diseases like blast and sheath blight.',
        ),
      });
    }

    final upcomingRain = _weatherData!.hourly
        .take(24)
        .where((h) => h.precipitationMm > 5)
        .length;
    if (upcomingRain >= 3) {
      alerts.add({
        'severity': 'high',
        'title': tr('Heavy Rain Expected'),
        'description': tr(
          'Significant rainfall expected in next 24 hours. Delay pesticide application.',
        ),
      });
    }

    if (current.temperatureC > 35) {
      alerts.add({
        'severity': 'medium',
        'title': tr('High Temperature'),
        'description': tr(
          'Temperature above 35°C. Thrips and mites activity may increase.',
        ),
      });
    }

    if (current.windKmh > 15) {
      alerts.add({
        'severity': 'low',
        'title': tr('Windy Conditions'),
        'description': tr('High wind speed. Not ideal for pesticide spraying.'),
      });
    }

    if (alerts.isEmpty) {
      alerts.add({
        'severity': 'low',
        'title': tr('Favorable Conditions'),
        'description': tr(
          'Weather conditions are currently favorable for crop health.',
        ),
      });
    }

    return alerts;
  }

  // Seasonal Warnings
  List<Map<String, String>> _getSeasonalWarnings() {
    final now = DateTime.now();
    final month = now.month;
    final warnings = <Map<String, String>>[];

    if (month >= 6 && month <= 9) {
      warnings.addAll([
        {
          'pest': 'Stem Borer',
          'severity': 'High',
          'message': tr(
            'Peak season for stem borer. Monitor for dead hearts and egg masses.',
          ),
        },
        {
          'pest': 'Brown Plant Hopper',
          'severity': 'High',
          'message': tr(
            'Monsoon season increases BPH risk. Check for hopper burn symptoms.',
          ),
        },
        {
          'pest': 'Leaf Folder',
          'severity': 'Medium',
          'message': tr(
            'Favorable conditions for leaf folder. Inspect folded leaves regularly.',
          ),
        },
      ]);
    } else if (month >= 10 || month <= 2) {
      warnings.addAll([
        {
          'pest': 'Aphids',
          'severity': 'Medium',
          'message': tr(
            'Winter season favorable for aphids. Monitor young plants closely.',
          ),
        },
        {
          'pest': 'Stem Borer',
          'severity': 'Medium',
          'message': tr('Secondary peak for stem borer. Continue monitoring.'),
        },
      ]);
    } else {
      warnings.addAll([
        {
          'pest': 'Thrips',
          'severity': 'Medium',
          'message': tr(
            'Summer heat can increase thrips population. Check leaf undersides.',
          ),
        },
        {
          'pest': 'Mites',
          'severity': 'Low',
          'message': tr(
            'Dry conditions may favor mite buildup. Maintain field hygiene.',
          ),
        },
      ]);
    }

    return warnings;
  }

  // Pest Details Modal
  void _showPestDetails(String pestName) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                tr(pestName),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              _buildDetailSection(
                tr('Identification'),
                _getPestIdentification(pestName),
                Icons.search,
              ),
              const SizedBox(height: 16),
              _buildDetailSection(
                tr('Symptoms & Damage'),
                _getPestSymptoms(pestName),
                Icons.medical_services,
              ),
              const SizedBox(height: 16),
              _buildDetailSection(
                tr('Peak Season'),
                _getPestSeason(pestName),
                Icons.calendar_today,
              ),
              const SizedBox(height: 16),
              _buildDetailSection(
                tr('Economic Threshold'),
                _getPestThreshold(pestName),
                Icons.analytics,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    setState(() {
                      _selectedPestGuide = pestName;
                      _tabController.animateTo(2);
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    backgroundColor: Colors.green.shade700,
                  ),
                  child: Text(
                    tr('View Treatment Options'),
                    style: TextStyle(fontSize: 16, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailSection(String title, String content, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.green.shade700, size: 20),
              const SizedBox(width: 8),
              Text(
                tr(title),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(content, style: const TextStyle(fontSize: 14, height: 1.5)),
        ],
      ),
    );
  }
}
