// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../chatbot/services/gemini_service.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';
import '../../../services/translation/translation_mixin.dart';

class CultivationTipsScreen extends StatefulWidget {
  const CultivationTipsScreen({super.key});

  @override
  State<CultivationTipsScreen> createState() => _CultivationTipsScreenState();
}

class _CultivationTipsScreenState extends State<CultivationTipsScreen>
    with TranslationMixin {
  String _selectedCrop = 'Capsicum';
  DateTime _sowingDate = DateTime.now(); // Start with today's date
  bool _isByTask = true; // true = By Task, false = By Stage
  bool _hasSowingDate = false; // User needs to set sowing date first

  // Stage plan management
  bool _isLoadingPlan = false;
  List<Map<String, dynamic>> _stagePlan = [];
  String _planError = '';

  // Comprehensive crops list from crop selection screen
  final List<String> _crops = [
    // Fruits
    'Apple',
    'Banana',
    'Peach',
    'Pear',
    'Citrus',
    'Lemon',
    'Sweet Orange',
    'Mandarin Orange',
    'Grape',
    'Wine Grapes',
    'Mango',
    'Melon',
    'Watermelon',
    'Papaya',
    'Dragon Fruit',
    'Guava',
    'Strawberry',
    'Currant',
    'Cherry',
    'Apricot',
    'Pineapple',
    'Sapota',
    'Custard Apple',
    'Pomegranate',
    // Vegetables
    'Brinjal',
    'Cabbage',
    'Carrot',
    'Cauliflower',
    'Cucumber',
    'Zucchini',
    'Tomato',
    'Bitter Gourd',
    'Green Chilli',
    'Capsicum',
    'Onion',
    'Okra',
    'Pumpkin',
    'Sugar Beet',
    // Cash Crops
    'Coffee',
    'Cotton',
    'Tobacco',
    'Sugarcane',
    'Ratoon Sugarcane',
    'Peanut (Groundnut)',
    'Pistachio',
    'Cashew',
    'Olive',
    // Spices
    'Ginger',
    'Turmeric',
    'Cumin',
    'Coriander',
    'Garlic',
    'Dry Chilli',
    // Oil Seeds
    'Mustard',
    'Groundnut',
    'Sesame',
    'Castor',
    // Cereals
    'Barley',
    'Wheat',
    'Rice',
    'Paddy',
    'Maize',
    'Millet',
    'Bajra',
    'Jowar',
    'Sorghum',
    'Potato',
    'Sweet Potato',
    // Pulses
    'Pea',
    'Green Pea',
    'Red Gram',
    'Pigeon Pea',
    'Black Gram',
    'Green Gram',
    'Bengal Gram',
    'Chickpea & Gram',
    'Soybean',
    'Lentil',
    // Plantation Crops
    'Tea',
    // Fodder
    'Napier Hybrid',
    // Flowers
    'Chrysanthemum',
    'Rose',
    'Marigold',
  ];

  final Map<String, String> _cropEmojis = {
    // Fruits
    'Apple': '🍎',
    'Banana': '🍌',
    'Peach': '🍑',
    'Pear': '🍐',
    'Citrus': '🍊',
    'Lemon': '🍋',
    'Sweet Orange': '🍊',
    'Mandarin Orange': '🍊',
    'Grape': '🍇',
    'Wine Grapes': '🍇',
    'Mango': '🥭',
    'Melon': '🍈',
    'Watermelon': '🍉',
    'Papaya': '🥭',
    'Dragon Fruit': '🐉',
    'Guava': '🥝',
    'Strawberry': '🍓',
    'Currant': '🫐',
    'Cherry': '🍒',
    'Apricot': '🍑',
    'Pineapple': '🍍',
    'Sapota': '🥝',
    'Custard Apple': '🍏',
    'Pomegranate': '❤️',
    // Vegetables
    'Brinjal': '🍆',
    'Cabbage': '🥬',
    'Carrot': '🥕',
    'Cauliflower': '🥦',
    'Cucumber': '🥒',
    'Zucchini': '🥒',
    'Tomato': '🍅',
    'Bitter Gourd': '🌶️',
    'Green Chilli': '🌶️',
    'Capsicum': '🫑',
    'Onion': '🧅',
    'Okra': '🥒',
    'Pumpkin': '🎃',
    'Sugar Beet': '🥬',
    // Cash Crops
    'Coffee': '☕',
    'Cotton': '🧶',
    'Tobacco': '🍂',
    'Sugarcane': '🎋',
    'Ratoon Sugarcane': '🎋',
    'Peanut (Groundnut)': '🥜',
    'Pistachio': '🌰',
    'Cashew': '�',
    'Olive': '🫒',
    // Spices
    'Ginger': '🫚',
    'Turmeric': '🟧',
    'Cumin': '🌿',
    'Coriander': '🌿',
    'Garlic': '🧄',
    'Dry Chilli': '🌶️',
    // Oil Seeds
    'Mustard': '🌱',
    'Groundnut': '🥜',
    'Sesame': '🌿',
    'Castor': '🪵',
    // Cereals
    'Barley': '🌾',
    'Wheat': '�',
    'Rice': '🌾',
    'Paddy': '🌾',
    'Maize': '🌽',
    'Millet': '🌾',
    'Bajra': '🌾',
    'Jowar': '🌾',
    'Sorghum': '🌾',
    'Potato': '🥔',
    'Sweet Potato': '🍠',
    // Pulses
    'Pea': '🫛',
    'Green Pea': '🫛',
    'Red Gram': '🫛',
    'Pigeon Pea': '�',
    'Black Gram': '⚫',
    'Green Gram': '🟢',
    'Bengal Gram': '🟡',
    'Chickpea & Gram': '🫘',
    'Soybean': '🫘',
    'Lentil': '�',
    // Plantation Crops
    'Tea': '🍵',
    // Fodder
    'Napier Hybrid': '🌱',
    // Flowers
    'Chrysanthemum': '🌸',
    'Rose': '🌹',
    'Marigold': '🌼',
  };

  final FlutterTts _flutterTts = FlutterTts();
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _preloadCultivationTipsTranslations();
    _initializeTts();
  }

  void _preloadCultivationTipsTranslations() {
    // Screen titles and headers
    tr('Cultivation Tips');
    tr('See relevant information on');
    tr('Sowing Date');
    tr('Cultivation Plan');
    tr('For');
    tr('Cultivation');

    // Toggle buttons
    tr('By Task');
    tr('By Stage');

    // Task categories
    tr('Plant Selection');
    tr('Planting');
    tr('Plant Training');
    tr('Monitoring');
    tr('Site Selection');
    tr('Field Preparation');
    tr('Weeding');
    tr('Fertilization Organic');
    tr('Fertilization Chemical');
    tr('Preventive Measure');
    tr('Plant Protection Chemical');
    tr('Plant Protection Organic');
    tr('Harvesting');
    tr('Post Harvest');

    // Stage plan generation messages
    tr('AI is creating your cultivation plan...');
    tr('🤖 AI is creating your cultivation plan...');
    tr('Generating stage-by-stage tasks for');
    tr('Generate Your Cultivation Plan');
    tr('AI will create a personalized stage-by-stage checklist for');
    tr('cultivation based on your sowing date.');
    tr('Generate AI Plan');

    // Progress and completion
    tr('Overall Progress');
    tr('Complete');
    tr('Completed on');
    tr('Tasks:');
    tr('Regenerate Plan');
    tr('Stage marked as complete!');
    tr('✓ Stage marked as complete!');
    tr('Stage marked as incomplete');

    // Date picker and sowing date
    tr('Choose the date your sowing was done or\nplanned.');
    tr('Add sowing date to start');

    // AI response and TTS
    tr('AI is generating detailed information...');
    tr('This may take 10-15 seconds');
    tr('Stop reading');
    tr('Read aloud');
    tr('Failed to speak');

    // Disclaimer
    tr('AI-Generated Expert Advice');
    tr(
      'This information is AI-generated. Always consult with local agricultural experts for best results.',
    );

    // Error and retry
    tr('Retry');
    tr('Failed to speak');

    // Crop categories (for search/filtering)
    tr('Fruits');
    tr('Vegetables');
    tr('Cash Crops');
    tr('Spices');
    tr('Oil Seeds');
    tr('Cereals');
    tr('Pulses');
    tr('Plantation Crops');
    tr('Fodder');
    tr('Flowers');

    // Common UI elements
    tr('Back');
    tr('Close');
    tr('Edit');
    tr('Save');
    tr('Cancel');
    tr('Done');
    tr('Next');
    tr('Previous');

    // Loading and error states
    tr('Loading...');
    tr('Please wait...');
    tr('Error');
    tr('Try again');
    tr('No data available');
    tr('Failed to load');

    // Stage plan specific
    tr('Stage');
    tr('Stage:');
    tr('Duration');
    tr('Description');
    tr('Tasks');
    tr('Task');
    tr('Checklist');
    tr('Progress');
    tr('Status');
    tr('Pending');
    tr('In Progress');
    tr('Completed');

    // Time and date
    tr('Date');
    tr('Time');
    tr('Day');
    tr('Days');
    tr('Week');
    tr('Weeks');
    tr('Month');
    tr('Months');
    tr('Today');
    tr('Yesterday');
    tr('Tomorrow');
    tr('ago');

    // Seasons
    tr('Summer (Zaid)');
    tr('Monsoon (Kharif)');
    tr('Winter (Rabi)');
    tr('Season');
    tr('Current Season');

    // Additional prompts and info
    tr('Select crop');
    tr('Select date');
    tr('Choose crop');
    tr('Choose date');
    tr('Set sowing date');
    tr('Update date');
    tr('Change crop');
    tr('View details');
    tr('Show more');
    tr('Show less');
    tr('Expand');
    tr('Collapse');

    // AI and expert advice
    tr('Expert Advice');
    tr('AI Assistant');
    tr('Generated by AI');
    tr('Powered by AI');
    tr('Getting advice...');
    tr('Generating...');

    // Success messages
    tr('Success!');
    tr('Saved successfully');
    tr('Updated successfully');
    tr('Plan generated successfully');
    tr('Task completed');

    debugPrint('✅ Cultivation Tips Screen: All translations preloaded');
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  Future<void> _initializeTts() async {
    try {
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
    } catch (e) {
      developer.log('Error initializing TTS: $e');
    }
  }

  String _getCurrentSeason() {
    final month = DateTime.now().month;
    // Indian agricultural seasons
    if (month >= 3 && month <= 6) {
      return 'Summer (Zaid)';
    } else if (month >= 7 && month <= 10) {
      return 'Monsoon (Kharif)';
    } else {
      return 'Winter (Rabi)';
    }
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
          tr('Cultivation Tips'),
          style: const TextStyle(
            color: Colors.black,
            fontSize: 24,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Crop selector section
            _buildCropSelector(),
            const SizedBox(height: 24),

            // Sowing date section
            if (_hasSowingDate) _buildSowingDateSection(),
            if (_hasSowingDate) const SizedBox(height: 24),

            // Toggle buttons
            _buildToggleButtons(),
            const SizedBox(height: 24),

            // Content area
            Expanded(child: _isByTask ? _buildTaskView() : _buildStageView()),
          ],
        ),
      ),
    );
  }

  Widget _buildCropSelector() {
    return Row(
      children: [
        Flexible(
          child: Text(
            tr('See relevant information on'),
            style: const TextStyle(fontSize: 16, color: Colors.grey),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 2,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(25),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedCrop,
                icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                isExpanded: true,
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    setState(() {
                      _selectedCrop = newValue;
                    });
                  }
                },
                items: _crops.map<DropdownMenuItem<String>>((String crop) {
                  return DropdownMenuItem<String>(
                    value: crop,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_cropEmojis[crop] ?? '🌱'),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(crop, overflow: TextOverflow.ellipsis),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSowingDateSection() {
    return Row(
      children: [
        Text(
          '${tr('Sowing Date')} ${DateFormat('d MMMM, yy').format(_sowingDate)}',
          style: const TextStyle(fontSize: 16, color: Colors.grey),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: _showDatePicker,
          child: const Icon(Icons.edit, size: 20, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildToggleButtons() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _isByTask = true),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: _isByTask ? Colors.blue : Colors.transparent,
                borderRadius: BorderRadius.circular(25),
              ),
              child: Center(
                child: Text(
                  tr('By Task'),
                  style: TextStyle(
                    color: _isByTask ? Colors.white : Colors.grey,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _isByTask = false),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: !_isByTask ? Colors.blue : Colors.transparent,
                borderRadius: BorderRadius.circular(25),
              ),
              child: Center(
                child: Text(
                  tr('By Stage'),
                  style: TextStyle(
                    color: !_isByTask ? Colors.white : Colors.grey,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTaskView() {
    return ListView(
      children: [
        _buildTaskItem(
          icon: Icons.eco_outlined,
          title: tr('Plant Selection'),
          backgroundColor: Colors.purple.shade50,
          iconColor: Colors.purple,
        ),
        _buildTaskItem(
          icon: Icons.grass,
          title: tr('Planting'),
          backgroundColor: Colors.green.shade50,
          iconColor: Colors.green,
        ),
        _buildTaskItem(
          icon: Icons.spa_outlined,
          title: tr('Plant Training'),
          backgroundColor: Colors.indigo.shade50,
          iconColor: Colors.indigo,
        ),
        _buildTaskItem(
          icon: Icons.visibility_outlined,
          title: tr('Monitoring'),
          backgroundColor: Colors.blue.shade50,
          iconColor: Colors.blue,
        ),
        _buildTaskItem(
          icon: Icons.location_on_outlined,
          title: tr('Site Selection'),
          backgroundColor: Colors.orange.shade50,
          iconColor: Colors.orange,
        ),
        _buildTaskItem(
          icon: Icons.agriculture,
          title: tr('Field Preparation'),
          backgroundColor: Colors.cyan.shade50,
          iconColor: Colors.cyan,
        ),
        _buildTaskItem(
          icon: Icons.cleaning_services_outlined,
          title: tr('Weeding'),
          backgroundColor: Colors.brown.shade50,
          iconColor: Colors.brown,
        ),
        _buildTaskItem(
          icon: Icons.eco,
          title: tr('Fertilization Organic'),
          backgroundColor: Colors.green.shade50,
          iconColor: Colors.green.shade700,
        ),
        _buildTaskItem(
          icon: Icons.science_outlined,
          title: tr('Fertilization Chemical'),
          backgroundColor: Colors.grey.shade50,
          iconColor: Colors.grey.shade700,
        ),
        _buildTaskItem(
          icon: Icons.shield_outlined,
          title: tr('Preventive Measure'),
          backgroundColor: Colors.blue.shade50,
          iconColor: Colors.blue.shade700,
        ),
        _buildTaskItem(
          icon: Icons.local_pharmacy_outlined,
          title: tr('Plant Protection Chemical'),
          backgroundColor: Colors.red.shade50,
          iconColor: Colors.red,
        ),
        _buildTaskItem(
          icon: Icons.nature_outlined,
          title: tr('Plant Protection Organic'),
          backgroundColor: Colors.green.shade50,
          iconColor: Colors.green.shade600,
        ),
        _buildTaskItem(
          icon: Icons.agriculture_outlined,
          title: tr('Harvesting'),
          backgroundColor: Colors.amber.shade50,
          iconColor: Colors.amber.shade700,
        ),
        _buildTaskItem(
          icon: Icons.inventory_2_outlined,
          title: tr('Post Harvest'),
          backgroundColor: Colors.teal.shade50,
          iconColor: Colors.teal,
        ),
      ],
    );
  }

  Widget _buildTaskItem({
    required IconData icon,
    required String title,
    required Color backgroundColor,
    required Color iconColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 1),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: iconColor, size: 24),
        ),
        title: Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 0),
        onTap: () {
          // Handle task tap
          _showTaskDetails(title);
        },
      ),
    );
  }

  Widget _buildStageView() {
    if (!_hasSowingDate) {
      return _buildNoSowingDateView();
    }

    // If sowing date is set, show the AI-generated stage plan
    if (_stagePlan.isEmpty && !_isLoadingPlan && _planError.isEmpty) {
      return _buildGeneratePlanView();
    }

    if (_isLoadingPlan) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              tr('🤖 AI is creating your cultivation plan...'),
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              '${tr('Generating stage-by-stage tasks for')} $_selectedCrop',
              style: const TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    if (_planError.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                _planError,
                style: const TextStyle(fontSize: 16, color: Colors.red),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _generateStagePlan,
                icon: const Icon(Icons.refresh),
                label: Text(tr('Retry')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Show the generated plan with checkboxes
    return Column(
      children: [
        // Header with crop info and sowing date
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.green.shade400, Colors.green.shade600],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Text(
                    _cropEmojis[_selectedCrop] ?? '🌱',
                    style: const TextStyle(fontSize: 32),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$_selectedCrop ${tr('Cultivation Plan')}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '${tr('Sowing Date')}: ${DateFormat('d MMM, yyyy').format(_sowingDate)}',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh, color: Colors.white),
                    onPressed: () {
                      setState(() {
                        _stagePlan = [];
                      });
                      _generateStagePlan();
                    },
                    tooltip: tr('Regenerate Plan'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Progress indicator
        _buildProgressIndicator(),
        const SizedBox(height: 16),

        // Stage checklist
        Expanded(
          child: ListView.builder(
            itemCount: _stagePlan.length,
            itemBuilder: (context, index) {
              final stage = _stagePlan[index];
              return _buildStageCard(stage, index);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildProgressIndicator() {
    final completedCount = _stagePlan
        .where((s) => s['completed'] == true)
        .length;
    final totalCount = _stagePlan.length;
    final progress = totalCount > 0 ? completedCount / totalCount : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                tr('Overall Progress'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '$completedCount / $totalCount',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.green.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.grey.shade200,
            valueColor: AlwaysStoppedAnimation(Colors.green.shade600),
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 8),
          Text(
            '${(progress * 100).toInt()}% ${tr('Complete')}',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildStageCard(Map<String, dynamic> stage, int index) {
    final isCompleted = stage['completed'] == true;
    final completedAt = stage['completedAt'] as Timestamp?;

    return Card(
      margin: const EdgeInsets.only(bottom: 12, left: 8, right: 8),
      elevation: isCompleted ? 1 : 2,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Checkbox(
            value: isCompleted,
            onChanged: (value) => _toggleStageCompletion(index, value ?? false),
            activeColor: Colors.green,
          ),
          title: Text(
            stage['stageName'] ?? '',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              decoration: isCompleted ? TextDecoration.lineThrough : null,
              color: isCompleted ? Colors.grey : Colors.black,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                stage['timing'] ?? '',
                style: TextStyle(
                  fontSize: 13,
                  color: isCompleted ? Colors.grey : Colors.blue.shade700,
                ),
              ),
              if (isCompleted && completedAt != null) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      size: 14,
                      color: Colors.green.shade600,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${tr('Completed on')} ${DateFormat('d MMM, yyyy').format(completedAt.toDate())}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isCompleted ? Colors.grey.shade50 : Colors.blue.shade50,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stage['description'] ?? '',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: isCompleted
                          ? Colors.grey.shade600
                          : Colors.black87,
                    ),
                  ),
                  if (stage['tasks'] != null &&
                      (stage['tasks'] as List).isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      tr('Tasks:'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...((stage['tasks'] as List).map(
                      (task) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              size: 16,
                              color: isCompleted ? Colors.grey : Colors.green,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                task.toString(),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isCompleted
                                      ? Colors.grey.shade600
                                      : Colors.black87,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGeneratePlanView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.checklist_rounded,
                size: 64,
                color: Colors.green.shade600,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              tr('Generate Your Cultivation Plan'),
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              '${tr('AI will create a personalized stage-by-stage checklist for')} $_selectedCrop ${tr('cultivation based on your sowing date.')}',
              style: const TextStyle(
                fontSize: 15,
                color: Colors.grey,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _generateStagePlan,
                icon: const Icon(Icons.auto_awesome),
                label: Text(tr('Generate AI Plan')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _generateStagePlan() async {
    setState(() {
      _isLoadingPlan = true;
      _planError = '';
    });

    try {
      developer.log('🌱 Starting stage plan generation for $_selectedCrop');

      final geminiService = GeminiService();
      developer.log('✅ GeminiService instance created');

      // Wait longer for GeminiService to fully initialize (async language loading)
      await Future.delayed(const Duration(milliseconds: 1000));

      // Start new chat session - this is now async
      geminiService.startNewChat();
      await Future.delayed(const Duration(milliseconds: 500));
      developer.log('✅ New chat session started');

      final prompt =
          '''
You are an expert agricultural consultant with access to the latest farming practices and research. Create a comprehensive stage-by-stage cultivation plan for $_selectedCrop based on CURRENT best practices and recent agricultural research.

Sowing Date: ${DateFormat('d MMMM, yyyy').format(_sowingDate)}
Current Date: ${DateFormat('d MMMM, yyyy').format(DateTime.now())}
Season: ${_getCurrentSeason()}
Region: India

Use the most recent and up-to-date agricultural guidelines and practices available. Consider current climate patterns, modern farming techniques, and latest research findings.

Generate a detailed cultivation timeline with 8-12 major stages from sowing to harvest. For each stage, provide:

1. Stage Name (e.g., "Seedling Stage", "Vegetative Growth", "Flowering Stage")
2. Timing (e.g., "0-7 days after sowing", "Week 2-4", "Days 30-45")
3. Brief Description (2-3 sentences about this stage)
4. 3-5 specific tasks to complete during this stage

Format your response EXACTLY as JSON array like this:
[
  {
    "stageName": "Land Preparation",
    "timing": "7-10 days before sowing",
    "description": "Prepare the field for planting by clearing and tilling the soil. This stage is crucial for ensuring proper drainage and nutrient availability.",
    "tasks": [
      "Clear all weeds and crop residues",
      "Deep plow the field to 20-25 cm depth",
      "Apply basal fertilizers and organic manure",
      "Level the field properly"
    ]
  },
  {
    "stageName": "Sowing/Transplanting",
    "timing": "Day 0-3",
    "description": "Plant seeds or transplant seedlings at optimal depth and spacing. Ensure proper soil moisture before sowing.",
    "tasks": [
      "Prepare seed beds or nursery",
      "Sow seeds at recommended depth",
      "Maintain proper row spacing",
      "Water immediately after sowing"
    ]
  }
]

Generate 8-12 stages covering the complete cultivation cycle for $_selectedCrop. Return ONLY the JSON array, no additional text.
''';

      developer.log('📤 Sending prompt to Gemini AI...');
      developer.log(
        '📋 Prompt preview: ${prompt.substring(0, prompt.length > 200 ? 200 : prompt.length)}...',
      );

      // Add timeout for API call (60 seconds)
      final response = await geminiService
          .sendChatMessage(prompt)
          .timeout(
            const Duration(seconds: 60),
            onTimeout: () {
              developer.log('⏱️ Gemini API timeout after 60 seconds');
              throw Exception(
                'Request timed out. Please check your internet connection and try again.',
              );
            },
          );
      developer.log('✅ Received response from Gemini AI');
      developer.log('📄 Response length: ${response.length} characters');
      developer.log(
        '📝 Response preview: ${response.substring(0, response.length > 300 ? 300 : response.length)}...',
      );

      if (response.isEmpty) {
        developer.log('❌ Response is empty!');
        throw Exception(
          'Gemini returned empty response. Please check your internet connection and API key.',
        );
      }

      // Check if response contains an error
      if (response.contains('Sorry, I encountered an error')) {
        developer.log('❌ Gemini returned error response: $response');
        throw Exception(
          'Gemini AI service error: The AI service encountered an issue processing your request.',
        );
      }

      if (response.contains('Error:')) {
        developer.log('❌ Gemini returned error: $response');
        throw Exception(
          'Gemini AI error: ${response.substring(0, response.length > 100 ? 100 : response.length)}',
        );
      }

      if (response.length < 50) {
        developer.log('❌ Response too short: $response');
        throw Exception(
          'Gemini returned an incomplete response. Please try again.',
        );
      }

      // Parse the JSON response
      String jsonStr = response.trim();
      developer.log('📝 Parsing JSON response...');

      // Remove markdown code blocks if present
      jsonStr = jsonStr.replaceAll('```json', '').replaceAll('```', '').trim();

      // Remove any leading/trailing text before/after JSON array
      final startIndex = jsonStr.indexOf('[');
      final endIndex = jsonStr.lastIndexOf(']');

      if (startIndex == -1 || endIndex == -1 || startIndex >= endIndex) {
        developer.log('❌ Invalid JSON format: $jsonStr');
        throw FormatException('Response does not contain a valid JSON array');
      }

      jsonStr = jsonStr.substring(startIndex, endIndex + 1);
      developer.log(
        '📝 Extracted JSON: ${jsonStr.substring(0, jsonStr.length > 200 ? 200 : jsonStr.length)}...',
      );

      final List<dynamic> planData = jsonDecode(jsonStr) as List<dynamic>;

      if (planData.isEmpty) {
        throw Exception('Generated plan is empty');
      }
      developer.log(
        '✅ JSON parsed successfully: ${planData.length} stages found',
      );

      final List<Map<String, dynamic>> stages = planData.map((item) {
        return {
          'stageName': item['stageName'] ?? '',
          'timing': item['timing'] ?? '',
          'description': item['description'] ?? '',
          'tasks': item['tasks'] ?? [],
          'completed': false,
          'completedAt': null,
        };
      }).toList();

      if (!mounted) return;
      setState(() {
        _stagePlan = stages;
        _isLoadingPlan = false;
      });

      developer.log('✅ Stage plan generated successfully');

      // Save to Firebase
      await _savePlanToFirebase();
    } catch (e, stackTrace) {
      developer.log('❌ Error generating stage plan: $e');
      developer.log('Stack trace: $stackTrace');

      if (!mounted) return;

      String userFriendlyError = '❌ Failed to generate cultivation plan.\n\n';

      if (e.toString().contains('FormatException') ||
          e.toString().contains('JSON') ||
          e.toString().contains('valid JSON array')) {
        userFriendlyError +=
            '⚠️ Invalid Response Format: AI response could not be parsed.\n\n';
        userFriendlyError +=
            '💡 Tip: Try selecting a different crop or try again in a few moments.\n';
      } else if (e.toString().contains('API key') ||
          e.toString().contains('INVALID_ARGUMENT')) {
        userFriendlyError +=
            '🔑 API Key Error: Please check your Gemini API configuration.\n';
      } else if (e.toString().contains('network') ||
          e.toString().contains('connection') ||
          e.toString().contains('SocketException')) {
        userFriendlyError +=
            '🌐 Network Error: Please check your internet connection.\n';
      } else if (e.toString().contains('quota') ||
          e.toString().contains('limit') ||
          e.toString().contains('RESOURCE_EXHAUSTED')) {
        userFriendlyError +=
            '⚠️ API Limit: Daily usage limit reached. Try again later.\n';
      } else if (e.toString().contains('empty response') ||
          e.toString().contains('Generated plan is empty')) {
        userFriendlyError +=
            '⚠️ No Response: AI did not generate any content.\n\n';
        userFriendlyError +=
            '💡 Tip: Please try again or check your internet connection.\n';
      } else if (e.toString().contains('Gemini service error')) {
        userFriendlyError +=
            '⚠️ Service Error: The AI service encountered an issue.\n\n';
        userFriendlyError +=
            '💡 Tip: This is usually temporary. Please try again in a moment.\n';
      } else {
        userFriendlyError +=
            '⚠️ Unexpected Error:\n${e.toString().length > 150 ? "${e.toString().substring(0, 150)}..." : e.toString()}\n';
      }

      userFriendlyError +=
          '\nPlease try again or contact support if the issue persists.';

      setState(() {
        _planError = userFriendlyError;
        _isLoadingPlan = false;
      });
    }
  }

  Future<void> _toggleStageCompletion(int index, bool completed) async {
    setState(() {
      _stagePlan[index]['completed'] = completed;
      _stagePlan[index]['completedAt'] = completed ? Timestamp.now() : null;
    });

    // Save to Firebase
    await _savePlanToFirebase();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            completed
                ? tr('✓ Stage marked as complete!')
                : tr('Stage marked as incomplete'),
          ),
          duration: const Duration(seconds: 2),
          backgroundColor: completed ? Colors.green : Colors.grey,
        ),
      );
    }
  }

  Future<void> _savePlanToFirebase() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      await FirebaseFirestore.instance
          .collection('farmers')
          .doc(user.uid)
          .collection('cultivation_plans')
          .doc('${_selectedCrop}_${DateFormat('yyyyMMdd').format(_sowingDate)}')
          .set({
            'crop': _selectedCrop,
            'sowingDate': Timestamp.fromDate(_sowingDate),
            'stages': _stagePlan,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      developer.log('Error saving plan to Firebase: $e');
    }
  }

  Widget _buildNoSowingDateView() {
    return Column(
      children: [
        const Spacer(),
        // Calendar illustration
        Container(
          width: 120,
          height: 140,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withValues(alpha: 0.2),
                spreadRadius: 2,
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              // Calendar header
              Container(
                height: 30,
                decoration: const BoxDecoration(
                  color: Colors.pink,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 4,
                      height: 12,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Container(
                      width: 4,
                      height: 12,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
              // Calendar body
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(12),
                    ),
                  ),
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 4,
                          crossAxisSpacing: 4,
                        ),
                    itemCount: 16,
                    itemBuilder: (context, index) {
                      return Container(
                        decoration: BoxDecoration(
                          color: index == 10
                              ? Colors.teal
                              : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        Text(
          tr('Choose the date your sowing was done or\nplanned.'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, color: Colors.grey, height: 1.4),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _showDatePicker,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.add, size: 20),
                const SizedBox(width: 8),
                Text(
                  tr('Add sowing date to start'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Spacer(flex: 2),
      ],
    );
  }

  void _showDatePicker() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _sowingDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.blue,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _sowingDate) {
      setState(() {
        _sowingDate = picked;
        _hasSowingDate = true;
      });
    }
  }

  void _showTaskDetails(String taskTitle) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _TaskDetailsSheet(
        taskTitle: taskTitle,
        selectedCrop: _selectedCrop,
        cropEmoji: _cropEmojis[_selectedCrop] ?? '🌱',
        flutterTts: _flutterTts,
        isSpeaking: _isSpeaking,
        onSpeakingChanged: (value) {
          setState(() => _isSpeaking = value);
        },
      ),
    );
  }
}

// Stateful widget for task details with AI response
class _TaskDetailsSheet extends StatefulWidget {
  final String taskTitle;
  final String selectedCrop;
  final String cropEmoji;
  final FlutterTts flutterTts;
  final bool isSpeaking;
  final Function(bool) onSpeakingChanged;

  const _TaskDetailsSheet({
    required this.taskTitle,
    required this.selectedCrop,
    required this.cropEmoji,
    required this.flutterTts,
    required this.isSpeaking,
    required this.onSpeakingChanged,
  });

  @override
  State<_TaskDetailsSheet> createState() => _TaskDetailsSheetState();
}

class _TaskDetailsSheetState extends State<_TaskDetailsSheet>
    with TranslationMixin {
  bool _isLoading = true;
  String _aiResponse = '';
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _preloadTaskDetailsTranslations();
    _fetchAIResponse();
  }

  void _preloadTaskDetailsTranslations() {
    // Error and retry messages
    tr('Failed to speak');
    tr('Retry');
    tr('Error');
    tr('Try again');

    // Loading and status messages
    tr('Loading...');
    tr('Please wait...');
    tr('AI is generating detailed information...');
    tr('This may take 10-15 seconds');
    tr('Getting advice...');
    tr('Generating response...');

    // TTS controls
    tr('Stop reading');
    tr('Read aloud');
    tr('Speaking...');
    tr('Stopped');

    // Task details labels
    tr('For');
    tr('Cultivation');
    tr('Overview');
    tr('Details');
    tr('Information');

    // Actions
    tr('Close');
    tr('Back');
    tr('Refresh');
    tr('Reload');

    // AI disclaimer
    tr('AI-Generated Expert Advice');
    tr(
      'This information is AI-generated. Always consult with local agricultural experts for best results.',
    );
    tr('Expert advice');
    tr('AI recommendation');

    // Error categories
    tr('Network error');
    tr('Connection error');
    tr('API error');
    tr('Service unavailable');
    tr('Failed to load');
    tr('No response');
    tr('Incomplete data');

    debugPrint('✅ Task Details Sheet: All translations preloaded');
  }

  Future<void> _fetchAIResponse() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      developer.log(
        '🔍 Starting AI response fetch for task: ${widget.taskTitle}',
      );

      final geminiService = GeminiService();
      developer.log('✅ GeminiService instance created');

      // Wait longer for GeminiService to fully initialize (async language loading)
      await Future.delayed(const Duration(milliseconds: 1000));

      // Start new chat session - this is now async
      geminiService.startNewChat();
      await Future.delayed(const Duration(milliseconds: 500));
      developer.log('✅ New chat session started');

      // Get current context
      final currentMonth = DateTime.now().month;
      final currentSeason = _getCurrentSeasonFromMonth(currentMonth);

      final prompt =
          '''
You are a friendly agricultural expert helping Indian farmers. Provide practical, easy-to-understand advice for ${widget.selectedCrop} cultivation.

Crop: ${widget.selectedCrop}
Task: ${widget.taskTitle}
Current Month: ${DateFormat('MMMM yyyy').format(DateTime.now())}
Current Season: $currentSeason
Region: India

IMPORTANT FORMATTING RULES:
- Write in a warm, conversational tone like talking to a friend
- Use simple, clear sentences
- DO NOT use any markdown symbols (no **, *, #, `, etc.)
- Use emojis for section headers (already provided below)
- Write bullet points as simple dash lines: "- Point here"
- Write numbers as: "1. Step here", "2. Next step", etc.
- Avoid dollar signs (\$) - write "Rupees" or "Rs" instead
- Keep paragraphs short (2-3 sentences max)

Please structure your response EXACTLY like this:

📋 OVERVIEW
Write 2-3 friendly sentences explaining what this task is about and why it matters for ${widget.selectedCrop}. Keep it warm and encouraging.

🎯 KEY OBJECTIVES
- First main goal of this task
- Second important objective  
- Third key outcome you want

⏰ TIMING
Explain the best time to do this task. Mention the growth stage, season, and specific days after sowing if relevant.

🔧 MATERIALS AND TOOLS NEEDED
- First tool or material with approximate cost in Rupees
- Second item you will need
- Third important material
- Add more items if needed

📝 STEP BY STEP PROCESS
1. First step explained in simple words with details
2. Second step with practical tips
3. Third step with what to watch for
4. Continue with more steps as needed
5. Last step with completion indicators

💡 BEST PRACTICES
- First helpful tip from experienced farmers
- Second important practice for better results
- Third proven technique that works well
- Add more practical tips if helpful

⚠️ COMMON MISTAKES TO AVOID
- First mistake farmers often make and why to avoid it
- Second error that can harm your crop
- Third common problem and how to prevent it

🌡️ IDEAL CONDITIONS
- Temperature: Give the best temperature range in Celsius
- Humidity: Mention ideal humidity percentage
- Soil conditions: Describe soil requirements clearly
- Other important factors: List any other conditions needed

💰 ESTIMATED COST
Write the approximate cost per acre or hectare in Indian Rupees. Break it down simply: seeds cost, fertilizer cost, labor cost, etc. Give realistic numbers based on current market rates.

📈 EXPECTED OUTCOMES
Describe in 2-3 friendly sentences what positive results the farmer should see after completing this task well. Be specific and encouraging.

⏭️ NEXT STEPS
Explain what the farmer should do after finishing this task. Mention the next cultivation activity and when to do it.

Remember: Write like you are talking to a farmer friend. Be warm, practical, and encouraging. Use simple Hindi-English terms when helpful (like "kharif season" or "per acre"). Keep everything clear and actionable.
''';

      developer.log('📤 Sending prompt to Gemini AI...');
      developer.log(
        '📋 Prompt preview: ${prompt.substring(0, prompt.length > 200 ? 200 : prompt.length)}...',
      );

      // Add timeout for API call (60 seconds)
      final response = await geminiService
          .sendChatMessage(prompt)
          .timeout(
            const Duration(seconds: 60),
            onTimeout: () {
              developer.log('⏱️ Gemini API timeout after 60 seconds');
              throw Exception(
                'Request timed out. Please check your internet connection and try again.',
              );
            },
          );
      developer.log('✅ Received response from Gemini AI');
      developer.log('📄 Response length: ${response.length} characters');
      developer.log(
        '📝 Response preview: ${response.substring(0, response.length > 300 ? 300 : response.length)}...',
      );

      if (response.isEmpty) {
        developer.log('❌ Response is empty!');
        throw Exception(
          'Gemini returned empty response. Please check your internet connection and API key, then try again.',
        );
      }

      // Check if response contains an error
      if (response.contains('Sorry, I encountered an error')) {
        developer.log('❌ Gemini error response: $response');
        throw Exception(
          'Gemini AI service error: The AI service encountered an issue. Please try again.',
        );
      }

      if (response.contains('Error:') || response.contains('error')) {
        developer.log('❌ Gemini returned error: $response');
        throw Exception(
          'AI service error: ${response.substring(0, response.length > 100 ? 100 : response.length)}',
        );
      }

      if (response.length < 100) {
        developer.log('❌ Response too short: $response');
        throw Exception(
          'Incomplete response received. Please try again with a different task or crop.',
        );
      }

      final cleanedResponse = _cleanMarkdownFormatting(response);

      if (!mounted) return;
      setState(() {
        _aiResponse = cleanedResponse;
        _isLoading = false;
      });

      developer.log('✅ AI response processed and displayed successfully');
    } catch (e, stackTrace) {
      developer.log('❌ Error fetching AI response: $e');
      developer.log('Stack trace: $stackTrace');

      if (!mounted) return;

      String userFriendlyError = '❌ Failed to load cultivation tips.\n\n';

      if (e.toString().contains('Gemini service')) {
        userFriendlyError +=
            '⚠️ AI Service Issue: The service is temporarily unavailable.\n\n';
        userFriendlyError += '💡 Please try again in a moment.';
      } else if (e.toString().contains('API key') ||
          e.toString().contains('INVALID_ARGUMENT')) {
        userFriendlyError +=
            '🔑 API Key Error: Please check your Gemini API configuration.\n';
      } else if (e.toString().contains('network') ||
          e.toString().contains('connection') ||
          e.toString().contains('SocketException')) {
        userFriendlyError +=
            '🌐 Network Error: Please check your internet connection.\n\n';
        userFriendlyError +=
            '💡 Make sure you have a stable internet connection.';
      } else if (e.toString().contains('quota') ||
          e.toString().contains('limit') ||
          e.toString().contains('RESOURCE_EXHAUSTED')) {
        userFriendlyError +=
            '⚠️ API Limit: Daily usage limit reached. Try again later.\n';
      } else if (e.toString().contains('empty response') ||
          e.toString().contains('too short')) {
        userFriendlyError +=
            '⚠️ Incomplete Response: AI did not generate full content.\n\n';
        userFriendlyError += '💡 Please try again or select a different task.';
      } else {
        userFriendlyError +=
            '⚠️ Error Details:\n${e.toString().length > 100 ? "${e.toString().substring(0, 100)}..." : e.toString()}\n\n';
        userFriendlyError +=
            '💡 Please try again or contact support if the issue persists.';
      }

      userFriendlyError +=
          '\nPlease try again or contact support if the issue persists.';

      setState(() {
        _errorMessage = userFriendlyError;
        _isLoading = false;
      });
    }
  }

  String _cleanMarkdownFormatting(String text) {
    String cleaned = text;

    // Remove bold markers (**text** or __text__)
    cleaned = cleaned.replaceAll(RegExp(r'\*\*([^*]+)\*\*'), r'$1');
    cleaned = cleaned.replaceAll(RegExp(r'__([^_]+)__'), r'$1');

    // Remove italic markers (*text* or _text_) - but preserve single * or - for bullets
    cleaned = cleaned.replaceAll(
      RegExp(r'(?<!\*)\*(?!\*)([^*]+)\*(?!\*)'),
      r'$1',
    );
    cleaned = cleaned.replaceAll(RegExp(r'(?<!_)_(?!_)([^_]+)_(?!_)'), r'$1');

    // Remove header markers (# ## ###)
    cleaned = cleaned.replaceAll(RegExp(r'^#{1,6}\s+', multiLine: true), '');

    // Remove code block markers
    cleaned = cleaned.replaceAll(RegExp(r'```[^\n]*\n'), '');
    cleaned = cleaned.replaceAll('```', '');

    // Remove inline code markers
    cleaned = cleaned.replaceAll(RegExp(r'`([^`]+)`'), r'$1');

    // Remove horizontal rules
    cleaned = cleaned.replaceAll(RegExp(r'^---+$', multiLine: true), '');
    cleaned = cleaned.replaceAll(RegExp(r'^\*\*\*+$', multiLine: true), '');

    // Clean up dollar signs that might appear (replace with Rs or Rupees context)
    // But preserve actual currency amounts
    cleaned = cleaned.replaceAll(RegExp(r'\$\s*(\d+)'), r'Rs \1');
    cleaned = cleaned.replaceAll(RegExp(r'\$'), '');

    // Normalize bullet points - keep as "- " format
    cleaned = cleaned.replaceAll(RegExp(r'^[\*\•]\s+', multiLine: true), '- ');
    cleaned = cleaned.replaceAll(RegExp(r'^\+\s+', multiLine: true), '- ');

    // Clean up multiple blank lines (but keep paragraph breaks)
    cleaned = cleaned.replaceAll(RegExp(r'\n{3,}'), '\n\n');

    // Remove any stray escape characters
    cleaned = cleaned.replaceAll(r'\[', '[');
    cleaned = cleaned.replaceAll(r'\]', ']');
    cleaned = cleaned.replaceAll(r'\(', '(');
    cleaned = cleaned.replaceAll(r'\)', ')');

    return cleaned.trim();
  }

  String _getCurrentSeasonFromMonth(int month) {
    // Indian agricultural seasons
    if (month >= 3 && month <= 6) {
      return 'Summer (Zaid)';
    } else if (month >= 7 && month <= 10) {
      return 'Monsoon (Kharif)';
    } else {
      return 'Winter (Rabi)';
    }
  }

  Future<void> _speakResponse() async {
    if (widget.isSpeaking) {
      await widget.flutterTts.stop();
      widget.onSpeakingChanged(false);
      return;
    }

    widget.onSpeakingChanged(true);

    try {
      final cleanedText = _cleanMarkdownFormatting(_aiResponse);
      final speechText = cleanedText.replaceAll(
        RegExp(
          r'[\u{1F300}-\u{1F9FF}]|[\u{2600}-\u{26FF}]|[\u{2700}-\u{27BF}]',
          unicode: true,
        ),
        '',
      );
      await widget.flutterTts.speak(speechText);
    } catch (e) {
      widget.onSpeakingChanged(false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${tr('Failed to speak')}: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Text(widget.cropEmoji, style: const TextStyle(fontSize: 32)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.taskTitle,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${tr('For')} ${widget.selectedCrop} ${tr('Cultivation')}',
                      style: const TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              if (!_isLoading && _aiResponse.isNotEmpty)
                IconButton(
                  icon: Icon(
                    widget.isSpeaking ? Icons.stop_circle : Icons.volume_up,
                    color: widget.isSpeaking ? Colors.red : Colors.blue,
                  ),
                  onPressed: _speakResponse,
                  tooltip: widget.isSpeaking
                      ? tr('Stop reading')
                      : tr('Read aloud'),
                ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const Divider(height: 32),

          // Content
          Expanded(
            child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          tr('🤖 AI is generating detailed information...'),
                          style: Theme.of(context).textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tr('This may take 10-15 seconds'),
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : _errorMessage.isNotEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.red,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: _fetchAIResponse,
                          icon: const Icon(Icons.refresh),
                          label: Text(tr('Retry')),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.lightbulb_outline,
                                color: Colors.green.shade700,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  tr('AI-Generated Expert Advice'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        SelectableText(
                          _aiResponse,
                          style: const TextStyle(fontSize: 15, height: 1.6),
                        ),
                        const SizedBox(height: 24),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: Colors.blue.shade700,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  tr(
                                    'This information is AI-generated. Always consult with local agricultural experts for best results.',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.black87,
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
      ),
    );
  }
}
