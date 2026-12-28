import 'package:flutter/material.dart';
import 'dart:developer' as developer;
import 'package:permission_handler/permission_handler.dart';
import '../services/voice_service.dart';
import '../services/agricultural_qa_service.dart';

/// Voice Assistant Manager
/// Manages voice assistant state and coordinates all voice services
class VoiceAssistantManager extends ChangeNotifier {
  final VoiceService _voiceService;
  final AgriculturalQAService _qaService;
  final BuildContext _context;

  // State
  bool _isActive = false;
  bool _isListening = false;
  bool _isProcessing = false;
  bool _isSpeaking = false;
  String? _transcribedText;
  String? _aiResponse;
  String? _errorMessage;
  final List<String> _conversationHistory = [];

  // External handler mode - when true, don't auto-process commands
  // This is used when voice_enabled_home handles responses directly
  bool _externalHandlerMode = false;

  // Getters
  bool get isActive => _isActive;
  bool get isListening => _isListening;
  bool get isProcessing => _isProcessing;
  bool get isSpeaking => _isSpeaking;
  String? get transcribedText => _transcribedText;
  String? get aiResponse => _aiResponse;
  String? get errorMessage => _errorMessage;
  List<String> get conversationHistory => _conversationHistory;
  bool get externalHandlerMode => _externalHandlerMode;

  /// Set external handler mode - when true, voice input is captured but not auto-processed
  /// The external caller (like voice_enabled_home) will handle processing
  set externalHandlerMode(bool value) {
    _externalHandlerMode = value;
    developer.log(
      '📌 VoiceAssistantManager: externalHandlerMode set to $value',
    );
  }

  VoiceAssistantManager({
    required VoiceService voiceService,
    required AgriculturalQAService qaService,
    required BuildContext context,
  }) : _voiceService = voiceService,
       _qaService = qaService,
       _context = context;

  /// Get user's selected language name
  String _getUserLanguageName() {
    final locale = Localizations.localeOf(_context);
    switch (locale.languageCode) {
      case 'hi':
        return 'Hindi (हिंदी)';
      case 'kn':
        return 'Kannada (ಕನ್ನಡ)';
      case 'te':
        return 'Telugu (తెలుగు)';
      case 'ta':
        return 'Tamil (தமிழ்)';
      default:
        return 'English';
    }
  }

  /// Initialize voice assistant
  Future<bool> initialize() async {
    try {
      final initialized = await _voiceService.initialize();
      if (!initialized) {
        _errorMessage = 'Failed to initialize voice services';
        notifyListeners();
        return false;
      }
      return true;
    } catch (e) {
      developer.log('Error initializing voice assistant: $e');
      _errorMessage = 'Error: $e';
      notifyListeners();
      return false;
    }
  }

  /// Activate voice assistant
  Future<void> activate() async {
    if (_isActive) return;

    _isActive = true;
    _errorMessage = null;
    notifyListeners();

    // Greet user naturally
    final userLanguage = _getUserLanguageName();
    String greeting;

    switch (userLanguage) {
      case 'Hindi (हिंदी)':
        greeting = 'नमस्ते! मैं Agro AI हूँ। आज मैं आपकी कैसे मदद कर सकता हूँ?';
        break;
      case 'Kannada (ಕನ್ನಡ)':
        greeting = 'ನಮಸ್ಕಾರ! ನಾನು Agro AI. ಇಂದು ನಾನು ನಿಮಗೆ ಹೇಗೆ ಸಹಾಯ ಮಾಡಬಹುದು?';
        break;
      case 'Telugu (తెలుగు)':
        greeting = 'నమస్కారం! నేను Agro AI. ఈరోజు నేను మీకు ఎలా సహాయం చేయగలను?';
        break;
      case 'Tamil (தமிழ்)':
        greeting =
            'வணக்கம்! நான் Agro AI. இன்று நான் உங்களுக்கு எப்படி உதவ முடியும்?';
        break;
      default:
        greeting = 'Hello! I\'m Agro AI. How can I help you today?';
    }

    await speak(greeting);
  }

  /// Deactivate voice assistant
  Future<void> deactivate() async {
    if (!_isActive) return;

    await stopListening();
    await stopSpeaking();

    _isActive = false;
    _transcribedText = null;
    _aiResponse = null;
    _errorMessage = null;
    notifyListeners();
  }

  /// Toggle listening
  Future<void> toggleListening() async {
    if (_isListening) {
      await stopListening();
    } else {
      await startListening();
    }
  }

  /// Start listening using user's preferred language
  Future<void> startListening() async {
    if (_isListening) return;

    try {
      // Check and request microphone permission first
      final micPermission = await Permission.microphone.status;
      if (!micPermission.isGranted) {
        final result = await Permission.microphone.request();
        if (!result.isGranted) {
          _errorMessage =
              'Microphone permission is required to use voice assistant. Please enable it in settings.';
          notifyListeners();

          // Show user-friendly dialog
          if (_context.mounted) {
            showDialog(
              context: _context,
              builder: (context) => AlertDialog(
                title: const Text('Microphone Permission Required'),
                content: const Text(
                  'Voice Assistant needs microphone access to hear your questions. Please grant permission in the next dialog or go to app settings.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () async {
                      Navigator.pop(context);
                      await openAppSettings();
                    },
                    child: const Text('Open Settings'),
                  ),
                ],
              ),
            );
          }
          return;
        }
      }

      _isListening = true;
      _transcribedText = null;
      _aiResponse = null;
      _errorMessage = null;
      notifyListeners();

      developer.log(
        '🎤 VoiceAssistantManager: Starting to listen... (externalHandlerMode: $_externalHandlerMode)',
      );

      // Use user's preferred language for speech recognition
      await _voiceService.startListening(
        useUserLanguage: true, // Use user's preferred language
        onResult: (text) async {
          developer.log(
            '✅ VoiceAssistantManager: Voice input received: "$text"',
          );

          if (text.trim().isEmpty) {
            developer.log('⚠️ Empty text received, ignoring');
            return;
          }

          _transcribedText = text;
          _isListening = false;
          notifyListeners();

          // Only auto-process if NOT in external handler mode
          // In external handler mode, the caller (voice_enabled_home) handles processing
          if (!_externalHandlerMode) {
            developer.log(
              '🔄 VoiceAssistantManager: Processing command internally...',
            );
            await processCommand(text);
          } else {
            developer.log(
              '📤 VoiceAssistantManager: External handler mode - skipping auto-process, text ready for external handler',
            );
          }
        },
        onPartialResult: (partialText) {
          // Update UI with partial results for better UX
          if (partialText.isNotEmpty) {
            _transcribedText = partialText;
            notifyListeners();
            developer.log(
              '📝 VoiceAssistantManager: Partial text: "$partialText"',
            );
          }
        },
      );

      developer.log('✅ VoiceAssistantManager: Listening started');
    } catch (e) {
      developer.log('❌ VoiceAssistantManager: Error starting to listen: $e');
      _isListening = false;
      _errorMessage = 'Failed to start listening: $e';
      notifyListeners();

      // Show user-friendly error
      if (_context.mounted) {
        ScaffoldMessenger.of(_context).showSnackBar(
          SnackBar(
            content: Text('Could not start listening: ${e.toString()}'),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => startListening(),
            ),
          ),
        );
      }
    }
  }

  /// Stop listening
  Future<void> stopListening() async {
    if (!_isListening) return;

    try {
      await _voiceService.stopListening();
      _isListening = false;
      notifyListeners();
    } catch (e) {
      developer.log('Error stopping listening: $e');
    }
  }

  /// Process voice command
  Future<void> processCommand(String command) async {
    developer.log('🔄 processCommand called with: "$command"');

    if (command.trim().isEmpty) {
      developer.log('⚠️ Empty command, prompting user');
      await speak('Sorry, I didn\'t catch that. Please try again.');
      return;
    }

    try {
      _isProcessing = true;
      _aiResponse = null;
      notifyListeners();

      developer.log('🤖 Processing voice command: "$command"');

      // Add to history
      _conversationHistory.add('User: $command');

      // Get user's language for response
      final userLanguage = _getUserLanguageName();
      developer.log('   Language: $userLanguage');

      // Build conversation context from history
      final conversationContext = _buildConversationContext();

      // Create a natural conversational prompt
      final conversationalPrompt = _buildConversationalPrompt(
        command,
        userLanguage,
        conversationContext,
      );

      developer.log('📤 Sending to Gemini AI...');

      // Get AI response from Gemini with conversation context
      final aiAnswer = await _qaService.getAnswer(
        conversationalPrompt,
        userLanguage: userLanguage,
      );

      developer.log(
        '📥 Received AI response: "${aiAnswer.length > 100 ? '${aiAnswer.substring(0, 100)}...' : aiAnswer}"',
      );

      _aiResponse = aiAnswer;
      _conversationHistory.add('AI: $aiAnswer');
      _isProcessing = false;
      notifyListeners();

      // Speak the response (remove emojis for better TTS)
      final cleanText = _removeEmojisForSpeech(aiAnswer);
      developer.log('🔊 Speaking response...');
      await speak(cleanText);
      developer.log('✅ Response spoken successfully');
    } catch (e) {
      developer.log('❌ Error processing command: $e');
      _errorMessage = 'Failed to process command: $e';
      _isProcessing = false;
      notifyListeners();
      await speak('Sorry, I encountered an error. Please try again.');
    }
  }

  /// Build conversation context from history (last 3 exchanges)
  String _buildConversationContext() {
    if (_conversationHistory.isEmpty) {
      return '';
    }

    // Get last 6 messages (3 exchanges: user + AI responses)
    final recentHistory = _conversationHistory.length > 6
        ? _conversationHistory.sublist(_conversationHistory.length - 6)
        : _conversationHistory;

    if (recentHistory.isEmpty) {
      return '';
    }

    return '\n\nRecent conversation:\n${recentHistory.join('\n')}';
  }

  /// Build conversational prompt for Gemini
  String _buildConversationalPrompt(
    String userInput,
    String userLanguage,
    String conversationContext,
  ) {
    return '''You are a friendly and helpful agricultural expert assistant for Indian farmers. You are having a natural conversation with a farmer through voice chat.

IMPORTANT INSTRUCTIONS:
1. Answer the farmer's actual question directly and naturally
2. If they greet you, greet them back warmly
3. If they ask about crops, weather, pests, diseases, fertilizers, or farming - give specific, practical advice
4. If they ask about app features, guide them briefly
5. Keep responses conversational and under 80 words
6. Use simple everyday language that farmers understand
7. Be warm, friendly, and encouraging
8. Respond ONLY in $userLanguage language
9. NO generic responses like "I'm here to help" - actually answer their question!
$conversationContext

Farmer just said: "$userInput"

Now respond naturally in $userLanguage to what the farmer asked:''';
  }

  /// Remove emojis from text for better TTS
  String _removeEmojisForSpeech(String text) {
    String cleaned = text.replaceAll(
      RegExp(
        r'[\u{1F300}-\u{1F9FF}]|[\u{2600}-\u{26FF}]|[\u{2700}-\u{27BF}]|[\u{1F000}-\u{1F02F}]|[\u{1F0A0}-\u{1F0FF}]|[\u{1F100}-\u{1F64F}]|[\u{1F680}-\u{1F6FF}]|[\u{1F910}-\u{1F96B}]|[\u{1F980}-\u{1F9E0}]',
        unicode: true,
      ),
      '',
    );
    cleaned = cleaned.replaceAll(RegExp(r'\s{2,}'), ' ');
    return cleaned.trim();
  }

  /// Speak text (Text-to-Speech)
  Future<void> speak(String text, {String? language}) async {
    try {
      _isSpeaking = true;
      notifyListeners();

      await _voiceService.speak(text, language: language);

      _isSpeaking = false;
      notifyListeners();
    } catch (e) {
      developer.log('Error speaking: $e');
      _isSpeaking = false;
      notifyListeners();
    }
  }

  /// Stop speaking
  Future<void> stopSpeaking() async {
    if (!_isSpeaking) return;

    try {
      await _voiceService.stopSpeaking();
      _isSpeaking = false;
      notifyListeners();
    } catch (e) {
      developer.log('Error stopping speech: $e');
    }
  }

  /// Clear conversation history
  void clearHistory() {
    _conversationHistory.clear();
    _transcribedText = null;
    _aiResponse = null;
    _errorMessage = null;
    _qaService.resetChatSession(); // Reset Gemini chat session too
    notifyListeners();
  }

  /// Reset state
  void reset() {
    _transcribedText = null;
    _aiResponse = null;
    _errorMessage = null;
    notifyListeners();
  }

  /// Set language
  Future<void> setLanguage(String locale) async {
    // Language will be used in next listening session
    developer.log('Voice language set to: $locale');
  }

  @override
  void dispose() {
    _voiceService.stopListening();
    _voiceService.stopSpeaking();
    super.dispose();
  }
}
