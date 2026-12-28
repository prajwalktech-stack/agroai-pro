// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'services/pest_disease_service.dart';
import 'disease_detail_screen.dart';
import '/services/translation/translation_mixin.dart';

class PestsAndDiseasesScreen extends StatefulWidget {
  const PestsAndDiseasesScreen({super.key});

  @override
  State<PestsAndDiseasesScreen> createState() => _PestsAndDiseasesScreenState();
}

class _PestsAndDiseasesScreenState extends State<PestsAndDiseasesScreen>
    with TranslationMixin {
  String _selectedCrop = 'Apple';
  final PestDiseaseService _diseaseService = PestDiseaseService();

  // Cache for loaded diseases
  final Map<String, Map<String, StageDiseasesResponse>> _diseasesCache = {};
  bool _isLoadingAllDiseases = false;

  final List<String> _crops = [
    // Fruits
    'Apple',
    'Banana',
    'Peach',
    'Pear',
    'Citrus',
    'Lemon',
    'Sweet Orange',
    'Mandarin Orange',
    'Grape',
    'Wine Grapes',
    'Mango',
    'Melon',
    'Watermelon',
    'Papaya',
    'Dragon Fruit',
    'Guava',
    'Strawberry',
    'Currant',
    'Cherry',
    'Apricot',
    'Pineapple',
    'Sapota',
    'Custard Apple',
    'Pomegranate',
    // Vegetables
    'Brinjal',
    'Cabbage',
    'Carrot',
    'Cauliflower',
    'Cucumber',
    'Zucchini',
    'Tomato',
    'Bitter Gourd',
    'Green Chilli',
    'Capsicum',
    'Onion',
    'Okra',
    'Pumpkin',
    'Sugar Beet',
    // Cash Crops
    'Coffee',
    'Cotton',
    'Tobacco',
    'Sugarcane',
    'Ratoon Sugarcane',
    'Peanut (Groundnut)',
    'Pistachio',
    'Cashew',
    'Olive',
    // Spices
    'Ginger',
    'Turmeric',
    'Cumin',
    'Coriander',
    'Garlic',
    'Dry Chilli',
    // Oil Seeds
    'Mustard',
    'Groundnut',
    'Sesame',
    'Castor',
    // Cereals
    'Barley',
    'Wheat',
    'Rice',
    'Paddy',
    'Maize',
    'Millet',
    'Bajra',
    'Jowar',
    'Sorghum',
    'Potato',
    'Sweet Potato',
    // Pulses
    'Pea',
    'Green Pea',
    'Red Gram',
    'Pigeon Pea',
    'Black Gram',
    'Green Gram',
    'Bengal Gram',
    'Chickpea & Gram',
    'Soybean',
    'Lentil',
    // Plantation Crops
    'Tea',
    // Fodder
    'Napier Hybrid',
    // Flowers
    'Chrysanthemum',
    'Rose',
    'Marigold',
  ];

  final Map<String, String> _cropEmojis = {
    // Fruits
    'Apple': '🍎',
    'Banana': '🍌',
    'Peach': '🍑',
    'Pear': '🍐',
    'Citrus': '🍊',
    'Lemon': '🍋',
    'Sweet Orange': '🍊',
    'Mandarin Orange': '🍊',
    'Grape': '🍇',
    'Wine Grapes': '🍇',
    'Mango': '🥭',
    'Melon': '�',
    'Watermelon': '🍉',
    'Papaya': '🥭',
    'Dragon Fruit': '🐉',
    'Guava': '🥝',
    'Strawberry': '🍓',
    'Currant': '🫐',
    'Cherry': '🍒',
    'Apricot': '🍑',
    'Pineapple': '�',
    'Sapota': '🥝',
    'Custard Apple': '🍏',
    'Pomegranate': '❤️',
    // Vegetables
    'Brinjal': '🍆',
    'Cabbage': '🥬',
    'Carrot': '🥕',
    'Cauliflower': '🥦',
    'Cucumber': '🥒',
    'Zucchini': '🥒',
    'Tomato': '🍅',
    'Bitter Gourd': '🌶️',
    'Green Chilli': '🌶️',
    'Capsicum': '🫑',
    'Onion': '🧅',
    'Okra': '🥒',
    'Pumpkin': '🎃',
    'Sugar Beet': '🥬',
    // Cash Crops
    'Coffee': '☕',
    'Cotton': '🧶',
    'Tobacco': '�',
    'Sugarcane': '🎋',
    'Ratoon Sugarcane': '�',
    'Peanut (Groundnut)': '🥜',
    'Pistachio': '🌰',
    'Cashew': '🌰',
    'Olive': '🫒',
    // Spices
    'Ginger': '🫚',
    'Turmeric': '🟧',
    'Cumin': '🌿',
    'Coriander': '🌿',
    'Garlic': '🧄',
    'Dry Chilli': '🌶️',
    // Oil Seeds
    'Mustard': '🌱',
    'Groundnut': '🥜',
    'Sesame': '🌿',
    'Castor': '🪵',
    // Cereals
    'Barley': '🌾',
    'Wheat': '🌾',
    'Rice': '🌾',
    'Paddy': '🌾',
    'Maize': '🌽',
    'Millet': '🌾',
    'Bajra': '🌾',
    'Jowar': '🌾',
    'Sorghum': '🌾',
    'Potato': '🥔',
    'Sweet Potato': '🍠',
    // Pulses
    'Pea': '🫛',
    'Green Pea': '🫛',
    'Red Gram': '🫛',
    'Pigeon Pea': '�',
    'Black Gram': '⚫',
    'Green Gram': '🟢',
    'Bengal Gram': '🟡',
    'Chickpea & Gram': '🫘',
    'Soybean': '🫘',
    'Lentil': '�',
    // Plantation Crops
    'Tea': '🍵',
    // Fodder
    'Napier Hybrid': '🌱',
    // Flowers
    'Chrysanthemum': '🌸',
    'Rose': '🌹',
    'Marigold': '🌼',
  };

  @override
  void initState() {
    super.initState();
    _loadDiseasesForCrop();
    _preloadPestsDiseasesTranslations();
  }

  void _preloadPestsDiseasesTranslations() {
    preloadTranslations([
      // Screen title & main sections
      'Pests & diseases',
      'Pests and diseases',
      'Crop Protection',
      'Plant Health',
      'See relevant information on', 'View information for', 'Select crop for',
      'Diseases By Stage', 'Stage-wise Diseases', 'Growth Stage Diseases',
      'All pests and diseases that might appear in your crop at different stages.',
      'Common pests and diseases at each growth stage',
      'Stage-specific disease information',

      // Growth stages
      'Seedling Stage', 'Seedling', 'Early Stage', 'Germination Stage',
      'Vegetative Stage', 'Vegetative', 'Growing Stage', 'Foliage Stage',
      'Flowering Stage', 'Flowering', 'Bloom Stage', 'Blossom Stage',
      'Fruiting Stage', 'Fruiting', 'Fruit Development', 'Fruit Set',
      'Harvesting Stage', 'Harvesting', 'Maturity Stage', 'Harvest Time',

      // Actions & navigation
      'View All', 'See All', 'Show All', 'View Details',
      'Tap for details', 'Click for info', 'Touch for details', 'More info',
      'Back', 'Go Back', 'Return', 'Close',

      // Loading & error states
      'Loading disease information...',
      'Loading data...',
      'Fetching diseases...',
      'Failed to load diseases',
      'Error loading data',
      'Could not load diseases',
      'No disease data available', 'No data found', 'No diseases listed',
      'Data unavailable', 'Information not available',

      // Crop diagnosis section
      'Crop diagnosis', 'AI Diagnosis', 'Disease Detection', 'Smart Diagnosis',
      'Identify your crop\'s issue in a few seconds',
      'Quick disease identification',
      'Instant crop problem detection',
      'Quickly identify the exact problem with your crop.',
      'Fast and accurate disease detection',
      'AI-powered crop analysis',
      'Start Diagnosis', 'Begin Diagnosis', 'Start Detection', 'Scan Crop',
      'Start Crop Diagnosis', 'Begin AI Analysis', 'Start Detection',
      'This will open the camera to capture images of your crop for AI-powered disease identification.',
      'Camera will open for AI disease detection',
      'Take photos for instant diagnosis',
      'Cancel', 'Close', 'Dismiss', 'No',
      'Open Camera', 'Launch Camera', 'Start Camera', 'Take Photo',

      // Fruits (24 crops)
      'Apple', 'Banana', 'Peach', 'Pear', 'Citrus', 'Lemon',
      'Sweet Orange', 'Mandarin Orange', 'Grape', 'Wine Grapes',
      'Mango', 'Melon', 'Watermelon', 'Papaya', 'Dragon Fruit',
      'Guava', 'Strawberry', 'Currant', 'Cherry', 'Apricot',
      'Pineapple', 'Sapota', 'Custard Apple', 'Pomegranate',

      // Vegetables (14 crops)
      'Brinjal', 'Eggplant', 'Aubergine',
      'Cabbage', 'Carrot', 'Cauliflower', 'Cucumber', 'Zucchini',
      'Tomato', 'Bitter Gourd', 'Green Chilli', 'Capsicum',
      'Bell Pepper', 'Sweet Pepper',
      'Onion', 'Okra', 'Lady Finger',
      'Pumpkin', 'Sugar Beet',

      // Cash Crops (9 crops)
      'Coffee', 'Cotton', 'Tobacco', 'Sugarcane', 'Ratoon Sugarcane',
      'Peanut (Groundnut)', 'Groundnut', 'Peanut',
      'Pistachio', 'Cashew', 'Olive',

      // Spices (6 crops)
      'Ginger', 'Turmeric', 'Cumin', 'Coriander', 'Garlic', 'Dry Chilli',

      // Oil Seeds (4 crops)
      'Mustard', 'Groundnut', 'Sesame', 'Castor',

      // Cereals (12 crops)
      'Barley', 'Wheat', 'Rice', 'Paddy', 'Maize', 'Corn',
      'Millet', 'Bajra', 'Pearl Millet',
      'Jowar', 'Sorghum',
      'Potato', 'Sweet Potato',

      // Pulses (11 crops)
      'Pea', 'Green Pea', 'Field Pea',
      'Red Gram', 'Pigeon Pea', 'Arhar',
      'Black Gram', 'Urad', 'Urad Dal',
      'Green Gram', 'Moong', 'Mung Bean',
      'Bengal Gram', 'Chana', 'Gram',
      'Chickpea & Gram', 'Chickpea',
      'Soybean', 'Soya', 'Soy',
      'Lentil', 'Masoor', 'Masoor Dal',

      // Plantation Crops (1 crop)
      'Tea', 'Tea Plant',

      // Fodder (1 crop)
      'Napier Hybrid', 'Napier Grass', 'Elephant Grass',

      // Flowers (3 crops)
      'Chrysanthemum', 'Rose', 'Marigold',

      // Disease types
      'Fungus', 'Fungal', 'Fungal Disease',
      'Virus', 'Viral', 'Viral Disease',
      'Bacteria', 'Bacterial', 'Bacterial Disease',
      'Insect', 'Pest', 'Insect Pest',
      'Nematode', 'Worm', 'Parasitic Worm',

      // Disease information
      'Disease Name', 'Disease Type', 'Disease Category',
      'Symptoms', 'Signs', 'Indicators',
      'Prevention', 'Preventive Measures', 'Protection',
      'Treatment', 'Control', 'Management',
      'Severity', 'Risk Level', 'Danger Level',

      // Disease card actions
      'Learn More', 'View Details', 'Read More', 'Details',
      'Diagnosis', 'Detection', 'Identification', 'Analysis',
      'Camera', 'Photo', 'Image', 'Picture',

      // Crop categories
      'Fruits', 'Fruit Crops', 'Orchard Crops',
      'Vegetables', 'Vegetable Crops', 'Garden Crops',
      'Cash Crops', 'Commercial Crops', 'Export Crops',
      'Spices', 'Spice Crops', 'Aromatic Crops',
      'Oil Seeds', 'Oilseed Crops', 'Oil Bearing Crops',
      'Cereals', 'Cereal Crops', 'Grain Crops',
      'Pulses', 'Pulse Crops', 'Legume Crops',
      'Plantation Crops', 'Estate Crops',
      'Fodder', 'Fodder Crops', 'Feed Crops',
      'Flowers', 'Flower Crops', 'Ornamental Crops',

      // Common disease names (examples)
      'Powdery Mildew', 'Downy Mildew', 'Late Blight', 'Early Blight',
      'Leaf Spot', 'Leaf Blight', 'Anthracnose', 'Rust',
      'Root Rot', 'Crown Rot', 'Stem Rot', 'Wilt',
      'Mosaic Virus', 'Leaf Curl', 'Yellow Vein', 'Streak Virus',
      'Bacterial Blight', 'Bacterial Wilt', 'Soft Rot', 'Black Rot',
      'Aphids', 'Whitefly', 'Thrips', 'Mites',
      'Caterpillar', 'Borer', 'Fruit Fly', 'Leaf Miner',

      // Symptoms (common terms)
      'Yellowing', 'Browning', 'Wilting', 'Curling',
      'Spots', 'Lesions', 'Patches', 'Discoloration',
      'Stunted growth', 'Poor growth', 'Deformed', 'Twisted',
      'Rotting', 'Decay', 'Mold', 'Mildew',
      'Holes', 'Damage', 'Chewing', 'Feeding marks',

      // Prevention measures
      'Crop rotation', 'Resistant varieties', 'Proper spacing',
      'Good drainage', 'Sanitation', 'Remove infected parts',
      'Clean tools', 'Avoid overhead irrigation', 'Mulching',
      'Balanced fertilization', 'Monitor regularly', 'Quarantine',

      // Treatment options
      'Fungicide', 'Insecticide', 'Bactericide', 'Pesticide',
      'Organic treatment', 'Chemical treatment', 'Biological control',
      'Spray', 'Apply', 'Use', 'Treat with',
      'Neem oil', 'Bordeaux mixture', 'Sulfur', 'Copper spray',
      'Prune', 'Remove', 'Destroy', 'Burn',

      // Time periods
      'Immediately', 'Within 24 hours', 'Daily', 'Weekly',
      'Every 7 days', 'Every 10 days', 'Bi-weekly', 'Monthly',
      'As needed', 'When symptoms appear', 'Preventive', 'Curative',

      // Application methods
      'Spray', 'Foliar spray', 'Soil drench', 'Dust',
      'Apply to leaves', 'Apply to soil', 'Inject', 'Dip',

      // Environmental factors
      'Temperature', 'Humidity', 'Moisture', 'Rainfall',
      'Wind', 'Sunlight', 'Shade', 'Weather',
      'Hot', 'Cold', 'Wet', 'Dry', 'Humid',

      // Plant parts
      'Leaf', 'Leaves', 'Stem', 'Root', 'Fruit', 'Flower',
      'Branch', 'Twig', 'Seed', 'Pod', 'Grain',

      // Disease severity
      'Low', 'Low risk', 'Minor',
      'Medium', 'Moderate', 'Medium risk',
      'High', 'High risk', 'Severe',
      'Critical', 'Very high', 'Extreme',

      // Spread mechanisms
      'Airborne', 'Waterborne', 'Soil-borne', 'Seed-borne',
      'Insect-transmitted', 'Wind-blown', 'Water-splashed',
      'Contact', 'Contaminated tools', 'Infected plants',

      // Control strategies
      'Integrated Pest Management', 'IPM', 'Cultural control',
      'Mechanical control', 'Physical control', 'Chemical control',
      'Biological control', 'Natural control', 'Organic control',

      // Crop health
      'Healthy', 'Infected', 'Diseased', 'Damaged',
      'Affected', 'Infested', 'Contaminated', 'Clean',

      // General actions
      'View', 'Select', 'Choose', 'Pick',
      'Open', 'Close', 'Start', 'Stop',
      'Save', 'Delete', 'Share', 'Print',
      'Search', 'Filter', 'Sort', 'Refresh',

      // Common UI elements
      'Yes', 'No', 'OK', 'Cancel', 'Confirm',
      'Next', 'Previous', 'Continue', 'Skip',
      'Done', 'Finish', 'Complete', 'Submit',
      'Back', 'Return', 'Exit', 'Close',
      'Help', 'Info', 'About', 'Settings',

      // Status messages
      'Loading...', 'Please wait...', 'Processing...',
      'Success', 'Error', 'Warning', 'Information',
      'Failed', 'Completed', 'In progress', 'Pending',

      // Crop growth terms
      'Germination', 'Sprouting', 'Emergence', 'Establishment',
      'Growth', 'Development', 'Maturation', 'Ripening',
      'Harvest', 'Yield', 'Production', 'Output',

      // Farm management
      'Field', 'Farm', 'Plot', 'Land',
      'Crop', 'Plant', 'Variety', 'Cultivar',
      'Season', 'Kharif', 'Rabi', 'Zaid',
      'Irrigation', 'Fertilizer', 'Pesticide', 'Seed',

      // Additional disease-related terms
      'Infection', 'Infestation', 'Contamination', 'Epidemic',
      'Outbreak', 'Occurrence', 'Incidence', 'Prevalence',
      'Resistance', 'Susceptibility', 'Tolerance', 'Immunity',
      'Pathogen', 'Vector', 'Host', 'Carrier',

      // Diagnostic terms
      'Identify', 'Detect', 'Diagnose', 'Analyze',
      'Recognize', 'Determine', 'Assess', 'Evaluate',
      'Examination', 'Inspection', 'Investigation', 'Study',

      // Results & outcomes
      'Result', 'Outcome', 'Finding', 'Observation',
      'Conclusion', 'Recommendation', 'Suggestion', 'Advice',
      'Report', 'Summary', 'Analysis', 'Assessment',
    ]);
    debugPrint('✅ Pests and Diseases Screen: All translations preloaded');
  }

  Future<void> _loadDiseasesForCrop() async {
    if (_diseasesCache.containsKey(_selectedCrop)) {
      return; // Already loaded
    }

    setState(() => _isLoadingAllDiseases = true);

    try {
      final diseases = await _diseaseService.getAllDiseasesForCrop(
        _selectedCrop,
      );
      if (mounted) {
        setState(() {
          _diseasesCache[_selectedCrop] = diseases;
          _isLoadingAllDiseases = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingAllDiseases = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load disease information: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _onCropChanged(String newCrop) {
    setState(() => _selectedCrop = newCrop);
    _loadDiseasesForCrop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          tr('Pests & diseases'),
          style: TextStyle(
            color: Colors.black,
            fontSize: 24,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          if (_isLoadingAllDiseases)
            const Center(
              child: Padding(
                padding: EdgeInsets.only(right: 16),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Crop selector section
              _buildCropSelector(),
              const SizedBox(height: 32),

              // Diseases By Stage section
              _buildDiseasesHeader(),
              const SizedBox(height: 16),
              _buildDiseasesDescription(),
              const SizedBox(height: 24),

              // Stage sections
              _buildSeedlingStage(),
              const SizedBox(height: 32),
              _buildVegetativeStage(),
              const SizedBox(height: 32),
              _buildFloweringStage(),
              const SizedBox(height: 32),
              _buildFruitingStage(),
              const SizedBox(height: 32),
              _buildHarvestingStage(),
              const SizedBox(height: 32),

              // Crop diagnosis section
              _buildCropDiagnosisSection(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCropSelector() {
    return Row(
      children: [
        Text(
          tr('See relevant information on'),
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(25),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedCrop,
              icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
              style: const TextStyle(
                color: Colors.black,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  _onCropChanged(newValue);
                }
              },
              items: _crops.map<DropdownMenuItem<String>>((String crop) {
                return DropdownMenuItem<String>(
                  value: crop,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_cropEmojis[crop] ?? '🌱'),
                      const SizedBox(width: 8),
                      Text(crop),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDiseasesHeader() {
    return Text(
      tr('Diseases By Stage'),
      style: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: Colors.black,
      ),
    );
  }

  Widget _buildDiseasesDescription() {
    return Text(
      tr(
        'All pests and diseases that might appear in your crop at different stages.',
      ),
      style: TextStyle(fontSize: 16, color: Colors.grey, height: 1.4),
    );
  }

  Widget _buildSeedlingStage() {
    return _buildAIStageSection(
      stageKey: 'Seedling',
      title: tr('Seedling Stage'),
      icon: Icons.eco_outlined,
      iconColor: Colors.teal,
    );
  }

  Widget _buildVegetativeStage() {
    return _buildAIStageSection(
      stageKey: 'Vegetative',
      title: tr('Vegetative Stage'),
      icon: Icons.grass,
      iconColor: Colors.green,
    );
  }

  Widget _buildFloweringStage() {
    return _buildAIStageSection(
      stageKey: 'Flowering',
      title: tr('Flowering Stage'),
      icon: Icons.local_florist,
      iconColor: Colors.pink,
    );
  }

  Widget _buildFruitingStage() {
    return _buildAIStageSection(
      stageKey: 'Fruiting',
      title: tr('Fruiting Stage'),
      icon: Icons.agriculture,
      iconColor: Colors.orange,
    );
  }

  Widget _buildHarvestingStage() {
    return _buildAIStageSection(
      stageKey: 'Harvesting',
      title: tr('Harvesting Stage'),
      icon: Icons.agriculture_outlined,
      iconColor: Colors.amber,
    );
  }

  Widget _buildAIStageSection({
    required String stageKey,
    required String title,
    required IconData icon,
    required Color iconColor,
  }) {
    final cropData = _diseasesCache[_selectedCrop];
    final stageData = cropData?[stageKey];

    return Column(
      children: [
        // Stage header
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
            ),
            if (stageData != null && stageData.diseases.isNotEmpty)
              TextButton(
                onPressed: () {
                  _showAllDiseasesForStage(stageKey, title, stageData.diseases);
                },
                child: Text(
                  tr('View All'),
                  style: TextStyle(
                    color: Colors.blue,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),

        // Disease cards
        if (stageData == null || stageData.diseases.isEmpty)
          _buildLoadingOrEmptyState(stageData)
        else
          SizedBox(
            height: 200,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: stageData.diseases.length,
              itemBuilder: (context, index) {
                return _buildAIDiseaseCard(stageData.diseases[index], stageKey);
              },
            ),
          ),
      ],
    );
  }

  Widget _buildLoadingOrEmptyState(StageDiseasesResponse? stageData) {
    if (stageData == null && _isLoadingAllDiseases) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(
              tr('Loading disease information...'),
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return Container(
      height: 200,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.info_outline, size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(
            stageData?.hasError == true
                ? tr('Failed to load diseases')
                : tr('No disease data available'),
            style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildAIDiseaseCard(DiseaseInfo disease, String stageName) {
    final typeColor = _getDiseaseTypeColor(disease.type);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DiseaseDetailScreen(
              disease: disease,
              cropName: _selectedCrop,
              stageName: stageName,
            ),
          ),
        );
      },
      child: Container(
        width: 180,
        margin: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: typeColor.withValues(alpha: 0.3), width: 2),
          boxShadow: [
            BoxShadow(
              color: typeColor.withValues(alpha: 0.15),
              spreadRadius: 2,
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Disease image with enhanced visuals
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(18),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      typeColor.withValues(alpha: 0.2),
                      typeColor.withValues(alpha: 0.4),
                      typeColor.withValues(alpha: 0.6),
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    // Decorative pattern
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _CardPatternPainter(typeColor),
                      ),
                    ),
                    // Emoji icon
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.9),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: typeColor.withValues(alpha: 0.3),
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Text(
                          disease.typeEmoji,
                          style: const TextStyle(fontSize: 40),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Disease info with color accent
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: typeColor.withValues(alpha: 0.05),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(18),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: typeColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      disease.type.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    disease.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.info_outline, size: 14, color: typeColor),
                      const SizedBox(width: 4),
                      Text(
                        tr('Tap for details'),
                        style: TextStyle(
                          fontSize: 11,
                          color: typeColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getDiseaseTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'fungus':
        return Colors.brown;
      case 'virus':
        return Colors.red;
      case 'bacteria':
        return Colors.purple;
      case 'insect':
      case 'pest':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  void _showAllDiseasesForStage(
    String stageKey,
    String stageTitle,
    List<DiseaseInfo> diseases,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$_selectedCrop - $stageTitle',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.8,
                ),
                itemCount: diseases.length,
                itemBuilder: (context, index) {
                  return _buildAIDiseaseCard(diseases[index], stageKey);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCropDiagnosisSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.camera_alt,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  tr('Crop diagnosis'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            tr('Identify your crop\'s issue in a few seconds'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tr('Quickly identify the exact problem with your crop.'),
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _startDiagnosis,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.camera_alt, size: 20),
                  SizedBox(width: 8),
                  Text(
                    tr('Start Diagnosis'),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _startDiagnosis() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Start Crop Diagnosis')),
        content: Text(
          tr(
            'This will open the camera to capture images of your crop for AI-powered disease identification.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to AI disease detection camera
              Navigator.pushNamed(context, '/ai-disease-camera');
            },
            child: Text(tr('Open Camera')),
          ),
        ],
      ),
    );
  }
}

/// Custom painter for disease card decorative pattern
class _CardPatternPainter extends CustomPainter {
  final Color color;

  _CardPatternPainter(this.color);

  String tr(String text) => text;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    // Draw organic wave patterns
    for (var i = 0; i < 3; i++) {
      final path = Path();
      final yOffset = size.height * (0.2 + i * 0.3);

      path.moveTo(0, yOffset);
      path.quadraticBezierTo(
        size.width * 0.25,
        yOffset - 10,
        size.width * 0.5,
        yOffset,
      );
      path.quadraticBezierTo(
        size.width * 0.75,
        yOffset + 10,
        size.width,
        yOffset,
      );

      canvas.drawPath(path, paint);
    }

    // Draw small circles as spots
    final spotPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
      ..style = PaintingStyle.fill;

    for (var i = 0; i < 8; i++) {
      final x = (i * 29 + 15) % size.width;
      final y = (i * 37 + 20) % size.height;
      canvas.drawCircle(Offset(x, y), 3.0, spotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CardPatternPainter oldDelegate) =>
      color != oldDelegate.color;
}
