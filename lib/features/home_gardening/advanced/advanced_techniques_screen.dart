import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/services/weather/weather_facade.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '/services/config.dart';
import 'models/plant_technique_data.dart';
import 'services/advanced_technique_ai_service.dart';
import '/services/translation/translation_mixin.dart';

/// Advanced Gardening Techniques Screen
/// Soil pH testing, hydroponics basics, vertical gardening layouts,
/// indoor grow lights, seed saving, and grafting techniques
/// NOW WITH: AI-powered plant-specific guidance, interactive troubleshooting,
/// success prediction, and personalized growing plans
class AdvancedTechniquesScreen extends StatefulWidget {
  const AdvancedTechniquesScreen({super.key});

  @override
  State<AdvancedTechniquesScreen> createState() =>
      _AdvancedTechniquesScreenState();
}

class _AdvancedTechniquesScreenState extends State<AdvancedTechniquesScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  late TabController _tabController;
  double? _currentTemp;
  double? _currentHumidity;
  String? _lightCondition;
  bool _isLoadingWeather = false;
  String? _aiSuggestion;
  bool _isLoadingAI = false;

  // NEW: Plant selection
  final List<PlantTechniqueData> _selectedPlants = [];
  PlantTechniqueData? _currentPlant;

  // NEW: AI assistance state
  final TextEditingController _questionController = TextEditingController();
  String? _aiAnswer;
  bool _isAnswering = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _fetchEnvironmentData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _fetchEnvironmentData() async {
    setState(() {
      _isLoadingWeather = true;
    });

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 5),
        ),
      );

      final weather = await WeatherFacade.fetch(
        lat: position.latitude,
        lon: position.longitude,
      );

      if (weather.hourly.isNotEmpty) {
        final tempC = weather.hourly.first.temperatureC;
        final temp = (tempC * 9 / 5) + 32; // Convert to F
        final humidity = weather.hourly.first.humidityPct;

        // Determine light condition based on time
        final hour = DateTime.now().hour;
        String lightCond;
        if (hour >= 6 && hour < 10) {
          lightCond = 'Morning Light';
        } else if (hour >= 10 && hour < 16) {
          lightCond = 'Strong Midday Sun';
        } else if (hour >= 16 && hour < 20) {
          lightCond = 'Evening Light';
        } else {
          lightCond = 'Night - Artificial Only';
        }

        setState(() {
          _currentTemp = temp;
          _currentHumidity = humidity;
          _lightCondition = lightCond;
          _isLoadingWeather = false;
        });

        // Fetch AI suggestions based on conditions
        _fetchAISuggestions(temp, humidity);
      }
    } catch (e) {
      setState(() {
        _isLoadingWeather = false;
      });
    }
  }

  Future<void> _fetchAISuggestions(double temp, double humidity) async {
    setState(() {
      _isLoadingAI = true;
    });

    try {
      final model = _createChatModel(AppConfig.genAiApiKey);

      // Load user's language preference
      final prefs = await SharedPreferences.getInstance();
      final userLanguage = prefs.getString('selected_language') ?? 'en';
      final languageNames = {
        'en': 'English',
        'hi': 'Hindi',
        'kn': 'Kannada',
        'te': 'Telugu',
        'ta': 'Tamil',
      };
      final userLanguageName = languageNames[userLanguage] ?? 'English';
      final languageInstruction = userLanguage != 'en'
          ? '\n\nIMPORTANT: Respond in $userLanguageName language only.\n'
          : '';

      final prompt =
          '''
Based on these current conditions, provide ONE advanced gardening tip:$languageInstruction
- Temperature: ${temp.toStringAsFixed(0)}°F
- Humidity: ${humidity.toStringAsFixed(0)}%
- Time: $_lightCondition

Focus on: hydroponics, pH management, vertical gardening, or indoor growing.
Keep response under 100 words, actionable and specific.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final suggestion =
          response.text ?? 'Check your growing conditions regularly.';

      setState(() {
        _aiSuggestion = suggestion;
        _isLoadingAI = false;
      });
    } catch (e) {
      setState(() {
        _aiSuggestion = 'AI suggestions temporarily unavailable.';
        _isLoadingAI = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildPlantSelector()),
          if (_currentTemp != null && _currentHumidity != null)
            SliverToBoxAdapter(child: _buildEnvironmentCard()),
          if (_currentPlant != null)
            SliverToBoxAdapter(child: _buildSuccessPredictor()),
          if (_aiSuggestion != null)
            SliverToBoxAdapter(child: _buildAISuggestionCard()),
          SliverToBoxAdapter(child: _buildTabBar()),
          SliverFillRemaining(
            child: TabBarView(
              controller: _tabController,
              children: [
                SoilPHTab(
                  currentTemp: _currentTemp,
                  currentHumidity: _currentHumidity,
                  selectedPlant: _currentPlant,
                ),
                HydroponicsTab(
                  currentTemp: _currentTemp,
                  currentHumidity: _currentHumidity,
                  selectedPlant: _currentPlant,
                ),
                VerticalGardeningTab(
                  lightCondition: _lightCondition,
                  selectedPlant: _currentPlant,
                ),
                AdvancedTipsTab(selectedPlant: _currentPlant),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _buildAIAssistantButton(),
    );
  }

  /// NEW: Plant Selector Widget
  Widget _buildPlantSelector() {
    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.eco, color: Color(0xFF5E35B1), size: 24),
                const SizedBox(width: 8),
                Text(
                  tr('🌱 Select Your Plant'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF5E35B1)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<PlantTechniqueData>(
                  isExpanded: true,
                  value: _currentPlant,
                  hint: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(tr('Choose a plant for AI-powered guidance')),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  borderRadius: BorderRadius.circular(8),
                  items: PlantDatabase.plants.map((plant) {
                    return DropdownMenuItem(
                      value: plant,
                      child: Row(
                        children: [
                          Text(
                            plant.emoji,
                            style: const TextStyle(fontSize: 20),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(plant.name)),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: plant.difficulty == 'Easy'
                                  ? Colors.green.withValues(alpha: 0.2)
                                  : plant.difficulty == 'Medium'
                                  ? Colors.orange.withValues(alpha: 0.2)
                                  : Colors.red.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              plant.difficulty,
                              style: TextStyle(
                                fontSize: 10,
                                color: plant.difficulty == 'Easy'
                                    ? Colors.green.shade800
                                    : plant.difficulty == 'Medium'
                                    ? Colors.orange.shade800
                                    : Colors.red.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (plant) {
                    setState(() {
                      _currentPlant = plant;
                      if (plant != null && !_selectedPlants.contains(plant)) {
                        _selectedPlants.add(plant);
                      }
                    });
                    _fetchPlantSpecificAI();
                  },
                ),
              ),
            ),
            if (_currentPlant != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF5E35B1).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _currentPlant!.emoji,
                          style: const TextStyle(fontSize: 24),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _currentPlant!.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                tr('pH: {range} • {days} days to harvest')
                                    .replaceAll(
                                      '{range}',
                                      _currentPlant!.phRange,
                                    )
                                    .replaceAll(
                                      '{days}',
                                      _currentPlant!.daysToHarvest.toString(),
                                    ),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (_currentPlant!.hydroponicCompatible)
                          _buildInfoChip('💧 Hydroponic', Colors.blue),
                        if (_currentPlant!.verticalCompatible)
                          _buildInfoChip('⬆️ Vertical', Colors.green),
                        _buildInfoChip(
                          _currentPlant!.difficulty,
                          _currentPlant!.difficulty == 'Easy'
                              ? Colors.green
                              : _currentPlant!.difficulty == 'Medium'
                              ? Colors.orange
                              : Colors.red,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: color.withValues(alpha: 0.8),
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  /// NEW: Success Predictor Widget
  Widget _buildSuccessPredictor() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.purple.withValues(alpha: 0.1),
              Colors.deepPurple.withValues(alpha: 0.05),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.trending_up, color: Colors.purple, size: 24),
                const SizedBox(width: 8),
                Text(
                  tr('📊 Success Prediction'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FutureBuilder<Map<String, dynamic>>(
              future: AdvancedTechniqueAIService.calculateSuccessProbability(
                plant: _currentPlant!,
                technique: _getTechniqueFromTab(),
                temp: _currentTemp ?? 70,
                humidity: _currentHumidity ?? 50,
                userExperience: 'Intermediate',
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  );
                }

                final data =
                    snapshot.data ??
                    {
                      'successRate': 70,
                      'confidence': 'Medium',
                      'keyFactors': 'Loading...',
                      'recommendation': 'Analyzing conditions...',
                    };

                final successRate = data['successRate'] as int;
                final color = successRate >= 75
                    ? Colors.green
                    : successRate >= 50
                    ? Colors.orange
                    : Colors.red;

                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: LinearProgressIndicator(
                            value: successRate / 100,
                            backgroundColor: Colors.grey[300],
                            color: color,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '$successRate%',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      data['recommendation'] as String,
                      style: const TextStyle(fontSize: 12, height: 1.4),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String _getTechniqueFromTab() {
    switch (_tabController.index) {
      case 0:
        return 'Soil pH Management';
      case 1:
        return 'Hydroponics';
      case 2:
        return 'Vertical Gardening';
      default:
        return 'Advanced Techniques';
    }
  }

  /// NEW: AI Assistant Floating Button
  Widget _buildAIAssistantButton() {
    return FloatingActionButton.extended(
      onPressed: () {
        _showAIAssistantDialog();
      },
      backgroundColor: const Color(0xFF5E35B1),
      icon: const Icon(Icons.psychology, color: Colors.white),
      label: Text(
        tr('Ask AI'),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  /// NEW: AI Assistant Dialog
  void _showAIAssistantDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.7,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF5E35B1),
                        const Color(0xFF311B92),
                      ],
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.psychology,
                        color: Colors.white,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('🤖 AI Gardening Assistant'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              tr('Ask anything about advanced techniques'),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),

                // Answer Display
                if (_aiAnswer != null)
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Card(
                        color: Colors.green.shade50,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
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
                                  Text(
                                    tr('AI Response:'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _aiAnswer!,
                                style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.question_answer,
                            size: 80,
                            color: Colors.grey[300],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            tr('Ask me anything!'),
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              tr(
                                'Examples:\n• How do I adjust pH for tomatoes?\n• Best hydroponic system for lettuce?\n• Troubleshoot blossom end rot',
                              ),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[500],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                if (_isAnswering)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(strokeWidth: 2),
                        const SizedBox(width: 12),
                        Text(tr('AI is thinking...')),
                      ],
                    ),
                  ),

                // Input Area
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 4,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _questionController,
                          maxLines: null,
                          decoration: InputDecoration(
                            hintText: tr('Type your question...'),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                          ),
                          onSubmitted: (_) => _askAIQuestion(setModalState),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FloatingActionButton(
                        onPressed: _isAnswering
                            ? null
                            : () => _askAIQuestion(setModalState),
                        backgroundColor: const Color(0xFF5E35B1),
                        child: const Icon(Icons.send, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _askAIQuestion(StateSetter setModalState) async {
    if (_questionController.text.trim().isEmpty) return;

    setModalState(() {
      _isAnswering = true;
      _aiAnswer = null;
    });

    try {
      final answer = await AdvancedTechniqueAIService.askQuestion(
        question: _questionController.text,
        technique: _getTechniqueFromTab(),
        plant: _currentPlant,
        temp: _currentTemp,
        humidity: _currentHumidity,
      );

      setModalState(() {
        _aiAnswer = answer;
        _isAnswering = false;
      });
    } catch (e) {
      setModalState(() {
        _aiAnswer = 'Error: Unable to get AI response. Please try again.';
        _isAnswering = false;
      });
    }
  }

  /// NEW: Fetch plant-specific AI suggestions
  Future<void> _fetchPlantSpecificAI() async {
    if (_currentPlant == null ||
        _currentTemp == null ||
        _currentHumidity == null) {
      return;
    }

    setState(() {
      _isLoadingAI = true;
      _aiSuggestion = null;
    });

    try {
      final technique = _getTechniqueFromTab();
      String suggestion = '';

      if (technique.contains('pH')) {
        suggestion = await AdvancedTechniqueAIService.getPlantPHAdvice(
          plant: _currentPlant!,
          currentTemp: _currentTemp!,
          currentHumidity: _currentHumidity!,
        );
      } else if (technique.contains('Hydroponics')) {
        suggestion = await AdvancedTechniqueAIService.getHydroponicGuide(
          plant: _currentPlant!,
          currentTemp: _currentTemp!,
          currentHumidity: _currentHumidity!,
        );
      } else if (technique.contains('Vertical')) {
        suggestion =
            await AdvancedTechniqueAIService.getVerticalGardeningAdvice(
              plant: _currentPlant!,
              lightCondition: _lightCondition ?? 'Unknown',
            );
      } else {
        // General advanced tip
        final model = _createChatModel(AppConfig.genAiApiKey);

        // Load user's language preference
        final prefs = await SharedPreferences.getInstance();
        final userLanguage = prefs.getString('selected_language') ?? 'en';
        final languageNames = {
          'en': 'English',
          'hi': 'Hindi',
          'kn': 'Kannada',
          'te': 'Telugu',
          'ta': 'Tamil',
        };
        final userLanguageName = languageNames[userLanguage] ?? 'English';
        final languageInstruction = userLanguage != 'en'
            ? '\n\nIMPORTANT: Respond in $userLanguageName language only.\n'
            : '';

        final prompt =
            '''
Provide ONE advanced gardening tip for ${_currentPlant!.emoji} ${_currentPlant!.name}.$languageInstruction
Current conditions: ${_currentTemp!.toStringAsFixed(0)}°F, ${_currentHumidity!.toStringAsFixed(0)}% humidity.
Focus on: ${_currentPlant!.aiPromptContext}
Keep under 100 words, actionable and specific.
''';
        final response = await model.generateContent([Content.text(prompt)]);
        suggestion =
            response.text ?? 'Monitor your ${_currentPlant!.name} regularly.';
      }

      setState(() {
        _aiSuggestion = suggestion;
        _isLoadingAI = false;
      });
    } catch (e) {
      setState(() {
        _aiSuggestion =
            'AI suggestions for ${_currentPlant!.name} temporarily unavailable.';
        _isLoadingAI = false;
      });
    }
  }

  Widget _buildEnvironmentCard() {
    if (_isLoadingWeather) {
      return Card(
        margin: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          child: const Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_currentTemp == null ||
        _currentHumidity == null ||
        _lightCondition == null) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF5E35B1).withValues(alpha: 0.1),
              const Color(0xFF311B92).withValues(alpha: 0.05),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.thermostat,
                  color: Color(0xFF5E35B1),
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  tr('🌡️ Current Growing Conditions'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildConditionItem(
                  '${_currentTemp!.toStringAsFixed(0)}°F',
                  tr('Temperature'),
                  Icons.thermostat_outlined,
                  Colors.orange,
                ),
                _buildConditionItem(
                  '${_currentHumidity!.toStringAsFixed(0)}%',
                  tr('Humidity'),
                  Icons.water_drop_outlined,
                  Colors.blue,
                ),
                _buildConditionItem(
                  _lightCondition!.split(' ').first,
                  _lightCondition!.contains('Night')
                      ? tr('Night')
                      : tr('Daylight'),
                  Icons.wb_sunny_outlined,
                  Colors.amber,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConditionItem(
    String value,
    String label,
    IconData icon,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
      ],
    );
  }

  Widget _buildAISuggestionCard() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.green.withValues(alpha: 0.1),
              Colors.teal.withValues(alpha: 0.05),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.psychology, color: Colors.green, size: 24),
                const SizedBox(width: 8),
                Text(
                  tr('🤖 AI-Powered Tip'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (_isLoadingAI)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _aiSuggestion!,
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 140,
      pinned: true,
      backgroundColor: const Color(0xFF5E35B1),
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          tr('Advanced Techniques'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [const Color(0xFF5E35B1), const Color(0xFF311B92)],
            ),
          ),
          child: const Center(
            child: Icon(Icons.science, size: 60, color: Colors.white30),
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        labelColor: const Color(0xFF5E35B1),
        unselectedLabelColor: Colors.grey,
        indicatorColor: const Color(0xFF5E35B1),
        tabs: [
          Tab(text: tr('Soil pH'), icon: const Icon(Icons.science)),
          Tab(text: tr('Hydroponics'), icon: const Icon(Icons.water_drop)),
          Tab(text: tr('Vertical'), icon: const Icon(Icons.vertical_align_top)),
          Tab(text: tr('More Tips'), icon: const Icon(Icons.lightbulb)),
        ],
      ),
    );
  }

  /// Create Gemini model with fallback priority
  GenerativeModel _createChatModel(String apiKey) {
    final modelPriority = [
      'gemini-2.0-flash-exp',
      'gemini-2.0-flash',
      'gemini-1.5-pro-latest',
      'gemini-1.5-pro',
      'gemini-1.5-flash-latest',
      'gemini-1.5-flash',
      'gemini-pro',
    ];

    // Try each model in priority order
    for (final modelName in modelPriority) {
      try {
        debugPrint('🤖 Attempting to use model: $modelName');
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
      } catch (e) {
        debugPrint('⚠️ Model $modelName not available: $e');
        // Continue to next model in priority list
      }
    }

    // Fallback to gemini-pro if all fail
    debugPrint('🔄 Using fallback model: gemini-pro');
    return GenerativeModel(
      model: 'gemini-pro',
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

// SOIL pH TAB
class SoilPHTab extends StatelessWidget {
  final double? currentTemp;
  final double? currentHumidity;
  final PlantTechniqueData? selectedPlant;

  const SoilPHTab({
    super.key,
    this.currentTemp,
    this.currentHumidity,
    this.selectedPlant,
  });

  String tr(String key) => AppTranslations().get(key);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Real-time pH recommendation based on temperature
        if (currentTemp != null && currentHumidity != null)
          Card(
            color: Colors.amber.shade50,
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.lightbulb,
                        color: Colors.amber,
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tr('💡 pH Testing Recommendation'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _getPHRecommendation(currentTemp!, currentHumidity!),
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ),

        // NEW: Plant-specific pH guidance with AI
        if (selectedPlant != null)
          Card(
            color: Colors.green.shade50,
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        selectedPlant!.emoji,
                        style: const TextStyle(fontSize: 24),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tr(
                            '{plant} pH Requirements',
                          ).replaceAll('{plant}', selectedPlant!.name),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tr('Ideal pH Range:'),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              selectedPlant!.phRange,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Divider(),
                        const SizedBox(height: 8),
                        if (currentTemp != null && currentHumidity != null)
                          FutureBuilder<String>(
                            future: AdvancedTechniqueAIService.getPlantPHAdvice(
                              plant: selectedPlant!,
                              currentTemp: currentTemp!,
                              currentHumidity: currentHumidity!,
                            ),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(8),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                );
                              }
                              return Text(
                                snapshot.data ?? 'Loading AI advice...',
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        size: 16,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          tr('Common Issues: {issues}').replaceAll(
                            '{issues}',
                            selectedPlant!.commonIssues.join(", "),
                          ),
                          style: const TextStyle(
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

        // pH scale visualization
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  tr('pH Scale'),
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Container(
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Colors.red,
                        Colors.orange,
                        Colors.yellow,
                        Colors.green,
                        Colors.blue,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: ['0', '3', '7', '10', '14']
                      .map(
                        (v) => Text(
                          v,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(tr('Acidic'), style: const TextStyle(fontSize: 12)),
                    Text(tr('Neutral'), style: const TextStyle(fontSize: 12)),
                    Text(tr('Alkaline'), style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        _buildInfoCard(
          tr('What is Soil pH?'),
          tr(
            'Soil pH measures acidity or alkalinity on a 0-14 scale. Most vegetables prefer 6.0-7.0 (slightly acidic to neutral).',
          ),
          Icons.science,
          Colors.blue,
        ),

        _buildInfoCard(
          tr('Why pH Matters'),
          tr(
            'pH affects nutrient availability. Wrong pH locks nutrients even if present, causing deficiencies.',
          ),
          Icons.warning_amber,
          Colors.orange,
        ),

        const SizedBox(height: 16),
        Text(
          tr('Ideal pH for Common Plants'),
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        _buildPlantPHCard('Tomatoes', '6.0-7.0', Colors.red),
        _buildPlantPHCard('Blueberries', '4.5-5.5', Colors.indigo),
        _buildPlantPHCard('Lettuce', '6.0-7.0', Colors.green),
        _buildPlantPHCard('Carrots', '5.5-7.0', Colors.orange),
        _buildPlantPHCard('Potatoes', '5.0-6.0', Colors.brown),

        const SizedBox(height: 16),
        Text(
          'How to Test Soil pH',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        _buildStepCard(
          '1. Get a Test Kit',
          'Buy digital meter or paper strips (\$10-30)',
        ),
        _buildStepCard('2. Collect Sample', 'Take soil from 4-6 inches deep'),
        _buildStepCard('3. Mix with Water', 'Follow kit instructions'),
        _buildStepCard('4. Read Results', 'Compare color or digital reading'),

        const SizedBox(height: 16),
        Text(
          'Adjusting pH',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        _buildAdjustmentCard('To Lower pH (Make More Acidic)', [
          'Add sulfur (slow acting)',
          'Use aluminum sulfate (fast)',
          'Mix in peat moss',
          'Apply acidic fertilizers',
        ], Colors.red),

        _buildAdjustmentCard('To Raise pH (Make More Alkaline)', [
          'Add lime (ground limestone)',
          'Use wood ash',
          'Mix in crushed eggshells',
          'Test regularly after adjustments',
        ], Colors.green),
      ],
    );
  }

  Widget _buildInfoCard(
    String title,
    String content,
    IconData icon,
    Color color,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.1),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(content, style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlantPHCard(String plant, String ph, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.2),
          child: Text(
            plant[0],
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(plant),
        trailing: Chip(
          label: Text(ph, style: const TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: color.withValues(alpha: 0.1),
        ),
      ),
    );
  }

  Widget _buildStepCard(String title, String content) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.check_circle, color: Colors.green),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(content),
      ),
    );
  }

  Widget _buildAdjustmentCard(String title, List<String> steps, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.science, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(fontWeight: FontWeight.bold, color: color),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...steps.map(
              (step) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• '),
                    Expanded(child: Text(step)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getPHRecommendation(double temp, double humidity) {
    if (temp > 85) {
      return '🌡️ High temperature (${temp.toStringAsFixed(0)}°F) can affect pH readings. Test soil in early morning for accuracy. Consider testing pH weekly in hot weather.';
    } else if (temp < 50) {
      return '❄️ Cool temperature (${temp.toStringAsFixed(0)}°F). Soil pH testing is less critical now, but good time to amend soil for spring. Lime works slower in cold weather.';
    } else if (humidity > 70) {
      return '💧 High humidity (${humidity.toStringAsFixed(0)}%). Excellent conditions for pH testing. Soil microbes are active, making pH adjustments more effective now.';
    } else {
      return '✅ Perfect conditions for pH testing! Temperature: ${temp.toStringAsFixed(0)}°F, Humidity: ${humidity.toStringAsFixed(0)}%. Test now for most accurate results.';
    }
  }
}

// HYDROPONICS TAB
class HydroponicsTab extends StatelessWidget {
  final double? currentTemp;
  final double? currentHumidity;
  final PlantTechniqueData? selectedPlant;

  const HydroponicsTab({
    super.key,
    this.currentTemp,
    this.currentHumidity,
    this.selectedPlant,
  });

  String tr(String key) => AppTranslations().get(key);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Real-time hydroponic conditions
        if (currentTemp != null && currentHumidity != null)
          Card(
            color: Colors.cyan.shade50,
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.thermostat,
                        color: Colors.cyan,
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        '🌊 Hydroponic Conditions Check',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _getHydroponicAdvice(currentTemp!, currentHumidity!),
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ),

        // NEW: Plant-specific hydroponic guide
        if (selectedPlant != null)
          Card(
            color: selectedPlant!.hydroponicCompatible
                ? Colors.cyan.shade50
                : Colors.red.shade50,
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        selectedPlant!.emoji,
                        style: const TextStyle(fontSize: 24),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${selectedPlant!.name} in Hydroponics',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      Icon(
                        selectedPlant!.hydroponicCompatible
                            ? Icons.check_circle
                            : Icons.cancel,
                        color: selectedPlant!.hydroponicCompatible
                            ? Colors.green
                            : Colors.red,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (selectedPlant!.hydroponicCompatible) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.cyan),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.water_drop,
                                color: Colors.cyan,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Systems: ${selectedPlant!.hydroponicSystem}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 16),
                          if (currentTemp != null && currentHumidity != null)
                            FutureBuilder<String>(
                              future:
                                  AdvancedTechniqueAIService.getHydroponicGuide(
                                    plant: selectedPlant!,
                                    currentTemp: currentTemp!,
                                    currentHumidity: currentHumidity!,
                                  ),
                              builder: (context, snapshot) {
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(8),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  );
                                }
                                return Text(
                                  snapshot.data ??
                                      'Loading hydroponic guide...',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule,
                          size: 16,
                          color: Colors.cyan,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Harvest in ~${selectedPlant!.daysToHarvest} days',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning, color: Colors.red),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${selectedPlant!.name} is not recommended for hydroponic systems. ${selectedPlant!.hydroponicSystem}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

        Card(
          color: Colors.blue[50],
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.water_drop, color: Colors.blue, size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Hydroponics',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Growing plants without soil, using nutrient-rich water',
                        style: TextStyle(color: Colors.grey[700]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),
        Text(
          'Benefits',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        _buildBenefitCard(
          'Faster Growth',
          '25-30% faster than soil',
          Icons.speed,
          Colors.green,
        ),
        _buildBenefitCard(
          'Less Water',
          'Uses 90% less water',
          Icons.water_drop,
          Colors.blue,
        ),
        _buildBenefitCard(
          'No Weeds',
          'Zero weed problems',
          Icons.block,
          Colors.orange,
        ),
        _buildBenefitCard(
          'Year-Round',
          'Grow indoors anytime',
          Icons.calendar_month,
          Colors.purple,
        ),

        const SizedBox(height: 16),
        Text(
          'Basic Systems',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        _buildSystemCard(
          'Deep Water Culture (DWC)',
          'Roots suspended in oxygenated nutrient solution. Best for beginners.',
          ['Lettuce', 'Basil', 'Mint'],
          Colors.blue,
        ),
        _buildSystemCard(
          'Nutrient Film Technique (NFT)',
          'Thin film of nutrient solution flows over roots. Popular for leafy greens.',
          ['Lettuce', 'Spinach', 'Herbs'],
          Colors.green,
        ),
        _buildSystemCard(
          'Ebb and Flow',
          'Periodically floods grow bed, then drains. Versatile system.',
          ['Tomatoes', 'Peppers', 'Cucumbers'],
          Colors.orange,
        ),

        const SizedBox(height: 16),
        Text(
          'Getting Started',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        _buildStarterCard(
          '1. Choose System',
          'Start with simple DWC kit (\$50-150)',
        ),
        _buildStarterCard(
          '2. Get Supplies',
          'Nutrients, pH tester, grow lights',
        ),
        _buildStarterCard('3. Start Easy Plants', 'Lettuce, basil, herbs'),
        _buildStarterCard('4. Monitor pH & EC', 'Keep pH 5.5-6.5, EC 1.2-2.0'),
        _buildStarterCard('5. Change Water', 'Replace every 2-3 weeks'),
      ],
    );
  }

  Widget _buildBenefitCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.1),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
      ),
    );
  }

  Widget _buildSystemCard(
    String name,
    String description,
    List<String> plants,
    Color color,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 8),
            Text(description),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              children: plants
                  .map(
                    (p) => Chip(
                      label: Text(p, style: const TextStyle(fontSize: 12)),
                      backgroundColor: color.withValues(alpha: 0.1),
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStarterCard(String title, String subtitle) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.check_circle_outline, color: Colors.blue),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
      ),
    );
  }

  String _getHydroponicAdvice(double temp, double humidity) {
    if (temp < 65) {
      return '❄️ Temperature too low (${temp.toStringAsFixed(0)}°F) for optimal hydroponic growth. Ideal range is 65-75°F. Consider adding water heater or moving system to warmer location.';
    } else if (temp > 75) {
      return '🌡️ Temperature high (${temp.toStringAsFixed(0)}°F). Warm water holds less oxygen. Increase aeration, ensure water chillers working. Monitor pH more frequently - changes faster in warm water.';
    } else if (humidity > 65) {
      return '💧 High humidity (${humidity.toStringAsFixed(0)}%). Perfect for leafy greens! Risk of fungal issues - ensure good air circulation. Check for algae growth in system.';
    } else if (humidity < 40) {
      return '🏜️ Low humidity (${humidity.toStringAsFixed(0)}%). Plants may transpire faster. Monitor water levels closely, may need to refill reservoir more often.';
    } else {
      return '✅ Excellent conditions! Temp: ${temp.toStringAsFixed(0)}°F, Humidity: ${humidity.toStringAsFixed(0)}%. Perfect for DWC and NFT systems. Maintain pH 5.5-6.5 and EC 1.2-2.0.';
    }
  }
}

// VERTICAL GARDENING TAB
class VerticalGardeningTab extends StatelessWidget {
  final String? lightCondition;
  final PlantTechniqueData? selectedPlant;

  const VerticalGardeningTab({
    super.key,
    this.lightCondition,
    this.selectedPlant,
  });

  String tr(String key) => AppTranslations().get(key);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: Colors.green[50],
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(
                  Icons.vertical_align_top,
                  color: Colors.green,
                  size: 48,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Vertical Gardening',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Grow upward to save space and increase yields',
                        style: TextStyle(color: Colors.grey[700]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // NEW: Plant-specific vertical gardening guide
        if (selectedPlant != null)
          Card(
            color: selectedPlant!.verticalCompatible
                ? Colors.green.shade50
                : Colors.orange.shade50,
            margin: const EdgeInsets.only(top: 16, bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        selectedPlant!.emoji,
                        style: const TextStyle(fontSize: 24),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${selectedPlant!.name} Vertical Growing',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      Icon(
                        selectedPlant!.verticalCompatible
                            ? Icons.check_circle
                            : Icons.info,
                        color: selectedPlant!.verticalCompatible
                            ? Colors.green
                            : Colors.orange,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (selectedPlant!.verticalCompatible) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.vertical_align_top,
                                color: Colors.green,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Method: ${selectedPlant!.verticalMethod}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.wb_sunny,
                                color: Colors.amber,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                selectedPlant!.lightRequirement,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                          const Divider(height: 16),
                          if (lightCondition != null)
                            FutureBuilder<String>(
                              future:
                                  AdvancedTechniqueAIService.getVerticalGardeningAdvice(
                                    plant: selectedPlant!,
                                    lightCondition: lightCondition!,
                                  ),
                              builder: (context, snapshot) {
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(8),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  );
                                }
                                return Text(
                                  snapshot.data ??
                                      'Loading vertical growing advice...',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info, color: Colors.orange),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${selectedPlant!.name} is not suitable for vertical gardening. Best grown at ground level.',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

        // Real-time light condition for vertical gardening
        if (lightCondition != null)
          Card(
            color: Colors.amber.shade50,
            margin: const EdgeInsets.only(top: 16, bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.wb_sunny, color: Colors.amber, size: 24),
                      const SizedBox(width: 8),
                      const Text(
                        '☀️ Current Light Conditions',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _getLightAdvice(lightCondition!),
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ),

        const SizedBox(height: 16),
        Text(
          'Why Go Vertical?',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        _buildReasonCard(
          'Save Space',
          '5-10x more plants in same area',
          Icons.space_bar,
        ),
        _buildReasonCard(
          'Better Air Flow',
          'Reduces disease problems',
          Icons.air,
        ),
        _buildReasonCard(
          'Easier Harvest',
          'No bending, cleaner produce',
          Icons.accessibility_new,
        ),
        _buildReasonCard(
          'Aesthetic',
          'Beautiful living walls',
          Icons.photo_camera,
        ),

        const SizedBox(height: 16),
        Text(
          'Vertical Methods',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        _buildMethodCard(
          'Trellises',
          'Simple support for vining plants',
          ['Tomatoes', 'Cucumbers', 'Peas', 'Beans'],
          'DIY with bamboo or buy ready-made',
        ),
        _buildMethodCard(
          'Tower Gardens',
          'Stackable planters or vertical columns',
          ['Strawberries', 'Herbs', 'Lettuce'],
          'Commercial systems or PVC DIY',
        ),
        _buildMethodCard(
          'Pocket Planters',
          'Fabric pockets hung on walls',
          ['Herbs', 'Flowers', 'Small greens'],
          'Great for balconies and patios',
        ),
        _buildMethodCard(
          'A-Frame Structures',
          'Freestanding double-sided growing',
          ['Lettuce', 'Strawberries', 'Herbs'],
          'Maximum space efficiency',
        ),

        const SizedBox(height: 16),
        Text(
          'Best Plants for Vertical Growing',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        _buildPlantCard('Vining: Tomatoes, Cucumbers, Peas, Beans'),
        _buildPlantCard('Climbing: Pole Beans, Melons, Squash'),
        _buildPlantCard('Compact: Lettuce, Herbs, Strawberries'),
        _buildPlantCard('Cascading: Cherry Tomatoes, Trailing Herbs'),
      ],
    );
  }

  Widget _buildReasonCard(String title, String subtitle, IconData icon) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: Colors.green, size: 28),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
      ),
    );
  }

  Widget _buildMethodCard(
    String name,
    String description,
    List<String> plants,
    String note,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(description, style: TextStyle(color: Colors.grey[700])),
            const SizedBox(height: 8),
            Text(
              'Best for: ${plants.join(", ")}',
              style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lightbulb_outline,
                    size: 16,
                    color: Colors.green,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(note, style: const TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlantCard(String text) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.check_circle, color: Colors.green),
        title: Text(text),
        dense: true,
      ),
    );
  }

  String _getLightAdvice(String lightCondition) {
    if (lightCondition.contains('Morning')) {
      return '🌅 Morning light detected! Perfect time for planting east-facing vertical gardens. Morning sun is gentler - ideal for lettuce, herbs, and strawberries. Consider positioning new vertical structures now.';
    } else if (lightCondition.contains('Midday')) {
      return '☀️ Strong midday sun! South-facing vertical gardens get maximum light now. Great for tomatoes, peppers, and cucumbers. Ensure proper watering - vertical gardens dry faster in intense sun.';
    } else if (lightCondition.contains('Evening')) {
      return '🌆 Evening light - west-facing walls still getting sun. Good time to check irrigation. Afternoon sun is intense - ensure heat-tolerant plants on west side. Consider shade cloth for delicate plants.';
    } else {
      return '🌙 Night time - rely on grow lights for vertical indoor gardens. LED strips work well for vertical systems. Position lights 6-12 inches from plants, run 12-16 hours/day.';
    }
  }
}

// ADVANCED TIPS TAB
class AdvancedTipsTab extends StatelessWidget {
  final PlantTechniqueData? selectedPlant;

  const AdvancedTipsTab({super.key, this.selectedPlant});

  String tr(String key) => AppTranslations().get(key);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // NEW: Plant-specific advanced tips
        if (selectedPlant != null)
          Card(
            color: Colors.purple.shade50,
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        selectedPlant!.emoji,
                        style: const TextStyle(fontSize: 24),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Advanced Tips for ${selectedPlant!.name}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildPlantInfoRow(
                    'Difficulty',
                    selectedPlant!.difficulty,
                    Icons.trending_up,
                  ),
                  _buildPlantInfoRow(
                    'Days to Harvest',
                    '${selectedPlant!.daysToHarvest} days',
                    Icons.calendar_today,
                  ),
                  _buildPlantInfoRow(
                    'Light Needs',
                    selectedPlant!.lightRequirement,
                    Icons.wb_sunny,
                  ),
                  _buildPlantInfoRow(
                    'Water Needs',
                    selectedPlant!.wateringNeeds,
                    Icons.water_drop,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.warning_amber,
                              color: Colors.orange,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Watch Out For:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ...selectedPlant!.commonIssues.map(
                          (issue) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.circle,
                                  size: 6,
                                  color: Colors.orange,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    issue,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () {
                      _showGrowingPlanDialog(context);
                    },
                    icon: const Icon(Icons.calendar_month),
                    label: const Text('Generate Growing Plan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5E35B1),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),

        _buildTipSection('Indoor Grow Lights', Icons.lightbulb, Colors.amber, [
          'Full spectrum LED lights best for vegetables',
          'Position 6-12 inches above plants',
          'Provide 12-16 hours light per day',
          'Red light for flowering, blue for vegetative',
          'Adjust height as plants grow',
        ]),
        _buildTipSection('Seed Saving', Icons.spa, Colors.brown, [
          'Save seeds from heirloom varieties only',
          'Allow fruits to fully ripen before harvesting seeds',
          'Dry seeds completely before storage',
          'Store in cool, dark, dry location',
          'Label with plant name and date',
          'Most seeds last 2-5 years',
        ]),
        _buildTipSection(
          'Grafting Techniques',
          Icons.merge_type,
          Colors.purple,
          [
            'Combine two plants for disease resistance',
            'Tomato grafting increases yields',
            'Best done in spring with seedlings',
            'Cleft, whip, and splice grafting methods',
            'Requires sterile tools and practice',
          ],
        ),
        _buildTipSection('Composting Science', Icons.recycling, Colors.green, [
          'Balance green (nitrogen) and brown (carbon) materials',
          'Maintain 30:1 carbon to nitrogen ratio',
          'Keep pile moist like wrung sponge',
          'Turn every 1-2 weeks for faster decomposition',
          'Ready compost smells earthy, not rotten',
          'Use as mulch or soil amendment',
        ]),
      ],
    );
  }

  Widget _buildTipSection(
    String title,
    IconData icon,
    Color color,
    List<String> tips,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...tips.map(
              (tip) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.arrow_right, color: color, size: 20),
                    const SizedBox(width: 8),
                    Expanded(child: Text(tip)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlantInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.purple),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
          ),
          Text(value, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  void _showGrowingPlanDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Text(selectedPlant!.emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 8),
            const Expanded(child: Text('Growing Plan')),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: FutureBuilder<String>(
            future: AdvancedTechniqueAIService.generateGrowingPlan(
              plant: selectedPlant!,
              technique: 'Advanced Techniques',
              planDurationDays: selectedPlant!.daysToHarvest + 14,
            ),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                );
              }
              return SingleChildScrollView(
                child: Text(
                  snapshot.data ?? 'Unable to generate plan.',
                  style: const TextStyle(fontSize: 14, height: 1.5),
                ),
              );
            },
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
}
