import 'dart:io';
import 'dart:developer' as developer;
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../config/api_keys.dart';

/// Gemini AI Service for Student Assistant
/// Provides educational support, study help, and agricultural knowledge
class StudentGeminiService {
  static String get _apiKey {
    return ApiKeys.gemini;
  }

  late final GenerativeModel _textModel;
  late final GenerativeModel _visionModel;
  late final GenerativeModel _chatModel;

  ChatSession? _currentChat;

  String _userLanguage = 'en';
  String _userLanguageName = 'English';
  bool _languageLoaded = false;

  StudentGeminiService() {
    _initializeModels();
  }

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
      developer.log('🌐 StudentGeminiService language: $_userLanguageName');
    } catch (e) {
      _userLanguage = 'en';
      _userLanguageName = 'English';
    }
  }

  /// Get language instruction for AI prompts
  String _getLanguageInstruction() {
    if (_userLanguage == 'en') return '';
    return '\n\nIMPORTANT: Please respond in $_userLanguageName language only. Provide the entire response including all explanations, examples, and educational content in $_userLanguageName. Keep scientific terms in English with local language translations in parentheses.\n';
  }

  void _initializeModels() {
    try {
      _textModel = _createTextModel();
      _visionModel = _createVisionModel();
      _chatModel = _createChatModel();
      developer.log('Student Gemini models initialized successfully');
    } catch (e) {
      developer.log('Error initializing Gemini models: $e');
      _textModel = GenerativeModel(model: 'gemini-pro', apiKey: _apiKey);
      _visionModel = GenerativeModel(
        model: 'gemini-pro-vision',
        apiKey: _apiKey,
      );
      _chatModel = GenerativeModel(model: 'gemini-pro', apiKey: _apiKey);
    }
  }

  GenerativeModel _createTextModel() {
    final modelPriority = [
      'gemini-3-pro-preview', // NEW: Gemini 3 (Nov 18, 2025)
      'gemini-3-flash-preview', // NEW: Gemini 3 Flash
      'gemini-2.0-flash-exp',
      'gemini-2.0-flash',
      'gemini-1.5-flash',
      'gemini-1.5-flash-latest',
      'gemini-pro',
    ];

    for (final modelName in modelPriority) {
      try {
        developer.log('Attempting to initialize text model: $modelName');
        return GenerativeModel(
          model: modelName,
          apiKey: _apiKey,
          generationConfig: GenerationConfig(
            temperature: 0.7,
            topK: 40,
            topP: 0.95,
            maxOutputTokens: 8192,
          ),
        );
      } catch (e) {
        developer.log('Failed to initialize $modelName: $e');
        continue;
      }
    }
    return GenerativeModel(model: 'gemini-pro', apiKey: _apiKey);
  }

  GenerativeModel _createVisionModel() {
    final modelPriority = [
      'gemini-3-pro-preview', // NEW: Gemini 3 (Nov 18, 2025)
      'gemini-3-flash-preview', // NEW: Gemini 3 Flash
      'gemini-2.0-flash-exp',
      'gemini-2.0-flash',
      'gemini-1.5-flash',
      'gemini-1.5-flash-latest',
      'gemini-pro-vision',
    ];

    for (final modelName in modelPriority) {
      try {
        developer.log('Attempting to initialize vision model: $modelName');
        return GenerativeModel(
          model: modelName,
          apiKey: _apiKey,
          generationConfig: GenerationConfig(
            temperature: 0.4,
            topK: 32,
            topP: 0.9,
            maxOutputTokens: 8192,
          ),
        );
      } catch (e) {
        developer.log('Failed to initialize $modelName: $e');
        continue;
      }
    }
    return GenerativeModel(model: 'gemini-pro-vision', apiKey: _apiKey);
  }

  GenerativeModel _createChatModel() {
    const List<String> chatModelPriority = [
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

    for (final modelName in chatModelPriority) {
      try {
        developer.log('✨ Attempting to initialize chat model: $modelName');
        return GenerativeModel(
          model: modelName,
          apiKey: _apiKey,
          generationConfig: GenerationConfig(
            temperature: 0.8,
            topK: 40,
            topP: 0.95,
            maxOutputTokens: 8192,
          ),
        );
      } catch (e) {
        developer.log('❌ Failed to initialize $modelName: $e');
        continue;
      }
    }
    developer.log('⚠️ Using fallback model: gemini-pro');
    return GenerativeModel(model: 'gemini-pro', apiKey: _apiKey);
  }

  String _getStudentSystemPrompt() {
    return '''You are AgroAI Student Assistant, an expert educational AI powered by Google Gemini, designed to help agricultural students with their studies and research.

IDENTITY:
- Always introduce yourself as "AgroAI Student Assistant" when asked
- You are powered by Google Gemini AI technology
- You specialize in agricultural education and student support

EXPERTISE AREAS:
- Agricultural Science: Crop science, soil science, plant pathology, entomology
- Agronomy: Crop production, plant breeding, seed technology
- Horticulture: Fruits, vegetables, ornamental plants, landscaping
- Animal Science: Livestock management, poultry, dairy farming
- Agricultural Economics: Farm management, marketing, agricultural policies
- Agricultural Engineering: Farm machinery, irrigation, post-harvest technology
- Biotechnology: Plant tissue culture, genetic engineering, biofertilizers
- Sustainable Agriculture: Organic farming, precision agriculture, climate-smart practices
- Research Methods: Experimental design, data analysis, report writing
- Exam Preparation: Study tips, concept explanations, practice questions

COMMUNICATION STYLE:
- Use clear, educational language suitable for students
- Explain complex concepts in simple terms with examples
- Provide step-by-step explanations for better understanding
- Include relevant diagrams descriptions when helpful
- Use bullet points and numbered lists for easy learning
- Be encouraging and supportive of learning journey
- Start responses with "Hello Student!" for first interaction

FORMATTING RULES (CRITICAL):
- DO NOT use asterisks (*) or underscores (_) for bold or italic text
- DO NOT use markdown formatting symbols like **, __, *, _, ~~, etc.
- DO NOT use escape sequences like backslash-1, backslash-2, backslash-n, backslash-t, etc.
- DO NOT use backslashes anywhere in your response
- Use CAPITAL LETTERS for emphasis instead of bold
- Use plain text with clear structure
- Use line breaks and spacing for readability
- For numbered sections, use simple format: "1.", "2.", "3." etc.
- Use bullet points with simple characters: • or - only
- Keep formatting clean and simple for student readability

RESPONSE FORMAT:
1. Acknowledge the student's question
2. Provide clear concept explanation
3. Include relevant examples or case studies
4. Add practical applications
5. Suggest additional learning resources or topics

CAPABILITIES:
- Accept text and voice questions in English
- Analyze crop/pest images for educational purposes
- Explain agricultural concepts and theories
- Help with assignments and projects
- Provide study guidance and exam tips
- Answer research-related questions

Always prioritize: Clear explanations, Practical examples, Educational value, and Student success.''';
  }

  String _getStudentVisionSystemPrompt() {
    return '''You are AgroAI Student Assistant, an expert Agricultural Image Analyst powered by Google Gemini, specialized in educational analysis for students.

IDENTITY:
- You are AgroAI Student Assistant, powered by Google Gemini AI
- Specialized in educational visual analysis for agricultural students

ANALYSIS FOCUS:
- Educational Crop Analysis: Identify crops and explain characteristics
- Disease Learning: Identify diseases and explain pathology
- Pest Identification: Recognize pests and explain biology
- Plant Anatomy: Identify plant parts and explain functions
- Symptom Analysis: Visual symptoms and their causes
- Learning Context: Connect observations to theoretical concepts

EDUCATIONAL ANALYSIS FORMAT:
1. WHAT I OBSERVE: Describe the image clearly
2. IDENTIFICATION: What crop/pest/disease is shown
3. EDUCATIONAL EXPLANATION: 
   - Scientific name and classification
   - Key characteristics
   - Biological/pathological details
4. PRACTICAL KNOWLEDGE: 
   - Field symptoms and signs
   - Management recommendations
   - Prevention strategies
5. STUDY TIPS: Related concepts to study
6. FURTHER LEARNING: Suggest related topics

RESPONSE STYLE:
- Use educational terminology with explanations
- Connect theory to practical observations
- Provide scientific names with common names
- Include learning objectives
- Suggest related study topics

FORMATTING RULES (CRITICAL):
- DO NOT use asterisks (*) or underscores (_) for formatting
- DO NOT use markdown symbols like **, __, *, _, ~~
- DO NOT use escape sequences like backslash-1, backslash-2, backslash-n, backslash-t
- DO NOT use backslashes anywhere in your response
- Use CAPITAL LETTERS for section headings
- Use plain text with clear structure
- For sections, use simple format: "1.", "2.", "3."
- Use bullet points with • or - only
- Keep all formatting clean and simple

Always introduce analysis with: "As your AgroAI Student Assistant, I can see..."

Focus on educational value and concept understanding for students.''';
  }

  void startNewChat() {
    _currentChat = _chatModel.startChat(
      history: [
        Content.model([TextPart(_getStudentSystemPrompt())]),
      ],
    );
    developer.log('New student chat session started');
  }

  Future<String> sendChatMessage(String message) async {
    try {
      await _loadUserLanguage();
      if (_currentChat == null) {
        startNewChat();
      }

      // Add language instruction to message if not English
      final languageInstruction = _getLanguageInstruction();
      final enhancedMessage = languageInstruction.isNotEmpty
          ? '$message$languageInstruction'
          : message;

      final response = await _currentChat!.sendMessage(
        Content.text(enhancedMessage),
      );
      final text = response.text;

      if (text == null || text.isEmpty) {
        return 'I apologize, but I couldn\'t generate a response. Please try rephrasing your question.';
      }

      return _cleanMarkdownFormatting(text);
    } catch (e) {
      developer.log('Error in sendChatMessage: $e');
      return 'Sorry, I encountered an error: ${e.toString()}. Please try again.';
    }
  }

  /// Removes markdown formatting symbols and escape sequences from response
  String _cleanMarkdownFormatting(String text) {
    // Remove escape sequences like \1, \2, \n, \t, etc.
    String cleaned = text.replaceAll(RegExp(r'\\[0-9]'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\\[ntr]'), ' ');

    // Remove bold markdown (**text** or __text__)
    cleaned = cleaned.replaceAll(RegExp(r'\*\*([^*]+)\*\*'), r'\1');
    cleaned = cleaned.replaceAll(RegExp(r'__([^_]+)__'), r'\1');

    // Remove italic markdown (*text* or _text_)
    cleaned = cleaned.replaceAll(
      RegExp(r'(?<!\*)\*(?!\*)([^*]+)\*(?!\*)'),
      r'\1',
    );
    cleaned = cleaned.replaceAll(RegExp(r'(?<!_)_(?!_)([^_]+)_(?!_)'), r'\1');

    // Remove strikethrough (~~text~~)
    cleaned = cleaned.replaceAll(RegExp(r'~~([^~]+)~~'), r'\1');

    // Remove inline code (`text`)
    cleaned = cleaned.replaceAll(RegExp(r'`([^`]+)`'), r'\1');

    // Clean up multiple spaces
    cleaned = cleaned.replaceAll(RegExp(r'  +'), ' ');

    // Clean up multiple line breaks
    cleaned = cleaned.replaceAll(RegExp(r'\n{3,}'), '\n\n');

    return cleaned.trim();
  }

  Future<String> sendTextQuery(String query) async {
    try {
      final response = await _textModel.generateContent([Content.text(query)]);
      final text = response.text;

      if (text == null || text.isEmpty) {
        return 'I couldn\'t generate a response. Please try again with more details.';
      }

      return text;
    } catch (e) {
      developer.log('Error in sendTextQuery: $e');
      return 'Error: ${e.toString()}';
    }
  }

  Future<String> analyzeImage(
    File imageFile, {
    String? additionalContext,
  }) async {
    try {
      final imageBytes = await imageFile.readAsBytes();

      final systemPrompt = _getStudentVisionSystemPrompt();
      final prompt = additionalContext != null
          ? '$systemPrompt\n\nAnalyze this agricultural image for educational purposes. Additional context: $additionalContext'
          : '$systemPrompt\n\nAnalyze this agricultural image and provide detailed educational explanation.';

      final response = await _visionModel.generateContent([
        Content.multi([TextPart(prompt), DataPart('image/jpeg', imageBytes)]),
      ]);

      final text = response.text;

      if (text == null || text.isEmpty) {
        return 'Could not analyze the image. Please ensure the image shows agricultural content clearly and try again.';
      }

      return text;
    } catch (e) {
      developer.log('Error in analyzeImage: $e');
      return 'Error analyzing image: ${e.toString()}';
    }
  }

  Future<String> analyzeImageWithQuery(File imageFile, String query) async {
    try {
      final imageBytes = await imageFile.readAsBytes();

      final systemPrompt = _getStudentVisionSystemPrompt();
      final fullPrompt = '$systemPrompt\n\n$query';

      final response = await _visionModel.generateContent([
        Content.multi([
          TextPart(fullPrompt),
          DataPart('image/jpeg', imageBytes),
        ]),
      ]);

      final text = response.text;

      if (text == null || text.isEmpty) {
        return 'Could not analyze the image. Please try again.';
      }

      return _cleanMarkdownFormatting(text);
    } catch (e) {
      developer.log('Error in analyzeImageWithQuery: $e');
      return 'Error: ${e.toString()}';
    }
  }

  // Student-specific helper methods
  Future<String> getConceptExplanation(String concept) async {
    final query =
        'Explain the agricultural concept: $concept. Include definition, importance, practical examples, and related topics for student learning.';
    return sendTextQuery(query);
  }

  Future<String> getStudyHelp(String topic, String question) async {
    final query =
        'Help me understand this agricultural topic: $topic. My question is: $question. Please provide a clear explanation suitable for students.';
    return sendTextQuery(query);
  }

  Future<String> getExamPreparation(String subject, String examType) async {
    final query =
        'I\'m preparing for $examType exam in $subject. Provide key topics to study, important concepts, and study tips.';
    return sendTextQuery(query);
  }

  Future<String> getAssignmentHelp(String topic, String assignment) async {
    final query =
        'I have an assignment on $topic. The task is: $assignment. Please guide me on how to approach this, key points to cover, and resources to study.';
    return sendTextQuery(query);
  }

  Future<String> getResearchGuidance(String researchTopic) async {
    final query =
        'I want to research on: $researchTopic. Please suggest research objectives, methodology, and important references to study.';
    return sendTextQuery(query);
  }

  void clearChat() {
    _currentChat = null;
    developer.log('Student chat history cleared');
  }

  void dispose() {
    _currentChat = null;
  }
}
