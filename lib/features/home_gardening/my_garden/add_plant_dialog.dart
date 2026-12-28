import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/services/translation/translation_mixin.dart';
import '/config/api_keys.dart';

/// Dialog for adding plants to My Garden
/// Two methods: Camera (AI analysis) or List selection
class AddPlantDialog extends StatefulWidget {
  const AddPlantDialog({super.key});

  @override
  State<AddPlantDialog> createState() => _AddPlantDialogState();
}

class _AddPlantDialogState extends State<AddPlantDialog> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.yard, size: 60, color: Color(0xFF2E7D32)),
            const SizedBox(height: 16),
            Text(
              tr('Add Plant to Garden'),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1B5E20),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr('Choose how to add your plant'),
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            _buildOptionCard(
              icon: Icons.camera_alt,
              title: tr('Take Photo'),
              subtitle: tr('Capture & AI will analyze your plant'),
              color: Colors.blue,
              onTap: () async {
                final result = await _scanWithCamera();
                if (mounted) {
                  if (context.mounted) {
                    Navigator.pop(context, result);
                  }
                }
              },
            ),
            const SizedBox(height: 12),
            _buildOptionCard(
              icon: Icons.photo_library,
              title: tr('Choose from Gallery'),
              subtitle: tr('Select photo & AI will analyze it'),
              color: Colors.purple,
              onTap: () async {
                final result = await _scanFromGallery();
                if (mounted) {
                  if (context.mounted) {
                    Navigator.pop(context, result);
                  }
                }
              },
            ),
            const SizedBox(height: 12),
            _buildOptionCard(
              icon: Icons.list,
              title: tr('Choose from List'),
              subtitle: tr('Select from 50+ common garden plants'),
              color: Colors.green,
              onTap: () async {
                final result = await _chooseFromList();
                if (mounted) {
                  if (context.mounted) {
                    Navigator.pop(context, result);
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                shape: BoxShape.circle,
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
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }

  Future<bool?> _scanWithCamera() async {
    debugPrint('📸 Opening camera for plant capture...');
    final picker = ImagePicker();

    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
      );

      if (image == null) {
        debugPrint('❌ Camera capture cancelled by user');
        return false;
      }

      if (!mounted) return false;

      debugPrint('✅ Image captured: ${image.path}');
      debugPrint('📊 Starting AI analysis...');

      // Show analysis screen and wait for result
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PlantAnalysisScreen(imagePath: image.path),
        ),
      );

      // Return true if plant was added
      return result != null;
    } catch (e) {
      debugPrint('❌ Error opening camera: $e');
      if (!mounted) return false;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error accessing camera: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
      return false;
    }
  }

  Future<bool?> _scanFromGallery() async {
    debugPrint('🖼️ Opening gallery for plant photo selection...');
    final picker = ImagePicker();

    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
      );

      if (image == null) {
        debugPrint('❌ Gallery selection cancelled by user');
        return false;
      }

      if (!mounted) return false;

      debugPrint('✅ Image selected: ${image.path}');
      debugPrint('📊 Starting AI analysis...');

      // Show analysis screen and wait for result
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PlantAnalysisScreen(imagePath: image.path),
        ),
      );

      // Return true if plant was added
      return result != null;
    } catch (e) {
      debugPrint('❌ Error opening gallery: $e');
      if (!mounted) return false;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error accessing gallery: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
      return false;
    }
  }

  Future<bool?> _chooseFromList() async {
    debugPrint('📋 Opening plant list selection...');
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PlantListSelectionScreen()),
    );
    return result != null;
  }
}

/// Plant Analysis Screen - AI analyzes plant photo
class PlantAnalysisScreen extends StatefulWidget {
  final String imagePath;

  const PlantAnalysisScreen({super.key, required this.imagePath});

  @override
  State<PlantAnalysisScreen> createState() => _PlantAnalysisScreenState();
}

class _PlantAnalysisScreenState extends State<PlantAnalysisScreen>
    with TranslationMixin {
  bool _analyzing = true;
  Map<String, dynamic>? _analysis;
  String? _error;

  @override
  void initState() {
    super.initState();
    _analyzeImage();
  }

  Future<void> _analyzeImage() async {
    setState(() {
      _analyzing = true;
      _error = null;
    });

    debugPrint('🤖 Starting AI analysis of plant image...');

    try {
      final apiKey = ApiKeys.gemini;

      if (apiKey.isEmpty || apiKey == 'YOUR_GEMINI_API_KEY') {
        throw Exception('Gemini API key not configured');
      }

      debugPrint('🔑 API key configured');
      final model = _createChatModel(apiKey);
      debugPrint('✅ Gemini model created');

      // Read image bytes
      final imageFile = File(widget.imagePath);
      if (!await imageFile.exists()) {
        throw Exception('Image file not found');
      }

      final imageBytes = await imageFile.readAsBytes();
      debugPrint('📷 Image loaded: ${imageBytes.length} bytes');

      final prompt = '''
Analyze this plant image and provide detailed information in JSON format:

{
  "plantName": "Common name of the plant",
  "scientificName": "Scientific name if identifiable",
  "healthStatus": "healthy OR needs_attention OR critical",
  "diseases": ["list of any diseases detected"],
  "pests": ["list of any pests detected"],
  "symptoms": ["visible symptoms if any"],
  "overallHealth": "Brief description of plant health (2-3 sentences)",
  "careAdvice": [
    "Specific care tip 1",
    "Specific care tip 2",
    "Specific care tip 3"
  ],
  "wateringSchedule": "Recommended watering frequency (e.g., 'Every 2-3 days', 'Weekly', 'Daily')",
  "sunlightNeeds": "Sun exposure requirements (e.g., 'Full sun 6-8 hours', 'Partial shade')",
  "fertilization": "Fertilization recommendations (e.g., 'Monthly with balanced fertilizer')",
  "commonIssues": ["Potential future problems to watch for"],
  "emoji": "Best emoji representing this plant (🌱🌿🌸🌻🌺🌴🌵🪴)",
  "confidence": "high OR medium OR low"
}

IMPORTANT: 
- Be specific and practical
- Focus on actionable advice for home gardeners
- Identify any health issues carefully
- Provide realistic watering schedules
- Return ONLY valid JSON, no additional text
''';

      debugPrint('🔄 Sending request to Gemini AI...');

      final content = [
        Content.multi([TextPart(prompt), DataPart('image/jpeg', imageBytes)]),
      ];

      final response = await model.generateContent(content);
      final text = response.text ?? '';

      debugPrint('✅ Received response from AI');
      debugPrint(
        '📄 Response preview: ${text.substring(0, text.length > 100 ? 100 : text.length)}...',
      );

      // Extract JSON from response
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(text);
      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        debugPrint('📊 Parsing JSON response...');

        final analysis = jsonDecode(jsonStr) as Map<String, dynamic>;

        debugPrint('✅ Plant identified: ${analysis['plantName']}');
        debugPrint('💚 Health status: ${analysis['healthStatus']}');

        setState(() {
          _analysis = analysis;
          _analyzing = false;
        });

        debugPrint('🎉 Analysis complete!');
      } else {
        debugPrint('❌ No JSON found in response');
        debugPrint('Full response: $text');
        throw Exception('Could not parse AI response. Please try again.');
      }
    } catch (e) {
      debugPrint('❌ Analysis error: $e');

      // User-friendly error messages
      String errorMessage;
      if (e.toString().contains('API key')) {
        errorMessage =
            'API key configuration error. Please check your settings.';
      } else if (e.toString().contains('network') ||
          e.toString().contains('connection')) {
        errorMessage =
            'Network error. Please check your internet connection and try again.';
      } else if (e.toString().contains('parse')) {
        errorMessage =
            'Could not understand the image. Please try with a clearer photo.';
      } else if (e.toString().contains('Image file not found')) {
        errorMessage =
            'Image file not found. Please try capturing the image again.';
      } else {
        errorMessage =
            'Analysis failed: ${e.toString()}\n\nPlease try again with a different image.';
      }

      setState(() {
        _error = errorMessage;
        _analyzing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      appBar: AppBar(
        title: Text(tr('Plant Analysis')),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
      ),
      body: _analyzing
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Show image preview while analyzing
                  Container(
                    width: 200,
                    height: 200,
                    margin: const EdgeInsets.only(bottom: 24),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      image: DecorationImage(
                        image: FileImage(File(widget.imagePath)),
                        fit: BoxFit.cover,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                  ),
                  const CircularProgressIndicator(color: Color(0xFF2E7D32)),
                  const SizedBox(height: 16),
                  Text(
                    tr('🔍 Analyzing your plant...'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('This may take a few moments'),
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 60,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      tr('Analysis Failed'),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.red.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        _error ?? 'Unknown error occurred',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.red[900], fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => _analyzeImage(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2E7D32),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.refresh),
                          label: Text(tr('Try Again')),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(tr('Cancel')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )
          : _buildAnalysisResults(),
    );
  }

  Widget _buildAnalysisResults() {
    if (_analysis == null) return const SizedBox.shrink();

    final healthStatus = _analysis!['healthStatus'] ?? 'healthy';
    final Color statusColor = healthStatus == 'healthy'
        ? Colors.green
        : healthStatus == 'needs_attention'
        ? Colors.orange
        : Colors.red;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image preview
          Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              image: DecorationImage(
                image: FileImage(File(widget.imagePath)),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Plant identification
          _buildCard(
            title: tr('🌿 Plant Identified'),
            children: [
              Text(
                _analysis!['plantName'] ?? 'Unknown Plant',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B5E20),
                ),
              ),
              if (_analysis!['scientificName'] != null) ...[
                const SizedBox(height: 4),
                Text(
                  _analysis!['scientificName'],
                  style: TextStyle(
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),

          // Health status
          _buildCard(
            title: tr('❤️ Health Status'),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(
                      healthStatus == 'healthy'
                          ? Icons.favorite
                          : healthStatus == 'needs_attention'
                          ? Icons.warning_amber
                          : Icons.error,
                      color: statusColor,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            healthStatus == 'healthy'
                                ? tr('Healthy Plant')
                                : healthStatus == 'needs_attention'
                                ? tr('Needs Attention')
                                : tr('Critical Condition'),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _analysis!['overallHealth'] ?? '',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[700],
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
          const SizedBox(height: 16),

          // Issues detected
          if ((_analysis!['diseases'] as List?)?.isNotEmpty == true ||
              (_analysis!['pests'] as List?)?.isNotEmpty == true ||
              (_analysis!['symptoms'] as List?)?.isNotEmpty == true)
            _buildCard(
              title: tr('🚨 Issues Detected'),
              children: [
                if ((_analysis!['diseases'] as List?)?.isNotEmpty == true) ...[
                  _buildIssueSection(
                    tr('Diseases'),
                    _analysis!['diseases'],
                    Colors.red,
                  ),
                  const SizedBox(height: 8),
                ],
                if ((_analysis!['pests'] as List?)?.isNotEmpty == true) ...[
                  _buildIssueSection(
                    tr('Pests'),
                    _analysis!['pests'],
                    Colors.orange,
                  ),
                  const SizedBox(height: 8),
                ],
                if ((_analysis!['symptoms'] as List?)?.isNotEmpty == true)
                  _buildIssueSection(
                    tr('Symptoms'),
                    _analysis!['symptoms'],
                    Colors.amber,
                  ),
              ],
            ),

          if ((_analysis!['diseases'] as List?)?.isNotEmpty == true ||
              (_analysis!['pests'] as List?)?.isNotEmpty == true ||
              (_analysis!['symptoms'] as List?)?.isNotEmpty == true)
            const SizedBox(height: 16),

          // Care advice
          _buildCard(
            title: tr('💡 Care Recommendations'),
            children: [
              ...(_analysis!['careAdvice'] as List? ?? []).map(
                (advice) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: Color(0xFF2E7D32),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          advice.toString(),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Care schedule
          _buildCard(
            title: tr('📅 Care Schedule'),
            children: [
              _buildCareRow(
                Icons.water_drop,
                tr('Watering'),
                _analysis!['wateringSchedule'] ?? tr('Regular watering'),
                Colors.blue,
              ),
              const SizedBox(height: 8),
              _buildCareRow(
                Icons.wb_sunny,
                tr('Sunlight'),
                _analysis!['sunlightNeeds'] ?? tr('Moderate sunlight'),
                Colors.orange,
              ),
              const SizedBox(height: 8),
              _buildCareRow(
                Icons.eco,
                tr('Fertilization'),
                _analysis!['fertilization'] ?? tr('Monthly fertilization'),
                Colors.green,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Common issues to watch
          if ((_analysis!['commonIssues'] as List?)?.isNotEmpty == true)
            _buildCard(
              title: tr('👀 Watch Out For'),
              children: [
                ...(_analysis!['commonIssues'] as List).map(
                  (issue) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 16,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            issue.toString(),
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[700],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

          const SizedBox(height: 24),

          // Add to garden button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _addToGarden(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add_circle),
              label: Text(
                tr('Add to My Garden'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(tr('Analyze Another Plant')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({required String title, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1B5E20),
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildIssueSection(String title, List<dynamic> items, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 4),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 4),
            child: Row(
              children: [
                Icon(Icons.circle, size: 6, color: color),
                const SizedBox(width: 8),
                Expanded(child: Text(item.toString())),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCareRow(IconData icon, String label, String value, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _addToGarden() async {
    // Show loading indicator
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: Color(0xFF2E7D32)),
                SizedBox(height: 16),
                Text('Saving plant to garden...'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      // Parse watering interval from AI recommendation
      int intervalDays = 7; // Default
      final wateringSched =
          _analysis!['wateringSchedule']?.toString().toLowerCase() ?? '';
      if (wateringSched.contains('daily')) {
        intervalDays = 1;
      } else if (wateringSched.contains('every 2 days') ||
          wateringSched.contains('2-3 days')) {
        intervalDays = 2;
      } else if (wateringSched.contains('twice a week')) {
        intervalDays = 3;
      } else if (wateringSched.contains('week')) {
        intervalDays = 7;
      } else if (wateringSched.contains('10') ||
          wateringSched.contains('ten')) {
        intervalDays = 10;
      }

      // Store image path (Firebase Storage upload can be added later)
      final imageUrl = widget.imagePath;
      debugPrint('📷 Image path saved: $imageUrl');

      final plant = {
        'name': _analysis!['plantName'] ?? 'Unknown Plant',
        'scientificName': _analysis!['scientificName'],
        'emoji': _analysis!['emoji'] ?? '🌱',
        'healthStatus': _analysis!['healthStatus'] ?? 'healthy',
        'growthStage': 'vegetative',
        'plantedDate': FieldValue.serverTimestamp(),
        'lastWatered': null,
        'lastFertilized': null,
        'intervalDays': intervalDays,
        'harvestDays': 60,
        'harvestCount': 0,
        'imageUrl': imageUrl,
        'imagePath': widget.imagePath, // Keep local path for display
        // AI Analysis Data - Save everything
        'aiAnalysis': {
          'plantName': _analysis!['plantName'],
          'scientificName': _analysis!['scientificName'],
          'healthStatus': _analysis!['healthStatus'],
          'diseases': _analysis!['diseases'] ?? [],
          'pests': _analysis!['pests'] ?? [],
          'symptoms': _analysis!['symptoms'] ?? [],
          'overallHealth': _analysis!['overallHealth'],
          'careAdvice': _analysis!['careAdvice'] ?? [],
          'wateringSchedule': _analysis!['wateringSchedule'],
          'sunlightNeeds': _analysis!['sunlightNeeds'],
          'fertilization': _analysis!['fertilization'],
          'commonIssues': _analysis!['commonIssues'] ?? [],
          'confidence': _analysis!['confidence'],
          'analyzedDate': FieldValue.serverTimestamp(),
        },

        // Quick access fields for display
        'diseases': _analysis!['diseases'] ?? [],
        'pests': _analysis!['pests'] ?? [],
        'symptoms': _analysis!['symptoms'] ?? [],
        'notes': _analysis!['overallHealth'] ?? '',
        'careAdvice': _analysis!['careAdvice'] ?? [],
        'wateringSchedule': _analysis!['wateringSchedule'],
        'sunlightNeeds': _analysis!['sunlightNeeds'],
        'fertilization': _analysis!['fertilization'],
        'commonIssues': _analysis!['commonIssues'] ?? [],

        'userId': 'current_user',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Save to Firebase Firestore
      final docRef = await FirebaseFirestore.instance
          .collection('my_garden_plants')
          .add(plant);

      debugPrint(
        '✅ Plant saved to Firebase successfully with ID: ${docRef.id}',
      );

      // Also save to SharedPreferences for offline access
      try {
        final sp = await SharedPreferences.getInstance();
        final list = sp.getStringList('garden_my_favorites_v1') ?? [];
        final localPlant = Map<String, dynamic>.from(plant);
        localPlant['id'] = docRef.id;
        localPlant['plantedDate'] = DateTime.now().toIso8601String();
        localPlant['createdAt'] = DateTime.now().toIso8601String();
        localPlant['updatedAt'] = DateTime.now().toIso8601String();
        localPlant.remove('userId');
        list.add(jsonEncode(localPlant));
        await sp.setStringList('garden_my_favorites_v1', list);
        debugPrint('✅ Plant saved to local storage');
      } catch (e) {
        debugPrint('⚠️ Error saving to local storage: $e');
      }

      // Close loading dialog
      if (mounted) Navigator.of(context).pop();

      if (!mounted) return;

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr(
                    '✅ {name} added to your garden!',
                  ).replaceAll('{name}', plant['name']),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );

      // Wait a moment to show the success message
      await Future.delayed(const Duration(milliseconds: 800));

      if (!mounted) return;

      // Navigate back to My Garden screen (pop analysis screen)
      Navigator.of(context).pop(plant); // Return plant data
    } catch (e) {
      debugPrint('❌ Error saving plant: $e');

      // Close loading dialog
      if (mounted) Navigator.of(context).pop();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save plant: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Creates Gemini model with priority for newer versions (same as farmer chatbot)
  GenerativeModel _createChatModel(String apiKey) {
    // Priority list: Use latest Gemini 2.0 models first (same as GeminiVisionService)
    final modelPriority = [
      'gemini-2.0-flash-exp', // Latest experimental
      'gemini-2.0-flash', // Stable 2.0
      'gemini-1.5-pro', // High accuracy fallback
      'gemini-1.5-flash-latest', // Latest 1.5
      'gemini-1.5-flash', // Standard 1.5
      'gemini-pro', // Legacy fallback
    ];

    // Try to use the highest priority model available
    final modelName = modelPriority.first; // Use the best available

    debugPrint('🔧 Creating Gemini Vision model: $modelName');
    return GenerativeModel(
      model: modelName,
      apiKey: apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.7,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 2048,
      ),
    );
  }
}

/// Plant List Selection Screen
class PlantListSelectionScreen extends StatefulWidget {
  const PlantListSelectionScreen({super.key});

  @override
  State<PlantListSelectionScreen> createState() =>
      _PlantListSelectionScreenState();
}

class _PlantListSelectionScreenState extends State<PlantListSelectionScreen>
    with TranslationMixin {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  static const List<Map<String, dynamic>> _commonPlants = [
    // 🥕 Vegetables (Kitchen Garden Favorites)
    {'name': 'Tomato', 'emoji': '🍅', 'category': 'Vegetable'},
    {'name': 'Cucumber', 'emoji': '🥒', 'category': 'Vegetable'},
    {'name': 'Chilli / Capsicum', 'emoji': '🌶️', 'category': 'Vegetable'},
    {'name': 'Brinjal (Eggplant)', 'emoji': '🍆', 'category': 'Vegetable'},
    {'name': 'Carrot', 'emoji': '🥕', 'category': 'Vegetable'},
    {'name': 'Lettuce', 'emoji': '🥬', 'category': 'Vegetable'},
    {'name': 'Cauliflower', 'emoji': '🥦', 'category': 'Vegetable'},
    {'name': 'Cabbage', 'emoji': '🥬', 'category': 'Vegetable'},
    {'name': 'Peas', 'emoji': '🫛', 'category': 'Vegetable'},
    {'name': 'Onion', 'emoji': '🧅', 'category': 'Vegetable'},
    {'name': 'Potato', 'emoji': '🥔', 'category': 'Vegetable'},
    {'name': 'Okra (Lady Finger)', 'emoji': '🌿', 'category': 'Vegetable'},
    {'name': 'Pumpkin', 'emoji': '🎃', 'category': 'Vegetable'},
    {'name': 'Spinach (Palak)', 'emoji': '🥬', 'category': 'Vegetable'},
    {'name': 'Radish', 'emoji': '🌶️', 'category': 'Vegetable'},
    {'name': 'Bell Pepper', 'emoji': '🫑', 'category': 'Vegetable'},
    {'name': 'Beans', 'emoji': '🫘', 'category': 'Vegetable'},
    {'name': 'Broccoli', 'emoji': '🥦', 'category': 'Vegetable'},
    {'name': 'Kale', 'emoji': '🥬', 'category': 'Vegetable'},
    {'name': 'Zucchini', 'emoji': '🥒', 'category': 'Vegetable'},

    // 🌿 Herbs (for Cooking & Health)
    {'name': 'Coriander (Cilantro)', 'emoji': '🌿', 'category': 'Herb'},
    {'name': 'Mint', 'emoji': '🌱', 'category': 'Herb'},
    {'name': 'Tulsi (Holy Basil)', 'emoji': '🪴', 'category': 'Herb'},
    {'name': 'Curry Leaf', 'emoji': '🌿', 'category': 'Herb'},
    {'name': 'Fenugreek (Methi leaves)', 'emoji': '🌿', 'category': 'Herb'},
    {'name': 'Garlic', 'emoji': '🧄', 'category': 'Herb'},
    {'name': 'Oregano', 'emoji': '🌿', 'category': 'Herb'},
    {'name': 'Rosemary', 'emoji': '🌿', 'category': 'Herb'},
    {'name': 'Thyme', 'emoji': '🌿', 'category': 'Herb'},
    {'name': 'Basil (Sweet Basil)', 'emoji': '🌿', 'category': 'Herb'},
    {'name': 'Parsley', 'emoji': '🌿', 'category': 'Herb'},

    // 🍓 Fruits (Small Space / Terrace Gardening)
    {'name': 'Strawberry', 'emoji': '🍓', 'category': 'Fruit'},
    {'name': 'Lemon', 'emoji': '🍋', 'category': 'Fruit'},
    {'name': 'Banana (Dwarf)', 'emoji': '🍌', 'category': 'Fruit'},
    {'name': 'Orange (Mini)', 'emoji': '🍊', 'category': 'Fruit'},
    {'name': 'Blueberry', 'emoji': '🫐', 'category': 'Fruit'},
    {'name': 'Grapes', 'emoji': '🍇', 'category': 'Fruit'},
    {'name': 'Mango (Dwarf)', 'emoji': '🥭', 'category': 'Fruit'},
    {'name': 'Muskmelon', 'emoji': '🍈', 'category': 'Fruit'},

    // 🌸 Flowers (for Beauty & Pollinators)
    {'name': 'Rose', 'emoji': '🌹', 'category': 'Flower'},
    {'name': 'Hibiscus', 'emoji': '🌺', 'category': 'Flower'},
    {'name': 'Marigold', 'emoji': '🌼', 'category': 'Flower'},
    {'name': 'Chrysanthemum', 'emoji': '🌸', 'category': 'Flower'},
    {'name': 'Tulip', 'emoji': '🌷', 'category': 'Flower'},
    {'name': 'Sunflower', 'emoji': '🌻', 'category': 'Flower'},
    {'name': 'Lavender', 'emoji': '🪻', 'category': 'Flower'},
    {'name': 'Jasmine', 'emoji': '🌸', 'category': 'Flower'},

    // 🏡 Indoor / Balcony Plants
    {'name': 'Aloe Vera', 'emoji': '🌵', 'category': 'Indoor Plant'},
    {'name': 'Money Plant (Pothos)', 'emoji': '🪴', 'category': 'Indoor Plant'},
    {'name': 'Areca Palm', 'emoji': '🌴', 'category': 'Indoor Plant'},
    {'name': 'Cactus / Succulents', 'emoji': '🌵', 'category': 'Indoor Plant'},
    {'name': 'Snake Plant', 'emoji': '🪴', 'category': 'Indoor Plant'},
    {'name': 'Monstera', 'emoji': '🌿', 'category': 'Indoor Plant'},
    {'name': 'Fern', 'emoji': '🌿', 'category': 'Indoor Plant'},
    {'name': 'Bamboo', 'emoji': '🎋', 'category': 'Indoor Plant'},

    // 🌱 Easy Microgreens (Fast Growing)
    {'name': 'Fenugreek Microgreens', 'emoji': '🌱', 'category': 'Microgreens'},
    {'name': 'Mustard Microgreens', 'emoji': '🌱', 'category': 'Microgreens'},
    {'name': 'Radish Microgreens', 'emoji': '🌱', 'category': 'Microgreens'},
    {'name': 'Wheatgrass', 'emoji': '🌾', 'category': 'Microgreens'},
  ];

  List<Map<String, dynamic>> get _filteredPlants {
    if (_searchQuery.isEmpty) return _commonPlants;
    return _commonPlants
        .where(
          (p) => p['name'].toString().toLowerCase().contains(
            _searchQuery.toLowerCase(),
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        debugPrint('🔙 Plant List back button pressed, didPop: $didPop');
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F9F5),
        appBar: AppBar(
          title: Text(tr('Select Plant')),
          backgroundColor: const Color(0xFF2E7D32),
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              debugPrint('🔙 Plant List custom back pressed');
              Navigator.of(context).pop();
            },
          ),
        ),
        body: Column(
          children: [
            // Search bar
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: tr('Search plants...'),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Color(0xFF2E7D32),
                  ),
                  filled: true,
                  fillColor: Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            // Plant list
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _filteredPlants.length,
                itemBuilder: (context, i) =>
                    _buildPlantTile(_filteredPlants[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlantTile(Map<String, dynamic> plant) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(plant['emoji'], style: const TextStyle(fontSize: 28)),
          ),
        ),
        title: Text(
          plant['name'],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          plant['category'],
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => _selectPlant(plant),
      ),
    );
  }

  void _selectPlant(Map<String, dynamic> plant) async {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: Color(0xFF2E7D32)),
                const SizedBox(height: 16),
                Text(tr('Getting care tips from AI...')),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      // Get AI recommendations
      final apiKey = ApiKeys.gemini;
      final model = _createChatModel(apiKey);

      // Get language instruction
      String languageInstruction = '';
      try {
        final prefs = await SharedPreferences.getInstance();
        final userLanguage = prefs.getString('selected_language') ?? 'en';
        if (userLanguage != 'en') {
          final languageNames = {
            'en': 'English',
            'hi': 'Hindi',
            'kn': 'Kannada',
            'te': 'Telugu',
            'ta': 'Tamil',
          };
          final userLanguageName = languageNames[userLanguage] ?? 'English';
          languageInstruction =
              '\n\nIMPORTANT: Respond in $userLanguageName language only. Provide all care tips and advice in $userLanguageName. Keep JSON keys in English.\n';
        }
      } catch (e) {
        // Continue without language preference
      }

      final prompt =
          '''
Provide detailed care information for ${plant['name']} in JSON format:$languageInstruction

{
  "wateringSchedule": "Specific watering frequency and tips",
  "sunlightNeeds": "Detailed sun exposure requirements",
  "fertilization": "Fertilization schedule and recommendations",
  "commonIssues": ["Issue 1", "Issue 2", "Issue 3"],
  "careAdvice": [
    "Specific care tip 1",
    "Specific care tip 2",
    "Specific care tip 3",
    "Specific care tip 4",
    "Specific care tip 5"
  ],
  "harvestDays": 60,
  "growthTips": "Tips for optimal growth",
  "companions": ["Good companion plants"],
  "soilType": "Best soil type",
  "temperature": "Ideal temperature range"
}

Be specific and practical for home gardeners.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      // Extract JSON
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(text);
      Map<String, dynamic> aiData = {};

      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        aiData = jsonDecode(jsonStr) as Map<String, dynamic>;
      }

      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      // Show care tips screen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PlantCareTipsScreen(plant: plant, aiData: aiData),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not get AI recommendations. Adding plant anyway...',
          ),
        ),
      );

      // Add plant without AI data
      await _addPlantToGarden(plant, {});
    }
  }

  Future<void> _addPlantToGarden(
    Map<String, dynamic> plant,
    Map<String, dynamic> aiData,
  ) async {
    final newPlant = {
      'name': plant['name'],
      'emoji': plant['emoji'],
      'category': plant['category'],
      'healthStatus': 'healthy',
      'growthStage': 'vegetative',
      'plantedDate': FieldValue.serverTimestamp(),
      'lastWatered': null,
      'lastFertilized': null,
      'intervalDays': 7,
      'harvestDays': aiData['harvestDays'] ?? 60,
      'harvestCount': 0,
      'photos': [],
      'aiData': aiData,
      'wateringSchedule': aiData['wateringSchedule'],
      'sunlightNeeds': aiData['sunlightNeeds'],
      'fertilization': aiData['fertilization'],
      'careAdvice': aiData['careAdvice'] ?? [],
      'notes': '',
      'userId': 'current_user', // Added userId field
      'createdAt': FieldValue.serverTimestamp(),
    };

    // Save to Firebase Firestore
    try {
      await FirebaseFirestore.instance
          .collection('my_garden_plants')
          .add(newPlant);

      debugPrint('✅ Plant saved to Firebase: ${plant['name']}');
    } catch (e) {
      debugPrint('❌ Error saving to Firebase: $e');
    }

    // Save to local storage - FIXED: Use correct key 'my_garden_plants_local'
    try {
      final sp = await SharedPreferences.getInstance();
      final plantsJson = sp.getString('my_garden_plants_local');

      List<Map<String, dynamic>> localPlants = [];
      if (plantsJson != null && plantsJson.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(plantsJson);
        localPlants = decoded
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }

      // Add new plant
      final localPlant = Map<String, dynamic>.from(newPlant);
      localPlant['plantedDate'] = DateTime.now().toIso8601String();
      localPlant.remove(
        'userId',
      ); // Remove FieldValue objects for JSON encoding
      localPlant.remove('createdAt');
      localPlants.add(localPlant);

      // Save back
      await sp.setString('my_garden_plants_local', jsonEncode(localPlants));
      debugPrint('✅ Plant saved to local storage: ${plant['name']}');
    } catch (e) {
      debugPrint('❌ Error saving to local storage: $e');
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          tr(
            '✅ {name} added to your garden!',
          ).replaceAll('{name}', plant['name']),
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );

    // FIXED: Close all dialogs and go back to My Garden (not login screen)
    // Pop 3 times: Care Tips Screen -> Plant List -> Add Plant Dialog
    if (!mounted) return;
    Navigator.of(context).pop(); // Close care tips screen
    if (!mounted) return;
    await Future.delayed(const Duration(milliseconds: 100));
    if (!mounted) return;
    Navigator.of(context).pop(); // Close plant list screen
  }

  /// Creates Gemini model with priority for newer versions (same as farmer chatbot)
  GenerativeModel _createChatModel(String apiKey) {
    // Priority list: Use latest Gemini 2.0 models first (same as GeminiVisionService)
    final modelPriority = [
      'gemini-2.0-flash-exp', // Latest experimental
      'gemini-2.0-flash', // Stable 2.0
      'gemini-1.5-pro', // High accuracy fallback
      'gemini-1.5-flash-latest', // Latest 1.5
      'gemini-1.5-flash', // Standard 1.5
      'gemini-pro', // Legacy fallback
    ];

    // Try to use the highest priority model available
    final modelName = modelPriority.first; // Use the best available

    debugPrint('🔧 Creating Gemini text model: $modelName');
    return GenerativeModel(
      model: modelName,
      apiKey: apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.7,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 2048,
      ),
    );
  }
}

/// Plant Care Tips Screen
class PlantCareTipsScreen extends StatelessWidget {
  final Map<String, dynamic> plant;
  final Map<String, dynamic> aiData;

  const PlantCareTipsScreen({
    super.key,
    required this.plant,
    required this.aiData,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        debugPrint('🔙 Care Tips back button pressed, didPop: $didPop');
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F9F5),
        appBar: AppBar(
          title: Text(plant['name']),
          backgroundColor: const Color(0xFF2E7D32),
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              debugPrint('🔙 Care Tips custom back pressed');
              Navigator.of(context).pop();
            },
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Plant header
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Text(plant['emoji'], style: const TextStyle(fontSize: 60)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plant['name'],
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1B5E20),
                            ),
                          ),
                          Text(
                            plant['category'],
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Care schedule
              _buildCard(
                title: '📅 Care Schedule',
                children: [
                  _buildInfoRow(
                    Icons.water_drop,
                    'Watering',
                    aiData['wateringSchedule'] ?? 'Regular watering',
                    Colors.blue,
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    Icons.wb_sunny,
                    'Sunlight',
                    aiData['sunlightNeeds'] ?? 'Moderate sunlight',
                    Colors.orange,
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    Icons.eco,
                    'Fertilization',
                    aiData['fertilization'] ?? 'Monthly fertilization',
                    Colors.green,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Care tips
              if ((aiData['careAdvice'] as List?)?.isNotEmpty == true)
                _buildCard(
                  title: '💡 Care Tips',
                  children: [
                    ...(aiData['careAdvice'] as List).map(
                      (tip) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.check_circle,
                              color: Color(0xFF2E7D32),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(tip.toString())),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

              if ((aiData['careAdvice'] as List?)?.isNotEmpty == true)
                const SizedBox(height: 16),

              // Additional info
              _buildCard(
                title: '🌱 Growing Info',
                children: [
                  if (aiData['soilType'] != null)
                    _buildDetailRow('Soil Type', aiData['soilType']),
                  if (aiData['temperature'] != null)
                    _buildDetailRow('Temperature', aiData['temperature']),
                  if (aiData['growthTips'] != null)
                    _buildDetailRow('Growth Tips', aiData['growthTips']),
                  if (aiData['harvestDays'] != null)
                    _buildDetailRow(
                      'Harvest Time',
                      '${aiData['harvestDays']} days',
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Common issues
              if ((aiData['commonIssues'] as List?)?.isNotEmpty == true)
                _buildCard(
                  title: '👀 Watch Out For',
                  children: [
                    ...(aiData['commonIssues'] as List).map(
                      (issue) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.warning_amber,
                              size: 16,
                              color: Colors.orange[700],
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                issue.toString(),
                                style: TextStyle(color: Colors.grey[700]),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

              if ((aiData['commonIssues'] as List?)?.isNotEmpty == true)
                const SizedBox(height: 24),

              // Add to garden button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _addToGarden(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.add_circle),
                  label: const Text(
                    'Add to My Garden',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard({required String title, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1B5E20),
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  Future<void> _addToGarden(BuildContext context) async {
    final newPlant = {
      'name': plant['name'],
      'emoji': plant['emoji'],
      'category': plant['category'],
      'healthStatus': 'healthy',
      'growthStage': 'vegetative',
      'plantedDate': FieldValue.serverTimestamp(),
      'lastWatered': null,
      'lastFertilized': null,
      'intervalDays': 7,
      'harvestDays': aiData['harvestDays'] ?? 60,
      'harvestCount': 0,
      'photos': [],
      'aiData': aiData,
      'wateringSchedule': aiData['wateringSchedule'],
      'sunlightNeeds': aiData['sunlightNeeds'],
      'fertilization': aiData['fertilization'],
      'careAdvice': aiData['careAdvice'] ?? [],
      'notes': '',
      'userId': 'current_user',
      'createdAt': FieldValue.serverTimestamp(),
    };

    // Save to Firebase Firestore
    try {
      await FirebaseFirestore.instance
          .collection('my_garden_plants')
          .add(newPlant);

      debugPrint('✅ Plant saved to Firebase successfully');
    } catch (e) {
      debugPrint('❌ Error saving to Firebase: $e');
    }

    // Save to local storage - FIXED: Use correct key 'my_garden_plants_local'
    try {
      final sp = await SharedPreferences.getInstance();
      final plantsJson = sp.getString('my_garden_plants_local');

      List<Map<String, dynamic>> localPlants = [];
      if (plantsJson != null && plantsJson.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(plantsJson);
        localPlants = decoded
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }

      // Add new plant
      final localPlant = Map<String, dynamic>.from(newPlant);
      localPlant['plantedDate'] = DateTime.now().toIso8601String();
      localPlant.remove(
        'userId',
      ); // Remove FieldValue objects for JSON encoding
      localPlant.remove('createdAt');
      localPlants.add(localPlant);

      // Save back
      await sp.setString('my_garden_plants_local', jsonEncode(localPlants));
      debugPrint('✅ Plant saved to local storage successfully');
    } catch (e) {
      debugPrint('❌ Error saving to local storage: $e');
    }

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ ${plant['name']} added to your garden!'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );

    // FIXED: Close care tips screen and return to My Garden (not login screen)
    // Just pop once - this screen only
    if (!context.mounted) return;
    Navigator.of(context).pop();
  }
}
