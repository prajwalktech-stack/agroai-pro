// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import '../../../config/api_keys.dart';
import 'services/voice_service.dart';
import 'services/agricultural_qa_service.dart';
import 'services/voice_assistant_manager.dart';
import 'widgets/voice_assistant_overlay.dart';
import '../../../services/translation/translation_mixin.dart';

/// Hey Agro AI - Voice Assistant Screen
/// Full-screen voice assistant interface
class VoiceAssistantScreen extends StatefulWidget {
  const VoiceAssistantScreen({super.key});

  @override
  State<VoiceAssistantScreen> createState() => _VoiceAssistantScreenState();
}

class _VoiceAssistantScreenState extends State<VoiceAssistantScreen>
    with TranslationMixin {
  late VoiceService _voiceService;
  late AgriculturalQAService _qaService;
  late VoiceAssistantManager _assistantManager;

  bool _isInitialized = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _preloadVoiceAssistantTranslations();
    _initializeServices();
  }

  void _preloadVoiceAssistantTranslations() {
    // App title & branding
    tr('Voice Assistant');
    tr('Hey Agro AI');
    tr('AgroAI Voice');
    tr('Voice');
    tr('Assistant');
    tr('AI Voice');
    tr('Speech Assistant');

    // Status messages
    tr('Initializing voice services...');
    tr('Initializing...');
    tr('Loading...');
    tr('Starting...');
    tr('Listening...');
    tr('Recording...');
    tr('Processing...');
    tr('Analyzing...');
    tr('Speaking...');
    tr('Reading...');
    tr('Ready');
    tr('Active');
    tr('Stopped');
    tr('Inactive');
    tr('Paused');
    tr('Waiting...');
    tr('Please wait...');

    // Error messages
    tr('Error');
    tr('Failed to initialize voice services');
    tr('Initialization failed');
    tr('Service error');
    tr('Voice recognition failed');
    tr('Recognition error');
    tr('Cannot recognize speech');
    tr('No microphone access');
    tr('Microphone unavailable');
    tr('Please enable microphone');
    tr('Enable microphone permission');
    tr('Connection error');
    tr('Network error');
    tr('No connection');
    tr('Try again');
    tr('Retry');
    tr('Something went wrong');
    tr('Service unavailable');

    // Actions
    tr('Close');
    tr('Exit');
    tr('Back');
    tr('Start');
    tr('Begin');
    tr('Stop');
    tr('End');
    tr('Cancel');
    tr('Dismiss');
    tr('Continue');
    tr('Proceed');
    tr('Next');
    tr('Previous');
    tr('Done');
    tr('Finish');
    tr('OK');
    tr('Confirm');

    // Suggested actions with emojis
    tr('🌾 Crop Advisory');
    tr('🛒 Agricultural Stores');
    tr('☀️ Weather Intelligence');
    tr('📊 Market Prices');
    tr('💰 Finance & Insurance');
    tr('🎓 Govt Schemes');

    // Plain text versions
    tr('Crop Advisory');
    tr('Crop Advice');
    tr('Crop Help');
    tr('Agricultural Stores');
    tr('Agri Stores');
    tr('Farming Stores');
    tr('Weather Intelligence');
    tr('Weather Info');
    tr('Weather Data');
    tr('Market Prices');
    tr('Prices');
    tr('Market Info');
    tr('Finance & Insurance');
    tr('Finance');
    tr('Insurance');
    tr('Govt Schemes');
    tr('Government Schemes');
    tr('Schemes');
    tr('Benefits');

    // Voice prompts
    tr('Say something');
    tr('Speak now');
    tr('Start speaking');
    tr('How can I help you?');
    tr('What can I do for you?');
    tr('Ask me anything');
    tr('Any questions?');
    tr('Tap to speak');
    tr('Touch to talk');
    tr('Press to speak');
    tr('Hold to record');
    tr('Press and hold');
    tr('Release to send');
    tr('Release to stop');
    tr('Speak your question');
    tr('Tell me what you need');

    // Response indicators
    tr('Got it');
    tr('Understood');
    tr('Received');
    tr('Understanding...');
    tr('Analyzing...');
    tr('Thinking...');
    tr('Searching...');
    tr('Looking...');
    tr('Found results');
    tr('Results found');
    tr('Here\'s what I found');
    tr('I found this');
    tr('Check this out');
    tr('Here you go');

    // Permissions
    tr('Microphone permission required');
    tr('Permission needed');
    tr('Access required');
    tr('Grant permission');
    tr('Allow access');
    tr('Give permission');
    tr('Permission denied');
    tr('Access denied');
    tr('Not allowed');
    tr('Please check settings');
    tr('Check app settings');
    tr('Go to settings');
    tr('Enable in settings');

    // Help text
    tr('Speak clearly');
    tr('Speak loud');
    tr('Clear speech');
    tr('Be specific');
    tr('Be clear');
    tr('Use short sentences');
    tr('Keep it short');
    tr('Brief sentences');
    tr('Avoid background noise');
    tr('Quiet environment');
    tr('Reduce noise');
    tr('Find quiet place');

    // Common voice commands
    tr('Show me');
    tr('Display');
    tr('Tell me about');
    tr('Explain');
    tr('What is');
    tr('Define');
    tr('How to');
    tr('Guide me');
    tr('Where can I find');
    tr('Locate');
    tr('Help with');
    tr('Assist with');
    tr('Find');
    tr('Search');

    // Results
    tr('Results');
    tr('Findings');
    tr('Information');
    tr('No results found');
    tr('Nothing found');
    tr('No matches');
    tr('Try different words');
    tr('Use different terms');
    tr('Rephrase');
    tr('More options');
    tr('Additional options');
    tr('Other choices');
    tr('View details');
    tr('See details');
    tr('More info');
    tr('Learn more');

    // Feedback
    tr('Was this helpful?');
    tr('Did this help?');
    tr('Helpful?');
    tr('Yes');
    tr('No');
    tr('Maybe');
    tr('Report issue');
    tr('Report problem');
    tr('Send feedback');
    tr('Give feedback');
    tr('Share feedback');
    tr('Rate response');

    // Session management
    tr('New session');
    tr('Start new');
    tr('Begin new');
    tr('End session');
    tr('Close session');
    tr('Session ended');
    tr('Session closed');
    tr('Session complete');
    tr('Resume');
    tr('Continue session');
    tr('Restart');
    tr('Pause');
    tr('Pause session');
    tr('Hold');

    // Voice quality
    tr('Good quality');
    tr('Clear audio');
    tr('Poor quality');
    tr('Unclear audio');
    tr('Too quiet');
    tr('Too loud');
    tr('Adjust volume');
    tr('Speak louder');
    tr('Speak softer');

    // Instructions
    tr('Instructions');
    tr('How to use');
    tr('Guide');
    tr('Help');
    tr('Tips');
    tr('Tutorial');
    tr('Learn');

    // States
    tr('Online');
    tr('Offline');
    tr('Connected');
    tr('Disconnected');
    tr('Available');
    tr('Unavailable');
    tr('Busy');

    debugPrint('✅ Voice Assistant Screen: All translations preloaded');
  }

  Future<void> _initializeServices() async {
    try {
      _voiceService = VoiceService();

      // Qwen/OpenAI-compatible backend config is read from dart-defines:
      // --dart-define=QWEN_API_BASE_URL=https://your-host/v1
      // --dart-define=QWEN_MODEL=Qwen/Qwen2.5-7B-Instruct
      // Optional auth: --dart-define=QWEN_API_KEY=xxx
      final apiKey = ApiKeys.gemini;

      _qaService = AgriculturalQAService(apiKey: apiKey);

      _assistantManager = VoiceAssistantManager(
        voiceService: _voiceService,
        qaService: _qaService,
        context: context,
      );

      final initialized = await _assistantManager.initialize();

      if (mounted) {
        setState(() {
          _isInitialized = initialized;
          if (!initialized) {
            _error = tr('Failed to initialize voice services');
          }
        });

        if (initialized) {
          // Auto-start voice assistant
          await _assistantManager.activate();
          await _assistantManager.startListening();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '${tr('Error')}: $e';
        });
      }
    }
  }

  @override
  void dispose() {
    _assistantManager.deactivate();
    _assistantManager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('Voice Assistant'))),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                _error!,
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () {
                  setState(() {
                    _error = null;
                    _isInitialized = false;
                  });
                  _initializeServices();
                },
                icon: const Icon(Icons.refresh),
                label: Text(tr('Retry')),
              ),
            ],
          ),
        ),
      );
    }

    if (!_isInitialized) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('Voice Assistant'))),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(tr('Initializing voice services...')),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: AnimatedBuilder(
        animation: _assistantManager,
        builder: (context, child) {
          return VoiceAssistantOverlay(
            isListening: _assistantManager.isListening,
            isProcessing: _assistantManager.isProcessing,
            transcribedText: _assistantManager.transcribedText,
            aiResponse: _assistantManager.aiResponse,
            onMicrophoneTap: () => _assistantManager.toggleListening(),
            onClose: () => Navigator.pop(context),
            suggestedActions: _assistantManager.aiResponse == null
                ? [
                    tr('🌾 Crop Advisory'),
                    tr('🛒 Agricultural Stores'),
                    tr('☀️ Weather Intelligence'),
                    tr('📊 Market Prices'),
                    tr('💰 Finance & Insurance'),
                    tr('🎓 Govt Schemes'),
                  ]
                : null,
          );
        },
      ),
    );
  }
}
