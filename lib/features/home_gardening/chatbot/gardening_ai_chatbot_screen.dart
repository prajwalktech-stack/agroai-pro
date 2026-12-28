import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '/services/translation/translation_mixin.dart';
import '../../../services/weather/weather_facade.dart';
import 'services/gardening_gemini_service.dart';
import 'services/gardening_voice_service.dart';
import 'services/gardening_ai_response_parser.dart';
import 'widgets/gardening_ai_response_widgets.dart';

/// Home Gardening AI Chatbot - Enhanced Version
/// Complete feature set: Voice conversation, image analysis, visual widgets, smart suggestions
class GardeningAiChatbotScreen extends StatefulWidget {
  const GardeningAiChatbotScreen({super.key});

  @override
  State<GardeningAiChatbotScreen> createState() =>
      _GardeningAiChatbotScreenState();
}

class _GardeningAiChatbotScreenState extends State<GardeningAiChatbotScreen>
    with TickerProviderStateMixin, TranslationMixin {
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _messageFocus = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final GardeningGeminiService _geminiService = GardeningGeminiService();
  final GardeningVoiceService _voiceService = GardeningVoiceService();

  // Gardening color palette
  static const Color primaryGreen = Color(0xFF2E7D32);
  static const Color lightGreen = Color(0xFF66BB6A);
  static const Color skyBlue = Color(0xFF03A9F4);

  bool _isLoading = false;
  String? _userQuery;
  String? _errorMessage;
  bool _hasTextInput = false; // Track if there's text for send button

  // Current conversation messages
  final List<Map<String, dynamic>> _currentConversation = [];

  // Chat history
  List<Map<String, dynamic>> _chatHistory = [];
  String _currentSessionId = '';

  // Voice features
  bool _isSpeaking = false;
  bool _isRecording = false;
  bool _isConversationalMode = false;

  // Real-time Weather & Location Context
  double? _currentTemp;
  double? _currentHumidity;
  String? _weatherCondition;
  String? _currentSeason;
  String? _timeOfDay;
  bool _isLoadingWeather = true;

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
    _initializeServices();
    _fetchEnvironmentContext();
    _loadChatHistory();
    _geminiService.startNewChat();
    _currentSessionId = DateTime.now().millisecondsSinceEpoch.toString();
    _setupAnimations();

    // Listen to text changes for send button visibility
    _messageController.addListener(() {
      final hasText = _messageController.text.trim().isNotEmpty;
      if (hasText != _hasTextInput) {
        setState(() {
          _hasTextInput = hasText;
        });
      }
    });
  }

  Future<void> _initializeServices() async {
    await _voiceService.initialize();
  }

  void _setupAnimations() {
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

    _sparkleController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    _sparkleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _sparkleController, curve: Curves.easeInOut),
    );

    _introController.forward();

    Future.delayed(const Duration(milliseconds: 3500), () {
      if (mounted) {
        setState(() {
          _showIntro = false;
        });
      }
    });
  }

  Future<void> _fetchEnvironmentContext() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 5),
        ),
      );

      final weather = await WeatherFacade.fetch(
        lat: position.latitude,
        lon: position.longitude,
      );

      final tempC = weather.hourly.first.temperatureC;
      final temp = (tempC * 9 / 5) + 32;
      final humidity = weather.hourly.first.humidityPct;

      final month = DateTime.now().month;
      String season;
      if (month >= 3 && month <= 5) {
        season = 'Spring';
      } else if (month >= 6 && month <= 8) {
        season = 'Summer';
      } else if (month >= 9 && month <= 11) {
        season = 'Fall';
      } else {
        season = 'Winter';
      }

      final hour = DateTime.now().hour;
      String timeOfDay;
      if (hour >= 6 && hour < 12) {
        timeOfDay = 'Morning';
      } else if (hour >= 12 && hour < 17) {
        timeOfDay = 'Afternoon';
      } else if (hour >= 17 && hour < 20) {
        timeOfDay = 'Evening';
      } else {
        timeOfDay = 'Night';
      }

      String condition;
      if (humidity > 70) {
        condition = 'Humid';
      } else if (temp > 85) {
        condition = 'Hot';
      } else if (temp < 50) {
        condition = 'Cold';
      } else {
        condition = 'Pleasant';
      }

      setState(() {
        _currentTemp = temp;
        _currentHumidity = humidity;
        _weatherCondition = condition;
        _currentSeason = season;
        _timeOfDay = timeOfDay;
        _isLoadingWeather = false;
      });
    } catch (e) {
      debugPrint('Error fetching weather: $e');
      setState(() {
        _isLoadingWeather = false;
      });
    }
  }

  Future<void> _loadChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final historyJson = prefs.getString('gardening_chat_sessions');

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
                    return msg;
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

      final existingIndex = _chatHistory.indexWhere(
        (session) => session['sessionId'] == _currentSessionId,
      );

      String title = 'New Chat';
      if (_currentConversation.isNotEmpty) {
        final firstUserMsg = _currentConversation.firstWhere(
          (msg) => msg['type'] == 'user',
          orElse: () => {'message': 'New Chat'},
        );
        title = (firstUserMsg['message'] as String).length > 50
            ? '${(firstUserMsg['message'] as String).substring(0, 50)}...'
            : firstUserMsg['message'] as String;
      }

      final sessionData = {
        'sessionId': _currentSessionId,
        'title': title,
        'timestamp': DateTime.now().toIso8601String(),
        'messages': _currentConversation.map((msg) {
          return {'type': msg['type'], 'message': msg['message']};
        }).toList(),
      };

      if (existingIndex >= 0) {
        _chatHistory[existingIndex] = sessionData;
      } else {
        _chatHistory.insert(0, sessionData);
      }

      if (_chatHistory.length > 50) {
        _chatHistory = _chatHistory.sublist(0, 50);
      }

      await prefs.setString(
        'gardening_chat_sessions',
        jsonEncode(_chatHistory),
      );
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
      await prefs.remove('gardening_chat_sessions');
      setState(() {
        _chatHistory = [];
        _userQuery = null;
        _errorMessage = null;
        _currentConversation.clear();
        _currentSessionId = DateTime.now().millisecondsSinceEpoch.toString();
      });
      _geminiService.clearChat();
      _geminiService.startNewChat();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('Chat history cleared')),
            duration: const Duration(seconds: 2),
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
    if (_isSpeaking) {
      return;
    }

    if (_isRecording) {
      await _voiceService.stopListening();
      setState(() {
        _isRecording = false;
        _isConversationalMode = false;
      });
      return;
    }

    HapticFeedback.mediumImpact();

    final initialized = await _voiceService.initialize();
    if (!initialized) {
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

    setState(() {
      _isRecording = true;
      _isConversationalMode = true;
    });

    try {
      await _voiceService.startListening(
        onResult: (recognizedText) {
          if (!mounted) return;

          setState(() {
            _messageController.text = recognizedText;
            _isRecording = false;
          });

          if (recognizedText.isNotEmpty) {
            _sendMessage();
          }
        },
        locale: 'en-US',
      );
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
      _errorMessage = null;
      _showIntro = false;
    });

    _messageController.clear();
    HapticFeedback.lightImpact();

    try {
      // Get user's selected language
      final prefs = await SharedPreferences.getInstance();
      final selectedLanguage = prefs.getString('selected_language') ?? 'en';
      final languageNames = {
        'en': 'English',
        'hi': 'Hindi',
        'ta': 'Tamil',
        'te': 'Telugu',
        'kn': 'Kannada',
      };
      final languageName = languageNames[selectedLanguage] ?? 'English';

      String contextData = '';
      if (_currentTemp != null && _currentHumidity != null) {
        contextData =
            '''

CURRENT ENVIRONMENTAL CONTEXT:
- Temperature: ${_currentTemp!.toStringAsFixed(0)}°F  
- Humidity: ${_currentHumidity!.toStringAsFixed(0)}%
- Weather: $_weatherCondition
- Season: $_currentSeason
- Time: $_timeOfDay

Use this context to provide personalized, timely advice.''';
      }

      final enhancedPrompt =
          GardeningAIResponseParser.enhancePromptForStructuredData(
            '''You are a friendly and knowledgeable home gardening assistant named "Garden Assistant". You are having a CONVERSATION with a home gardener, not providing search results or keyword lists.

🌍 IMPORTANT - LANGUAGE REQUIREMENT:
The user has selected $languageName as their preferred language. You MUST respond entirely in $languageName language. Write your entire response in $languageName, including all explanations, tips, and advice. Only the special markers like [IMAGE_SEARCH:] and [CONVERSATION_END] should remain in English.

🌱 YOUR PERSONALITY:
- Warm, encouraging, and supportive like a friendly neighbor
- Genuinely excited about helping people grow plants
- Patient and understanding with beginners
- Use conversational language, NOT robotic or search-like responses

🎯 YOUR EXPERTISE (Kitchen Gardens & Balcony Plants):
- Growing herbs: basil, mint, coriander, tulsi, parsley, thyme
- Vegetables: tomato, chilli, lettuce, spinach, peppers, beans
- Indoor and balcony container gardening techniques
- Plant care: watering schedules, sunlight needs, soil types, fertilizers
- Troubleshooting: yellowing leaves, pests, diseases, nutrient issues
- Seasonal gardening tips and planning
- Composting and organic gardening methods

⚠️ CRITICAL - RESPONSE FORMAT:
❌ NEVER respond with:
   - Just lists of keywords or search terms
   - Generic definitions like "Plant: A living organism that..."
   - Dictionary-style entries
   - Search result summaries
   - Bullet points without explanation

✅ ALWAYS respond with:
   - Complete sentences in a conversational tone
   - Natural, flowing paragraphs (2-4 sentences each)
   - Personal touches like "I recommend...", "You should try...", "Here's what works..."
   - Practical, actionable advice
   - Empathy and encouragement

📝 RESPONSE STRUCTURE (Use this template):
1. Opening: Acknowledge their question warmly
2. Main Answer: Provide detailed, conversational explanation (2-3 paragraphs)
3. Practical Tips: Specific steps they can take today
4. Encouragement: End with supportive, motivating words

EXAMPLE OF GOOD RESPONSE:
"Great question about watering tomatoes! 🍅 The key is to water deeply but not too frequently. I recommend checking the soil by sticking your finger about 2 inches deep - if it feels dry, it's time to water. Tomatoes typically need watering 2-3 times a week in normal weather, but during hot summer days, you might need to water daily.

Here's my best tip: Water in the early morning before 9 AM, and always water at the soil level, not on the leaves. This prevents fungal diseases and ensures the roots get the moisture they need. You'll want to give each plant about a gallon of water per session.

Start with this schedule and adjust based on how your plants look. If leaves start wilting in the afternoon heat, they need more water. You've got this! 🌱"

PRODUCT RECOMMENDATIONS WITH IMAGES:
When user asks about gardening products (seeds, fertilizers, pots, tools, soil):
- First, explain WHY they need it in conversational language
- Then mention 2-3 specific product brands naturally
- For EACH product, add: [IMAGE_SEARCH: product name brand type]
  Example: "I love using [IMAGE_SEARCH: Miracle-Gro potting soil 16 quart] for containers..."

CONVERSATION ENDING DETECTION:
If your response is a farewell or goodbye, START with: [CONVERSATION_END]
Examples:
- "[CONVERSATION_END] Happy gardening! Feel free to come back anytime! 🌱"
- "[CONVERSATION_END] Take care of your plants, and they'll take care of you! 🌿"

User's question: $message$contextData

Remember: Be conversational, helpful, and supportive like a real gardening friend, NOT a search engine!''',
          );

      final response = await _geminiService.sendChatMessage(enhancedPrompt);

      bool isConversationEnd = response.contains('[CONVERSATION_END]');
      final cleanedResponse = _cleanAIResponse(
        response.replaceAll('[CONVERSATION_END]', '').trim(),
      );

      final parsedData = GardeningAIResponseParser.parseResponse(
        cleanedResponse,
      );

      setState(() {
        _isLoading = false;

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

      await _saveChatHistory();

      if (isConversationEnd) {
        setState(() {
          _isConversationalMode = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white, size: 20),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Voice conversation ended',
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

      if (_isConversationalMode && !isConversationEnd) {
        await _speakResponseAndContinue(cleanedResponse);
      }
    } catch (e) {
      setState(() {
        _errorMessage = tr('Failed to get response. Please try again.');
        _isLoading = false;
        _isConversationalMode = false;
      });
    }
  }

  Future<void> _speakResponseAndContinue(String response) async {
    try {
      setState(() {
        _isSpeaking = true;
      });

      final textToSpeak = _removeEmojisForSpeech(response);

      await _voiceService.speak(
        textToSpeak,
        onComplete: () async {
          if (!mounted) return;

          if (mounted) {
            setState(() {
              _isSpeaking = false;
            });
          }

          if (_isConversationalMode && !_isRecording) {
            await Future.delayed(const Duration(milliseconds: 500));

            if (mounted && _isConversationalMode && !_isRecording) {
              await _startVoiceInput();
            }
          }
        },
      );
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

  Future<void> _pickAndAnalyzeImage() async {
    try {
      final ImagePicker picker = ImagePicker();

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
        _userQuery = tr('Analyzing plant image...');
        _errorMessage = null;
        _showIntro = false;
      });

      HapticFeedback.lightImpact();

      final enhancedImagePrompt =
          GardeningAIResponseParser.enhancePromptForStructuredData(
            '''Analyze this home garden plant image in detail. 🌱

Please identify:
1. **Plant Type**: What plant is this? (herb/vegetable/flower)
2. **Health Status**: Is it healthy or showing any issues?
3. **Issues**: Any visible diseases, pests, or nutrient deficiencies?
4. **Growth Stage**: What growth stage is it in?
5. **Care Recommendations**: Specific care advice

If you detect issues:
- **Problem Name**: Specific pest/disease
- **Severity**: Low/Medium/High
- **Symptoms**: What you observe
- **Treatment**: Recommended home remedies

Provide detailed, actionable information in a friendly way with relevant emojis.''',
          );

      final response = await _geminiService.analyzeImageWithQuery(
        File(image.path),
        enhancedImagePrompt,
      );

      final cleanedResponse = _cleanAIResponse(response);
      final parsedData = GardeningAIResponseParser.parseResponse(
        cleanedResponse,
      );

      setState(() {
        _userQuery = '📸 Plant Image Analysis';
        _isLoading = false;

        _currentConversation.add({
          'type': 'user',
          'message': '📸 Plant Image Analysis',
          'timestamp': DateTime.now(),
        });
        _currentConversation.add({
          'type': 'ai',
          'message': cleanedResponse,
          'parsedData': parsedData,
          'timestamp': DateTime.now(),
        });
      });

      await _saveChatHistory();
    } catch (e) {
      setState(() {
        _errorMessage = tr('Failed to analyze image. Please try again.');
        _isLoading = false;
        _userQuery = null;
      });
    }
  }

  String _cleanAIResponse(String response) {
    String cleaned = response.replaceAll('**', '');
    cleaned = cleaned.replaceAll(RegExp(r'(?<!\w)\*(?!\*)'), '');
    cleaned = cleaned.replaceAll(RegExp(r'__'), '');
    cleaned = cleaned.replaceAll(RegExp(r'(?<!\w)_(?!_)'), '');
    cleaned = cleaned.replaceAll('\r\n', '\n');
    cleaned = cleaned.replaceAll('\r', '\n');
    cleaned = cleaned.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    cleaned = cleaned.replaceAllMapped(
      RegExp(r'\s+([.,!?:;])'),
      (match) => match.group(1)!,
    );
    cleaned = cleaned.replaceAllMapped(
      RegExp(r'([.,!?:;])([A-Za-z])'),
      (match) => '${match.group(1)} ${match.group(2)}',
    );

    // Remove duplicate consecutive lines
    final lines = cleaned.split('\n');
    final List<String> uniqueLines = [];
    String? previousLine;

    for (final line in lines) {
      final trimmedLine = line.trim();
      if (trimmedLine.isEmpty) {
        if (previousLine != null && previousLine.isNotEmpty) {
          uniqueLines.add('');
          previousLine = '';
        }
        continue;
      }

      // Skip if this line is identical to the previous non-empty line
      if (previousLine != trimmedLine) {
        uniqueLines.add(line.trim());
        previousLine = trimmedLine;
      }
    }

    cleaned = uniqueLines.join('\n');
    cleaned = cleaned.trim();
    return cleaned;
  }

  String _removeEmojisForSpeech(String text) {
    String cleaned = text.replaceAll(
      RegExp(
        r'[\u{1F300}-\u{1F9FF}]|[\u{2600}-\u{26FF}]|[\u{2700}-\u{27BF}]|[\u{1F000}-\u{1F02F}]|[\u{1F0A0}-\u{1F0FF}]|[\u{1F100}-\u{1F64F}]|[\u{1F680}-\u{1F6FF}]|[\u{1F910}-\u{1F96B}]|[\u{1F980}-\u{1F9E0}]',
        unicode: true,
      ),
      '',
    );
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
    // Remove [IMAGE_SEARCH: ...] tags
    String cleaned = text.replaceAll(RegExp(r'\[IMAGE_SEARCH:\s*[^\]]+\]'), '');
    // Remove multiple spaces that might result from tag removal
    cleaned = cleaned.replaceAll(RegExp(r'\s{2,}'), ' ');
    // Remove spaces before punctuation
    cleaned = cleaned.replaceAllMapped(
      RegExp(r'\s+([.,!?:;])'),
      (match) => match.group(1)!,
    );
    return cleaned.trim();
  }

  /// Get placeholder product image URL
  String _getProductImageUrl(String query, int index) {
    final queryLower = query.toLowerCase();

    // Gardening-specific image keywords
    String imageKeyword = 'gardening,plants';

    if (queryLower.contains('seed')) {
      imageKeyword = 'seeds,gardening';
    } else if (queryLower.contains('fertilizer') ||
        queryLower.contains('fertiliser')) {
      imageKeyword = 'fertilizer,plant';
    } else if (queryLower.contains('pot') || queryLower.contains('planter')) {
      imageKeyword = 'planter,pot';
    } else if (queryLower.contains('soil') || queryLower.contains('compost')) {
      imageKeyword = 'soil,compost';
    } else if (queryLower.contains('tool')) {
      imageKeyword = 'garden,tools';
    } else if (queryLower.contains('herb') ||
        queryLower.contains('basil') ||
        queryLower.contains('mint')) {
      imageKeyword = 'herbs,plant';
    } else if (queryLower.contains('tomato') ||
        queryLower.contains('vegetable')) {
      imageKeyword = 'vegetable,garden';
    } else if (queryLower.contains('flower')) {
      imageKeyword = 'flowers,garden';
    }

    return 'https://loremflickr.com/300/200/$imageKeyword?lock=$index';
  }

  /// Get appropriate icon based on product type
  IconData _getProductIcon(String query) {
    final queryLower = query.toLowerCase();

    if (queryLower.contains('seed')) {
      return Icons.spa;
    } else if (queryLower.contains('fertilizer') ||
        queryLower.contains('fertiliser')) {
      return Icons.science;
    } else if (queryLower.contains('pot') || queryLower.contains('planter')) {
      return Icons.shopping_basket;
    } else if (queryLower.contains('soil') || queryLower.contains('compost')) {
      return Icons.landscape;
    } else if (queryLower.contains('tool')) {
      return Icons.handyman;
    } else if (queryLower.contains('herb') ||
        queryLower.contains('vegetable')) {
      return Icons.eco;
    } else if (queryLower.contains('flower')) {
      return Icons.local_florist;
    }

    return Icons.yard; // Default gardening icon
  }

  /// Speak AI response (for manual trigger)
  Future<void> _speakResponse(String response) async {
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

    final textToSpeak = _removeEmojisForSpeech(response);

    try {
      await _voiceService.speak(textToSpeak);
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
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      drawer: _buildDrawer(cs, isDark),
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _sparkleAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _sparkleAnimation.value,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [primaryGreen, lightGreen],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.eco, color: Colors.white, size: 18),
                  ),
                );
              },
            ),
            const SizedBox(width: 8),
            Text(tr('🌿 Garden Assistant')),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _clearChatHistory,
            icon: const Icon(Icons.delete_outline),
            tooltip: tr('Clear History'),
          ),
        ],
        elevation: 0,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Environmental Status Card
              if (!_isLoadingWeather && _currentTemp != null)
                _buildEnvironmentStatusCard(),

              // Smart Suggestions
              if (!_isLoadingWeather && _currentTemp != null)
                _buildSmartSuggestions(),

              // Main content area
              Expanded(
                child: _currentConversation.isEmpty && !_isLoading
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
                              tr('Listening... Speak now'),
                              style: TextStyle(
                                color: Colors.red.shade700,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Speaking indicator
                    if (_isSpeaking && _isConversationalMode)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              primaryGreen.withValues(alpha: 0.1),
                              lightGreen.withValues(alpha: 0.1),
                            ],
                          ),
                          border: Border(
                            bottom: BorderSide(
                              color: primaryGreen.withValues(alpha: 0.5),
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
                              color: primaryGreen,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              tr('Assistant is speaking...'),
                              style: TextStyle(
                                color: primaryGreen,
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
                                    colors: [primaryGreen, lightGreen],
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.photo_camera_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              tooltip: tr('Analyze plant image'),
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
                                    hintText: tr(
                                      'Ask about plants, care tips...',
                                    ),
                                    hintStyle: TextStyle(
                                      color: cs.onSurfaceVariant.withValues(
                                        alpha: 0.6,
                                      ),
                                      fontSize: 15,
                                    ),
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 12,
                                    ),
                                  ),
                                  onSubmitted: (_) => _sendMessage(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Voice/Send button
                            _hasTextInput
                                ? Container(
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [primaryGreen, lightGreen],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    child: IconButton(
                                      icon: const Icon(
                                        Icons.send,
                                        color: Colors.white,
                                      ),
                                      onPressed: _sendMessage,
                                      tooltip: 'Send',
                                    ),
                                  )
                                : IconButton(
                                    icon: Icon(
                                      _isRecording ? Icons.mic : Icons.mic_none,
                                      color: _isRecording
                                          ? Colors.red
                                          : primaryGreen,
                                    ),
                                    onPressed: _startVoiceInput,
                                    tooltip: _isRecording
                                        ? 'Stop'
                                        : 'Voice Input',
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

  // Widget builders continue in next part...

  Widget _buildDrawer(ColorScheme cs, bool isDark) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [primaryGreen, lightGreen],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.eco, color: Colors.white, size: 32),
                  const SizedBox(height: 12),
                  Text(
                    tr('Garden Chat History'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    tr(
                      '{count} conversations',
                    ).replaceAll('{count}', '${_chatHistory.length}'),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Text(
                    tr('Previous Chats'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  if (_chatHistory.isNotEmpty)
                    TextButton.icon(
                      onPressed: _clearChatHistory,
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: Text(tr('Clear All')),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                    ),
                ],
              ),
            ),

            const Divider(height: 1),

            Expanded(
              child: _chatHistory.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            tr('No chat history yet'),
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _chatHistory.length,
                      itemBuilder: (context, index) {
                        final session = _chatHistory[index];
                        return ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: lightGreen,
                            child: Icon(Icons.chat, color: Colors.white),
                          ),
                          title: Text(
                            session['title'] ?? tr('Untitled'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            _formatDate(DateTime.parse(session['timestamp'])),
                            style: TextStyle(fontSize: 12),
                          ),
                          onTap: () {
                            // Load session (implement if needed)
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
            ),

            const Divider(height: 1),

            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    setState(() {
                      _currentConversation.clear();
                      _currentSessionId = DateTime.now().millisecondsSinceEpoch
                          .toString();
                    });
                    _geminiService.clearChat();
                    _geminiService.startNewChat();
                  },
                  icon: const Icon(Icons.add),
                  label: Text(tr('New Chat')),
                  style: FilledButton.styleFrom(
                    backgroundColor: primaryGreen,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return tr('Today');
    } else if (difference.inDays == 1) {
      return tr('Yesterday');
    } else if (difference.inDays < 7) {
      return tr('{days} days ago').replaceAll('{days}', '${difference.inDays}');
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  // Continue with remaining widget builders...
  // Due to length limits, the complete file would continue with:
  // - _buildEnvironmentStatusCard
  // - _buildSmartSuggestions
  // - _buildEmptyState
  // - _buildResponseArea
  // - _buildIntroAnimation
  // - etc.

  // For brevity, I'll add the essential ones:

  Widget _buildEnvironmentStatusCard() {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              primaryGreen.withValues(alpha: 0.1),
              lightGreen.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.wb_sunny, color: primaryGreen, size: 20),
                const SizedBox(width: 8),
                Text(
                  tr('🌡️ Current Garden Conditions'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildConditionChip(
                  Icons.thermostat_outlined,
                  '${_currentTemp!.toStringAsFixed(0)}°F',
                  Colors.orange,
                ),
                _buildConditionChip(
                  Icons.water_drop_outlined,
                  '${_currentHumidity!.toStringAsFixed(0)}%',
                  skyBlue,
                ),
                _buildConditionChip(
                  _getSeasonIcon(),
                  _currentSeason!,
                  primaryGreen,
                ),
                _buildConditionChip(_getTimeIcon(), _timeOfDay!, Colors.purple),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                _getGardeningRecommendation(),
                style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: primaryGreen,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConditionChip(IconData icon, String label, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  IconData _getSeasonIcon() {
    switch (_currentSeason) {
      case 'Spring':
        return Icons.local_florist;
      case 'Summer':
        return Icons.wb_sunny;
      case 'Fall':
        return Icons.park;
      case 'Winter':
        return Icons.ac_unit;
      default:
        return Icons.cloud;
    }
  }

  IconData _getTimeIcon() {
    switch (_timeOfDay) {
      case 'Morning':
        return Icons.wb_twilight;
      case 'Afternoon':
        return Icons.wb_sunny;
      case 'Evening':
        return Icons.brightness_3;
      case 'Night':
        return Icons.nights_stay;
      default:
        return Icons.access_time;
    }
  }

  String _getGardeningRecommendation() {
    if (_currentTemp! > 85) {
      return '🌡️ Hot weather - Water early morning or evening';
    } else if (_currentTemp! < 50) {
      return '❄️ Cool weather - Protect tender plants';
    } else if (_currentHumidity! > 70) {
      return '💧 High humidity - Watch for fungal issues';
    } else if (_timeOfDay == 'Morning') {
      return '🌅 Perfect time for watering and planting!';
    } else if (_timeOfDay == 'Afternoon') {
      return '☀️ Avoid watering - Wait for cooler evening';
    } else {
      return '✅ Great conditions for gardening!';
    }
  }

  Widget _buildSmartSuggestions() {
    final suggestions = _getSmartSuggestions();

    return Container(
      height: 50,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: suggestions.length,
        itemBuilder: (context, index) {
          final suggestion = suggestions[index];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              avatar: Icon(suggestion['icon'], size: 18, color: primaryGreen),
              label: Text(
                suggestion['text'],
                style: const TextStyle(fontSize: 12),
              ),
              onPressed: () => _sendQuickQuestion(suggestion['query']),
              backgroundColor: primaryGreen.withValues(alpha: 0.1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: primaryGreen, width: 1),
              ),
            ),
          );
        },
      ),
    );
  }

  List<Map<String, dynamic>> _getSmartSuggestions() {
    final suggestions = <Map<String, dynamic>>[];

    if (_currentTemp! > 85) {
      suggestions.add({
        'icon': Icons.water_drop,
        'text': 'Hot weather care',
        'query': 'How should I water my plants in hot weather?',
      });
    } else if (_currentTemp! < 50) {
      suggestions.add({
        'icon': Icons.ac_unit,
        'text': 'Cold protection',
        'query': 'How do I protect my plants from cold weather?',
      });
    }

    if (_currentHumidity! > 70) {
      suggestions.add({
        'icon': Icons.bug_report,
        'text': 'Prevent fungus',
        'query': 'How can I prevent fungal diseases in humid conditions?',
      });
    }

    if (_currentSeason == 'Spring') {
      suggestions.add({
        'icon': Icons.spa,
        'text': 'Spring planting',
        'query': 'What vegetables should I plant in spring?',
      });
    } else if (_currentSeason == 'Summer') {
      suggestions.add({
        'icon': Icons.local_florist,
        'text': 'Summer care',
        'query': 'How do I care for my garden in summer heat?',
      });
    }

    return suggestions.take(4).toList();
  }

  Widget _buildEmptyState(ColorScheme cs, bool isDark) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _sparkleAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _sparkleAnimation.value,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [primaryGreen, lightGreen],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.eco, color: Colors.white, size: 50),
                  ),
                );
              },
            ),

            const SizedBox(height: 32),

            const Text(
              'Your Garden Assistant',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 12),

            Text(
              'Get instant gardening advice powered by AI',
              style: TextStyle(
                fontSize: 16,
                color: cs.onSurfaceVariant.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 48),

            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                _buildSuggestionChip('🌱 Growing herbs', cs, isDark),
                _buildSuggestionChip('💧 Watering tips', cs, isDark),
                _buildSuggestionChip('🐛 Pest control', cs, isDark),
                _buildSuggestionChip('☀️ Sunlight needs', cs, isDark),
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
          if (_currentConversation.isNotEmpty) ...[
            ..._currentConversation.map((msg) {
              if (msg['type'] == 'user') {
                return _buildUserMessage(msg['message'], cs);
              } else {
                return _buildAIMessage(msg['message'], msg['parsedData'], cs);
              }
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildUserMessage(String message, ColorScheme cs) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [primaryGreen, lightGreen],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          message,
          style: const TextStyle(color: Colors.white, fontSize: 15),
        ),
      ),
    );
  }

  Widget _buildAIMessage(
    String message,
    Map<String, dynamic>? parsedData,
    ColorScheme cs,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [primaryGreen, lightGreen],
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.eco, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Garden Assistant',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: primaryGreen,
                  ),
                ),
                const SizedBox(height: 8),

                // Always show the plain text response first
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: primaryGreen.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    _removeImageSearchTags(message),
                    style: TextStyle(
                      fontSize: 15,
                      color: cs.onSurface,
                      height: 1.6,
                    ),
                  ),
                ),

                // Visual Widgets (Plant, Pest, Tips cards) if available
                if (parsedData != null &&
                    parsedData['hasStructuredData'] == true) ...[
                  const SizedBox(height: 12),
                  ...GardeningAIResponseWidgets.buildResponseWidgets(
                    message,
                    context,
                    plantData: parsedData['plant'],
                    pestData: parsedData['pest'],
                    tipsData: parsedData['tips'],
                    wateringData: parsedData['watering'],
                  ),
                ],

                // Product Image Gallery - Horizontal Scrollable
                if (_extractImageSearchQueries(message).isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          primaryGreen.withValues(alpha: 0.08),
                          lightGreen.withValues(alpha: 0.05),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: primaryGreen.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [primaryGreen, lightGreen],
                                  ),
                                  borderRadius: BorderRadius.circular(8),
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Product Gallery',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: primaryGreen,
                                      ),
                                    ),
                                    Text(
                                      'Swipe to explore • Tap to search',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: cs.onSurfaceVariant.withValues(
                                          alpha: 0.7,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.swipe,
                                color: primaryGreen.withValues(alpha: 0.5),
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
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: _extractImageSearchQueries(
                              message,
                            ).length,
                            itemBuilder: (context, index) {
                              final imageSearch = _extractImageSearchQueries(
                                message,
                              )[index];
                              return Padding(
                                padding: const EdgeInsets.only(right: 12),
                                child: InkWell(
                                  onTap: () async {
                                    HapticFeedback.lightImpact();
                                    // Open Google Image Search
                                    final url = Uri.parse(imageSearch['url']!);
                                    if (await canLaunchUrl(url)) {
                                      await launchUrl(
                                        url,
                                        mode: LaunchMode.externalApplication,
                                      );
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    width: 150,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: primaryGreen.withValues(
                                          alpha: 0.2,
                                        ),
                                        width: 1.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: primaryGreen.withValues(
                                            alpha: 0.1,
                                          ),
                                          blurRadius: 8,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        // Product Image
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius:
                                                const BorderRadius.only(
                                                  topLeft: Radius.circular(11),
                                                  topRight: Radius.circular(11),
                                                ),
                                            child: Stack(
                                              fit: StackFit.expand,
                                              children: [
                                                // Gradient background
                                                Container(
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(
                                                      colors: [
                                                        primaryGreen.withValues(
                                                          alpha: 0.15,
                                                        ),
                                                        lightGreen.withValues(
                                                          alpha: 0.15,
                                                        ),
                                                        skyBlue.withValues(
                                                          alpha: 0.1,
                                                        ),
                                                      ],
                                                      begin: Alignment.topLeft,
                                                      end:
                                                          Alignment.bottomRight,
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
                                                  errorBuilder: (context, error, stackTrace) {
                                                    return Center(
                                                      child: Column(
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .center,
                                                        children: [
                                                          Icon(
                                                            _getProductIcon(
                                                              imageSearch['query']!,
                                                            ),
                                                            size: 40,
                                                            color: primaryGreen
                                                                .withValues(
                                                                  alpha: 0.4,
                                                                ),
                                                          ),
                                                          const SizedBox(
                                                            height: 6,
                                                          ),
                                                          Text(
                                                            'Tap to View',
                                                            style: TextStyle(
                                                              fontSize: 10,
                                                              color: cs
                                                                  .onSurfaceVariant
                                                                  .withValues(
                                                                    alpha: 0.6,
                                                                  ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    );
                                                  },
                                                  loadingBuilder: (context, child, loadingProgress) {
                                                    if (loadingProgress ==
                                                        null) {
                                                      return child;
                                                    }
                                                    return Center(
                                                      child: CircularProgressIndicator(
                                                        value:
                                                            loadingProgress
                                                                    .expectedTotalBytes !=
                                                                null
                                                            ? loadingProgress
                                                                      .cumulativeBytesLoaded /
                                                                  loadingProgress
                                                                      .expectedTotalBytes!
                                                            : null,
                                                        strokeWidth: 2,
                                                        valueColor:
                                                            AlwaysStoppedAnimation<
                                                              Color
                                                            >(primaryGreen),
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
                                                        const EdgeInsets.all(5),
                                                    decoration: BoxDecoration(
                                                      color: Colors.white
                                                          .withValues(
                                                            alpha: 0.9,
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
                                                      color: primaryGreen,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        // Product name & link
                                        Padding(
                                          padding: const EdgeInsets.all(10),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                imageSearch['query']!,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: cs.onSurface,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 4),
                                              Row(
                                                children: [
                                                  Icon(
                                                    Icons.open_in_new,
                                                    size: 10,
                                                    color: primaryGreen
                                                        .withValues(alpha: 0.7),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Expanded(
                                                    child: Text(
                                                      'View on Google',
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        color: primaryGreen
                                                            .withValues(
                                                              alpha: 0.7,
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
                      onTap: () => _speakResponse(message),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _isSpeaking
                              ? primaryGreen.withValues(alpha: 0.15)
                              : cs.surfaceContainerHighest.withValues(
                                  alpha: 0.5,
                                ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _isSpeaking
                                ? primaryGreen.withValues(alpha: 0.3)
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
                                  ? primaryGreen
                                  : cs.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _isSpeaking ? 'Speaking' : 'Listen',
                              style: TextStyle(
                                fontSize: 12,
                                color: _isSpeaking
                                    ? primaryGreen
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
                        Clipboard.setData(ClipboardData(text: message));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(tr('Copied to clipboard')),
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
                          color: cs.surfaceContainerHighest.withValues(
                            alpha: 0.5,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: cs.outline.withValues(alpha: 0.2),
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
                              tr('Copy'),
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
                          ShareParams(text: message),
                        );
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest.withValues(
                            alpha: 0.5,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: cs.outline.withValues(alpha: 0.2),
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
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [primaryGreen, lightGreen],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.eco, color: Colors.white, size: 30),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          const Text(
            'Garden Assistant is thinking...',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: primaryGreen,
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
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [primaryGreen, lightGreen],
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.eco,
                        color: Colors.white,
                        size: 60,
                      ),
                    ),
                    const SizedBox(height: 32),
                    const Text(
                      'Welcome to Your Garden Assistant!',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'AI-powered help for home gardening',
                      style: TextStyle(
                        fontSize: 16,
                        color: cs.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 48),
                    _buildIntroFeature(
                      Icons.chat,
                      'Smart Conversations',
                      'Ask anything about plants, get instant answers',
                      cs,
                    ),
                    const SizedBox(height: 16),
                    _buildIntroFeature(
                      Icons.camera_alt,
                      'Plant Analysis',
                      'Take photos to identify issues',
                      cs,
                    ),
                    const SizedBox(height: 16),
                    _buildIntroFeature(
                      Icons.mic,
                      'Voice Assistant',
                      'Hands-free gardening advice',
                      cs,
                    ),
                    const SizedBox(height: 16),
                    _buildIntroFeature(
                      Icons.wb_sunny,
                      'Weather-Aware',
                      'Tips based on current conditions',
                      cs,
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
                primaryGreen.withValues(alpha: 0.2),
                lightGreen.withValues(alpha: 0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: primaryGreen, size: 24),
        ),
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
}
