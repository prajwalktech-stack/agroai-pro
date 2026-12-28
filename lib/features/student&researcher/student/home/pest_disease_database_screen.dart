// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '/services/translation/translation_mixin.dart';

class PestDiseaseDatabaseScreen extends StatefulWidget {
  const PestDiseaseDatabaseScreen({super.key});

  @override
  State<PestDiseaseDatabaseScreen> createState() =>
      _PestDiseaseDatabaseScreenState();
}

class _PestDiseaseDatabaseScreenState extends State<PestDiseaseDatabaseScreen>
    with TranslationMixin, SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _searchQuery = '';
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    _preloadPestDiseaseDatabaseTranslations();
    _tabController = TabController(length: 4, vsync: this);
  }

  /// Preload all translations for Pest & Disease Database Screen
  /// Three-tier system: Google Translation API → Azure Translation API → Offline Static Translations
  void _preloadPestDiseaseDatabaseTranslations() {
    // Screen titles and tabs
    tr('Pest & Disease Database');
    tr('All Entries');
    tr('Datasets');
    tr('Trained Models');
    tr('Resources');

    // Search and filter
    tr('Search pests and diseases...');
    tr('All');
    tr('Fungal');
    tr('Bacterial');
    tr('Viral');
    tr('Insect');
    tr('entries found');
    tr('No results found');

    // Pest/Disease details
    tr('Affected Crops:');
    tr('Symptoms:');
    tr('Treatment & Management:');
    tr('Type');
    tr('Category');
    tr('Severity');

    // Severity levels
    tr('High');
    tr('Medium');
    tr('Low');

    // Disease/Pest types
    tr('Disease');
    tr('Pest');

    // Common diseases and pests (for display)
    tr('Tomato Late Blight');
    tr('Powdery Mildew');
    tr('Rice Blast');
    tr('Wheat Rust');
    tr('Aphids');
    tr('Whiteflies');
    tr('Corn Borer');
    tr('Fall Armyworm');
    tr('Bacterial Leaf Blight');
    tr('Citrus Canker');
    tr('Tomato Yellow Leaf Curl');
    tr('Papaya Ring Spot');

    // Crops
    tr('Tomato');
    tr('Potato');
    tr('Grape');
    tr('Cucumber');
    tr('Rose');
    tr('Wheat');
    tr('Rice');
    tr('Barley');
    tr('Cabbage');
    tr('Bean');
    tr('Pepper');
    tr('Cotton');
    tr('Corn');
    tr('Sorghum');
    tr('Maize');
    tr('Orange');
    tr('Lemon');
    tr('Lime');
    tr('Papaya');

    // Symptoms
    tr('Dark brown spots on leaves');
    tr('White fungal growth on leaf undersides');
    tr('Brown lesions on stems');
    tr('Fruit rot');
    tr('White powdery coating on leaves');
    tr('Yellowing of leaves');
    tr('Stunted growth');
    tr('Reduced yield');

    // Treatments
    tr('Remove infected plants');
    tr('Apply copper-based fungicides');
    tr('Improve air circulation');
    tr('Avoid overhead watering');
    tr('Apply sulfur-based fungicides');
    tr('Use neem oil spray');
    tr('Remove infected plant parts');
    tr('Ensure good air circulation');

    // Dataset related
    tr('PlantVillage Dataset');
    tr('Crop Disease Detection Dataset');
    tr('Rice Disease Dataset');
    tr('IP102 Pest Dataset');
    tr('Wheat Disease Dataset');
    tr('Image Dataset');
    tr('GitHub');
    tr('Kaggle');
    tr('Multiple crops');
    tr('Various crops');

    // Model related
    tr('PlantDoc Disease Classifier');
    tr('Plant Disease Detection Model');
    tr('Rice Disease Classifier');
    tr('Tomato Disease Detector');
    tr('Crop Pest Identifier');
    tr('TensorFlow');
    tr('PyTorch');
    tr('Keras');
    tr('Darknet/YOLO');
    tr('diseases');

    // Resources section
    tr('Educational Resources');
    tr('Research Institutions');
    tr('PlantVillage Research');
    tr('CABI Crop Protection');
    tr('FAO Integrated Pest Management');
    tr('Kaggle Plant Disease Competitions');
    tr('Papers with Code - Agriculture');
    tr('ICAR - Indian Council of Agricultural Research');
    tr('CGIAR Research');

    // Action messages
    tr('Could not open {url}');

    // Additional categories
    tr('Nematode');
    tr('Weed');
    tr('Mite');
    tr('Rodent');

    // Management strategies
    tr('Cultural Control');
    tr('Biological Control');
    tr('Chemical Control');
    tr('Integrated Pest Management');
    tr('Prevention');
    tr('Quarantine');

    // Tools and methods
    tr('Microscopy');
    tr('DNA Testing');
    tr('Visual Inspection');
    tr('Lab Analysis');
    tr('Field Scouting');

    // Research terms
    tr('Pathogen');
    tr('Vector');
    tr('Host Plant');
    tr('Disease Cycle');
    tr('Epidemiology');
    tr('Resistance');
    tr('Susceptibility');

    // Detection methods
    tr('Early Detection');
    tr('Monitoring');
    tr('Surveillance');
    tr('Diagnosis');
    tr('Identification');

    // Economic impact
    tr('Yield Loss');
    tr('Economic Damage');
    tr('Quality Reduction');
    tr('Market Impact');

    // Environmental factors
    tr('Temperature');
    tr('Humidity');
    tr('Rainfall');
    tr('Wind');
    tr('Soil Moisture');

    // Growth stages
    tr('Seedling');
    tr('Vegetative');
    tr('Flowering');
    tr('Fruiting');
    tr('Maturity');
    tr('Harvest');

    // Spread mechanisms
    tr('Wind-borne');
    tr('Water-borne');
    tr('Soil-borne');
    tr('Seed-borne');
    tr('Insect Vector');

    // Control timing
    tr('Pre-planting');
    tr('Post-planting');
    tr('Pre-harvest');
    tr('Post-harvest');
    tr('Seasonal');

    // Safety measures
    tr('Safety Precautions');
    tr('Personal Protective Equipment');
    tr('Chemical Safety');
    tr('Environmental Safety');

    // Documentation
    tr('Scientific Name');
    tr('Common Name');
    tr('Taxonomy');
    tr('Distribution');
    tr('Life Cycle');

    // Additional info
    tr('Description');
    tr('Size');
    tr('Framework');
    tr('Accuracy');
    tr('Platform');
    tr('Model Type');
    tr('URL');
    tr('Crops Affected');

    debugPrint('✅ Pest & Disease Database Screen: All translations preloaded');
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  final List<PestDisease> _pestDiseases = [
    // Common Crop Diseases
    PestDisease(
      name: 'Tomato Late Blight',
      type: 'Disease',
      category: 'Fungal',
      scientificName: 'Phytophthora infestans',
      affectedCrops: ['Tomato', 'Potato'],
      symptoms: [
        'Dark brown spots on leaves',
        'White fungal growth on leaf undersides',
        'Brown lesions on stems',
        'Fruit rot',
      ],
      treatment: [
        'Remove infected plants',
        'Apply copper-based fungicides',
        'Improve air circulation',
        'Avoid overhead watering',
      ],
      severity: 'High',
      icon: Icons.coronavirus,
      color: Colors.red,
    ),
    PestDisease(
      name: 'Powdery Mildew',
      type: 'Disease',
      category: 'Fungal',
      scientificName: 'Multiple species',
      affectedCrops: ['Grape', 'Cucumber', 'Rose', 'Wheat'],
      symptoms: [
        'White powdery coating on leaves',
        'Yellowing of leaves',
        'Stunted growth',
        'Reduced yield',
      ],
      treatment: [
        'Apply sulfur-based fungicides',
        'Use neem oil spray',
        'Remove infected plant parts',
        'Ensure good air circulation',
      ],
      severity: 'Medium',
      icon: Icons.cloud,
      color: Colors.orange,
    ),
    PestDisease(
      name: 'Rice Blast',
      type: 'Disease',
      category: 'Fungal',
      scientificName: 'Magnaporthe oryzae',
      affectedCrops: ['Rice'],
      symptoms: [
        'Diamond-shaped lesions on leaves',
        'Brown spots with gray centers',
        'Neck rot in severe cases',
        'Grain discoloration',
      ],
      treatment: [
        'Use resistant varieties',
        'Apply systemic fungicides',
        'Proper water management',
        'Balanced fertilization',
      ],
      severity: 'High',
      icon: Icons.grass,
      color: Colors.red,
    ),
    PestDisease(
      name: 'Wheat Rust',
      type: 'Disease',
      category: 'Fungal',
      scientificName: 'Puccinia spp.',
      affectedCrops: ['Wheat', 'Barley'],
      symptoms: [
        'Orange-red pustules on leaves',
        'Yellow spots around pustules',
        'Premature leaf drop',
        'Reduced grain quality',
      ],
      treatment: [
        'Plant rust-resistant varieties',
        'Apply foliar fungicides',
        'Early detection and treatment',
        'Crop rotation',
      ],
      severity: 'High',
      icon: Icons.coronavirus_outlined,
      color: Colors.red,
    ),

    // Common Pests
    PestDisease(
      name: 'Aphids',
      type: 'Pest',
      category: 'Insect',
      scientificName: 'Aphidoidea',
      affectedCrops: ['Cabbage', 'Rose', 'Bean', 'Pepper'],
      symptoms: [
        'Curled or distorted leaves',
        'Sticky honeydew on plants',
        'Presence of ants',
        'Stunted plant growth',
      ],
      treatment: [
        'Spray with insecticidal soap',
        'Introduce ladybugs',
        'Use neem oil',
        'Remove with water spray',
      ],
      severity: 'Medium',
      icon: Icons.bug_report,
      color: Colors.orange,
    ),
    PestDisease(
      name: 'Whiteflies',
      type: 'Pest',
      category: 'Insect',
      scientificName: 'Aleyrodidae',
      affectedCrops: ['Tomato', 'Cotton', 'Cucumber'],
      symptoms: [
        'Small white insects on leaf undersides',
        'Yellow sticky substance on leaves',
        'Yellowing and wilting leaves',
        'Reduced plant vigor',
      ],
      treatment: [
        'Use yellow sticky traps',
        'Apply neem oil',
        'Introduce natural predators',
        'Vacuum small populations',
      ],
      severity: 'Medium',
      icon: Icons.pest_control,
      color: Colors.orange,
    ),
    PestDisease(
      name: 'Corn Borer',
      type: 'Pest',
      category: 'Insect',
      scientificName: 'Ostrinia nubilalis',
      affectedCrops: ['Corn', 'Sorghum'],
      symptoms: [
        'Holes in corn stalks',
        'Broken or damaged tassels',
        'Presence of larvae',
        'Reduced ear formation',
      ],
      treatment: [
        'Use Bt-based insecticides',
        'Plant resistant varieties',
        'Destroy crop residues',
        'Timely planting',
      ],
      severity: 'High',
      icon: Icons.bug_report_outlined,
      color: Colors.red,
    ),
    PestDisease(
      name: 'Fall Armyworm',
      type: 'Pest',
      category: 'Insect',
      scientificName: 'Spodoptera frugiperda',
      affectedCrops: ['Maize', 'Rice', 'Sorghum'],
      symptoms: [
        'Irregular holes in leaves',
        'Presence of caterpillars',
        'Frass (insect waste) on plants',
        'Damaged whorls in maize',
      ],
      treatment: [
        'Apply biological pesticides',
        'Use pheromone traps',
        'Hand-pick larvae',
        'Spray neem-based products',
      ],
      severity: 'High',
      icon: Icons.bug_report,
      color: Colors.red,
    ),

    // Bacterial Diseases
    PestDisease(
      name: 'Bacterial Leaf Blight',
      type: 'Disease',
      category: 'Bacterial',
      scientificName: 'Xanthomonas oryzae',
      affectedCrops: ['Rice'],
      symptoms: [
        'Yellow to white lesions on leaves',
        'Leaf wilting',
        'Bacterial ooze from leaves',
        'Reduced yield',
      ],
      treatment: [
        'Use disease-free seeds',
        'Apply copper-based bactericides',
        'Maintain proper drainage',
        'Remove infected plants',
      ],
      severity: 'High',
      icon: Icons.water_damage,
      color: Colors.red,
    ),
    PestDisease(
      name: 'Citrus Canker',
      type: 'Disease',
      category: 'Bacterial',
      scientificName: 'Xanthomonas citri',
      affectedCrops: ['Orange', 'Lemon', 'Lime'],
      symptoms: [
        'Raised corky lesions on fruit',
        'Brown spots on leaves',
        'Premature fruit drop',
        'Defoliation',
      ],
      treatment: [
        'Remove infected plant parts',
        'Apply copper sprays',
        'Use windbreaks',
        'Plant resistant varieties',
      ],
      severity: 'High',
      icon: Icons.circle,
      color: Colors.red,
    ),

    // Viral Diseases
    PestDisease(
      name: 'Tomato Yellow Leaf Curl',
      type: 'Disease',
      category: 'Viral',
      scientificName: 'Begomovirus',
      affectedCrops: ['Tomato'],
      symptoms: [
        'Yellowing and curling of leaves',
        'Stunted plant growth',
        'Reduced flowering',
        'Small, deformed fruits',
      ],
      treatment: [
        'Control whitefly vectors',
        'Use virus-resistant varieties',
        'Remove infected plants',
        'Use reflective mulches',
      ],
      severity: 'High',
      icon: Icons.block,
      color: Colors.red,
    ),
    PestDisease(
      name: 'Papaya Ring Spot',
      type: 'Disease',
      category: 'Viral',
      scientificName: 'Potyvirus',
      affectedCrops: ['Papaya', 'Cucumber'],
      symptoms: [
        'Ring spots on fruits',
        'Mosaic pattern on leaves',
        'Stunted growth',
        'Reduced fruit quality',
      ],
      treatment: [
        'Remove infected plants',
        'Control aphid vectors',
        'Use virus-free planting material',
        'Plant resistant varieties',
      ],
      severity: 'High',
      icon: Icons.warning,
      color: Colors.red,
    ),
  ];

  final List<Dataset> _datasets = [
    Dataset(
      name: 'PlantVillage Dataset',
      description:
          'Over 54,000 images of healthy and diseased plant leaves across 38 categories',
      type: 'Image Dataset',
      size: '~2GB',
      url: 'https://github.com/spMohanty/PlantVillage-Dataset',
      platform: 'GitHub',
      crops: ['Tomato', 'Potato', 'Corn', 'Apple', 'Grape'],
      icon: Icons.dataset,
      color: Colors.green,
    ),
    Dataset(
      name: 'Crop Disease Detection Dataset',
      description:
          'Kaggle dataset with images of various crop diseases for deep learning',
      type: 'Image Dataset',
      size: '~1.5GB',
      url:
          'https://www.kaggle.com/datasets/vipoooool/new-plant-diseases-dataset',
      platform: 'Kaggle',
      crops: ['Multiple crops'],
      icon: Icons.storage,
      color: Colors.blue,
    ),
    Dataset(
      name: 'Rice Disease Dataset',
      description:
          'Specialized dataset for rice disease classification with 10,000+ images',
      type: 'Image Dataset',
      size: '~500MB',
      url: 'https://github.com/aldrin233/RiceBlast-Dataset',
      platform: 'GitHub',
      crops: ['Rice'],
      icon: Icons.grass,
      color: Colors.amber,
    ),
    Dataset(
      name: 'IP102 Pest Dataset',
      description:
          'Large-scale benchmark dataset for agricultural pest recognition with 102 categories',
      type: 'Image Dataset',
      size: '~15GB',
      url: 'https://github.com/xpwu95/IP102',
      platform: 'GitHub',
      crops: ['Various crops'],
      icon: Icons.bug_report,
      color: Colors.orange,
    ),
    Dataset(
      name: 'Wheat Disease Dataset',
      description:
          'Dataset containing images of wheat diseases including rust, blight, and more',
      type: 'Image Dataset',
      size: '~800MB',
      url: 'https://www.kaggle.com/datasets/olyadgetch/wheat-leaf-dataset',
      platform: 'Kaggle',
      crops: ['Wheat'],
      icon: Icons.grain,
      color: Colors.brown,
    ),
  ];

  final List<TrainedModel> _trainedModels = [
    TrainedModel(
      name: 'PlantDoc Disease Classifier',
      description:
          'Pre-trained model for detecting 27 plant diseases using ResNet50 architecture',
      framework: 'TensorFlow',
      accuracy: '96.8%',
      url: 'https://github.com/pratikkayal/PlantDoc-Object-Detection',
      platform: 'GitHub',
      modelType: 'CNN',
      diseases: 27,
      icon: Icons.psychology,
      color: Colors.purple,
    ),
    TrainedModel(
      name: 'Plant Disease Detection Model',
      description:
          'PyTorch implementation for classifying plant diseases with MobileNetV2',
      framework: 'PyTorch',
      accuracy: '95.3%',
      url:
          'https://github.com/MuhammedBuyukkinaci/Plant-Disease-Classification-with-PyTorch',
      platform: 'GitHub',
      modelType: 'CNN',
      diseases: 38,
      icon: Icons.model_training,
      color: Colors.indigo,
    ),
    TrainedModel(
      name: 'Rice Disease Classifier',
      description:
          'Specialized model for rice disease detection using EfficientNet',
      framework: 'Keras',
      accuracy: '94.2%',
      url: 'https://github.com/aldrin233/rice-disease-classification',
      platform: 'GitHub',
      modelType: 'EfficientNet',
      diseases: 10,
      icon: Icons.agriculture,
      color: Colors.teal,
    ),
    TrainedModel(
      name: 'Tomato Disease Detector',
      description: 'Real-time tomato disease detection using YOLO architecture',
      framework: 'Darknet/YOLO',
      accuracy: '92.5%',
      url: 'https://github.com/spMohanty/tomato-disease-detection',
      platform: 'GitHub',
      modelType: 'YOLO',
      diseases: 10,
      icon: Icons.circle,
      color: Colors.red,
    ),
    TrainedModel(
      name: 'Crop Pest Identifier',
      description: 'Multi-class pest detection model using Vision Transformer',
      framework: 'PyTorch',
      accuracy: '91.7%',
      url: 'https://github.com/Computer-Vision-Projects/pest-detection',
      platform: 'GitHub',
      modelType: 'Vision Transformer',
      diseases: 102,
      icon: Icons.pest_control,
      color: Colors.orange,
    ),
  ];

  final List<String> _categories = [
    'All',
    'Fungal',
    'Bacterial',
    'Viral',
    'Insect',
  ];

  List<PestDisease> get _filteredPestDiseases {
    var filtered = _pestDiseases;

    // Filter by category
    if (_selectedCategory != 'All') {
      filtered = filtered
          .where((pd) => pd.category == _selectedCategory)
          .toList();
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where(
            (pd) =>
                pd.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                pd.scientificName.toLowerCase().contains(
                  _searchQuery.toLowerCase(),
                ) ||
                pd.affectedCrops.any(
                  (crop) =>
                      crop.toLowerCase().contains(_searchQuery.toLowerCase()),
                ),
          )
          .toList();
    }

    return filtered;
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not open $url')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Pest & Disease Database')),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: [
            Tab(icon: const Icon(Icons.list), text: tr('All Entries')),
            Tab(icon: const Icon(Icons.dataset), text: tr('Datasets')),
            Tab(
              icon: const Icon(Icons.model_training),
              text: tr('Trained Models'),
            ),
            Tab(icon: const Icon(Icons.info), text: tr('Resources')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPestDiseaseList(),
          _buildDatasetsList(),
          _buildTrainedModelsList(),
          _buildResourcesTab(),
        ],
      ),
    );
  }

  Widget _buildPestDiseaseList() {
    return Column(
      children: [
        // Search Bar
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: InputDecoration(
              hintText: tr('Search pests and diseases...'),
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
            ),
            onChanged: (value) {
              setState(() => _searchQuery = value);
            },
          ),
        ),

        // Category Filter
        SizedBox(
          height: 50,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (ctx, i) {
              final cat = _categories[i];
              final isSelected = cat == _selectedCategory;
              return FilterChip(
                label: Text(cat),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() => _selectedCategory = cat);
                },
              );
            },
          ),
        ),

        const SizedBox(height: 8),

        // Results Count
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${_filteredPestDiseases.length} ${tr("entries found")}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),

        const SizedBox(height: 8),

        // Pest/Disease Cards
        Expanded(
          child: _filteredPestDiseases.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(tr('No results found')),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _filteredPestDiseases.length,
                  itemBuilder: (ctx, i) {
                    return _buildPestDiseaseCard(_filteredPestDiseases[i]);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildPestDiseaseCard(PestDisease pd) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: pd.color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(pd.icon, color: pd.color, size: 28),
        ),
        title: Text(
          pd.name,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              pd.scientificName,
              style: theme.textTheme.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: pd.color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    pd.type,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: pd.color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _getSeverityColor(
                      pd.severity,
                    ).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    pd.severity,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: _getSeverityColor(pd.severity),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Affected Crops
                Text(
                  tr('Affected Crops:'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: pd.affectedCrops.map((crop) {
                    return Chip(
                      label: Text(crop),
                      avatar: const Icon(Icons.eco, size: 16),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // Symptoms
                Text(
                  tr('Symptoms:'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                ...pd.symptoms.map((symptom) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.circle, size: 8, color: pd.color),
                        const SizedBox(width: 8),
                        Expanded(child: Text(symptom)),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 16),

                // Treatment
                Text(
                  tr('Treatment & Management:'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                ...pd.treatment.map((treat) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          size: 16,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(treat)),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDatasetsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _datasets.length,
      itemBuilder: (ctx, i) {
        final dataset = _datasets[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () => _openUrl(dataset.url),
            borderRadius: BorderRadius.circular(12),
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
                          color: dataset.color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          dataset.icon,
                          color: dataset.color,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dataset.name,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: dataset.color.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    dataset.platform,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: dataset.color,
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  dataset.size,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.open_in_new, color: dataset.color),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(dataset.description),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: dataset.crops.map((crop) {
                      return Chip(
                        label: Text(crop),
                        visualDensity: VisualDensity.compact,
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTrainedModelsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _trainedModels.length,
      itemBuilder: (ctx, i) {
        final model = _trainedModels[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () => _openUrl(model.url),
            borderRadius: BorderRadius.circular(12),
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
                          color: model.color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(model.icon, color: model.color, size: 28),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              model.name,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: model.color.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    model.framework,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: model.color,
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.star,
                                  size: 14,
                                  color: Colors.amber,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  model.accuracy,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.open_in_new, color: model.color),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(model.description),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.category,
                              size: 14,
                              color: Colors.blue,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              model.modelType,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.blue,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${model.diseases} ${tr("diseases")}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildResourcesTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Educational Resources'),
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          _buildResourceCard(
            'PlantVillage Research',
            'Comprehensive plant disease research and solutions',
            'https://plantvillage.psu.edu/',
            Icons.science,
            Colors.green,
          ),
          _buildResourceCard(
            'CABI Crop Protection',
            'Global crop protection knowledge and pest management',
            'https://www.cabi.org/what-we-do/crop-protection/',
            Icons.security,
            Colors.blue,
          ),
          _buildResourceCard(
            'FAO Integrated Pest Management',
            'Sustainable pest management practices and guidelines',
            'https://www.fao.org/pest-and-pesticide-management/ipm/integrated-pest-management/en/',
            Icons.eco,
            Colors.teal,
          ),
          _buildResourceCard(
            'Kaggle Plant Disease Competitions',
            'Machine learning competitions for plant disease detection',
            'https://www.kaggle.com/competitions?search=plant+disease',
            Icons.emoji_events,
            Colors.orange,
          ),
          _buildResourceCard(
            'Papers with Code - Agriculture',
            'Latest research papers and code implementations',
            'https://paperswithcode.com/task/plant-disease-detection',
            Icons.article,
            Colors.purple,
          ),

          const SizedBox(height: 24),
          Text(
            tr('Research Institutions'),
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          _buildResourceCard(
            'ICAR - Indian Council of Agricultural Research',
            'Leading agricultural research institution in India',
            'https://icar.org.in/',
            Icons.account_balance,
            Colors.indigo,
          ),
          _buildResourceCard(
            'CGIAR Research',
            'Global agricultural research partnership',
            'https://www.cgiar.org/',
            Icons.public,
            Colors.cyan,
          ),
        ],
      ),
    );
  }

  Widget _buildResourceCard(
    String title,
    String description,
    String url,
    IconData icon,
    Color color,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _openUrl(url),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(Icons.open_in_new, color: color),
            ],
          ),
        ),
      ),
    );
  }

  Color _getSeverityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }
}

// Data Models
class PestDisease {
  final String name;
  final String type;
  final String category;
  final String scientificName;
  final List<String> affectedCrops;
  final List<String> symptoms;
  final List<String> treatment;
  final String severity;
  final IconData icon;
  final Color color;

  PestDisease({
    required this.name,
    required this.type,
    required this.category,
    required this.scientificName,
    required this.affectedCrops,
    required this.symptoms,
    required this.treatment,
    required this.severity,
    required this.icon,
    required this.color,
  });
}

class Dataset {
  final String name;
  final String description;
  final String type;
  final String size;
  final String url;
  final String platform;
  final List<String> crops;
  final IconData icon;
  final Color color;

  Dataset({
    required this.name,
    required this.description,
    required this.type,
    required this.size,
    required this.url,
    required this.platform,
    required this.crops,
    required this.icon,
    required this.color,
  });
}

class TrainedModel {
  final String name;
  final String description;
  final String framework;
  final String accuracy;
  final String url;
  final String platform;
  final String modelType;
  final int diseases;
  final IconData icon;
  final Color color;

  TrainedModel({
    required this.name,
    required this.description,
    required this.framework,
    required this.accuracy,
    required this.url,
    required this.platform,
    required this.modelType,
    required this.diseases,
    required this.icon,
    required this.color,
  });
}
