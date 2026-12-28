// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../services/google_tts_service.dart';
import '../../../services/google_cloud_tts_service.dart';
import '/services/translation/translation_mixin.dart';

/// AgroAI Info Screen with Animated Introduction
/// Shows animated intro of features, then displays full feature list
class AgroAIInfoScreen extends StatefulWidget {
  const AgroAIInfoScreen({super.key});

  @override
  State<AgroAIInfoScreen> createState() => _AgroAIInfoScreenState();
}

class _AgroAIInfoScreenState extends State<AgroAIInfoScreen>
    with TickerProviderStateMixin, TranslationMixin {
  void _preloadAgroAIInfoTranslations() {
    preloadTranslations([
      // App bar and main titles
      'About AgroAI',
      'Voice Settings',
      'AgroAI Pro',
      'Your AI-Powered Farming Assistant',
      'Features',
      'AgroAI Pro helps you make better farming decisions with these powerful features:',
      'Skip Introduction',
      'Powered by Google Gemini AI',
      'Advanced AI technology to support farmers',
      'Smart Crop Advisory',
      'Voice Assistant',
      'Disease Detection',
      'Weather Intelligence',
      'Market Prices',
      'Finance & Insurance',
      'Government Schemes',
      'Agricultural Marketplace',
      'AI-powered recommendations for your crops',
      'Ask questions and get instant answers',
      'Identify crop diseases from photos',
      'Real-time weather forecasts',
      'Live agricultural market rates',
      'Loan and insurance information',
      'Access to farmer welfare programs',
      'Buy seeds, fertilizers, and equipment',
      'Overview',
      'How It Works',
      'Key Features',
      'Benefits',
      'Pro Tips',
      'Got It!',
      'Welcome to AgroAI',
      'Choose Your Voice Assistant',
      'Select a voice for your AI assistant:',
      'Female Voices',
      'Male Voices',
      'Close',
      'Debug Voices',
      'Available Voices on Device',
      'No voices found on this device',
      'Unknown',
      'Sophia',
      'Female',
      'Elegant and natural voice ⭐ (Recommended)',
      'Sarah',
      'Warm and friendly voice',
      'Alexander',
      'Male',
      'Natural and mature male ⭐ (Recommended)',
      'David',
      'Deep bass and authoritative 🎙️',
      'Voice changed to',
      '(Neural2 Premium)',
      '- Listen to the full test',
      'Stop',
      'Error changing voice:',
      'Error loading voices:',
      'Hello farmer! I am',
      ', your AgroAI Pro assistant with a deep and clear male voice. I am here to help you with all your farming needs, from crop advisory to weather forecasting, disease detection to market prices. My voice is designed to be natural and easy to understand. You can ask me any question about farming, and I will provide detailed answers. Let me know if you need any assistance with your agricultural activities.',
      'Hello! I am',
      ', your friendly AgroAI Pro assistant. I have a warm and natural voice to help you with all your farming needs. Whether you need crop advice, weather updates, disease detection, or market information, I am here to assist you. My voice is clear and easy to understand, making it perfect for getting quick farming information. Feel free to ask me anything about agriculture!',

      // Feature detail screen sections already in existing preloadTranslations

      // Feature detail screen - detailed descriptions for each feature
      'Access disease management and harvesting advice',
      'Crop-specific cultivation calendar',
      'NPK fertilizer recommendations',
      'Growth stage tracking',
      'Disease and pest prevention tips',
      'Harvesting and post-harvest guidance',
      'Increase crop yield by 20-30%',
      'Reduce input costs with optimized fertilizer use',
      'Plan farming activities in advance',
      'Minimize crop losses with preventive measures',
      'Check recommendations before each planting season',
      'Save frequently used crops for quick access',
      'Follow the NPK recommendations for best results',

      'Your personal farming expert available 24/7. Ask questions in your natural language and get instant voice responses powered by Google Gemini AI.',
      'Tap the voice button on home screen or search bar',
      'Ask your farming question in Hindi or English',
      'AI processes your query using Google Gemini',
      'Listen to the answer spoken back to you',
      'Continue conversation for follow-up questions',
      'Natural language understanding',
      'Multi-language support (Hindi, English)',
      'Text-to-speech responses',
      'Contextual conversation memory',
      'Farming-specific knowledge base',
      'Get instant answers while working in fields',
      'No need to type - hands-free operation',
      'Learn from AI farming expert anytime',
      'Quick decision-making support',
      'Speak clearly and avoid background noise',
      'Ask specific questions for better answers',
      'Use the voice assistant for quick queries on-the-go',

      'Identify crop diseases, pests, and nutrient deficiencies instantly by taking photos. Get accurate diagnosis and treatment recommendations.',
      'Take a clear photo of affected crop leaves or plant',
      'Upload the image to AI Disease Detection',
      'AI analyzes the image using computer vision',
      'Receive disease diagnosis with severity level',
      'Get treatment options: organic and chemical',
      'Real-time image analysis',
      'Disease identification with accuracy %',
      'Pest and insect detection',
      'Nutrient deficiency diagnosis',
      'Treatment recommendations with dosage',
      'Before/after comparison tracking',
      'Early disease detection saves crops',
      'Reduce crop loss by 40-60%',
      'Get expert diagnosis without field visit',
      'Choose between organic or chemical treatment',
      'Take photos in good lighting conditions',
      'Capture close-up of affected areas',
      'Upload multiple angles for better accuracy',

      'Access hyperlocal weather forecasts, hourly updates, and farming-specific weather advisories to plan your agricultural activities.',
      'View current weather on your home dashboard',
      'Check hourly forecast for next 24 hours',
      'See 7-day weather prediction',
      'Get spraying condition recommendations',
      'Receive rain alerts and notifications',
      'Hourly temperature and rainfall forecast',
      'Wind speed and humidity tracking',
      'Spraying suitability indicators',
      'UV index and sunshine duration',
      'Weather-based farming suggestions',
      'Plan irrigation schedules efficiently',
      'Choose best time for spraying pesticides',
      'Protect crops from adverse weather',
      'Optimize outdoor farming activities',
      'Check weather before applying fertilizers',
      'Avoid spraying during high wind conditions',
      'Enable weather notifications for timely alerts',

      'Get real-time agricultural commodity prices from nearby mandis and markets. Track price trends to make informed selling decisions.',
      'Navigate to Market Prices section',
      'Select your crop or commodity',
      'View current prices from nearby mandis',
      'Compare prices across different markets',
      'Track historical price trends',
      'Live mandi prices',
      'Price comparison across markets',
      'Historical price charts',
      'Price alerts for your crops',
      'Market arrival data',
      'Sell crops at best available prices',
      'Avoid middlemen exploitation',
      'Choose right time to sell produce',
      'Maximize profit margins',
      'Set price alerts for your main crops',
      'Check prices before harvesting',
      'Compare prices from multiple mandis before selling',

      'Access information about agricultural loans, crop insurance, and financial schemes designed for farmers.',
      'Browse available loan schemes',
      'Check eligibility criteria',
      'Calculate loan amounts and EMI',
      'Find nearby bank branches',
      'Apply for crop insurance online',
      'Kisan Credit Card (KCC) information',
      'Crop loan calculator',
      'Insurance premium calculator',
      'Bank branch locator',
      'Application status tracking',
      'Easy access to agricultural credit',
      'Protect crops against natural calamities',
      'Get financial support for farming',
      'Reduce financial risks',
      'Apply for crop insurance before sowing season',
      'Keep all land documents ready for loan applications',
      'Compare interest rates from different banks',

      'Stay updated with central and state government schemes for farmers including subsidies, welfare programs, and support initiatives.',
      'Browse active government schemes',
      'Check eligibility requirements',
      'Read scheme details and benefits',
      'Find application process information',
      'Get helpline and contact details',
      'PM-KISAN scheme information',
      'Subsidy programs for equipment',
      'Soil health card schemes',
      'Irrigation support programs',
      'State-specific farmer schemes',
      'Get direct benefit transfers (DBT)',
      'Access subsidies on farming inputs',
      'Avail free soil testing',
      'Get financial assistance for equipment',
      'Register for PM-KISAN if eligible',
      'Keep Aadhaar linked with bank account',
      'Check scheme deadlines regularly',

      'One-stop marketplace to buy quality seeds, fertilizers, pesticides, and farming equipment at competitive prices with doorstep delivery.',
      'Browse products by category',
      'Read product details and reviews',
      'Compare prices from different sellers',
      'Add items to cart',
      'Place order and track delivery',
      'Wide range of agricultural products',
      'Verified sellers and genuine products',
      'Product reviews and ratings',
      'Secure payment options',
      'Doorstep delivery tracking',
      'Buy quality products at fair prices',
      'Save time with home delivery',
      'Access products not available locally',
      'Get expert product recommendations',
      'Check product reviews before buying',
      'Compare prices from multiple sellers',
      'Order in bulk for better discounts',

      // Fallback messages
      'Feature information not available.',
      'Information coming soon...',
      'Feature details will be added',
      'Stay tuned for updates',
      'Check back later for more information',
    ]);
    debugPrint('✅ AgroAI Info Screen: All translations preloaded');
  }

  late AnimationController _logoController;
  late AnimationController _textController;
  late AnimationController _featureController;
  late Animation<double> _logoScale;
  late Animation<double> _logoRotation;
  late Animation<double> _textFade;
  late Animation<Offset> _textSlide;

  bool _showFeatureList = false;
  int _currentFeatureIndex = 0;

  final List<Map<String, String>> _features = [
    {
      'emoji': '🌾',
      'title': 'Smart Crop Advisory',
      'description': 'AI-powered recommendations for your crops',
      'color': '0xFF4CAF50',
    },
    {
      'emoji': '🤖',
      'title': 'Voice Assistant',
      'description': 'Ask questions and get instant answers',
      'color': '0xFF2196F3',
    },
    {
      'emoji': '📸',
      'title': 'Disease Detection',
      'description': 'Identify crop diseases from photos',
      'color': '0xFFE91E63',
    },
    {
      'emoji': '☀️',
      'title': 'Weather Intelligence',
      'description': 'Real-time weather forecasts',
      'color': '0xFFFF9800',
    },
    {
      'emoji': '💰',
      'title': 'Market Prices',
      'description': 'Live agricultural market rates',
      'color': '0xFF9C27B0',
    },
    {
      'emoji': '🏦',
      'title': 'Finance & Insurance',
      'description': 'Loan and insurance information',
      'color': '0xFF00BCD4',
    },
    {
      'emoji': '🎓',
      'title': 'Government Schemes',
      'description': 'Access to farmer welfare programs',
      'color': '0xFFFF5722',
    },
    {
      'emoji': '🛒',
      'title': 'Agricultural Marketplace',
      'description': 'Buy seeds, fertilizers, and equipment',
      'color': '0xFF8BC34A',
    },
  ];

  @override
  void initState() {
    super.initState();
    _preloadAgroAIInfoTranslations();
    _initAnimations();
    _startIntroSequence();
  }

  void _initAnimations() {
    // Logo animation
    _logoController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _logoScale = CurvedAnimation(
      parent: _logoController,
      curve: Curves.elasticOut,
    );
    _logoRotation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeInOut),
    );

    // Text animation
    _textController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _textFade = CurvedAnimation(parent: _textController, curve: Curves.easeIn);
    _textSlide = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _textController, curve: Curves.easeOutCubic),
        );

    // Feature animation
    _featureController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
  }

  void _startIntroSequence() async {
    // Animate logo
    await Future.delayed(const Duration(milliseconds: 300));
    _logoController.forward();

    // Animate title
    await Future.delayed(const Duration(milliseconds: 800));
    _textController.forward();

    // Show features one by one
    await Future.delayed(const Duration(milliseconds: 1200));
    _animateFeatures();
  }

  void _animateFeatures() async {
    for (int i = 0; i < _features.length; i++) {
      if (!mounted) return;
      setState(() {
        _currentFeatureIndex = i;
      });
      _featureController.reset();
      _featureController.forward();
      await Future.delayed(const Duration(milliseconds: 600));
    }

    // After all features shown, wait and show list
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    setState(() {
      _showFeatureList = true;
    });
  }

  @override
  void dispose() {
    _logoController.dispose();
    _textController.dispose();
    _featureController.dispose();
    super.dispose();
  }

  // Show voice settings dialog
  void _showVoiceSettings(BuildContext context) {
    showDialog(context: context, builder: (ctx) => const VoiceSettingsDialog());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(tr('About AgroAI')),
        elevation: 0,
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_voice_outlined),
            tooltip: tr('Voice Settings'),
            onPressed: () => _showVoiceSettings(context),
          ),
        ],
      ),
      body: _showFeatureList ? _buildFeatureList() : _buildAnimatedIntro(),
    );
  }

  // Animated Introduction Screen
  Widget _buildAnimatedIntro() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white,
            const Color(0xFFE8F5E9),
            const Color(0xFFE3F2FD),
          ],
        ),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  MediaQuery.of(context).size.height -
                  MediaQuery.of(context).padding.top -
                  kToolbarHeight,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 20),

                // Animated Logo
                ScaleTransition(
                  scale: _logoScale,
                  child: RotationTransition(
                    turns: _logoRotation,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF0F9D58), Color(0xFF4285F4)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x404285F4),
                            blurRadius: 30,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.auto_awesome,
                        color: Colors.white,
                        size: 60,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // Animated Title
                FadeTransition(
                  opacity: _textFade,
                  child: SlideTransition(
                    position: _textSlide,
                    child: Column(
                      children: [
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [Color(0xFF0F9D58), Color(0xFF4285F4)],
                          ).createShader(bounds),
                          child: Text(
                            tr('AgroAI Pro'),
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tr('Your AI-Powered Farming Assistant'),
                          style: const TextStyle(
                            fontSize: 16,
                            color: Color(0xFF666666),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                // Animated Feature Cards
                SizedBox(
                  height: 280,
                  child: Center(
                    child: _currentFeatureIndex < _features.length
                        ? _buildAnimatedFeatureCard(
                            _features[_currentFeatureIndex],
                          )
                        : const SizedBox(),
                  ),
                ),

                const SizedBox(height: 30),

                // Progress Indicator
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _features.length,
                    (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: index <= _currentFeatureIndex ? 12 : 8,
                      height: index <= _currentFeatureIndex ? 12 : 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: index <= _currentFeatureIndex
                            ? const Color(0xFF4285F4)
                            : const Color(0xFFBDBDBD),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Skip button
                TextButton(
                  onPressed: () {
                    setState(() {
                      _showFeatureList = true;
                    });
                  },
                  child: Text(
                    tr('Skip Introduction'),
                    style: const TextStyle(color: Color(0xFF666666)),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedFeatureCard(Map<String, String> feature) {
    return FadeTransition(
      opacity: _featureController,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.8, end: 1.0).animate(
          CurvedAnimation(parent: _featureController, curve: Curves.easeOut),
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 30),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Feature emoji
              Text(feature['emoji']!, style: const TextStyle(fontSize: 50)),
              const SizedBox(height: 12),
              // Feature title
              Text(
                tr(feature['title']!),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF212121),
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              // Feature description
              Text(
                tr(feature['description']!),
                style: const TextStyle(fontSize: 13, color: Color(0xFF666666)),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Feature List Screen (after animation)
  Widget _buildFeatureList() {
    return AnimatedOpacity(
      opacity: 1.0,
      duration: const Duration(milliseconds: 500),
      child: CustomScrollView(
        slivers: [
          // Header with logo
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0F9D58), Color(0xFF4285F4)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    tr('AgroAI Pro'),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('Your AI-Powered Farming Assistant'),
                    style: const TextStyle(fontSize: 14, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),

          // Features section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Features'),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF212121),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr(
                      'AgroAI Pro helps you make better farming decisions with these powerful features:',
                    ),
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF666666),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Feature list
          SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              return _buildFeatureListItem(_features[index], index);
            }, childCount: _features.length),
          ),

          // Footer
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.rocket_launch,
                    color: Color(0xFF4285F4),
                    size: 40,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr('Powered by Google Gemini AI'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF212121),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr('Advanced AI technology to support farmers'),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF666666),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],
      ),
    );
  }

  Widget _buildFeatureListItem(Map<String, String> feature, int index) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 300 + (index * 50)),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => FeatureDetailScreen(feature: feature),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE0E0E0), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(int.parse(feature['color']!)).withValues(alpha: 0.2),
                    Color(int.parse(feature['color']!)).withValues(alpha: 0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  feature['emoji']!,
                  style: const TextStyle(fontSize: 28),
                ),
              ),
            ),
            title: Text(
              tr(feature['title']!),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Color(0xFF212121),
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                tr(feature['description']!),
                style: const TextStyle(fontSize: 13, color: Color(0xFF666666)),
              ),
            ),
            trailing: Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Color(int.parse(feature['color']!)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Voice Settings Dialog
/// Allows users to select different voice models for the AI assistant
class VoiceSettingsDialog extends StatefulWidget {
  const VoiceSettingsDialog({super.key});

  @override
  State<VoiceSettingsDialog> createState() => _VoiceSettingsDialogState();
}

class _VoiceSettingsDialogState extends State<VoiceSettingsDialog>
    with TranslationMixin {
  String _selectedVoice = 'female5'; // Default voice - Sophia (Premium ⭐)

  final List<Map<String, dynamic>> _voiceModels = [
    // === FEMALE VOICES (Premium Selection) ===
    {
      'id': 'female5',
      'name': 'Sophia',
      'type': 'Female',
      'description': 'Elegant and natural voice ⭐ (Recommended)',
      'icon': Icons.star,
      'color': Color(0xFFC2185B),
    },
    {
      'id': 'female1',
      'name': 'Sarah',
      'type': 'Female',
      'description': 'Warm and friendly voice',
      'icon': Icons.woman,
      'color': Color(0xFFE91E63),
    },

    // === MALE VOICES (Premium Selection) ===
    {
      'id': 'male5',
      'name': 'Alexander',
      'type': 'Male',
      'description': 'Natural and mature male ⭐ (Recommended)',
      'icon': Icons.verified,
      'color': Color(0xFF1E88E5),
    },
    {
      'id': 'male1',
      'name': 'David',
      'type': 'Male',
      'description': 'Deep bass and authoritative �️',
      'icon': Icons.man,
      'color': Color(0xFF2196F3),
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadSelectedVoice();
  }

  Future<void> _loadSelectedVoice() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedVoice =
          prefs.getString('selected_voice_model') ??
          'female5'; // Default to Sophia (Premium)
      if (mounted) {
        setState(() {
          _selectedVoice = savedVoice;
        });
      }
    } catch (e) {
      // Use default premium voice if error
      if (mounted) {
        setState(() {
          _selectedVoice = 'female5'; // Sophia - Best natural voice
        });
      }
    }
  }

  Future<void> _saveVoiceSelection(String voiceId) async {
    try {
      // Stop any ongoing speech first
      final cloudTtsService = GoogleCloudTTSService();
      final deviceTtsService = GoogleTTSService();

      // Try Cloud TTS first
      await cloudTtsService.initialize();
      final bool useCloudTts = cloudTtsService.isInitialized;

      if (useCloudTts) {
        await cloudTtsService.stop();
      } else {
        await deviceTtsService.stop();
      }

      // Save to shared preferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_voice_model', voiceId);

      // Update voice model in appropriate service
      if (useCloudTts) {
        await cloudTtsService.setVoiceModel(voiceId);
      } else {
        await deviceTtsService.initialize();
        await deviceTtsService.setVoiceModel(voiceId);
      }

      // Update UI
      if (mounted) {
        setState(() {
          _selectedVoice = voiceId;
        });
      }

      // Wait a moment for voice to be configured
      await Future.delayed(const Duration(milliseconds: 300));

      // Test the voice with a sample - longer for better voice clarity
      final voiceModel = _voiceModels.firstWhere((v) => v['id'] == voiceId);
      final voiceName = voiceModel['name'];
      final isMale = voiceModel['type'] == 'Male';

      // Use different test messages for male and female voices - longer for natural human tone
      final testMessage = isMale
          ? '${tr("Hello farmer! I am")} $voiceName${tr(", your AgroAI Pro assistant with a deep and clear male voice. I am here to help you with all your farming needs, from crop advisory to weather forecasting, disease detection to market prices. My voice is designed to be natural and easy to understand. You can ask me any question about farming, and I will provide detailed answers. Let me know if you need any assistance with your agricultural activities.")}'
          : '${tr("Hello! I am")} $voiceName${tr(", your friendly AgroAI Pro assistant. I have a warm and natural voice to help you with all your farming needs. Whether you need crop advice, weather updates, disease detection, or market information, I am here to assist you. My voice is clear and easy to understand, making it perfect for getting quick farming information. Feel free to ask me anything about agriculture!")}';

      // Speak using appropriate service
      if (useCloudTts) {
        await cloudTtsService.speak(testMessage);
      } else {
        await deviceTtsService.speak(testMessage);
      }

      // Show confirmation
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${tr("Voice changed to")} $voiceName${useCloudTts ? " ${tr("(Neural2 Premium)")}" : ""} ${tr("- Listen to the full test")}',
            ),
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: tr('Stop'),
              onPressed: () {
                if (useCloudTts) {
                  cloudTtsService.stop();
                } else {
                  deviceTtsService.stop();
                }
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${tr("Error changing voice:")} ${e.toString()}'),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // Show available voices on device (for debugging)
  Future<void> _showAvailableVoices() async {
    try {
      final ttsService = GoogleTTSService();
      await ttsService.initialize();
      final voices = await ttsService.getDeviceVoices();

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(tr('Available Voices on Device')),
          content: SizedBox(
            width: double.maxFinite,
            child: voices.isEmpty
                ? Text(tr('No voices found on this device'))
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: voices.length,
                    itemBuilder: (context, index) {
                      final voice = voices[index];
                      return ListTile(
                        dense: true,
                        title: Text(
                          voice['name']?.toString() ?? tr('Unknown'),
                          style: const TextStyle(fontSize: 12),
                        ),
                        subtitle: Text(
                          voice['locale']?.toString() ?? tr('Unknown'),
                          style: const TextStyle(fontSize: 10),
                        ),
                      );
                    },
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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${tr("Error loading voices:")} ${e.toString()}'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header with gradient
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0F9D58), Color(0xFF4285F4)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.record_voice_over,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('Welcome to AgroAI'),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tr('Choose Your Voice Assistant'),
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Voice models list
            Container(
              constraints: const BoxConstraints(maxHeight: 400),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Select a voice for your AI assistant:'),
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF666666),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Female Voices Section
                    Text(
                      tr('Female Voices'),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF999999),
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._voiceModels
                        .where((v) => v['type'] == 'Female')
                        .map((voice) => _buildVoiceCard(voice)),

                    const SizedBox(height: 16),

                    // Male Voices Section
                    Text(
                      tr('Male Voices'),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF999999),
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._voiceModels
                        .where((v) => v['type'] == 'Male')
                        .map((voice) => _buildVoiceCard(voice)),
                  ],
                ),
              ),
            ),

            // Footer with close button
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: _showAvailableVoices,
                    icon: const Icon(Icons.info_outline, size: 18),
                    label: Text(tr('Debug Voices')),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF666666),
                    ),
                  ),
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
    );
  }

  Widget _buildVoiceCard(Map<String, dynamic> voice) {
    final isSelected = _selectedVoice == voice['id'];

    return GestureDetector(
      onTap: () => _saveVoiceSelection(voice['id']),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? voice['color'].withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? voice['color'] : const Color(0xFFE0E0E0),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: voice['color'].withOpacity(0.2),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ]
              : [],
        ),
        child: Row(
          children: [
            // Voice icon
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: voice['color'].withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(voice['icon'], color: voice['color'], size: 28),
            ),
            const SizedBox(width: 16),

            // Voice details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        tr(voice['name']),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? voice['color']
                              : const Color(0xFF212121),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: voice['color'].withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tr(voice['type']),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: voice['color'],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr(voice['description']),
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF666666),
                    ),
                  ),
                ],
              ),
            ),

            // Selection indicator
            if (isSelected)
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: voice['color'],
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 16),
              )
            else
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFBDBDBD), width: 2),
                  shape: BoxShape.circle,
                ),
                child: const SizedBox(width: 16, height: 16),
              ),
          ],
        ),
      ),
    );
  }
}

/// Feature Detail Screen
/// Shows detailed information about each AgroAI feature with how it works
class FeatureDetailScreen extends StatefulWidget {
  final Map<String, String> feature;

  const FeatureDetailScreen({super.key, required this.feature});

  @override
  State<FeatureDetailScreen> createState() => _FeatureDetailScreenState();
}

class _FeatureDetailScreenState extends State<FeatureDetailScreen>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final featureDetails = _getFeatureDetails(widget.feature['title']!);
    final color = Color(int.parse(widget.feature['color']!));

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          // App Bar with gradient
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: color,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, color.withValues(alpha: 0.7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 40),
                    Text(
                      widget.feature['emoji']!,
                      style: const TextStyle(fontSize: 60),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tr(widget.feature['title']!),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      child: Text(
                        tr(widget.feature['description']!),
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Overview Section
                  _buildSection(
                    icon: Icons.info_outline,
                    title: tr('Overview'),
                    content: tr(featureDetails['overview']!),
                    color: color,
                  ),

                  const SizedBox(height: 24),

                  // How It Works Section
                  _buildSection(
                    icon: Icons.settings_suggest_outlined,
                    title: tr('How It Works'),
                    content: '',
                    color: color,
                  ),
                  const SizedBox(height: 12),
                  ...List.generate(
                    featureDetails['steps']!.length,
                    (index) => _buildStepCard(
                      index + 1,
                      tr(featureDetails['steps']![index]),
                      color,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Key Features Section
                  _buildSection(
                    icon: Icons.star_outline,
                    title: tr('Key Features'),
                    content: '',
                    color: color,
                  ),
                  const SizedBox(height: 12),
                  ...featureDetails['keyFeatures']!.map(
                    (feature) => _buildBulletPoint(tr(feature), color),
                  ),

                  const SizedBox(height: 24),

                  // Benefits Section
                  _buildSection(
                    icon: Icons.thumb_up_outlined,
                    title: tr('Benefits'),
                    content: '',
                    color: color,
                  ),
                  const SizedBox(height: 12),
                  ...featureDetails['benefits']!.map(
                    (benefit) => _buildBulletPoint(tr(benefit), color),
                  ),

                  const SizedBox(height: 24),

                  // Tips Section
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: color.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.lightbulb_outline, color: color),
                            const SizedBox(width: 8),
                            Text(
                              tr('Pro Tips'),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF212121),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ...featureDetails['tips']!.map(
                          (tip) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '💡 ',
                                  style: TextStyle(fontSize: 16),
                                ),
                                Expanded(
                                  child: Text(
                                    tr(tip),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Color(0xFF424242),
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

                  const SizedBox(height: 32),

                  // CTA Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                      child: Text(
                        tr('Got It!'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required IconData icon,
    required String title,
    required String content,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF212121),
              ),
            ),
          ],
        ),
        if (content.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            content,
            style: const TextStyle(
              fontSize: 15,
              color: Color(0xFF666666),
              height: 1.6,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStepCard(int step, String description, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Center(
              child: Text(
                '$step',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              description,
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF424242),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBulletPoint(String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF424242),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _getFeatureDetails(String featureTitle) {
    switch (featureTitle) {
      case 'Smart Crop Advisory':
        return {
          'overview':
              'Get AI-powered recommendations for crop selection, planting schedules, and cultivation practices tailored to your location and soil conditions.',
          'steps': [
            'Enter your crop name or select from popular crops',
            'AI analyzes your location, season, and soil type',
            'Receive detailed cultivation guide with NPK requirements',
            'Get growth stage information and care tips',
            'Access disease management and harvesting advice',
          ],
          'keyFeatures': [
            'Crop-specific cultivation calendar',
            'NPK fertilizer recommendations',
            'Growth stage tracking',
            'Disease and pest prevention tips',
            'Harvesting and post-harvest guidance',
          ],
          'benefits': [
            'Increase crop yield by 20-30%',
            'Reduce input costs with optimized fertilizer use',
            'Plan farming activities in advance',
            'Minimize crop losses with preventive measures',
          ],
          'tips': [
            'Check recommendations before each planting season',
            'Save frequently used crops for quick access',
            'Follow the NPK recommendations for best results',
          ],
        };

      case 'Voice Assistant':
        return {
          'overview':
              'Your personal farming expert available 24/7. Ask questions in your natural language and get instant voice responses powered by Google Gemini AI.',
          'steps': [
            'Tap the voice button on home screen or search bar',
            'Ask your farming question in Hindi or English',
            'AI processes your query using Google Gemini',
            'Listen to the answer spoken back to you',
            'Continue conversation for follow-up questions',
          ],
          'keyFeatures': [
            'Natural language understanding',
            'Multi-language support (Hindi, English)',
            'Text-to-speech responses',
            'Contextual conversation memory',
            'Farming-specific knowledge base',
          ],
          'benefits': [
            'Get instant answers while working in fields',
            'No need to type - hands-free operation',
            'Learn from AI farming expert anytime',
            'Quick decision-making support',
          ],
          'tips': [
            'Speak clearly and avoid background noise',
            'Ask specific questions for better answers',
            'Use the voice assistant for quick queries on-the-go',
          ],
        };

      case 'Disease Detection':
        return {
          'overview':
              'Identify crop diseases, pests, and nutrient deficiencies instantly by taking photos. Get accurate diagnosis and treatment recommendations.',
          'steps': [
            'Take a clear photo of affected crop leaves or plant',
            'Upload the image to AI Disease Detection',
            'AI analyzes the image using computer vision',
            'Receive disease diagnosis with severity level',
            'Get treatment options: organic and chemical',
          ],
          'keyFeatures': [
            'Real-time image analysis',
            'Disease identification with accuracy %',
            'Pest and insect detection',
            'Nutrient deficiency diagnosis',
            'Treatment recommendations with dosage',
            'Before/after comparison tracking',
          ],
          'benefits': [
            'Early disease detection saves crops',
            'Reduce crop loss by 40-60%',
            'Get expert diagnosis without field visit',
            'Choose between organic or chemical treatment',
          ],
          'tips': [
            'Take photos in good lighting conditions',
            'Capture close-up of affected areas',
            'Upload multiple angles for better accuracy',
          ],
        };

      case 'Weather Intelligence':
        return {
          'overview':
              'Access hyperlocal weather forecasts, hourly updates, and farming-specific weather advisories to plan your agricultural activities.',
          'steps': [
            'View current weather on your home dashboard',
            'Check hourly forecast for next 24 hours',
            'See 7-day weather prediction',
            'Get spraying condition recommendations',
            'Receive rain alerts and notifications',
          ],
          'keyFeatures': [
            'Hourly temperature and rainfall forecast',
            'Wind speed and humidity tracking',
            'Spraying suitability indicators',
            'UV index and sunshine duration',
            'Weather-based farming suggestions',
          ],
          'benefits': [
            'Plan irrigation schedules efficiently',
            'Choose best time for spraying pesticides',
            'Protect crops from adverse weather',
            'Optimize outdoor farming activities',
          ],
          'tips': [
            'Check weather before applying fertilizers',
            'Avoid spraying during high wind conditions',
            'Enable weather notifications for timely alerts',
          ],
        };

      case 'Market Prices':
        return {
          'overview':
              'Get real-time agricultural commodity prices from nearby mandis and markets. Track price trends to make informed selling decisions.',
          'steps': [
            'Navigate to Market Prices section',
            'Select your crop or commodity',
            'View current prices from nearby mandis',
            'Compare prices across different markets',
            'Track historical price trends',
          ],
          'keyFeatures': [
            'Live mandi prices',
            'Price comparison across markets',
            'Historical price charts',
            'Price alerts for your crops',
            'Market arrival data',
          ],
          'benefits': [
            'Sell crops at best available prices',
            'Avoid middlemen exploitation',
            'Choose right time to sell produce',
            'Maximize profit margins',
          ],
          'tips': [
            'Set price alerts for your main crops',
            'Check prices before harvesting',
            'Compare prices from multiple mandis before selling',
          ],
        };

      case 'Finance & Insurance':
        return {
          'overview':
              'Access information about agricultural loans, crop insurance, and financial schemes designed for farmers.',
          'steps': [
            'Browse available loan schemes',
            'Check eligibility criteria',
            'Calculate loan amounts and EMI',
            'Find nearby bank branches',
            'Apply for crop insurance online',
          ],
          'keyFeatures': [
            'Kisan Credit Card (KCC) information',
            'Crop loan calculator',
            'Insurance premium calculator',
            'Bank branch locator',
            'Application status tracking',
          ],
          'benefits': [
            'Easy access to agricultural credit',
            'Protect crops against natural calamities',
            'Get financial support for farming',
            'Reduce financial risks',
          ],
          'tips': [
            'Apply for crop insurance before sowing season',
            'Keep all land documents ready for loan applications',
            'Compare interest rates from different banks',
          ],
        };

      case 'Government Schemes':
        return {
          'overview':
              'Stay updated with central and state government schemes for farmers including subsidies, welfare programs, and support initiatives.',
          'steps': [
            'Browse active government schemes',
            'Check eligibility requirements',
            'Read scheme details and benefits',
            'Find application process information',
            'Get helpline and contact details',
          ],
          'keyFeatures': [
            'PM-KISAN scheme information',
            'Subsidy programs for equipment',
            'Soil health card schemes',
            'Irrigation support programs',
            'State-specific farmer schemes',
          ],
          'benefits': [
            'Get direct benefit transfers (DBT)',
            'Access subsidies on farming inputs',
            'Avail free soil testing',
            'Get financial assistance for equipment',
          ],
          'tips': [
            'Register for PM-KISAN if eligible',
            'Keep Aadhaar linked with bank account',
            'Check scheme deadlines regularly',
          ],
        };

      case 'Agricultural Marketplace':
        return {
          'overview':
              'One-stop marketplace to buy quality seeds, fertilizers, pesticides, and farming equipment at competitive prices with doorstep delivery.',
          'steps': [
            'Browse products by category',
            'Read product details and reviews',
            'Compare prices from different sellers',
            'Add items to cart',
            'Place order and track delivery',
          ],
          'keyFeatures': [
            'Wide range of agricultural products',
            'Verified sellers and genuine products',
            'Product reviews and ratings',
            'Secure payment options',
            'Doorstep delivery tracking',
          ],
          'benefits': [
            'Buy quality products at fair prices',
            'Save time with home delivery',
            'Access products not available locally',
            'Get expert product recommendations',
          ],
          'tips': [
            'Check product reviews before buying',
            'Compare prices from multiple sellers',
            'Order in bulk for better discounts',
          ],
        };

      default:
        return {
          'overview': 'Feature information not available.',
          'steps': ['Information coming soon...'],
          'keyFeatures': ['Feature details will be added'],
          'benefits': ['Stay tuned for updates'],
          'tips': ['Check back later for more information'],
        };
    }
  }
}
