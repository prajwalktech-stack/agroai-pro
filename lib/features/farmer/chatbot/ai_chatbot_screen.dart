// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '/app/local_store.dart';
import '/services/translation/translation_mixin.dart';
import 'services/gemini_service.dart';
import 'services/voice_service.dart';
import 'services/ai_response_parser.dart';
import 'services/dynamic_data_service.dart';
import 'widgets/ai_response_widgets.dart';

/// AgroAI Chat - Google Gemini-Style Design
/// Clean, minimal interface with centered sparkle icon
/// Matches the design from home dashboard search

class AiChatbotScreen extends StatefulWidget {
  const AiChatbotScreen({super.key});

  @override
  State<AiChatbotScreen> createState() => _AiChatbotScreenState();
}

class _AiChatbotScreenState extends State<AiChatbotScreen>
    with TickerProviderStateMixin, TranslationMixin {
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _messageFocus = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final GeminiService _geminiService = GeminiService();
  final VoiceService _voiceService = VoiceService();
  // Note: Using DynamicDataService for all real-time data now

  // Vibrant Gradient Color Palette
  static const Color geminiBlue = Color(
    0xFF00C2FF,
  ); // Bright Electric Blue (Start)
  static const Color geminiPurple = Color(
    0xFF7A3FFF,
  ); // Vivid Purple/Indigo (Middle)
  static const Color geminiPink = Color(
    0xFFFF3BE0,
  ); // Bright Magenta/Pink (End)
  static const Color geminiLightPurple = Color(
    0xFF9D6FFF,
  ); // Light Purple variant
  static const Color geminiDeepPurple = Color(
    0xFF5A1FFF,
  ); // Deep Purple variant

  bool _isLoading = false;
  String? _aiResponse;
  String? _userQuery;
  String? _errorMessage;
  Map<String, dynamic>? _parsedResponseData; // Store parsed structured data

  // Current conversation messages (for displaying like Gemini)
  final List<Map<String, dynamic>> _currentConversation = [];

  // User data
  User? _currentUser;
  String _userName = 'Farmer'; // Default friendly name

  // Chat history - stores full conversation sessions
  List<Map<String, dynamic>> _chatHistory = [];

  // Current session ID
  String _currentSessionId = '';

  // Text-to-Speech state
  bool _isSpeaking = false;

  // Voice input state
  bool _isRecording = false;

  // Conversational mode - continuous voice conversation
  bool _isConversationalMode = false;

  // Introduction animation
  bool _showIntro = true;
  late AnimationController _introController;
  late Animation<double> _introFadeAnimation;
  late Animation<Offset> _introSlideAnimation;

  late AnimationController _sparkleController;
  late Animation<double> _sparkleAnimation;

  @override
  void initState() {
    super.initState();
    _initializeLanguageAndServices();
    _loadUserData();
    _loadChatHistory();
    _preloadChatbotTranslations();

    // Generate unique session ID for this conversation
    _currentSessionId = DateTime.now().millisecondsSinceEpoch.toString();

    // Introduction animation controller
    _introController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _introFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _introSlideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _introController,
            curve: const Interval(0.2, 0.8, curve: Curves.easeOut),
          ),
        );

    // Sparkle animation
    _sparkleController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    _sparkleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _sparkleController, curve: Curves.easeInOut),
    );

    // Start intro animation
    _introController.forward();

    // Auto-hide intro after 3 seconds
    Future.delayed(const Duration(milliseconds: 3500), () {
      if (mounted) {
        setState(() {
          _showIntro = false;
        });
      }
    });
  }

  /// Initialize language and services with proper language configuration
  Future<void> _initializeLanguageAndServices() async {
    try {
      // Load user's selected language
      final prefs = await SharedPreferences.getInstance();
      final languageCode = prefs.getString('selected_language') ?? 'en';

      debugPrint(
        '🌐 CHATBOT: Loading language from SharedPreferences: $languageCode',
      );

      // Configure Gemini service with language
      _geminiService.setLanguage(languageCode);
      debugPrint('✅ CHATBOT: GeminiService language set to: $languageCode');

      // Initialize voice service
      await _voiceService.initialize();

      // Start chat session with language-aware prompts
      _geminiService.startNewChat();

      debugPrint(
        '✅ CHATBOT: All language services initialized successfully: $languageCode',
      );
    } catch (e) {
      debugPrint('❌ CHATBOT: Language initialization failed: $e');
      // Fallback to defaults
      await _voiceService.initialize();
      _geminiService.startNewChat();
    }
  }

  void _preloadChatbotTranslations() {
    // App branding and titles
    tr('AgroAI');
    tr('AgroAI Search');
    tr('Welcome to AgroAI');
    tr('Your AI farming assistant');
    tr('AI Chatbot');
    tr('Chat');
    tr('Assistant');

    // Navigation & Menu
    tr('Menu');
    tr('Profile');
    tr('Close');
    tr('Sign Out');
    tr('Logout');
    tr('Exit');
    tr('Back');
    tr('New Chat');
    tr('Start New Chat');
    tr('Chat History');
    tr('History');
    tr('Clear Chat History');
    tr('Delete History');
    tr('No chat history yet');
    tr('No conversations');
    tr('Empty history');
    tr('Start chatting with AgroAI!');
    tr('Untitled Chat');
    tr('AgroAI Chat');
    tr('conversations');
    tr('Ask AgroAI Anything');
    tr('Clear all history');
    tr('Natural Conversations');
    tr('Ask questions in your own words');
    tr('Access your previous conversations');
    tr('Get instant farming advice');
    tr('Get Started');
    tr('New Chat');
    tr('message');
    tr('messages');
    tr('Speaking');
    tr('Listen');
    tr('Stop');
    tr('Recently');

    // Dialog messages
    tr(
      'Are you sure you want to delete all your chat history? This action cannot be undone.',
    );
    tr('Confirm deletion');
    tr('Cannot be undone');
    tr('Cancel');
    tr('Delete All');
    tr('Clear All');
    tr('Remove All');
    tr('Chat history cleared');
    tr('History deleted');
    tr('All chats removed');

    // Voice & TTS
    tr('Voice Input');
    tr('Voice');
    tr('Microphone');
    tr('Stop Recording');
    tr('Stop Listening');
    tr('Read Aloud');
    tr('Speak');
    tr('Text to Speech');
    tr('Stop Reading');
    tr('Stop Speaking');
    tr('No response to read');
    tr('Nothing to read');
    tr('Failed to read response');
    tr('Speech failed');
    tr(
      'Unable to initialize voice input. Please check microphone permissions.',
    );
    tr('Microphone permission required');
    tr('Voice Assistant');
    tr('Voice Mode');
    tr('Conversational Mode');
    tr('Speak naturally, get answers');
    tr('Talk to AgroAI');
    tr('Conversation ended. Voice mode stopped.');
    tr('Voice conversation ended');
    tr('Recording...');
    tr('Listening...');
    tr('Speaking...');

    // Image upload
    tr('Upload Image');
    tr('Add Image');
    tr('Select Image Source');
    tr('Choose Source');
    tr('Camera');
    tr('Take Photo');
    tr('Gallery');
    tr('Photo Library');
    tr('Choose from Library');
    tr('Analyzing image...');
    tr('Processing image...');
    tr('📸 Image Analysis');
    tr('Image Analysis');
    tr('Photo Analysis');
    tr('Upload photos for AI diagnosis');
    tr('Analyze crop images');
    tr('Failed to analyze image. Please try again.');
    tr('Image analysis failed');
    tr('Cannot process image');

    // Input & Actions
    tr('Type your question...');
    tr('Ask a question...');
    tr('Message...');
    tr('Type here...');
    tr('Send');
    tr('Submit');
    tr('Ask');
    tr('Share');
    tr('Share Response');
    tr('Copy');
    tr('Copy Text');
    tr('Copied to clipboard');
    tr('Text copied');
    tr('Try Again');
    tr('Retry');
    tr('Resend');

    // AI responses
    tr('Get instant answers powered by Gemini AI');
    tr('Gemini AI powered');
    tr('AI Assistant');
    tr('AgroAI is thinking...');
    tr('Generating response...');
    tr('AI is processing...');
    tr('Failed to get response. Please try again.');
    tr('Response failed');
    tr('Cannot get answer');
    tr('Smart Answers');
    tr('Intelligent Responses');
    tr('Get expert farming advice instantly');
    tr('Expert advice');
    tr('Farming tips');

    // Product information
    tr('Product Details');
    tr('Product Info');
    tr('Loading product information...');
    tr('Fetching product data...');
    tr('View More');
    tr('See Details');
    tr('More Info');
    tr('Search Google');
    tr('Google Search');
    tr('Search Images');
    tr('Could not fetch product details');
    tr('Product info unavailable');
    tr('Cannot load product');

    // Features
    tr('Real-Time Data');
    tr('Live Data');
    tr('Current Information');
    tr('Live weather, prices, and market info');
    tr('Real-time updates');
    tr('Latest information');

    // Suggested prompts
    tr('Suggested Prompts');
    tr('Quick Questions');
    tr('Try Asking');
    tr('What crop should I plant this season?');
    tr('Best crops for this season?');
    tr('🌾 Best fertilizers for rice?');
    tr('Rice fertilizers?');
    tr('☀️ How to protect crops from heat?');
    tr('Protect from heat?');
    tr('🐛 Common pests in my area?');
    tr('Local pests?');
    tr('💰 Current market prices?');
    tr('Market prices?');
    tr('🚜 Modern farming techniques?');
    tr('Farming techniques?');

    // Conversational phrases
    tr('Hello');
    tr('Hi');
    tr('Hey');
    tr('Good morning');
    tr('Good afternoon');
    tr('Good evening');
    tr('Good night');
    tr('How can I help you?');
    tr('What can I do for you?');
    tr('Ask me anything');
    tr('Any questions?');
    tr('I\'m here to help');
    tr('Ready to assist');
    tr('Let me check that for you');
    tr('Checking...');
    tr('Here\'s what I found');
    tr('Here are the results');
    tr('Is there anything else?');
    tr('Anything else?');
    tr('You\'re welcome');
    tr('My pleasure');
    tr('Happy farming');
    tr('Good luck');
    tr('Take care');
    tr('Stay safe');
    tr('Goodbye');
    tr('Bye');
    tr('See you');

    // Error messages
    tr('Something went wrong');
    tr('Error occurred');
    tr('Please try again');
    tr('Try again later');
    tr('Connection error');
    tr('Network error');
    tr('No internet connection');
    tr('Offline');
    tr('No connection');

    // Status messages
    tr('Loading...');
    tr('Processing...');
    tr('Sending...');
    tr('Analyzing...');
    tr('Searching...');
    tr('Thinking...');
    tr('Working...');
    tr('Please wait...');

    // Feature descriptions
    tr('Powered by Gemini AI');
    tr('Gemini AI');
    tr('AI Technology');
    tr('Voice recognition enabled');
    tr('Voice input available');
    tr('Image analysis available');
    tr('Photo analysis');
    tr('Real-time weather data');
    tr('Live weather');
    tr('Market price updates');
    tr('Price information');
    tr('Expert farming advice');
    tr('Professional tips');
    tr('Multilingual support');
    tr('Multiple languages');
    tr('Offline mode available');
    tr('Works offline');

    // Session and time
    tr('Today');
    tr('Yesterday');
    tr('This week');
    tr('Last week');
    tr('This month');
    tr('Last month');
    tr('Just now');
    tr('minutes ago');
    tr('hours ago');
    tr('days ago');

    // User info
    tr('Farmer');
    tr('User');
    tr('Guest');
    tr('Account');
    tr('Settings');
    tr('Preferences');

    // Actions
    tr('Delete');
    tr('Remove');
    tr('Edit');
    tr('Save');
    tr('Confirm');
    tr('Yes');
    tr('No');
    tr('OK');
    tr('Done');

    debugPrint('✅ AI Chatbot Screen: All translations preloaded');
  }

  Future<void> _speakResponse() async {
    if (_aiResponse == null || _aiResponse!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('No response to read')),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_isSpeaking) {
      // Stop speaking if already speaking
      await _voiceService.stopSpeaking();
      setState(() {
        _isSpeaking = false;
      });
      return;
    }

    setState(() {
      _isSpeaking = true;
    });

    HapticFeedback.lightImpact();

    // Remove emojis before speaking for better TTS experience
    final textToSpeak = _removeEmojisForSpeech(_aiResponse!);

    try {
      await _voiceService.speak(textToSpeak);
      // Note: Speech completion is handled by VoiceService internally
      // We'll manually reset state after a delay as a fallback
      Future.delayed(Duration(seconds: (textToSpeak.length / 10).ceil()), () {
        if (mounted) {
          setState(() {
            _isSpeaking = false;
          });
        }
      });
    } catch (e) {
      debugPrint('Speech failed: $e');
      if (mounted) {
        setState(() {
          _isSpeaking = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('Failed to read response')),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _loadUserData() async {
    _currentUser = FirebaseAuth.instance.currentUser;

    // Load user profile to get name
    try {
      final profile = await LocalStore.loadProfile();
      if (profile != null && profile['name'] != null) {
        final name = profile['name'] as String;
        if (name.trim().isNotEmpty) {
          setState(() {
            _userName = name
                .trim()
                .split(' ')
                .first; // Use first name for friendliness
          });
          debugPrint('👤 User name loaded: $_userName');
        }
      }
    } catch (e) {
      debugPrint('⚠️ Could not load user name: $e');
    }

    if (_currentUser != null && mounted) {
      setState(() {});
    }
  }

  Future<void> _loadChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final historyJson = prefs.getString('agroai_chat_sessions');

    if (historyJson != null && historyJson.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(historyJson);
        setState(() {
          _chatHistory = decoded.map((session) {
            return {
              'sessionId': session['sessionId'] ?? '',
              'title': session['title'] ?? 'Untitled Chat',
              'timestamp':
                  session['timestamp'] ?? DateTime.now().toIso8601String(),
              'messages':
                  (session['messages'] as List?)?.map((msg) {
                    return {
                      'type': msg['type'] ?? 'user',
                      'message': msg['message'] ?? '',
                    };
                  }).toList() ??
                  [],
            };
          }).toList();
        });
      } catch (e) {
        debugPrint('Error loading chat history: $e');
        setState(() {
          _chatHistory = [];
        });
      }
    }
  }

  Future<void> _saveChatHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Find or create current session in history
      final existingIndex = _chatHistory.indexWhere(
        (session) => session['sessionId'] == _currentSessionId,
      );

      // Generate title from first user message
      String title = tr('New Chat');
      if (_currentConversation.isNotEmpty) {
        final firstUserMsg = _currentConversation.firstWhere(
          (msg) => msg['type'] == 'user',
          orElse: () => {'message': tr('New Chat')},
        );
        title = (firstUserMsg['message'] as String).length > 50
            ? '${(firstUserMsg['message'] as String).substring(0, 50)}...'
            : firstUserMsg['message'] as String;
      }

      // Create session data
      final sessionData = {
        'sessionId': _currentSessionId,
        'title': title,
        'timestamp': DateTime.now().toIso8601String(),
        'messages': _currentConversation.map((msg) {
          return {'type': msg['type'], 'message': msg['message']};
        }).toList(),
      };

      if (existingIndex >= 0) {
        // Update existing session
        _chatHistory[existingIndex] = sessionData;
      } else {
        // Add new session at the beginning
        _chatHistory.insert(0, sessionData);
      }

      // Keep only last 50 sessions
      if (_chatHistory.length > 50) {
        _chatHistory = _chatHistory.sublist(0, 50);
      }

      // Save to SharedPreferences
      await prefs.setString('agroai_chat_sessions', jsonEncode(_chatHistory));
    } catch (e) {
      debugPrint('Error saving chat history: $e');
    }
  }

  Future<void> _clearChatHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Clear Chat History')),
        content: Text(
          tr(
            'Are you sure you want to delete all your chat history? This action cannot be undone.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: Text(tr('Delete All')),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('agroai_chat_sessions');
      setState(() {
        _chatHistory = [];
        _aiResponse = null;
        _userQuery = null;
        _errorMessage = null;
        _currentConversation.clear();
        // Generate new session ID
        _currentSessionId = DateTime.now().millisecondsSinceEpoch.toString();
      });
      // Clear Gemini chat context and start fresh
      _geminiService.clearChat();
      _geminiService.startNewChat();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('Chat history cleared')),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _messageFocus.dispose();
    _scrollController.dispose();
    _introController.dispose();
    _sparkleController.dispose();
    _voiceService.dispose();
    _geminiService.dispose();
    super.dispose();
  }

  Future<void> _startVoiceInput() async {
    debugPrint('🎤 _startVoiceInput called');
    debugPrint(
      '   Current state: recording=$_isRecording, conversational=$_isConversationalMode, speaking=$_isSpeaking',
    );

    // Don't start if AI is speaking
    if (_isSpeaking) {
      debugPrint('⚠️ AI is speaking, not starting voice input');
      return;
    }

    if (_isRecording) {
      // Stop recording and exit conversational mode
      debugPrint('🛑 Stopping voice input...');
      await _voiceService.stopListening();
      setState(() {
        _isRecording = false;
        _isConversationalMode = false;
      });
      return;
    }

    // Start recording
    HapticFeedback.mediumImpact();
    debugPrint('🎤 Initializing voice service...');

    // Reinitialize for better reliability
    final initialized = await _voiceService.initialize();
    if (!initialized) {
      debugPrint('❌ Voice service initialization failed');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Unable to initialize voice input. Please check microphone permissions.',
              ),
            ),
            duration: Duration(seconds: 3),
          ),
        );
      }
      return;
    }

    debugPrint('✅ Voice service initialized');
    setState(() {
      _isRecording = true;
      _isConversationalMode = true; // Enable conversational mode
    });

    debugPrint('🎙️ Starting to listen...');
    try {
      await _voiceService.startListening(
        onResult: (recognizedText) {
          debugPrint('📝 Voice recognized: "$recognizedText"');

          if (!mounted) {
            debugPrint('⚠️ Widget unmounted, ignoring result');
            return;
          }

          setState(() {
            _messageController.text = recognizedText;
            _isRecording = false;
          });

          // Automatically send the message after voice input
          if (recognizedText.isNotEmpty) {
            debugPrint('📤 Sending message: "$recognizedText"');
            _sendMessage();
          } else {
            debugPrint('⚠️ Empty recognition result');
          }
        },
        locale: 'en-IN', // Default to English, can be made configurable
      );
      debugPrint('✅ Listening started successfully');
    } catch (e) {
      debugPrint('❌ Error starting voice input: $e');
      if (mounted) {
        setState(() {
          _isRecording = false;
          _isConversationalMode = false;
        });
      }
    }
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    setState(() {
      _isLoading = true;
      _userQuery = message;
      _aiResponse = null;
      _errorMessage = null;
      _showIntro = false; // Hide intro when user sends message
    });

    _messageController.clear();
    HapticFeedback.lightImpact();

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

    try {
      // DYNAMIC REAL-TIME DATA FETCHING
      // Analyze user query and fetch relevant real-time data
      String contextData = '';
      Map<String, dynamic> realTimeData = {};
      final messageLower = message.toLowerCase();

      // 1. Weather Data - Auto-fetch if weather-related query
      if (messageLower.contains('weather') ||
          messageLower.contains('temperature') ||
          messageLower.contains('rain') ||
          messageLower.contains('climate') ||
          messageLower.contains('forecast')) {
        debugPrint('🌤️ Weather query detected - fetching real-time data...');

        try {
          final weatherData = await DynamicDataService.fetchWeatherData();
          if (weatherData != null) {
            realTimeData['weather'] = weatherData;
            contextData += '\n\n[REAL-TIME WEATHER DATA]';
            contextData += '\nLocation: ${weatherData['location']}';
            contextData += '\nTemperature: ${weatherData['temperature']}°C';
            contextData += '\nHumidity: ${weatherData['humidity']}%';
            contextData += '\nWind: ${weatherData['wind']} km/h';
            contextData += '\nCondition: ${weatherData['condition']}';
            contextData += '\nFarming Advice: ${weatherData['advice']}';
            debugPrint('✅ Weather data fetched: ${weatherData['location']}');
          } else {
            contextData +=
                '\n\n[Note: Weather data unavailable - location services may be disabled]';
          }
        } catch (e) {
          debugPrint('❌ Error fetching weather: $e');
        }
      }

      // 2. Equipment/Product Data - Auto-fetch if asking about products
      if (messageLower.contains('tractor') ||
          messageLower.contains('seed') ||
          messageLower.contains('fertilizer') ||
          messageLower.contains('pesticide') ||
          messageLower.contains('equipment') ||
          messageLower.contains('machinery')) {
        debugPrint('🚜 Equipment query detected - fetching product data...');

        try {
          String category = 'equipment';
          if (messageLower.contains('tractor')) {
            category = 'tractor';
          } else if (messageLower.contains('seed')) {
            category = 'seed';
          } else if (messageLower.contains('fertilizer')) {
            category = 'fertilizer';
          } else if (messageLower.contains('pesticide') ||
              messageLower.contains('insecticide')) {
            category = 'pesticide';
          } else if (messageLower.contains('machinery') ||
              messageLower.contains('harvester') ||
              messageLower.contains('tiller')) {
            category = 'machinery';
          } else if (messageLower.contains('irrigation') ||
              messageLower.contains('sprinkler') ||
              messageLower.contains('drip') ||
              messageLower.contains('pump')) {
            category = 'irrigation';
          } else if (messageLower.contains('tool') ||
              messageLower.contains('spade') ||
              messageLower.contains('shears') ||
              messageLower.contains('wheelbarrow')) {
            category = 'tools';
          }

          final equipmentData = await DynamicDataService.fetchEquipmentData(
            category,
            message,
          );

          if (equipmentData != null && equipmentData['products'] != null) {
            realTimeData['equipment'] = equipmentData;
            contextData += '\n\n[REAL-TIME PRODUCT DATA AVAILABLE]';
            contextData += '\nCategory: ${equipmentData['category']}';
            contextData +=
                '\nProducts: ${equipmentData['totalResults']} available';
            debugPrint(
              '✅ Equipment data fetched: ${equipmentData['totalResults']} products',
            );
          }
        } catch (e) {
          debugPrint('❌ Error fetching equipment data: $e');
        }
      }

      // 3. Nearby Locations - Auto-fetch if asking about stores/showrooms
      if (messageLower.contains('near') ||
          messageLower.contains('nearby') ||
          messageLower.contains('showroom') ||
          messageLower.contains('dealer') ||
          messageLower.contains('store') ||
          messageLower.contains('shop') ||
          messageLower.contains('market')) {
        debugPrint('📍 Location query detected - fetching nearby places...');

        try {
          String locationType = 'store';
          if (messageLower.contains('showroom')) {
            locationType = 'showroom';
          } else if (messageLower.contains('dealer')) {
            locationType = 'dealer';
          } else if (messageLower.contains('market')) {
            locationType = 'market';
          }

          final locationData = await DynamicDataService.fetchNearbyLocations(
            locationType,
          );

          if (locationData != null && locationData['locations'] != null) {
            realTimeData['locations'] = locationData;
            contextData += '\n\n[REAL-TIME LOCATION DATA AVAILABLE]';
            contextData += '\nType: ${locationData['locationType']}';
            contextData +=
                '\nFound: ${locationData['locations'].length} places nearby';
            debugPrint(
              '✅ Location data fetched: ${locationData['locations'].length} places',
            );
          }
        } catch (e) {
          debugPrint('❌ Error fetching location data: $e');
        }
      }

      // 4. Crop Prices - Auto-fetch if asking about prices
      if ((messageLower.contains('price') ||
              messageLower.contains('cost') ||
              messageLower.contains('rate')) &&
          (messageLower.contains('rice') ||
              messageLower.contains('wheat') ||
              messageLower.contains('cotton') ||
              messageLower.contains('crop'))) {
        debugPrint('💰 Price query detected - fetching market prices...');

        try {
          String cropName = 'rice';
          if (messageLower.contains('wheat')) {
            cropName = 'wheat';
          } else if (messageLower.contains('cotton')) {
            cropName = 'cotton';
          }

          final priceData = await DynamicDataService.fetchCropPrices(cropName);

          if (priceData != null) {
            realTimeData['prices'] = priceData;
            contextData += '\n\n[REAL-TIME MARKET PRICES]';
            contextData += '\nCrop: ${priceData['cropName']}';
            contextData +=
                '\nCurrent Price: ₹${priceData['currentPrice']} ${priceData['unit']}';
            contextData +=
                '\nTrend: ${priceData['change']} (${priceData['trend']})';
            debugPrint('✅ Price data fetched: ₹${priceData['currentPrice']}');
          }
        } catch (e) {
          debugPrint('❌ Error fetching price data: $e');
        }
      }

      // Enhanced prompt for human-like, conversational responses WITH structured data guidance
      final languageInstruction = userLanguage != 'en'
          ? '\n\nIMPORTANT: Please respond in $userLanguageName language only.\n'
          : '';

      final enhancedPrompt = AIResponseParser.enhancePromptForStructuredData(
        '''You are a friendly and helpful agricultural assistant chatting with $_userName.
$languageInstruction
PERSONALIZED INTERACTION:
- Address the user as "$_userName" occasionally to make it personal
- Use warm greetings like:
  * "Hello $_userName!" or "Hi $_userName!"
  * "Namaste $_userName!" or "Hello Farmer!" or "Hi Kisan!"
  * Mix between using their name and friendly terms like "friend", "farmer", "kisan"
- Make the conversation feel like talking to a knowledgeable farming friend

PRODUCT RECOMMENDATIONS WITH IMAGES:
When user asks about products (tractors, seeds, fertilizers, pesticides, equipment):
- Mention specific product brands and models
- For EACH product, provide an image search query in this exact format:
  [IMAGE_SEARCH: product name brand model]
  Example: [IMAGE_SEARCH: Mahindra 575 DI tractor]
  Example: [IMAGE_SEARCH: Bayer Confidor insecticide 500ml]
- The system will automatically convert these to clickable image links
- Always include 2-3 image search suggestions for product queries

IMPORTANT GUIDELINES:
- Speak naturally like a human friend, not a robot
- Use appropriate emojis to make conversation warm and engaging (🌱 🚜 ☀️ 💧 🌾 etc.)
- Keep answers concise but complete - not too brief, not too long
- Be accurate and informative
- Use simple, everyday language
- Show empathy and understanding
- Add personality to your responses

CONVERSATION ENDING DETECTION:
If your response is:
- A farewell or goodbye (e.g., "Goodbye!", "Take care!", "Happy farming!")
- A closing statement indicating conversation end
- An acknowledgment that the user wants to end the conversation

Then START your response with the exact marker: [CONVERSATION_END]

Examples of conversation-ending responses:
- "[CONVERSATION_END] Goodbye $_userName! Happy farming! 🌾"
- "[CONVERSATION_END] Take care $_userName! Good luck with your crops! 🌱"
- "[CONVERSATION_END] You're welcome friend! Feel free to ask anytime. Bye! 👋"

STRUCTURED DATA FORMATTING:
When discussing crops, please mention:
- Crop name clearly
- Growing season/duration
- Water requirements
- Soil type needed
- Temperature range

When discussing pests or diseases, please mention:
- Pest/disease name
- Severity level (Low/Medium/High)
- Affected crops
- Symptoms to look for
- Treatment methods

When providing farming tips, use clear numbered steps or bullet points.

User's question: $message
$contextData

Please respond in a warm, conversational way with relevant emojis and structured information. Remember to greet $_userName naturally! For product queries, include [IMAGE_SEARCH: ...] tags for visual references.''',
      );

      // Use chat context for continuous conversation (like real Gemini)
      final response = await _geminiService.sendChatMessage(enhancedPrompt);

      // Check if AI detected conversation end
      bool isConversationEnd = response.contains('[CONVERSATION_END]');

      // Clean and humanize the response (remove the marker)
      final cleanedResponse = _cleanAIResponse(
        response.replaceAll('[CONVERSATION_END]', '').trim(),
      );

      // Parse response for structured data
      final parsedData = AIResponseParser.parseResponse(cleanedResponse);

      // CRITICAL: Inject all real-time data into parsed response
      // This ensures visual widgets show live data instead of parsed text
      if (realTimeData.containsKey('weather')) {
        parsedData['weather'] = realTimeData['weather'];
        parsedData['hasStructuredData'] = true;
        if (!parsedData['visualTypes'].contains('weather')) {
          (parsedData['visualTypes'] as List).add('weather');
        }
        debugPrint('✅ Injected real-time weather data');
      }

      if (realTimeData.containsKey('equipment')) {
        parsedData['equipment'] = realTimeData['equipment'];
        parsedData['hasStructuredData'] = true;
        if (!parsedData['visualTypes'].contains('equipment')) {
          (parsedData['visualTypes'] as List).add('equipment');
        }
        debugPrint('✅ Injected real-time equipment data');
      }

      if (realTimeData.containsKey('locations')) {
        parsedData['location'] = realTimeData['locations'];
        parsedData['hasStructuredData'] = true;
        if (!parsedData['visualTypes'].contains('locations')) {
          (parsedData['visualTypes'] as List).add('locations');
        }
        debugPrint('✅ Injected real-time location data');
      }

      if (realTimeData.containsKey('prices')) {
        parsedData['prices'] = realTimeData['prices'];
        parsedData['hasStructuredData'] = true;
        if (!parsedData['visualTypes'].contains('prices')) {
          (parsedData['visualTypes'] as List).add('prices');
        }
        debugPrint('✅ Injected real-time price data');
      }

      setState(() {
        _aiResponse = cleanedResponse;
        _parsedResponseData = parsedData;
        _isLoading = false;

        // Add to current conversation for Gemini-like display
        _currentConversation.add({
          'type': 'user',
          'message': message,
          'timestamp': DateTime.now(),
        });
        _currentConversation.add({
          'type': 'ai',
          'message': cleanedResponse,
          'parsedData': parsedData,
          'timestamp': DateTime.now(),
        });
      });

      // Save current conversation session to history
      await _saveChatHistory();

      // If conversation ended, exit conversational mode
      if (isConversationEnd) {
        debugPrint('🏁 Conversation end detected - stopping voice mode');
        setState(() {
          _isConversationalMode = false;
        });
        // Notify user that voice conversation has ended
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Voice conversation ended. Tap mic to start new conversation.',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.green.shade700,
              duration: const Duration(seconds: 3),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }

      // If in conversational mode and conversation hasn't ended, speak response and continue
      if (_isConversationalMode && !isConversationEnd) {
        await _speakResponseAndContinue(cleanedResponse);
      }
    } catch (e) {
      setState(() {
        _errorMessage = tr('Failed to get response. Please try again.');
        _isLoading = false;
        _isConversationalMode = false; // Exit conversational mode on error
      });
    }
  }

  /// Speak response and continue conversational mode
  Future<void> _speakResponseAndContinue(String response) async {
    try {
      debugPrint('🎙️ Starting conversational response...');
      setState(() {
        _isSpeaking = true;
      });

      // Remove emojis for better speech
      final textToSpeak = _removeEmojisForSpeech(response);
      debugPrint('📝 Text length: ${textToSpeak.length} characters');

      // Speak the response with completion callback
      await _voiceService.speak(
        textToSpeak,
        onComplete: () async {
          debugPrint('✅ TTS Callback triggered - AI finished speaking!');

          if (!mounted) {
            debugPrint('⚠️ Widget unmounted, stopping');
            return;
          }

          // Update state - AI finished speaking
          if (mounted) {
            setState(() {
              _isSpeaking = false;
            });
          }

          // AUTOMATIC VOICE REACTIVATION - Like natural conversation
          if (_isConversationalMode && !_isRecording) {
            debugPrint('🎤 Auto-reactivating microphone for user response...');

            // Small delay for clean transition (AI stops → User starts)
            await Future.delayed(const Duration(milliseconds: 500));

            // Reactivate microphone to listen for user
            if (mounted && _isConversationalMode && !_isRecording) {
              debugPrint('🎤 Listening for user response...');
              await _startVoiceInput();
            }
          }
        },
      );

      debugPrint('✅ TTS speak method completed');
    } catch (e) {
      debugPrint('❌ Error in conversational mode: $e');
      if (mounted) {
        setState(() {
          _isSpeaking = false;
          _isConversationalMode = false;
        });
      }
    }
  }

  /// Pick and analyze image using Gemini vision capabilities
  Future<void> _pickAndAnalyzeImage() async {
    try {
      final ImagePicker picker = ImagePicker();

      // Show options: Camera or Gallery
      final source = await showDialog<ImageSource>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text(tr('Select Image Source')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.camera_alt),
                  title: Text(tr('Camera')),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library),
                  title: Text(tr('Gallery')),
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                ),
              ],
            ),
          );
        },
      );

      if (source == null) return;

      final XFile? image = await picker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (image == null) return;

      setState(() {
        _isLoading = true;
        _userQuery = 'Analyzing image...';
        _aiResponse = null;
        _errorMessage = null;
        _showIntro = false;
      });

      HapticFeedback.lightImpact();

      // Get user's language for image analysis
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
          ? '\n\nIMPORTANT: Please respond in $userLanguageName language only.\n'
          : '';

      // Analyze image with Gemini using File from XFile - with enhanced prompt
      final enhancedImagePrompt =
          AIResponseParser.enhancePromptForStructuredData(
            '''Analyze this agricultural image in detail. 🌱
$languageInstruction
Please identify:
1. **Crop/Plant Type**: What plant or crop is shown?
2. **Health Status**: Is it healthy or showing any issues?
3. **Diseases/Pests**: Any visible diseases, pests, or deficiencies?
4. **Growth Stage**: What growth stage is it in?
5. **Recommendations**: What should the farmer do?

If you detect a disease or pest:
- Name: Specific pest/disease name
- Severity: Low/Medium/High
- Symptoms: What you observe
- Treatment: Recommended solutions

Provide detailed, actionable information in a friendly, conversational way with relevant emojis.''',
          );

      final response = await _geminiService.analyzeImageWithQuery(
        File(image.path),
        enhancedImagePrompt,
      );

      final cleanedResponse = _cleanAIResponse(response);

      // Parse response for structured data (extracts crop, pest info automatically)
      final parsedData = AIResponseParser.parseResponse(cleanedResponse);

      setState(() {
        _userQuery = '📸 Image Analysis';
        _aiResponse = cleanedResponse;
        _parsedResponseData = parsedData;
        _isLoading = false;

        // Add to conversation
        _currentConversation.add({
          'type': 'user',
          'message': '📸 Image Analysis',
          'timestamp': DateTime.now(),
        });
        _currentConversation.add({
          'type': 'ai',
          'message': cleanedResponse,
          'parsedData': parsedData,
          'timestamp': DateTime.now(),
        });
      });

      // Save current conversation session to history
      await _saveChatHistory();
    } catch (e) {
      setState(() {
        _errorMessage = tr('Failed to analyze image. Please try again.');
        _isLoading = false;
        _userQuery = null;
      });
    }
  }

  /// Clean AI response by removing markdown but preserving emojis and natural flow
  String _cleanAIResponse(String response) {
    // Remove markdown formatting (**, *, _, etc.) but preserve emojis
    String cleaned = response.replaceAll('**', '');
    cleaned = cleaned.replaceAll(
      RegExp(r'(?<!\w)\*(?!\*)'),
      '',
    ); // Remove single asterisks
    cleaned = cleaned.replaceAll(
      RegExp(r'__'),
      '',
    ); // Remove underscores for bold
    cleaned = cleaned.replaceAll(
      RegExp(r'(?<!\w)_(?!_)'),
      '',
    ); // Remove single underscores

    // Preserve line breaks but normalize them
    cleaned = cleaned.replaceAll('\r\n', '\n');
    cleaned = cleaned.replaceAll('\r', '\n');

    // Remove excessive line breaks (more than 2)
    cleaned = cleaned.replaceAll(RegExp(r'\n{3,}'), '\n\n');

    // Clean up spacing around punctuation (but not emojis)
    cleaned = cleaned.replaceAllMapped(
      RegExp(r'\s+([.,!?:;])'),
      (match) => match.group(1)!,
    );

    // Ensure space after punctuation for better readability
    cleaned = cleaned.replaceAllMapped(
      RegExp(r'([.,!?:;])([A-Za-z])'),
      (match) => '${match.group(1)} ${match.group(2)}',
    );

    // Trim whitespace from each line while preserving emojis
    final lines = cleaned.split('\n');
    cleaned = lines.map((line) => line.trim()).join('\n');

    // Trim overall whitespace
    cleaned = cleaned.trim();

    return cleaned;
  }

  /// Remove emojis from text for voice reading
  /// Emojis can sound awkward when read by TTS engines
  String _removeEmojisForSpeech(String text) {
    // Remove emojis using Unicode ranges
    // This covers most common emojis including:
    // - Emoticons (😀-🙏)
    // - Symbols (🌀-🗿)
    // - Transport & Map (🚀-🛿)
    // - Supplemental Symbols (🤀-🧿)
    // - Flags, etc.
    String cleaned = text.replaceAll(
      RegExp(
        r'[\u{1F300}-\u{1F9FF}]|[\u{2600}-\u{26FF}]|[\u{2700}-\u{27BF}]|[\u{1F000}-\u{1F02F}]|[\u{1F0A0}-\u{1F0FF}]|[\u{1F100}-\u{1F64F}]|[\u{1F680}-\u{1F6FF}]|[\u{1F910}-\u{1F96B}]|[\u{1F980}-\u{1F9E0}]',
        unicode: true,
      ),
      '',
    );

    // Clean up extra spaces left after removing emojis
    cleaned = cleaned.replaceAll(RegExp(r'\s{2,}'), ' ');
    cleaned = cleaned.trim();

    return cleaned;
  }

  void _sendQuickQuestion(String question) {
    _messageController.text = question;
    _sendMessage();
  }

  /// Parse image search queries from AI response
  /// Format: [IMAGE_SEARCH: product name]
  List<Map<String, String>> _extractImageSearchQueries(String text) {
    final List<Map<String, String>> imageSearches = [];
    final regex = RegExp(r'\[IMAGE_SEARCH:\s*([^\]]+)\]');
    final matches = regex.allMatches(text);

    for (final match in matches) {
      if (match.group(1) != null) {
        final query = match.group(1)!.trim();
        // Create Google Images search URL
        final searchUrl =
            'https://www.google.com/search?q=${Uri.encodeComponent(query)}&tbm=isch';
        imageSearches.add({'query': query, 'url': searchUrl});
      }
    }

    return imageSearches;
  }

  /// Remove image search tags from text
  String _removeImageSearchTags(String text) {
    return text.replaceAll(RegExp(r'\[IMAGE_SEARCH:[^\]]+\]'), '').trim();
  }

  /// Get placeholder product image URL from multiple sources
  /// This generates real product images based on keywords
  String _getProductImageUrl(String query, int index) {
    // Extract key product terms for better image results
    final queryLower = query.toLowerCase();

    // Try LoremFlickr with agricultural keywords for relevant images
    String imageKeyword = 'agriculture,farming';

    if (queryLower.contains('tractor')) {
      imageKeyword = 'tractor,farm';
    } else if (queryLower.contains('seed')) {
      imageKeyword = 'seeds,agriculture';
    } else if (queryLower.contains('fertilizer') ||
        queryLower.contains('fertiliser')) {
      imageKeyword = 'fertilizer,soil';
    } else if (queryLower.contains('pesticide') ||
        queryLower.contains('insecticide')) {
      imageKeyword = 'spray,agriculture';
    } else if (queryLower.contains('pump') ||
        queryLower.contains('irrigation')) {
      imageKeyword = 'water,irrigation';
    } else if (queryLower.contains('sprinkler')) {
      imageKeyword = 'sprinkler,water';
    } else if (queryLower.contains('harvester')) {
      imageKeyword = 'harvester,machine';
    } else if (queryLower.contains('plough') || queryLower.contains('plow')) {
      imageKeyword = 'plow,farm';
    }

    // Use LoremFlickr which shows relevant images based on keywords
    // Format: https://loremflickr.com/300/200/keyword1,keyword2
    return 'https://loremflickr.com/300/200/$imageKeyword?lock=$index';
  }

  /// Get appropriate icon based on product type
  IconData _getProductIcon(String query) {
    final queryLower = query.toLowerCase();

    if (queryLower.contains('tractor') || queryLower.contains('machine')) {
      return Icons.agriculture;
    } else if (queryLower.contains('seed')) {
      return Icons.eco;
    } else if (queryLower.contains('fertilizer') ||
        queryLower.contains('fertiliser')) {
      return Icons.science;
    } else if (queryLower.contains('pesticide') ||
        queryLower.contains('insecticide')) {
      return Icons.pest_control;
    } else if (queryLower.contains('irrigation') ||
        queryLower.contains('pump') ||
        queryLower.contains('sprinkler')) {
      return Icons.water_drop;
    } else if (queryLower.contains('tool')) {
      return Icons.handyman;
    }

    return Icons.shopping_bag; // Default
  }

  /// Show detailed product information dialog with AI-generated details
  Future<void> _showProductDetailsDialog(
    BuildContext context,
    String productQuery,
    String googleSearchUrl,
  ) async {
    final cs = Theme.of(context).colorScheme;

    // Show loading dialog first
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
                CircularProgressIndicator(color: geminiPurple),
                const SizedBox(height: 16),
                Text(
                  'Fetching product details...',
                  style: TextStyle(color: cs.onSurface),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      // Fetch real-time product data from DynamicDataService
      String category = _detectProductCategory(productQuery);
      final productData = await DynamicDataService.fetchEquipmentData(
        category,
        productQuery,
      );

      // Generate detailed information using Gemini AI
      final aiPrompt = '''Provide detailed information about: $productQuery

Please include:
1. **Product Overview**: What is this product and its main purpose?
2. **Key Features**: What are the important features and specifications?
3. **Benefits**: How does it help farmers?
4. **Price Range**: Approximate price range in Indian Rupees (₹)
5. **Where to Buy**: Where farmers can purchase this product
6. **Usage Tips**: Important tips for using this product

Keep the response concise, practical, and helpful for farmers. Use simple language with relevant emojis.''';

      final aiResponse = await _geminiService.sendChatMessage(aiPrompt);

      // Close loading dialog
      if (context.mounted) {
        Navigator.of(context).pop();
      }

      // Show detailed product dialog
      if (context.mounted) {
        showDialog(
          context: context,
          builder: (context) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Container(
              constraints: const BoxConstraints(maxHeight: 600),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header with gradient
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [geminiPurple, geminiBlue],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            _getProductIcon(productQuery),
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Product Details',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                'Powered by Gemini AI',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, color: Colors.white),
                        ),
                      ],
                    ),
                  ),

                  // Product name
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            productQuery,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 1),

                  // AI-generated content - Scrollable
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // AI Response
                          Text(
                            _cleanAIResponse(aiResponse),
                            style: TextStyle(
                              fontSize: 14,
                              color: cs.onSurface,
                              height: 1.6,
                            ),
                          ),

                          // Real-time product data (if available)
                          if (productData != null &&
                              productData['products'] != null) ...[
                            const SizedBox(height: 20),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    geminiPurple.withValues(alpha: 0.08),
                                    geminiBlue.withValues(alpha: 0.05),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: geminiPurple.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.inventory_2_rounded,
                                        color: geminiPurple,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Available Products',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: geminiPurple,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  ...((productData['products'] as List)
                                      .take(3)
                                      .map((product) {
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 8,
                                          ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Icon(
                                                Icons.check_circle,
                                                color: Colors.green,
                                                size: 16,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  '${product['name']} - ${product['price']}',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: cs.onSurface,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      })),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const Divider(height: 1),

                  // Action buttons
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        // Google Search button
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () async {
                              HapticFeedback.lightImpact();
                              final url = Uri.parse(googleSearchUrl);
                              if (await canLaunchUrl(url)) {
                                await launchUrl(
                                  url,
                                  mode: LaunchMode.externalApplication,
                                );
                              }
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: geminiBlue,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            icon: const Icon(Icons.search, size: 20),
                            label: Text(tr('Search Google')),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Share button
                        FilledButton.icon(
                          onPressed: () async {
                            HapticFeedback.lightImpact();
                            await SharePlus.instance.share(
                              ShareParams(
                                text:
                                    'Check out this product: $productQuery\n\nSearch here: $googleSearchUrl',
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: geminiPurple,
                            padding: const EdgeInsets.all(14),
                          ),
                          icon: const Icon(Icons.share, size: 20),
                          label: const Text(''),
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
    } catch (e) {
      debugPrint('❌ Error fetching product details: $e');
      // Close loading dialog
      if (context.mounted) {
        Navigator.of(context).pop();
      }
      // Show error
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('Could not fetch product details')),
            action: SnackBarAction(
              label: tr('Search Google'),
              onPressed: () async {
                final url = Uri.parse(googleSearchUrl);
                if (await canLaunchUrl(url)) {
                  await launchUrl(url, mode: LaunchMode.externalApplication);
                }
              },
            ),
          ),
        );
      }
    }
  }

  /// Detect product category from query for API calls
  String _detectProductCategory(String query) {
    final queryLower = query.toLowerCase();

    if (queryLower.contains('tractor')) {
      return 'tractor';
    } else if (queryLower.contains('seed')) {
      return 'seed';
    } else if (queryLower.contains('fertilizer') ||
        queryLower.contains('fertiliser')) {
      return 'fertilizer';
    } else if (queryLower.contains('pesticide') ||
        queryLower.contains('insecticide')) {
      return 'pesticide';
    } else if (queryLower.contains('machinery') ||
        queryLower.contains('harvester') ||
        queryLower.contains('tiller')) {
      return 'machinery';
    } else if (queryLower.contains('irrigation') ||
        queryLower.contains('sprinkler') ||
        queryLower.contains('drip') ||
        queryLower.contains('pump')) {
      return 'irrigation';
    } else if (queryLower.contains('tool') ||
        queryLower.contains('spade') ||
        queryLower.contains('shears')) {
      return 'tools';
    }

    return 'equipment'; // Default
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      // Drawer menu for chat history
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              // Drawer header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [geminiPurple, geminiBlue],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [Colors.white, Colors.white70],
                      ).createShader(bounds),
                      child: const Icon(
                        Icons.auto_awesome,
                        size: 48,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tr('AgroAI Chat'),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      '${_chatHistory.length} ${tr('conversations')}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),

              // Chat history section
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.history, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      tr('Chat History'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: cs.onSurface,
                      ),
                    ),
                    const Spacer(),
                    if (_chatHistory.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: _clearChatHistory,
                        tooltip: tr('Clear all history'),
                      ),
                  ],
                ),
              ),

              const Divider(height: 1),

              // Chat history list
              Expanded(
                child: _chatHistory.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.chat_bubble_outline,
                              size: 64,
                              color: cs.onSurfaceVariant.withValues(alpha: 0.3),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              tr('No chat history yet'),
                              style: TextStyle(
                                fontSize: 16,
                                color: cs.onSurfaceVariant.withValues(
                                  alpha: 0.6,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              tr('Start chatting with AgroAI!'),
                              style: TextStyle(
                                fontSize: 14,
                                color: cs.onSurfaceVariant.withValues(
                                  alpha: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _chatHistory.length,
                        itemBuilder: (context, index) {
                          final session = _chatHistory[index];
                          final sessionTitle =
                              session['title'] ?? tr('Untitled Chat');
                          final messages = session['messages'] as List? ?? [];
                          final messageCount = messages.length;
                          final timestamp = session['timestamp'] as String?;

                          // Format timestamp
                          String timeAgo = 'Recently';
                          if (timestamp != null) {
                            try {
                              final date = DateTime.parse(timestamp);
                              final diff = DateTime.now().difference(date);
                              if (diff.inMinutes < 60) {
                                timeAgo = '${diff.inMinutes}m ago';
                              } else if (diff.inHours < 24) {
                                timeAgo = '${diff.inHours}h ago';
                              } else if (diff.inDays < 7) {
                                timeAgo = '${diff.inDays}d ago';
                              } else {
                                timeAgo = '${(diff.inDays / 7).floor()}w ago';
                              }
                            } catch (e) {
                              debugPrint('Error parsing timestamp: $e');
                            }
                          }

                          return ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [geminiPurple, geminiPink],
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.chat_bubble,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                            title: Text(
                              sessionTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  '$messageCount ${messageCount == 1 ? tr('message') : tr('messages')}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: cs.onSurfaceVariant.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  timeAgo,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: cs.onSurfaceVariant.withValues(
                                      alpha: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            onTap: () {
                              // Load this conversation session
                              final sessionId = session['sessionId'] as String;
                              setState(() {
                                _currentSessionId = sessionId;
                                _currentConversation.clear();

                                // Rebuild conversation from messages
                                for (var msg in messages) {
                                  _currentConversation.add({
                                    'type': msg['type'],
                                    'message': msg['message'],
                                    'timestamp': DateTime.now(),
                                  });
                                }

                                // Set the last message as current response
                                if (messages.isNotEmpty) {
                                  final lastMsg = messages.last;
                                  if (lastMsg['type'] == 'ai') {
                                    _aiResponse = lastMsg['message'];
                                  }
                                  // Set first user message as query
                                  final firstUser = messages.firstWhere(
                                    (m) => m['type'] == 'user',
                                    orElse: () => {'message': ''},
                                  );
                                  _userQuery = firstUser['message'];
                                }

                                _errorMessage = null;
                              });

                              // Restore Gemini context from this session
                              _geminiService.clearChat();
                              _geminiService.startNewChat();

                              Navigator.pop(context);
                            },
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, size: 18),
                              onPressed: () async {
                                setState(() {
                                  _chatHistory.removeAt(index);
                                });
                                await _saveChatHistory();
                              },
                              tooltip: tr('Delete'),
                            ),
                          );
                        },
                      ),
              ),

              const Divider(height: 1),

              // New chat button
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      setState(() {
                        _userQuery = null;
                        _aiResponse = null;
                        _errorMessage = null;
                        _messageController.clear();
                        _currentConversation.clear(); // Clear conversation
                        // Generate new session ID for new conversation
                        _currentSessionId = DateTime.now()
                            .millisecondsSinceEpoch
                            .toString();
                      });
                      // Start a fresh Gemini chat session
                      _geminiService.clearChat();
                      _geminiService.startNewChat();
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.add),
                    label: Text(tr('New Chat')),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        leading: const BackButton(),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _sparkleAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _sparkleAnimation.value,
                  child: ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [geminiPurple, geminiBlue],
                    ).createShader(bounds),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(width: 8),
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [geminiPurple, geminiBlue],
              ).createShader(bounds),
              child: Text(
                tr('AgroAI Search'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
              tooltip: tr('Menu'),
            ),
          ),
          // Profile icon
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              onPressed: () {
                _showProfileDialog(context, cs);
              },
              icon: CircleAvatar(
                radius: 16,
                backgroundColor: cs.primaryContainer,
                backgroundImage: _currentUser?.photoURL != null
                    ? NetworkImage(_currentUser!.photoURL!)
                    : null,
                child: _currentUser?.photoURL == null
                    ? Icon(Icons.person, size: 18, color: cs.onPrimaryContainer)
                    : null,
              ),
            ),
          ),
        ],
        elevation: 0,
      ),
      body: Stack(
        children: [
          // Main content
          Column(
            children: [
              // Main content area
              Expanded(
                child:
                    _aiResponse == null && !_isLoading && _errorMessage == null
                    ? _buildEmptyState(cs, isDark)
                    : _buildResponseArea(cs, isDark),
              ),

              // Bottom input bar
              Container(
                decoration: BoxDecoration(
                  color: cs.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Recording indicator
                    if (_isRecording)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.red.shade600.withValues(alpha: 0.1),
                              Colors.red.shade400.withValues(alpha: 0.1),
                            ],
                          ),
                          border: Border(
                            bottom: BorderSide(
                              color: Colors.red.shade400,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: Colors.red.shade600,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Listening... Speak now',
                              style: TextStyle(
                                color: Colors.red.shade700,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Speaking indicator (in conversational mode)
                    if (_isSpeaking && _isConversationalMode)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              geminiPurple.withValues(alpha: 0.1),
                              geminiBlue.withValues(alpha: 0.1),
                            ],
                          ),
                          border: Border(
                            bottom: BorderSide(
                              color: geminiPurple.withValues(alpha: 0.5),
                              width: 2,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.volume_up_rounded,
                              size: 16,
                              color: geminiPurple,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'AgroAI is speaking...',
                              style: TextStyle(
                                color: geminiPurple,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Input bar
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            // Sparkle icon (left)
                            IconButton(
                              onPressed: () {
                                _showSuggestedPrompts(context, cs);
                              },
                              icon: AnimatedBuilder(
                                animation: _sparkleAnimation,
                                builder: (context, child) {
                                  return Transform.scale(
                                    scale: _sparkleAnimation.value,
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [geminiPurple, geminiPink],
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.auto_awesome,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              tooltip: tr('Suggested Prompts'),
                            ),

                            // Camera button
                            IconButton(
                              onPressed: () async {
                                HapticFeedback.lightImpact();
                                await _pickAndAnalyzeImage();
                              },
                              icon: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [geminiPurple, geminiBlue],
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.photo_camera_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              tooltip: tr('Upload Image'),
                            ),

                            const SizedBox(width: 8),

                            // Text input field
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? cs.surfaceContainerHighest.withValues(
                                          alpha: 0.6,
                                        )
                                      : cs.surfaceContainerHighest.withValues(
                                          alpha: 0.8,
                                        ),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: _messageFocus.hasFocus
                                        ? cs.primary.withValues(alpha: 0.5)
                                        : cs.outline.withValues(alpha: 0.1),
                                    width: _messageFocus.hasFocus ? 2 : 1,
                                  ),
                                ),
                                child: TextField(
                                  controller: _messageController,
                                  focusNode: _messageFocus,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: cs.onSurface,
                                  ),
                                  maxLines: null,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  decoration: InputDecoration(
                                    hintText: tr('Type your question...'),
                                    hintStyle: TextStyle(
                                      color: cs.onSurfaceVariant.withValues(
                                        alpha: 0.6,
                                      ),
                                      fontSize: 15,
                                    ),
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                  ),
                                  onChanged: (value) => setState(() {}),
                                  textInputAction: TextInputAction.send,
                                  onSubmitted: (value) {
                                    if (value.trim().isNotEmpty) {
                                      _sendMessage();
                                    }
                                  },
                                ),
                              ),
                            ),

                            const SizedBox(width: 8),

                            // Voice/Send button (right)
                            _messageController.text.isNotEmpty
                                ? IconButton(
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      _sendMessage();
                                    },
                                    icon: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [geminiPurple, geminiPink],
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.send_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                  )
                                : IconButton(
                                    onPressed: _startVoiceInput,
                                    icon: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 200,
                                          ),
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: _isRecording
                                                  ? [
                                                      Colors.red.shade600,
                                                      Colors.red.shade800,
                                                    ]
                                                  : _isConversationalMode
                                                  ? [geminiPurple, geminiPink]
                                                  : [
                                                      geminiDeepPurple,
                                                      geminiBlue,
                                                    ],
                                            ),
                                            shape: BoxShape.circle,
                                            boxShadow:
                                                _isRecording ||
                                                    _isConversationalMode
                                                ? [
                                                    BoxShadow(
                                                      color:
                                                          (_isRecording
                                                                  ? Colors.red
                                                                  : geminiPurple)
                                                              .withValues(
                                                                alpha: 0.5,
                                                              ),
                                                      blurRadius: 12,
                                                      spreadRadius: 2,
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                          child: Icon(
                                            _isRecording
                                                ? Icons.stop_rounded
                                                : Icons.mic_rounded,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                        ),
                                        // Pulsing ring for conversational mode
                                        if (_isConversationalMode &&
                                            !_isRecording)
                                          AnimatedBuilder(
                                            animation: _sparkleAnimation,
                                            builder: (context, child) {
                                              return Container(
                                                width:
                                                    48 *
                                                    _sparkleAnimation.value,
                                                height:
                                                    48 *
                                                    _sparkleAnimation.value,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: geminiPurple
                                                        .withValues(
                                                          alpha:
                                                              1 -
                                                              (_sparkleAnimation
                                                                          .value -
                                                                      0.8) /
                                                                  0.2,
                                                        ),
                                                    width: 2,
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                      ],
                                    ),
                                    tooltip: _isRecording
                                        ? tr('Stop Recording')
                                        : _isConversationalMode
                                        ? tr('Voice Input')
                                        : tr('Voice Input'),
                                  ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Animated introduction overlay
          if (_showIntro) _buildIntroAnimation(cs, isDark),
        ],
      ),
    );
  }

  // Empty state - centered with sparkle icon like Gemini
  Widget _buildEmptyState(ColorScheme cs, bool isDark) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Large sparkle icon
            AnimatedBuilder(
              animation: _sparkleAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _sparkleAnimation.value,
                  child: Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          geminiPurple.withValues(alpha: 0.1),
                          geminiPink.withValues(alpha: 0.05),
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [geminiPurple, geminiBlue],
                      ).createShader(bounds),
                      child: const Icon(
                        Icons.auto_awesome,
                        size: 80,
                        color: Colors.white,
                      ),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 32),

            // Title with gradient
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [geminiPurple, geminiBlue],
              ).createShader(bounds),
              child: Text(
                tr('Ask AgroAI Anything'),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: 12),

            // Subtitle
            Text(
              tr('Get instant answers powered by Gemini AI'),
              style: TextStyle(
                fontSize: 16,
                color: cs.onSurfaceVariant.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 48),

            // Suggestion chips
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                _buildSuggestionChip(
                  tr('🌾 What is crop rotation?'),
                  cs,
                  isDark,
                ),
                _buildSuggestionChip(
                  tr('💧 How to conserve water?'),
                  cs,
                  isDark,
                ),
                _buildSuggestionChip(tr('🐛 Organic pest control'), cs, isDark),
                _buildSuggestionChip(
                  tr('🌱 Best fertilizers for rice'),
                  cs,
                  isDark,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionChip(String text, ColorScheme cs, bool isDark) {
    return InkWell(
      onTap: () => _sendQuickQuestion(text),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isDark
              ? cs.surfaceContainerHighest.withValues(alpha: 0.5)
              : cs.surfaceContainerHighest.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: cs.outline.withValues(alpha: 0.2)),
        ),
        child: Text(text, style: TextStyle(fontSize: 14, color: cs.onSurface)),
      ),
    );
  }

  // Response area with conversation (Gemini-style)
  Widget _buildResponseArea(ColorScheme cs, bool isDark) {
    if (_isLoading) {
      return _buildLoadingState(cs);
    }

    if (_errorMessage != null) {
      return _buildErrorState(cs);
    }

    return SingleChildScrollView(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Display all conversation messages (like Gemini)
          if (_currentConversation.isNotEmpty) ...[
            ..._currentConversation.map((msg) {
              if (msg['type'] == 'user') {
                // User message - right aligned
                return Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.75,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: cs.primaryContainer.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        msg['message'] as String,
                        style: TextStyle(
                          fontSize: 15,
                          color: cs.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ),
                );
              } else {
                // AI message - left aligned with sparkle icon
                final aiMessage = msg['message'] as String;
                final parsedData = msg['parsedData'] as Map<String, dynamic>?;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Sparkle icon
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [geminiPurple, geminiBlue],
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.auto_awesome,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // AgroAI label
                            ShaderMask(
                              shaderCallback: (bounds) => const LinearGradient(
                                colors: [geminiPurple, geminiBlue],
                              ).createShader(bounds),
                              child: const Text(
                                'AgroAI',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Visual Widgets (Weather, Crop, Pest cards) if available
                            if (parsedData != null &&
                                parsedData['hasStructuredData'] == true) ...[
                              ...AIResponseWidgets.buildResponseWidgets(
                                aiMessage,
                                context,
                                weatherData: parsedData['weather'],
                                cropData: parsedData['crop'],
                                pestData: parsedData['pest'],
                                tipsData: parsedData['tips'],
                                costData: parsedData['cost'],
                                timelineData: parsedData['timeline'],
                                comparisonData: parsedData['comparison'],
                                equipmentData: parsedData['equipment'],
                                locationData: parsedData['location'],
                              ),
                            ] else ...[
                              // Plain text response (remove image search tags)
                              Text(
                                _removeImageSearchTags(aiMessage),
                                style: TextStyle(
                                  fontSize: 15,
                                  color: cs.onSurface,
                                  height: 1.6,
                                ),
                              ),
                            ],

                            // Product Image Gallery - Horizontal Scrollable
                            if (_extractImageSearchQueries(
                              aiMessage,
                            ).isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      geminiPurple.withValues(alpha: 0.08),
                                      geminiBlue.withValues(alpha: 0.05),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: geminiPurple.withValues(alpha: 0.2),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Header
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                colors: [
                                                  geminiPurple,
                                                  geminiBlue,
                                                ],
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: const Icon(
                                              Icons.photo_library_rounded,
                                              color: Colors.white,
                                              size: 16,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Product Gallery',
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                    color: geminiPurple,
                                                  ),
                                                ),
                                                Text(
                                                  'Swipe to explore • Tap to search',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: cs.onSurfaceVariant
                                                        .withValues(alpha: 0.7),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Icon(
                                            Icons.swipe,
                                            color: geminiPurple.withValues(
                                              alpha: 0.5,
                                            ),
                                            size: 18,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    // Horizontal scrollable image gallery
                                    SizedBox(
                                      height: 180,
                                      child: ListView.builder(
                                        scrollDirection: Axis.horizontal,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                        ),
                                        itemCount: _extractImageSearchQueries(
                                          aiMessage,
                                        ).length,
                                        itemBuilder: (context, index) {
                                          final imageSearch =
                                              _extractImageSearchQueries(
                                                aiMessage,
                                              )[index];
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                              right: 12,
                                            ),
                                            child: InkWell(
                                              onTap: () async {
                                                HapticFeedback.lightImpact();
                                                // Show detailed product info dialog
                                                await _showProductDetailsDialog(
                                                  context,
                                                  imageSearch['query']!,
                                                  imageSearch['url']!,
                                                );
                                              },
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              child: Container(
                                                width: 150,
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: geminiPurple
                                                        .withValues(alpha: 0.2),
                                                    width: 1.5,
                                                  ),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: geminiPurple
                                                          .withValues(
                                                            alpha: 0.1,
                                                          ),
                                                      blurRadius: 8,
                                                      offset: const Offset(
                                                        0,
                                                        4,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .stretch,
                                                  children: [
                                                    // Product Image
                                                    Expanded(
                                                      child: ClipRRect(
                                                        borderRadius:
                                                            const BorderRadius.only(
                                                              topLeft:
                                                                  Radius.circular(
                                                                    11,
                                                                  ),
                                                              topRight:
                                                                  Radius.circular(
                                                                    11,
                                                                  ),
                                                            ),
                                                        child: Stack(
                                                          fit: StackFit.expand,
                                                          children: [
                                                            // Gradient background
                                                            Container(
                                                              decoration: BoxDecoration(
                                                                gradient: LinearGradient(
                                                                  colors: [
                                                                    geminiPurple
                                                                        .withValues(
                                                                          alpha:
                                                                              0.15,
                                                                        ),
                                                                    geminiBlue
                                                                        .withValues(
                                                                          alpha:
                                                                              0.15,
                                                                        ),
                                                                    geminiPink
                                                                        .withValues(
                                                                          alpha:
                                                                              0.1,
                                                                        ),
                                                                  ],
                                                                  begin: Alignment
                                                                      .topLeft,
                                                                  end: Alignment
                                                                      .bottomRight,
                                                                ),
                                                              ),
                                                            ),
                                                            // Network image
                                                            Image.network(
                                                              _getProductImageUrl(
                                                                imageSearch['query']!,
                                                                index,
                                                              ),
                                                              fit: BoxFit.cover,
                                                              errorBuilder:
                                                                  (
                                                                    context,
                                                                    error,
                                                                    stackTrace,
                                                                  ) {
                                                                    // Fallback icon
                                                                    return Center(
                                                                      child: Column(
                                                                        mainAxisAlignment:
                                                                            MainAxisAlignment.center,
                                                                        children: [
                                                                          Icon(
                                                                            _getProductIcon(
                                                                              imageSearch['query']!,
                                                                            ),
                                                                            size:
                                                                                40,
                                                                            color: geminiPurple.withValues(
                                                                              alpha: 0.4,
                                                                            ),
                                                                          ),
                                                                          const SizedBox(
                                                                            height:
                                                                                6,
                                                                          ),
                                                                          Text(
                                                                            'Tap to View',
                                                                            style: TextStyle(
                                                                              fontSize: 10,
                                                                              color: cs.onSurfaceVariant.withValues(
                                                                                alpha: 0.6,
                                                                              ),
                                                                            ),
                                                                          ),
                                                                        ],
                                                                      ),
                                                                    );
                                                                  },
                                                              loadingBuilder:
                                                                  (
                                                                    context,
                                                                    child,
                                                                    loadingProgress,
                                                                  ) {
                                                                    if (loadingProgress ==
                                                                        null) {
                                                                      return child;
                                                                    }
                                                                    return Center(
                                                                      child: CircularProgressIndicator(
                                                                        value:
                                                                            loadingProgress.expectedTotalBytes !=
                                                                                null
                                                                            ? loadingProgress.cumulativeBytesLoaded /
                                                                                  loadingProgress.expectedTotalBytes!
                                                                            : null,
                                                                        strokeWidth:
                                                                            2,
                                                                        valueColor:
                                                                            AlwaysStoppedAnimation<
                                                                              Color
                                                                            >(
                                                                              geminiPurple,
                                                                            ),
                                                                      ),
                                                                    );
                                                                  },
                                                            ),
                                                            // Search icon overlay
                                                            Positioned(
                                                              top: 6,
                                                              right: 6,
                                                              child: Container(
                                                                padding:
                                                                    const EdgeInsets.all(
                                                                      5,
                                                                    ),
                                                                decoration: BoxDecoration(
                                                                  color: Colors
                                                                      .white
                                                                      .withValues(
                                                                        alpha:
                                                                            0.9,
                                                                      ),
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                        6,
                                                                      ),
                                                                ),
                                                                child: Icon(
                                                                  Icons
                                                                      .image_search_rounded,
                                                                  size: 14,
                                                                  color:
                                                                      geminiPurple,
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                    // Product name & link
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.all(
                                                            10,
                                                          ),
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            imageSearch['query']!,
                                                            style: TextStyle(
                                                              fontSize: 12,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              color:
                                                                  cs.onSurface,
                                                            ),
                                                            maxLines: 2,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                          const SizedBox(
                                                            height: 4,
                                                          ),
                                                          Row(
                                                            children: [
                                                              Icon(
                                                                Icons
                                                                    .open_in_new,
                                                                size: 10,
                                                                color: geminiBlue
                                                                    .withValues(
                                                                      alpha:
                                                                          0.7,
                                                                    ),
                                                              ),
                                                              const SizedBox(
                                                                width: 4,
                                                              ),
                                                              Expanded(
                                                                child: Text(
                                                                  'View on Google',
                                                                  style: TextStyle(
                                                                    fontSize:
                                                                        10,
                                                                    color: geminiBlue
                                                                        .withValues(
                                                                          alpha:
                                                                              0.7,
                                                                        ),
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            // Action buttons (Sound, Copy & Share)
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                // Sound button (Read aloud)
                                InkWell(
                                  onTap: () async {
                                    HapticFeedback.lightImpact();
                                    // Stop if already speaking
                                    if (_isSpeaking) {
                                      await _voiceService.stopSpeaking();
                                      setState(() {
                                        _isSpeaking = false;
                                      });
                                      return;
                                    }

                                    // Start speaking this message
                                    setState(() {
                                      _isSpeaking = true;
                                    });

                                    final textToSpeak = _removeEmojisForSpeech(
                                      aiMessage,
                                    );
                                    try {
                                      await _voiceService.speak(textToSpeak);
                                      if (mounted) {
                                        setState(() {
                                          _isSpeaking = false;
                                        });
                                      }
                                    } catch (e) {
                                      debugPrint('Speech error: $e');
                                      if (mounted) {
                                        setState(() {
                                          _isSpeaking = false;
                                        });
                                      }
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _isSpeaking
                                          ? geminiPurple.withValues(alpha: 0.15)
                                          : cs.surfaceContainerHighest
                                                .withValues(alpha: 0.5),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: _isSpeaking
                                            ? geminiPurple.withValues(
                                                alpha: 0.3,
                                              )
                                            : cs.outline.withValues(alpha: 0.2),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _isSpeaking
                                              ? Icons.volume_up_rounded
                                              : Icons.volume_up_outlined,
                                          size: 14,
                                          color: _isSpeaking
                                              ? geminiPurple
                                              : cs.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          _isSpeaking
                                              ? tr('Speaking')
                                              : tr('Listen'),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: _isSpeaking
                                                ? geminiPurple
                                                : cs.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // Copy button
                                InkWell(
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    Clipboard.setData(
                                      ClipboardData(text: aiMessage),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          tr('Copied to clipboard'),
                                        ),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: cs.surfaceContainerHighest
                                          .withValues(alpha: 0.5),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: cs.outline.withValues(
                                          alpha: 0.2,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.copy_rounded,
                                          size: 14,
                                          color: cs.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Copy',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: cs.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // Share button
                                InkWell(
                                  onTap: () async {
                                    HapticFeedback.lightImpact();
                                    await SharePlus.instance.share(
                                      ShareParams(text: aiMessage),
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: cs.surfaceContainerHighest
                                          .withValues(alpha: 0.5),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: cs.outline.withValues(
                                          alpha: 0.2,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.share_rounded,
                                          size: 14,
                                          color: cs.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Share',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: cs.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }
            }),
          ]
          // Fallback: Show single message if no conversation (backward compatibility)
          else ...[
            // User message
            if (_userQuery != null) ...[
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.75,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _userQuery!,
                    style: TextStyle(
                      fontSize: 15,
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // AI Response
            if (_aiResponse != null) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sparkle icon
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [geminiPurple, geminiBlue],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // AgroAI label with sound button
                        Row(
                          children: [
                            ShaderMask(
                              shaderCallback: (bounds) => const LinearGradient(
                                colors: [geminiPurple, geminiBlue],
                              ).createShader(bounds),
                              child: const Text(
                                'AgroAI',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const Spacer(),
                            // Sound/TTS Button - Prominent and always visible
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _speakResponse,
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: _isSpeaking
                                        ? const LinearGradient(
                                            colors: [geminiPink, geminiPurple],
                                          )
                                        : LinearGradient(
                                            colors: [
                                              cs.primaryContainer.withValues(
                                                alpha: 0.5,
                                              ),
                                              cs.secondaryContainer.withValues(
                                                alpha: 0.5,
                                              ),
                                            ],
                                          ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: _isSpeaking
                                          ? Colors.white.withValues(alpha: 0.3)
                                          : cs.outline.withValues(alpha: 0.2),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _isSpeaking
                                            ? Icons.stop_rounded
                                            : Icons.volume_up_rounded,
                                        size: 18,
                                        color: _isSpeaking
                                            ? Colors.white
                                            : cs.primary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        _isSpeaking ? tr('Stop') : tr('Listen'),
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: _isSpeaking
                                              ? Colors.white
                                              : cs.primary,
                                        ),
                                      ),
                                      if (_isSpeaking) ...[
                                        const SizedBox(width: 6),
                                        SizedBox(
                                          width: 12,
                                          height: 12,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                const AlwaysStoppedAnimation<
                                                  Color
                                                >(Colors.white),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Visual Widgets (Weather, Crop, Pest cards)
                        if (_parsedResponseData != null &&
                            _parsedResponseData!['hasStructuredData'] ==
                                true) ...[
                          ...AIResponseWidgets.buildResponseWidgets(
                            _aiResponse!,
                            context,
                            weatherData: _parsedResponseData!['weather'],
                            cropData: _parsedResponseData!['crop'],
                            pestData: _parsedResponseData!['pest'],
                            tipsData: _parsedResponseData!['tips'],
                            costData: _parsedResponseData!['cost'],
                            timelineData: _parsedResponseData!['timeline'],
                            comparisonData: _parsedResponseData!['comparison'],
                            equipmentData: _parsedResponseData!['equipment'],
                            locationData: _parsedResponseData!['location'],
                          ),
                        ] else ...[
                          // Fallback: Just show text if no structured data
                          Text(
                            _aiResponse!,
                            style: TextStyle(
                              fontSize: 15,
                              color: cs.onSurface,
                              height: 1.6,
                            ),
                          ),
                        ],

                        const SizedBox(height: 16),
                        // Action buttons
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _buildActionButton(
                              Icons.thumb_up_outlined,
                              'Good',
                              cs,
                              () {
                                HapticFeedback.lightImpact();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(tr('Thanks')),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              },
                            ),
                            _buildActionButton(
                              Icons.thumb_down_outlined,
                              'Bad',
                              cs,
                              () {
                                HapticFeedback.lightImpact();
                              },
                            ),
                            _buildActionButton(
                              Icons.copy_rounded,
                              'Copy',
                              cs,
                              () {
                                HapticFeedback.lightImpact();
                                Clipboard.setData(
                                  ClipboardData(text: _aiResponse!),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(tr('Copied to clipboard')),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                            ),
                            _buildActionButton(
                              Icons.volume_up_rounded,
                              'Read',
                              cs,
                              () async {
                                HapticFeedback.lightImpact();
                                // Remove emojis before speaking for better TTS experience
                                final textToSpeak = _removeEmojisForSpeech(
                                  _aiResponse!,
                                );
                                await _voiceService.speak(textToSpeak);
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildActionButton(
    IconData icon,
    String tooltip,
    ColorScheme cs,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cs.outline.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: cs.onSurfaceVariant),
            const SizedBox(width: 4),
            Text(
              tooltip,
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState(ColorScheme cs) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _sparkleController,
            builder: (context, child) {
              return Transform.rotate(
                angle: _sparkleController.value * 2 * 3.14159,
                child: ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [geminiPurple, geminiBlue],
                  ).createShader(bounds),
                  child: const Icon(
                    Icons.auto_awesome,
                    size: 48,
                    color: Colors.white,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [geminiPurple, geminiBlue],
            ).createShader(bounds),
            child: Text(
              tr('AgroAI is thinking...'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(ColorScheme cs) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 64,
            color: cs.error.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 16),
          Text(
            _errorMessage!,
            style: TextStyle(fontSize: 16, color: cs.error),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () {
              if (_userQuery != null) {
                _messageController.text = _userQuery!;
                _sendMessage();
              }
            },
            icon: const Icon(Icons.refresh_rounded),
            label: Text(tr('Try Again')),
          ),
        ],
      ),
    );
  }

  void _showSuggestedPrompts(BuildContext context, ColorScheme cs) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Suggested Prompts',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            ...[
              '🌾 Best crops for monsoon season?',
              '🐛 How to identify tomato blight?',
              '💧 Water requirements for wheat?',
              '🌱 Organic fertilizers for vegetables?',
              '☀️ Best planting time for rice?',
              '🚜 Modern farming techniques?',
            ].map(
              (prompt) => ListTile(
                leading: const Icon(Icons.lightbulb_outline),
                title: Text(prompt),
                onTap: () {
                  Navigator.pop(context);
                  _sendQuickQuestion(prompt);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Animated introduction overlay
  Widget _buildIntroAnimation(ColorScheme cs, bool isDark) {
    return FadeTransition(
      opacity: _introFadeAnimation,
      child: Container(
        color: isDark
            ? Colors.black.withValues(alpha: 0.95)
            : Colors.white.withValues(alpha: 0.95),
        child: Center(
          child: SlideTransition(
            position: _introSlideAnimation,
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Animated sparkle icon
                    AnimatedBuilder(
                      animation: _sparkleAnimation,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _sparkleAnimation.value * 1.2,
                          child: Container(
                            padding: const EdgeInsets.all(40),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  geminiPurple.withValues(alpha: 0.2),
                                  geminiBlue.withValues(alpha: 0.15),
                                ],
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: ShaderMask(
                              shaderCallback: (bounds) => const LinearGradient(
                                colors: [
                                  geminiPurple,
                                  geminiLightPurple,
                                  geminiBlue,
                                ],
                              ).createShader(bounds),
                              child: const Icon(
                                Icons.auto_awesome,
                                size: 80,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 32),

                    // Welcome text with gradient
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [geminiPurple, geminiBlue],
                      ).createShader(bounds),
                      child: const Text(
                        'Welcome to AgroAI',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Subtitle
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      child: Text(
                        'Your intelligent farming assistant\npowered by Gemini AI',
                        style: TextStyle(
                          fontSize: 16,
                          color: cs.onSurfaceVariant.withValues(alpha: 0.8),
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Features list
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 50),
                      child: Column(
                        children: [
                          _buildIntroFeature(
                            Icons.chat_bubble_outline,
                            tr('Natural Conversations'),
                            tr('Ask questions in your own words'),
                            cs,
                          ),
                          const SizedBox(height: 16),
                          _buildIntroFeature(
                            Icons.history,
                            tr('Chat History'),
                            tr('Access your previous conversations'),
                            cs,
                          ),
                          const SizedBox(height: 16),
                          _buildIntroFeature(
                            Icons.lightbulb_outline,
                            tr('Smart Suggestions'),
                            tr('Get instant farming advice'),
                            cs,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 40),

                    // Tap to continue hint
                    FadeTransition(
                      opacity: _introFadeAnimation,
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _showIntro = false;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 16,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [geminiPurple, geminiBlue],
                            ),
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(
                                color: geminiPurple.withValues(alpha: 0.3),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                tr('Get Started'),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIntroFeature(
    IconData icon,
    String title,
    String subtitle,
    ColorScheme cs,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                geminiPurple.withValues(alpha: 0.15),
                geminiBlue.withValues(alpha: 0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: geminiPurple, size: 24),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 14,
                  color: cs.onSurfaceVariant.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showProfileDialog(BuildContext context, ColorScheme cs) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        contentPadding: EdgeInsets.zero,
        content: Container(
          width: 300,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(28)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header with gradient
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [geminiPurple, geminiBlue],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                ),
                child: Column(
                  children: [
                    // Profile photo
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.white,
                      backgroundImage: _currentUser?.photoURL != null
                          ? NetworkImage(_currentUser!.photoURL!)
                          : null,
                      child: _currentUser?.photoURL == null
                          ? const Icon(
                              Icons.person,
                              size: 40,
                              color: geminiPurple,
                            )
                          : null,
                    ),
                    const SizedBox(height: 16),
                    // User name
                    Text(
                      _currentUser?.displayName ?? 'Guest User',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              // User details
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    // Email
                    if (_currentUser?.email != null) ...[
                      _buildProfileRow(
                        Icons.email_outlined,
                        'Email',
                        _currentUser!.email!,
                        cs,
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Phone number
                    if (_currentUser?.phoneNumber != null) ...[
                      _buildProfileRow(
                        Icons.phone_outlined,
                        'Phone',
                        _currentUser!.phoneNumber!,
                        cs,
                      ),
                      const SizedBox(height: 16),
                    ],

                    // User ID (for reference)
                    _buildProfileRow(
                      Icons.fingerprint,
                      'User ID',
                      _currentUser?.uid.substring(0, 8) ?? 'N/A',
                      cs,
                    ),

                    const SizedBox(height: 24),

                    // Close button
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(tr('Close')),
                      ),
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

  Widget _buildProfileRow(
    IconData icon,
    String label,
    String value,
    ColorScheme cs,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                geminiPurple.withValues(alpha: 0.1),
                geminiPink.withValues(alpha: 0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 20, color: geminiPurple),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: cs.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
