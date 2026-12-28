import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/services/translation/translation_mixin.dart';
import '../../../services/ai_disease_detector.dart';
import '/config/api_keys.dart';
import '/services/cost/cost_controls.dart';

class PlantDoctorScreenEnhanced extends StatefulWidget {
  const PlantDoctorScreenEnhanced({super.key});

  @override
  State<PlantDoctorScreenEnhanced> createState() =>
      _PlantDoctorScreenEnhancedState();
}

class _PlantDoctorScreenEnhancedState extends State<PlantDoctorScreenEnhanced>
    with SingleTickerProviderStateMixin, TranslationMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final String _diagnosesCollection = 'plant_doctor_diagnoses';
  final String _statisticsCollection = 'plant_doctor_statistics';
  final String _communityCasesCollection = 'plant_doctor_community_cases';

  XFile? _image;
  bool _analyzing = false;
  Map<String, dynamic>? _result;
  final List<Map<String, dynamic>> _history = [];
  late TabController _tabController;
  bool _loading = true;
  Map<String, int> _diseaseStats = {};

  // AI Personalized Guide
  String? _personalizedGuide;
  bool _loadingGuide = false;
  GenerativeModel? _geminiModel;

  // Language support
  String _userLanguage = 'en';
  String _userLanguageName = 'English';
  static const Map<String, String> _languageNames = {
    'en': 'English',
    'hi': 'Hindi (हिंदी)',
    'kn': 'Kannada (ಕನ್ನಡ)',
    'te': 'Telugu (తెలుగు)',
    'ta': 'Tamil (தமிழ்)',
  };

  // Model priority list for fallback
  static const List<String> _modelPriority = [
    'gemini-3-pro-preview', // NEW: Gemini 3 (Nov 18, 2025)
    'gemini-3-flash-preview', // NEW: Gemini 3 Flash
    'gemini-2.0-flash-exp',
    'gemini-2.0-flash',
    'gemini-1.5-pro-latest',
    'gemini-1.5-pro',
    'gemini-1.5-flash-latest',
    'gemini-1.5-flash',
    'gemini-pro',
  ];
  int _currentModelIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadUserLanguage();
    _loadLocalHistory(); // Load from local storage first
    _setupRealtimeStreams();
    _initializeGemini();
  }

  Future<void> _loadUserLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final languageCode = prefs.getString('selected_language') ?? 'en';
      setState(() {
        _userLanguage = languageCode;
        _userLanguageName = _languageNames[languageCode] ?? 'English';
      });
      debugPrint('🌐 PLANT DOCTOR: Language loaded: $_userLanguageName');
    } catch (e) {
      debugPrint('⚠️ PLANT DOCTOR: Failed to load language: $e');
    }
  }

  void _initializeGemini() {
    final apiKey = ApiKeys.gemini;
    try {
      _geminiModel = GenerativeModel(
        model: _modelPriority[_currentModelIndex],
        apiKey: apiKey,
      );
      debugPrint(
        '✅ Gemini initialized with model: ${_modelPriority[_currentModelIndex]}',
      );
    } catch (e) {
      debugPrint('Error initializing Gemini: $e');
      _tryNextModel();
    }
  }

  void _tryNextModel() {
    _currentModelIndex++;
    if (_currentModelIndex < _modelPriority.length) {
      debugPrint(
        'Trying fallback model: ${_modelPriority[_currentModelIndex]}',
      );
      _initializeGemini();
    } else {
      debugPrint('All models failed to initialize');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Load history from local storage
  Future<void> _loadLocalHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString('plant_doctor_history');
      if (historyJson != null) {
        final List<dynamic> decoded = json.decode(historyJson);
        setState(() {
          _history.clear();
          _history.addAll(
            decoded.map((e) => Map<String, dynamic>.from(e)).toList(),
          );
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
      debugPrint('Error loading local history: $e');
      setState(() => _loading = false);
    }
  }

  // Save history to local storage
  Future<void> _saveLocalHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = json.encode(_history);
      await prefs.setString('plant_doctor_history', historyJson);
    } catch (e) {
      debugPrint('Error saving local history: $e');
    }
  }

  void _setupRealtimeStreams() {
    // Listen to diagnosis history from Firestore
    _firestore
        .collection(_diagnosesCollection)
        .where('userId', isEqualTo: 'current_user')
        .orderBy('timestamp', descending: true)
        .limit(50) // Limit to recent 50 diagnoses
        .snapshots()
        .listen(
          (snapshot) {
            setState(() {
              _history.clear();
              for (final doc in snapshot.docs) {
                final data = doc.data();
                data['id'] = doc.id;
                // Convert Timestamp to ISO string for local storage
                if (data['timestamp'] != null &&
                    data['timestamp'] is Timestamp) {
                  data['timestamp'] = (data['timestamp'] as Timestamp)
                      .toDate()
                      .toIso8601String();
                }
                _history.add(data);
              }
              _loading = false;
            });
            // Save to local storage whenever Firestore updates
            _saveLocalHistory();
          },
          onError: (error) {
            debugPrint('Error listening to Firestore: $error');
            // Keep using local history if Firestore fails
            setState(() => _loading = false);
          },
        );

    // Listen to disease statistics
    _firestore
        .collection(_statisticsCollection)
        .doc('disease_counts')
        .snapshots()
        .listen((snapshot) {
          if (snapshot.exists) {
            setState(() {
              _diseaseStats = Map<String, int>.from(snapshot.data() ?? {});
            });
          }
        });
  }

  Future<void> _pickImage(ImageSource src) async {
    final p = ImagePicker();
    final img = await p.pickImage(source: src, maxWidth: 1200);
    if (img == null) return;

    setState(() {
      _image = img;
      _analyzing = true;
      _result = null;
    });

    try {
      final res = await AiDiseaseDetector.analyzeImage(File(img.path));

      // Check if the image is not a plant
      if (res.label.toLowerCase().contains('not a plant') ||
          res.label == '❌ Not a Plant Image') {
        setState(() {
          _analyzing = false;
          _result = {
            'label': 'Not a Plant Image',
            'confidence': 0.0,
            'advice': res.advice,
            'organicTreatment': '',
            'chemicalTreatment': '',
            'preventionTips': '',
            'severity': 'invalid',
            'photoUrl': img.path,
            'isNotPlant': true,
          };
        });

        // Show warning to user
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '⚠️ This doesn\'t appear to be a plant image. Please upload a photo of a plant.',
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 5),
            ),
          );
        }
        return;
      }

      // Generate AI-powered treatments using Gemini
      String? organicTreatment;
      String? chemicalTreatment;
      String? preventionTips;
      String? severity;

      try {
        final treatments = await _generateAITreatments(res.label, res.advice);
        organicTreatment = treatments['organic'];
        chemicalTreatment = treatments['chemical'];
        preventionTips = treatments['prevention'];
        severity = treatments['severity'];
      } catch (e) {
        debugPrint('Error generating AI treatments: $e');
        // Fallback to basic analysis
        severity = _getSeverity(res.label);
        organicTreatment =
            'Consult with a plant expert for organic treatment options.';
        chemicalTreatment =
            'Consult with a plant expert for chemical treatment options.';
        preventionTips = 'Practice good plant hygiene and monitor regularly.';
      }

      String? photoUrl;

      // Try to upload image to Firebase Storage (optional - will work offline without it)
      try {
        if (CostControls.cloudStorageEnabled) {
          final timestamp = DateTime.now().millisecondsSinceEpoch;
          final storageRef = _storage.ref().child(
            'plant_doctor_photos/$timestamp.jpg',
          );
          await storageRef.putFile(File(img.path));
          photoUrl = await storageRef.getDownloadURL();
        } else {
          photoUrl = img.path;
        }
      } catch (storageError) {
        debugPrint(
          'Firebase Storage error (continuing without upload): $storageError',
        );
        // Continue without photo URL - use local path instead
        photoUrl = img.path;
      }

      setState(() {
        _analyzing = false;
        _result = {
          'label': res.label,
          'confidence': res.confidence,
          'advice': res.advice,
          'organicTreatment': organicTreatment,
          'chemicalTreatment': chemicalTreatment,
          'preventionTips': preventionTips,
          'severity': severity,
          'photoUrl': photoUrl,
        };
      });

      // Add to local history immediately for instant display
      final diagnosisData = {
        'timestamp': DateTime.now().toIso8601String(),
        'photoUrl': photoUrl,
        'label': res.label,
        'confidence': res.confidence,
        'advice': res.advice,
        'organicTreatment': organicTreatment,
        'chemicalTreatment': chemicalTreatment,
        'preventionTips': preventionTips,
        'severity': severity,
        'userId': 'current_user',
      };

      setState(() {
        _history.insert(0, diagnosisData); // Add to beginning of list
      });
      _saveLocalHistory(); // Save to local storage immediately

      // Try to save to Firestore (optional - will work offline without it)
      try {
        await _firestore.collection(_diagnosesCollection).add({
          'timestamp': FieldValue.serverTimestamp(),
          'photoUrl': photoUrl,
          'label': res.label,
          'confidence': res.confidence,
          'advice': res.advice,
          'organicTreatment': organicTreatment,
          'chemicalTreatment': chemicalTreatment,
          'preventionTips': preventionTips,
          'severity': severity,
          'userId': 'current_user',
        });

        // Update disease statistics
        await _firestore
            .collection(_statisticsCollection)
            .doc('disease_counts')
            .set({res.label: FieldValue.increment(1)}, SetOptions(merge: true));
      } catch (firestoreError) {
        debugPrint(
          'Firebase Firestore error (diagnosis saved locally): $firestoreError',
        );
        // Continue without saving to cloud - results are saved locally
      }
    } catch (e) {
      setState(() {
        _analyzing = false;
        _result = {
          'label': 'Error',
          'confidence': 0.0,
          'advice': 'Failed to analyze image: $e',
        };
      });
    }
  }

  // Generate AI-powered treatments with model fallback
  Future<Map<String, String>> _generateAITreatments(
    String disease,
    String advice,
  ) async {
    if (_geminiModel == null) {
      throw Exception('Gemini model not initialized');
    }

    // Add language instruction if not English
    String languageInstruction = '';
    if (_userLanguage != 'en') {
      languageInstruction =
          '\n\nIMPORTANT: Please respond in $_userLanguageName language only. Use agricultural terms familiar to $_userLanguageName speaking farmers.\n';
    }

    final prompt =
        '''
Plant Disease Detected: $disease

Initial Analysis: $advice
$languageInstruction
Please provide detailed treatment recommendations in the following format:

ORGANIC_TREATMENT:
[If healthy: congratulate and give maintenance tips with emojis 🌱]
[If diseased: List 4-5 organic treatment methods with emojis 🌿]

CHEMICAL_TREATMENT:
[If healthy: say "Not needed - plant is healthy!" with emojis ✨]
[If diseased: List 4-5 chemical treatment options with emojis ⚗️]

PREVENTION_TIPS:
[List 5-6 prevention/maintenance strategies with emojis ✅]

SEVERITY:
[Rate as: healthy, low, medium, or high]
- Use "healthy" if plant shows no disease symptoms
- Use "low" for minor issues
- Use "medium" for moderate diseases
- Use "high" for severe/critical diseases

Keep each point concise and actionable. Use bullet points (one per line).
''';

    try {
      final content = [Content.text(prompt)];
      final response = await _geminiModel!.generateContent(content);

      if (response.text == null || response.text!.isEmpty) {
        throw Exception('Empty response from AI');
      }

      return _parseAITreatmentResponse(response.text!);
    } catch (e) {
      debugPrint('Error with model ${_modelPriority[_currentModelIndex]}: $e');

      // Try next model in priority list
      if (_currentModelIndex < _modelPriority.length - 1) {
        _currentModelIndex++;
        _initializeGemini();
        return _generateAITreatments(disease, advice); // Retry with new model
      }

      rethrow; // All models failed
    }
  }

  Map<String, String> _parseAITreatmentResponse(String response) {
    final result = <String, String>{};

    try {
      // Extract organic treatment
      final organicMatch = RegExp(
        r'ORGANIC_TREATMENT:(.*?)(?=CHEMICAL_TREATMENT:|$)',
        dotAll: true,
      ).firstMatch(response);
      result['organic'] =
          organicMatch?.group(1)?.trim() ??
          '🌿 Consult with a plant expert for organic options.';

      // Extract chemical treatment
      final chemicalMatch = RegExp(
        r'CHEMICAL_TREATMENT:(.*?)(?=PREVENTION_TIPS:|$)',
        dotAll: true,
      ).firstMatch(response);
      result['chemical'] =
          chemicalMatch?.group(1)?.trim() ??
          '⚗️ Consult with a plant expert for chemical options.';

      // Extract prevention tips
      final preventionMatch = RegExp(
        r'PREVENTION_TIPS:(.*?)(?=SEVERITY:|$)',
        dotAll: true,
      ).firstMatch(response);
      result['prevention'] =
          preventionMatch?.group(1)?.trim() ??
          '✅ Practice good plant hygiene and regular monitoring.';

      // Extract severity
      final severityMatch = RegExp(
        r'SEVERITY:\s*(healthy|low|medium|high)',
        caseSensitive: false,
      ).firstMatch(response);
      result['severity'] = severityMatch?.group(1)?.toLowerCase() ?? 'medium';
    } catch (e) {
      debugPrint('Error parsing AI response: $e');
      result['organic'] =
          '🌿 Treatment recommendations temporarily unavailable.';
      result['chemical'] =
          '⚗️ Treatment recommendations temporarily unavailable.';
      result['prevention'] = '✅ Practice good plant hygiene.';
      result['severity'] = 'medium';
    }

    return result;
  }

  String _getSeverity(String label) {
    final lower = label.toLowerCase();

    // Check if plant is healthy
    if (lower.contains('healthy') ||
        lower.contains('no disease') ||
        lower.contains('normal') ||
        lower.contains('good condition')) {
      return 'healthy';
    }

    // Check for severe diseases
    if (lower.contains('blight') ||
        lower.contains('rot') ||
        lower.contains('wilt') ||
        lower.contains('severe') ||
        lower.contains('dying')) {
      return 'high';
    } else if (lower.contains('spot') ||
        lower.contains('mildew') ||
        lower.contains('rust') ||
        lower.contains('leaf curl') ||
        lower.contains('fungus')) {
      return 'medium';
    } else if (lower.contains('pest') ||
        lower.contains('minor') ||
        lower.contains('deficiency')) {
      return 'low';
    } else {
      return 'medium';
    }
  }

  // Humanize AI response: remove markdown and ensure emojis
  String _humanizeAIResponse(String response) {
    String humanized = response;

    // Remove markdown bold (**text**)
    humanized = humanized.replaceAll('**', '');

    // Remove markdown headers (# ## ###)
    humanized = humanized.replaceAll(
      RegExp(r'^#{1,6}\s+', multiLine: true),
      '',
    );

    // Remove code blocks (```code```)
    humanized = humanized.replaceAll(RegExp(r'```[\s\S]*?```'), '');

    // Remove inline code (`code`)
    humanized = humanized.replaceAll('`', '');

    // Remove markdown links [text](url)
    humanized = humanized.replaceAll(RegExp(r'\[([^\]]+)\]\([^\)]+\)'), r'\1');

    // Remove excessive newlines (more than 2)
    humanized = humanized.replaceAll(RegExp(r'\n{3,}'), '\n\n');

    // Remove asterisks used for bullet points, keep the content
    humanized = humanized.replaceAll(
      RegExp(r'^\s*\*\s+', multiLine: true),
      '• ',
    );

    return humanized.trim();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      body: CustomScrollView(
        slivers: [_buildAppBar(), _buildTabBar(), _buildTabContent()],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 120,
      floating: false,
      pinned: true,
      backgroundColor: const Color(0xFF2E7D32),
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          tr('🩺 Plant Doctor'),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -20,
                bottom: -20,
                child: Icon(
                  Icons.local_hospital,
                  size: 120,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _SliverAppBarDelegate(
        TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF2E7D32),
          unselectedLabelColor: Colors.grey,
          indicatorColor: const Color(0xFF2E7D32),
          tabs: [
            Tab(icon: const Icon(Icons.camera_alt), text: tr('Diagnose')),
            Tab(icon: const Icon(Icons.history), text: tr('History')),
            Tab(icon: const Icon(Icons.menu_book), text: tr('Guide')),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent() {
    return SliverFillRemaining(
      child: TabBarView(
        controller: _tabController,
        children: [_buildDiagnoseTab(), _buildHistoryTab(), _buildGuideTab()],
      ),
    );
  }

  Widget _buildDiagnoseTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Camera Options
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.camera_alt_outlined,
                  size: 60,
                  color: Color(0xFF2E7D32),
                ),
                const SizedBox(height: 16),
                Text(
                  tr('Take a Photo'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1B5E20),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr('Take a clear photo of the affected plant part'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[600]),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.camera),
                        label: Text(tr('Camera')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2E7D32),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library),
                        label: Text(tr('Gallery')),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF2E7D32),
                          padding: const EdgeInsets.all(16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Image Preview
          if (_image != null) ...[
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(
                  File(_image!.path),
                  height: 250,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ],

          // Analysis Loading
          if (_analyzing) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const CircularProgressIndicator(color: Color(0xFF2E7D32)),
                  const SizedBox(height: 16),
                  Text(
                    tr('Analyzing plant health...'),
                    style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                  ),
                ],
              ),
            ),
          ],

          // Results
          if (_result != null && !_analyzing) ...[
            const SizedBox(height: 16),
            _buildResultCard(),
          ],

          // Tips Card
          const SizedBox(height: 16),
          _buildTipsCard(),
        ],
      ),
    );
  }

  Widget _buildResultCard() {
    if (_result == null) return const SizedBox.shrink();

    // Check if this is a non-plant image
    final isNotPlant = _result!['isNotPlant'] == true;

    if (isNotPlant) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.orange, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.orange.withValues(alpha: 0.2),
              blurRadius: 10,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.orange.shade700,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('⚠️ Not a Plant Image'),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr('Please upload a plant photo'),
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _result!['advice'] ??
                        'This image does not appear to show a plant or crop.',
                    style: const TextStyle(fontSize: 15, height: 1.6),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    tr('📸 For best results, upload:'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildTip(tr('🌿 Plant leaves (top or underside)')),
                  _buildTip(tr('🌾 Stems or branches')),
                  _buildTip(tr('🌺 Flowers or fruits')),
                  _buildTip(tr('🥕 Crops or vegetables')),
                  _buildTip(tr('💡 Well-lit, clear photos')),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final severity = _result!['severity'] ?? 'low';

    // Color coding based on severity
    final Color severityColor;
    final IconData severityIcon;
    final String severityEmoji;
    final String severityText;

    if (severity == 'healthy') {
      severityColor = Colors.green;
      severityIcon = Icons.check_circle;
      severityEmoji = '🌱';
      severityText = tr('Healthy Plant');
    } else if (severity == 'high') {
      severityColor = Colors.red;
      severityIcon = Icons.warning;
      severityEmoji = '⚠️';
      severityText = tr('High Severity');
    } else if (severity == 'medium') {
      severityColor = Colors.orange;
      severityIcon = Icons.report_problem;
      severityEmoji = '⚡';
      severityText = tr('Medium Severity');
    } else {
      severityColor = Colors.blue;
      severityIcon = Icons.info;
      severityEmoji = '💡';
      severityText = tr('Low Severity');
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: severityColor.withValues(alpha: 0.3),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: severityColor.withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with severity badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: severityColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(severityEmoji, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Text(
                  severityText,
                  style: TextStyle(
                    color: severityColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: severityColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(severityIcon, color: severityColor, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      severity == 'healthy'
                          ? tr('Plant Status')
                          : tr('Diagnosis'),
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    Text(
                      _result!['label'],
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: severity == 'healthy'
                            ? const Color(0xFF2E7D32)
                            : const Color(0xFF1B5E20),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: severityColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${(_result!['confidence'] * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                    color: severityColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24),

          // Congratulatory message for healthy plants
          if (severity == 'healthy') ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade50, Colors.green.shade100],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.shade300, width: 1.5),
              ),
              child: Row(
                children: [
                  const Text('🎉', style: TextStyle(fontSize: 32)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Excellent Work!'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr(
                            'Your plant looks healthy and well-maintained! Keep up the great care. 🌿✨',
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.green.shade700,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Warning message for diseased plants
          if (severity == 'high') ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.red.shade50, Colors.red.shade100],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.shade300, width: 1.5),
              ),
              child: Row(
                children: [
                  const Text('⚠️', style: TextStyle(fontSize: 32)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Urgent Attention Required!'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.red.shade800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr(
                            'This disease requires immediate treatment. Follow the recommendations below carefully.',
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.red.shade700,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Advice
          _buildSection(
            severity == 'healthy' ? '🌱 Care Tips' : '📋 Overview',
            _result!['advice'],
          ),

          // Organic Treatment
          if (_result!['organicTreatment'] != null) ...[
            const SizedBox(height: 16),
            _buildSection('🌿 Organic Treatment', _result!['organicTreatment']),
          ],

          // Chemical Treatment
          if (_result!['chemicalTreatment'] != null) ...[
            const SizedBox(height: 16),
            _buildSection(
              '⚗️ Chemical Treatment',
              _result!['chemicalTreatment'],
            ),
          ],

          // Prevention Tips
          if (_result!['preventionTips'] != null) ...[
            const SizedBox(height: 16),
            _buildSection('✅ Prevention Tips', _result!['preventionTips']),
          ],

          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: severity == 'healthy'
                  ? Colors.green.withValues(alpha: 0.1)
                  : Colors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  severity == 'healthy'
                      ? Icons.tips_and_updates
                      : Icons.info_outline,
                  color: severity == 'healthy' ? Colors.green : Colors.blue,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    severity == 'healthy'
                        ? tr(
                            'Continue your excellent care routine to keep your plant thriving!',
                          )
                        : tr(
                            'For severe cases, consult a local agricultural expert',
                          ),
                    style: TextStyle(
                      color: severity == 'healthy'
                          ? Colors.green[800]
                          : Colors.blue[800],
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _shareWithCommunity(),
              icon: Icon(
                severity == 'healthy' ? Icons.celebration : Icons.share,
              ),
              label: Text(
                severity == 'healthy'
                    ? tr('Share Your Success!')
                    : tr('Share with Community'),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: severity == 'healthy'
                    ? const Color(0xFF2E7D32)
                    : const Color(0xFF1B5E20),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _shareWithCommunity() async {
    if (_result == null) return;

    try {
      await _firestore.collection(_communityCasesCollection).add({
        'timestamp': FieldValue.serverTimestamp(),
        'photoUrl': _result!['photoUrl'],
        'label': _result!['label'],
        'confidence': _result!['confidence'],
        'severity': _result!['severity'],
        'userId': 'current_user',
        'likes': 0,
        'comments': [],
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('✅ Shared with community!')),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('Error sharing: {error}').replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildSection(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1B5E20),
          ),
        ),
        const SizedBox(height: 8),
        Text(content, style: TextStyle(color: Colors.grey[700], height: 1.5)),
      ],
    );
  }

  Widget _buildTipsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lightbulb, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                tr('Photography Tips'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildTip(tr('📸 Take photos in natural daylight')),
          _buildTip(tr('🔍 Get close to the affected area')),
          _buildTip(tr('📐 Keep the camera steady')),
          _buildTip(tr('🌿 Include leaves, stems, or fruits clearly')),
        ],
      ),
    );
  }

  Widget _buildTip(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white70, fontSize: 13),
      ),
    );
  }

  Widget _buildHistoryTab() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF2E7D32)),
      );
    }

    if (_history.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              tr('No diagnosis history yet'),
              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            Text(
              tr('Start diagnosing plants to build your history'),
              style: TextStyle(color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _history.length,
      itemBuilder: (context, i) => _buildHistoryCard(_history[i]),
    );
  }

  Widget _buildHistoryCard(Map<String, dynamic> item) {
    String time = 'Unknown time';
    if (item['timestamp'] != null) {
      try {
        DateTime? timestamp;
        if (item['timestamp'] is Timestamp) {
          timestamp = (item['timestamp'] as Timestamp).toDate();
        } else if (item['timestamp'] is String) {
          timestamp = DateTime.parse(item['timestamp']);
        }
        if (timestamp != null) {
          time = DateFormat.yMMMd().add_jm().format(timestamp);
        }
      } catch (e) {
        debugPrint('Error parsing timestamp in history: $e');
      }
    }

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
        leading: item['photoUrl'] != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _buildImageWidget(item['photoUrl'], 60, 60),
              )
            : Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.image, color: Color(0xFF2E7D32)),
              ),
        title: Text(
          item['label'] ?? 'Unknown',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(time, style: const TextStyle(fontSize: 12)),
            if (item['confidence'] != null)
              Text(
                tr('Confidence: {percent}%').replaceAll(
                  '{percent}',
                  (item['confidence'] * 100).toStringAsFixed(0),
                ),
                style: const TextStyle(fontSize: 12, color: Colors.green),
              ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _showHistoryDetails(item),
      ),
    );
  }

  void _showHistoryDetails(Map<String, dynamic> item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(20),
          child: ListView(
            controller: scrollController,
            children: [
              Text(
                tr('Diagnosis Details'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              if (item['photoUrl'] != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    item['photoUrl'],
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return Container(
                        height: 200,
                        color: Colors.grey[200],
                        child: const Center(child: CircularProgressIndicator()),
                      );
                    },
                    errorBuilder: (context, error, stack) => Container(
                      height: 200,
                      color: Colors.grey[200],
                      child: const Icon(Icons.broken_image, size: 60),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              _buildSection('Diagnosis', item['label'] ?? 'Unknown'),
              const SizedBox(height: 12),
              _buildSection('Advice', item['advice'] ?? 'No advice available'),
              if (item['organicTreatment'] != null) ...[
                const SizedBox(height: 12),
                _buildSection('Organic Treatment', item['organicTreatment']),
              ],
              if (item['chemicalTreatment'] != null) ...[
                const SizedBox(height: 12),
                _buildSection('Chemical Treatment', item['chemicalTreatment']),
              ],
              if (item['preventionTips'] != null) ...[
                const SizedBox(height: 12),
                _buildSection('Prevention Tips', item['preventionTips']),
              ],
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _showAIRecommendation(item);
                },
                icon: const Icon(Icons.auto_awesome),
                label: Text(tr('Get AI Detailed Recommendations')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1976D2),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAIRecommendation(Map<String, dynamic> diagnosis) async {
    if (_geminiModel == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('AI service not available')));
      return;
    }

    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Card(
          margin: const EdgeInsets.all(32),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(tr('Generating AI recommendations...')),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      // Add language instruction if not English
      String languageInstruction = '';
      if (_userLanguage != 'en') {
        languageInstruction =
            '\n\nIMPORTANT: Please respond in $_userLanguageName language only. Use agricultural terms familiar to $_userLanguageName speaking farmers.\n';
      }

      final prompt =
          '''
I have diagnosed this plant issue: ${diagnosis['label']}

Current advice: ${diagnosis['advice'] ?? 'No advice available'}
$languageInstruction
Please provide detailed, actionable recommendations including:
1. 💊 Step-by-step treatment plan
2. ⏰ Timeline for recovery
3. 👀 What to watch for during treatment
4. 🏥 When to seek professional help
5. 🛡️ Prevention strategies for the future

IMPORTANT FORMATTING RULES:
- Use emojis throughout (🌱💧☀️🌿🍃✨🌸🦋🐛🥕🍅📅💊⚠️)
- NEVER use ** for bold or any markdown formatting
- Use bullet points with emojis
- Keep response practical and easy to follow
- Make it friendly and conversational

Example style:
🌱 Treatment Plan:
• 💧 Water lightly every 2-3 days
• ✂️ Remove affected leaves
• 🌤️ Move to partial shade
''';

      final content = [Content.text(prompt)];
      final response = await _geminiModel!.generateContent(content);

      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      if (response.text != null && response.text!.isNotEmpty) {
        // Humanize the response
        String humanizedResponse = _humanizeAIResponse(response.text!);
        _showAIRecommendationDialog(diagnosis['label'], humanizedResponse);
      } else {
        throw Exception('No response from AI');
      }
    } catch (e) {
      debugPrint('Error with model ${_modelPriority[_currentModelIndex]}: $e');

      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      // Try next model
      if (_currentModelIndex < _modelPriority.length - 1) {
        _currentModelIndex++;
        _initializeGemini();
        _showAIRecommendation(diagnosis); // Retry with new model
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Error generating recommendations: All AI models unavailable'),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showAIRecommendationDialog(String diagnosis, String recommendations) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF1976D2), Color(0xFF0D47A1)],
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.psychology, color: Colors.white, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('AI Recommendations'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            diagnosis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    recommendations,
                    style: const TextStyle(fontSize: 14, height: 1.6),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(tr('Close')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGuideTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // AI Personalized Guide Section
        _buildPersonalizedGuideCard(),
        const SizedBox(height: 16),

        // Community Insights
        if (_diseaseStats.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.analytics, color: Colors.white),
                    const SizedBox(width: 8),
                    Text(
                      tr('Community Insights'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  tr('Most Common Plant Issues:'),
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 8),
                ...(_diseaseStats.entries.toList()
                      ..sort((a, b) => b.value.compareTo(a.value)))
                    .take(5)
                    .map(
                      (entry) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                entry.key,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${entry.value}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        _buildGuideCard(
          tr('🐛 Common Pests'),
          tr('Identify and treat common garden pests'),
          Icons.bug_report,
          Colors.red,
          () => _showPestGuide(),
        ),
        _buildGuideCard(
          tr('🦠 Plant Diseases'),
          tr('Learn about common plant diseases'),
          Icons.coronavirus,
          Colors.orange,
          () => _showDiseaseGuide(),
        ),
        _buildGuideCard(
          tr('🍂 Nutrient Deficiencies'),
          tr('Recognize and fix nutrient problems'),
          Icons.science,
          Colors.purple,
          () => _showNutrientGuide(),
        ),
        _buildGuideCard(
          tr('💧 Watering Issues'),
          tr('Over-watering and under-watering signs'),
          Icons.water_drop,
          Colors.blue,
          () => _showWateringGuide(),
        ),
        _buildGuideCard(
          tr('☀️ Light Problems'),
          tr('Dealing with too much or too little light'),
          Icons.wb_sunny,
          Colors.amber,
          () => _showLightGuide(),
        ),
      ],
    );
  }

  Widget _buildPersonalizedGuideCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1976D2), Color(0xFF0D47A1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.psychology,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('🤖 AI Personalized Guide'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr('Based on your recent plant diagnoses'),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_loadingGuide)
            Center(
              child: Column(
                children: [
                  const CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation(Colors.white),
                    strokeWidth: 2,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr('Analyzing your plant history...'),
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            )
          else if (_personalizedGuide != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _personalizedGuide!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: _generatePersonalizedGuide,
                        icon: const Icon(
                          Icons.refresh,
                          color: Colors.white,
                          size: 18,
                        ),
                        label: Text(
                          tr('Regenerate'),
                          style: const TextStyle(color: Colors.white),
                        ),
                        style: TextButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            Center(
              child: Column(
                children: [
                  const Icon(
                    Icons.auto_awesome,
                    color: Colors.white70,
                    size: 40,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'Get personalized plant care tips\nbased on your recent diagnoses',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _generatePersonalizedGuide,
                    icon: const Icon(Icons.auto_fix_high),
                    label: Text(tr('Generate AI Guide')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF1976D2),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _generatePersonalizedGuide() async {
    if (_geminiModel == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('AI service not available')));
      return;
    }

    if (_history.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('No diagnosis history found. Scan some plants first!'),
          ),
        ),
      );
      return;
    }

    setState(() => _loadingGuide = true);

    try {
      // Get recent diagnoses (last 5)
      final recentDiagnoses = _history.take(5).toList();

      // Build context from diagnosis history
      final diagnosisContext = recentDiagnoses
          .map((diagnosis) {
            return '- ${diagnosis['label']}: ${diagnosis['advice'] ?? 'No advice available'}';
          })
          .join('\n');

      // Add language instruction if not English
      String languageInstruction = '';
      if (_userLanguage != 'en') {
        languageInstruction =
            '\n\nIMPORTANT: Please respond in $_userLanguageName language only. Use agricultural terms familiar to $_userLanguageName speaking farmers.\n';
      }

      // Create AI prompt
      final prompt =
          '''
Based on the following recent plant diagnoses from my garden, please provide a comprehensive personalized care guide:

RECENT DIAGNOSES:
$diagnosisContext
$languageInstruction
Please provide:
1. 🌿 Overall health assessment of my garden
2. ⚠️ Common patterns or issues I should be aware of
3. 🛡️ Preventive care recommendations specific to these plants
4. 🌤️ Seasonal care tips for the affected plants
5. 📅 Long-term maintenance strategies

IMPORTANT FORMATTING RULES:
- Use emojis throughout (🌱💧☀️🌿🍃✨🌸🌺🥕🍅🌾🦋🐛🐝)
- NEVER use ** for bold or any markdown formatting
- Use bullet points with emojis instead
- Keep response concise (under 300 words)
- Make it friendly and conversational
- Use simple language

Example style:
🌿 Your garden looks healthy overall!
• 💧 Water deeply 2-3 times per week
• ☀️ Ensure 6+ hours of sunlight
• 🌱 Add compost monthly
''';

      final content = [Content.text(prompt)];
      final response = await _geminiModel!.generateContent(content);

      if (response.text != null && response.text!.isNotEmpty) {
        // Humanize response: remove markdown formatting
        String humanizedResponse = _humanizeAIResponse(response.text!);

        setState(() {
          _personalizedGuide = humanizedResponse;
          _loadingGuide = false;
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('✨ Personalized guide generated!')),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        throw Exception('No response from AI');
      }
    } catch (e) {
      debugPrint('Error with model ${_modelPriority[_currentModelIndex]}: $e');

      // Try next model
      if (_currentModelIndex < _modelPriority.length - 1) {
        _currentModelIndex++;
        _initializeGemini();
        // Retry with new model
        setState(() => _loadingGuide = false);
        _generatePersonalizedGuide();
      } else {
        setState(() {
          _personalizedGuide = tr(
            '⚠️ Unable to generate personalized guide at this time. All AI models are currently unavailable. Please try again later.',
          );
          _loadingGuide = false;
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('All AI models unavailable'))),
        );
      }
    }
  }

  Widget _buildGuideCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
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
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 28),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  void _showPestGuide() {
    _showGuideDialog('🐛 Common Garden Pests', '''
**Aphids:** Small, soft-bodied insects that cluster on new growth.
Treatment: Spray with water, use insecticidal soap, or neem oil.

**Spider Mites:** Tiny pests that create fine webbing.
Treatment: Increase humidity, spray with water, use miticides.

**Caterpillars:** Larvae that eat leaves and stems.
Treatment: Hand-pick, use Bt spray, or row covers.

**Whiteflies:** Small white flying insects under leaves.
Treatment: Yellow sticky traps, insecticidal soap, neem oil.

**Slugs & Snails:** Leave slime trails and eat holes in leaves.
Treatment: Beer traps, copper barriers, hand-picking at night.
      ''');
  }

  void _showDiseaseGuide() {
    _showGuideDialog('🦠 Common Plant Diseases', '''
**Powdery Mildew:** White powdery coating on leaves.
Treatment: Improve air circulation, apply fungicide, remove affected parts.

**Blight:** Brown spots that spread rapidly.
Treatment: Remove infected plants, apply copper spray, rotate crops.

**Root Rot:** Wilting despite wet soil, mushy roots.
Treatment: Improve drainage, reduce watering, replant if severe.

**Leaf Spot:** Circular spots on leaves.
Treatment: Remove affected leaves, apply fungicide, avoid overhead watering.

**Rust:** Orange or brown pustules on leaf undersides.
Treatment: Remove infected leaves, apply fungicide, improve air flow.
      ''');
  }

  void _showNutrientGuide() {
    _showGuideDialog('🍂 Nutrient Deficiencies', '''
**Nitrogen (N):** Yellowing older leaves, stunted growth.
Solution: Add compost, fish emulsion, or nitrogen fertilizer.

**Phosphorus (P):** Purple tint on leaves, poor flowering.
Solution: Add bone meal or rock phosphate.

**Potassium (K):** Brown leaf edges, weak stems.
Solution: Add wood ash or potassium sulfate.

**Magnesium (Mg):** Yellowing between leaf veins.
Solution: Add Epsom salts (1 tbsp per gallon).

**Iron (Fe):** Yellow young leaves with green veins.
Solution: Lower soil pH or add chelated iron.
      ''');
  }

  void _showWateringGuide() {
    _showGuideDialog('💧 Watering Issues', '''
**Over-watering Signs:**
• Yellowing leaves
• Wilting despite wet soil
• Root rot
• Fungal growth

**Under-watering Signs:**
• Drooping leaves
• Brown, crispy edges
• Slow growth
• Soil pulling away from pot

**Best Practices:**
• Water deeply but less frequently
• Check soil moisture before watering
• Water in morning
• Use well-draining soil
• Adjust for weather and season
      ''');
  }

  void _showLightGuide() {
    _showGuideDialog('☀️ Light Problems', '''
**Too Much Light:**
• Bleached or faded leaves
• Brown, scorched spots
• Wilting in afternoon
Solution: Provide shade during hottest hours

**Too Little Light:**
• Leggy, stretched growth
• Small, pale leaves
• Leaning toward light source
• Poor flowering/fruiting
Solution: Move to brighter location or add grow lights

**Ideal Light:**
• Full Sun: 6+ hours direct sunlight
• Part Sun: 3-6 hours direct sunlight
• Part Shade: 2-4 hours direct sunlight
• Full Shade: Less than 2 hours direct sunlight
      ''');
  }

  void _showGuideDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Text(content, style: const TextStyle(height: 1.5)),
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

  Widget _buildImageWidget(String? photoUrl, double width, double height) {
    if (photoUrl == null) {
      return Container(
        width: width,
        height: height,
        color: Colors.grey[200],
        child: const Icon(Icons.image),
      );
    }

    // Check if it's a network URL or local file path
    if (photoUrl.startsWith('http')) {
      return Image.network(
        photoUrl,
        width: width,
        height: height,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: width,
            height: height,
            color: Colors.grey[200],
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (context, error, stack) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
          ),
          child: const Icon(Icons.image, color: Color(0xFF2E7D32)),
        ),
      );
    } else {
      // Local file path
      return Image.file(
        File(photoUrl),
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
          ),
          child: const Icon(Icons.image, color: Color(0xFF2E7D32)),
        ),
      );
    }
  }
}

// Custom SliverAppBarDelegate for TabBar
class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._tabBar);

  final TabBar _tabBar;

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(color: const Color(0xFFF5F9F5), child: _tabBar);
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}
