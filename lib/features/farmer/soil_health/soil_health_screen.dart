// Three-tier Translation System: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/services/translation/translation_mixin.dart';
import '../chatbot/services/gemini_service.dart';
import '/app/local_store.dart';
import '../user_profiles/user_profiles_screen.dart';
import 'dart:developer' as developer;
import '/services/weather/weather_facade.dart';
import '/services/weather/models.dart';
import 'package:flutter_tts/flutter_tts.dart';

class SoilHealthScreen extends StatefulWidget {
  const SoilHealthScreen({super.key});

  @override
  State<SoilHealthScreen> createState() => _SoilHealthScreenState();
}

class _SoilHealthScreenState extends State<SoilHealthScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  late TabController _tabController;
  String _location = 'Loading...';
  String _soilType = 'Unknown';
  double _soilHealthScore = 0.0;
  final FlutterTts _flutterTts = FlutterTts();
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _loadUserProfile();
    _loadSoilData();
    _initializeTts();
    _preloadTranslations();
  }

  Future<void> _preloadTranslations() async {
    await preloadTranslations([
      // Main screen
      'Smart Soil Analysis', 'Soil Test History', 'How to Use', 'Dashboard',
      'Lab Test', 'Fertilizer', 'Calendar', 'Close', 'Got it!',
      'Your previous soil tests will appear here.',
      'Start by taking an AI analysis or lab test!',
      'How to Use Smart Soil Analysis',

      // Info sections
      '📸 AI Analysis',
      'Take a photo of your soil and get instant AI-powered analysis with recommendations.',
      '📊 Dashboard',
      'View your soil health score, NPK levels, and personalized recommendations.',
      '🧪 Lab Test',
      'Record professional lab test results for accurate tracking and analysis.',
      '🌱 Fertilizer',
      'Get AI-powered fertilizer recommendations based on your soil and crops.',
      '📅 Calendar',
      'Follow seasonal soil management activities for optimal soil health.',
      '🌿 Organic',
      'Discover organic and natural solutions for soil improvement.',

      // AI Analysis tab
      'AI-Powered Soil Analysis',
      'Take a photo of your soil and get instant AI analysis',
      'Take Photo',
      'From Gallery',
      'Error taking photo: ',
      'Error picking image: ',
      'Failed to speak: ',
      'Analyzing soil image...',
      'Please wait while our AI examines your soil',
      '🔊 Listen to Analysis', '⏸ Stop Speaking', '📝 Analysis Results',
      'How It Works',
      'Take a Clear Photo',
      'Capture soil from 6-8 inches depth in good lighting',
      'AI Analysis', 'Our AI examines color, texture, moisture, and more',
      'Get Recommendations', 'Receive actionable advice for soil improvement',

      // Dashboard tab
      'Loading real-time soil data...', 'Soil Health Score',
      '✅ Excellent Soil Health',
      '⚠️ Needs Improvement',
      '❌ Critical Attention Required',
      'Last tested: ', 'Conduct lab test for accurate data', 'NPK Levels',
      'Nitrogen (N)',
      'Phosphorus (P)',
      'Potassium (K)',
      'Low',
      'Medium',
      'High',
      'Optimal',

      // Lab Test tab
      'Professional Lab Analysis', 'Enter Your Soil Test Results',
      'Nitrogen (N) - kg/ha', 'Phosphorus (P) - kg/ha', 'Potassium (K) - kg/ha',
      'pH Level', 'Organic Carbon (%)', 'Save Test Results', 'Test History',
      'Delete', 'Tested on: ', 'N: ', 'P: ', 'K: ', 'pH: ', 'OC: ',

      // Fertilizer tab
      'Smart Fertilizer Advisor',
      'Your Crop',
      'Select Crop',
      'Field Size (acres)',
      'Get Recommendations', 'Recommended Fertilizers', 'Application Rate',
      'Timing', 'Expected Cost', 'NPK Ratio', 'Benefits', 'Application Method',

      // Calendar tab
      'Soil Management Calendar',
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July', 'August', 'September', 'October', 'November', 'December',

      // Organic tab
      'Organic Soil Solutions', 'Natural & Eco-Friendly Practices',
      'Compost',
      'Vermicompost',
      'Green Manure',
      'Biofertilizers',
      'Mulching',
      'Crop Rotation',

      // Common terms
      'Loading...', 'Unknown', 'Error', 'Success', 'Failed', 'Optimal', 'Poor',
      'Moderate', 'Good', 'Excellent', 'Warning', 'Critical',
    ]);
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

  @override
  void dispose() {
    _tabController.dispose();
    _flutterTts.stop();
    super.dispose();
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

  Future<void> _loadSoilData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _soilType = prefs.getString('soil_type') ?? 'Unknown';
        _soilHealthScore = prefs.getDouble('soil_health_score') ?? 0.0;
      });
    } catch (e) {
      developer.log('Error loading soil data: $e');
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
            const Icon(Icons.terrain_outlined),
            const SizedBox(width: 8),
            Text(tr('Smart Soil Analysis')),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: tr('Soil Test History'),
            onPressed: () => _showHistoryDialog(),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: tr('How to Use'),
            onPressed: () => _showInfoDialog(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: [
            Tab(icon: const Icon(Icons.camera_alt), text: tr('AI Analysis')),
            Tab(icon: const Icon(Icons.dashboard), text: tr('Dashboard')),
            Tab(icon: const Icon(Icons.science), text: tr('Lab Test')),
            Tab(icon: const Icon(Icons.local_florist), text: tr('Fertilizer')),
            Tab(icon: const Icon(Icons.calendar_today), text: tr('Calendar')),
            Tab(icon: const Icon(Icons.eco), text: tr('Organic')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _AIAnalysisTab(location: _location),
          _DashboardTab(
            soilType: _soilType,
            healthScore: _soilHealthScore,
            location: _location,
          ),
          _LabTestTab(),
          _FertilizerRecommendationTab(),
          _SoilCalendarTab(),
          _OrganicSolutionsTab(),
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
            const Icon(Icons.history),
            const SizedBox(width: 12),
            Text(tr('Soil Test History')),
          ],
        ),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr('Your previous soil tests will appear here.')),
              const SizedBox(height: 16),
              Text(tr('Start by taking an AI analysis or lab test!')),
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
            const Icon(Icons.info_outline, color: Colors.blue),
            const SizedBox(width: 12),
            Text(tr('How to Use Smart Soil Analysis')),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _InfoSection(
                '📸 AI Analysis',
                'Take a photo of your soil and get instant AI-powered analysis with recommendations.',
              ),
              SizedBox(height: 12),
              _InfoSection(
                '📊 Dashboard',
                'View your soil health score, NPK levels, and personalized recommendations.',
              ),
              SizedBox(height: 12),
              _InfoSection(
                '🧪 Lab Test',
                'Record professional lab test results for accurate tracking and analysis.',
              ),
              SizedBox(height: 12),
              _InfoSection(
                '🌱 Fertilizer',
                'Get AI-powered fertilizer recommendations based on your soil and crops.',
              ),
              SizedBox(height: 12),
              _InfoSection(
                '📅 Calendar',
                'Follow seasonal soil management activities for optimal soil health.',
              ),
              SizedBox(height: 12),
              _InfoSection(
                '🌿 Organic',
                'Discover organic and natural solutions for soil improvement.',
              ),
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

class _InfoSection extends StatefulWidget {
  final String title;
  final String description;

  const _InfoSection(this.title, this.description);

  @override
  State<_InfoSection> createState() => _InfoSectionState();
}

class _InfoSectionState extends State<_InfoSection> with TranslationMixin {
@override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(widget.title),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 4),
        Text(
          tr(widget.description),
          style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
        ),
      ],
    );
  }
}

// ————————————————————————————————————————————————
// Tab 1: AI-Powered Soil Analysis
// ————————————————————————————————————————————————

class _AIAnalysisTab extends StatefulWidget {
  final String location;

  const _AIAnalysisTab({required this.location});

  @override
  State<_AIAnalysisTab> createState() => _AIAnalysisTabState();
}

class _AIAnalysisTabState extends State<_AIAnalysisTab> with TranslationMixin {
bool _isAnalyzing = false;
  String? _analysisResult;
  String? _imagePath;

  Future<void> _takeSoilPhoto() async {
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

        await _analyzeSoilImage();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('Error taking photo: $e'))));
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

        await _analyzeSoilImage();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('Error picking image: $e'))));
      }
    }
  }

  Future<void> _analyzeSoilImage() async {
    try {
      developer.log('🔬 Starting soil image analysis...');

      if (_imagePath == null || _imagePath!.isEmpty) {
        throw Exception('No image path available');
      }

      final geminiService = GeminiService();
      developer.log('✅ GeminiService initialized');

      // Get user's selected language
      final prefs = await SharedPreferences.getInstance();
      final userLanguage = prefs.getString('selected_language') ?? 'en';
      final languageNames = {
        'en': 'English',
        'hi': 'Hindi (हिंदी)',
        'kn': 'Kannada (ಕನ್ನಡ)',
        'te': 'Telugu (తెలుగు)',
        'ta': 'Tamil (தமிழ்)',
      };
      final userLanguageName = languageNames[userLanguage] ?? 'English';
      final languageInstruction = userLanguage != 'en'
          ? '\n\nIMPORTANT: Respond ONLY in $userLanguageName language. All text, labels, and descriptions must be in $userLanguageName.\n'
          : '';

      developer.log('🌐 User language: $userLanguageName');

      // Set language for Gemini service
      geminiService.setLanguage(userLanguage);

      // Verify image file exists
      final soilImageFile = File(_imagePath!);
      if (!await soilImageFile.exists()) {
        throw Exception('Image file not found at: $_imagePath');
      }

      developer.log('📸 Image file verified: $_imagePath');

      final prompt =
          '''
You are an expert agricultural soil scientist. Analyze this soil image and provide a comprehensive report.$languageInstruction

Location: ${widget.location}

Provide analysis in this format:

🎯 SOIL HEALTH SCORE: [Give a score out of 100]

🔍 VISUAL ANALYSIS:
- Soil Color: [Describe color and what it indicates]
- Texture: [Sandy/Loamy/Clayey]
- Moisture Level: [Dry/Optimal/Waterlogged]
- Organic Matter: [Visible signs]

📊 ESTIMATED PROPERTIES:
- Soil Type: [Most likely type]
- pH Level: [Estimated range]
- Drainage: [Good/Medium/Poor]
- Fertility: [High/Medium/Low]

⚠️ ISSUES DETECTED:
[List any visible problems: compaction, erosion, poor drainage, etc.]

💡 RECOMMENDATIONS:
1. [Immediate action]
2. [Short-term improvement]
3. [Long-term soil health]

🌱 SUITABLE CROPS:
[List 5-6 crops best suited for this soil]

🧪 NEXT STEPS:
[Recommend specific tests or improvements]

Keep the response practical, easy to understand, and actionable for farmers.
''';

      developer.log('🤖 Sending image to Gemini AI for analysis...');

      // Use analyzeImageWithQuery to send both image and prompt to Gemini
      final response = await geminiService.analyzeImageWithQuery(
        soilImageFile,
        prompt,
      );

      developer.log('✅ Received response from Gemini AI');

      if (response.isEmpty) {
        throw Exception('Gemini returned empty response');
      }

      // Clean markdown formatting for better readability
      final cleanedResponse = _cleanMarkdownFormatting(response);

      setState(() {
        _analysisResult = cleanedResponse;
        _isAnalyzing = false;
      });

      developer.log('✅ Analysis complete and displayed');

      // Save to history
      await _saveToHistory(cleanedResponse);
    } catch (e, stackTrace) {
      developer.log('❌ Error in _analyzeSoilImage: $e');
      developer.log('Stack trace: $stackTrace');

      String userFriendlyError = '❌ Failed to analyze soil image.\n\n';

      if (e.toString().contains('API key')) {
        userFriendlyError +=
            '🔑 API Key Error: Please check your Gemini API configuration.\n';
      } else if (e.toString().contains('Image file not found')) {
        userFriendlyError +=
            '📸 Image Error: Could not access the captured image.\n';
      } else if (e.toString().contains('network') ||
          e.toString().contains('connection')) {
        userFriendlyError +=
            '🌐 Network Error: Please check your internet connection.\n';
      } else if (e.toString().contains('quota') ||
          e.toString().contains('limit')) {
        userFriendlyError += '⚠️ API Limit: Daily usage limit reached.\n';
      } else {
        userFriendlyError += '⚠️ Error: ${e.toString()}\n';
      }

      userFriendlyError +=
          '\nPlease try again or contact support if the issue persists.';

      setState(() {
        _isAnalyzing = false;
        _analysisResult = userFriendlyError;
      });
    }
  }

  Future<void> _saveToHistory(String analysis) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('soil_tests')
            .doc(user.uid)
            .collection('tests')
            .add({
              'type': 'AI Analysis',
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
        .findAncestorStateOfType<_SoilHealthScreenState>();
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
        ).showSnackBar(SnackBar(content: Text(tr('Failed to speak: $e'))));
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
                colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Icon(Icons.camera_alt, size: 64, color: Colors.white),
                const SizedBox(height: 16),
                Text(
                  tr('AI-Powered Soil Analysis'),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  tr('Take a photo of your soil and get instant AI analysis'),
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                  textAlign: TextAlign.center,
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
                  onPressed: _isAnalyzing ? null : _takeSoilPhoto,
                  icon: const Icon(Icons.camera_alt),
                  label: Text(tr('Take Photo')),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isAnalyzing ? null : _pickFromGallery,
                  icon: const Icon(Icons.photo_library),
                  label: Text(tr('From Gallery')),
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
            Container(
              height: 300,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(File(_imagePath!), fit: BoxFit.cover),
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
                      tr('🤖 AI is analyzing your soil...'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr('This may take 10-15 seconds'),
                      style: Theme.of(context).textTheme.bodySmall,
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
                        const Icon(Icons.check_circle, color: Colors.green),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tr('Analysis Complete'),
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Builder(
                          builder: (context) {
                            final parentState = context
                                .findAncestorStateOfType<
                                  _SoilHealthScreenState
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
                                  ? 'Stop reading'
                                  : 'Read analysis aloud',
                            );
                          },
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Text(
                      _analysisResult!,
                      style: const TextStyle(fontSize: 15, height: 1.6),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              // Share functionality
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Report saved to history'),
                                ),
                              );
                            },
                            icon: const Icon(Icons.share),
                            label: const Text('Share Report'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              setState(() {
                                _imagePath = null;
                                _analysisResult = null;
                              });
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text('New Analysis'),
                          ),
                        ),
                      ],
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
              title: 'Take a Clear Photo',
              description:
                  'Capture soil from 6-8 inches depth in good lighting',
            ),
            _HowItWorksStep(
              number: '2',
              title: 'AI Analysis',
              description: 'Our AI examines color, texture, moisture, and more',
            ),
            _HowItWorksStep(
              number: '3',
              title: 'Get Recommendations',
              description: 'Receive actionable advice for soil improvement',
            ),
          ],
        ],
      ),
    );
  }
}

class _HowItWorksStep extends StatefulWidget {
  final String number;
  final String title;
  final String description;

  const _HowItWorksStep({
    required this.number,
    required this.title,
    required this.description,
  });

  @override
  State<_HowItWorksStep> createState() => _HowItWorksStepState();
}

class _HowItWorksStepState extends State<_HowItWorksStep>
    with TranslationMixin {
@override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primary,
            child: Text(
              widget.number,
              style: const TextStyle(color: Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(widget.title),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tr(widget.description),
                  style: TextStyle(color: Colors.grey.shade700),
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
// Tab 2: Smart Dashboard
// ————————————————————————————————————————————————

class _DashboardTab extends StatefulWidget {
  final String soilType;
  final double healthScore;
  final String location;

  const _DashboardTab({
    required this.soilType,
    required this.healthScore,
    required this.location,
  });

  @override
  State<_DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<_DashboardTab> with TranslationMixin {
bool _isLoading = true;
  WeatherBundle? _weather;
  Map<String, dynamic>? _latestTest;
  double _healthScore = 0.0;
  String _soilType = 'Unknown';
  String _lastTested = 'Not tested yet';
  String _fertility = 'Unknown';

  // Real-time values
  double _nitrogen = 0.0;
  double _phosphorus = 0.0;
  double _potassium = 0.0;
  double _pH = 0.0;
  double _organicCarbon = 0.0;
  double _moisture = 0.0;
  double _soilTemp = 0.0;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);

    try {
      // Load weather data for soil temperature and moisture estimation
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

      // Load latest lab test from Firebase
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final snapshot = await FirebaseFirestore.instance
            .collection('soil_tests')
            .doc(user.uid)
            .collection('tests')
            .orderBy('timestamp', descending: true)
            .limit(1)
            .get();

        if (snapshot.docs.isNotEmpty) {
          _latestTest = snapshot.docs.first.data();
          final timestamp = (_latestTest!['timestamp'] as Timestamp?)?.toDate();

          setState(() {
            _healthScore = (_latestTest!['healthScore'] ?? 0.0).toDouble();
            _nitrogen = (_latestTest!['nitrogen'] ?? 0.0).toDouble();
            _phosphorus = (_latestTest!['phosphorus'] ?? 0.0).toDouble();
            _potassium = (_latestTest!['potassium'] ?? 0.0).toDouble();
            _pH = (_latestTest!['pH'] ?? 0.0).toDouble();
            _organicCarbon = (_latestTest!['organicCarbon'] ?? 0.0).toDouble();

            if (timestamp != null) {
              final daysAgo = DateTime.now().difference(timestamp).inDays;
              _lastTested = daysAgo == 0
                  ? 'Today'
                  : daysAgo == 1
                  ? '1 day ago'
                  : '$daysAgo days ago';
            }

            // Determine soil type based on pH
            if (_pH < 5.5) {
              _soilType = 'Acidic';
            } else if (_pH <= 7.5) {
              _soilType = 'Neutral';
            } else {
              _soilType = 'Alkaline';
            }

            // Determine fertility based on NPK
            final avgNPK =
                (_nitrogen / 400 + _phosphorus / 50 + _potassium / 300) / 3;
            if (avgNPK > 0.7) {
              _fertility = 'High';
            } else if (avgNPK > 0.4) {
              _fertility = 'Medium';
            } else {
              _fertility = 'Low';
            }
          });
        } else {
          // No test data, use defaults
          setState(() {
            _healthScore = widget.healthScore;
            _soilType = widget.soilType;
          });
        }
      }

      // Calculate soil moisture from weather
      if (weather.hourly.isNotEmpty) {
        final current = weather.hourly.first;
        final humidity = current.humidityPct;
        final rain = current.precipitationMm;

        // Estimate soil moisture based on humidity and recent rain
        if (rain > 10) {
          _moisture = 85.0; // Saturated
        } else if (rain > 5) {
          _moisture = 70.0; // Wet
        } else if (humidity > 80) {
          _moisture = 55.0; // Moist
        } else if (humidity > 60) {
          _moisture = 35.0; // Moderate
        } else {
          _moisture = 15.0; // Dry
        }

        _soilTemp = current.temperatureC - 2; // Soil temp usually 2°C lower
      }

      if (!mounted) return;
      setState(() {
        _weather = weather;
        _isLoading = false;
      });
    } catch (e) {
      developer.log('Error loading dashboard data: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _healthScore = widget.healthScore;
        _soilType = widget.soilType;
      });
    }
  }

  List<String> _getRecommendations() {
    final recommendations = <String>[];

    if (_latestTest != null) {
      // NPK-based recommendations
      if (_nitrogen < 200) {
        recommendations.add(
          'Apply nitrogen fertilizer (Urea @ 100-150 kg/ha) to boost nitrogen levels',
        );
      }
      if (_phosphorus < 20) {
        recommendations.add(
          'Add phosphorus (DAP @ 75-100 kg/ha) for better root development',
        );
      }
      if (_potassium < 150) {
        recommendations.add(
          'Apply potassium (MOP @ 50-75 kg/ha) to improve disease resistance',
        );
      }

      // pH-based recommendations
      if (_pH < 6.0) {
        recommendations.add(
          'Apply lime @ 200-300 kg/ha to reduce soil acidity (pH is ${_pH.toStringAsFixed(1)})',
        );
      } else if (_pH > 7.5) {
        recommendations.add(
          'Add organic matter or sulfur to reduce alkalinity (pH is ${_pH.toStringAsFixed(1)})',
        );
      }

      // Organic carbon recommendations
      if (_organicCarbon < 0.75) {
        recommendations.add(
          'Add organic compost (5-8 tonnes/ha) to improve soil structure',
        );
      }
    } else {
      // Default recommendations when no test data
      recommendations.addAll([
        'Conduct soil test for accurate nutrient analysis',
        'Add organic compost to improve soil structure',
        'Test pH levels regularly to maintain optimal range',
      ]);
    }

    // Weather-based recommendations
    if (_weather != null && _weather!.hourly.isNotEmpty) {
      final current = _weather!.hourly.first;
      if (current.precipitationMm > 5) {
        recommendations.add(
          'Heavy rain detected - ensure proper drainage to prevent waterlogging',
        );
      }
      if (current.temperatureC > 35) {
        recommendations.add(
          'High temperature - maintain adequate soil moisture through irrigation',
        );
      }
    }

    return recommendations.take(3).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(tr('Loading real-time soil data...')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadDashboardData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Health Score Card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: _healthScore >= 70
                    ? [Colors.green.shade400, Colors.green.shade600]
                    : _healthScore >= 40
                    ? [Colors.orange.shade400, Colors.orange.shade600]
                    : [Colors.red.shade400, Colors.red.shade600],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  tr('Soil Health Score'),
                  style: const TextStyle(
                    fontSize: 20,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 150,
                      height: 150,
                      child: CircularProgressIndicator(
                        value: _healthScore / 100,
                        strokeWidth: 12,
                        backgroundColor: Colors.white.withValues(alpha: 0.3),
                        valueColor: const AlwaysStoppedAnimation(Colors.white),
                      ),
                    ),
                    Column(
                      children: [
                        Text(
                          _healthScore.toStringAsFixed(0),
                          style: const TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const Text(
                          '/100',
                          style: TextStyle(fontSize: 20, color: Colors.white),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  _healthScore >= 70
                      ? tr('✓ Excellent Soil Health')
                      : _healthScore >= 40
                      ? tr('⚠ Needs Improvement')
                      : tr('❌ Critical Attention Required'),
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _latestTest != null
                      ? tr('Based on lab test results')
                      : tr('Conduct lab test for accurate data'),
                  style: const TextStyle(fontSize: 14, color: Colors.white70),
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
                  icon: Icons.water_drop,
                  label: 'Moisture',
                  value: '${_moisture.toInt()}%',
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.science,
                  label: 'pH Level',
                  value: _pH > 0 ? _pH.toStringAsFixed(1) : 'N/A',
                  color: Colors.purple,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.eco,
                  label: 'Organic',
                  value: _organicCarbon > 0
                      ? '${_organicCarbon.toStringAsFixed(1)}%'
                      : 'N/A',
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.thermostat,
                  label: 'Temp',
                  value: _soilTemp > 0 ? '${_soilTemp.toInt()}°C' : 'N/A',
                  color: Colors.orange,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // NPK Levels
          if (_latestTest != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NPK Nutrient Levels',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _NutrientBar(
                      label: 'Nitrogen (N)',
                      value: (_nitrogen / 400 * 100).clamp(0, 100),
                      actualValue: '${_nitrogen.toInt()} kg/ha',
                      color: Colors.blue,
                    ),
                    const SizedBox(height: 12),
                    _NutrientBar(
                      label: 'Phosphorus (P)',
                      value: (_phosphorus / 50 * 100).clamp(0, 100),
                      actualValue: '${_phosphorus.toInt()} kg/ha',
                      color: Colors.orange,
                    ),
                    const SizedBox(height: 12),
                    _NutrientBar(
                      label: 'Potassium (K)',
                      value: (_potassium / 300 * 100).clamp(0, 100),
                      actualValue: '${_potassium.toInt()} kg/ha',
                      color: Colors.green,
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 20),

          // Soil Profile
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Soil Profile',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _ProfileRow(
                    icon: Icons.terrain,
                    label: 'Soil Type',
                    value: _soilType,
                  ),
                  _ProfileRow(
                    icon: Icons.location_on,
                    label: 'Location',
                    value: widget.location,
                  ),
                  _ProfileRow(
                    icon: Icons.calendar_today,
                    label: 'Last Tested',
                    value: _lastTested,
                  ),
                  _ProfileRow(
                    icon: Icons.trending_up,
                    label: 'Fertility',
                    value: _fertility,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Recommendations
          Card(
            color: Colors.blue.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.lightbulb, color: Colors.blue.shade700),
                      const SizedBox(width: 8),
                      Text(
                        'Smart Recommendations',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ..._getRecommendations().map(
                    (rec) => _RecommendationItem(text: rec),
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

class _StatCard extends StatefulWidget {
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

  @override
  State<_StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<_StatCard> with TranslationMixin {
@override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(widget.icon, color: widget.color, size: 32),
            const SizedBox(height: 8),
            Text(
              widget.value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              tr(widget.label),
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}

class _NutrientBar extends StatefulWidget {
  final String label;
  final double value;
  final String? actualValue;
  final Color color;

  const _NutrientBar({
    required this.label,
    required this.value,
    this.actualValue,
    required this.color,
  });

  @override
  State<_NutrientBar> createState() => _NutrientBarState();
}

class _NutrientBarState extends State<_NutrientBar> with TranslationMixin {
@override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              tr(widget.label),
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${widget.value.toInt()}%',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: widget.color,
                  ),
                ),
                if (widget.actualValue != null)
                  Text(
                    widget.actualValue!,
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: widget.value / 100,
            minHeight: 10,
            backgroundColor: Colors.grey.shade200,
            valueColor: AlwaysStoppedAnimation(widget.color),
          ),
        ),
      ],
    );
  }
}

class _ProfileRow extends StatefulWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  State<_ProfileRow> createState() => _ProfileRowState();
}

class _ProfileRowState extends State<_ProfileRow> with TranslationMixin {
@override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(widget.icon, size: 20, color: Colors.grey.shade600),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              tr(widget.label),
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
          Text(
            widget.value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _RecommendationItem extends StatefulWidget {
  final String text;

  const _RecommendationItem({required this.text});

  @override
  State<_RecommendationItem> createState() => _RecommendationItemState();
}

class _RecommendationItemState extends State<_RecommendationItem>
    with TranslationMixin {
@override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle, size: 20, color: Colors.green),
          const SizedBox(width: 8),
          Expanded(child: Text(tr(widget.text))),
        ],
      ),
    );
  }
}

// ————————————————————————————————————————————————
// Tab 3: Lab Test Entry
// ————————————————————————————————————————————————

class _LabTestTab extends StatefulWidget {
  const _LabTestTab();

  @override
  State<_LabTestTab> createState() => _LabTestTabState();
}

class _LabTestTabState extends State<_LabTestTab> with TranslationMixin {
final _formKey = GlobalKey<FormState>();
  final _phController = TextEditingController();
  final _nitrogenController = TextEditingController();
  final _phosphorusController = TextEditingController();
  final _potassiumController = TextEditingController();
  final _organicCarbonController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _phController.dispose();
    _nitrogenController.dispose();
    _phosphorusController.dispose();
    _potassiumController.dispose();
    _organicCarbonController.dispose();
    super.dispose();
  }

  Future<void> _saveLabTest() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Calculate health score
        final pH = double.parse(_phController.text);
        final n = double.parse(_nitrogenController.text);
        final p = double.parse(_phosphorusController.text);
        final k = double.parse(_potassiumController.text);
        final oc = double.parse(_organicCarbonController.text);

        double score = 0;
        // pH score (optimal 6-7)
        if (pH >= 6.0 && pH <= 7.0) {
          score += 20;
        } else if (pH >= 5.5 && pH <= 7.5) {
          score += 15;
        } else {
          score += 10;
        }

        // Nutrient scores
        score += (n / 400 * 25).clamp(0, 25);
        score += (p / 50 * 20).clamp(0, 20);
        score += (k / 300 * 20).clamp(0, 20);
        score += (oc / 1.0 * 15).clamp(0, 15);

        // Save to Firebase
        await FirebaseFirestore.instance
            .collection('soil_tests')
            .doc(user.uid)
            .collection('tests')
            .add({
              'type': 'Lab Test',
              'pH': pH,
              'nitrogen': n,
              'phosphorus': p,
              'potassium': k,
              'organicCarbon': oc,
              'healthScore': score,
              'timestamp': FieldValue.serverTimestamp(),
            });

        // Save locally
        final prefs = await SharedPreferences.getInstance();
        await prefs.setDouble('soil_health_score', score);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                tr('✓ Lab test saved! Health Score: ${score.toInt()}/100'),
              ),
              backgroundColor: Colors.green,
            ),
          );

          // Clear form
          _formKey.currentState!.reset();
          _phController.clear();
          _nitrogenController.clear();
          _phosphorusController.clear();
          _potassiumController.clear();
          _organicCarbonController.clear();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('Error saving test: $e'))));
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Icon(Icons.biotech, size: 48, color: Colors.blue.shade700),
                    const SizedBox(height: 12),
                    Text(
                      tr('Enter Lab Test Results'),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr(
                        'Input professional lab test values for accurate soil analysis',
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            TextFormField(
              controller: _phController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: tr('pH Level'),
                hintText: tr('e.g., 6.5'),
                prefixIcon: const Icon(Icons.science),
                helperText: tr('Optimal: 6.0 - 7.0'),
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return tr('Please enter pH level');
                }
                final val = double.tryParse(value);
                if (val == null || val < 0 || val > 14) {
                  return tr('Enter valid pH (0-14)');
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _nitrogenController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: tr('Nitrogen (N) kg/ha'),
                hintText: tr('e.g., 250'),
                prefixIcon: const Icon(Icons.water_drop),
                helperText: tr('Optimal: 200-400 kg/ha'),
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return tr('Please enter nitrogen level');
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _phosphorusController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: tr('Phosphorus (P) kg/ha'),
                hintText: tr('e.g., 25'),
                prefixIcon: const Icon(Icons.opacity),
                helperText: tr('Optimal: 20-40 kg/ha'),
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return tr('Please enter phosphorus level');
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _potassiumController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: tr('Potassium (K) kg/ha'),
                hintText: tr('e.g., 200'),
                prefixIcon: const Icon(Icons.local_fire_department),
                helperText: tr('Optimal: 150-300 kg/ha'),
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return tr('Please enter potassium level');
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _organicCarbonController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: tr('Organic Carbon %'),
                hintText: tr('e.g., 0.75'),
                prefixIcon: const Icon(Icons.eco),
                helperText: tr('Optimal: > 0.75%'),
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return tr('Please enter organic carbon %');
                }
                return null;
              },
            ),

            const SizedBox(height: 24),

            ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveLabTest,
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(
                _isSaving ? tr('Saving...') : tr('Save Lab Test Results'),
              ),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
              ),
            ),

            const SizedBox(height: 16),

            OutlinedButton.icon(
              onPressed: () {
                _formKey.currentState!.reset();
              },
              icon: const Icon(Icons.refresh),
              label: Text(tr('Clear Form')),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.all(16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ————————————————————————————————————————————————
// Tab 4: Fertilizer Recommendations
// ————————————————————————————————————————————————

class _FertilizerRecommendationTab extends StatefulWidget {
  const _FertilizerRecommendationTab();

  @override
  State<_FertilizerRecommendationTab> createState() =>
      _FertilizerRecommendationTabState();
}

class _FertilizerRecommendationTabState
    extends State<_FertilizerRecommendationTab>
    with TranslationMixin {
@override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // AI-Powered Recommendation Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF10B981), Color(0xFF059669)],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              const Icon(Icons.psychology, size: 48, color: Colors.white),
              const SizedBox(height: 12),
              Text(
                tr('AI-Powered Fertilizer Recommendations'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                tr(
                  'Get personalized fertilizer advice based on your soil analysis',
                ),
                style: const TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        Text(
          tr('Organic Fertilizers'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        Card(
          child: ListTile(
            leading: const Icon(Icons.eco, color: Colors.green),
            title: Text(tr('Vermicompost')),
            subtitle: Text(tr('5-8 tonnes/hectare • Improves soil structure')),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          ),
        ),

        Card(
          child: ListTile(
            leading: const Icon(Icons.local_florist, color: Colors.teal),
            title: Text(tr('Neem Cake')),
            subtitle: Text(tr('200-250 kg/hectare • Natural pest deterrent')),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          ),
        ),

        Card(
          child: ListTile(
            leading: const Icon(Icons.agriculture, color: Colors.brown),
            title: Text(tr('Farm Yard Manure')),
            subtitle: Text(tr('10-12 tonnes/hectare • Cost-effective')),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          ),
        ),

        const SizedBox(height: 20),

        Text(
          tr('Chemical Fertilizers'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        Card(
          child: ListTile(
            leading: const Icon(Icons.science, color: Colors.blue),
            title: Text(tr('Urea')),
            subtitle: Text(tr('100-150 kg/hectare • Nitrogen source')),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          ),
        ),

        Card(
          child: ListTile(
            leading: const Icon(Icons.science, color: Colors.orange),
            title: Text(tr('DAP')),
            subtitle: Text(tr('75-100 kg/hectare • Phosphorus and Nitrogen')),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          ),
        ),
      ],
    );
  }
}

// ————————————————————————————————————————————————
// Tab 5: Soil Calendar
// ————————————————————————————————————————————————

class _SoilCalendarTab extends StatefulWidget {
  const _SoilCalendarTab();

  @override
  State<_SoilCalendarTab> createState() => _SoilCalendarTabState();
}

class _SoilCalendarTabState extends State<_SoilCalendarTab>
    with TranslationMixin {
@override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        _MonthCard(
          month: 'January - February',
          season: 'Rabi Season',
          color: Color(0xFFE3F2FD),
          activities: [
            'Monitor soil moisture for rabi crops',
            'Apply top dressing of nitrogen',
            'Check for nutrient deficiencies',
          ],
        ),
        SizedBox(height: 12),
        _MonthCard(
          month: 'March - May',
          season: 'Summer Season',
          color: Color(0xFFFFF3E0),
          activities: [
            'Add organic matter to improve water retention',
            'Apply lime if pH is below 6.0',
            'Prepare fields for kharif season',
            'Deep plowing for soil aeration',
          ],
        ),
        SizedBox(height: 12),
        _MonthCard(
          month: 'June - September',
          season: 'Kharif/Monsoon',
          color: Color(0xFFE8F5E9),
          activities: [
            'Apply basal fertilizers before sowing',
            'Split application of nitrogen',
            'Monitor drainage to prevent waterlogging',
            'Apply micronutrients as needed',
          ],
        ),
        SizedBox(height: 12),
        _MonthCard(
          month: 'October - December',
          season: 'Post-Monsoon',
          color: Color(0xFFFCE4EC),
          activities: [
            'Conduct soil testing after harvest',
            'Apply compost and organic manure',
            'Plan crop rotation',
            'Soil reclamation if needed',
          ],
        ),
      ],
    );
  }
}

class _MonthCard extends StatefulWidget {
  final String month;
  final String season;
  final Color color;
  final List<String> activities;

  const _MonthCard({
    required this.month,
    required this.season,
    required this.color,
    required this.activities,
  });

  @override
  State<_MonthCard> createState() => _MonthCardState();
}

class _MonthCardState extends State<_MonthCard> with TranslationMixin {
@override
  Widget build(BuildContext context) {
    return Card(
      color: widget.color,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(widget.month),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              tr(widget.season),
              style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
            ),
            const Divider(height: 20),
            ...widget.activities.map(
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
                    Expanded(child: Text(tr(activity))),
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
// Tab 6: Organic Solutions
// ————————————————————————————————————————————————

class _OrganicSolutionsTab extends StatefulWidget {
  const _OrganicSolutionsTab();

  @override
  State<_OrganicSolutionsTab> createState() => _OrganicSolutionsTabState();
}

class _OrganicSolutionsTabState extends State<_OrganicSolutionsTab>
    with TranslationMixin {
@override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        _OrganicCard(
          title: 'Vermicompost',
          icon: Icons.recycling,
          color: Colors.brown,
          dosage: '5-8 tonnes/hectare',
          benefits: [
            'Rich in beneficial microorganisms',
            'Improves soil structure and water retention',
            'Slow-release nutrients',
            'Environmentally friendly',
          ],
          howTo: 'Mix with soil 15-20 days before sowing',
        ),
        SizedBox(height: 12),
        _OrganicCard(
          title: 'Farm Yard Manure (FYM)',
          icon: Icons.agriculture,
          color: Colors.green,
          dosage: '10-12 tonnes/hectare',
          benefits: [
            'Increases organic matter content',
            'Improves soil fertility naturally',
            'Enhances beneficial microbial activity',
            'Cost-effective solution',
          ],
          howTo: 'Apply well-decomposed FYM before plowing',
        ),
        SizedBox(height: 12),
        _OrganicCard(
          title: 'Neem Cake',
          icon: Icons.local_florist,
          color: Colors.teal,
          dosage: '200-250 kg/hectare',
          benefits: [
            'Natural pest deterrent',
            'Slow-release nitrogen source',
            'Improves soil health',
            'Prevents root diseases',
          ],
          howTo: 'Mix with soil or apply in furrows with seeds',
        ),
        SizedBox(height: 12),
        _OrganicCard(
          title: 'Green Manuring',
          icon: Icons.grass,
          color: Colors.lightGreen,
          dosage: 'Grow and incorporate',
          benefits: [
            'Fixes atmospheric nitrogen',
            'Adds organic matter quickly',
            'Suppresses weeds naturally',
            'Improves soil structure',
          ],
          howTo: 'Grow legumes (dhaincha, sunhemp) for 45-60 days, then plow',
        ),
        SizedBox(height: 12),
        _OrganicCard(
          title: 'Compost Tea',
          icon: Icons.water,
          color: Colors.amber,
          dosage: 'Spray diluted solution',
          benefits: [
            'Quick nutrient absorption',
            'Boosts beneficial microbes',
            'Can be applied through drip',
            'Strengthens plant immunity',
          ],
          howTo: 'Soak compost in water (1:10), strain, and spray on plants',
        ),
      ],
    );
  }
}

class _OrganicCard extends StatefulWidget {
  final String title;
  final IconData icon;
  final Color color;
  final String dosage;
  final List<String> benefits;
  final String howTo;

  const _OrganicCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.dosage,
    required this.benefits,
    required this.howTo,
  });

  @override
  State<_OrganicCard> createState() => _OrganicCardState();
}

class _OrganicCardState extends State<_OrganicCard> with TranslationMixin {
@override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: widget.color.withValues(alpha: 0.2),
                  child: Icon(widget.icon, color: widget.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(widget.title),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        tr(widget.dosage),
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              tr('Benefits:'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            ...widget.benefits.map(
              (benefit) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      size: 16,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(tr(benefit))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              tr('How to Use:'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              tr(widget.howTo),
              style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
            ),
          ],
        ),
      ),
    );
  }
}
