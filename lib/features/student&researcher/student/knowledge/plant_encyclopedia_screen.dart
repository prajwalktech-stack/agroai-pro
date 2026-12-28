// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '/services/translation/translation_mixin.dart';
import 'services/plant_encyclopedia_service.dart';

class PlantEncyclopediaScreen extends StatefulWidget {
  const PlantEncyclopediaScreen({super.key});

  @override
  State<PlantEncyclopediaScreen> createState() =>
      _PlantEncyclopediaScreenState();
}

class _PlantEncyclopediaScreenState extends State<PlantEncyclopediaScreen>
    with TranslationMixin {
  final PlantEncyclopediaService _service = PlantEncyclopediaService();
  final TextEditingController _searchController = TextEditingController();

  List<MapEntry<String, String>> _filteredPlants = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _preloadPlantEncyclopediaTranslations();
    _filteredPlants = PlantEncyclopediaService.plantList.entries.toList();
  }

  void _preloadPlantEncyclopediaTranslations() {
    // Screen title and search
    tr('🌿 Plant Encyclopedia');
    tr('Search plants...');
    tr('No plants found');
    tr('Try different keywords');

    // Loading and actions
    tr('Loading');
    tr('Loading information...');
    tr('AI Generating Details');
    tr('View Details');
    tr('Refresh data');
    tr('Share feature coming soon!');
    tr('Retry');
    tr('Error loading plant information');

    // Plant details sections
    tr('Growth Information');
    tr('🌱 Growth Information');
    tr('Seasonal Information');
    tr('📅 Seasonal Information');
    tr('Common Diseases');
    tr('🦠 Common Diseases');
    tr('Common Pests');
    tr('🐛 Common Pests');
    tr('Critical Growth Phases');
    tr('⏰ Critical Growth Phases');
    tr('Market Information');
    tr('💰 Market Information');
    tr('Medicinal Uses');
    tr('💊 Medicinal Uses');
    tr('Ayurvedic Uses');
    tr('☘️ Ayurvedic Uses');
    tr('Modern Medicine');
    tr('💊 Modern Medicine');
    tr('Nutritional Value');
    tr('🥗 Nutritional Value');
    tr('Cultural Significance');
    tr('🎭 Cultural Significance');

    // Growth information fields
    tr('Climate');
    tr('Soil Type');
    tr('Water Requirement');
    tr('Sunlight');
    tr('Growth Duration');
    tr('Sunlight Requirement');

    // Climate types
    tr('Tropical');
    tr('Subtropical');
    tr('Temperate');
    tr('Arid');
    tr('Semi-arid');
    tr('Mediterranean');
    tr('Cold');
    tr('Warm');
    tr('Hot');
    tr('Humid');
    tr('Dry');

    // Soil types
    tr('Loamy');
    tr('Sandy');
    tr('Clay');
    tr('Silty');
    tr('Peaty');
    tr('Chalky');
    tr('Well-drained');
    tr('Rich in organic matter');
    tr('Fertile soil');
    tr('Poor soil');

    // Water requirements
    tr('High');
    tr('Medium');
    tr('Low');
    tr('Moderate');
    tr('Regular watering');
    tr('Occasional watering');
    tr('Drought tolerant');
    tr('Water-loving');
    tr('Less water');

    // Sunlight requirements
    tr('Full sun');
    tr('Partial shade');
    tr('Full shade');
    tr('6-8 hours daily');
    tr('4-6 hours daily');
    tr('Shade tolerant');

    // Disease information
    tr('Severity');
    tr('Symptoms');
    tr('Causes');
    tr('Treatment');
    tr('Treatment:');
    tr('Prevention');
    tr('Control Methods');
    tr('Control Methods:');

    // Severity levels
    tr('Critical');
    tr('Very High');
    tr('Mild');

    // Pest information
    tr('Type');
    tr('Damage');
    tr('Control');
    tr('Biological control');
    tr('Chemical control');
    tr('Organic control');
    tr('Integrated pest management');

    // Pest types
    tr('Insect');
    tr('Fungus');
    tr('Bacteria');
    tr('Virus');
    tr('Nematode');
    tr('Mite');
    tr('Aphid');
    tr('Caterpillar');
    tr('Beetle');

    // Critical phases
    tr('Phase');
    tr('Duration');
    tr('Importance');
    tr('Care Required');
    tr('Care Required:');
    tr('Germination');
    tr('Seedling');
    tr('Vegetative');
    tr('Flowering');
    tr('Fruiting');
    tr('Maturity');
    tr('Harvest');

    // Market information
    tr('Price Range');
    tr('Unit');
    tr('Season');
    tr('Demand');
    tr('Demand Level');
    tr('Demand:');
    tr('Major Markets');
    tr('Major Markets:');
    tr('Export potential');
    tr('Local market');
    tr('International market');

    // Demand levels
    tr('Very High Demand');
    tr('High Demand');
    tr('Moderate Demand');
    tr('Low Demand');
    tr('Seasonal');
    tr('Year-round');

    // Units
    tr('per kg');
    tr('per quintal');
    tr('per ton');
    tr('per piece');
    tr('per dozen');
    tr('per bundle');

    // Medicinal uses
    tr('Condition');
    tr('Usage');
    tr('Preparation');
    tr('Dosage');
    tr('Benefits');
    tr('Benefits:');
    tr('Side effects');
    tr('Precautions');
    tr('Contraindications');

    // Common conditions
    tr('Diabetes');
    tr('Hypertension');
    tr('Digestive disorders');
    tr('Respiratory issues');
    tr('Skin problems');
    tr('Joint pain');
    tr('Inflammation');
    tr('Immunity');
    tr('Stress');
    tr('Anxiety');

    // Medicinal parts
    tr('Leaves');
    tr('Roots');
    tr('Flowers');
    tr('Fruits');
    tr('Seeds');
    tr('Bark');
    tr('Stems');
    tr('Whole plant');
    tr('Rhizome');
    tr('Tubers');

    // Preparation methods
    tr('Decoction');
    tr('Infusion');
    tr('Powder');
    tr('Paste');
    tr('Juice');
    tr('Extract');
    tr('Oil');
    tr('Tea');
    tr('Capsule');
    tr('Tablet');

    // Nutritional components
    tr('Vitamins');
    tr('Minerals');
    tr('Protein');
    tr('Fiber');
    tr('Carbohydrates');
    tr('Antioxidants');
    tr('Calcium');
    tr('Iron');
    tr('Vitamin C');
    tr('Vitamin A');

    // Plant names (common medicinal plants)
    tr('Ashwagandha');
    tr('Tulsi');
    tr('Neem');
    tr('Turmeric');
    tr('Ginger');
    tr('Aloe Vera');
    tr('Amla');
    tr('Moringa');
    tr('Mint');
    tr('Holy Basil');

    // Plant families
    tr('Family');
    tr('Family:');
    tr('Solanaceae');
    tr('Fabaceae');
    tr('Poaceae');
    tr('Brassicaceae');
    tr('Cucurbitaceae');
    tr('Malvaceae');
    tr('Rutaceae');

    // Scientific naming
    tr('Scientific Name');
    tr('Common Names');
    tr('Local Names');
    tr('Botanical Name');
    tr('Synonyms');

    // Plant characteristics
    tr('Description');
    tr('Height');
    tr('Spread');
    tr('Lifespan');
    tr('Growth habit');
    tr('Annual');
    tr('Perennial');
    tr('Biennial');
    tr('Herb');
    tr('Shrub');
    tr('Tree');
    tr('Vine');
    tr('Climber');

    // Additional information
    tr('Uses');
    tr('Cultivation');
    tr('Propagation');
    tr('Harvest time');
    tr('Storage');
    tr('Processing');
    tr('Value addition');
    tr('By-products');

    // Error and warning messages
    tr('Data Loading Failed');
    tr(
      'Unable to fetch plant information. Tap the refresh button above to try again.',
    );
    tr('Information temporarily unavailable');
    tr('Please try again');
    tr('Connection error');
    tr('Service unavailable');

    // Common UI elements
    tr('Close');
    tr('Cancel');
    tr('OK');
    tr('Save');
    tr('Share');
    tr('Back');
    tr('Next');
    tr('Previous');

    debugPrint('✅ Plant Encyclopedia Screen: All translations preloaded');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterPlants(String query) {
    setState(() {
      _searchQuery = query.toLowerCase();
      if (_searchQuery.isEmpty) {
        _filteredPlants = PlantEncyclopediaService.plantList.entries.toList();
      } else {
        _filteredPlants = PlantEncyclopediaService.plantList.entries
            .where((entry) => entry.key.toLowerCase().contains(_searchQuery))
            .toList();
      }
    });
  }

  Future<void> _showPlantDetails(String plantName) async {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                'Loading $plantName information...',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      size: 16,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'AI Generating Details',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    try {
      // Check cache first
      final prefs = await SharedPreferences.getInstance();
      final cacheKey =
          'plant_info_${plantName.replaceAll(' ', '_').toLowerCase()}';
      final cachedData = prefs.getString(cacheKey);
      final cacheDate = prefs.getString('${cacheKey}_date');
      final today = DateTime.now().toIso8601String().split('T')[0];

      PlantInfo plantInfo;

      if (cachedData != null && cacheDate == today) {
        // Use cached data
        plantInfo = PlantInfo.fromJson(json.decode(cachedData));
      } else {
        // Generate new data
        plantInfo = await _service.generatePlantInfo(plantName);

        // Cache the data
        await prefs.setString(cacheKey, json.encode(plantInfo.toJson()));
        await prefs.setString('${cacheKey}_date', today);
      }

      if (mounted) {
        Navigator.pop(context); // Close loading dialog

        // Show plant details
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (ctx) => PlantDetailsScreen(plantInfo: plantInfo),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading dialog

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading plant information: $e'),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => _showPlantDetails(plantName),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('🌿 Plant Encyclopedia')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(70),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: _filterPlants,
              decoration: InputDecoration(
                hintText: tr('Search plants...'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _filterPlants('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ),
      body: _filteredPlants.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    tr('No plants found'),
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('Try different keywords'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 1.1,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: _filteredPlants.length,
              itemBuilder: (ctx, i) {
                final entry = _filteredPlants[i];
                final plantName = entry.key;
                final emoji = entry.value;

                return Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: InkWell(
                    onTap: () => _showPlantDetails(plantName),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 70,
                            height: 70,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.green.shade300,
                                  Colors.green.shade500,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.green.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                emoji,
                                style: const TextStyle(fontSize: 36),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            plantName,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.info_outline,
                                  size: 12,
                                  color: Colors.green,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  tr('View Details'),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class PlantDetailsScreen extends StatelessWidget {
  final PlantInfo plantInfo;

  const PlantDetailsScreen({super.key, required this.plantInfo});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Check if this is showing fallback/loading data
    final isLoadingData =
        plantInfo.scientificName == 'Information temporarily unavailable' ||
        plantInfo.family == 'Please try again';

    return Scaffold(
      appBar: AppBar(
        title: Text(plantInfo.plantName),
        actions: [
          if (isLoadingData)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh data',
              onPressed: () {
                Navigator.pop(context); // Go back to retry
              },
            ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Share feature coming soon!')),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Show warning banner if data is loading/unavailable
            if (isLoadingData)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.orange.shade700,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Data Loading Failed',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.orange.shade900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Unable to fetch plant information. Tap the refresh button above to try again.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.orange.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // Header Card
            _buildHeaderCard(theme),
            const SizedBox(height: 24),

            // Growth Information
            _buildSection(theme, '🌱 Growth Information', [
              _buildInfoRow('Climate', plantInfo.climate),
              _buildInfoRow('Soil Type', plantInfo.soilType),
              _buildInfoRow('Water Requirement', plantInfo.waterRequirement),
              _buildInfoRow('Sunlight', plantInfo.sunlightRequirement),
              _buildInfoRow('Growth Duration', plantInfo.growthDuration),
            ]),

            // Seasonal Information
            if (plantInfo.seasonalInfo.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildListSection(
                theme,
                '📅 Seasonal Information',
                plantInfo.seasonalInfo,
                Colors.blue,
              ),
            ],

            // Common Diseases
            if (plantInfo.commonDiseases.isNotEmpty) ...[
              const SizedBox(height: 24),
              _buildDiseasesSection(theme),
            ],

            // Common Pests
            if (plantInfo.commonPests.isNotEmpty) ...[
              const SizedBox(height: 24),
              _buildPestsSection(theme),
            ],

            // Critical Phases
            if (plantInfo.criticalPhases.isNotEmpty) ...[
              const SizedBox(height: 24),
              _buildCriticalPhasesSection(theme),
            ],

            // Market Information
            const SizedBox(height: 24),
            _buildMarketSection(theme),

            // Medicinal Uses
            if (plantInfo.medicinalUses.isNotEmpty) ...[
              const SizedBox(height: 24),
              _buildMedicinalUsesSection(theme),
            ],

            // Ayurvedic & Modern Medicine
            if (plantInfo.ayurvedicUses.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildListSection(
                theme,
                '☘️ Ayurvedic Uses',
                plantInfo.ayurvedicUses,
                Colors.orange,
              ),
            ],
            if (plantInfo.modernMedicineUses.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildListSection(
                theme,
                '💊 Modern Medicine',
                plantInfo.modernMedicineUses,
                Colors.red,
              ),
            ],

            // Nutritional Value
            if (plantInfo.nutritionalValue.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildListSection(
                theme,
                '🥗 Nutritional Value',
                plantInfo.nutritionalValue,
                Colors.green,
              ),
            ],

            // Additional Information
            if (plantInfo.culturalSignificance.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildListSection(
                theme,
                '🎭 Cultural Significance',
                plantInfo.culturalSignificance,
                Colors.purple,
              ),
            ],

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(ThemeData theme) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.green.shade600, Colors.green.shade400],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              plantInfo.plantName,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              plantInfo.scientificName,
              style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.9),
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Family: ${plantInfo.family}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              plantInfo.description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.95),
                height: 1.5,
              ),
            ),
            if (plantInfo.commonNames.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: plantInfo.commonNames.map((name) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSection(ThemeData theme, String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 1,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: children),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }

  Widget _buildListSection(
    ThemeData theme,
    String title,
    List<String> items,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 1,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: items.map((item) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_circle, size: 18, color: color),
                      const SizedBox(width: 8),
                      Expanded(child: Text(item)),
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

  Widget _buildDiseasesSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '🦠 Common Diseases',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ...plantInfo.commonDiseases.map((disease) {
          return Card(
            elevation: 1,
            margin: const EdgeInsets.only(bottom: 12),
            child: ExpansionTile(
              leading: CircleAvatar(
                backgroundColor: _getSeverityColor(
                  disease.severity,
                ).withValues(alpha: 0.2),
                child: Icon(
                  Icons.warning,
                  color: _getSeverityColor(disease.severity),
                ),
              ),
              title: Text(
                disease.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('Severity: ${disease.severity}'),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDiseaseInfo('Symptoms', disease.symptoms),
                      const SizedBox(height: 8),
                      _buildDiseaseInfo('Causes', disease.causes),
                      const SizedBox(height: 12),
                      const Text(
                        'Treatment:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      ...disease.treatment.map((t) {
                        return Padding(
                          padding: const EdgeInsets.only(left: 8, bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• '),
                              Expanded(child: Text(t)),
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
        }),
      ],
    );
  }

  Widget _buildPestsSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '🐛 Common Pests',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ...plantInfo.commonPests.map((pest) {
          return Card(
            elevation: 1,
            margin: const EdgeInsets.only(bottom: 12),
            child: ExpansionTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.red,
                child: Icon(Icons.bug_report, color: Colors.white),
              ),
              title: Text(
                pest.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('Type: ${pest.type}'),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDiseaseInfo('Damage', pest.damage),
                      const SizedBox(height: 12),
                      const Text(
                        'Control Methods:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      ...pest.control.map((c) {
                        return Padding(
                          padding: const EdgeInsets.only(left: 8, bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• '),
                              Expanded(child: Text(c)),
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
        }),
      ],
    );
  }

  Widget _buildCriticalPhasesSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '⏰ Critical Growth Phases',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ...plantInfo.criticalPhases.map((phase) {
          return Card(
            elevation: 1,
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.access_time, color: Colors.orange),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          phase.phase,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Duration: ${phase.duration}'),
                  const SizedBox(height: 4),
                  Text(
                    phase.importance,
                    style: const TextStyle(fontStyle: FontStyle.italic),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Care Required:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  ...phase.careRequired.map((care) {
                    return Padding(
                      padding: const EdgeInsets.only(left: 8, top: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('✓ '),
                          Expanded(child: Text(care)),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildMarketSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '💰 Market Information',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 2,
          color: Colors.amber.shade50,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.trending_up,
                      color: Colors.green,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plantInfo.currentMarketValue.priceRange,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade700,
                            ),
                          ),
                          Text(
                            '${plantInfo.currentMarketValue.unit} - ${plantInfo.currentMarketValue.season}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Demand: ${plantInfo.currentMarketValue.demandLevel}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ),
                if (plantInfo.currentMarketValue.majorMarkets.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Major Markets:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: plantInfo.currentMarketValue.majorMarkets.map((
                      market,
                    ) {
                      return Chip(
                        label: Text(market),
                        visualDensity: VisualDensity.compact,
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMedicinalUsesSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '💊 Medicinal Uses',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ...plantInfo.medicinalUses.map((use) {
          return Card(
            elevation: 1,
            margin: const EdgeInsets.only(bottom: 12),
            child: ExpansionTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.blue,
                child: Icon(Icons.medication, color: Colors.white),
              ),
              title: Text(
                use.condition,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(use.usage),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDiseaseInfo('Preparation', use.preparation),
                      const SizedBox(height: 8),
                      _buildDiseaseInfo('Dosage', use.dosage),
                      const SizedBox(height: 12),
                      const Text(
                        'Benefits:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      ...use.benefits.map((b) {
                        return Padding(
                          padding: const EdgeInsets.only(left: 8, bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.check,
                                size: 16,
                                color: Colors.green,
                              ),
                              const SizedBox(width: 4),
                              Expanded(child: Text(b)),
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
        }),
      ],
    );
  }

  Widget _buildDiseaseInfo(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label:', style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(value),
      ],
    );
  }

  Color _getSeverityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.yellow;
      default:
        return Colors.grey;
    }
  }
}
