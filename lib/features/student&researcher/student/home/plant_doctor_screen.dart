// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'services/plant_doctor_service.dart';
import '/services/translation/translation_mixin.dart';

class PlantDoctorScreen extends StatefulWidget {
  const PlantDoctorScreen({super.key});

  @override
  State<PlantDoctorScreen> createState() => _PlantDoctorScreenState();
}

class _PlantDoctorScreenState extends State<PlantDoctorScreen>
    with TranslationMixin {
  final PlantDoctorService _plantDoctorService = PlantDoctorService();
  final ImagePicker _imagePicker = ImagePicker();

  File? _selectedImage;
  PlantAnalysisResult? _analysisResult;
  bool _isAnalyzing = false;

  @override
  void initState() {
    super.initState();
    _preloadPlantDoctorTranslations();
  }

  /// Preload all translations for Plant Doctor Screen
  /// Three-tier system: Google Translation API → Azure Translation API → Offline Static Translations
  void _preloadPlantDoctorTranslations() {
    // Screen titles and headers
    tr('Plant Doctor AI');
    tr('Analyze Again');
    tr('Add Photo');
    tr('New Photo');

    // Image source selection
    tr('Select Image Source');
    tr('Take Photo');
    tr('Use camera to capture plant image');
    tr('Choose from Gallery');
    tr('Select existing photo from gallery');

    // Empty state
    tr('Upload or capture a plant image for comprehensive AI-powered analysis');

    // Features list
    tr('Disease Detection');
    tr('Identify plant diseases and pests');
    tr('Medicinal Information');
    tr('Learn medicinal uses and properties');
    tr('Market Value');
    tr('Get current market prices and trends');
    tr('Research Topics');
    tr('Discover study opportunities');

    // Analysis status
    tr('Analyzing plant...');
    tr('AI is examining the image for comprehensive analysis');

    // Health status section
    tr('Health Status');
    tr('Disease Identified');
    tr('Description');
    tr('Severity Level');
    tr('Symptoms');
    tr('Causes');
    tr('Treatment & Prevention');

    // Medicinal section
    tr('Medicinal Information');
    tr('Traditional Uses');
    tr('Medicinal Parts');
    tr('Active Compounds');
    tr('Therapeutic Properties');
    tr('Dosage Information');
    tr('⚠️ Precautions & Safety');

    // Market section
    tr('Market Information');
    tr('Current Market Price');
    tr('Market Demand');
    tr('Best Selling Regions');
    tr('Seasonal Pricing');
    tr('Market Trends');

    // Research section
    tr('Research & Academic');
    tr('Research Applications');
    tr('Study Topics');
    tr('Academic References');
    tr('Agricultural Importance');
    tr('Environmental Impact');

    // Cultivation section
    tr('Cultivation Guide');
    tr('Ideal Climate');
    tr('Soil Requirements');
    tr('Watering Needs');
    tr('Growth Cycle');
    tr('Cultivation Tips');

    // Metadata
    tr('Analysis Confidence');
    tr('Common names');

    // Error messages
    tr('Error accessing camera: {error}');
    tr('Error accessing gallery: {error}');
    tr('Analysis failed: {error}');

    // Plant status
    tr('Healthy');
    tr('Diseased');
    tr('Stressed');
    tr('Nutrient Deficiency');
    tr('Pest Infestation');

    // Severity levels
    tr('High');
    tr('Medium');
    tr('Low');
    tr('Critical');
    tr('Mild');

    // Disease types
    tr('Fungal');
    tr('Bacterial');
    tr('Viral');
    tr('Pest');
    tr('Nutritional');
    tr('Environmental');

    // Treatment methods
    tr('Chemical Control');
    tr('Organic Treatment');
    tr('Biological Control');
    tr('Cultural Practices');
    tr('Integrated Pest Management');

    // Medicinal properties
    tr('Anti-inflammatory');
    tr('Antimicrobial');
    tr('Antioxidant');
    tr('Analgesic');
    tr('Digestive');
    tr('Immunity Booster');

    // Plant parts
    tr('Leaves');
    tr('Roots');
    tr('Flowers');
    tr('Fruits');
    tr('Seeds');
    tr('Bark');
    tr('Stems');
    tr('Whole Plant');

    // Market terms
    tr('High Demand');
    tr('Moderate Demand');
    tr('Low Demand');
    tr('Seasonal');
    tr('Year-round');
    tr('Export Quality');
    tr('Domestic Market');

    // Climate types
    tr('Tropical');
    tr('Subtropical');
    tr('Temperate');
    tr('Arid');
    tr('Mediterranean');

    // Soil types
    tr('Loamy');
    tr('Sandy');
    tr('Clay');
    tr('Well-drained');
    tr('Rich in Organic Matter');

    // Watering
    tr('Regular');
    tr('Moderate');
    tr('Low');
    tr('High');
    tr('Drought Tolerant');

    // Growth stages
    tr('Germination');
    tr('Seedling');
    tr('Vegetative');
    tr('Flowering');
    tr('Fruiting');
    tr('Maturity');
    tr('Harvest');

    // Research areas
    tr('Phytochemistry');
    tr('Pharmacology');
    tr('Ethnobotany');
    tr('Conservation');
    tr('Biotechnology');
    tr('Genetics');

    // Image quality
    tr('Good Image Quality');
    tr('Low Image Quality');
    tr('Blurry Image');
    tr('Poor Lighting');
    tr('Multiple Plants Detected');

    // Confidence levels
    tr('Very High');
    tr('High Confidence');
    tr('Moderate Confidence');
    tr('Low Confidence');

    // Additional info
    tr('Scientific Name');
    tr('Common Name');
    tr('Family');
    tr('Native Region');
    tr('Distribution');

    debugPrint('✅ Plant Doctor Screen: All translations preloaded');
  }

  /// Pick image from camera
  Future<void> _pickFromCamera() async {
    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (photo != null) {
        setState(() {
          _selectedImage = File(photo.path);
          _analysisResult = null;
        });
        await _analyzeImage();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error accessing camera: $e')));
      }
    }
  }

  /// Pick image from gallery
  Future<void> _pickFromGallery() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
          _analysisResult = null;
        });
        await _analyzeImage();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error accessing gallery: $e')));
      }
    }
  }

  /// Analyze the selected image
  Future<void> _analyzeImage() async {
    if (_selectedImage == null) return;

    setState(() {
      _isAnalyzing = true;
      _analysisResult = null;
    });

    try {
      final result = await _plantDoctorService.analyzePlantImage(
        _selectedImage!,
      );
      if (mounted) {
        setState(() {
          _analysisResult = result;
          _isAnalyzing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isAnalyzing = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Analysis failed: $e')));
      }
    }
  }

  /// Show image source selection dialog
  Future<void> _showImageSourceDialog() async {
    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tr('Select Image Source'),
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.camera_alt, color: Colors.blue),
                  ),
                  title: Text(tr('Take Photo')),
                  subtitle: Text(tr('Use camera to capture plant image')),
                  onTap: () {
                    Navigator.pop(context);
                    _pickFromCamera();
                  },
                ),
                const SizedBox(height: 10),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.photo_library, color: Colors.green),
                  ),
                  title: Text(tr('Choose from Gallery')),
                  subtitle: Text(tr('Select existing photo from gallery')),
                  onTap: () {
                    Navigator.pop(context);
                    _pickFromGallery();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.local_hospital, color: Colors.green),
            const SizedBox(width: 8),
            Text(tr('Plant Doctor AI')),
          ],
        ),
        actions: [
          if (_selectedImage != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: tr('Analyze Again'),
              onPressed: _isAnalyzing ? null : _analyzeImage,
            ),
        ],
      ),
      body: _selectedImage == null
          ? _buildEmptyState(theme)
          : _buildAnalysisView(theme),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showImageSourceDialog,
        icon: const Icon(Icons.add_a_photo),
        label: Text(tr(_selectedImage == null ? 'Add Photo' : 'New Photo')),
      ),
    );
  }

  /// Build empty state when no image is selected
  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.local_hospital,
                size: 100,
                color: Colors.green.shade600,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              tr('Plant Doctor AI'),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              tr(
                'Upload or capture a plant image for comprehensive AI-powered analysis',
              ),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 32),
            _buildFeaturesList(theme),
          ],
        ),
      ),
    );
  }

  /// Build features list
  Widget _buildFeaturesList(ThemeData theme) {
    final features = [
      {
        'icon': Icons.search,
        'title': tr('Disease Detection'),
        'subtitle': tr('Identify plant diseases and pests'),
      },
      {
        'icon': Icons.medical_services,
        'title': tr('Medicinal Information'),
        'subtitle': tr('Learn medicinal uses and properties'),
      },
      {
        'icon': Icons.attach_money,
        'title': tr('Market Value'),
        'subtitle': tr('Get current market prices and trends'),
      },
      {
        'icon': Icons.school,
        'title': tr('Research Topics'),
        'subtitle': tr('Discover study opportunities'),
      },
    ];

    return Column(
      children: features.map((feature) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  feature['icon'] as IconData,
                  color: Colors.green.shade700,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      feature['title'] as String,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      feature['subtitle'] as String,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  /// Build analysis view with results
  Widget _buildAnalysisView(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image preview
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(
              _selectedImage!,
              height: 300,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 24),

          // Analysis status
          if (_isAnalyzing)
            _buildAnalyzingCard(theme)
          else if (_analysisResult != null)
            _buildResultsCard(theme),
        ],
      ),
    );
  }

  /// Build analyzing indicator
  Widget _buildAnalyzingCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              tr('Analyzing plant...'),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr('AI is examining the image for comprehensive analysis'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build results card with all analysis information
  Widget _buildResultsCard(ThemeData theme) {
    final result = _analysisResult!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with plant name
        _buildSectionHeader(
          theme,
          icon: Icons.eco,
          title: result.plantName,
          subtitle: result.scientificName,
          color: Colors.green,
        ),
        const SizedBox(height: 8),
        if (result.commonNames.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 16),
            child: Text(
              '${tr('Common names')}: ${result.commonNames}',
              style: theme.textTheme.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),

        // Disease Detection Section
        _buildDiseaseSection(theme, result),
        const SizedBox(height: 24),

        // Medicinal Information Section
        _buildMedicinalSection(theme, result),
        const SizedBox(height: 24),

        // Market Information Section
        _buildMarketSection(theme, result),
        const SizedBox(height: 24),

        // Research & Academic Section
        _buildResearchSection(theme, result),
        const SizedBox(height: 24),

        // Cultivation Information Section
        _buildCultivationSection(theme, result),
        const SizedBox(height: 24),

        // Confidence and timestamp
        _buildMetadataCard(theme, result),
        const SizedBox(height: 80), // Space for FAB
      ],
    );
  }

  /// Build section header
  Widget _buildSectionHeader(
    ThemeData theme, {
    required IconData icon,
    required String title,
    String? subtitle,
    required Color color,
  }) {
    return Card(
      color: color.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build disease detection section
  Widget _buildDiseaseSection(ThemeData theme, PlantAnalysisResult result) {
    final isDiseased = result.diseaseStatus.toLowerCase() == 'diseased';
    final color = isDiseased ? Colors.red : Colors.green;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          theme,
          icon: isDiseased ? Icons.warning : Icons.check_circle,
          title: tr('Health Status'),
          subtitle: result.diseaseStatus,
          color: color,
        ),
        const SizedBox(height: 12),

        if (isDiseased && result.diseaseName != null) ...[
          _buildInfoCard(
            theme,
            title: tr('Disease Identified'),
            content: result.diseaseName!,
            icon: Icons.bug_report,
            color: Colors.red,
          ),
          const SizedBox(height: 12),

          if (result.diseaseDescription != null)
            _buildInfoCard(
              theme,
              title: tr('Description'),
              content: result.diseaseDescription!,
              icon: Icons.description,
              color: Colors.orange,
            ),
          const SizedBox(height: 12),

          _buildInfoCard(
            theme,
            title: tr('Severity Level'),
            content: result.severityLevel,
            icon: Icons.speed,
            color: _getSeverityColor(result.severityLevel),
          ),
          const SizedBox(height: 12),
        ],

        if (result.diseaseSymptoms.isNotEmpty)
          _buildListCard(
            theme,
            title: tr('Symptoms'),
            items: result.diseaseSymptoms,
            icon: Icons.healing,
            color: Colors.orange,
          ),
        const SizedBox(height: 12),

        if (result.diseaseCauses.isNotEmpty)
          _buildListCard(
            theme,
            title: tr('Causes'),
            items: result.diseaseCauses,
            icon: Icons.info,
            color: Colors.blue,
          ),
        const SizedBox(height: 12),

        if (result.treatmentRecommendations.isNotEmpty)
          _buildListCard(
            theme,
            title: tr('Treatment & Prevention'),
            items: result.treatmentRecommendations,
            icon: Icons.medical_services,
            color: Colors.green,
          ),
      ],
    );
  }

  /// Build medicinal information section
  Widget _buildMedicinalSection(ThemeData theme, PlantAnalysisResult result) {
    if (result.medicinalUses.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          theme,
          icon: Icons.medication,
          title: tr('Medicinal Information'),
          color: Colors.purple,
        ),
        const SizedBox(height: 12),

        _buildListCard(
          theme,
          title: tr('Traditional Uses'),
          items: result.medicinalUses,
          icon: Icons.local_pharmacy,
          color: Colors.purple,
        ),
        const SizedBox(height: 12),

        if (result.medicineParts.isNotEmpty)
          _buildListCard(
            theme,
            title: tr('Medicinal Parts'),
            items: result.medicineParts,
            icon: Icons.spa,
            color: Colors.green,
          ),
        const SizedBox(height: 12),

        if (result.activeCompounds.isNotEmpty)
          _buildListCard(
            theme,
            title: tr('Active Compounds'),
            items: result.activeCompounds,
            icon: Icons.science,
            color: Colors.blue,
          ),
        const SizedBox(height: 12),

        if (result.therapeuticProperties.isNotEmpty)
          _buildListCard(
            theme,
            title: tr('Therapeutic Properties'),
            items: result.therapeuticProperties,
            icon: Icons.health_and_safety,
            color: Colors.teal,
          ),
        const SizedBox(height: 12),

        _buildInfoCard(
          theme,
          title: tr('Dosage Information'),
          content: result.dosageInformation,
          icon: Icons.medication_liquid,
          color: Colors.orange,
        ),
        const SizedBox(height: 12),

        if (result.precautions.isNotEmpty)
          _buildListCard(
            theme,
            title: tr('⚠️ Precautions & Safety'),
            items: result.precautions,
            icon: Icons.warning,
            color: Colors.red,
          ),
      ],
    );
  }

  /// Build market information section
  Widget _buildMarketSection(ThemeData theme, PlantAnalysisResult result) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          theme,
          icon: Icons.attach_money,
          title: tr('Market Information'),
          color: Colors.green,
        ),
        const SizedBox(height: 12),

        _buildInfoCard(
          theme,
          title: tr('Current Market Price'),
          content: result.currentMarketPrice,
          icon: Icons.payments,
          color: Colors.green,
        ),
        const SizedBox(height: 12),

        _buildInfoCard(
          theme,
          title: tr('Market Demand'),
          content: result.marketDemand,
          icon: Icons.trending_up,
          color: Colors.blue,
        ),
        const SizedBox(height: 12),

        _buildInfoCard(
          theme,
          title: tr('Best Selling Regions'),
          content: result.bestSellingRegions,
          icon: Icons.public,
          color: Colors.indigo,
        ),
        const SizedBox(height: 12),

        _buildInfoCard(
          theme,
          title: tr('Seasonal Pricing'),
          content: result.seasonalPricing,
          icon: Icons.calendar_today,
          color: Colors.orange,
        ),
        const SizedBox(height: 12),

        if (result.marketTrends.isNotEmpty)
          _buildListCard(
            theme,
            title: tr('Market Trends'),
            items: result.marketTrends,
            icon: Icons.insights,
            color: Colors.purple,
          ),
      ],
    );
  }

  /// Build research and academic section
  Widget _buildResearchSection(ThemeData theme, PlantAnalysisResult result) {
    if (result.researchApplications.isEmpty && result.studyTopics.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          theme,
          icon: Icons.school,
          title: tr('Research & Academic'),
          color: Colors.indigo,
        ),
        const SizedBox(height: 12),

        if (result.researchApplications.isNotEmpty)
          _buildListCard(
            theme,
            title: tr('Research Applications'),
            items: result.researchApplications,
            icon: Icons.science,
            color: Colors.blue,
          ),
        const SizedBox(height: 12),

        if (result.studyTopics.isNotEmpty)
          _buildListCard(
            theme,
            title: tr('Study Topics'),
            items: result.studyTopics,
            icon: Icons.topic,
            color: Colors.purple,
          ),
        const SizedBox(height: 12),

        if (result.academicReferences.isNotEmpty)
          _buildListCard(
            theme,
            title: tr('Academic References'),
            items: result.academicReferences,
            icon: Icons.book,
            color: Colors.brown,
          ),
        const SizedBox(height: 12),

        _buildInfoCard(
          theme,
          title: tr('Agricultural Importance'),
          content: result.agriculturalImportance,
          icon: Icons.agriculture,
          color: Colors.green,
        ),
        const SizedBox(height: 12),

        _buildInfoCard(
          theme,
          title: tr('Environmental Impact'),
          content: result.environmentalImpact,
          icon: Icons.nature,
          color: Colors.teal,
        ),
      ],
    );
  }

  /// Build cultivation information section
  Widget _buildCultivationSection(ThemeData theme, PlantAnalysisResult result) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          theme,
          icon: Icons.grass,
          title: tr('Cultivation Guide'),
          color: Colors.green,
        ),
        const SizedBox(height: 12),

        _buildInfoCard(
          theme,
          title: tr('Ideal Climate'),
          content: result.idealClimate,
          icon: Icons.wb_sunny,
          color: Colors.orange,
        ),
        const SizedBox(height: 12),

        _buildInfoCard(
          theme,
          title: tr('Soil Requirements'),
          content: result.soilRequirements,
          icon: Icons.landscape,
          color: Colors.brown,
        ),
        const SizedBox(height: 12),

        _buildInfoCard(
          theme,
          title: tr('Watering Needs'),
          content: result.wateringNeeds,
          icon: Icons.water_drop,
          color: Colors.blue,
        ),
        const SizedBox(height: 12),

        _buildInfoCard(
          theme,
          title: tr('Growth Cycle'),
          content: result.growthCycle,
          icon: Icons.timeline,
          color: Colors.purple,
        ),
        const SizedBox(height: 12),

        if (result.cultivationTips.isNotEmpty)
          _buildListCard(
            theme,
            title: tr('Cultivation Tips'),
            items: result.cultivationTips,
            icon: Icons.tips_and_updates,
            color: Colors.amber,
          ),
      ],
    );
  }

  /// Build metadata card (confidence, timestamp)
  Widget _buildMetadataCard(ThemeData theme, PlantAnalysisResult result) {
    return Card(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.check_circle,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  '${tr('Analysis Confidence')}: ${result.confidenceScore}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            if (result.imageQualityNote != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      result.imageQualityNote!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Build info card (single piece of information)
  Widget _buildInfoCard(
    ThemeData theme, {
    required String title,
    required String content,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(content, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build list card (multiple items)
  Widget _buildListCard(
    ThemeData theme, {
    required String title,
    required List<String> items,
    required IconData icon,
    required Color color,
  }) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Card(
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
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle,
                      size: 18,
                      color: color.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(item, style: theme.textTheme.bodyMedium),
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

  /// Get severity color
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
