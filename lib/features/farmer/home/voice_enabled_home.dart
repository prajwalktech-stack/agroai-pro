/// Voice-Enabled Home Screen with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This screen uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Wraps home dashboard with intelligent voice assistant.
/// Supports: English (en), Hindi (hi), Kannada (kn), Telugu (te), Tamil (ta)
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../chatbot/services/voice_service.dart';
import '../chatbot/services/agricultural_qa_service.dart';
import '../chatbot/services/voice_assistant_manager.dart';
import '../chatbot/services/dynamic_data_service.dart';
import '../chatbot/services/ai_response_parser.dart';
import 'widgets/compact_voice_assistant_card.dart';
import '../../../app/local_store.dart';
import '../../../services/google_tts_service.dart';
import '../../../services/google_cloud_tts_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:developer' as developer;
import 'package:google_generative_ai/google_generative_ai.dart';
import '/services/translation/translation_mixin.dart';
import '/services/translation/unified_translation_service.dart';
import '/services/config.dart';

/// Voice-Enabled Home Wrapper with Wake Word Detection
/// Wraps the home dashboard with intelligent voice assistant functionality
class VoiceEnabledHome extends StatefulWidget {
  final Widget child;

  const VoiceEnabledHome({super.key, required this.child});

  @override
  State<VoiceEnabledHome> createState() => _VoiceEnabledHomeState();
}

class _VoiceEnabledHomeState extends State<VoiceEnabledHome>
    with TranslationMixin {
  late VoiceService _voiceService;
  late AgriculturalQAService _qaService;
  late VoiceAssistantManager _assistantManager;
  final GoogleCloudTTSService _cloudTtsService = GoogleCloudTTSService();
  final GoogleTTSService _deviceTtsService = GoogleTTSService();

  // Flag to track which TTS service is available
  bool _useCloudTts = false;
  bool _isInitialized = false;
  bool _showOverlay = false;
  bool _isListeningForWakeWord = false;
  bool _wakeWordDetected = false;
  bool _isSpeaking = false;
  bool _isConversationalMode = false; // NEW: Track conversational mode

  // Conversation history for compact card
  final List<Map<String, dynamic>> _conversationHistory = [];

  // User personalization
  User? _currentUser;
  String _userName = 'Farmer';

  // Gemini AI for enhanced responses
  GenerativeModel? _geminiModel;

  // User language preference
  String _userLanguage = 'en';
  String _userLanguageName = 'English';

  @override
  void initState() {
    super.initState();

    _preloadVoiceEnabledHomeTranslations();
    _initializeServices();
    _loadUserData();
  }

  /// Preload voice enabled home translations using three-tier translation system
  /// Uses UnifiedTranslationService: Google → Azure → Fallback
  /// Supports: English, Hindi, Kannada, Telugu, Tamil
  Future<void> _preloadVoiceEnabledHomeTranslations() async {
    // Also load user language preference
    try {
      final prefs = await SharedPreferences.getInstance();
      _userLanguage = prefs.getString('selected_language') ?? 'en';
      final languageNames = {
        'en': 'English',
        'hi': 'Hindi',
        'kn': 'Kannada',
        'te': 'Telugu',
        'ta': 'Tamil',
      };
      _userLanguageName = languageNames[_userLanguage] ?? 'English';
    } catch (e) {
      _userLanguage = 'en';
      _userLanguageName = 'English';
    }

    try {
      final phrases = [
        // Error messages
        'Voice assistant initialization failed. Please check microphone permissions.',
        'Voice assistant initialization failed',
        'Please check microphone permissions',
        'Microphone permission denied',
        'Unable to access microphone',
        'Permission required',
        'Grant microphone access',

        // Conversation status messages
        'Voice conversation ended. Tap mic to start new conversation.',
        'Voice conversation stopped.',
        'Voice conversation ended',
        'Conversation stopped',
        'Tap mic to start',
        'Start new conversation',
        'Tap to continue',

        // Wake word detection
        'Wake word detected',
        'Listening for wake word',
        'Say "Hey AgroAI"',
        'Voice activated',
        'Wake word active',

        // User greeting
        'Hello',
        'Hi',
        'Good morning',
        'Good afternoon',
        'Good evening',
        'How can I help you?',
        'How can I help you today?',
        'What do you need?',
        'Ready to help',

        // Voice states
        'Listening',
        'Processing',
        'Speaking',
        'Ready',
        'Waiting',
        'Active',
        'Inactive',

        // Conversational mode
        'Conversational mode',
        'Conversational mode active',
        'Auto-listening enabled',
        'Voice mode active',
        'Continuous mode',
        'Auto-restart enabled',

        // Actions
        'Stop conversation',
        'Start conversation',
        'Continue',
        'Pause',
        'Resume',
        'End',
        'Close',
        'Cancel',
        'Retry',

        // TTS initialization
        'Premium Cloud TTS initialized',
        'Device TTS initialized',
        'Text-to-speech ready',
        'Voice synthesis active',

        // Real-time data fetching
        'Fetching weather data',
        'Getting market prices',
        'Finding nearby stores',
        'Searching products',
        'Loading information',
        'Retrieving data',

        // Query types
        'Weather query detected',
        'Product query detected',
        'Location query detected',
        'Price query detected',
        'General query',

        // Response types
        'Here\'s what I found',
        'Based on your question',
        'Let me help you',
        'Here\'s my answer',
        'I can assist with that',

        // Error handling
        'Sorry',
        'I encountered an error',
        'Please try again',
        'Something went wrong',
        'Error occurred',
        'Try again later',

        // Conversation ending
        'Thank you',
        'Goodbye',
        'Bye',
        'Take care',
        'Happy farming',
        'Good luck',
        'See you',
        'Anytime',
        'You\'re welcome',

        // Farming topics
        'Crop advice',
        'Weather update',
        'Market price',
        'Product information',
        'Store location',
        'Farming tip',
        'Expert advice',

        // Voice feedback
        'Understood',
        'Got it',
        'Okay',
        'Yes',
        'No',
        'Maybe',
        'Sure',

        // Initialization states
        'Initializing voice services',
        'Voice services ready',
        'Services initialized',
        'Ready to assist',
        'System ready',

        // Microphone states
        'Microphone active',
        'Microphone inactive',
        'Tap to speak',
        'Hold to record',
        'Release to send',
        'Microphone ready',

        // Notification messages
        'Voice mode activated',
        'Voice mode deactivated',
        'Listening started',
        'Listening stopped',
        'Processing complete',
        'Speech complete',
      ];

      await UnifiedTranslationService().initialize();
      await UnifiedTranslationService().translateBatch(phrases);

      developer.log(
        '✅ VOICE_ENABLED_HOME: Preloaded \${phrases.length} phrases via three-tier translation',
      );
    } catch (e) {
      developer.log('❌ VOICE_ENABLED_HOME: Translation preload error: \$e');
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

  Future<void> _initializeServices() async {
    // LAZY INITIALIZATION: Don't create VoiceService until needed
    // This prevents microphone permission prompt on app startup
    _voiceService = VoiceService();

    // Set user's language in voice service for proper STT locale
    _voiceService.setUserLanguage(_userLanguage);
    developer.log(
      '🌐 VoiceService language set to: $_userLanguage ($_userLanguageName)',
    );

    // Get API key from centralized config (same as rest of app)
    const apiKey = AppConfig.genAiApiKey;

    _qaService = AgriculturalQAService(apiKey: apiKey);

    // Initialize Gemini model for enhanced responses
    try {
      _geminiModel = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: apiKey,
        generationConfig: GenerationConfig(
          temperature: 0.7,
          topK: 40,
          topP: 0.95,
          maxOutputTokens: 1024,
        ),
      );
      developer.log('✅ Gemini AI initialized');
    } catch (e) {
      developer.log('❌ Gemini initialization failed: $e');
    }

    _assistantManager = VoiceAssistantManager(
      voiceService: _voiceService,
      qaService: _qaService,
      context: context,
    );

    // Set external handler mode - voice_enabled_home handles responses directly
    _assistantManager.externalHandlerMode = true;

    // Listen for state changes to handle voice input completion
    _assistantManager.addListener(_onAssistantStateChanged);

    // Initialize TTS (Cloud TTS first, fallback to device TTS)
    await _initializeTts();

    // DON'T initialize voice services on startup to avoid permission prompt
    // Voice services will be initialized when user taps the voice button
    if (mounted) {
      setState(() {
        _isInitialized =
            false; // Will be set to true after first voice button tap
      });

      developer.log('✅ Services ready (voice will initialize on first use)');
      developer.log('   Language: $_userLanguage ($_userLanguageName)');
      developer.log(
        '   STT Locale: ${VoiceService.getSttLocale(_userLanguage)}',
      );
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
        developer.log('✓ Compact Card: Premium Cloud TTS initialized');
        return;
      }
    } catch (e) {
      developer.log('⚠️ Compact Card: Cloud TTS not available: $e');
    }

    // Fallback to device TTS
    try {
      await _deviceTtsService.initialize();
      developer.log('✓ Compact Card: Device TTS initialized (fallback)');
    } catch (e) {
      developer.log('❌ Compact Card: Error initializing device TTS: $e');
    }
  }

  /// Start continuous wake word detection in background
  Future<void> _startWakeWordDetection() async {
    if (_isListeningForWakeWord || !_isInitialized) return;

    setState(() => _isListeningForWakeWord = true);
    developer.log('👂 Wake word detection started in $_userLanguageName');

    try {
      // Use user's language for wake word detection
      await _voiceService.startListening(
        onResult: (text) {
          _handleWakeWordDetection(text);
        },
        useUserLanguage: true, // Use user's preferred language
      );
    } catch (e) {
      developer.log('❌ Wake word detection error: $e');
      setState(() => _isListeningForWakeWord = false);
    }
  }

  /// Track if we're currently processing a voice command
  bool _isProcessingVoiceCommand = false;

  /// Track the last processed text to avoid duplicate processing
  String? _lastProcessedText;

  /// Listener callback for voice assistant state changes
  void _onAssistantStateChanged() {
    // Check if listening just stopped and we have transcribed text
    if (!_assistantManager.isListening &&
        _assistantManager.transcribedText != null &&
        _assistantManager.transcribedText!.isNotEmpty &&
        !_isProcessingVoiceCommand &&
        _showOverlay) {
      final text = _assistantManager.transcribedText!;

      // Avoid processing the same text twice
      if (_lastProcessedText == text) {
        developer.log('⚠️ Skipping duplicate text: "$text"');
        return;
      }

      developer.log('🎯 Voice input detected via listener: "$text"');

      // Mark as processing to prevent duplicate handling
      _isProcessingVoiceCommand = true;
      _lastProcessedText = text;

      // Process the voice command
      _handleUserQuestion(text)
          .then((_) {
            _isProcessingVoiceCommand = false;
          })
          .catchError((e) {
            developer.log('❌ Error processing voice command: $e');
            _isProcessingVoiceCommand = false;
          });
    }
  }

  /// Check if wake word was spoken
  void _handleWakeWordDetection(String spokenText) {
    final lowerText = spokenText.toLowerCase().trim();

    // Wake words in multiple languages
    // English wake words
    final englishWakeWords = [
      'hey agroai',
      'hey agro ai',
      'hello agroai',
      'hello agro ai',
      'hi agroai',
      'hi agro ai',
      'ok agroai',
      'ok agro ai',
      'hey agro',
      'hello agro',
    ];

    // Hindi wake words (हिंदी)
    final hindiWakeWords = [
      'हेलो एग्रो',
      'हाय एग्रो',
      'हे एग्रो',
      'ओके एग्रो',
      'अरे एग्रो',
    ];

    // Kannada wake words (ಕನ್ನಡ)
    final kannadaWakeWords = ['ಹೆಲೋ ಆಗ್ರೋ', 'ಹಾಯ್ ಆಗ್ರೋ', 'ಹೇ ಆಗ್ರೋ'];

    // Telugu wake words (తెలుగు)
    final teluguWakeWords = ['హలో ఆగ్రో', 'హాయ్ ఆగ్రో', 'హే ఆగ్రో'];

    // Tamil wake words (தமிழ்)
    final tamilWakeWords = ['ஹலோ ஆக்ரோ', 'ஹாய் ஆக்ரோ', 'ஹே ஆக்ரோ'];

    // Combine all wake words
    final allWakeWords = [
      ...englishWakeWords,
      ...hindiWakeWords,
      ...kannadaWakeWords,
      ...teluguWakeWords,
      ...tamilWakeWords,
    ];

    bool wakeWordFound = false;
    for (final wakeWord in allWakeWords) {
      if (lowerText.contains(wakeWord.toLowerCase())) {
        wakeWordFound = true;
        developer.log(
          '🎯 Wake word detected: "$wakeWord" (spoken: "$spokenText")',
        );
        break;
      }
    }

    if (wakeWordFound && !_wakeWordDetected && !_showOverlay) {
      setState(() => _wakeWordDetected = true);
      _activateVoiceAssistantWithGreeting();
    }
  }

  /// Activate voice assistant and greet user
  Future<void> _activateVoiceAssistantWithGreeting() async {
    developer.log('🎤 Activating voice assistant with greeting');

    // Stop wake word detection
    await _voiceService.stopListening();
    setState(() => _isListeningForWakeWord = false);

    // Show overlay
    setState(() => _showOverlay = true);

    // Activate assistant
    await _assistantManager.activate();

    // Generate personalized greeting
    await _greetUser();

    // Start listening for user's question
    await Future.delayed(const Duration(seconds: 2));
    if (mounted && _showOverlay) {
      await _assistantManager.toggleListening();
    }
  }

  /// Greet user with personalized message
  Future<void> _greetUser() async {
    String greeting;

    if (_geminiModel == null) {
      // Fallback greeting
      greeting = 'Hello $_userName! How can I help you today?';
    } else {
      try {
        final languageInstruction = _userLanguage != 'en'
            ? '\nIMPORTANT: RESPOND ONLY IN $_userLanguageName LANGUAGE. Use $_userLanguageName script and words.\n'
            : '';
        final prompt =
            '''Generate a very brief, warm greeting for $_userName, a farmer who just said "Hey AgroAI".$languageInstruction

Rules:
1. Keep it under 15 words
2. Sound natural and friendly
3. Ask what they need help with
4. Use their name "$_userName"
5. Add one relevant farming emoji
${_userLanguage == 'en' ? '6. RESPOND ONLY IN ENGLISH' : '6. RESPOND ONLY IN $_userLanguageName - Never use English'}"

Examples:
- "Hello $_userName! 👋 How can I help your farm today?"
- "Hi $_userName! 🌾 What do you need to know?"
- "Hey $_userName! 🚜 Ready to help - what's your question?"

Generate ONE greeting:''';

        final response = await _geminiModel!.generateContent([
          Content.text(prompt),
        ]);

        greeting =
            response.text?.trim() ??
            'Hello $_userName! How can I help you today?';
      } catch (e) {
        developer.log('❌ Greeting generation error: $e');
        greeting = 'Hello $_userName! How can I help you today?';
      }
    }

    // Manually trigger response display (workaround since setAiResponse doesn't exist)
    if (mounted) {
      setState(() {
        // The overlay will show the transcribed wake word and we speak the greeting
      });
      await _speakText(
        greeting,
        autoRestartListening: false,
      ); // Don't auto-restart after greeting
    }
  }

  /// Speak text using TTS service with completion callback
  Future<void> _speakText(
    String text, {
    bool autoRestartListening = false,
  }) async {
    if (text.isEmpty) return;

    setState(() => _isSpeaking = true);

    // Remove emojis for better speech
    final speechText = text
        .replaceAll(
          RegExp(
            r'[\u{1F300}-\u{1F9FF}]|[\u{2600}-\u{26FF}]|[\u{2700}-\u{27BF}]',
            unicode: true,
          ),
          '',
        )
        .trim();

    developer.log(
      '🔊 Speaking: ${speechText.substring(0, speechText.length > 50 ? 50 : speechText.length)}...',
    );

    try {
      // Use Cloud TTS if available, otherwise device TTS
      if (_useCloudTts) {
        await _cloudTtsService.speak(
          speechText,
          onComplete: () async {
            developer.log('✅ Cloud TTS completed in voice_enabled_home');

            if (mounted) {
              setState(() => _isSpeaking = false);
            }

            // Auto-restart listening after AI speaks (conversational mode)
            if (autoRestartListening &&
                _isConversationalMode &&
                mounted &&
                _showOverlay) {
              await Future.delayed(const Duration(milliseconds: 800));
              if (mounted && !_isSpeaking && !_assistantManager.isListening) {
                developer.log('🎤 Auto-restarting listening...');
                _lastProcessedText = null; // Reset for new listening session
                await _assistantManager.toggleListening();
              }
            }
          },
        );
      } else {
        await _deviceTtsService.speak(
          speechText,
          onComplete: () async {
            developer.log('✅ Device TTS completed in voice_enabled_home');

            if (mounted) {
              setState(() => _isSpeaking = false);
            }

            // Auto-restart listening after AI speaks (conversational mode)
            if (autoRestartListening &&
                _isConversationalMode &&
                mounted &&
                _showOverlay) {
              await Future.delayed(const Duration(milliseconds: 800));
              if (mounted && !_isSpeaking && !_assistantManager.isListening) {
                developer.log('🎤 Auto-restarting listening...');
                _lastProcessedText = null; // Reset for new listening session
                await _assistantManager.toggleListening();
              }
            }
          },
        );
      }
    } catch (e) {
      developer.log('❌ TTS error: $e');
      if (mounted) {
        setState(() => _isSpeaking = false);
      }
    }
  }

  /// Enhanced question handling with real-time data
  Future<void> _handleUserQuestion(String question) async {
    if (_geminiModel == null) return;

    developer.log('❓ User question: $question');

    try {
      // Detect query type and fetch real-time data
      String contextData = '';
      final messageLower = question.toLowerCase();

      // 1. Weather Data
      if (messageLower.contains('weather') ||
          messageLower.contains('temperature') ||
          messageLower.contains('rain') ||
          messageLower.contains('climate')) {
        developer.log('🌤️ Fetching weather data');
        try {
          final weatherData = await DynamicDataService.fetchWeatherData();
          if (weatherData != null) {
            contextData += '\n\n[REAL-TIME WEATHER]';
            contextData += '\nLocation: ${weatherData['location']}';
            contextData += '\nTemp: ${weatherData['temperature']}°C';
            contextData += '\nHumidity: ${weatherData['humidity']}%';
            contextData += '\nCondition: ${weatherData['condition']}';
            contextData += '\nAdvice: ${weatherData['advice']}';
          }
        } catch (e) {
          developer.log('❌ Weather fetch error: $e');
        }
      }

      // 2. Product/Equipment Data
      if (messageLower.contains('tractor') ||
          messageLower.contains('seed') ||
          messageLower.contains('fertilizer') ||
          messageLower.contains('pesticide')) {
        developer.log('🚜 Fetching product data');
        try {
          String category = 'equipment';
          if (messageLower.contains('tractor')) category = 'tractor';
          if (messageLower.contains('seed')) category = 'seed';
          if (messageLower.contains('fertilizer')) category = 'fertilizer';
          if (messageLower.contains('pesticide')) category = 'pesticide';

          final productData = await DynamicDataService.fetchEquipmentData(
            category,
            question,
          );
          if (productData != null) {
            contextData += '\n\n[PRODUCTS AVAILABLE]';
            contextData += '\nCategory: ${productData['category']}';
            contextData += '\nResults: ${productData['totalResults']}';
          }
        } catch (e) {
          developer.log('❌ Product fetch error: $e');
        }
      }

      // 3. Nearby Locations
      if (messageLower.contains('near') ||
          messageLower.contains('nearby') ||
          messageLower.contains('store')) {
        developer.log('📍 Fetching nearby locations');
        try {
          final locationData = await DynamicDataService.fetchNearbyLocations(
            'store',
          );
          if (locationData != null) {
            contextData += '\n\n[NEARBY STORES]';
            contextData +=
                '\nFound: ${locationData['locations'].length} places';
          }
        } catch (e) {
          developer.log('❌ Location fetch error: $e');
        }
      }

      // 4. Crop Prices
      if (messageLower.contains('price') &&
          (messageLower.contains('rice') ||
              messageLower.contains('wheat') ||
              messageLower.contains('cotton'))) {
        developer.log('💰 Fetching crop prices');
        try {
          String crop = 'rice';
          if (messageLower.contains('wheat')) crop = 'wheat';
          if (messageLower.contains('cotton')) crop = 'cotton';

          final priceData = await DynamicDataService.fetchCropPrices(crop);
          if (priceData != null) {
            contextData += '\n\n[MARKET PRICE]';
            contextData += '\nCrop: ${priceData['cropName']}';
            contextData +=
                '\nPrice: ₹${priceData['currentPrice']}/${priceData['unit']}';
            contextData += '\nTrend: ${priceData['trend']}';
          }
        } catch (e) {
          developer.log('❌ Price fetch error: $e');
        }
      }

      // Generate enhanced response
      final languageInstruction = _userLanguage != 'en'
          ? '\nIMPORTANT: RESPOND ONLY IN $_userLanguageName LANGUAGE. Use $_userLanguageName script and words.\n'
          : '';
      final prompt = AIResponseParser.enhancePromptForStructuredData(
        '''You are AgroAI, a friendly farming expert talking to $_userName.$languageInstruction

$_userName asked: "$question"
$contextData

CONVERSATION ENDING DETECTION:
If your response is a farewell, goodbye, or indicates conversation end:
- START your response with the exact marker: [CONVERSATION_END]

Examples of conversation-ending responses:
- "[CONVERSATION_END] Goodbye $_userName! Happy farming! 🌾"
- "[CONVERSATION_END] Take care $_userName! Good luck with your crops! 🌱"
- "[CONVERSATION_END] You're welcome! Feel free to ask anytime. Bye! 👋"

IMPORTANT:
1. Address $_userName by name in your response
2. Keep response under 80 words (voice-friendly)
3. Be conversational and warm
4. Use the real-time data provided
5. Give practical advice
6. Add 1-2 relevant emojis
7. Sound like a helpful friend, not a textbook
${_userLanguage == 'en' ? '8. RESPOND ONLY IN ENGLISH - Never use Hindi, Telugu, Tamil, or any other language' : '8. RESPOND ONLY IN $_userLanguageName - Use $_userLanguageName script and words'}

Respond to $_userName:''',
      );

      // ignore: avoid_print
      print('🤖 Gemini API: Sending request...');
      final response = await _geminiModel!.generateContent([
        Content.text(prompt),
      ]);
      // ignore: avoid_print
      print('✅ Gemini API: Response received');

      final answer =
          response.text?.trim() ??
          'Sorry $_userName, I couldn\'t process that. Please try again.';

      // Check if AI detected conversation end
      bool isConversationEnd = answer.contains('[CONVERSATION_END]');
      final cleanAnswer = answer.replaceAll('[CONVERSATION_END]', '').trim();

      if (mounted) {
        // Add user question to conversation history
        setState(() {
          _conversationHistory.add({
            'text': question,
            'isUser': true,
            'timestamp': DateTime.now(),
          });
          // Add AI response to conversation history
          _conversationHistory.add({
            'text': cleanAnswer,
            'isUser': false,
            'timestamp': DateTime.now(),
          });
        });

        // Speak the answer
        await _speakText(
          cleanAnswer,
          autoRestartListening:
              !isConversationEnd, // Don't restart if conversation ended
        );

        // If conversation ended, exit conversational mode
        if (isConversationEnd) {
          developer.log('🏁 Conversation end detected - stopping voice mode');
          setState(() {
            _isConversationalMode = false;
          });

          // Notify user
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Colors.white,
                      size: 20,
                    ),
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
      }
    } catch (e) {
      developer.log('❌ Question handling error: $e');
      // ignore: avoid_print
      print('❌ VOICE ASSISTANT ERROR DETAILS:');
      // ignore: avoid_print
      print('   Error: $e');
      // ignore: avoid_print
      print('   API Key configured: ${AppConfig.genAiApiKey.isNotEmpty}');
      // ignore: avoid_print
      print(
        '   API Key (first 10 chars): ${AppConfig.genAiApiKey.substring(0, 10)}...',
      );

      // Speak error and restart
      if (mounted) {
        await _speakText(
          'Sorry $_userName, I encountered an error. Please try again.',
          autoRestartListening: true,
        );
      }
    }
  }

  void _toggleVoiceAssistant() async {
    // Initialize voice services on first use (lazy initialization)
    if (!_isInitialized) {
      setState(() => _isInitialized = true); // Mark as initializing

      developer.log('🎤 Initializing voice services (first use)...');
      final initialized = await _assistantManager.initialize();

      if (!initialized) {
        setState(() => _isInitialized = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                tr(
                  'Voice assistant initialization failed. Please check microphone permissions.',
                ),
              ),
            ),
          );
        }
        return;
      }

      developer.log('✅ Voice services initialized successfully');
    }

    setState(() {
      _showOverlay = !_showOverlay;
      _wakeWordDetected = false;
      if (_showOverlay) {
        _isConversationalMode = true; // Enable conversational mode when opening
      } else {
        _isConversationalMode = false; // Disable when closing
      }
    });

    if (_showOverlay) {
      // Stop wake word detection if active
      if (_isListeningForWakeWord) {
        await _voiceService.stopListening();
        setState(() => _isListeningForWakeWord = false);
      }

      await _assistantManager.activate();
      await _assistantManager.toggleListening();
    } else {
      await _assistantManager.deactivate();

      // Clear conversation history when closing
      setState(() => _conversationHistory.clear());

      // Restart wake word detection after closing
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted && !_isListeningForWakeWord) {
        developer.log('🎤 Restarting wake word detection for voice commands');
        _startWakeWordDetection();
      }
    }
  }

  /// Stop conversational mode manually
  void _stopConversation() {
    developer.log('🛑 User stopped conversational mode');
    setState(() {
      _isConversationalMode = false;
    });

    // Stop any ongoing speech
    if (_useCloudTts) {
      _cloudTtsService.stop();
    } else {
      _deviceTtsService.stop();
    }
    setState(() => _isSpeaking = false);

    // Stop listening
    if (_assistantManager.isListening) {
      _assistantManager.toggleListening();
    }

    // Show notification
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                tr('Voice conversation stopped.'),
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.orange.shade700,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _voiceService.stopListening();
    _assistantManager.removeListener(_onAssistantStateChanged);
    _assistantManager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Main content (HomeDashboard)
        widget.child,

        // Voice assistant compact card (when active)
        if (_showOverlay)
          AnimatedBuilder(
            animation: _assistantManager,
            builder: (context, child) {
              return CompactVoiceAssistantCard(
                isListening: _assistantManager.isListening,
                isProcessing: _assistantManager.isProcessing,
                isSpeaking: _isSpeaking,
                isConversationalMode: _isConversationalMode,
                transcribedText: _assistantManager.transcribedText,
                aiResponse: _assistantManager.aiResponse,
                conversationHistory: _conversationHistory,
                languageCode: _userLanguage,
                languageName: _userLanguageName,
                onMicrophoneTap: () async {
                  // Reset last processed text when starting new listening
                  if (!_assistantManager.isListening) {
                    _lastProcessedText = null;
                  }
                  // Just toggle listening - the listener callback handles processing
                  await _assistantManager.toggleListening();
                  // Note: _onAssistantStateChanged listener handles processing after speech completes
                },
                onClose: _toggleVoiceAssistant,
                onStopConversation: _stopConversation,
              );
            },
          ),

        // Floating voice button (when not active) - Gemini style gradient
        if (!_showOverlay)
          Positioned(
            right: 16,
            bottom: 16,
            child: GestureDetector(
              onTap: _toggleVoiceAssistant,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF4285F4), // Google Blue
                      Color(0xFF34A853), // Google Green
                      Color(0xFFFBBC04), // Google Yellow
                      Color(0xFFEA4335), // Google Red
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF4285F4).withValues(alpha: 0.4),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                    BoxShadow(
                      color: const Color(0xFFEA4335).withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _toggleVoiceAssistant,
                    customBorder: const CircleBorder(),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Icon(Icons.mic, color: Colors.white, size: 28),
                        // Language indicator badge (for non-English)
                        if (_userLanguage != 'en')
                          Positioned(
                            bottom: 2,
                            right: 2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.2),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Text(
                                _userLanguage.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF4285F4),
                                ),
                              ),
                            ),
                          ),
                        // Listening indicator
                        if (_isListeningForWakeWord)
                          Positioned(
                            top: 4,
                            right: 4,
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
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
      ],
    );
  }
}
