// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import '/app/local_store.dart';
import 'services/student_gemini_service.dart';
import 'services/student_voice_service.dart';
import 'services/student_ai_response_parser.dart';
import '/services/translation/translation_mixin.dart';

/// Student AI Chatbot - Advanced Educational Assistant
/// Features: Voice conversation, Image analysis, Chat history, Educational support
class StudentAiChatbotScreen extends StatefulWidget {
  const StudentAiChatbotScreen({super.key});

  @override
  State<StudentAiChatbotScreen> createState() => _StudentAiChatbotScreenState();
}

class _StudentAiChatbotScreenState extends State<StudentAiChatbotScreen>
    with TickerProviderStateMixin, TranslationMixin {
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _messageFocus = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final StudentGeminiService _geminiService = StudentGeminiService();
  final StudentVoiceService _voiceService = StudentVoiceService();

  // Vibrant Student Color Palette
  static const Color studentBlue = Color(0xFF2196F3);
  static const Color studentCyan = Color(0xFF00BCD4);
  static const Color studentGreen = Color(0xFF4CAF50);
  static const Color studentOrange = Color(0xFFFF9800);
  static const Color studentPurple = Color(0xFF9C27B0);

  bool _isLoading = false;
  String? _aiResponse;
  String? _userQuery;
  String? _errorMessage;

  final List<Map<String, dynamic>> _currentConversation = [];

  User? _currentUser;
  String _userName = 'Student';

  List<Map<String, dynamic>> _chatHistory = [];
  String _currentSessionId = '';

  bool _isSpeaking = false;
  bool _isRecording = false;
  bool _isConversationalMode = false;

  bool _showIntro = true;
  late AnimationController _introController;
  late Animation<double> _introFadeAnimation;
  late Animation<Offset> _introSlideAnimation;

  late AnimationController _sparkleController;
  late Animation<double> _sparkleAnimation;

  @override
  void initState() {
    super.initState();
    _preloadStudentChatbotTranslations();
    _initializeTTS();
    _loadUserData();
    _loadChatHistory();
    _geminiService.startNewChat();

    _currentSessionId = DateTime.now().millisecondsSinceEpoch.toString();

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

  /// Preload all Student AI Chatbot translations for better UX
  void _preloadStudentChatbotTranslations() {
    final phrases = [
      // Screen Title & Headers
      'Student Assistant',
      'Your Educational AI Companion',
      'Menu',

      // Voice & Speech Features
      'No response to read',
      'Failed to read response',
      'Unable to initialize voice input. Please check microphone permissions.',
      'Voice conversation ended',
      'Voice input',

      // Chat History Management
      'Clear Chat History',
      'Are you sure you want to delete all your chat history? This action cannot be undone.',
      'Cancel',
      'Delete All',
      'Chat history cleared',
      'Untitled Chat',
      'Chat History',
      'Clear all history',
      'No chat history yet',
      'New Chat',

      // Empty State Messages
      'Ask Your Study Questions',
      'Get instant help with your agricultural studies',

      // Quick Suggestion Chips
      '📚 Explain crop rotation',
      '🔬 What is photosynthesis?',
      '🌾 Types of soil',
      '🎓 Study tips for exams',

      // Image Analysis
      'Analyzing image...',
      'Select Image Source',
      'Camera',
      'Gallery',
      '📸 Image Analysis',
      'Failed to analyze image. Please try again.',

      // Quick Action Buttons
      'Tips',
      'Quiz',
      'Give me study tips',
      'Give me practice questions',

      // Input & Messaging
      'Ask a question...',
      'Send',

      // Response Actions
      'Read aloud',
      'Copy',
      'Copied to clipboard',

      // Loading & Error States
      'Thinking...',
      'Failed to get response. Please try again.',
      'Try Again',

      // Intro Animation Features
      'Welcome to\nStudent AI Assistant',
      'Your personal educational companion',
      'Study Help',
      'Get explanations for any agricultural concept',
      'Voice Assistant',
      'Ask questions using your voice',
      'Image Analysis',
      'Identify crops, pests, and diseases',
      'Exam Prep',
      'Prepare for exams with AI guidance',

      // Profile Dialog
      'Student',
      'Not available',
      'Email',
      'Role',
      'Agricultural Student',

      // Date Formatting
      'Today {time}',
      'Yesterday',
      '{days} days ago',

      // Extended Educational Topics
      'Agriculture Basics',
      'Crop Science',
      'Plant Pathology',
      'Soil Science',
      'Pest Management',
      'Irrigation Systems',
      'Fertilizers',
      'Organic Farming',
      'Hydroponics',
      'Greenhouse Technology',

      // Study Topics & Concepts
      'Photosynthesis Process',
      'Nitrogen Cycle',
      'Water Management',
      'Crop Rotation Benefits',
      'Soil pH Levels',
      'Plant Diseases',
      'Pest Control Methods',
      'Seed Germination',
      'Plant Nutrition',
      'Weather Patterns',

      // Exam & Study Features
      'Practice Questions',
      'Study Materials',
      'Exam Tips',
      'Revision Notes',
      'Mock Tests',
      'Chapter Summary',
      'Key Concepts',
      'Important Topics',
      'Quick Revision',
      'Memory Techniques',

      // Voice Commands & Prompts
      'Listening...',
      'Speak now',
      'Recording...',
      'Processing voice...',
      'Voice recognized',
      'Say your question',
      'Tap to stop recording',
      'Voice mode active',
      'Conversational mode',
      'Continuous listening',

      // Image Recognition Features
      'Analyzing crop image',
      'Identifying plant',
      'Detecting disease',
      'Recognizing pest',
      'Scanning image',
      'Image processed',
      'Take a photo',
      'Choose from gallery',
      'Image upload',
      'Photo analysis',

      // Educational Guidance
      'Learning Resources',
      'Video Tutorials',
      'Recommended Reading',
      'Study Schedule',
      'Time Management',
      'Note Taking Tips',
      'Active Learning',
      'Group Study',
      'Research Methods',
      'Critical Thinking',

      // Subject Areas
      'Botany',
      'Zoology',
      'Chemistry',
      'Physics',
      'Biology',
      'Mathematics',
      'Environmental Science',
      'Agricultural Economics',
      'Farm Management',
      'Rural Development',

      // Practical Skills
      'Field Work',
      'Laboratory Techniques',
      'Data Collection',
      'Observation Skills',
      'Report Writing',
      'Presentation Skills',
      'Scientific Method',
      'Hypothesis Testing',
      'Data Analysis',
      'Graph Interpretation',

      // Assessment & Evaluation
      'Assignment Help',
      'Project Ideas',
      'Thesis Guidance',
      'Research Paper',
      'Literature Review',
      'Case Studies',
      'Practical Exams',
      'Viva Preparation',
      'Answer Writing',
      'Problem Solving',

      // Technology & Tools
      'Agricultural Apps',
      'Smart Farming',
      'Precision Agriculture',
      'Farm Equipment',
      'Modern Techniques',
      'Digital Tools',
      'Data Analytics',
      'Remote Sensing',
      'GPS Technology',
      'IoT in Agriculture',

      // Career & Future
      'Career Options',
      'Job Opportunities',
      'Higher Education',
      'Skill Development',
      'Internships',
      'Research Careers',
      'Extension Services',
      'Agribusiness',
      'Entrepreneurship',
      'Government Jobs',

      // Conversation Starters
      'How can I help you study today?',
      'What topic would you like to explore?',
      'Any questions about your coursework?',
      'Need help with exam preparation?',
      'Shall we review a concept?',
      'Ready to learn something new?',
      'What are you studying today?',

      // Encouragement & Motivation
      'Great question!',
      'Keep learning!',
      'You\'re doing well!',
      'Stay curious!',
      'Never stop learning!',
      'Knowledge is power!',
      'You got this!',
      'Excellent progress!',
      'Keep up the good work!',
      'Learning journey continues!',

      // Help & Support
      'Need help?',
      'Ask me anything',
      'I\'m here to help',
      'Let\'s solve this together',
      'How can I assist?',
      'What\'s your question?',
      'Tell me more',
      'Clarify your doubt',
      'Explain further',
      'Any follow-up questions?',

      // Response Quality
      'Clear explanation',
      'Detailed answer',
      'Step-by-step guide',
      'With examples',
      'Simplified version',
      'In-depth analysis',
      'Quick summary',
      'Key points',
      'Important notes',
      'Remember this',

      // Interactive Features
      'Try voice input',
      'Upload an image',
      'Ask follow-up',
      'Get more details',
      'Save this chat',
      'Share response',
      'Rate this answer',
      'Report issue',
      'Feedback',
      'Suggestions',

      // System Messages
      'Connection established',
      'AI ready',
      'Processing request',
      'Generating response',
      'Almost done',
      'Complete',
      'Session active',
      'Chat saved',
      'History loaded',
      'Settings updated',

      // Error Messages
      'Connection error',
      'Try again later',
      'Service unavailable',
      'Network issue',
      'Failed to load',
      'Request timeout',
      'Invalid input',
      'Please retry',
      'Error occurred',
      'Something went wrong',

      // Settings & Preferences
      'Language',
      'Voice settings',
      'Chat preferences',
      'Notification',
      'Privacy',
      'Data usage',
      'Clear cache',
      'App info',
      'Help center',
      'About',
    ];

    for (var phrase in phrases) {
      tr(phrase); // Preload via TranslationMixin
    }
  }

  Future<void> _initializeTTS() async {
    try {
      await _voiceService.initialize();
    } catch (e) {
      debugPrint('TTS initialization failed: $e');
    }
  }

  Future<void> _speakResponse() async {
    if (_aiResponse == null || _aiResponse!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('No response to read')),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_isSpeaking) {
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

    final textToSpeak = StudentAIResponseParser.removeEmojisForSpeech(
      _aiResponse!,
    );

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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('Failed to read response')),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _loadUserData() async {
    _currentUser = FirebaseAuth.instance.currentUser;

    try {
      final profile = await LocalStore.loadProfile();
      if (profile != null && profile['name'] != null) {
        final name = profile['name'] as String;
        if (name.trim().isNotEmpty) {
          setState(() {
            _userName = name.trim().split(' ').first;
          });
          debugPrint('👤 Student name loaded: $_userName');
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
    final historyJson = prefs.getString('student_chat_sessions');

    if (historyJson != null && historyJson.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(historyJson);
        setState(() {
          _chatHistory = decoded.map((session) {
            return {
              'sessionId': session['sessionId'] ?? '',
              'title': session['title'] ?? tr('Untitled Chat'),
              'timestamp':
                  session['timestamp'] ?? DateTime.now().toIso8601String(),
              'messages':
                  (session['messages'] as List?)
                      ?.map((msg) => Map<String, dynamic>.from(msg))
                      .toList() ??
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

      await prefs.setString('student_chat_sessions', jsonEncode(_chatHistory));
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
      await prefs.remove('student_chat_sessions');
      setState(() {
        _chatHistory = [];
        _aiResponse = null;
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
    debugPrint('🎤 Student _startVoiceInput called');

    if (_isSpeaking) {
      debugPrint('⚠️ AI is speaking, not starting voice input');
      return;
    }

    if (_isRecording) {
      debugPrint('🛑 Stopping voice input...');
      await _voiceService.stopListening();
      setState(() {
        _isRecording = false;
        _isConversationalMode = false;
      });
      return;
    }

    HapticFeedback.mediumImpact();
    debugPrint('🎤 Initializing voice service...');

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
            duration: const Duration(seconds: 3),
          ),
        );
      }
      return;
    }

    debugPrint('✅ Voice service initialized');
    setState(() {
      _isRecording = true;
      _isConversationalMode = true;
    });

    debugPrint('��️ Starting to listen...');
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

          if (recognizedText.isNotEmpty) {
            debugPrint('�� Sending message: "$recognizedText"');
            _sendMessage();
          } else {
            debugPrint('⚠️ Empty recognition result');
          }
        },
        locale: 'en-IN',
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
      _showIntro = false;
    });

    _messageController.clear();
    HapticFeedback.lightImpact();

    try {
      // Get user's selected language from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final languageCode = prefs.getString('selected_language') ?? 'en';

      // Map language codes to full language names
      final languageNames = {
        'en': 'English',
        'hi': 'Hindi (हिंदी)',
        'kn': 'Kannada (ಕನ್ನಡ)',
        'te': 'Telugu (తెలుగు)',
        'ta': 'Tamil (தமிழ்)',
      };

      final targetLanguage = languageNames[languageCode] ?? 'English';

      // Create language instruction for non-English languages
      final languageInstruction = languageCode != 'en'
          ? '\n\nIMPORTANT LANGUAGE INSTRUCTION: Please respond in $targetLanguage language only. Provide the entire response including greetings, explanations, examples, and all content in $targetLanguage. Do not use English except for technical terms that have no direct translation.'
          : '';

      final enhancedPrompt = StudentAIResponseParser.enhancePromptForStructuredData(
        '''You are a friendly and helpful student educational assistant chatting with $_userName.

PERSONALIZED INTERACTION:
- Address the student as "$_userName" occasionally
- Use warm greetings like "Hello $_userName!" or "Hi there!"
- Make the conversation feel like talking to a knowledgeable tutor

IMPORTANT GUIDELINES:
- Speak naturally like a helpful teacher
- Use appropriate emojis to make learning engaging (📚 🎓 🌱 💡 🔬 etc.)
- Keep answers clear and educational
- Be encouraging and supportive
- Provide step-by-step explanations
- Include examples for better understanding

CONVERSATION ENDING DETECTION:
If your response is a farewell or goodbye, START your response with: [CONVERSATION_END]

Examples:
- "[CONVERSATION_END] Goodbye $_userName! Happy studying! 📚"
- "[CONVERSATION_END] Take care! Good luck with your exams! 🎓"

Student's question: $message$languageInstruction

Please respond in a warm, educational way with relevant emojis. Remember to greet $_userName naturally!''',
      );

      final response = await _geminiService.sendChatMessage(enhancedPrompt);

      bool isConversationEnd = response.contains('[CONVERSATION_END]');

      final cleanedResponse = response
          .replaceAll('[CONVERSATION_END]', '')
          .trim();

      final parsedData = StudentAIResponseParser.parseResponse(cleanedResponse);

      setState(() {
        _aiResponse = cleanedResponse;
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
        debugPrint('🏁 Conversation end detected - stopping voice mode');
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
                  Expanded(
                    child: Text(
                      tr('Voice conversation ended'),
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
      debugPrint('🎙️ Starting conversational response...');
      setState(() {
        _isSpeaking = true;
      });

      final textToSpeak = StudentAIResponseParser.removeEmojisForSpeech(
        response,
      );
      debugPrint('📝 Text length: ${textToSpeak.length} characters');

      await _voiceService.speak(
        textToSpeak,
        onComplete: () async {
          debugPrint('✅ TTS Callback triggered - AI finished speaking!');

          if (!mounted) {
            debugPrint('⚠️ Widget unmounted, stopping');
            return;
          }

          if (mounted) {
            setState(() {
              _isSpeaking = false;
            });
          }

          if (_isConversationalMode && !_isRecording) {
            debugPrint('🎤 Auto-reactivating microphone for user response...');

            await Future.delayed(const Duration(milliseconds: 500));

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
                  leading: const Icon(Icons.camera_alt, color: studentBlue),
                  title: Text(tr('Camera')),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library, color: studentGreen),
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
        _userQuery = tr('Analyzing image...');
        _aiResponse = null;
        _errorMessage = null;
        _showIntro = false;
      });

      HapticFeedback.lightImpact();

      // Get user's selected language from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final languageCode = prefs.getString('selected_language') ?? 'en';

      // Map language codes to full language names
      final languageNames = {
        'en': 'English',
        'hi': 'Hindi (हिंदी)',
        'kn': 'Kannada (ಕನ್ನಡ)',
        'te': 'Telugu (తెలుగు)',
        'ta': 'Tamil (தமிழ்)',
      };

      final targetLanguage = languageNames[languageCode] ?? 'English';

      // Create language instruction for non-English languages
      final languageInstruction = languageCode != 'en'
          ? '\n\nIMPORTANT LANGUAGE INSTRUCTION: Please provide the entire analysis in $targetLanguage language only. All sections including identification, scientific details, educational context, practical knowledge, and study points must be in $targetLanguage.'
          : '';

      final enhancedImagePrompt =
          StudentAIResponseParser.enhancePromptForStructuredData(
            '''Analyze this agricultural image for educational purposes. 🌱

As an educational assistant, please provide:
1. **Identification**: What crop/plant/pest is shown?
2. **Scientific Details**: 
   - Scientific name and classification
   - Key morphological features
   - Important characteristics
3. **Educational Context**: 
   - Where this fits in agricultural studies
   - Related theoretical concepts
4. **Practical Knowledge**: 
   - Field applications
   - Management practices
   - Common observations
5. **Study Points**: Key things students should note and remember$languageInstruction

Provide detailed, educational information suitable for agricultural students.''',
          );

      final response = await _geminiService.analyzeImageWithQuery(
        File(image.path),
        enhancedImagePrompt,
      );

      final cleanedResponse = response;

      final parsedData = StudentAIResponseParser.parseResponse(cleanedResponse);

      setState(() {
        _userQuery = tr('📸 Image Analysis');
        _aiResponse = cleanedResponse;
        _isLoading = false;

        _currentConversation.add({
          'type': 'user',
          'message': tr('📸 Image Analysis'),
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

  void _sendQuickQuestion(String question) {
    _messageController.text = question;
    _sendMessage();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      drawer: _buildDrawer(cs, isDark),
      appBar: AppBar(
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
            tooltip: tr('Menu'),
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _sparkleAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _sparkleAnimation.value,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [studentBlue, studentCyan],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('🎓', style: TextStyle(fontSize: 20)),
                  ),
                );
              },
            ),
            const SizedBox(width: 8),
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [studentBlue, studentCyan],
              ).createShader(bounds),
              child: Text(
                tr('Student Assistant'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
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
                    ? const Icon(Icons.person, size: 18)
                    : null,
              ),
            ),
          ),
        ],
        elevation: 0,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: _currentConversation.isEmpty && !_isLoading
                    ? _buildEmptyState(cs, isDark)
                    : _buildResponseArea(cs, isDark),
              ),
              _buildInputArea(cs, isDark),
            ],
          ),
          if (_showIntro) _buildIntroAnimation(cs, isDark),
        ],
      ),
    );
  }

  Widget _buildDrawer(ColorScheme cs, bool isDark) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [studentBlue, studentCyan],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('🎓', style: TextStyle(fontSize: 40)),
                  const SizedBox(height: 12),
                  Text(
                    tr('Student Assistant'),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr('Your Educational AI Companion'),
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    tr('Chat History'),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: cs.onSurface,
                    ),
                  ),
                  IconButton(
                    onPressed: _clearChatHistory,
                    icon: const Icon(Icons.delete_outline),
                    tooltip: tr('Clear all history'),
                    color: cs.error,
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
                            Icons.history,
                            size: 64,
                            color: cs.onSurfaceVariant.withValues(alpha: 0.3),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            tr('No chat history yet'),
                            style: TextStyle(
                              color: cs.onSurfaceVariant.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _chatHistory.length,
                      itemBuilder: (context, index) {
                        final session = _chatHistory[index];
                        final title = session['title'] as String;
                        final timestamp = DateTime.parse(
                          session['timestamp'] as String,
                        );

                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: studentBlue.withValues(alpha: 0.1),
                            child: const Icon(
                              Icons.chat_bubble_outline,
                              color: studentBlue,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            _formatDate(timestamp),
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          onTap: () {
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
                      _aiResponse = null;
                      _errorMessage = null;
                      _currentSessionId = DateTime.now().millisecondsSinceEpoch
                          .toString();
                      _showIntro = true;
                    });
                    _geminiService.clearChat();
                    _geminiService.startNewChat();
                  },
                  icon: const Icon(Icons.add),
                  label: Text(tr('New Chat')),
                  style: FilledButton.styleFrom(
                    backgroundColor: studentBlue,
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
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [studentBlue, studentCyan],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: studentBlue.withValues(alpha: 0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Text('🎓', style: TextStyle(fontSize: 60)),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 32),
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [studentBlue, studentCyan],
              ).createShader(bounds),
              child: Text(
                tr('Ask Your Study Questions'),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              tr('Get instant help with your agricultural studies'),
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
                _buildSuggestionChip(
                  tr('📚 Explain crop rotation'),
                  cs,
                  isDark,
                ),
                _buildSuggestionChip(
                  tr('🔬 What is photosynthesis?'),
                  cs,
                  isDark,
                ),
                _buildSuggestionChip(tr('🌾 Types of soil'), cs, isDark),
                _buildSuggestionChip(tr('🎓 Study tips for exams'), cs, isDark),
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
          ..._currentConversation.map((msg) {
            if (msg['type'] == 'user') {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.7,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [studentBlue, studentCyan],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      msg['message'] as String,
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                    ),
                  ),
                ),
              );
            } else {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [studentBlue, studentCyan],
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Text('🎓', style: TextStyle(fontSize: 16)),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? cs.surfaceContainerHighest
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: cs.outline.withValues(alpha: 0.2),
                              ),
                            ),
                            child: SelectableText(
                              msg['message'] as String,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.5,
                                color: cs.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildActionButton(
                                Icons.volume_up,
                                'Read aloud',
                                cs,
                                _speakResponse,
                              ),
                              const SizedBox(width: 8),
                              _buildActionButton(Icons.copy, 'Copy', cs, () {
                                Clipboard.setData(
                                  ClipboardData(text: msg['message'] as String),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Copied to clipboard'),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              }),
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
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [studentBlue, studentCyan],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text('🎓', style: TextStyle(fontSize: 40)),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [studentBlue, studentCyan],
            ).createShader(bounds),
            child: Text(
              tr('Thinking...'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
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

  Widget _buildInputArea(ColorScheme cs, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? cs.surface : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildQuickActionButton(
                  Icons.camera_alt,
                  tr('Camera'),
                  studentBlue,
                  _pickAndAnalyzeImage,
                ),
                _buildQuickActionButton(
                  Icons.lightbulb_outline,
                  tr('Tips'),
                  studentOrange,
                  () => _sendQuickQuestion(tr('Give me study tips')),
                ),
                _buildQuickActionButton(
                  Icons.quiz,
                  tr('Quiz'),
                  studentPurple,
                  () => _sendQuickQuestion(tr('Give me practice questions')),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    gradient: _isRecording
                        ? const LinearGradient(
                            colors: [Colors.red, Colors.redAccent],
                          )
                        : const LinearGradient(
                            colors: [studentBlue, studentCyan],
                          ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      if (_isRecording)
                        BoxShadow(
                          color: Colors.red.withValues(alpha: 0.5),
                          blurRadius: 15,
                          spreadRadius: 2,
                        ),
                    ],
                  ),
                  child: IconButton(
                    icon: Icon(
                      _isRecording ? Icons.mic : Icons.mic_none,
                      color: Colors.white,
                    ),
                    onPressed: _startVoiceInput,
                    tooltip: tr('Voice input'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: cs.outline.withValues(alpha: 0.3),
                      ),
                    ),
                    child: TextField(
                      controller: _messageController,
                      focusNode: _messageFocus,
                      decoration: InputDecoration(
                        hintText: tr('Ask a question...'),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                      maxLines: null,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [studentGreen, Colors.greenAccent],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: _sendMessage,
                    tooltip: 'Send',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionButton(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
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
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [studentBlue, studentCyan],
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Text('🎓', style: TextStyle(fontSize: 60)),
                      ),
                    ),
                    const SizedBox(height: 32),
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [studentBlue, studentCyan],
                      ).createShader(bounds),
                      child: Text(
                        tr('Welcome to\nStudent AI Assistant'),
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      tr('Your personal educational companion'),
                      style: TextStyle(
                        fontSize: 16,
                        color: cs.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 48),
                    _buildIntroFeature(
                      Icons.school,
                      tr('Study Help'),
                      tr('Get explanations for any agricultural concept'),
                      cs,
                    ),
                    const SizedBox(height: 24),
                    _buildIntroFeature(
                      Icons.mic,
                      tr('Voice Assistant'),
                      tr('Ask questions using your voice'),
                      cs,
                    ),
                    const SizedBox(height: 24),
                    _buildIntroFeature(
                      Icons.camera_alt,
                      tr('Image Analysis'),
                      tr('Identify crops, pests, and diseases'),
                      cs,
                    ),
                    const SizedBox(height: 24),
                    _buildIntroFeature(
                      Icons.history_edu,
                      tr('Exam Prep'),
                      tr('Prepare for exams with AI guidance'),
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
                studentBlue.withValues(alpha: 0.2),
                studentCyan.withValues(alpha: 0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: studentBlue, size: 24),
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
                  fontWeight: FontWeight.bold,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 14, color: cs.onSurfaceVariant),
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
              Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [studentBlue, studentCyan]),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.white,
                      backgroundImage: _currentUser?.photoURL != null
                          ? NetworkImage(_currentUser!.photoURL!)
                          : null,
                      child: _currentUser?.photoURL == null
                          ? const Icon(Icons.person, size: 40)
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _userName,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      tr('Student'),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    _buildProfileRow(
                      Icons.email,
                      tr('Email'),
                      _currentUser?.email ?? tr('Not available'),
                      cs,
                    ),
                    const SizedBox(height: 16),
                    _buildProfileRow(
                      Icons.school,
                      tr('Role'),
                      tr('Agricultural Student'),
                      cs,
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
                studentBlue.withValues(alpha: 0.2),
                studentCyan.withValues(alpha: 0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 20, color: studentBlue),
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
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return tr('Today {time}').replaceAll(
        '{time}',
        '${date.hour}:${date.minute.toString().padLeft(2, '0')}',
      );
    } else if (difference.inDays == 1) {
      return tr('Yesterday');
    } else if (difference.inDays < 7) {
      return tr('{days} days ago').replaceAll('{days}', '${difference.inDays}');
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}
