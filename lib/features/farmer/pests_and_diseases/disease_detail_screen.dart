// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'services/pest_disease_service.dart';
import '/services/translation/translation_mixin.dart';

class DiseaseDetailScreen extends StatefulWidget {
  final DiseaseInfo disease;
  final String cropName;
  final String stageName;

  const DiseaseDetailScreen({
    super.key,
    required this.disease,
    required this.cropName,
    required this.stageName,
  });

  @override
  State<DiseaseDetailScreen> createState() => _DiseaseDetailScreenState();
}

class _DiseaseDetailScreenState extends State<DiseaseDetailScreen>
    with TranslationMixin {
  @override
  void initState() {
    super.initState();
    _preloadDiseaseDetailTranslations();
  }

  void _preloadDiseaseDetailTranslations() {
    preloadTranslations([
      // Main sections
      'Symptoms', 'Signs', 'Disease Symptoms', 'Observable Signs',
      'Prevention', 'Preventive Measures', 'Disease Prevention', 'Prophylaxis',
      'Treatment', 'Control', 'Disease Treatment', 'Management',
      'Stage', 'Growth Stage', 'Crop Stage', 'Development Phase',

      // Disease information
      'Disease Details', 'Information', 'About Disease', 'Overview',
      'Disease Name', 'Common Name', 'Scientific Name', 'Local Name',
      'Disease Type', 'Category', 'Classification', 'Type',
      'Severity', 'Risk Level', 'Danger Level', 'Threat Level',
      'Affected Crops', 'Target Crops', 'Host Plants', 'Vulnerable Crops',

      // Disease types
      'Fungus', 'Fungal', 'Fungal Disease', 'Mycosis',
      'Virus', 'Viral', 'Viral Disease', 'Virus Infection',
      'Bacteria', 'Bacterial', 'Bacterial Disease', 'Bacterial Infection',
      'Insect', 'Pest', 'Insect Pest', 'Bug',
      'Nematode', 'Worm', 'Roundworm', 'Parasitic Worm',
      'Deficiency', 'Nutrient Deficiency', 'Nutritional Disorder',

      // Crop information
      'Crop', 'Plant', 'Crop Type', 'Agricultural Crop',
      'Crop Name', 'Plant Name', 'Species', 'Variety',
      'Growth Stage', 'Stage', 'Development Stage', 'Phase',
      'Seedling', 'Seedling Stage', 'Early Growth',
      'Vegetative', 'Vegetative Stage', 'Growing Phase',
      'Flowering', 'Flowering Stage', 'Bloom Phase',
      'Fruiting', 'Fruiting Stage', 'Fruit Development',
      'Maturity', 'Mature Stage', 'Harvest Stage',

      // Symptoms descriptions
      'Leaf symptoms', 'Leaf damage', 'Foliar symptoms',
      'Spots', 'Lesions', 'Marks', 'Patches',
      'Discoloration', 'Color change', 'Yellowing', 'Browning',
      'Wilting', 'Drooping', 'Sagging', 'Limp leaves',
      'Curling', 'Leaf curl', 'Twisted leaves',
      'Necrosis', 'Dead tissue', 'Brown spots', 'Tissue death',
      'Mold', 'Mildew', 'Fungal growth', 'White powder',
      'Rotting', 'Decay', 'Decomposition', 'Soft rot',
      'Stunted growth', 'Poor growth', 'Reduced growth', 'Dwarfing',
      'Defoliation', 'Leaf drop', 'Premature leaf fall',

      // Prevention measures
      'Use disease-resistant varieties',
      'Resistant varieties',
      'Tolerant cultivars',
      'Crop rotation', 'Rotate crops', 'Alternate crops', 'Sequential cropping',
      'Proper spacing', 'Adequate spacing', 'Correct plant spacing',
      'Good drainage',
      'Proper drainage',
      'Water management',
      'Avoid waterlogging',
      'Remove infected plants', 'Eliminate diseased plants', 'Sanitation',
      'Clean tools', 'Sterilize equipment', 'Disinfect tools',
      'Avoid overhead irrigation', 'Drip irrigation', 'Water at base',
      'Mulching', 'Apply mulch', 'Ground cover', 'Organic mulch',
      'Balanced fertilization', 'Proper nutrition', 'Adequate fertilizer',
      'Avoid excess nitrogen', 'Balanced NPK', 'Controlled fertilization',
      'Monitor regularly', 'Regular inspection', 'Field scouting',
      'Quarantine new plants', 'Isolate new plants', 'Separate new arrivals',

      // Treatment options
      'Fungicide', 'Fungicide spray', 'Antifungal treatment',
      'Insecticide', 'Pesticide', 'Insect control',
      'Bactericide', 'Antibacterial', 'Copper spray',
      'Organic treatment', 'Natural remedy', 'Bio-control',
      'Chemical treatment', 'Synthetic pesticide', 'Chemical control',
      'Biological control', 'Bio-pesticide', 'Natural enemies',
      'Spray', 'Apply spray', 'Foliar application',
      'Soil treatment', 'Soil drench', 'Ground application',
      'Seed treatment', 'Seed dressing', 'Seed coating',
      'Neem oil', 'Neem extract', 'Azadirachtin',
      'Bordeaux mixture', 'Copper sulfate', 'Copper fungicide',
      'Sulfur', 'Sulfur dust', 'Wettable sulfur',
      'Trichoderma', 'Beneficial fungi', 'Bio-fungicide',
      'Prune affected parts', 'Remove diseased parts', 'Cut and destroy',
      'Improve air circulation', 'Better ventilation', 'Increase spacing',

      // AI Diagnosis section
      'Get AI-Powered Diagnosis',
      'AI Diagnosis',
      'Smart Detection',
      'AI Analysis',
      'Take a photo of your crop for instant disease identification',
      'Upload crop image for AI analysis',
      'Instant disease identification with AI',
      'Open Camera', 'Take Photo', 'Capture Image', 'Use Camera',
      'Upload Photo', 'Choose Image', 'Select Photo', 'Gallery',
      'AI Detection', 'Smart Analysis', 'Automated Diagnosis',
      'Instant Results', 'Quick Analysis', 'Fast Detection',
      'Accurate Identification', 'Reliable Detection', 'Precise Analysis',

      // Action buttons
      'Back', 'Go Back', 'Return', 'Close',
      'Share', 'Share Info', 'Share Details', 'Send',
      'Save', 'Bookmark', 'Save Info', 'Add to Favorites',
      'Print', 'Print Info', 'Print Details',
      'More Info', 'Details', 'Learn More', 'Additional Information',

      // Disease severity levels
      'Low', 'Low Risk', 'Minor', 'Slight',
      'Medium', 'Moderate', 'Average Risk', 'Medium Risk',
      'High', 'High Risk', 'Severe', 'Critical',
      'Very High', 'Extreme', 'Emergency', 'Devastating',

      // Environmental factors
      'Weather', 'Climate', 'Environmental Conditions',
      'Temperature', 'Heat', 'Warmth', 'Thermal',
      'Humidity', 'Moisture', 'Dampness', 'Relative Humidity',
      'Rainfall', 'Rain', 'Precipitation', 'Water',
      'Wind', 'Air movement', 'Breeze', 'Ventilation',
      'Sunlight', 'Sun exposure', 'Light', 'Solar radiation',

      // Infection stages
      'Early stage', 'Initial stage', 'Beginning', 'Onset',
      'Progressive', 'Advancing', 'Spreading', 'Developing',
      'Advanced stage', 'Late stage', 'Severe stage', 'Critical stage',
      'Chronic', 'Long-term', 'Persistent', 'Recurring',

      // Plant parts affected
      'Leaves', 'Leaf', 'Foliage', 'Leaflets',
      'Stem', 'Stalk', 'Trunk', 'Main stem',
      'Root', 'Roots', 'Root system', 'Underground parts',
      'Fruit', 'Fruits', 'Produce', 'Harvest',
      'Flower', 'Flowers', 'Blooms', 'Blossoms',
      'Seeds', 'Grain', 'Kernel', 'Seed',
      'Branches', 'Twigs', 'Limbs', 'Shoots',

      // Spread and transmission
      'Spreads by', 'Transmission', 'How it spreads', 'Disease spread',
      'Airborne', 'Wind-borne', 'Air transmission',
      'Waterborne', 'Water-splashed', 'Water transmission',
      'Soil-borne', 'Soil transmission', 'Through soil',
      'Insect vectors', 'Insect-transmitted', 'Vector-borne',
      'Contact', 'Direct contact', 'Plant-to-plant',
      'Contaminated tools', 'Equipment', 'Tools and equipment',

      // Management strategies
      'Integrated Pest Management', 'IPM', 'Holistic approach',
      'Cultural control', 'Cultural practices', 'Farm management',
      'Mechanical control', 'Physical control', 'Manual removal',
      'Chemical control', 'Pesticide application', 'Chemical treatment',
      'Biological control', 'Natural control', 'Bio-agents',
      'Resistant varieties', 'Tolerant varieties', 'Disease-resistant',

      // Time and frequency
      'Immediately', 'Right away', 'Without delay', 'At once',
      'Daily', 'Every day', 'Each day', 'Per day',
      'Weekly', 'Every week', 'Once a week', 'Per week',
      'Fortnightly', 'Every two weeks', 'Bi-weekly',
      'Monthly', 'Every month', 'Once a month', 'Per month',
      'As needed', 'When required', 'If necessary', 'PRN',
      'Before symptoms appear', 'Preventive', 'Prophylactic',
      'After symptoms appear', 'Curative', 'Therapeutic',

      // Application methods
      'Spray', 'Foliar spray', 'Leaf spray', 'Apply as spray',
      'Drench', 'Soil drench', 'Pour at base', 'Ground application',
      'Dust', 'Powder', 'Dust application', 'Dry application',
      'Injection', 'Trunk injection', 'Stem injection',
      'Dip', 'Immerse', 'Soak', 'Dipping',

      // Safety and precautions
      'Safety', 'Precautions', 'Safety Measures', 'Protection',
      'Wear protective gear', 'Use protection', 'Safety equipment',
      'Follow label instructions', 'Read label', 'Instructions',
      'Keep away from children', 'Child safety', 'Store safely',
      'Wash hands after use', 'Hand hygiene', 'Clean hands',
      'Dispose properly', 'Safe disposal', 'Waste management',
      'Do not eat or drink', 'No consumption', 'Avoid ingestion',

      // Common phrases
      'Yes', 'No', 'OK', 'Cancel', 'Confirm',
      'Continue', 'Next', 'Previous', 'Skip',
      'Done', 'Finish', 'Complete', 'Submit',
      'Edit', 'Update', 'Modify', 'Change',
      'Delete', 'Remove', 'Clear', 'Erase',
      'Help', 'Support', 'Assistance', 'Info',
      'Search', 'Find', 'Look for', 'Query',
      'Filter', 'Sort', 'Organize', 'Arrange',

      // Status messages
      'Loading...', 'Please wait...', 'Processing...',
      'Success', 'Successful', 'Done', 'Complete',
      'Error', 'Failed', 'Unsuccessful', 'Problem',
      'Warning', 'Caution', 'Alert', 'Notice',
      'Information', 'Info', 'Note', 'Message',
    ]);
    debugPrint('✅ Disease Detail Screen: All translations preloaded');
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
          widget.disease.name,
          style: const TextStyle(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero image section
            _buildHeroSection(),

            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Disease header
                  _buildDiseaseHeader(),
                  const SizedBox(height: 24),

                  // Crop and stage info
                  _buildInfoChips(),
                  const SizedBox(height: 32),

                  // Symptoms section
                  if (widget.disease.symptoms.isNotEmpty) ...[
                    _buildSection(
                      icon: Icons.warning_amber_rounded,
                      iconColor: Colors.orange,
                      title: tr('Symptoms'),
                      items: widget.disease.symptoms,
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Prevention section
                  if (widget.disease.prevention.isNotEmpty) ...[
                    _buildSection(
                      icon: Icons.shield_outlined,
                      iconColor: Colors.blue,
                      title: tr('Prevention'),
                      items: widget.disease.prevention,
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Treatment section
                  if (widget.disease.treatment.isNotEmpty) ...[
                    _buildSection(
                      icon: Icons.medical_services_outlined,
                      iconColor: Colors.green,
                      title: tr('Treatment'),
                      items: widget.disease.treatment,
                    ),
                    const SizedBox(height: 24),
                  ],

                  // AI Diagnosis CTA
                  _buildAIDiagnosisCTA(context),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroSection() {
    return Container(
      height: 250,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _getTypeColor().withValues(alpha: 0.3),
            _getTypeColor().withValues(alpha: 0.6),
          ],
        ),
      ),
      child: Stack(
        children: [
          // Pattern overlay
          Positioned.fill(
            child: CustomPaint(painter: _DiseasePatternPainter()),
          ),
          // Disease type icon
          Center(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                shape: BoxShape.circle,
              ),
              child: Text(
                widget.disease.typeEmoji,
                style: const TextStyle(fontSize: 64),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiseaseHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _getTypeColor().withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.disease.typeEmoji,
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    widget.disease.type,
                    style: TextStyle(
                      color: _getTypeColor(),
                      fontWeight: FontWeight.w600,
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
          widget.disease.name,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoChips() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _buildChip(
          icon: Icons.agriculture,
          label: widget.cropName,
          color: Colors.green,
        ),
        _buildChip(
          icon: Icons.timeline,
          label: '${tr(widget.stageName)} ${tr('Stage')}',
          color: Colors.blue,
        ),
      ],
    );
  }

  Widget _buildChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required IconData icon,
    required Color iconColor,
    required String title,
    required List<String> items,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: iconColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: iconColor.withValues(alpha: 0.2), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: iconColor.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: iconColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...items.asMap().entries.map((entry) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Colorful bullet point
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: iconColor, width: 2),
                    ),
                    child: Center(
                      child: Text(
                        '${entry.key + 1}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: iconColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withValues(alpha: 0.1),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        entry.value,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.black87,
                          height: 1.6,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAIDiagnosisCTA(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade400, Colors.blue.shade600],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.camera_alt, color: Colors.white, size: 28),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr('Get AI-Powered Diagnosis'),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            tr('Take a photo of your crop for instant disease identification'),
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pushNamed('/ai-disease-camera');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.blue,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                tr('Open Camera'),
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getTypeColor() {
    switch (widget.disease.type.toLowerCase()) {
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
}

// Custom painter for disease pattern overlay
class _DiseasePatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    // Draw organic patterns
    for (var i = 0; i < 5; i++) {
      final path = Path();
      final offsetX = (i * size.width / 4);
      final offsetY = (i * size.height / 5);

      path.moveTo(offsetX, offsetY);
      path.quadraticBezierTo(
        offsetX + 40,
        offsetY + 20,
        offsetX + 60,
        offsetY + 40,
      );

      canvas.drawPath(path, paint);
    }

    // Draw spots
    final spotPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..style = PaintingStyle.fill;

    for (var i = 0; i < 10; i++) {
      final x = (i * 37) % size.width;
      final y = (i * 53) % size.height;
      canvas.drawCircle(Offset(x, y), 4.0, spotPaint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
