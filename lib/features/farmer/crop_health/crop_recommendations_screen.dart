// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '/services/translation/translation_mixin.dart';
import '/services/ml/crop_recommendation_service.dart';
import '/services/ai/gemini_service.dart';
import '/services/config.dart';
import '/features/farmer/chatbot/services/location_weather_service.dart';
import 'dart:developer' as developer;

class CropRecommendationsScreen extends StatefulWidget {
  const CropRecommendationsScreen({super.key});

  @override
  State<CropRecommendationsScreen> createState() =>
      _CropRecommendationsScreenState();
}

class _CropRecommendationsScreenState extends State<CropRecommendationsScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  late TabController _tabController;

  // ML Service
  final CropRecommendationService _mlService = CropRecommendationService();
  late final GeminiService _geminiService;
  final LocationWeatherService _weatherService = LocationWeatherService();

  // State
  bool _isLoading = false;
  bool _isOnline = true;
  CropRecommendationResult? _result;

  // Real-time data states
  List<Map<String, dynamic>> _seasonalCrops = [];
  List<Map<String, dynamic>> _marketData = [];
  bool _isLoadingSeasonalData = false;
  bool _isLoadingMarketData = false;
  String? _currentSeason;
  String? _userLocation;

  // Form controllers for ML inputs
  final TextEditingController _nController = TextEditingController();
  final TextEditingController _pController = TextEditingController();
  final TextEditingController _kController = TextEditingController();
  final TextEditingController _tempController = TextEditingController();
  final TextEditingController _humidityController = TextEditingController();
  final TextEditingController _phController = TextEditingController();
  final TextEditingController _rainfallController = TextEditingController();
  String? _selectedSoilType;

  // Weather data state
  bool _isLoadingWeather = false;
  String? _weatherLocation;
  bool _weatherDataFetched = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    // Initialize with auto-fallback to best available Gemini model
    _geminiService = GeminiService(AppConfig.genAiApiKey);
    _preloadCropRecommendationsTranslations();
    _checkConnectivity();
    _fetchWeatherData(); // Auto-fetch weather data
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nController.dispose();
    _pController.dispose();
    _kController.dispose();
    _tempController.dispose();
    _humidityController.dispose();
    _phController.dispose();
    _rainfallController.dispose();
    super.dispose();
  }

  Future<void> _checkConnectivity() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    setState(() {
      _isOnline = !connectivityResult.contains(ConnectivityResult.none);
    });

    if (_isOnline) {
      _determineCurrentSeason();
      _fetchSeasonalCrops();
      _fetchMarketData();
    }
  }

  void _determineCurrentSeason() {
    final month = DateTime.now().month;
    if (month >= 6 && month <= 10) {
      _currentSeason = 'Kharif'; // Monsoon
    } else if (month >= 11 || month <= 3) {
      _currentSeason = 'Rabi'; // Winter
    } else {
      _currentSeason = 'Zaid'; // Summer
    }
    developer.log('📅 Current season: $_currentSeason');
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

          // Auto-fill rainfall (convert from weather condition)
          // Approximate rainfall based on weather condition
          final condition =
              weatherData['condition']?.toString().toLowerCase() ?? '';
          if (condition.contains('rain') || condition.contains('drizzle')) {
            _rainfallController.text = '150'; // Moderate rainfall
          } else if (condition.contains('thunder') ||
              condition.contains('storm')) {
            _rainfallController.text = '250'; // Heavy rainfall
          } else if (condition.contains('cloud')) {
            _rainfallController.text = '50'; // Light rainfall expected
          } else {
            _rainfallController.text = '20'; // Minimal rainfall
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

  Future<void> _fetchSeasonalCrops() async {
    if (!_isOnline) return;

    setState(() => _isLoadingSeasonalData = true);

    try {
      // Fetch weather data but don't fail if it's not available
      Map<String, dynamic>? weatherData;
      try {
        weatherData = await _weatherService.getCurrentWeather();
      } catch (weatherError) {
        developer.log(
          '⚠️ Weather API failed for seasonal crops: $weatherError',
        );
        weatherData = null;
      }

      _userLocation =
          weatherData?['location'] ?? _weatherLocation ?? 'Karnataka';

      final prompt =
          '''You are an agricultural expert. Analyze the current season and provide crop recommendations.

Current Information:
- Season: $_currentSeason
- Location: $_userLocation
- Month: ${DateTime.now().month}
- Weather: ${weatherData?['condition'] ?? 'Normal'}
- Temperature: ${weatherData?['temperature'] ?? (_tempController.text.isNotEmpty ? _tempController.text : '25')}°C
- Humidity: ${weatherData?['humidity'] ?? (_humidityController.text.isNotEmpty ? _humidityController.text : '70')}%

Provide top 5-6 crops best suited for this season in JSON format.

CRITICAL FORMATTING RULES:
1. Use emojis ONLY - NO asterisks, NO markdown, NO bold formatting
2. Write descriptions in plain friendly text with emojis
3. NEVER use ** or * symbols anywhere in the response
4. Keep language simple and conversational

Good example:
"description": "🌾 Best monsoon crop with high yield potential. Grows well in flooded conditions 💧"

Bad example (DO NOT DO THIS):
"description": "**Best** monsoon crop"

JSON format:
[
  {
    "name": "Rice",
    "season": "Kharif",
    "duration": "120-150 days",
    "profitability": "High",
    "waterRequirement": "High",
    "marketDemand": "High",
    "description": "🌾 Best monsoon crop with high yield potential. Grows well in flooded conditions 💧",
    "minTemp": 20,
    "maxTemp": 35
  }
]

Return ONLY valid JSON array with plain text and emojis. NO markdown symbols.''';

      developer.log('🔄 Sending request to Gemini AI for seasonal crops...');
      final response = await _geminiService.textReply(prompt);
      developer.log(
        '📥 Gemini AI response received (${response.length} chars)',
      );

      final jsonMatch = RegExp(r'\[\s*\{[\s\S]*\}\s*\]').firstMatch(response);

      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        developer.log('✅ JSON extracted, parsing...');
        final List<dynamic> crops = json.decode(jsonStr);
        setState(() {
          _seasonalCrops = crops.cast<Map<String, dynamic>>();
          _isLoadingSeasonalData = false;
        });
        developer.log(
          '✅ Fetched ${_seasonalCrops.length} seasonal crops successfully',
        );
      } else {
        developer.log('❌ No valid JSON found in response');
        developer.log(
          'Response preview: ${response.substring(0, response.length > 200 ? 200 : response.length)}...',
        );
        throw Exception('Invalid JSON response - no array found');
      }
    } catch (e) {
      developer.log('❌ Error fetching seasonal crops: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to load seasonal crops: ${e.toString().length > 50 ? e.toString().substring(0, 50) : e.toString()}',
            ),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: _fetchSeasonalCrops,
            ),
          ),
        );
      }
      setState(() => _isLoadingSeasonalData = false);
    }
  }

  Future<void> _fetchMarketData() async {
    if (!_isOnline) return;

    setState(() => _isLoadingMarketData = true);

    try {
      // Fetch weather data but don't fail if it's not available
      Map<String, dynamic>? weatherData;
      try {
        weatherData = await _weatherService.getCurrentWeather();
      } catch (weatherError) {
        developer.log('⚠️ Weather API failed for market data: $weatherError');
        weatherData = null;
      }

      final location = weatherData?['location'] ?? _weatherLocation ?? 'India';
      final season = _currentSeason ?? _getCurrentSeason();

      final prompt =
          '''You are a market analyst. Provide real-time market analysis for major crops.

Current Context:
- Location: $location
- Season: $season
- Month: ${DateTime.now().month}
- Weather: ${weatherData?['condition'] ?? 'Normal'}

CRITICAL FORMATTING RULES:
1. Use emojis ONLY - NO asterisks, NO markdown, NO bold formatting
2. Write marketSentiment in plain conversational text with emojis
3. NEVER use ** or * symbols anywhere in the response
4. Keep market analysis simple and easy to understand

Good example:
"marketSentiment": "📈 Bullish due to strong export demand and festive season buying. Prices expected to remain stable 🌾"

Bad example (DO NOT DO THIS):
"marketSentiment": "**Bullish** due to strong demand"

JSON format:
[
  {
    "crop": "Rice",
    "currentPrice": 2500,
    "unit": "per quintal",
    "demand": "High",
    "priceChange": "+150",
    "trend": "up",
    "marketSentiment": "📈 Bullish due to strong export demand and festive season buying. Prices expected to remain stable 🌾",
    "mspAvailable": true,
    "mspPrice": 2203,
    "exportPotential": "High"
  }
]

Return ONLY valid JSON array with plain text and emojis. NO markdown symbols. Use current market conditions and provide realistic INR prices.''';

      developer.log('🔄 Sending request to Gemini AI for market data...');
      final response = await _geminiService.textReply(prompt);
      developer.log(
        '📥 Gemini AI response received (${response.length} chars)',
      );

      final jsonMatch = RegExp(r'\[\s*\{[\s\S]*\}\s*\]').firstMatch(response);

      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        developer.log('✅ JSON extracted, parsing...');
        final List<dynamic> markets = json.decode(jsonStr);
        setState(() {
          _marketData = markets.cast<Map<String, dynamic>>();
          _isLoadingMarketData = false;
        });
        developer.log(
          '✅ Fetched ${_marketData.length} market data entries successfully',
        );
      } else {
        developer.log('❌ No valid JSON found in response');
        developer.log(
          'Response preview: ${response.substring(0, response.length > 200 ? 200 : response.length)}...',
        );
        throw Exception('Invalid JSON response - no array found');
      }
    } catch (e) {
      developer.log('❌ Error fetching market data: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to load market data: ${e.toString().length > 50 ? e.toString().substring(0, 50) : e.toString()}',
            ),
            action: SnackBarAction(label: 'Retry', onPressed: _fetchMarketData),
          ),
        );
      }
      setState(() => _isLoadingMarketData = false);
    }
  }

  Future<void> _getCropRecommendation() async {
    // Validate inputs
    if (_nController.text.isEmpty ||
        _pController.text.isEmpty ||
        _kController.text.isEmpty ||
        _tempController.text.isEmpty ||
        _humidityController.text.isEmpty ||
        _phController.text.isEmpty ||
        _rainfallController.text.isEmpty ||
        _selectedSoilType == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('Please fill all fields'))));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final result = await _mlService.getCropRecommendation(
        nitrogen: double.parse(_nController.text),
        phosphorus: double.parse(_pController.text),
        potassium: double.parse(_kController.text),
        temperature: double.parse(_tempController.text),
        humidity: double.parse(_humidityController.text),
        ph: double.parse(_phController.text),
        rainfall: double.parse(_rainfallController.text),
        useOnlineMode: _isOnline,
      );

      setState(() {
        _result = result;
        _isLoading = false;
      });

      _showResultDialog(result);
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _showResultDialog(CropRecommendationResult result) {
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
                    Icon(Icons.auto_awesome, color: Colors.green, size: 32),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tr('Recommended Crop'),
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
                        result.recommendedCrop.toUpperCase(),
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.verified, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            '${(result.confidence * 100).toStringAsFixed(1)}% ${tr('Confidence')}',
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Detailed Analysis (Online Mode)
                if (result.detailedAnalysis != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    tr('Crop Details'),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                    Icons.science,
                    tr('Scientific Name'),
                    result.detailedAnalysis!.scientificName,
                  ),
                  _buildDetailRow(
                    Icons.wb_sunny,
                    tr('Best Season'),
                    result.detailedAnalysis!.bestSeason,
                  ),
                  _buildDetailRow(
                    Icons.schedule,
                    tr('Duration'),
                    result.detailedAnalysis!.duration,
                  ),
                  _buildDetailRow(
                    Icons.water_drop,
                    tr('Water Requirement'),
                    result.detailedAnalysis!.waterRequirement,
                  ),
                  _buildDetailRow(
                    Icons.agriculture,
                    tr('Expected Yield'),
                    result.detailedAnalysis!.expectedYield,
                  ),
                  _buildDetailRow(
                    Icons.trending_up,
                    tr('Market Demand'),
                    result.detailedAnalysis!.marketDemand,
                  ),
                  _buildDetailRow(
                    Icons.attach_money,
                    tr('Profit Potential'),
                    result.detailedAnalysis!.profitPotential,
                  ),
                ],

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

                // Alternative Crops
                const SizedBox(height: 16),
                Text(
                  tr('Alternative Crops'),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: result.alternativeCrops
                      .map(
                        (crop) => Chip(
                          label: Text(crop),
                          avatar: Icon(Icons.agriculture, size: 16),
                        ),
                      )
                      .toList(),
                ),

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

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '$label: ',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(value, style: TextStyle(color: Colors.grey[700])),
          ),
        ],
      ),
    );
  }

  void _preloadCropRecommendationsTranslations() {
    preloadTranslations([
      // Screen title & main tabs
      'Crop Recommendations',
      'Smart Crop Selection',
      'What to Grow',
      'Best Crops',
      'AI Suggestions',
      'AI-Based Suggestions',
      'Crop Advisor',
      'Seasonal Crops',
      'Season-wise Crops',
      'Best for Season',
      'Current Season',
      'Market Analysis',
      'Price Trends',
      'Demand Analysis',
      'Profit Potential',
      'Crop Calendar',
      'Planting Schedule',
      'Timing Guide',
      'Cultivation Timeline',

      // Tab 1: AI Suggestions
      'Get personalized crop recommendations',
      'Based on your location, soil, and climate',
      'Your Location',
      'Select location',
      'Soil Type',
      'Choose soil type',
      'Select soil type',
      'Black Soil',
      'Red Soil',
      'Alluvial Soil',
      'Laterite Soil',
      'Sandy Soil',
      'Clay Soil',
      'Loamy Soil',
      'Clayey Soil',
      'Available Water',
      'Irrigation availability',
      'Abundant',
      'Moderate',
      'Limited',
      'Rainfed Only',
      'Get Suggestions',
      'Generate AI Suggestions',
      'Analyze Now',

      // Crop cards
      'High Profit Potential',
      'Good Market Demand',
      'Low Water Requirement',
      'Suitable for Soil Type',
      'Expected Yield',
      'quintal per acre',
      'Market Price',
      'per quintal',
      'Profit Margin',
      'Duration',
      'days to harvest',
      'View Details',
      'Learn More',

      // Tab 2: Seasonal Crops
      'Recommended crops for current season',
      'Optimize your farming calendar',
      'Kharif Season',
      'Monsoon crops (June-October)',
      'Rabi Season',
      'Winter crops (October-March)',
      'Zaid Season',
      'Summer crops (March-June)',
      'Rice',
      'Best suited for monsoon season',
      'Wheat',
      'Winter crop with high demand',
      'Maize',
      'Versatile crop for all seasons',
      'Cotton',
      'Cash crop with good returns',
      'Sugarcane',
      'Long duration crop',
      'Pulses',
      'Nutritious and profitable',
      'Vegetables',
      'Short duration, quick returns',
      'Oilseeds',
      'Good market demand',

      // Tab 3: Market Analysis
      'Analyze market trends before planting',
      'Make informed decisions',
      'Current Prices',
      'Live market rates',
      'Price Forecast',
      'Expected prices in 3-6 months',
      'Demand Trends',
      'Market demand analysis',
      'High Demand',
      'Medium Demand',
      'Low Demand',
      'Export Potential',
      'International market opportunities',
      'MSP Information',
      'Minimum Support Price',
      'Government procurement',

      // Tab 4: Crop Calendar
      'Plan your farming activities',
      'Month-wise cultivation guide',
      'January - February',
      'Harvesting Rabi crops',
      'March - May',
      'Summer cultivation',
      'June - September',
      'Kharif sowing and management',
      'October - December',
      'Rabi sowing season',
      'Sowing',
      'Transplanting',
      'Fertilizer Application',
      'Irrigation',
      'Pest Control',
      'Harvesting',

      // Common terms
      'Recommended',
      'Not Recommended',
      'Best Choice',
      'Alternative Option',
      'Risk Level',
      'Low Risk',
      'Medium Risk',
      'High Risk',

      // ML Model specific
      'AI-Powered Crop Recommendations',
      '🌐 Online: Best results with AI insights',
      '📴 Offline: Basic recommendations available',
      'Soil & Climate Parameters',

      // Real-time data translations
      'Fetching seasonal crop data...',
      'Connect to internet for real-time seasonal data',
      'Connect to internet for real-time market data',
      'Retry',
      'Current Season: ',
      'Location: ',
      '🌐 Real-time AI recommendations',
      'No seasonal data available',
      'Live Market Analysis',
      '🌐 Real-time prices & trends',
      'No market data available',
      'Fetching market analysis...',
      'Enter your field data for accurate crop recommendation',
      'Weather data auto-filled from: ',
      'Weather data auto-filled. Enter NPK values and soil details.',
      'Refresh',
      'Temperature (Auto-filled)',
      'Humidity (Auto-filled)',
      'Rainfall (Auto-filled)',
      'Unable to fetch weather data. Please enter manually.',
      'Retry',
      'Nitrogen (N)',
      'Phosphorus (P)',
      'Potassium (K)',
      'Temperature',
      'Humidity',
      'Soil pH',
      'Rainfall',
      'Get ML Recommendation',
      'Recommended Crop',
      'Confidence',
      'Details',
      'Please fill all fields',
      'Close',
      'AI Insights',
      'Crop Details',
      'Scientific Name',
      'Best Season',
      'Water Requirement',
      'Market Demand',
      'Profit Potential',
      'Alternative Crops',

      // Real-time data translations
      'Fetching seasonal crop data...',
      'Connect to internet for real-time seasonal data',
      'Connect to internet for real-time market data',
      'Retry',
      'Current Season',
      '🌐 Real-time AI recommendations',
      'No seasonal data available',
      'Live Market Analysis',
      '🌐 Real-time prices & trends',
      'No market data available',
      'Fetching market analysis...',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('🌾 Crop Recommendations')),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: [
            Tab(icon: Icon(Icons.auto_awesome), text: tr('AI Suggestions')),
            Tab(icon: Icon(Icons.wb_sunny), text: tr('Seasonal Crops')),
            Tab(icon: Icon(Icons.trending_up), text: tr('Market Analysis')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildSuggestionsTab(),
          _buildSeasonalTab(),
          _buildMarketTab(),
        ],
      ),
    );
  }

  Widget _buildSuggestionsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // AI-Powered Crop Recommendation Info Card
          Card(
            color: Colors.green[50],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome, color: Colors.green, size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('AI-Powered Crop Recommendations'),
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

          // Weather Data Status Banner
          if (_weatherDataFetched)
            Card(
              color: Colors.blue[50],
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.cloud_done, color: Colors.blue, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tr('Weather data auto-filled from: $_weatherLocation'),
                        style: TextStyle(fontSize: 13, color: Colors.blue[900]),
                      ),
                    ),
                    TextButton(
                      onPressed: _fetchWeatherData,
                      child: Text(tr('Refresh')),
                    ),
                  ],
                ),
              ),
            ),
          if (_weatherDataFetched) const SizedBox(height: 12),

          // Input Form Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Soil & Climate Parameters'),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr(
                      'Weather data auto-filled. Enter NPK values and soil details.',
                    ),
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 20),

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
                  const SizedBox(height: 16),

                  // Temperature & Humidity (Auto-filled)
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _tempController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: tr('Temperature (Auto-filled)'),
                            hintText: '8-43',
                            border: OutlineInputBorder(),
                            suffixText: '°C',
                            prefixIcon: Icon(Icons.thermostat),
                            filled: true,
                            fillColor: Colors.blue[50],
                          ),
                          readOnly: _isLoadingWeather,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _humidityController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: tr('Humidity (Auto-filled)'),
                            hintText: '14-100',
                            border: OutlineInputBorder(),
                            suffixText: '%',
                            prefixIcon: Icon(Icons.water_drop),
                            filled: true,
                            fillColor: Colors.blue[50],
                          ),
                          readOnly: _isLoadingWeather,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // pH & Rainfall
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _phController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: tr('Soil pH'),
                            hintText: '3.5-9.9',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.science),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _rainfallController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: tr('Rainfall (Auto-filled)'),
                            hintText: '20-300',
                            border: OutlineInputBorder(),
                            suffixText: 'mm',
                            prefixIcon: Icon(Icons.cloud),
                            filled: true,
                            fillColor: Colors.blue[50],
                          ),
                          readOnly: _isLoadingWeather,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Soil Type Dropdown
                  DropdownButtonFormField<String>(
                    initialValue: _selectedSoilType,
                    decoration: InputDecoration(
                      labelText: tr('Soil Type'),
                      hintText: tr('Select soil type'),
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.terrain),
                    ),
                    items:
                        [
                              'Black Soil',
                              'Red Soil',
                              'Alluvial Soil',
                              'Laterite Soil',
                              'Sandy Soil',
                              'Clay Soil',
                              'Loamy Soil',
                              'Clayey Soil',
                            ]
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
                  const SizedBox(height: 20),

                  // Get Recommendation Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _getCropRecommendation,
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
                                Icon(Icons.auto_awesome),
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
                      tr('Recommended Crop'),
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
                          Icon(
                            Icons.agriculture,
                            color: Colors.white,
                            size: 40,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _result!.recommendedCrop.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  '${(_result!.confidence * 100).toStringAsFixed(1)}% ${tr('Confidence')}',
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

  Widget _buildSeasonalTab() {
    if (_isLoadingSeasonalData) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.green),
            const SizedBox(height: 16),
            Text(tr('Fetching seasonal crop data...')),
          ],
        ),
      );
    }

    if (!_isOnline) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wifi_off, size: 80, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              tr('Connect to internet for real-time seasonal data'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _checkConnectivity,
              child: Text(tr('Retry')),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchSeasonalCrops,
      child: ListView(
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
                      Icon(Icons.wb_sunny, color: Colors.orange, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('Current Season: $_currentSeason'),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              tr('Location: $_userLocation'),
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.cloud_circle, color: Colors.blue),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('🌐 Real-time AI recommendations'),
                    style: TextStyle(
                      color: Colors.green[700],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_seasonalCrops.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(tr('No seasonal data available')),
              ),
            )
          else
            ..._seasonalCrops.map(
              (crop) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.green[100],
                    child: Icon(Icons.grass, color: Colors.green),
                  ),
                  title: Text(
                    crop['name'] ?? 'Unknown Crop',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${crop['duration']} • ${crop['marketDemand']} demand',
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInfoRow(
                            Icons.schedule,
                            'Duration',
                            crop['duration'] ?? 'N/A',
                          ),
                          _buildInfoRow(
                            Icons.trending_up,
                            'Profitability',
                            crop['profitability'] ?? 'N/A',
                          ),
                          _buildInfoRow(
                            Icons.water_drop,
                            'Water Need',
                            crop['waterRequirement'] ?? 'N/A',
                          ),
                          _buildInfoRow(
                            Icons.store,
                            'Market Demand',
                            crop['marketDemand'] ?? 'N/A',
                          ),
                          _buildInfoRow(
                            Icons.thermostat,
                            'Temp Range',
                            '${crop['minTemp']}-${crop['maxTemp']}°C',
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.blue[50],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              crop['description'] ?? 'No description',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Text('$label: ', style: TextStyle(fontWeight: FontWeight.w600)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildMarketTab() {
    if (_isLoadingMarketData) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.green),
            const SizedBox(height: 16),
            Text(tr('Fetching market analysis...')),
          ],
        ),
      );
    }

    if (!_isOnline) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wifi_off, size: 80, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              tr('Connect to internet for real-time market data'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _checkConnectivity,
              child: Text(tr('Retry')),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchMarketData,
      child: ListView(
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
                      Icon(Icons.trending_up, color: Colors.green, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          tr('Live Market Analysis'),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Icon(Icons.update, color: Colors.green),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('🌐 Real-time prices & trends'),
                    style: TextStyle(
                      color: Colors.green[700],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_marketData.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(tr('No market data available')),
              ),
            )
          else
            ..._marketData.map((market) {
              final demandColor = market['demand'] == 'High'
                  ? Colors.green
                  : market['demand'] == 'Medium'
                  ? Colors.orange
                  : Colors.red;
              final trendIcon = market['trend'] == 'up'
                  ? Icons.trending_up
                  : Icons.trending_down;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: demandColor.withValues(alpha: 0.2),
                    child: Icon(Icons.agriculture, color: demandColor),
                  ),
                  title: Text(
                    market['crop'] ?? 'Unknown',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Row(
                    children: [
                      Icon(trendIcon, size: 16, color: demandColor),
                      const SizedBox(width: 4),
                      Text('₹${market['currentPrice']} ${market['unit']}'),
                    ],
                  ),
                  trailing: Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: demandColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      market['demand'] ?? 'N/A',
                      style: TextStyle(
                        fontSize: 12,
                        color: demandColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Column(
                                children: [
                                  Text(
                                    '₹${market['currentPrice']}',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                    ),
                                  ),
                                  Text(
                                    'Current Price',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                              Column(
                                children: [
                                  Text(
                                    market['priceChange'] ?? 'N/A',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: demandColor,
                                    ),
                                  ),
                                  Text(
                                    'Change',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (market['mspAvailable'] == true) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.blue[50],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.shield,
                                    color: Colors.blue,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'MSP: ₹${market['mspPrice']}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          Text(
                            market['marketSentiment'] ?? 'No sentiment data',
                            style: TextStyle(fontSize: 13),
                          ),
                          const SizedBox(height: 8),
                          Chip(
                            label: Text('Export: ${market['exportPotential']}'),
                            avatar: Icon(Icons.flight_takeoff, size: 18),
                          ),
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
}
