import 'package:flutter/material.dart';
import '/services/weather/weather_facade.dart';
import 'package:geolocator/geolocator.dart';
import 'resource_calculator_ai_service.dart';
import '/services/translation/translation_mixin.dart';

/// Resource Calculator Screen
/// Comprehensive calculators for soil, water, fertilizer amounts,
/// and garden bed planning with visual results + Budget Estimator
class ResourceCalculatorScreen extends StatefulWidget {
  const ResourceCalculatorScreen({super.key});

  @override
  State<ResourceCalculatorScreen> createState() =>
      _ResourceCalculatorScreenState();
}

class _ResourceCalculatorScreenState extends State<ResourceCalculatorScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildTabBar()),
          SliverFillRemaining(
            child: TabBarView(
              controller: _tabController,
              children: const [
                SoilCalculator(),
                WaterCalculator(),
                FertilizerCalculator(),
                GardenBedPlanner(),
                BudgetEstimator(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAIAssistant(context),
        backgroundColor: const Color(0xFF5E35B1),
        icon: const Icon(Icons.smart_toy),
        label: Text(tr('AI Assistant')),
      ),
    );
  }

  void _showAIAssistant(BuildContext context) {
    final calculatorNames = [
      tr('Soil Calculator'),
      tr('Water Calculator'),
      tr('Fertilizer Calculator'),
      tr('Garden Bed Planner'),
      tr('Budget Estimator'),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AIAssistantDialog(
        calculatorName: calculatorNames[_tabController.index],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 140,
      floating: false,
      pinned: true,
      backgroundColor: const Color(0xFF5E35B1),
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          tr('🧮 Resource Calculator'),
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
              colors: [Color(0xFF5E35B1), Color(0xFF4527A0)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                bottom: -30,
                child: Icon(
                  Icons.calculate,
                  size: 140,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
              Positioned(
                left: 16,
                bottom: 50,
                child: Text(
                  tr('Plan Your Garden Resources'),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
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
        labelColor: const Color(0xFF5E35B1),
        unselectedLabelColor: Colors.grey,
        indicatorColor: const Color(0xFF5E35B1),
        isScrollable: true,
        tabs: [
          Tab(icon: const Icon(Icons.terrain), text: tr('Soil')),
          Tab(icon: const Icon(Icons.water_drop), text: tr('Water')),
          Tab(icon: const Icon(Icons.science), text: tr('Fertilizer')),
          Tab(icon: const Icon(Icons.grid_4x4), text: tr('Bed Planner')),
          Tab(icon: const Icon(Icons.attach_money), text: tr('Budget')),
        ],
      ),
    );
  }
}

// SOIL CALCULATOR
class SoilCalculator extends StatefulWidget {
  const SoilCalculator({super.key});

  @override
  State<SoilCalculator> createState() => _SoilCalculatorState();
}

class _SoilCalculatorState extends State<SoilCalculator> {
  String tr(String key) => AppTranslations().get(key);

  final _lengthController = TextEditingController();
  final _widthController = TextEditingController();
  final _depthController = TextEditingController();

  String _unit = 'feet';
  String _soilType = 'Garden Mix';
  String _plantType = 'Vegetables';
  String _climate = 'Tropical';
  double? _cubicFeet;
  double? _cubicYards;
  double? _bags;
  double? _estimatedCost;
  String? _aiRecommendation;
  bool _isLoadingAI = false;

  // Soil prices in INR per bag (1.5 cu ft)
  final Map<String, double> _soilPrices = {
    'Garden Mix': 150.0,
    'Potting Mix': 180.0,
    'Compost': 120.0,
    'Coco Peat': 100.0,
    'Vermicompost': 200.0,
  };

  @override
  void dispose() {
    _lengthController.dispose();
    _widthController.dispose();
    _depthController.dispose();
    super.dispose();
  }

  void _calculate() {
    final length = double.tryParse(_lengthController.text);
    final width = double.tryParse(_widthController.text);
    final depth = double.tryParse(_depthController.text);

    if (length == null || width == null || depth == null) return;

    double lengthFt = length;
    double widthFt = width;
    double depthFt = depth / 12; // convert inches to feet

    if (_unit == 'meters') {
      lengthFt = length * 3.28084;
      widthFt = width * 3.28084;
      depthFt = (depth / 100) * 3.28084; // cm to feet
    }

    final cubicFt = lengthFt * widthFt * depthFt;
    final cubicYd = cubicFt / 27;
    final bagsNeeded = (cubicFt / 1.5).ceil(); // 1.5 cu ft per bag
    final cost = bagsNeeded * (_soilPrices[_soilType] ?? 150.0);

    setState(() {
      _cubicFeet = cubicFt;
      _cubicYards = cubicYd;
      _bags = bagsNeeded.toDouble();
      _estimatedCost = cost;
    });
  }

  Future<void> _getAIRecommendation() async {
    final length = double.tryParse(_lengthController.text);
    final width = double.tryParse(_widthController.text);
    if (length == null || width == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Please enter bed dimensions first'))),
      );
      return;
    }

    setState(() {
      _isLoadingAI = true;
      _aiRecommendation = null;
    });

    double area = length * width;
    if (_unit == 'meters') area *= 10.764; // convert to sq ft

    final recommendation =
        await ResourceCalculatorAIService.getSoilRecommendation(
          plantType: _plantType,
          gardenType: 'Raised Bed',
          area: area,
          climate: _climate,
          currentSoilType: _soilType,
        );

    setState(() {
      _aiRecommendation = recommendation;
      _isLoadingAI = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildInfoCard(
          tr('Soil Amount Calculator'),
          tr(
            'Calculate how much soil you need for your garden bed or raised planter',
          ),
          Icons.info_outline,
        ),
        const SizedBox(height: 16),

        // Unit selector
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Text(
                  tr('Units: '),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 16),
                ChoiceChip(
                  label: Text(tr('Feet/Inches')),
                  selected: _unit == 'feet',
                  onSelected: (selected) {
                    if (selected) setState(() => _unit = 'feet');
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(tr('Meters/CM')),
                  selected: _unit == 'meters',
                  onSelected: (selected) {
                    if (selected) setState(() => _unit = 'meters');
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Input fields
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Bed Dimensions'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _plantType,
                  decoration: InputDecoration(
                    labelText: tr('Plant Type'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.eco),
                  ),
                  items:
                      [
                            tr('Vegetables'),
                            tr('Herbs'),
                            tr('Flowers'),
                            tr('Fruit'),
                            tr('Succulents'),
                          ]
                          .map(
                            (type) => DropdownMenuItem(
                              value: type,
                              child: Text(type),
                            ),
                          )
                          .toList(),
                  onChanged: (val) => setState(() => _plantType = val!),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _soilType,
                        decoration: InputDecoration(
                          labelText: tr('Soil Type'),
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.layers),
                        ),
                        items: _soilPrices.keys
                            .map(
                              (type) => DropdownMenuItem(
                                value: type,
                                child: Text(type),
                              ),
                            )
                            .toList(),
                        onChanged: (val) => setState(() => _soilType = val!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _climate,
                        decoration: InputDecoration(
                          labelText: tr('Climate'),
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.wb_sunny),
                        ),
                        items:
                            [
                                  tr('Tropical'),
                                  tr('Temperate'),
                                  tr('Arid'),
                                  tr('Humid'),
                                ]
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c),
                                  ),
                                )
                                .toList(),
                        onChanged: (val) => setState(() => _climate = val!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _lengthController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: tr('Length ({unit})').replaceAll(
                      '{unit}',
                      _unit == 'feet' ? tr('feet') : tr('meters'),
                    ),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.straighten),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _widthController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: tr('Width ({unit})').replaceAll(
                      '{unit}',
                      _unit == 'feet' ? tr('feet') : tr('meters'),
                    ),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.straighten),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _depthController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: tr('Depth ({unit})').replaceAll(
                      '{unit}',
                      _unit == 'feet' ? tr('inches') : tr('cm'),
                    ),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.height),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _calculate,
                        icon: const Icon(Icons.calculate),
                        label: Text(tr('Calculate')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5E35B1),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(16),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isLoadingAI ? null : _getAIRecommendation,
                        icon: _isLoadingAI
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Icon(Icons.auto_awesome),
                        label: Text(
                          _isLoadingAI ? tr('AI...') : tr('AI Advice'),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          foregroundColor: Colors.white,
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

        // AI Recommendation
        if (_aiRecommendation != null) ...[
          const SizedBox(height: 16),
          Card(
            color: Colors.purple.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        color: Colors.deepPurple,
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tr('AI Soil Recommendation'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.deepPurple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _aiRecommendation!,
                    style: const TextStyle(fontSize: 13, height: 1.6),
                  ),
                ],
              ),
            ),
          ),
        ],

        // Results
        if (_cubicFeet != null) ...[
          const SizedBox(height: 16),
          Card(
            color: const Color(0xFFEDE7F6),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.check_circle, color: Color(0xFF5E35B1)),
                      const SizedBox(width: 8),
                      Text(
                        tr('Soil Needed'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildResultRow(
                    tr('Cubic Feet'),
                    '${_cubicFeet!.toStringAsFixed(1)} cu ft',
                  ),
                  _buildResultRow(
                    tr('Cubic Yards'),
                    '${_cubicYards!.toStringAsFixed(2)} cu yd',
                  ),
                  _buildResultRow(
                    tr('Bags Needed'),
                    tr(
                      '{bags} bags (1.5 cu ft each)',
                    ).replaceAll('{bags}', '${_bags!.toInt()}'),
                  ),
                  _buildResultRow(
                    tr('Estimated Cost'),
                    '₹${_estimatedCost!.toStringAsFixed(0)}',
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.amber.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.lightbulb,
                          color: Colors.amber[700],
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tr('Tip: Add 10-15% extra for settling'),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.amber[900],
                            ),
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
      ],
    );
  }

  Widget _buildResultRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF5E35B1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String title, String description, IconData icon) {
    return Card(
      color: const Color(0xFFE8EAF6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF5E35B1), size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// WATER CALCULATOR
class WaterCalculator extends StatefulWidget {
  const WaterCalculator({super.key});

  @override
  State<WaterCalculator> createState() => _WaterCalculatorState();
}

class _WaterCalculatorState extends State<WaterCalculator> {
  String tr(String key) => AppTranslations().get(key);

  final _areaController = TextEditingController();
  String _plantType = 'Vegetables';
  String _season = 'Summer';
  double? _gallonsPerWeek;
  double? _minutesPerDay;
  bool _isLoadingWeather = false;
  String? _weatherAdjustment;
  double? _expectedRainInches;

  @override
  void dispose() {
    _areaController.dispose();
    super.dispose();
  }

  Future<void> _calculate() async {
    final area = double.tryParse(_areaController.text);
    if (area == null) return;

    setState(() {
      _isLoadingWeather = true;
      _weatherAdjustment = null;
      _expectedRainInches = null;
    });

    // Base water needs: 1-2 inches per week
    double baseInches = 1.5;

    // Adjust for plant type
    if (_plantType == 'Vegetables') baseInches = 1.5;
    if (_plantType == 'Herbs') baseInches = 1.0;
    if (_plantType == 'Flowers') baseInches = 1.2;
    if (_plantType == 'Fruit') baseInches = 2.0;

    // Adjust for season
    if (_season == 'Summer') baseInches *= 1.3;
    if (_season == 'Spring' || _season == 'Fall') baseInches *= 1.0;
    if (_season == 'Winter') baseInches *= 0.7;

    // Get weather data for adjustment
    double weatherMultiplier = 1.0;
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

      // Calculate weekly precipitation forecast
      double weeklyRainMm = 0;
      if (weather.daily.isNotEmpty) {
        weeklyRainMm = weather.daily
            .take(7)
            .fold(0.0, (sum, day) => sum + day.precipitationSumMm);
      }

      _expectedRainInches = weeklyRainMm / 25.4; // Convert mm to inches

      // Adjust watering based on expected rain
      if (_expectedRainInches! > 1.5) {
        weatherMultiplier = 0.5; // Reduce by 50% if heavy rain expected
        _weatherAdjustment =
            '🌧️ Heavy rain expected (${_expectedRainInches!.toStringAsFixed(1)}" weekly) - reduce watering by 50%';
      } else if (_expectedRainInches! > 0.5) {
        weatherMultiplier = 0.7; // Reduce by 30%
        _weatherAdjustment =
            '🌦️ Moderate rain expected (${_expectedRainInches!.toStringAsFixed(1)}" weekly) - reduce watering by 30%';
      } else if (_expectedRainInches! < 0.1) {
        weatherMultiplier = 1.2; // Increase by 20% if dry week
        _weatherAdjustment =
            '☀️ Dry week ahead (${_expectedRainInches!.toStringAsFixed(1)}" weekly) - increase watering by 20%';
      } else {
        _weatherAdjustment =
            '⛅ Normal rainfall expected (${_expectedRainInches!.toStringAsFixed(1)}" weekly)';
      }
    } catch (e) {
      _weatherAdjustment =
          '⚠️ Weather data unavailable - using standard calculation';
      weatherMultiplier = 1.0;
    }

    // Apply weather adjustment
    baseInches *= weatherMultiplier;

    // Calculate gallons (1 inch of water on 1 sq ft = 0.623 gallons)
    final gallons = area * baseInches * 0.623;

    // Minutes per day (assuming 1 gallon per minute flow rate)
    final minutes = gallons / 7; // per day

    setState(() {
      _gallonsPerWeek = gallons;
      _minutesPerDay = minutes;
      _isLoadingWeather = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildInfoCard(),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Garden Details'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _areaController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: tr('Garden Area (square feet)'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.square_foot),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _plantType,
                  decoration: InputDecoration(
                    labelText: tr('Plant Type'),
                    border: const OutlineInputBorder(),
                  ),
                  items:
                      [
                            tr('Vegetables'),
                            tr('Herbs'),
                            tr('Flowers'),
                            tr('Fruit'),
                          ]
                          .map(
                            (t) => DropdownMenuItem(value: t, child: Text(t)),
                          )
                          .toList(),
                  onChanged: (val) => setState(() => _plantType = val!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _season,
                  decoration: InputDecoration(
                    labelText: tr('Season'),
                    border: const OutlineInputBorder(),
                  ),
                  items: [tr('Spring'), tr('Summer'), tr('Fall'), tr('Winter')]
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (val) => setState(() => _season = val!),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isLoadingWeather ? null : _calculate,
                    icon: _isLoadingWeather
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Icon(Icons.calculate),
                    label: Text(
                      _isLoadingWeather
                          ? tr('Fetching Weather...')
                          : tr('Calculate Water Needs'),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        if (_weatherAdjustment != null) ...[
          const SizedBox(height: 16),
          Card(
            color: Colors.amber.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.wb_cloudy, color: Colors.amber, size: 32),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Weather-Adjusted Recommendation'),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _weatherAdjustment!,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],

        if (_gallonsPerWeek != null) ...[
          const SizedBox(height: 16),
          Card(
            color: Colors.blue.shade50,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(Icons.water_drop, color: Colors.blue, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    tr('Water Requirements'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildWaterStat(
                    tr('{gallons} gallons').replaceAll(
                      '{gallons}',
                      _gallonsPerWeek!.toStringAsFixed(1),
                    ),
                    tr('Per Week'),
                  ),
                  const Divider(height: 24),
                  _buildWaterStat(
                    tr('{minutes} minutes').replaceAll(
                      '{minutes}',
                      _minutesPerDay!.toStringAsFixed(0),
                    ),
                    tr('Per Day'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildWateringScheduleCard(),
        ],
      ],
    );
  }

  Widget _buildWaterStat(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
        Text(label, style: TextStyle(color: Colors.grey[600])),
      ],
    );
  }

  Widget _buildWateringScheduleCard() {
    final now = DateTime.now();
    final hour = now.hour;

    // Determine current time period and best watering times
    String currentPeriod;
    String currentEmoji;
    String bestTime1;
    String bestEmoji1;
    String bestTime2;
    String bestEmoji2;
    Color cardColor;

    if (hour >= 5 && hour < 9) {
      // Early Morning (5 AM - 9 AM)
      currentPeriod = tr('Early Morning');
      currentEmoji = '🌅';
      bestTime1 = tr('Now (5-9 AM)');
      bestEmoji1 = '🌅';
      bestTime2 = tr('Evening (6-8 PM)');
      bestEmoji2 = '🌙';
      cardColor = Colors.orange.shade50;
    } else if (hour >= 9 && hour < 17) {
      // Daytime (9 AM - 5 PM)
      currentPeriod = tr('Daytime');
      currentEmoji = '☀️';
      bestTime1 = tr('Evening (6-8 PM)');
      bestEmoji1 = '🌙';
      bestTime2 = tr('Tomorrow Morning (5-9 AM)');
      bestEmoji2 = '🌅';
      cardColor = Colors.yellow.shade50;
    } else if (hour >= 17 && hour < 21) {
      // Evening (5 PM - 9 PM)
      currentPeriod = tr('Evening');
      currentEmoji = '🌙';
      bestTime1 = tr('Now (6-8 PM)');
      bestEmoji1 = '🌙';
      bestTime2 = tr('Tomorrow Morning (5-9 AM)');
      bestEmoji2 = '🌅';
      cardColor = Colors.indigo.shade50;
    } else {
      // Night (9 PM - 5 AM)
      currentPeriod = tr('Night');
      currentEmoji = '🌛';
      bestTime1 = tr('Tomorrow Morning (5-9 AM)');
      bestEmoji1 = '🌅';
      bestTime2 = tr('Tomorrow Evening (6-8 PM)');
      bestEmoji2 = '🌙';
      cardColor = Colors.deepPurple.shade50;
    }

    return Card(
      color: cardColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(currentEmoji, style: const TextStyle(fontSize: 32)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Best Watering Times'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        tr(
                          'Current: {period}',
                        ).replaceAll('{period}', currentPeriod),
                        style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Text(bestEmoji1, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bestTime1,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          tr('Optimal - Less water evaporation'),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Text(bestEmoji2, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bestTime2,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          tr('Good alternative time'),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(
                children: [
                  const Text('☀️', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr('Avoid midday (10 AM - 4 PM) - High evaporation'),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Card(
      color: const Color(0xFFE3F2FD),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.blue, size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                tr(
                  'Calculate optimal watering based on garden size, plant type, and season',
                ),
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// FERTILIZER CALCULATOR (simplified placeholder)
class FertilizerCalculator extends StatefulWidget {
  const FertilizerCalculator({super.key});

  @override
  State<FertilizerCalculator> createState() => _FertilizerCalculatorState();
}

class _FertilizerCalculatorState extends State<FertilizerCalculator> {
  String tr(String key) => AppTranslations().get(key);

  final _areaController = TextEditingController();
  String _plantType = 'Tomatoes';
  String _container = 'Ground';
  String _growthStage = 'Vegetative';
  String _season = 'Summer';
  double? _nitrogenNeeded;
  double? _phosphorusNeeded;
  double? _potassiumNeeded;
  String? _aiTimingAdvice;
  bool _isLoadingAI = false;

  final Map<String, Map<String, double>> _plantNPK = {
    'Tomatoes': {'N': 2.5, 'P': 1.5, 'K': 2.0},
    'Lettuce': {'N': 3.0, 'P': 1.0, 'K': 1.5},
    'Peppers': {'N': 2.0, 'P': 2.0, 'K': 2.5},
    'Herbs': {'N': 1.5, 'P': 1.0, 'K': 1.0},
    'Root Vegetables': {'N': 1.0, 'P': 2.5, 'K': 3.0},
  };

  void _calculate() {
    final area = double.tryParse(_areaController.text);
    if (area == null) return;

    final multiplier = _container == 'Ground' ? 1.0 : 0.5;
    final npk = _plantNPK[_plantType]!;

    setState(() {
      _nitrogenNeeded = area * npk['N']! * multiplier;
      _phosphorusNeeded = area * npk['P']! * multiplier;
      _potassiumNeeded = area * npk['K']! * multiplier;
    });
  }

  Future<void> _getAITimingAdvice() async {
    final area = double.tryParse(_areaController.text);
    if (area == null || _nitrogenNeeded == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Please calculate NPK needs first'))),
      );
      return;
    }

    setState(() {
      _isLoadingAI = true;
      _aiTimingAdvice = null;
    });

    final advice = await ResourceCalculatorAIService.getFertilizerTiming(
      plantType: _plantType,
      growthStage: _growthStage,
      area: area,
      season: _season,
      npkNeeds: {
        'N': _nitrogenNeeded!,
        'P': _phosphorusNeeded!,
        'K': _potassiumNeeded!,
      },
    );

    setState(() {
      _aiTimingAdvice = advice;
      _isLoadingAI = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Plant Type'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _plantType,
                  items: _plantNPK.keys
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) => setState(() => _plantType = v!),
                ),
                const SizedBox(height: 16),
                Text(
                  tr('Growing In'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'Ground', label: Text(tr('Ground'))),
                    ButtonSegment(
                      value: 'Container',
                      label: Text(tr('Container')),
                    ),
                  ],
                  selected: {_container},
                  onSelectionChanged: (v) =>
                      setState(() => _container = v.first),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _growthStage,
                        decoration: InputDecoration(
                          labelText: tr('Growth Stage'),
                          border: const OutlineInputBorder(),
                        ),
                        items:
                            [
                                  tr('Seedling'),
                                  tr('Vegetative'),
                                  tr('Flowering'),
                                  tr('Fruiting'),
                                ]
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(s),
                                  ),
                                )
                                .toList(),
                        onChanged: (v) => setState(() => _growthStage = v!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _season,
                        decoration: InputDecoration(
                          labelText: tr('Season'),
                          border: const OutlineInputBorder(),
                        ),
                        items:
                            [
                                  tr('Spring'),
                                  tr('Summer'),
                                  tr('Fall'),
                                  tr('Winter'),
                                ]
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(s),
                                  ),
                                )
                                .toList(),
                        onChanged: (v) => setState(() => _season = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _areaController,
                  decoration: InputDecoration(
                    labelText: _container == 'Ground'
                        ? tr('Area (sq ft)')
                        : tr('Number of Containers'),
                    border: const OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _calculate,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5E35B1),
                    ),
                    child: Text(tr('Calculate NPK Needs')),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_nitrogenNeeded != null) ...[
          const SizedBox(height: 16),
          Card(
            color: Colors.green[50],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    tr('NPK Requirements'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildNPKCircle('N', _nitrogenNeeded!, Colors.blue),
                      _buildNPKCircle('P', _phosphorusNeeded!, Colors.orange),
                      _buildNPKCircle('K', _potassiumNeeded!, Colors.purple),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    tr('Application: Spread evenly, water thoroughly'),
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _isLoadingAI ? null : _getAITimingAdvice,
                    icon: _isLoadingAI
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Icon(Icons.schedule),
                    label: Text(
                      _isLoadingAI
                          ? tr('Loading...')
                          : tr('Get AI Timing Advice'),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_aiTimingAdvice != null) ...[
            const SizedBox(height: 16),
            Card(
              color: Colors.green.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.schedule,
                          color: Colors.green.shade700,
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          tr('AI Fertilizer Timing'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _aiTimingAdvice!,
                      style: const TextStyle(fontSize: 13, height: 1.6),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildNPKCircle(String label, double value, Color color) {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 3),
          ),
          child: Center(
            child: Text(
              '${value.toStringAsFixed(1)}\n${tr('lbs')}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _areaController.dispose();
    super.dispose();
  }
}

// GARDEN BED PLANNER
class GardenBedPlanner extends StatefulWidget {
  const GardenBedPlanner({super.key});

  @override
  State<GardenBedPlanner> createState() => _GardenBedPlannerState();
}

class _GardenBedPlannerState extends State<GardenBedPlanner> {
  String tr(String key) => AppTranslations().get(key);

  final _lengthController = TextEditingController();
  final _widthController = TextEditingController();
  String _selectedPlant = 'Lettuce';
  String _sunlightPattern = 'Full Sun';
  String _accessSide = 'Both Sides';
  int? _plantsPerBed;
  double? _spacing;
  String? _aiLayoutAdvice;
  bool _isLoadingAI = false;

  final Map<String, double> _plantSpacing = {
    'Lettuce': 6.0,
    'Tomatoes': 24.0,
    'Carrots': 3.0,
    'Peppers': 18.0,
    'Beans': 4.0,
    'Cucumbers': 12.0,
    'Radish': 2.0,
    'Spinach': 4.0,
  };

  void _calculate() {
    final length = double.tryParse(_lengthController.text);
    final width = double.tryParse(_widthController.text);
    if (length == null || width == null) return;

    final spacingInches = _plantSpacing[_selectedPlant]!;
    final rowSpacing = spacingInches;
    final plantSpacing = spacingInches;

    final rows = (width / rowSpacing).floor();
    final plantsPerRow = (length / plantSpacing).floor();

    setState(() {
      _plantsPerBed = rows * plantsPerRow;
      _spacing = spacingInches;
    });
  }

  Future<void> _getAILayoutOptimization() async {
    final length = double.tryParse(_lengthController.text);
    final width = double.tryParse(_widthController.text);
    if (length == null || width == null || _plantsPerBed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Please calculate layout first'))),
      );
      return;
    }

    setState(() {
      _isLoadingAI = true;
      _aiLayoutAdvice = null;
    });

    final advice = await ResourceCalculatorAIService.optimizeGardenLayout(
      length: length,
      width: width,
      selectedPlant: _selectedPlant,
      calculatedPlants: _plantsPerBed!,
      sunlightPattern: _sunlightPattern,
      accessSide: _accessSide,
    );

    setState(() {
      _aiLayoutAdvice = advice;
      _isLoadingAI = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Bed Dimensions'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _lengthController,
                        decoration: InputDecoration(
                          labelText: tr('Length (inches)'),
                          border: const OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _widthController,
                        decoration: InputDecoration(
                          labelText: tr('Width (inches)'),
                          border: const OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  tr('Plant Type'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _selectedPlant,
                  items: _plantSpacing.keys
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedPlant = v!),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _sunlightPattern,
                        decoration: InputDecoration(
                          labelText: tr('Sunlight'),
                          border: const OutlineInputBorder(),
                        ),
                        items:
                            [
                                  tr('Full Sun'),
                                  tr('Partial Shade'),
                                  tr('Full Shade'),
                                ]
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(s),
                                  ),
                                )
                                .toList(),
                        onChanged: (v) => setState(() => _sunlightPattern = v!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _accessSide,
                        decoration: InputDecoration(
                          labelText: tr('Access'),
                          border: const OutlineInputBorder(),
                        ),
                        items:
                            [tr('Both Sides'), tr('One Side'), tr('All Around')]
                                .map(
                                  (a) => DropdownMenuItem(
                                    value: a,
                                    child: Text(a),
                                  ),
                                )
                                .toList(),
                        onChanged: (v) => setState(() => _accessSide = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _calculate,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5E35B1),
                    ),
                    child: Text(tr('Calculate Layout')),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_plantsPerBed != null) ...[
          const SizedBox(height: 16),
          Card(
            color: Colors.purple[50],
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(Icons.grid_4x4, size: 60, color: Colors.purple),
                  const SizedBox(height: 16),
                  Text(
                    tr(
                      '{plants} Plants',
                    ).replaceAll('{plants}', '$_plantsPerBed'),
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.purple,
                    ),
                  ),
                  Text(
                    tr(
                      'Spacing: {spacing}" apart',
                    ).replaceAll('{spacing}', '$_spacing'),
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _isLoadingAI ? null : _getAILayoutOptimization,
                    icon: _isLoadingAI
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Icon(Icons.auto_fix_high),
                    label: Text(
                      _isLoadingAI
                          ? tr('Optimizing...')
                          : tr('Optimize Layout with AI'),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_aiLayoutAdvice != null) ...[
            const SizedBox(height: 16),
            Card(
              color: Colors.purple.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.auto_fix_high,
                          color: Colors.purple.shade700,
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          tr('AI Layout Optimization'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.purple.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _aiLayoutAdvice!,
                      style: const TextStyle(fontSize: 13, height: 1.6),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Companion Planting Tips'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._getCompanionTips(_selectedPlant).map(
                    (tip) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: Colors.green,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(tip)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  List<String> _getCompanionTips(String plant) {
    final tips = {
      'Lettuce': [
        tr('Plant with carrots, radishes, or strawberries'),
        tr('Avoid planting near broccoli or beans'),
      ],
      'Tomatoes': [
        tr('Plant with basil, carrots, or onions'),
        tr('Keep away from potatoes and fennel'),
      ],
      'Carrots': [
        tr('Pair with onions, leeks, or rosemary'),
        tr('Avoid dill and parsnips'),
      ],
      'Peppers': [
        tr('Plant with basil, onions, or spinach'),
        tr('Keep away from beans'),
      ],
      'Beans': [
        tr('Plant with corn, cucumbers, or potatoes'),
        tr('Avoid onions and garlic'),
      ],
      'Cucumbers': [
        tr('Pair with beans, peas, or radishes'),
        tr('Keep away from aromatic herbs'),
      ],
      'Radish': [
        tr('Plant with lettuce, peas, or cucumbers'),
        tr('Good for breaking up soil'),
      ],
      'Spinach': [
        tr('Pair with strawberries or beans'),
        tr('Avoid planting near potatoes'),
      ],
    };
    return tips[plant] ??
        [tr('Check companion planting guides for this plant')];
  }

  @override
  void dispose() {
    _lengthController.dispose();
    _widthController.dispose();
    super.dispose();
  }
}

// BUDGET ESTIMATOR
class BudgetEstimator extends StatefulWidget {
  const BudgetEstimator({super.key});

  @override
  State<BudgetEstimator> createState() => _BudgetEstimatorState();
}

class _BudgetEstimatorState extends State<BudgetEstimator> {
  String tr(String key) => AppTranslations().get(key);

  final _areaController = TextEditingController();
  String _gardenType = 'Container Garden';
  String _experienceLevel = 'Beginner';
  int _numPlants = 10;
  double? _totalCost;
  Map<String, double>? _breakdown;
  String? _aiOptimization;
  bool _isLoadingAI = false;

  final Map<String, Map<String, double>> _gardenCosts = {
    'Container Garden': {
      'containers': 200.0, // per plant
      'soil': 150.0, // per bag
      'seeds': 50.0, // per packet
      'fertilizer': 100.0, // per plant
      'tools': 500.0, // one-time
    },
    'Raised Bed': {
      'wood': 3000.0, // per bed
      'soil': 150.0, // per bag (needs more)
      'seeds': 50.0,
      'fertilizer': 100.0,
      'tools': 800.0,
    },
    'Ground Garden': {
      'soil_amendment': 120.0, // per bag
      'seeds': 50.0,
      'fertilizer': 100.0,
      'tools': 600.0,
      'irrigation': 1500.0, // drip system
    },
  };

  void _calculate() {
    final costs = _gardenCosts[_gardenType]!;
    double total = 0;
    final breakdown = <String, double>{};

    if (_gardenType == 'Container Garden') {
      breakdown['Containers'] = costs['containers']! * _numPlants;
      breakdown['Soil'] = costs['soil']! * (_numPlants / 3).ceil();
      breakdown['Seeds/Plants'] = costs['seeds']! * _numPlants;
      breakdown['Fertilizer'] = costs['fertilizer']! * _numPlants * 0.5;
      breakdown['Tools'] = costs['tools']!;
    } else if (_gardenType == 'Raised Bed') {
      final beds = (_numPlants / 10).ceil();
      breakdown['Raised Beds'] = costs['wood']! * beds;
      breakdown['Soil'] = costs['soil']! * beds * 8;
      breakdown['Seeds/Plants'] = costs['seeds']! * _numPlants;
      breakdown['Fertilizer'] = costs['fertilizer']! * _numPlants * 0.5;
      breakdown['Tools'] = costs['tools']!;
    } else {
      final area = double.tryParse(_areaController.text) ?? 100;
      breakdown['Soil Amendment'] =
          costs['soil_amendment']! * (area / 10).ceil();
      breakdown['Seeds/Plants'] = costs['seeds']! * _numPlants;
      breakdown['Fertilizer'] = costs['fertilizer']! * _numPlants * 0.5;
      breakdown['Tools'] = costs['tools']!;
      breakdown['Irrigation System'] = costs['irrigation']!;
    }

    total = breakdown.values.reduce((a, b) => a + b);

    setState(() {
      _totalCost = total;
      _breakdown = breakdown;
    });
  }

  Future<void> _getAIOptimization() async {
    if (_totalCost == null || _breakdown == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Please calculate budget first'))),
      );
      return;
    }

    setState(() {
      _isLoadingAI = true;
      _aiOptimization = null;
    });

    final optimization = await ResourceCalculatorAIService.optimizeBudget(
      gardenType: _gardenType,
      numPlants: _numPlants,
      totalCost: _totalCost!,
      breakdown: _breakdown!,
      experienceLevel: _experienceLevel,
    );

    setState(() {
      _aiOptimization = optimization;
      _isLoadingAI = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: const Color(0xFFFFF8E1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.orange, size: 32),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    tr(
                      'Estimate your garden setup costs including containers, soil, seeds, and tools',
                    ),
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Garden Setup'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _gardenType,
                  decoration: InputDecoration(
                    labelText: tr('Garden Type'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.landscape),
                  ),
                  items: _gardenCosts.keys
                      .map(
                        (type) =>
                            DropdownMenuItem(value: type, child: Text(type)),
                      )
                      .toList(),
                  onChanged: (val) => setState(() => _gardenType = val!),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _experienceLevel,
                  decoration: InputDecoration(
                    labelText: tr('Experience Level'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.star),
                  ),
                  items: [tr('Beginner'), tr('Intermediate'), tr('Expert')]
                      .map(
                        (level) =>
                            DropdownMenuItem(value: level, child: Text(level)),
                      )
                      .toList(),
                  onChanged: (val) => setState(() => _experienceLevel = val!),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr(
                          'Number of Plants: {plants}',
                        ).replaceAll('{plants}', '$_numPlants'),
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _numPlants.toDouble(),
                  min: 5,
                  max: 50,
                  divisions: 9,
                  label: tr(
                    '{plants} plants',
                  ).replaceAll('{plants}', '$_numPlants'),
                  activeColor: const Color(0xFF5E35B1),
                  onChanged: (val) => setState(() => _numPlants = val.toInt()),
                ),
                if (_gardenType == 'Ground Garden') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _areaController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: tr('Garden Area (sq ft)'),
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.square_foot),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _calculate,
                    icon: const Icon(Icons.calculate),
                    label: Text(tr('Calculate Budget')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5E35B1),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        if (_totalCost != null) ...[
          const SizedBox(height: 16),
          Card(
            color: const Color(0xFFF3E5F5),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.account_balance_wallet,
                    size: 60,
                    color: Color(0xFF5E35B1),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    tr('Total Estimated Cost'),
                    style: const TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '₹${_totalCost!.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF5E35B1),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr(
                      'for {plants} plants',
                    ).replaceAll('{plants}', '$_numPlants'),
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _isLoadingAI ? null : _getAIOptimization,
                    icon: _isLoadingAI
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Icon(Icons.savings),
                    label: Text(
                      _isLoadingAI
                          ? tr('Optimizing...')
                          : tr('Optimize Budget with AI'),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_aiOptimization != null) ...[
            const SizedBox(height: 16),
            Card(
              color: Colors.orange.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.savings,
                          color: Colors.orange.shade700,
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          tr('AI Budget Optimization'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _aiOptimization!,
                      style: const TextStyle(fontSize: 13, height: 1.6),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Cost Breakdown'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ..._breakdown!.entries.map((entry) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFF5E35B1),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              entry.key,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          Text(
                            '₹${entry.value.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF5E35B1),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: Colors.green.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.savings, color: Colors.green.shade700),
                      const SizedBox(width: 8),
                      Text(
                        tr('Money-Saving Tips'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...[
                    tr('Start with seeds instead of plants (save 50-70%)'),
                    tr('Make your own compost (save ₹2000+/year)'),
                    tr('Reuse containers from home'),
                    tr('Join seed exchange groups'),
                    tr('Buy tools second-hand'),
                  ].map((tip) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.check_circle,
                            size: 16,
                            color: Colors.green.shade700,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              tip,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  void dispose() {
    _areaController.dispose();
    super.dispose();
  }
}

// AI ASSISTANT DIALOG
class AIAssistantDialog extends StatefulWidget {
  final String calculatorName;

  const AIAssistantDialog({super.key, required this.calculatorName});

  @override
  State<AIAssistantDialog> createState() => _AIAssistantDialogState();
}

class _AIAssistantDialogState extends State<AIAssistantDialog> {
  String tr(String key) => AppTranslations().get(key);

  final _questionController = TextEditingController();
  String? _answer;
  bool _isLoading = false;

  Future<void> _askQuestion() async {
    if (_questionController.text.trim().isEmpty) return;

    setState(() {
      _isLoading = true;
      _answer = null;
    });

    final answer = await ResourceCalculatorAIService.askQuestion(
      question: _questionController.text.trim(),
      calculatorContext: widget.calculatorName,
    );

    setState(() {
      _answer = answer;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF5E35B1),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.smart_toy, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('AI Assistant'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        widget.calculatorName,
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
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  tr('Ask me anything about:'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildQuickQuestion(tr('Best soil mix?')),
                    _buildQuickQuestion(tr('When to fertilize?')),
                    _buildQuickQuestion(tr('Save money how?')),
                    _buildQuickQuestion(tr('Layout tips?')),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _questionController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: tr('Your Question'),
                    hintText: tr('e.g., What\'s the best soil for tomatoes?'),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.send),
                      onPressed: _isLoading ? null : _askQuestion,
                    ),
                  ),
                  onSubmitted: (_) => _askQuestion(),
                ),
                if (_isLoading) ...[
                  const SizedBox(height: 24),
                  Center(
                    child: Column(
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          tr('AI is thinking...'),
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_answer != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    color: const Color(0xFFF3E5F5),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.lightbulb,
                                color: Color(0xFF5E35B1),
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                tr('AI Answer'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF5E35B1),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _answer!,
                            style: const TextStyle(fontSize: 14, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickQuestion(String question) {
    return ActionChip(
      label: Text(question, style: const TextStyle(fontSize: 12)),
      onPressed: () {
        _questionController.text = question;
        _askQuestion();
      },
      backgroundColor: Colors.purple.shade50,
    );
  }

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }
}
