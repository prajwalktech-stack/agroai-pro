// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '/features/farmer/chatbot/services/gemini_service.dart';
import '../../../services/translation/translation_mixin.dart';

/// AI-Powered Plant Growth Tracking with photo history and predictions
class AiGrowthDashboardScreen extends StatefulWidget {
  const AiGrowthDashboardScreen({super.key});

  @override
  State<AiGrowthDashboardScreen> createState() =>
      _AiGrowthDashboardScreenState();
}

class _AiGrowthDashboardScreenState extends State<AiGrowthDashboardScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _plantNameController = TextEditingController();
  final GeminiService _geminiService = GeminiService();
  final FlutterTts _flutterTts = FlutterTts();

  late TabController _tabController;

  Uint8List? _currentImageBytes;
  bool _isAnalyzing = false;
  String? _currentAnalysis;
  bool _isSpeaking = false;

  List<PlantGrowthRecord> _growthHistory = [];
  bool _isLoadingHistory = false;

  String? _userId;

  @override
  void initState() {
    super.initState();
    _preloadGrowthDashboardTranslations();
    _tabController = TabController(length: 4, vsync: this);
    _initializeUser();
    _initializeTts();
  }

  void _preloadGrowthDashboardTranslations() {
    preloadTranslations([
      // Screen title & tabs
      '🌱 AI Growth Tracker',
      'Capture',
      'History',
      'Insights',
      'Compare',

      // Capture tab - Header & instructions
      '📸 Take Plant Photo',
      'Capture or upload a photo to track growth, get AI analysis, and predictions.',
      'Plant Name',
      'e.g., Tomato Plant #1, Rose Bush',
      'Camera',
      'Gallery',
      'Photo Library',
      'Take Picture',
      'Select from Gallery',

      // How it works section
      'How it works',
      '1. Enter your plant name',
      '2. Take or upload a clear photo',
      '3. AI analyzes health and growth',
      '4. Get predictions and care tips',
      '5. Track progress over time',

      // Analysis states
      '🤖 AI is analyzing your plant...',
      'Analyzing...',
      'Processing image...',
      'Getting AI insights...',
      'Analyze with AI',
      'Start Analysis',
      'Analyze Now',

      // Analysis complete
      'Analysis Complete!',
      'Analysis complete and saved!',
      'Successfully analyzed',
      'Analysis ready',

      // TTS (Text-to-Speech)
      'Read analysis aloud',
      'Stop reading',
      'Listen to analysis',
      'Pause reading',
      'Resume reading',
      'Speaking...',

      // Actions
      'New Photo',
      'Take Another',
      'Retake',
      'Copy',
      'Copied to clipboard!',
      'Share',
      'Save',
      'Delete',
      'Edit',
      'View Details',
      'View Full Analysis',
      'Compare',
      'Compare with Previous',

      // History tab
      'Please sign in to view history',
      'No records yet',
      'Start by capturing your first plant photo!',
      'Loading history...',
      'Refreshing...',
      'photos',
      'photo',
      'records',
      'record',

      // Time indicators
      'Today',
      'Yesterday',
      'days ago',
      'hours ago',
      'minutes ago',
      'Just now',
      'Last week',
      'Last month',

      // Health ratings
      'Health:',
      'Health Score',
      'Plant Health',
      'Overall Health',
      'Current Health',
      'Health Rating',
      'Excellent',
      'Very Good',
      'Good',
      'Fair',
      'Poor',
      'Critical',

      // Plant status
      'Healthy',
      'Needs Care',
      'Needs Attention',
      'Critical Condition',
      'Improving',
      'Declining',
      'Stable',

      // Comparison
      'Growth Comparison',
      'Comparing photos taken',
      'days apart',
      'days between photos',
      'Growth Progress',
      'Progress Report',
      'Need at least 2 photos to compare',
      'No previous photos found',
      'Select photos to compare',

      // Growth indicators
      'Plant is improving!',
      'Plant health is stable',
      'Plant needs attention',
      'Significant improvement',
      'Slight improvement',
      'No change',
      'Slight decline',
      'Significant decline',
      'points',
      'point',

      // Insights tab - Statistics
      'No data yet. Start tracking your plants!',
      'Plants Tracked',
      'Total Photos',
      'Avg Health',
      'Average Health',
      'Best Health',
      'Lowest Health',
      'Total Records',
      'Active Plants',

      // Insights - Attention needed
      'plant needs attention',
      'plants need attention',
      'All plants healthy',
      'Some plants need care',
      'Attention Required',
      'Action Needed',

      // Recent activity
      'Recent Activity',
      'Latest Updates',
      'Recent Photos',
      'Recent Analysis',
      'Activity Timeline',

      // Compare tab
      'Side by Side',
      'Before & After',
      'Growth Timeline',
      'Visual Comparison',
      'Progress Over Time',

      // Menu options
      'Options',
      'More Options',
      'Settings',
      'Help',

      // Dialog & confirmations
      'Close',
      'Cancel',
      'Confirm',
      'OK',
      'Yes',
      'No',
      'Save Changes',
      'Discard',

      // Delete confirmation
      'Delete Record',
      'Delete Photo',
      'Are you sure?',
      'This action cannot be undone',
      'Record deleted',
      'Photo deleted',
      'Deleted successfully',

      // Error messages
      'Failed to capture photo:',
      'Failed to pick photo:',
      'Please enter a plant name first',
      'Analysis failed:',
      'Failed to load history:',
      'Failed to save record:',
      'Failed to delete:',
      'Failed to speak:',
      'Error loading data',
      'Network error',
      'Please try again',

      // Success messages
      'Photo captured successfully',
      'Analysis saved',
      'Record updated',
      'Changes saved',

      // AI Analysis sections
      'AI',
      'Analysis',
      'AI Analysis',
      'Gemini Analysis',
      'Detailed Analysis',
      'Full Report',

      // Analysis content headers
      'Current Health Assessment',
      'Growth Analysis',
      'Future Predictions',
      'Care Recommendations',
      'Timeline Forecast',
      'Health Status',
      'Growth Stage',
      'Recommendations',
      'Predictions',
      'Next Steps',

      // Plant care terms
      'Watering',
      'Fertilizer',
      'Sunlight',
      'Pruning',
      'Pest Control',
      'Disease Prevention',
      'Soil',
      'Nutrients',
      'Temperature',
      'Humidity',

      // Growth stages
      'Seedling',
      'Vegetative',
      'Flowering',
      'Fruiting',
      'Mature',
      'Harvest Ready',

      // Time periods
      'Week',
      'Weeks',
      'Month',
      'Months',
      'Day',
      'Days',
      'Hour',
      'Hours',

      // Predictions
      'Next Week',
      'Next 2 Weeks',
      'Next 3 Weeks',
      'Next 4 Weeks',
      'Next Month',
      'Expected Growth',
      'Forecast',

      // Common plant names (examples)
      'Tomato',
      'Rose',
      'Chili',
      'Pepper',
      'Basil',
      'Mint',
      'Cucumber',
      'Lettuce',
      'Spinach',
      'Coriander',

      // Issues & diseases
      'Pest',
      'Disease',
      'Deficiency',
      'Overwatering',
      'Underwatering',
      'Sunburn',
      'Root Rot',
      'Leaf Spot',
      'Wilting',
      'Yellowing',

      // Loading states
      'Loading...',
      'Please wait...',
      'Processing...',
      'Saving...',
      'Uploading...',
      'Downloading...',

      // Empty states
      'No photos',
      'No data',
      'No records',
      'Nothing to show',
      'Start tracking',
      'Get started',

      // Firebase & Auth
      'Sign in required',
      'Authentication needed',
      'Please sign in',
      'Login to continue',
      'Not signed in',

      // Photo quality tips
      'Take clear photo',
      'Good lighting',
      'Focus on plant',
      'Avoid shadows',
      'Close-up preferred',

      // Additional UI text
      'Swipe to view',
      'Tap to expand',
      'Pull to refresh',
      'Scroll for more',
      'Show more',
      'Show less',
      'Expand',
      'Collapse',

      // Comparison results
      'Growth detected',
      'No growth',
      'Health improved',
      'Health declined',
      'Same condition',
      'Better condition',
      'Worse condition',

      // Additional stats
      'Growth Rate',
      'Recovery Rate',
      'Success Rate',
      'Survival Rate',
      'Overall Progress',

      // Tips & guides
      'Tip',
      'Tips',
      'Guide',
      'Tutorial',
      'Learn More',
      'See Examples',

      // Notifications
      'New analysis available',
      'Photo uploaded',
      'Record saved',
      'Update available',

      // Additional features
      'Export',
      'Export Data',
      'Download Report',
      'Print',
      'Share Results',
      'Copy Analysis',

      // Voice features
      'Voice',
      'Audio',
      'Sound',
      'Volume',
      'Mute',
      'Unmute',
    ]);
    debugPrint('✅ AI Growth Dashboard Screen: All translations preloaded');
  }

  Future<void> _initializeTts() async {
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
  }

  Future<void> _initializeUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() => _userId = user.uid);
      await _loadGrowthHistory();
    }
  }

  Future<void> _loadGrowthHistory() async {
    if (_userId == null) return;

    setState(() => _isLoadingHistory = true);

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('farmers')
          .doc(_userId)
          .collection('plant_growth_records')
          .orderBy('timestamp', descending: true)
          .limit(50)
          .get();

      final records = snapshot.docs
          .map((doc) => PlantGrowthRecord.fromFirestore(doc))
          .toList();

      if (!mounted) return;
      setState(() {
        _growthHistory = records;
        _isLoadingHistory = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingHistory = false);
      _showError('Failed to load history: $e');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _plantNameController.dispose();
    _flutterTts.stop();
    super.dispose();
  }

  // Photo capture methods
  Future<void> _takePhoto() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (!mounted) return;

      setState(() {
        _currentImageBytes = bytes;
        _currentAnalysis = null;
      });
    } catch (e) {
      _showError('${tr('Failed to capture photo:')} $e');
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (!mounted) return;

      setState(() {
        _currentImageBytes = bytes;
        _currentAnalysis = null;
      });
    } catch (e) {
      _showError('${tr('Failed to pick photo:')} $e');
    }
  }

  // AI Analysis with Gemini
  Future<void> _analyzeWithGemini() async {
    if (_currentImageBytes == null || _userId == null) return;

    final plantName = _plantNameController.text.trim();
    if (plantName.isEmpty) {
      _showError(tr('Please enter a plant name first'));
      return;
    }

    setState(() => _isAnalyzing = true);

    try {
      // Save image to temporary file for Gemini API
      final tempDir = await getTemporaryDirectory();
      final tempFile = File(
        '${tempDir.path}/temp_plant_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await tempFile.writeAsBytes(_currentImageBytes!);

      // Build comprehensive prompt for Gemini
      final prompt = _buildAnalysisPrompt(plantName);

      final response = await _geminiService.analyzeImage(
        tempFile,
        additionalContext: prompt,
      );

      // Cleanup temp file
      try {
        await tempFile.delete();
      } catch (_) {}

      if (!mounted) return;

      final base64Image = base64Encode(_currentImageBytes!);

      // Clean markdown formatting for better readability
      final cleanedResponse = _cleanMarkdownFormatting(response);

      // Save to Firebase
      await _saveGrowthRecord(
        plantName: plantName,
        imageBase64: base64Image,
        analysis: cleanedResponse,
      );

      setState(() {
        _currentAnalysis = cleanedResponse;
        _isAnalyzing = false;
      });

      await _loadGrowthHistory();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Analysis complete and saved!')),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      _showError('${tr('Analysis failed:')} $e');
    }
  }

  String _buildAnalysisPrompt(String plantName) {
    final previousRecords = _growthHistory
        .where((r) => r.plantName.toLowerCase() == plantName.toLowerCase())
        .take(3)
        .toList();

    final buffer = StringBuffer();
    buffer.writeln(
      'You are an expert agricultural AI analyzing a plant photo for a farmer.',
    );
    buffer.writeln('\nPLANT NAME: $plantName');
    buffer.writeln(
      '\nIMPORTANT: Write in simple, clear English without using markdown symbols like **, ##, or bullet points. Use natural sentences and emojis.',
    );
    buffer.writeln('\nYOUR TASK:');
    buffer.writeln('1. Current Health Assessment:');
    buffer.writeln('   - Identify plant type and growth stage');
    buffer.writeln('   - Analyze leaf color, size, and overall health');
    buffer.writeln(
      '   - Check for signs of disease, pests, or nutrient deficiency',
    );
    buffer.writeln('   - Rate current health (1-10)');

    buffer.writeln('\n2. Growth Analysis:');
    if (previousRecords.isNotEmpty) {
      buffer.writeln('   - IMPORTANT: Compare with previous photos:');
      for (int i = 0; i < previousRecords.length; i++) {
        final record = previousRecords[i];
        final daysAgo = DateTime.now().difference(record.timestamp).inDays;
        buffer.writeln(
          '     Photo from $daysAgo days ago (${DateFormat('MMM dd').format(record.timestamp)})',
        );
      }
      buffer.writeln(
        '   - Determine if this is the SAME plant or a DIFFERENT plant',
      );
      buffer.writeln(
        '   - If same plant: Calculate growth rate, compare size and health',
      );
      buffer.writeln('   - If different plant: Note the differences clearly');
    } else {
      buffer.writeln('   - This is the first photo for this plant');
      buffer.writeln('   - Establish baseline measurements');
    }

    buffer.writeln('\n3. Future Predictions (Next 1, 2, 3, 4 weeks):');
    buffer.writeln('   - Describe how plant will look each week');
    buffer.writeln('   - Expected size, leaf count, flowering');
    buffer.writeln('   - Potential issues to watch for');

    buffer.writeln('\n4. Care Recommendations:');
    buffer.writeln('   - Watering schedule (frequency and amount)');
    buffer.writeln('   - Fertilizer type and application (NPK ratios)');
    buffer.writeln('   - Sunlight requirements');
    buffer.writeln('   - Pruning or maintenance tasks');
    buffer.writeln('   - Pest/disease prevention');

    buffer.writeln('\n5. Timeline Forecast:');
    buffer.writeln('   - Expected harvest/flowering date (if applicable)');
    buffer.writeln('   - Critical care dates for next month');

    buffer.writeln(
      '\nFORMAT: Use clear sections with emojis. Write like you are talking to a farmer. No markdown formatting symbols.',
    );

    return buffer.toString();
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
    if (_isSpeaking) {
      await _flutterTts.stop();
      setState(() => _isSpeaking = false);
      return;
    }

    setState(() => _isSpeaking = true);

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

      await _flutterTts.speak(speechText);
    } catch (e) {
      setState(() => _isSpeaking = false);
      _showError('Failed to speak: $e');
    }
  }

  Future<void> _saveGrowthRecord({
    required String plantName,
    required String imageBase64,
    required String analysis,
  }) async {
    if (_userId == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('farmers')
          .doc(_userId)
          .collection('plant_growth_records')
          .add({
            'plantName': plantName,
            'imageBase64': imageBase64,
            'analysis': analysis,
            'timestamp': FieldValue.serverTimestamp(),
            'healthRating': _extractHealthRating(analysis),
          });
    } catch (e) {
      debugPrint('Failed to save growth record: $e');
    }
  }

  int _extractHealthRating(String analysis) {
    final match = RegExp(
      r'health[:\s]*(\d+)/10',
      caseSensitive: false,
    ).firstMatch(analysis);
    if (match != null) {
      return int.tryParse(match.group(1) ?? '5') ?? 5;
    }
    return 5; // Default
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Future<void> _deleteRecord(String recordId) async {
    if (_userId == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('farmers')
          .doc(_userId)
          .collection('plant_growth_records')
          .doc(recordId)
          .delete();

      await _loadGrowthHistory();

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('Record deleted'))));
    } catch (e) {
      _showError('Failed to delete: $e');
    }
  }

  Future<void> _compareWithPrevious(PlantGrowthRecord current) async {
    final previousRecords = _growthHistory
        .where(
          (r) =>
              r.plantName == current.plantName &&
              r.id != current.id &&
              r.timestamp.isBefore(current.timestamp),
        )
        .take(1)
        .toList();

    if (previousRecords.isEmpty) {
      _showError('No previous record found for comparison');
      return;
    }

    final previous = previousRecords.first;
    final daysBetween = current.timestamp.difference(previous.timestamp).inDays;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Growth Comparison')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${tr('Comparing photos taken')} $daysBetween ${tr('days apart')}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          DateFormat('MMM dd, yyyy').format(previous.timestamp),
                          style: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            base64Decode(previous.imageBase64),
                            height: 120,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${tr('Health:')} ${previous.healthRating}/10',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          DateFormat('MMM dd, yyyy').format(current.timestamp),
                          style: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            base64Decode(current.imageBase64),
                            height: 120,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${tr('Health:')} ${current.healthRating}/10',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildGrowthIndicator(
                previous.healthRating,
                current.healthRating,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildGrowthIndicator(int previousHealth, int currentHealth) {
    final difference = currentHealth - previousHealth;
    final isImproving = difference > 0;
    final isStable = difference == 0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isImproving
            ? Colors.green.withValues(alpha: 0.1)
            : isStable
            ? Colors.blue.withValues(alpha: 0.1)
            : Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            isImproving
                ? Icons.trending_up
                : isStable
                ? Icons.trending_flat
                : Icons.trending_down,
            color: isImproving
                ? Colors.green
                : isStable
                ? Colors.blue
                : Colors.red,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isImproving
                  ? '✅ ${tr('Plant is improving!')} (+$difference ${tr('points')})'
                  : isStable
                  ? '➡️ ${tr('Plant health is stable')}'
                  : '⚠️ ${tr('Plant needs attention')} ($difference ${tr('points')})',
              style: TextStyle(
                color: isImproving
                    ? Colors.green.shade700
                    : isStable
                    ? Colors.blue.shade700
                    : Colors.red.shade700,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('🌱 AI Growth Tracker')),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.camera_alt), text: 'Capture'),
            Tab(icon: Icon(Icons.history), text: 'History'),
            Tab(icon: Icon(Icons.insights), text: 'Insights'),
            Tab(icon: Icon(Icons.compare), text: 'Compare'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildCaptureTab(),
          _buildHistoryTab(),
          _buildInsightsTab(),
          _buildCompareTab(),
        ],
      ),
    );
  }

  // Tab 1: Capture & Analyze
  Widget _buildCaptureTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('📸 Take Plant Photo'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr(
                      'Capture or upload a photo to track growth, get AI analysis, and predictions.',
                    ),
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _plantNameController,
                    decoration: InputDecoration(
                      labelText: tr('Plant Name'),
                      hintText: tr('e.g., Tomato Plant #1, Rose Bush'),
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.eco),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isAnalyzing ? null : _takePhoto,
                          icon: const Icon(Icons.camera_alt),
                          label: Text(tr('Camera')),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.all(16),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isAnalyzing ? null : _pickFromGallery,
                          icon: const Icon(Icons.photo_library),
                          label: Text(tr('Gallery')),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.all(16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (_currentImageBytes != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    child: Image.memory(
                      _currentImageBytes!,
                      height: 300,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        if (_isAnalyzing)
                          Column(
                            children: [
                              const CircularProgressIndicator(),
                              const SizedBox(height: 8),
                              Text(tr('🤖 AI is analyzing your plant...')),
                            ],
                          )
                        else if (_currentAnalysis == null)
                          ElevatedButton.icon(
                            onPressed: _analyzeWithGemini,
                            icon: const Icon(Icons.auto_awesome),
                            label: Text(tr('Analyze with AI')),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 32,
                                vertical: 16,
                              ),
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                            ),
                          ),

                        if (_currentAnalysis != null) ...[
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.check_circle,
                                      color: Colors.green,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        tr('Analysis Complete!'),
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.green,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: Icon(
                                        _isSpeaking
                                            ? Icons.stop_circle
                                            : Icons.volume_up,
                                        color: Colors.green,
                                        size: 28,
                                      ),
                                      onPressed: () =>
                                          _speakAnalysis(_currentAnalysis!),
                                      tooltip: _isSpeaking
                                          ? tr('Stop reading')
                                          : tr('Read analysis aloud'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                SelectableText(
                                  _currentAnalysis!,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      _currentImageBytes = null;
                                      _currentAnalysis = null;
                                    });
                                  },
                                  icon: const Icon(Icons.refresh),
                                  label: Text(tr('New Photo')),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: _currentAnalysis!),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          tr('Copied to clipboard!'),
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.copy),
                                  label: Text(tr('Copy')),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),
          Card(
            color: Colors.blue.withValues(alpha: 0.1),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.blue),
                      const SizedBox(width: 8),
                      Text(
                        tr('How it works'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(tr('1. Enter your plant name')),
                  Text(tr('2. Take or upload a clear photo')),
                  Text(tr('3. AI analyzes health and growth')),
                  Text(tr('4. Get predictions and care tips')),
                  Text(tr('5. Track progress over time')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Tab 2: Growth History
  Widget _buildHistoryTab() {
    if (_userId == null) {
      return Center(child: Text(tr('Please sign in to view history')));
    }

    if (_isLoadingHistory) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_growthHistory.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              tr('No records yet'),
              style: const TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              tr('Start by capturing your first plant photo!'),
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    // Group by plant name
    final groupedRecords = <String, List<PlantGrowthRecord>>{};
    for (final record in _growthHistory) {
      groupedRecords.putIfAbsent(record.plantName, () => []).add(record);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: groupedRecords.length,
      itemBuilder: (context, index) {
        final plantName = groupedRecords.keys.elementAt(index);
        final records = groupedRecords[plantName]!;

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: ExpansionTile(
            leading: const Icon(Icons.eco, color: Colors.green),
            title: Text(
              plantName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('${records.length} ${tr('photos')}'),
            children: records.map((record) {
              final daysAgo = DateTime.now()
                  .difference(record.timestamp)
                  .inDays;
              return ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    base64Decode(record.imageBase64),
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                  ),
                ),
                title: Text(
                  DateFormat('MMM dd, yyyy • hh:mm a').format(record.timestamp),
                ),
                subtitle: Text(
                  daysAgo == 0
                      ? tr('Today')
                      : '$daysAgo ${tr('days ago')} • ${tr('Health:')} ${record.healthRating}/10',
                ),
                trailing: PopupMenuButton(
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'view',
                      child: Row(
                        children: [
                          const Icon(Icons.visibility),
                          const SizedBox(width: 8),
                          Text(tr('View Details')),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'compare',
                      child: Row(
                        children: [
                          const Icon(Icons.compare_arrows),
                          const SizedBox(width: 8),
                          Text(tr('Compare')),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(Icons.delete, color: Colors.red),
                          const SizedBox(width: 8),
                          Text(
                            tr('Delete'),
                            style: const TextStyle(color: Colors.red),
                          ),
                        ],
                      ),
                    ),
                  ],
                  onSelected: (value) {
                    if (value == 'view') {
                      _showRecordDetails(record);
                    } else if (value == 'compare') {
                      _compareWithPrevious(record);
                    } else if (value == 'delete') {
                      _deleteRecord(record.id);
                    }
                  },
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  void _showRecordDetails(PlantGrowthRecord record) {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Image.memory(
                  base64Decode(record.imageBase64),
                  height: 300,
                  fit: BoxFit.cover,
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.plantName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateFormat(
                          'MMMM dd, yyyy • hh:mm a',
                        ).format(record.timestamp),
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.favorite,
                            color: Colors.red,
                            size: 20,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${tr('Health:')} ${record.healthRating}/10',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: Icon(
                              _isSpeaking ? Icons.stop_circle : Icons.volume_up,
                              color: Colors.green,
                            ),
                            onPressed: () {
                              _speakAnalysis(record.analysis);
                              setDialogState(() {});
                            },
                            tooltip: _isSpeaking
                                ? 'Stop reading'
                                : 'Read analysis aloud',
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Text(
                        '${tr('AI')} ${tr('Analysis')}:',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        record.analysis,
                        style: const TextStyle(height: 1.5),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton(
                    onPressed: () {
                      if (_isSpeaking) {
                        _flutterTts.stop();
                        setState(() => _isSpeaking = false);
                      }
                      Navigator.pop(context);
                    },
                    child: Text(tr('Close')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Tab 3: Insights & Statistics
  Widget _buildInsightsTab() {
    if (_growthHistory.isEmpty) {
      return Center(
        child: Text(tr('No data yet. Start tracking your plants!')),
      );
    }

    // Calculate statistics
    final plantCount = _growthHistory.map((r) => r.plantName).toSet().length;
    final totalPhotos = _growthHistory.length;
    final avgHealth = _growthHistory.isEmpty
        ? 0.0
        : _growthHistory.map((r) => r.healthRating).reduce((a, b) => a + b) /
              _growthHistory.length;

    final healthyPlants = _growthHistory
        .where((r) => r.healthRating >= 7)
        .length;
    final needsAttention = _growthHistory
        .where((r) => r.healthRating < 5)
        .length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  '🌱',
                  '$plantCount',
                  tr('Plants Tracked'),
                  Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  '📸',
                  '$totalPhotos',
                  tr('Total Photos'),
                  Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  '💚',
                  avgHealth.toStringAsFixed(1),
                  tr('Avg Health'),
                  Colors.teal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  '✅',
                  '$healthyPlants',
                  tr('Healthy'),
                  Colors.green,
                ),
              ),
            ],
          ),
          if (needsAttention > 0) ...[
            const SizedBox(height: 12),
            Card(
              color: Colors.orange.withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.warning, color: Colors.orange),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        needsAttention > 1
                            ? '$needsAttention ${tr('plants need attention')}'
                            : '$needsAttention ${tr('plant needs attention')}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Text(
            tr('Recent Activity'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ..._growthHistory.take(5).map((record) {
            final daysAgo = DateTime.now().difference(record.timestamp).inDays;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    base64Decode(record.imageBase64),
                    width: 50,
                    height: 50,
                    fit: BoxFit.cover,
                  ),
                ),
                title: Text(record.plantName),
                subtitle: Text(
                  daysAgo == 0 ? tr('Today') : '$daysAgo ${tr('days ago')}',
                ),
                trailing: Chip(
                  label: Text(
                    '${record.healthRating}/10',
                    style: const TextStyle(fontSize: 12),
                  ),
                  backgroundColor: record.healthRating >= 7
                      ? Colors.green.withValues(alpha: 0.2)
                      : record.healthRating >= 5
                      ? Colors.orange.withValues(alpha: 0.2)
                      : Colors.red.withValues(alpha: 0.2),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildStatCard(String emoji, String value, String label, Color color) {
    return Card(
      color: color.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 32)),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // Tab 4: Side-by-Side Comparison
  Widget _buildCompareTab() {
    if (_growthHistory.length < 2) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.compare_arrows, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              tr('Need at least 2 photos to compare'),
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: (_growthHistory.length / 2).ceil(),
      itemBuilder: (context, index) {
        final idx1 = index * 2;
        final idx2 = idx1 + 1;

        if (idx2 >= _growthHistory.length) {
          return const SizedBox.shrink();
        }

        final record1 = _growthHistory[idx1];
        final record2 = _growthHistory[idx2];
        final daysDiff = record2.timestamp.difference(record1.timestamp).inDays;

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${record1.plantName} - ${tr('Growth Progress')}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '$daysDiff ${tr('days between photos')}',
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              base64Decode(record2.imageBase64),
                              height: 150,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            DateFormat('MMM dd').format(record2.timestamp),
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            'Health: ${record2.healthRating}/10',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(Icons.arrow_forward, size: 32),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              base64Decode(record1.imageBase64),
                              height: 150,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            DateFormat('MMM dd').format(record1.timestamp),
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            'Health: ${record1.healthRating}/10',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildGrowthIndicator(
                  record2.healthRating,
                  record1.healthRating,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// Data Model
class PlantGrowthRecord {
  final String id;
  final String plantName;
  final String imageBase64;
  final String analysis;
  final DateTime timestamp;
  final int healthRating;

  PlantGrowthRecord({
    required this.id,
    required this.plantName,
    required this.imageBase64,
    required this.analysis,
    required this.timestamp,
    required this.healthRating,
  });

  String tr(String text) => text;

  factory PlantGrowthRecord.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PlantGrowthRecord(
      id: doc.id,
      plantName: data['plantName'] ?? 'Unknown',
      imageBase64: data['imageBase64'] ?? '',
      analysis: data['analysis'] ?? '',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      healthRating: data['healthRating'] ?? 5,
    );
  }
}
