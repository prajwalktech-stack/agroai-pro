import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/config/api_keys.dart';

/// Gemini AI Service for Home Gardening
/// Handles all interactions with Google Gemini API
class GardeningGeminiService {
  GenerativeModel? _model;
  ChatSession? _chatSession;
  String get _apiKey => ApiKeys.gemini;

  String _userLanguage = 'en';
  String _userLanguageName = 'English';
  bool _languageLoaded = false;

  /// Load user's selected language
  Future<void> _loadUserLanguage() async {
    if (_languageLoaded) return;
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
      _languageLoaded = true;
      debugPrint('🌐 GardeningGeminiService language: $_userLanguageName');
    } catch (e) {
      _userLanguage = 'en';
      _userLanguageName = 'English';
    }
  }

  /// Get language instruction for AI prompts
  String _getLanguageInstruction() {
    if (_userLanguage == 'en') return '';
    return '\n\nIMPORTANT: Please respond in $_userLanguageName language only. Provide the entire response including all advice, tips, and gardening content in $_userLanguageName. Keep scientific plant names in English.\n';
  }

  /// Initialize Gemini model with fallback
  GardeningGeminiService() {
    _initializeModel();
  }

  void _initializeModel() {
    final modelPriority = [
      'gemini-3-pro-preview', // NEW: Gemini 3 (Nov 18, 2025)
      'gemini-3-flash-preview', // NEW: Gemini 3 Flash
      'gemini-2.0-flash-exp',
      'gemini-2.0-flash',
      'gemini-1.5-pro-latest',
      'gemini-1.5-pro',
      'gemini-1.5-flash-latest',
      'gemini-1.5-flash',
      'gemini-pro',
    ];

    for (final modelName in modelPriority) {
      try {
        debugPrint('🤖 Attempting to use model: $modelName');
        _model = GenerativeModel(
          model: modelName,
          apiKey: _apiKey,
          generationConfig: GenerationConfig(
            temperature:
                0.9, // Higher for more creative, conversational responses
            topK: 40,
            topP: 0.95,
            maxOutputTokens: 2048,
          ),
          safetySettings: [
            SafetySetting(HarmCategory.harassment, HarmBlockThreshold.none),
            SafetySetting(HarmCategory.hateSpeech, HarmBlockThreshold.none),
            SafetySetting(
              HarmCategory.sexuallyExplicit,
              HarmBlockThreshold.none,
            ),
            SafetySetting(
              HarmCategory.dangerousContent,
              HarmBlockThreshold.none,
            ),
          ],
        );
        debugPrint('✅ Successfully initialized model: $modelName');
        return;
      } catch (e) {
        debugPrint('⚠️ Model $modelName not available: $e');
      }
    }

    // Fallback
    debugPrint('🔄 Using fallback model: gemini-pro');
    _model = GenerativeModel(
      model: 'gemini-pro',
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.9, // Higher for more creative, conversational responses
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 2048,
      ),
      safetySettings: [
        SafetySetting(HarmCategory.harassment, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.hateSpeech, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.sexuallyExplicit, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.dangerousContent, HarmBlockThreshold.none),
      ],
    );
  }

  /// Start a new chat session for context-aware conversations
  void startNewChat() {
    if (_model == null) {
      _initializeModel();
    }

    final languageInstruction = _getLanguageInstruction();

    // Create chat with system instruction for consistent behavior
    _chatSession = _model?.startChat(
      history: [
        Content.text(
          '''You are "Garden Assistant", a friendly and knowledgeable home gardening expert. 
          
IMPORTANT: Always respond in a conversational, helpful way. NEVER respond with just keywords, search terms, or dictionary definitions. 
          
Format your responses as natural conversation with complete sentences and practical advice. Be warm, encouraging, and supportive like a helpful neighbor who loves gardening.$languageInstruction''',
        ),
      ],
    );
    debugPrint('💬 New chat session started with conversational context');
  }

  /// Send message in chat session (maintains context)
  Future<String> sendChatMessage(String message) async {
    try {
      await _loadUserLanguage();
      if (_chatSession == null) {
        startNewChat();
      }

      // Add language instruction to message if not English
      final languageInstruction = _getLanguageInstruction();
      final enhancedMessage = languageInstruction.isNotEmpty
          ? '$message$languageInstruction'
          : message;

      final content = Content.text(enhancedMessage);
      final response = await _chatSession!.sendMessage(content);

      if (response.text != null && response.text!.isNotEmpty) {
        return response.text!;
      } else {
        throw Exception('Empty response from AI');
      }
    } catch (e) {
      debugPrint('❌ Error sending chat message: $e');
      rethrow;
    }
  }

  /// Analyze image with optional query
  Future<String> analyzeImageWithQuery(File imageFile, String query) async {
    try {
      if (_model == null) {
        _initializeModel();
      }

      final imageBytes = await imageFile.readAsBytes();
      final imagePart = DataPart('image/jpeg', imageBytes);

      final content = [
        Content.multi([TextPart(query), imagePart]),
      ];

      final response = await _model!.generateContent(content);

      if (response.text != null && response.text!.isNotEmpty) {
        return response.text!;
      } else {
        throw Exception('No response from image analysis');
      }
    } catch (e) {
      debugPrint('❌ Error analyzing image: $e');
      rethrow;
    }
  }

  /// Clear current chat context
  void clearChat() {
    _chatSession = null;
    debugPrint('🗑️ Chat session cleared');
  }

  /// Dispose resources
  void dispose() {
    clearChat();
    _model = null;
  }
}
