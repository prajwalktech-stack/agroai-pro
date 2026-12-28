// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '/services/translation/translation_mixin.dart';
import '/services/ml/fertilizer_recommendation_service.dart';
import '/services/ai/gemini_service.dart';
import '/services/config.dart';
import '/features/farmer/chatbot/services/location_weather_service.dart';
import 'fertilizer_calculator_screen.dart';
import 'dart:developer' as developer;

class FertilizerRecommendationsScreen extends StatefulWidget {
  const FertilizerRecommendationsScreen({super.key});

  @override
  State<FertilizerRecommendationsScreen> createState() =>
      _FertilizerRecommendationsScreenState();
}

class _FertilizerRecommendationsScreenState
    extends State<FertilizerRecommendationsScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  late TabController _tabController;

  // ML Service
  final FertilizerRecommendationService _mlService =
      FertilizerRecommendationService();
  late final GeminiService _geminiService;
  final LocationWeatherService _weatherService = LocationWeatherService();

  // State
  bool _isLoading = false;
  bool _isOnline = true;
  FertilizerRecommendationResult? _result;

  // Weather data state
  bool _isLoadingWeather = false;
  String? _weatherLocation;
  bool _weatherDataFetched = false;

  // Real-time data states for other tabs
  List<Map<String, dynamic>> _organicOptions = [];
  Map<String, dynamic>? _applicationGuidance;
  bool _isLoadingOrganicData = false;
  bool _isLoadingGuidanceData = false;

  // Form controllers for ML inputs (8 parameters)
  final TextEditingController _tempController = TextEditingController();
  final TextEditingController _humidityController = TextEditingController();
  final TextEditingController _moistureController = TextEditingController();
  final TextEditingController _nController = TextEditingController();
  final TextEditingController _pController = TextEditingController();
  final TextEditingController _kController = TextEditingController();
  String? _selectedSoilType;
  String? _selectedCropType;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    // Initialize with auto-fallback to best available Gemini model
    _geminiService = GeminiService(AppConfig.genAiApiKey);
    _preloadFertilizerTranslations();
    _checkConnectivity();
    _fetchWeatherData(); // Auto-fetch weather data
  }

  @override
  void dispose() {
    _tabController.dispose();
    _tempController.dispose();
    _humidityController.dispose();
    _moistureController.dispose();
    _nController.dispose();
    _pController.dispose();
    _kController.dispose();
    super.dispose();
  }

  Future<void> _checkConnectivity() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    setState(() {
      _isOnline = !connectivityResult.contains(ConnectivityResult.none);
    });

    if (_isOnline) {
      _fetchOrganicOptions();
      _fetchApplicationGuidance();
    }
  }

  Future<void> _fetchWeatherData() async {
    setState(() => _isLoadingWeather = true);

    try {
      final weatherData = await _weatherService.getCurrentWeather();

      if (weatherData != null) {
        setState(() {
          // Auto-fill temperature
          final temp = weatherData['temperature'];
          if (temp != null) {
            _tempController.text = temp.toString();
          }

          // Auto-fill humidity
          final humidity = weatherData['humidity'];
          if (humidity != null) {
            _humidityController.text = humidity.toString();
          }

          _weatherLocation = weatherData['location'] ?? 'Unknown';
          _weatherDataFetched = true;
          _isLoadingWeather = false;
        });

        developer.log(
          '✅ Weather data fetched: Temp=${_tempController.text}°C, Humidity=${_humidityController.text}%, Location=$_weatherLocation',
        );
      } else {
        throw Exception('No weather data received');
      }
    } catch (e) {
      developer.log('❌ Error fetching weather data: $e');
      setState(() => _isLoadingWeather = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Unable to fetch weather data. Please enter manually.'),
            ),
            action: SnackBarAction(
              label: tr('Retry'),
              onPressed: _fetchWeatherData,
            ),
          ),
        );
      }
    }
  }

  Future<void> _fetchOrganicOptions() async {
    if (!_isOnline) return;

    setState(() => _isLoadingOrganicData = true);

    try {
      // Fetch weather data but don't fail if it's not available
      Map<String, dynamic>? weatherData;
      try {
        weatherData = await _weatherService.getCurrentWeather();
      } catch (weatherError) {
        developer.log(
          '⚠️ Weather API failed for organic options: $weatherError',
        );
        weatherData = null;
      }

      final location = weatherData?['location'] ?? _weatherLocation ?? 'India';
      final season = _getCurrentSeason();

      final prompt =
          '''You are an organic farming expert. Provide real-time organic fertilizer recommendations.

Current Information:
- Location: $location
- Season: $season
- Month: ${DateTime.now().month}
- Weather: ${weatherData?['condition'] ?? 'Normal'}
- Temperature: ${weatherData?['temperature'] ?? _tempController.text.isNotEmpty ? _tempController.text : '25'}°C
- Humidity: ${weatherData?['humidity'] ?? _humidityController.text.isNotEmpty ? _humidityController.text : '70'}%

Provide 6-8 organic fertilizer options with detailed information in JSON format.

CRITICAL FORMATTING RULES:
1. Use emojis ONLY (🌿 🌱 💧 ♻️ 🐄 🦠 🍂 ✨) - NO asterisks, NO markdown, NO bold
2. Write descriptions in plain friendly text with emojis
3. NEVER EVER use ** or * symbols anywhere
4. Keep language simple and conversational

Good example:
"description": "🌿 Rich organic matter from earthworms. Excellent for soil health and crop growth 🌱"

Bad example (NEVER DO THIS):
"description": "**Rich** organic matter"

Format:
[
  {
    "name": "Vermicompost",
    "description": "🌿 Rich organic matter from earthworms. Excellent for soil health and crop growth 🌱",
    "benefits": ["Improves soil structure", "Rich in nutrients", "Eco-friendly"],
    "applicationRate": "2-3 tonnes per acre",
    "bestFor": "All crops, especially vegetables",
    "availability": "Easy to make at home",
    "cost": "₹5-8 per kg"
  }
]

Return only valid JSON array.''';

      developer.log('🔄 Sending request to Gemini AI for organic options...');
      final response = await _geminiService.textReply(prompt);
      developer.log(
        '📥 Gemini AI response received (${response.length} chars)',
      );

      final jsonMatch = RegExp(r'\[\s*\{[\s\S]*\}\s*\]').firstMatch(response);

      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        developer.log('✅ JSON extracted, parsing...');
        final List<dynamic> options = json.decode(jsonStr);
        setState(() {
          _organicOptions = options.cast<Map<String, dynamic>>();
          _isLoadingOrganicData = false;
        });
        developer.log(
          '✅ Fetched ${_organicOptions.length} organic options successfully',
        );
      } else {
        developer.log('❌ No valid JSON found in response');
        developer.log(
          'Response preview: ${response.substring(0, response.length > 200 ? 200 : response.length)}...',
        );
        throw Exception('Invalid JSON response - no array found');
      }
    } catch (e) {
      developer.log('❌ Error fetching organic options: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to load organic options: ${e.toString().length > 50 ? e.toString().substring(0, 50) : e.toString()}',
            ),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: _fetchOrganicOptions,
            ),
          ),
        );
      }
      setState(() => _isLoadingOrganicData = false);
    }
  }

  Future<void> _fetchApplicationGuidance() async {
    if (!_isOnline) return;

    setState(() => _isLoadingGuidanceData = true);

    try {
      // Fetch weather data but don't fail if it's not available
      Map<String, dynamic>? weatherData;
      try {
        weatherData = await _weatherService.getCurrentWeather();
      } catch (weatherError) {
        developer.log('⚠️ Weather API failed for guidance: $weatherError');
        weatherData = null;
      }

      final location = weatherData?['location'] ?? _weatherLocation ?? 'India';
      final season = _getCurrentSeason();

      final prompt =
          '''You are a fertilizer application expert. Provide context-aware application guidance.

Current Conditions:
- Location: $location
- Season: $season
- Temperature: ${weatherData?['temperature'] ?? _tempController.text.isNotEmpty ? _tempController.text : '25'}°C
- Humidity: ${weatherData?['humidity'] ?? _humidityController.text.isNotEmpty ? _humidityController.text : '70'}%
- Weather: ${weatherData?['condition'] ?? 'Normal'}

Provide comprehensive fertilizer application guidance in JSON format.

CRITICAL FORMATTING RULES:
1. Use emojis ONLY (🌾 💧 ⚠️ ✅ 🌤️ 😷 ☀️) - NO asterisks, NO markdown, NO bold
2. Write all text in plain conversational style with emojis
3. NEVER EVER use ** or * symbols anywhere in your response
4. Keep advice simple and farmer-friendly

Good example:
"description": "Spread evenly across field. Best for basal application 🌾"

Bad example (NEVER DO THIS):
"description": "**Best** for basal application"

Format:
{
  "currentAdvice": "🌤️ Current weather is ideal for fertilizer application. Temperature and humidity are in optimal range ✅",
  "timingRecommendations": [
    {"stage": "Pre-Sowing", "description": "Apply basal fertilizers 7-10 days before sowing. Mix thoroughly with soil 🌱", "bestTime": "Early morning or evening"}
  ],
  "methods": [
    {"name": "Broadcasting", "description": "Spread evenly across field. Best for basal application 🌾", "suitableFor": "Large fields"}
  ],
  "safetyTips": ["Wear protective gloves and mask 😷", "Avoid application during hot hours ☀️"],
  "seasonalTips": "In $season season, ensure adequate moisture before application 💧"
}

Use emojis, NO asterisks. Return valid JSON only.''';

      developer.log(
        '🔄 Sending request to Gemini AI for application guidance...',
      );
      final response = await _geminiService.textReply(prompt);
      developer.log(
        '📥 Gemini AI response received (${response.length} chars)',
      );

      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(response);

      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        developer.log('✅ JSON extracted, parsing...');
        final Map<String, dynamic> guidance = json.decode(jsonStr);
        setState(() {
          _applicationGuidance = guidance;
          _isLoadingGuidanceData = false;
        });
        developer.log('✅ Fetched application guidance successfully');
      } else {
        developer.log('❌ No valid JSON found in response');
        developer.log(
          'Response preview: ${response.substring(0, response.length > 200 ? 200 : response.length)}...',
        );
        throw Exception('Invalid JSON response - no object found');
      }
    } catch (e) {
      developer.log('❌ Error fetching guidance: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to load application guidance: ${e.toString().length > 50 ? e.toString().substring(0, 50) : e.toString()}',
            ),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: _fetchApplicationGuidance,
            ),
          ),
        );
      }
      setState(() => _isLoadingGuidanceData = false);
    }
  }

  String _getCurrentSeason() {
    final month = DateTime.now().month;
    if (month >= 6 && month <= 10) {
      return 'Kharif (Monsoon)';
    } else if (month >= 11 || month <= 3) {
      return 'Rabi (Winter)';
    } else {
      return 'Zaid (Summer)';
    }
  }

  Future<void> _getFertilizerRecommendation() async {
    // Validate inputs
    if (_tempController.text.isEmpty ||
        _humidityController.text.isEmpty ||
        _moistureController.text.isEmpty ||
        _nController.text.isEmpty ||
        _pController.text.isEmpty ||
        _kController.text.isEmpty ||
        _selectedSoilType == null ||
        _selectedCropType == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('Please fill all fields'))));
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Try ML model first
      final result = await _mlService.getFertilizerRecommendation(
        temperature: double.parse(_tempController.text),
        humidity: double.parse(_humidityController.text),
        moisture: double.parse(_moistureController.text),
        soilType: _selectedSoilType!,
        cropType: _selectedCropType!,
        nitrogen: double.parse(_nController.text),
        phosphorus: double.parse(_pController.text),
        potassium: double.parse(_kController.text),
        useOnlineMode: _isOnline,
      );

      setState(() {
        _result = result;
        _isLoading = false;
      });

      _showResultDialog(result);
    } catch (e) {
      developer.log('❌ ML model failed: $e');

      // Fallback to Gemini AI if online
      if (_isOnline) {
        developer.log('🤖 Trying Gemini AI fallback...');
        try {
          final aiResult = await _getGeminiAIRecommendation();
          setState(() {
            _result = aiResult;
            _isLoading = false;
          });
          _showResultDialog(aiResult);
          return;
        } catch (aiError) {
          developer.log('❌ Gemini AI fallback also failed: $aiError');
        }
      }

      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Unable to get recommendation. Please check inputs and try again.',
              ),
            ),
            duration: Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Future<FertilizerRecommendationResult> _getGeminiAIRecommendation() async {
    final prompt =
        '''You are an expert agricultural scientist. Based on the following soil and crop data, recommend the best fertilizer.

Input Data:
- Temperature: ${_tempController.text}°C
- Humidity: ${_humidityController.text}%
- Soil Moisture: ${_moistureController.text}%
- Soil Type: $_selectedSoilType
- Crop Type: $_selectedCropType
- Current NPK levels: N=${_nController.text}, P=${_pController.text}, K=${_kController.text} kg/ha

CRITICAL FORMATTING RULES:
1. Use emojis ONLY (🌾 💧 ⚠️ ✅ 🌱 ⏰ 👨‍🌾) - NO asterisks, NO markdown, NO bold
2. Write all text fields in plain conversational language with emojis
3. NEVER EVER use ** or * symbols anywhere in your response
4. Keep explanations clear and farmer-friendly

Good example:
"reasoning": "🌾 This fertilizer provides balanced nitrogen for strong growth. Perfect for your soil type and current weather 💧"

Bad example (NEVER DO THIS):
"reasoning": "**Balanced** nitrogen for **strong** growth"

Provide fertilizer recommendation in JSON format:
{
  "recommendedFertilizer": "Urea" (choose from: Urea, DAP, 17-17-17, 20-20, 28-28, 10-26-26, 14-35-14),
  "npkRatio": "N:P:K ratio description",
  "applicationRate": "X kg/acre",
  "reasoning": "Why this fertilizer? (2-3 sentences with emojis, NO asterisks)",
  "applicationMethod": "How to apply (with emojis, NO asterisks)",
  "timing": "When to apply (with emojis, NO asterisks)",
  "precautions": ["Safety tip 1", "Safety tip 2"],
  "expectedResults": "Timeline and improvements (with emojis, NO asterisks)"
}

Return ONLY valid JSON with plain text and emojis. NO markdown symbols.''';

    final response = await _geminiService.textReply(prompt);
    final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(response);

    if (jsonMatch != null) {
      final jsonStr = jsonMatch.group(0)!;
      final Map<String, dynamic> data = json.decode(jsonStr);

      return FertilizerRecommendationResult(
        recommendedFertilizer: data['recommendedFertilizer'] ?? 'NPK 17-17-17',
        confidence: 0.85,
        npkRatio: data['npkRatio'] ?? 'N:P:K = 17:17:17',
        applicationRate: data['applicationRate'] ?? '100 kg/acre',
        aiInsights:
            '🤖 **AI-Generated Recommendation**\n\n${data['reasoning']}\n\n**Application:** ${data['applicationMethod']}\n\n**Timing:** ${data['timing']}\n\n**Expected Results:** ${data['expectedResults']}',
        detailedGuidance: null,
        isOnlineMode: true,
        offlineSuggestion: null,
      );
    } else {
      throw Exception('Invalid AI response format');
    }
  }

  void _showResultDialog(FertilizerRecommendationResult result) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Icon(Icons.biotech, color: Colors.green, size: 32),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tr('Recommended Fertilizer'),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Offline Banner
                if (!result.isOnlineMode && result.offlineSuggestion != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.orange[50],
                      border: Border.all(color: Colors.orange),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.wifi_off, color: Colors.orange),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            result.offlineSuggestion!,
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Main Recommendation
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.green[700]!, Colors.green[500]!],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        result.recommendedFertilizer.toUpperCase(),
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'NPK Ratio: ${result.npkRatio}',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                      Text(
                        'Application Rate: ${result.applicationRate}',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),

                // AI Insights (Online Mode)
                if (result.aiInsights != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    tr('AI Insights'),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      result.aiInsights!,
                      style: TextStyle(fontSize: 14, height: 1.5),
                    ),
                  ),
                ],

                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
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

  void _preloadFertilizerTranslations() {
    preloadTranslations([
      // Screen title & main tabs
      'Fertilizer Recommendations',
      'Smart Fertilizer',
      'Nutrient Management',
      'AI Recommendations',
      'AI-Based Recommendations',
      'Recommended Fertilizers',
      'Calculator',
      'Fertilizer Calculator',
      'NPK Calculator',
      'Dose Calculator',
      'Organic Options',
      'Organic Fertilizers',
      'Natural Alternatives',
      'Bio-fertilizers',
      'Application Guide',
      'Usage Guide',
      'How to Apply',
      'Best Practices',

      // Tab 1: AI Recommendations
      'Get personalized fertilizer recommendations',
      'Based on your soil and crop data',
      'Select Your Crop',
      'Choose crop type',
      'Select Field',
      'Choose your field',
      'Soil Test Available?',
      'Do you have recent soil test results?',
      'Yes',
      'No',
      'Get Recommendations',
      'Generate AI Recommendations',
      'Analyze Now',

      // Recommendation cards
      'NPK Fertilizer',
      'Primary nutrients for growth',
      'Nitrogen (N)',
      'Phosphorus (P)',
      'Potassium (K)',
      'Organic Compost',
      'Natural soil enrichment',
      'Micronutrients',
      'Essential trace elements',
      'Application Rate',
      'kg per acre',
      'kg per hectare',
      'Application Timing',
      'Best time to apply',
      'Expected Results',
      'Yield improvement',

      // Tab 2: Calculator
      'Calculate exact fertilizer requirements',
      'Based on field size and crop needs',
      'Field Area',
      'Enter area in acres or hectares',
      'Crop Type',
      'Select your crop',
      'Growth Stage',
      'Current crop stage',
      'Calculate',
      'Calculate Requirement',
      'Get Results',
      'Acres',
      'Hectares',

      // Tab 3: Organic Options
      'Natural and eco-friendly alternatives',
      'Sustainable farming practices',
      'Vermicompost',
      'Rich in nutrients, improves soil structure',
      'Cow Dung Manure',
      'Traditional organic fertilizer',
      'Green Manure',
      'Nitrogen-fixing cover crops',
      'Neem Cake',
      'Pest control and nutrients',
      'Bio-fertilizers',
      'Microbial cultures for soil health',
      'Benefits',
      'Usage',
      'Learn More',

      // Tab 4: Application Guide
      'Follow best practices for optimal results',
      'Timing and methods matter',
      'Pre-Sowing Application',
      'Prepare soil before planting',
      'Top Dressing',
      'Apply during growth stages',
      'Foliar Spray',
      'Direct nutrient application to leaves',
      'Split Application',
      'Divide doses for better absorption',
      'Safety Precautions',
      'Always wear protective gear',
      'Store in cool, dry place',

      // ML Model specific
      'AI-Powered Fertilizer Recommendations',
      '🌐 Online: Best results with AI insights',
      '📴 Offline: Basic recommendations available',
      'Soil & Crop Parameters',
      'Enter your field data for accurate fertilizer recommendation',
      'Temperature',
      'Humidity',
      'Soil Moisture',
      'Soil Type',
      'Crop Type',
      'Get ML Recommendation',
      'Recommended Fertilizer',
      'Details',
      'Please fill all fields',
      'Close',
      'AI Insights',
      'Keep away from children',
      'Common Mistakes to Avoid',
      'Over-application can harm crops',
      'Mixing incompatible fertilizers',
      'Applying in hot weather',

      // Weather auto-fill
      'Weather data auto-filled from: ',
      'Refresh weather data',
      'Unable to fetch weather data. Please enter manually.',
      'Retry',
      'Temperature (Auto-filled)',
      'Humidity (Auto-filled)',

      // Real-time tabs
      'Open Calculator',
      'No organic options available',
      'Pull down to refresh',
      'No guidance available',
      'Real-time organic recommendations',
      'Best For',
      'Cost',
      'Current Conditions',
      'Timing Recommendations',
      'Application Methods',
      'Safety Precautions',
      'Seasonal Tips',
      'Unable to get recommendation. Please check inputs and try again.',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('🌿 Fertilizer Recommendations')),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: [
            Tab(icon: Icon(Icons.recommend), text: tr('AI Recommendations')),
            Tab(icon: Icon(Icons.calculate), text: tr('Calculator')),
            Tab(icon: Icon(Icons.eco), text: tr('Organic Options')),
            Tab(icon: Icon(Icons.info_outline), text: tr('Application Guide')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRecommendationsTab(),
          _buildCalculatorTab(),
          _buildOrganicTab(),
          _buildGuideTab(),
        ],
      ),
    );
  }

  Widget _buildRecommendationsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // AI-Powered Fertilizer Recommendation Info Card
          Card(
            color: Colors.green[50],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.biotech, color: Colors.green, size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('AI-Powered Fertilizer Recommendations'),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isOnline
                              ? tr('🌐 Online: Best results with AI insights')
                              : tr(
                                  '📴 Offline: Basic recommendations available',
                                ),
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _isOnline ? Icons.wifi : Icons.wifi_off,
                    color: _isOnline ? Colors.green : Colors.orange,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Weather Status Banner
          if (_weatherDataFetched && _weatherLocation != null)
            Card(
              color: Colors.blue[50],
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.cloud, color: Colors.blue, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tr('Weather data auto-filled from: $_weatherLocation'),
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.refresh, color: Colors.blue),
                      onPressed: _fetchWeatherData,
                      tooltip: tr('Refresh weather data'),
                    ),
                  ],
                ),
              ),
            ),
          if (_weatherDataFetched && _weatherLocation != null)
            const SizedBox(height: 16),

          // Input Form Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Soil & Crop Parameters'),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr(
                      'Enter your field data for accurate fertilizer recommendation',
                    ),
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 20),

                  // Environmental Conditions
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _tempController,
                          keyboardType: TextInputType.number,
                          readOnly: _isLoadingWeather,
                          decoration: InputDecoration(
                            labelText: _weatherDataFetched
                                ? tr('Temperature (Auto-filled)')
                                : tr('Temperature'),
                            hintText: '0-50',
                            border: OutlineInputBorder(),
                            suffixText: '°C',
                            prefixIcon: Icon(Icons.thermostat),
                            filled: _weatherDataFetched,
                            fillColor: _weatherDataFetched
                                ? Colors.blue[50]
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _humidityController,
                          keyboardType: TextInputType.number,
                          readOnly: _isLoadingWeather,
                          decoration: InputDecoration(
                            labelText: _weatherDataFetched
                                ? tr('Humidity (Auto-filled)')
                                : tr('Humidity'),
                            hintText: '0-100',
                            border: OutlineInputBorder(),
                            suffixText: '%',
                            prefixIcon: Icon(Icons.water_drop),
                            filled: _weatherDataFetched,
                            fillColor: _weatherDataFetched
                                ? Colors.blue[50]
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Moisture
                  TextField(
                    controller: _moistureController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: tr('Soil Moisture'),
                      hintText: '0-100',
                      border: OutlineInputBorder(),
                      suffixText: '%',
                      prefixIcon: Icon(Icons.opacity),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Soil Type & Crop Type
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedSoilType,
                          decoration: InputDecoration(
                            labelText: tr('Soil Type'),
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.terrain),
                          ),
                          items: FertilizerRecommendationService.soilTypes
                              .map(
                                (soil) => DropdownMenuItem(
                                  value: soil,
                                  child: Text(soil),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            setState(() => _selectedSoilType = value);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedCropType,
                          decoration: InputDecoration(
                            labelText: tr('Crop Type'),
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.grass),
                          ),
                          items: FertilizerRecommendationService.cropTypes
                              .map(
                                (crop) => DropdownMenuItem(
                                  value: crop,
                                  child: Text(crop),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            setState(() => _selectedCropType = value);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // NPK Values
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _nController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: tr('Nitrogen (N)'),
                            hintText: '0-140',
                            border: OutlineInputBorder(),
                            suffixText: 'kg/ha',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _pController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: tr('Phosphorus (P)'),
                            hintText: '5-145',
                            border: OutlineInputBorder(),
                            suffixText: 'kg/ha',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _kController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: tr('Potassium (K)'),
                            hintText: '5-205',
                            border: OutlineInputBorder(),
                            suffixText: 'kg/ha',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Get Recommendation Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading
                          ? null
                          : _getFertilizerRecommendation,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                      child: _isLoading
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(
                                  Colors.white,
                                ),
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.biotech),
                                const SizedBox(width: 8),
                                Text(
                                  tr('Get ML Recommendation'),
                                  style: TextStyle(fontSize: 16),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Result Display
          if (_result != null) ...[
            const SizedBox(height: 20),
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Recommended Fertilizer'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.green[700]!, Colors.green[500]!],
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.science, color: Colors.white, size: 40),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _result!.recommendedFertilizer.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  'NPK: ${_result!.npkRatio}',
                                  style: TextStyle(color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () => _showResultDialog(_result!),
                            child: Text(tr('Details')),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCalculatorTab() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calculate, size: 80, color: Colors.blue),
            const SizedBox(height: 24),
            Text(
              tr('Fertilizer Calculator'),
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              tr('Calculate exact fertilizer requirements'),
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FertilizerCalculatorScreen(),
                  ),
                );
              },
              icon: Icon(Icons.open_in_new),
              label: Text(tr('Open Calculator')),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrganicTab() {
    return RefreshIndicator(
      onRefresh: _fetchOrganicOptions,
      child: _isLoadingOrganicData
          ? Center(child: CircularProgressIndicator())
          : _organicOptions.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.eco, size: 64, color: Colors.green[300]),
                    const SizedBox(height: 16),
                    Text(
                      tr('No organic options available'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr('Pull down to refresh'),
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: Colors.green[50],
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.eco, color: Colors.green, size: 28),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                tr('Natural and eco-friendly alternatives'),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Icon(Icons.auto_awesome, color: Colors.green),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tr('Real-time organic recommendations'),
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ..._organicOptions.map((option) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ExpansionTile(
                      leading: Icon(Icons.eco_outlined, color: Colors.green),
                      title: Text(
                        option['name'] ?? '',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        option['description'] ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (option['benefits'] != null) ...[
                                Text(
                                  tr('Benefits'),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ...(option['benefits'] as List).map(
                                  (benefit) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text('• $benefit'),
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              if (option['applicationRate'] != null) ...[
                                Row(
                                  children: [
                                    Icon(
                                      Icons.scale,
                                      size: 16,
                                      color: Colors.grey[600],
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${tr("Application Rate")}: ${option['applicationRate']}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                              ],
                              if (option['bestFor'] != null) ...[
                                Row(
                                  children: [
                                    Icon(
                                      Icons.agriculture,
                                      size: 16,
                                      color: Colors.grey[600],
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${tr("Best For")}: ${option['bestFor']}',
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                              ],
                              if (option['cost'] != null) ...[
                                Row(
                                  children: [
                                    Icon(
                                      Icons.currency_rupee,
                                      size: 16,
                                      color: Colors.grey[600],
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${tr("Cost")}: ${option['cost']}',
                                      style: TextStyle(
                                        color: Colors.green[700],
                                        fontWeight: FontWeight.bold,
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
                  );
                }),
              ],
            ),
    );
  }

  Widget _buildGuideTab() {
    return RefreshIndicator(
      onRefresh: _fetchApplicationGuidance,
      child: _isLoadingGuidanceData
          ? Center(child: CircularProgressIndicator())
          : _applicationGuidance == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.info_outline, size: 64, color: Colors.blue[300]),
                    const SizedBox(height: 16),
                    Text(
                      tr('No guidance available'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr('Pull down to refresh'),
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Current Weather Advice
                if (_applicationGuidance!['currentAdvice'] != null)
                  Card(
                    color: Colors.blue[50],
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.wb_sunny, color: Colors.blue),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  tr('Current Conditions'),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              Icon(Icons.auto_awesome, color: Colors.blue),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _applicationGuidance!['currentAdvice'],
                            style: TextStyle(fontSize: 14, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),

                // Timing Recommendations
                if (_applicationGuidance!['timingRecommendations'] != null) ...[
                  Text(
                    tr('Timing Recommendations'),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ...(_applicationGuidance!['timingRecommendations'] as List)
                      .map(
                        (timing) => Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.purple.withValues(
                                alpha: 0.2,
                              ),
                              child: Icon(Icons.schedule, color: Colors.purple),
                            ),
                            title: Text(
                              timing['stage'] ?? '',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(timing['description'] ?? ''),
                                if (timing['bestTime'] != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    '⏰ ${timing['bestTime']}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w500,
                                      color: Colors.purple[700],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                  const SizedBox(height: 16),
                ],

                // Application Methods
                if (_applicationGuidance!['methods'] != null) ...[
                  Text(
                    tr('Application Methods'),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ...(_applicationGuidance!['methods'] as List).map(
                    (method) => Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.green.withValues(alpha: 0.2),
                          child: Icon(Icons.agriculture, color: Colors.green),
                        ),
                        title: Text(
                          method['name'] ?? '',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(method['description'] ?? ''),
                            if (method['suitableFor'] != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                '✅ ${method['suitableFor']}',
                                style: TextStyle(
                                  fontStyle: FontStyle.italic,
                                  color: Colors.green[700],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Safety Tips
                if (_applicationGuidance!['safetyTips'] != null)
                  Card(
                    color: Colors.red[50],
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.warning, color: Colors.red),
                              const SizedBox(width: 12),
                              Text(
                                tr('Safety Precautions'),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ...(_applicationGuidance!['safetyTips'] as List).map(
                            (tip) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text('• $tip'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Seasonal Tips
                if (_applicationGuidance!['seasonalTips'] != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    color: Colors.orange[50],
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.tips_and_updates,
                                color: Colors.orange,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                tr('Seasonal Tips'),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(_applicationGuidance!['seasonalTips']),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
