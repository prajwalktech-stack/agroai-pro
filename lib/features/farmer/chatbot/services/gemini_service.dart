import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '/config/api_keys.dart';
import '/services/ai_disease_detector.dart';
import '/services/cost/cost_controls.dart';
import '/services/cost/usage_limiter.dart';
import '/services/translation/unified_translation_service.dart';

/// Backward-compatible farmer AI service.
///
/// NOTE:
/// - Class name is kept as GeminiService to avoid touching many call sites.
/// - Implementation now uses Qwen2.5-7B-Instruct through an OpenAI-compatible
///   endpoint (`QWEN_API_BASE_URL`) to reduce operating cost.
class GeminiService {
  String _userLanguage = 'en';
  String _userLanguageName = 'English';

  final List<Map<String, String>> _chatHistory = [];
  final http.Client _client;
  final bool _ownsClient;
  final String _qwenBaseUrl;
  final String _qwenModel;
  final String _qwenApiKey;
  final bool _skipQuotaChecks;

  static const Map<String, String> _languageNames = {
    'en': 'English',
    'hi': 'Hindi (हिंदी)',
    'kn': 'Kannada (ಕನ್ನಡ)',
    'te': 'Telugu (తెలుగు)',
    'ta': 'Tamil (தமிழ்)',
  };

  GeminiService({
    http.Client? client,
    String? qwenBaseUrl,
    String? qwenModel,
    String? qwenApiKey,
    bool skipQuotaChecks = false,
  })
    : _client = client ?? http.Client(),
      _ownsClient = client == null,
      _qwenBaseUrl = qwenBaseUrl ?? ApiKeys.qwenBaseUrl,
      _qwenModel = qwenModel ?? ApiKeys.qwenModel,
      _qwenApiKey = qwenApiKey ?? ApiKeys.qwenApiKey,
      _skipQuotaChecks = skipQuotaChecks {
    _loadUserLanguage();
  }

  Future<bool> _canUseAi() async {
    if (_skipQuotaChecks) return true;
    // Reuse existing quota controls to avoid changing persistence keys.
    return UsageLimiter.canUse('gemini', CostControls.dailyGeminiRequests);
  }

  Future<String> _quotaMessage() async {
    String msg =
        'Daily AI quota reached for this device. Please try again tomorrow.';
    if (_userLanguage != 'en') {
      try {
        msg = await UnifiedTranslationService().translate(
          msg,
          targetLang: _userLanguage,
          sourceLang: 'en',
        );
      } catch (_) {}
    }
    return msg;
  }

  Future<void> _loadUserLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _userLanguage = prefs.getString('selected_language') ?? 'en';
      _userLanguageName = _languageNames[_userLanguage] ?? 'English';
      developer.log(
        '🌐 User language set to: $_userLanguageName ($_userLanguage)',
      );
    } catch (e) {
      developer.log('Error loading language: $e');
      _userLanguage = 'en';
      _userLanguageName = 'English';
    }
  }

  void setLanguage(String languageCode) {
    _userLanguage = languageCode;
    _userLanguageName = _languageNames[languageCode] ?? 'English';
    developer.log('🌐 Language updated to: $_userLanguageName');
  }

  String _getFarmerSystemPrompt() {
    return '''You are AgroAI, an expert agricultural assistant for Indian farmers.

Rules:
- Keep answers practical, short, and step-by-step.
- Prioritize safety, affordability, and local feasibility.
- Include quantities and timing when possible.
- Use Indian farming context (Rabi/Kharif/Zaid, mandi realities).
- If unsure, say so and suggest what to check next.
- Do not invent government benefits or medicine dosages without warning.
- Keep language simple for farmers.''';
  }

  String _withLanguageInstruction(String basePrompt) {
    if (_userLanguage == 'en') return basePrompt;
    return '$basePrompt\n\nRespond only in $_userLanguageName.';
  }

  Uri _buildCompletionsUri() {
    final base = _qwenBaseUrl.trim();
    if (base.isEmpty) {
      throw StateError('QWEN_API_BASE_URL is not configured');
    }

    if (base.endsWith('/chat/completions')) {
      return Uri.parse(base);
    }
    if (base.endsWith('/v1')) {
      return Uri.parse('$base/chat/completions');
    }
    if (base.endsWith('/v1/')) {
      return Uri.parse('${base}chat/completions');
    }
    return Uri.parse('$base/v1/chat/completions');
  }

  Future<String> _callQwen({
    required List<Map<String, String>> messages,
    double temperature = 0.7,
    int maxTokens = 700,
  }) async {
    final uri = _buildCompletionsUri();
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (_qwenApiKey.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_qwenApiKey';
    }

    final body = jsonEncode({
      'model': _qwenModel,
      'messages': messages,
      'temperature': temperature,
      'max_tokens': maxTokens,
    });

    final request = http.Request('POST', uri)
      ..headers.addAll(headers)
      ..body = body;

    final streamed = await _client
        .send(request)
        .timeout(const Duration(seconds: 45));

    final response = await http.Response.fromStream(streamed);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'Qwen API failed (${response.statusCode}): ${response.body}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'];
    if (choices is! List || choices.isEmpty) {
      throw const FormatException('Qwen API returned no choices');
    }

    final first = choices.first;
    if (first is! Map) {
      throw const FormatException('Invalid Qwen choice format');
    }

    final message = first['message'];
    if (message is Map && message['content'] != null) {
      final content = message['content'];
      if (content is String && content.trim().isNotEmpty) {
        return content.trim();
      }
    }

    throw const FormatException('Qwen API response content missing');
  }

  Future<String> _translateIfNeeded(String text) async {
    if (_userLanguage == 'en' || !_isPrimarilyEnglish(text)) {
      return text;
    }
    try {
      return await UnifiedTranslationService().translate(
        text,
        targetLang: _userLanguage,
        sourceLang: 'en',
      );
    } catch (_) {
      return text;
    }
  }

  String _localFallbackReply(String message) {
    final q = message.toLowerCase();
    if (q.contains('yellow') && q.contains('leaf')) {
      return 'Yellow leaves often indicate nitrogen deficiency, water stress, or fungal infection. Check drainage, apply balanced NPK, and inspect underside of leaves for pests.';
    }
    if (q.contains('fertilizer')) {
      return 'Use soil-test based fertilizer whenever possible. As a practical baseline, apply basal NPK at sowing and split nitrogen in 2-3 doses.';
    }
    if (q.contains('pest') || q.contains('insect')) {
      return 'Start with monitoring and neem-based control for mild infestation. If severe, use a crop-specific registered pesticide with label dose and pre-harvest interval.';
    }
    return 'I can help with crop disease, fertilizer plans, irrigation, pest control, and market strategy. Ask with crop name, stage, and location for better advice.';
  }

  bool _isPrimarilyEnglish(String text) {
    if (text.isEmpty) return true;
    final englishChars = RegExp(r'[a-zA-Z]').allMatches(text).length;
    return englishChars > (text.length * 0.4);
  }

  /// Start a new chat session.
  void startNewChat() {
    _chatHistory
      ..clear()
      ..add({
        'role': 'system',
        'content': _withLanguageInstruction(_getFarmerSystemPrompt()),
      });
    developer.log('🚀 New Qwen chat session started in $_userLanguageName');
  }

  Future<String> sendChatMessage(String message) async {
    try {
      if (!await _canUseAi()) return _quotaMessage();

      if (_chatHistory.isEmpty) {
        startNewChat();
      }

      _chatHistory.add({'role': 'user', 'content': message});

      final answer = await _callQwen(
        messages: _chatHistory,
        temperature: 0.75,
        maxTokens: 900,
      );

      _chatHistory.add({'role': 'assistant', 'content': answer});
      if (!_skipQuotaChecks) {
        await UsageLimiter.increment('gemini');
      }
      return _translateIfNeeded(answer);
    } catch (e) {
      developer.log('❌ Qwen sendChatMessage failed: $e');
      return _translateIfNeeded(_localFallbackReply(message));
    }
  }

  Future<String> sendTextQuery(String query) async {
    try {
      if (!await _canUseAi()) return _quotaMessage();

      final messages = <Map<String, String>>[
        {
          'role': 'system',
          'content': _withLanguageInstruction(_getFarmerSystemPrompt()),
        },
        {'role': 'user', 'content': query},
      ];

      final answer = await _callQwen(
        messages: messages,
        temperature: 0.65,
        maxTokens: 700,
      );
      if (!_skipQuotaChecks) {
        await UsageLimiter.increment('gemini');
      }
      return _translateIfNeeded(answer);
    } catch (e) {
      developer.log('❌ Qwen sendTextQuery failed: $e');
      return _translateIfNeeded(_localFallbackReply(query));
    }
  }

  Future<String> analyzeImage(
    File imageFile, {
    String? additionalContext,
  }) async {
    try {
      if (!await _canUseAi()) return _quotaMessage();

      final diagnosis = await AiDiseaseDetector.analyzeImage(imageFile);
      final context = additionalContext?.trim();

      final prompt = StringBuffer()
        ..writeln('Crop image triage summary from local detector:')
        ..writeln('- Label: ${diagnosis.label}')
        ..writeln(
          '- Confidence: ${(diagnosis.confidence * 100).toStringAsFixed(0)}%',
        )
        ..writeln('- Base advice: ${diagnosis.advice}')
        ..writeln('')
        ..writeln('Provide practical farmer guidance in this format:')
        ..writeln('1) Likely issue')
        ..writeln('2) Immediate actions (today)')
        ..writeln('3) 7-day treatment plan')
        ..writeln('4) Prevention for next cycle');

      if (context != null && context.isNotEmpty) {
        prompt.writeln('Additional farmer context: $context');
      }

      final response = await sendTextQuery(prompt.toString());
      return response;
    } catch (e) {
      developer.log('❌ Error in analyzeImage: $e');
      return _translateIfNeeded('Error analyzing image. Please try again.');
    }
  }

  Future<String> analyzeImageWithQuery(File imageFile, String query) async {
    return analyzeImage(imageFile, additionalContext: query);
  }

  Future<String> diagnoseCropDisease(File imageFile) async {
    return analyzeImageWithQuery(
      imageFile,
      'Identify likely disease or pest and provide treatment options (chemical and organic) with precautions.',
    );
  }

  Future<String> assessCropHealth(File imageFile) async {
    return analyzeImageWithQuery(
      imageFile,
      'Assess crop health status, likely stress factors, and improvement steps.',
    );
  }

  Future<String> identifyWeeds(File imageFile) async {
    return analyzeImageWithQuery(
      imageFile,
      'Identify likely weeds if visible and suggest control strategy by crop stage.',
    );
  }

  Future<String> analyzeSoil(File imageFile) async {
    return analyzeImageWithQuery(
      imageFile,
      'Estimate visible soil condition risks and suggest practical soil improvement steps.',
    );
  }

  Future<String> getCropAdvice(String cropName, String query) async {
    return sendTextQuery('For $cropName crop: $query');
  }

  Future<String> getWeatherAdvice(
    String weatherCondition,
    String cropName,
  ) async {
    return sendTextQuery(
      'Given $weatherCondition weather conditions, what farming activities should I do for $cropName?',
    );
  }

  Future<String> getPestControl(String pestName, String cropName) async {
    return sendTextQuery(
      'How do I control $pestName in $cropName? Provide chemical and organic options with practical dosage guidance.',
    );
  }

  Future<String> getFertilizerAdvice(
    String cropName,
    String growthStage,
  ) async {
    return sendTextQuery(
      'What fertilizer strategy should be used for $cropName at $growthStage stage? Include NPK guidance and application timing.',
    );
  }

  Future<String> getIrrigationAdvice(String cropName, String season) async {
    return sendTextQuery(
      'What is an irrigation schedule for $cropName in $season with frequency and precautions?',
    );
  }

  Future<String> getMarketPriceInfo(String cropName, String location) async {
    return sendTextQuery(
      'What market factors and strategies can help get a better selling price for $cropName in $location?',
    );
  }

  Future<String> getCropRotation(String previousCrop, String season) async {
    return sendTextQuery(
      'I grew $previousCrop last season. Suggest best crop rotation options for $season with reasons.',
    );
  }

  Future<String> getSchemeInfo(String schemeType) async {
    return sendTextQuery(
      'Explain Indian government schemes for farmers related to $schemeType with eligibility and how to apply.',
    );
  }

  void clearChat() {
    _chatHistory.clear();
    developer.log('Chat history cleared');
  }

  void dispose() {
    _chatHistory.clear();
    if (_ownsClient) {
      _client.close();
    }
  }
}
