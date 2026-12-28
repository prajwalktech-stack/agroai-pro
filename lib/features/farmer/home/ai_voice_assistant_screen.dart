/// AI Voice Assistant Screen with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This screen uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Preloads 100+ phrases for voice assistant UI.
/// Supports: English (en), Hindi (hi), Kannada (kn), Telugu (te), Tamil (ta)
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../chatbot/services/gemini_service.dart';
import '../chatbot/services/voice_service.dart';
import '../chatbot/services/dynamic_data_service.dart';
import '../chatbot/services/ai_response_parser.dart';
import '../../../services/google_tts_service.dart';
import '../../../services/google_cloud_tts_service_v2.dart';
import '../../../app/local_store.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:developer' as developer;
import '/services/translation/translation_mixin.dart';
import '/services/translation/unified_translation_service.dart';

class AIVoiceAssistantScreen extends StatefulWidget {
  const AIVoiceAssistantScreen({super.key});

  @override
  State<AIVoiceAssistantScreen> createState() => _AIVoiceAssistantScreenState();
}

class _AIVoiceAssistantScreenState extends State<AIVoiceAssistantScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  final GeminiService _geminiService = GeminiService();
  final VoiceService _voiceService = VoiceService();
  final GoogleCloudTTSService _cloudTtsService = GoogleCloudTTSService();
  final GoogleTTSService _deviceTtsService = GoogleTTSService();
  final ScrollController _scrollController = ScrollController();

  // Flag to track which TTS service is available
  bool _useCloudTts = false;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  bool _isListening = false;
  bool _isSpeaking = false;
  bool _isProcessing = false;
  bool _hasIntroduced = false;

  // Conversational mode - continuous voice conversation (auto-restart mic after AI speaks)
  bool _isConversationalMode = false;

  // Store conversation messages for display
  final List<Map<String, dynamic>> _conversationMessages = [];

  // User personalization
  User? _currentUser;
  String _userName = 'Farmer';

  // Multi-language support
  String _userLanguageCode = 'en';
  String _userLanguageName = 'English';
  String _partialText = ''; // For showing partial speech recognition results

  // Language display names
  static const Map<String, String> _languageDisplayNames = {
    'en': 'English',
    'hi': 'हिंदी (Hindi)',
    'kn': 'ಕನ್ನಡ (Kannada)',
    'te': 'తెలుగు (Telugu)',
    'ta': 'தமிழ் (Tamil)',
  };

  @override
  void initState() {
    super.initState();

    _preloadVoiceAssistantTranslations();
    _loadUserData();
    _initializeTts();
    _initializeAnimations();
    _initializeLanguage();

    // Auto-introduce after a short delay
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _introduceAI();
      }
    });
  }

  /// Preload voice assistant translations using three-tier translation system
  /// Uses UnifiedTranslationService: Google → Azure → Fallback
  /// Supports: English, Hindi, Kannada, Telugu, Tamil
  Future<void> _preloadVoiceAssistantTranslations() async {
    try {
      final phrases = [
        // App bar & branding
        'AgroAI Voice Assistant',
        'AgroAI',
        'Powered by Gemini AI',
        'Voice Assistant',

        // Primary actions
        'Stop Conversation',
        'Start Conversation',
        'Tap to speak',
        'Hold to record',
        'Release to send',

        // Status messages - listening
        '🎤 I\'m listening...\nSpeak now',
        '🎤 Listening... (speak now)',
        'Listening...',
        'Speak now',
        'Say something',

        // Status messages - processing
        '⚙️ Processing your request...',
        '⚙️ Processing...',
        'Processing...',
        'Analyzing...',
        'Understanding...',
        'Searching...',

        // Status messages - speaking
        '🔊 Speaking...',
        '🔊 AI is speaking...',
        'Speaking...',
        'Reading response',

        // Status messages - ready
        'Initializing Voice Assistant...',
        '✓ Ready\nTap the microphone to speak',
        '✓ Ready - Tap mic to speak',
        'Ready',
        'Tap mic to start',
        'Voice Active',

        // Conversation mode
        'Voice conversation stopped. Tap mic to start again.',
        'Voice conversation ended. Tap mic to start new conversation.',
        'Conversational mode active',
        'Auto-listening enabled',

        // Message bubble labels
        'You',
        'AgroAI',
        'User',
        'Assistant',

        // Error messages
        'Unable to initialize voice. Please check permissions.',
        'Failed to start listening:',
        'Error',
        'Sorry',
        'I encountered an error. Please tap mic to try again.',
        'Voice recognition failed',
        'Microphone not available',
        'Permission denied',
        'Connection error',
        'Please try again',

        // Permissions
        'Microphone permission required',
        'Grant permission',
        'Check microphone permissions',
        'Enable microphone access',

        // Introduction prompts
        'Hello',
        'Hi',
        'Welcome',
        'How can I help you?',
        'How can I help you today?',
        'Ask me anything',
        'I\'m here to help',

        // Conversation ending
        'Thank you',
        'Goodbye',
        'Bye',
        'Take care',
        'Happy farming',
        'Good luck',
        'See you soon',
        'Anytime',
        'You\'re welcome',

        // Voice tips
        'Speak clearly',
        'Use short sentences',
        'Be specific',
        'Avoid background noise',
        'Try again',

        // Real-time data indicators
        'Fetching weather data...',
        'Getting market prices...',
        'Finding nearby stores...',
        'Searching products...',
        'Loading information...',

        // Response types
        'Here\'s what I found',
        'Based on your question',
        'Let me help you with that',
        'I can assist you with',
        'Here\'s my recommendation',

        // Farming topics (common queries)
        'Crop cultivation',
        'Pest control',
        'Disease management',
        'Weather forecast',
        'Market prices',
        'Government schemes',
        'Agricultural stores',
        'Fertilizers',
        'Seeds',
        'Equipment',
        'Irrigation',

        // Actions
        'Retry',
        'Cancel',
        'Close',
        'Continue',
        'Stop',
        'Start',
        'Pause',
        'Resume',

        // Feedback
        'Got it',
        'Understood',
        'Okay',
        'Yes',
        'No',
        'Maybe',

        // Session management
        'New conversation',
        'End conversation',
        'Conversation ended',
        'Session active',
        'Session ended',
      ];

      await UnifiedTranslationService().initialize();
      await UnifiedTranslationService().translateBatch(phrases);

      developer.log(
        '✅ AI_VOICE_ASSISTANT: Preloaded \${phrases.length} phrases via three-tier translation',
      );
    } catch (e) {
      developer.log('❌ AI_VOICE_ASSISTANT: Translation preload error: \$e');
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _scrollController.dispose();
    // Stop both TTS services
    if (_useCloudTts) {
      _cloudTtsService.stop();
    } else {
      _deviceTtsService.stop();
    }
    _voiceService.stopListening();
    _voiceService.dispose();
    super.dispose();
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
            _userName = name.trim().split(' ').first; // Use first name
          });
          developer.log('👤 User name loaded: $_userName');
        }
      }
    } catch (e) {
      developer.log('⚠️ Could not load user name: $e');
    }

    if (_currentUser != null && mounted) {
      setState(() {});
    }
  }

  Future<void> _initializeLanguage() async {
    try {
      // Load user's selected language
      final prefs = await SharedPreferences.getInstance();
      final languageCode = prefs.getString('selected_language') ?? 'en';

      developer.log(
        '🌐 VOICE ASSISTANT: Loading language from SharedPreferences: $languageCode',
      );

      // Update state with language info
      setState(() {
        _userLanguageCode = languageCode;
        _userLanguageName = _languageDisplayNames[languageCode] ?? 'English';
      });

      // Set language in voice service for proper STT locale
      _voiceService.setUserLanguage(languageCode);
      developer.log(
        '✅ VOICE ASSISTANT: VoiceService language set to: $languageCode',
      );

      // Configure Gemini service with language
      _geminiService.setLanguage(languageCode);
      developer.log(
        '✅ VOICE ASSISTANT: GeminiService language set to: $languageCode',
      );

      // Start chat session with language-aware prompts
      _geminiService.startNewChat();

      developer.log(
        '✅ VOICE ASSISTANT: Language initialized: $languageCode ($_userLanguageName)',
      );
      developer.log(
        '   STT Locale: ${VoiceService.getSttLocale(languageCode)}',
      );
      developer.log(
        '   TTS Locale: ${VoiceService.getTtsLocale(languageCode)}',
      );
    } catch (e) {
      developer.log('❌ VOICE ASSISTANT: Language initialization failed: $e');
      // Fallback to defaults
      _geminiService.startNewChat();
    }
  }

  Future<void> _initializeTts() async {
    // Try Cloud TTS first (premium Neural2 voices)
    try {
      await _cloudTtsService.initialize();
      if (_cloudTtsService.isInitialized) {
        setState(() {
          _useCloudTts = true;
        });
        developer.log('✓ Premium Cloud TTS initialized (Neural2 voices)');
        return;
      }
    } catch (e) {
      developer.log('⚠️ Cloud TTS not available: $e');
    }

    // Fallback to device TTS
    try {
      await _deviceTtsService.initialize();
      developer.log('✓ Device TTS initialized (fallback)');
    } catch (e) {
      developer.log('❌ Error initializing device TTS: $e');
    }
  }

  void _initializeAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  Future<void> _introduceAI() async {
    setState(() {
      _isProcessing = true;
      _isSpeaking = true;
      _isConversationalMode = true; // Enable conversational mode from start
    });

    try {
      // Get real-time introduction from Gemini AI with personalization
      final introPrompt =
          '''Introduce yourself as AgroAI, a friendly voice assistant for farmers, powered by Google Gemini. 

Address the user as "$_userName" in your introduction to make it personal and warm!

Be warm, enthusiastic, and personable! Use emojis naturally throughout your response.

Briefly mention you can help with:
- 🌾 Crop cultivation and farming tips
- 🐛 Pest and disease identification
- ☀️ Weather forecasting and alerts
- 💰 Market prices and selling advice
- 🏛️ Government schemes and subsidies

Keep it conversational, friendly, and under 100 words. 
End with "How can I help you today $_userName?" or a similar friendly question using their name.

Important: Use emojis naturally, be enthusiastic, speak like a helpful friend - NOT like a robot or textbook!''';

      final response = await _geminiService.sendTextQuery(introPrompt);
      final cleanText = _cleanText(response);

      if (!mounted) return;

      setState(() {
        _isProcessing = false;
        _hasIntroduced = true;
        // Add AI introduction to conversation
        _conversationMessages.add({
          'role': 'ai',
          'text': cleanText,
          'timestamp': DateTime.now(),
        });
        developer.log(
          '💬 AI introduction added. Total messages: ${_conversationMessages.length}',
        );
      });

      await _speak(cleanText);
      // Force scroll after introduction
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToBottom();
      });
    } catch (e) {
      developer.log('Error during introduction: $e');

      // Fallback to simple message if Gemini fails
      final fallbackText =
          '''Hello $_userName! 👋 I am AgroAI, your friendly farming assistant! 🌾

I can help you with:
- 🌱 Crop advice and cultivation tips
- 🐛 Pest & disease management
- ☀️ Weather updates
- 💰 Market prices
- 🏛️ Government schemes

How can I help you today $_userName?''';

      if (!mounted) return;

      setState(() {
        _isProcessing = false;
        // DO NOT set _isSpeaking = false here, let _speak() handle it via onComplete
        _hasIntroduced = true;
        _isConversationalMode = true; // Ensure conversational mode is on
        // Add fallback introduction to conversation
        _conversationMessages.add({
          'role': 'ai',
          'text': fallbackText,
          'timestamp': DateTime.now(),
        });
        developer.log(
          '💬 Fallback AI introduction added. Total messages: ${_conversationMessages.length}',
        );
      });

      // Speak fallback without isGoodbye flag to enable auto-restart
      await _speak(fallbackText, isGoodbye: false);
      // Force scroll after fallback introduction
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToBottom();
      });
    }
  }

  Future<void> _speak(String text, {bool isGoodbye = false}) async {
    if (text.isEmpty) return;

    setState(() => _isSpeaking = true);

    try {
      // Clean text for speech - remove emojis and special characters
      String speechText = text;

      // Remove emojis
      speechText = speechText.replaceAll(
        RegExp(
          r'[\u{1F300}-\u{1F9FF}]|[\u{2600}-\u{26FF}]|[\u{2700}-\u{27BF}]',
          unicode: true,
        ),
        '',
      );

      // Remove brackets and special markers that shouldn't be spoken
      speechText = speechText.replaceAll(
        RegExp(r'\[[^\]]*\]'),
        '',
      ); // Remove [text]
      speechText = speechText.replaceAll(
        RegExp(r'\{[^}]*\}'),
        '',
      ); // Remove {text}

      // Remove bullet points and list markers for cleaner speech
      speechText = speechText.replaceAll('•', '');
      speechText = speechText.replaceAll(
        RegExp(r'^\s*[-*]\s*', multiLine: true),
        '',
      );

      // Clean up multiple punctuation
      speechText = speechText.replaceAll(RegExp(r'!{2,}'), '.');
      speechText = speechText.replaceAll(RegExp(r'\?{2,}'), '?');

      // Remove extra whitespace
      speechText = speechText.replaceAll(RegExp(r'\s+'), ' ').trim();

      developer.log(
        '🔊 Starting to speak: ${speechText.substring(0, speechText.length > 50 ? 50 : speechText.length)}...',
      );

      // Speak with completion callback using appropriate TTS service
      if (_useCloudTts) {
        await _cloudTtsService.speak(
          speechText,
          onComplete: () async {
            developer.log('✅ Cloud TTS speech completed');
            developer.log(
              '   Current state: mounted=$mounted, _hasIntroduced=$_hasIntroduced',
            );
            developer.log(
              '   Flags: _isListening=$_isListening, isGoodbye=$isGoodbye, _isConversationalMode=$_isConversationalMode',
            );

            if (!mounted) {
              developer.log('⚠️ Widget unmounted, stopping');
              return;
            }

            setState(() => _isSpeaking = false);
            developer.log('✅ State updated: _isSpeaking = false');

            // AUTOMATIC VOICE REACTIVATION - Like natural conversation
            // Auto-start listening after AI finishes speaking
            if (_hasIntroduced &&
                !_isListening &&
                !isGoodbye &&
                _isConversationalMode) {
              developer.log(
                '🔄 Conditions met for auto-restart. Waiting 800ms...',
              );
              await Future.delayed(const Duration(milliseconds: 800));

              // Double-check conditions after delay
              if (mounted &&
                  !_isListening &&
                  !_isSpeaking &&
                  _isConversationalMode) {
                developer.log(
                  '🎤 Auto-reactivating microphone for user response!',
                );
                await _startListening();
              } else {
                developer.log(
                  '❌ Auto-restart blocked: mounted=$mounted, _isListening=$_isListening, _isSpeaking=$_isSpeaking, _isConversationalMode=$_isConversationalMode',
                );
              }
            } else {
              developer.log('❌ Auto-restart conditions not met:');
              developer.log('   _hasIntroduced=$_hasIntroduced');
              developer.log('   _isListening=$_isListening');
              developer.log('   isGoodbye=$isGoodbye');
              developer.log('   _isConversationalMode=$_isConversationalMode');
            }
          },
        );
      } else {
        await _deviceTtsService.speak(
          speechText,
          onComplete: () async {
            developer.log('✅ Device TTS speech completed');
            developer.log(
              '   Current state: mounted=$mounted, _hasIntroduced=$_hasIntroduced',
            );
            developer.log(
              '   Flags: _isListening=$_isListening, isGoodbye=$isGoodbye, _isConversationalMode=$_isConversationalMode',
            );

            if (!mounted) {
              developer.log('⚠️ Widget unmounted, stopping');
              return;
            }

            setState(() => _isSpeaking = false);
            developer.log('✅ State updated: _isSpeaking = false');

            // AUTOMATIC VOICE REACTIVATION - Like natural conversation
            if (_hasIntroduced &&
                !_isListening &&
                !isGoodbye &&
                _isConversationalMode) {
              developer.log(
                '🔄 Conditions met for auto-restart. Waiting 800ms...',
              );
              await Future.delayed(const Duration(milliseconds: 800));

              // Double-check conditions after delay
              if (mounted &&
                  !_isListening &&
                  !_isSpeaking &&
                  _isConversationalMode) {
                developer.log(
                  '🎤 Auto-reactivating microphone for user response!',
                );
                await _startListening();
              } else {
                developer.log(
                  '❌ Auto-restart blocked: mounted=$mounted, _isListening=$_isListening, _isSpeaking=$_isSpeaking, _isConversationalMode=$_isConversationalMode',
                );
              }
            } else {
              developer.log('❌ Auto-restart conditions not met:');
              developer.log('   _hasIntroduced=$_hasIntroduced');
              developer.log('   _isListening=$_isListening');
              developer.log('   isGoodbye=$isGoodbye');
              developer.log('   _isConversationalMode=$_isConversationalMode');
            }
          },
        );
      }
    } catch (e) {
      developer.log('❌ Error speaking: $e');
      if (mounted) {
        setState(() => _isSpeaking = false);
      }
    }
  }

  Future<void> _startListening() async {
    if (_isListening || _isSpeaking) {
      developer.log(
        '⚠️ Cannot start listening: _isListening=$_isListening, _isSpeaking=$_isSpeaking',
      );
      return;
    }

    developer.log('🎤 Starting to listen in $_userLanguageName...');
    developer.log('   Language code: $_userLanguageCode');
    developer.log(
      '   STT Locale: ${VoiceService.getSttLocale(_userLanguageCode)}',
    );
    developer.log('   Conversational mode: $_isConversationalMode');

    setState(() {
      _isListening = true;
      _partialText = ''; // Clear partial text
    });

    try {
      final initialized = await _voiceService.initialize();
      if (!initialized) {
        if (mounted) {
          setState(() => _isListening = false);
          _showError(
            tr('Unable to initialize voice. Please check permissions.'),
          );
        }
        return;
      }

      // Use the new multi-language startListening method
      await _voiceService.startListening(
        onResult: (text) {
          developer.log(
            '📝 Voice result received in $_userLanguageName: "$text"',
          );
          setState(
            () => _partialText = '',
          ); // Clear partial text on final result
          if (text.isNotEmpty && mounted) {
            _handleUserInput(text);
          }
        },
        useUserLanguage: true, // Use user's preferred language
        partialResults: true, // Enable partial results for better UX
        onPartialResult: (partialText) {
          // Show partial results while user is speaking
          if (mounted && partialText.isNotEmpty) {
            setState(() => _partialText = partialText);
            developer.log('📝 Partial: "$partialText"');
          }
        },
      );

      developer.log('✅ Listening started successfully in $_userLanguageName');
    } catch (e) {
      developer.log('❌ Error starting listening: $e');
      if (mounted) {
        setState(() => _isListening = false);
        _showError('${tr('Failed to start listening:')} $e');
      }
    }
  }

  Future<void> _stopListening() async {
    if (!_isListening) return;

    developer.log('🛑 Stopping listening...');
    await _voiceService.stopListening();
    if (mounted) {
      setState(() {
        _isListening = false;
        _partialText = '';
      });
    }
  }

  /// Stop conversation completely (manual stop)
  Future<void> _stopConversation() async {
    developer.log('🛑 Stopping conversation manually...');

    // Stop TTS if speaking
    if (_isSpeaking) {
      if (_useCloudTts) {
        await _cloudTtsService.stop();
      } else {
        await _deviceTtsService.stop();
      }
    }

    // Stop listening if active
    if (_isListening) {
      await _voiceService.stopListening();
    }

    if (mounted) {
      setState(() {
        _isSpeaking = false;
        _isListening = false;
        _isConversationalMode = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.stop_circle, color: Colors.white, size: 20),
              SizedBox(width: 12),
              Text(tr('Voice conversation stopped. Tap mic to start again.')),
            ],
          ),
          backgroundColor: Colors.orange.shade700,
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Check if user input indicates they want to end the conversation
  bool _isEndingConversation(String userText) {
    final lowerText = userText.toLowerCase().trim();

    // Exact match phrases
    final exactPhrases = [
      'thank you',
      'thanks',
      'no thanks',
      'that\'s all',
      'that is all',
      'nothing else',
      'no more',
      'i\'m done',
      'im done',
      'all done',
      'bye',
      'goodbye',
      'good bye',
      'stop',
      'exit',
      'quit',
      'close',
      'end',
    ];

    // Check for exact matches
    if (exactPhrases.contains(lowerText)) {
      return true;
    }

    // Check for short responses that indicate ending
    final words = lowerText.split(' ');
    if (words.length <= 2) {
      final endingWords = [
        'ok',
        'okay',
        'fine',
        'no',
        'nope',
        'nah',
        'done',
        'enough',
        'good',
      ];

      for (final word in words) {
        if (endingWords.contains(word)) {
          return true;
        }
      }
    }

    // Check for ending phrases within the text
    final containsPhrases = [
      'thank you',
      'thanks',
      'that\'s all',
      'nothing else',
      'no more questions',
      'no more',
      'i\'m good',
      'im good',
      'all set',
    ];

    for (final phrase in containsPhrases) {
      if (lowerText.contains(phrase)) {
        return true;
      }
    }

    return false;
  }

  Future<void> _handleUserInput(String userText) async {
    developer.log('📥 Handling user input: "$userText"');
    await _stopListening();

    if (userText.trim().isEmpty) {
      developer.log('⚠️ Empty user text, ignoring');
      return;
    }

    setState(() {
      _isProcessing = true;
      // Add user message to conversation
      _conversationMessages.add({
        'role': 'user',
        'text': userText,
        'timestamp': DateTime.now(),
      });
      developer.log(
        '💬 User message added to conversation. Total messages: ${_conversationMessages.length}',
      );
    });

    // Force scroll to bottom after adding message
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom();
    });

    // Check if user wants to end the conversation
    final shouldEnd = _isEndingConversation(userText);
    developer.log('🔍 Should end conversation: $shouldEnd');

    try {
      String response;
      Map<String, dynamic> realTimeData = {}; // Declare outside if/else
      bool isConversationEnd = shouldEnd; // Track if conversation should end

      if (shouldEnd) {
        // Give a friendly goodbye response with [CONVERSATION_END] marker
        response = await _geminiService.sendTextQuery(
          '''The user "$_userName" said: "$userText"

This seems like they want to end our conversation. Give a warm, friendly goodbye message.
Keep it brief (1-2 sentences max). Include a relevant emoji like 👋 or 🌾.
Use their name "$_userName" in the goodbye for a personal touch.

START your response with: [CONVERSATION_END]

Examples:
- "[CONVERSATION_END] You're welcome $_userName! 👋 Happy farming! 🌾"
- "[CONVERSATION_END] Anytime $_userName! Best wishes for your crops! 🌱"
- "[CONVERSATION_END] Glad I could help $_userName! Good luck with your farming! 🌾✨"

Make it natural and warm!''',
        );
      } else {
        // DYNAMIC REAL-TIME DATA FETCHING
        String contextData = '';
        final messageLower = userText.toLowerCase();

        // 1. Weather Data
        if (messageLower.contains('weather') ||
            messageLower.contains('temperature') ||
            messageLower.contains('rain') ||
            messageLower.contains('climate') ||
            messageLower.contains('forecast')) {
          developer.log('🌤️ Weather query detected');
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
            }
          } catch (e) {
            developer.log('❌ Error fetching weather: $e');
          }
        }

        // 2. Equipment/Product Data
        if (messageLower.contains('tractor') ||
            messageLower.contains('seed') ||
            messageLower.contains('fertilizer') ||
            messageLower.contains('pesticide') ||
            messageLower.contains('equipment')) {
          developer.log('🚜 Equipment query detected');
          try {
            String category = 'equipment';
            if (messageLower.contains('tractor')) {
              category = 'tractor';
            } else if (messageLower.contains('seed')) {
              category = 'seed';
            } else if (messageLower.contains('fertilizer')) {
              category = 'fertilizer';
            } else if (messageLower.contains('pesticide')) {
              category = 'pesticide';
            }

            final equipmentData = await DynamicDataService.fetchEquipmentData(
              category,
              userText,
            );
            if (equipmentData != null) {
              realTimeData['equipment'] = equipmentData;
              contextData += '\n\n[REAL-TIME PRODUCT DATA]';
              contextData += '\nCategory: ${equipmentData['category']}';
              contextData +=
                  '\nProducts: ${equipmentData['totalResults']} available';
            }
          } catch (e) {
            developer.log('❌ Error fetching equipment: $e');
          }
        }

        // 3. Nearby Locations
        if (messageLower.contains('near') ||
            messageLower.contains('nearby') ||
            messageLower.contains('showroom') ||
            messageLower.contains('dealer') ||
            messageLower.contains('store')) {
          developer.log('📍 Location query detected');
          try {
            String locationType = 'store';
            if (messageLower.contains('showroom')) locationType = 'showroom';
            if (messageLower.contains('dealer')) locationType = 'dealer';

            final locationData = await DynamicDataService.fetchNearbyLocations(
              locationType,
            );
            if (locationData != null) {
              realTimeData['locations'] = locationData;
              contextData += '\n\n[NEARBY LOCATIONS]';
              contextData += '\nType: ${locationData['locationType']}';
              contextData +=
                  '\nFound: ${locationData['locations'].length} places';
            }
          } catch (e) {
            developer.log('❌ Error fetching locations: $e');
          }
        }

        // 4. Crop Prices
        if ((messageLower.contains('price') || messageLower.contains('cost')) &&
            (messageLower.contains('rice') ||
                messageLower.contains('wheat') ||
                messageLower.contains('cotton'))) {
          developer.log('💰 Price query detected');
          try {
            String cropName = 'rice';
            if (messageLower.contains('wheat')) cropName = 'wheat';
            if (messageLower.contains('cotton')) cropName = 'cotton';

            final priceData = await DynamicDataService.fetchCropPrices(
              cropName,
            );
            if (priceData != null) {
              realTimeData['prices'] = priceData;
              contextData += '\n\n[MARKET PRICES]';
              contextData += '\nCrop: ${priceData['cropName']}';
              contextData +=
                  '\nPrice: ₹${priceData['currentPrice']} ${priceData['unit']}';
              contextData +=
                  '\nTrend: ${priceData['change']} (${priceData['trend']})';
            }
          } catch (e) {
            developer.log('❌ Error fetching prices: $e');
          }
        }

        // Enhanced prompt with personalization and real-time data
        final enhancedPrompt = AIResponseParser.enhancePromptForStructuredData(
          '''You are AgroAI, a friendly agricultural voice assistant chatting with $_userName.

PERSONALIZED INTERACTION:
- Address the user as "$_userName" occasionally to make it personal
- Use warm greetings and friendly terms
- Make the conversation feel natural and helpful

VOICE-OPTIMIZED RESPONSES:
- Keep responses concise and easy to understand when spoken
- Use clear, simple language
- Break complex information into digestible points
- Use emojis to add warmth (they show in UI but not in speech)

PRODUCT RECOMMENDATIONS:
When discussing products, mention specific brands and models.
For each product, include: [IMAGE_SEARCH: product name brand model]
Example: [IMAGE_SEARCH: Mahindra 575 DI tractor]

STRUCTURED DATA:
When discussing crops, mention:
- Crop name clearly
- Growing season/duration
- Water requirements
- Soil type needed

When discussing pests/diseases:
- Name clearly
- Severity level (Low/Medium/High)
- Symptoms
- Treatment methods

CONVERSATION ENDING DETECTION:
If your response is:
- A farewell or goodbye (e.g., "Goodbye!", "Take care!", "Happy farming!")
- A closing statement indicating conversation end
- An acknowledgment that the user wants to end the conversation

Then START your response with the exact marker: [CONVERSATION_END]

Examples:
- "[CONVERSATION_END] Goodbye $_userName! Happy farming! 🌾"
- "[CONVERSATION_END] Take care $_userName! Good luck with your crops! 🌱"
- "[CONVERSATION_END] You're welcome friend! Feel free to ask anytime. Bye! 👋"

User's question: $userText
$contextData

Respond in a warm, conversational, voice-friendly way with relevant emojis. Keep it concise but informative!''',
        );

        response = await _geminiService.sendChatMessage(enhancedPrompt);

        // Check if AI detected conversation end
        if (response.contains('[CONVERSATION_END]')) {
          isConversationEnd = true;
          developer.log(
            '🏁 AI detected conversation end with [CONVERSATION_END] marker',
          );
        }
      }

      // Clean response and remove [CONVERSATION_END] marker if present
      final cleanText = _cleanText(
        response.replaceAll('[CONVERSATION_END]', '').trim(),
      );
      developer.log(
        '🤖 AI Response: ${cleanText.substring(0, cleanText.length > 100 ? 100 : cleanText.length)}...',
      );

      // Inject real-time data into parsed response
      if (realTimeData.isNotEmpty) {
        developer.log(
          '📊 Real-time data injected: ${realTimeData.keys.join(", ")}',
        );
      }

      if (!mounted) return;

      setState(() {
        _isProcessing = false;
        // Add AI response to conversation
        _conversationMessages.add({
          'role': 'ai',
          'text': cleanText,
          'timestamp': DateTime.now(),
        });
        developer.log(
          '💬 AI message added to conversation. Total messages: ${_conversationMessages.length}',
        );
        developer.log(
          '📝 Last message role: ${_conversationMessages.last['role']}, text length: ${(cleanText).length}',
        );
      });

      // Force scroll to bottom after adding message
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToBottom();
      });

      // If conversation ended, exit conversational mode
      if (isConversationEnd) {
        developer.log('🏁 Conversation end detected - stopping voice mode');
        if (mounted) {
          setState(() {
            _isConversationalMode = false;
          });
        }
      }

      developer.log(
        '🔊 Starting to speak response (isGoodbye: $isConversationEnd)',
      );
      // Pass isGoodbye flag to prevent auto-listening if conversation is ending
      await _speak(cleanText, isGoodbye: isConversationEnd);

      // If this was an ending conversation, show confirmation
      if (isConversationEnd) {
        developer.log('✅ Conversation ended');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      tr(
                        'Voice conversation ended. Tap mic to start new conversation.',
                      ),
                      style: const TextStyle(color: Colors.white),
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
    } catch (e) {
      developer.log('❌ Error getting AI response: $e');
      if (!mounted) return;

      setState(() {
        _isProcessing = false;
        _isConversationalMode = false; // Exit conversational mode on error
      });

      // Speak error message but don't auto-restart (let user decide)
      await _speak(
        '${tr('Sorry')} $_userName, ${tr('I encountered an error. Please tap mic to try again.')}',
        isGoodbye: true, // Prevent auto-restart after error
      );
    }
  }

  String _cleanText(String text) {
    String cleaned = text;

    // Remove markdown formatting but preserve emojis and structure
    cleaned = cleaned.replaceAll(RegExp(r'\*\*([^*]+)\*\*'), r'$1'); // Bold
    cleaned = cleaned.replaceAll(RegExp(r'\*([^*]+)\*'), r'$1'); // Italic
    cleaned = cleaned.replaceAll(
      RegExp(r'^#{1,6}\s+', multiLine: true),
      '',
    ); // Headers
    cleaned = cleaned.replaceAll(RegExp(r'```[^\n]*\n'), ''); // Code blocks
    cleaned = cleaned.replaceAll('```', '');
    cleaned = cleaned.replaceAll(RegExp(r'`([^`]+)`'), r'$1'); // Inline code

    // Remove special markers and formatting
    cleaned = cleaned.replaceAll('[CONVERSATION_END]', '');
    cleaned = cleaned.replaceAll('[IMAGE_SEARCH:', '');
    cleaned = cleaned.replaceAll(RegExp(r'\[REAL-TIME[^\]]*\]'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\[MARKET[^\]]*\]'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\[NEARBY[^\]]*\]'), '');

    // Clean up dollar signs and special symbols
    cleaned = cleaned.replaceAll(
      RegExp(r'\$\d+'),
      '•',
    ); // Replace $1, $2 with bullets
    cleaned = cleaned.replaceAll(
      RegExp(r'^\$\s*', multiLine: true),
      '• ',
    ); // $ at line start
    cleaned = cleaned.replaceAll(
      RegExp(r'[*_~`]'),
      '',
    ); // Remove remaining markdown symbols

    // Clean up excessive punctuation that could affect TTS
    cleaned = cleaned.replaceAll(
      RegExp(r'!{2,}'),
      '!',
    ); // Multiple ! to single !
    cleaned = cleaned.replaceAll(
      RegExp(r'\?{2,}'),
      '?',
    ); // Multiple ? to single ?
    cleaned = cleaned.replaceAll(
      RegExp(r'\.{4,}'),
      '...',
    ); // Multiple dots to ellipsis

    // Remove extra whitespace and newlines
    cleaned = cleaned.replaceAll(RegExp(r'\n{3,}'), '\n\n'); // Max 2 newlines
    cleaned = cleaned.replaceAll(
      RegExp(r' {2,}'),
      ' ',
    ); // Multiple spaces to single space

    return cleaned.trim();
  }

  void _scrollToBottom() {
    developer.log('📜 Attempting to scroll to bottom...');
    // Use post-frame callback to ensure ListView is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        developer.log(
          '📜 Scrolling to position: ${_scrollController.position.maxScrollExtent}',
        );
        // Delay slightly to ensure message is rendered
        Future.delayed(const Duration(milliseconds: 100), () {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      } else {
        developer.log('⚠️ ScrollController has no clients yet');
      }
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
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
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4285F4), Color(0xFFEA4335)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('AgroAI Voice Assistant'),
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  tr('Powered by Gemini AI'),
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          // Stop button - stops entire conversation
          if (_isSpeaking || _isListening || _isConversationalMode)
            IconButton(
              icon: const Icon(Icons.stop_circle, color: Colors.red),
              onPressed: _stopConversation,
              tooltip: tr('Stop Conversation'),
            ),
        ],
      ),
      body: Column(
        children: [
          // Conversation messages area
          Expanded(
            child: _conversationMessages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildPulsingMic(),
                        const SizedBox(height: 20),

                        // Current status text
                        if (_isProcessing)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              tr('⚙️ Processing your request...'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          )
                        else if (_isListening)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              tr('🎤 I\'m listening...\nSpeak now'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.red,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          )
                        else if (_isSpeaking)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              tr('🔊 Speaking...'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF4285F4),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          )
                        else if (!_hasIntroduced)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              tr('Initializing Voice Assistant...'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              tr('✓ Ready\nTap the microphone to speak'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.green,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                    ),
                  )
                : ListView.builder(
                    key: ValueKey(_conversationMessages.length),
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 16,
                    ),
                    itemCount: _conversationMessages.length,
                    itemBuilder: (context, index) {
                      final message = _conversationMessages[index];
                      developer.log(
                        '🔨 Building message $index: ${message['role']} - ${(message['text'] as String).substring(0, (message['text'] as String).length > 30 ? 30 : (message['text'] as String).length)}...',
                      );
                      return _buildMessageBubble(message);
                    },
                    physics: const BouncingScrollPhysics(),
                  ),
          ),

          // Status indicator
          _buildStatusIndicator(),

          // Voice control button
          _buildVoiceButton(),
        ],
      ),
    );
  }

  Widget _buildPulsingMic() {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _pulseAnimation.value,
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4285F4), Color(0xFFEA4335)],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4285F4).withValues(alpha: 0.3),
                  blurRadius: 15,
                  spreadRadius: 3,
                ),
              ],
            ),
            child: const Icon(Icons.mic, color: Colors.white, size: 28),
          ),
        );
      },
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> message) {
    final isUser = message['role'] == 'user';
    final text = message['text'] as String;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        decoration: BoxDecoration(
          gradient: isUser
              ? const LinearGradient(
                  colors: [Color(0xFF4285F4), Color(0xFF0F9D58)],
                )
              : null,
          color: isUser ? null : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isUser ? Icons.person : Icons.auto_awesome,
                  size: 16,
                  color: isUser ? Colors.white : const Color(0xFF4285F4),
                ),
                const SizedBox(width: 8),
                Text(
                  isUser ? tr('You') : tr('AgroAI'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isUser ? Colors.white : Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              text,
              style: TextStyle(
                fontSize: 14,
                color: isUser ? Colors.white : Colors.black87,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusIndicator() {
    String statusText = '';
    Color statusColor = Colors.grey;
    bool showConversationalBadge = false;
    bool showLanguageBadge = false;

    if (_isSpeaking) {
      statusText = tr('🔊 AI is speaking...');
      statusColor = const Color(0xFF4285F4);
      showConversationalBadge = _isConversationalMode;
    } else if (_isListening) {
      // Show partial text if available, otherwise show listening status
      if (_partialText.isNotEmpty) {
        statusText = '🎤 "$_partialText"';
      } else {
        statusText = tr('🎤 Listening in $_userLanguageName...');
      }
      statusColor = Colors.red;
      showConversationalBadge = _isConversationalMode;
      showLanguageBadge = true;
    } else if (_isProcessing) {
      statusText = tr('⚙️ Processing...');
      statusColor = Colors.orange;
      showConversationalBadge = _isConversationalMode;
    } else if (_hasIntroduced) {
      statusText = tr('✓ Ready - Tap mic to speak');
      statusColor = Colors.green;
    }

    if (statusText.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        border: Border(
          top: BorderSide(color: statusColor.withValues(alpha: 0.3)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_isListening || _isSpeaking)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(statusColor),
                  ),
                ),
              if (_isListening || _isSpeaking) const SizedBox(width: 8),
              Flexible(
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
              // Conversational mode badge
              if (showConversationalBadge) ...[
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green.shade300),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        size: 14,
                        color: Colors.green.shade700,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        tr('Voice Active'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.green.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          // Language indicator when listening
          if (showLanguageBadge && _userLanguageCode != 'en') ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF4285F4).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF4285F4).withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.language,
                    size: 14,
                    color: Color(0xFF4285F4),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _userLanguageName,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4285F4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVoiceButton() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Main voice button - tap to start/stop, shows stop icon in conversational mode
          GestureDetector(
            onTap: _isProcessing
                ? null
                : () {
                    if (_isConversationalMode &&
                        (_isListening || _isSpeaking)) {
                      // Stop conversation if in active conversational mode
                      _stopConversation();
                    } else if (_isListening) {
                      // Just stop listening if not in conversational mode
                      _stopListening();
                    } else {
                      // Start listening and enable conversational mode
                      setState(() => _isConversationalMode = true);
                      _startListening();
                    }
                  },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _isSpeaking
                      ? const [
                          Color(0xFF0F9D58),
                          Color(0xFF4285F4),
                        ] // Green when speaking
                      : _isListening
                      ? const [
                          Color(0xFFEA4335),
                          Color(0xFFFBBC04),
                        ] // Red/yellow when listening
                      : const [
                          Color(0xFF4285F4),
                          Color(0xFF0F9D58),
                        ], // Blue/green when ready
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color:
                        (_isSpeaking
                                ? const Color(0xFF0F9D58)
                                : _isListening
                                ? const Color(0xFFEA4335)
                                : const Color(0xFF4285F4))
                            .withValues(alpha: 0.5),
                    blurRadius: 20,
                    spreadRadius: _isListening || _isSpeaking ? 8 : 4,
                  ),
                ],
              ),
              child: Icon(
                _isConversationalMode && (_isListening || _isSpeaking)
                    ? Icons
                          .stop // Show stop icon in conversational mode
                    : _isListening
                    ? Icons
                          .mic // Show active mic when listening
                    : Icons.mic_none, // Show inactive mic when ready
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
