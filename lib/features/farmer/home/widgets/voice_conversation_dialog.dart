/// Voice Conversation Dialog Widget
///
/// Three-tier Translation System:
/// 1. Google Translation API (Primary) - Real-time translations via Google Cloud
/// 2. Azure Translation API (Fallback) - Microsoft Azure backup translation
/// 3. Offline Static Translations (Tertiary) - Local fallback for network issues
///
/// Supports: Kannada, Telugu, Tamil, Hindi, English
/// Uses TranslationMixin for automatic tr() method access
library;

import 'package:flutter/material.dart';
import '../../../../config/api_keys.dart';
import 'dart:developer' as developer;
import '../../chatbot/services/voice_service.dart';
import '../../chatbot/services/agricultural_qa_service.dart';
import '/services/translation/translation_mixin.dart';

/// Voice Conversation Dialog
/// A friendly, humanized voice assistant for farmers
/// Appears as an overlay when user taps microphone icon
class VoiceConversationDialog extends StatefulWidget {
  const VoiceConversationDialog({super.key});

  @override
  State<VoiceConversationDialog> createState() =>
      _VoiceConversationDialogState();
}

class _VoiceConversationDialogState extends State<VoiceConversationDialog>
    with TickerProviderStateMixin, TranslationMixin {
  late VoiceService _voiceService;
  late AgriculturalQAService _qaService;
  late AnimationController _waveController;
  late AnimationController _pulseController;

  bool _isInitialized = false;
  bool _isListening = false;
  bool _isProcessing = false;
  bool _isSpeaking = false;
  String _currentText = '';
  final List<ConversationMessage> _messages = [];

  // For natural conversation
  int _conversationTurn = 0;

  @override
  void initState() {
    super.initState();

    // Preload translations
    preloadTranslations([
      'Unable to initialize voice services. Please check microphone permissions.',
      'Hello! I\'m your Agro AI assistant. I can help you with all your farming needs. How can I assist you today?',
      'Great question!',
      'Would you like to know more?',
      'Excellent questions! Anything else?',
      'Agro AI Assistant',
      'Listening...',
      'Thinking...',
      'Speaking...',
      'Ready to help',
      'Initializing...',
      'Stop',
      'Speak',
      'Close',
    ]);

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _initializeServices();
  }

  @override
  void dispose() {
    _waveController.dispose();
    _pulseController.dispose();
    _voiceService.stopListening();
    _voiceService.stopSpeaking();
    super.dispose();
  }

  Future<void> _initializeServices() async {
    _voiceService = VoiceService();

    final apiKey = ApiKeys.gemini;
    _qaService = AgriculturalQAService(apiKey: apiKey);

    final initialized = await _voiceService.initialize();

    if (mounted) {
      setState(() {
        _isInitialized = initialized;
      });

      if (initialized) {
        _greetUser();
      } else {
        _showError(
          tr(
            'Unable to initialize voice services. Please check microphone permissions.',
          ),
        );
      }
    }
  }

  Future<void> _greetUser() async {
    final locale = Localizations.localeOf(context);
    final greeting = tr(
      'Hello! I\'m your Agro AI assistant. I can help you with all your farming needs. How can I assist you today?',
    );

    setState(() {
      _messages.add(
        ConversationMessage(
          text: greeting,
          isUser: false,
          timestamp: DateTime.now(),
        ),
      );
      _isSpeaking = true;
    });

    await _voiceService.speak(greeting, language: locale.languageCode);

    if (mounted) {
      setState(() {
        _isSpeaking = false;
      });

      // Auto-start listening after greeting
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted && !_isListening) {
        _startListening();
      }
    }
  }

  Future<void> _startListening() async {
    if (!_isInitialized || _isListening) return;

    setState(() {
      _isListening = true;
      _currentText = '';
    });

    final locale = Localizations.localeOf(context);
    await _voiceService.startListening(
      onResult: (text) {
        setState(() {
          _currentText = text;
        });
      },
      locale: '${locale.languageCode}-IN',
    );

    // Auto-stop after 5 seconds of listening
    await Future.delayed(const Duration(seconds: 5));
    if (mounted && _isListening) {
      _stopListening();
    }
  }

  Future<void> _stopListening() async {
    if (!_isListening) return;

    await _voiceService.stopListening();

    setState(() {
      _isListening = false;
    });

    if (_currentText.trim().isNotEmpty) {
      _processUserInput(_currentText);
    }
  }

  Future<void> _processUserInput(String text) async {
    setState(() {
      _messages.add(
        ConversationMessage(
          text: text,
          isUser: true,
          timestamp: DateTime.now(),
        ),
      );
      _isProcessing = true;
      _conversationTurn++;
    });

    try {
      final locale = Localizations.localeOf(context);

      // Get AI response with agricultural context
      final response = await _qaService.getAnswer(
        text,
        userLanguage: locale.languageCode,
      );

      if (mounted) {
        // Add friendly conversational elements
        String friendlyResponse = _makeFriendly(response, locale.languageCode);

        setState(() {
          _messages.add(
            ConversationMessage(
              text: friendlyResponse,
              isUser: false,
              timestamp: DateTime.now(),
            ),
          );
          _isProcessing = false;
          _isSpeaking = true;
        });

        // Speak the response
        await _voiceService.speak(
          friendlyResponse,
          language: locale.languageCode,
        );

        if (mounted) {
          setState(() {
            _isSpeaking = false;
          });

          // Auto-start listening for follow-up question
          await Future.delayed(const Duration(milliseconds: 800));
          if (mounted && !_isListening && _conversationTurn < 10) {
            _startListening();
          }
        }
      }
    } catch (e) {
      developer.log('Error processing input: $e');
      _showError('Sorry, I had trouble processing that. Please try again.');
    }
  }

  String _makeFriendly(String response, String languageCode) {
    // Add conversational elements based on conversation turn
    if (_conversationTurn == 1) {
      // First response - be welcoming
      return '${tr('Great question!')} $response\n\n${tr('Would you like to know more?')}';
    } else if (_conversationTurn > 5) {
      // After 5 turns - acknowledge good conversation
      return '$response\n\n${tr('Excellent questions! Anything else?')}';
    }

    return response;
  }

  void _showError(String error) {
    setState(() {
      _messages.add(
        ConversationMessage(
          text: error,
          isUser: false,
          timestamp: DateTime.now(),
          isError: true,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 600),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [const Color(0xFF1E1E1E), const Color(0xFF2D2D2D)]
                : [Colors.white, const Color(0xFFF8F9FA)],
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: cs.primary.withValues(alpha: 0.15),
              blurRadius: 30,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            _buildHeader(cs, isDark),

            // Conversation messages
            Expanded(child: _buildConversation(cs, isDark)),

            // Voice status indicator
            _buildVoiceStatus(cs, isDark),

            // Controls
            _buildControls(cs),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ColorScheme cs, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            cs.primary.withValues(alpha: 0.1),
            cs.secondary.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Row(
        children: [
          // Agro AI Logo
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4285F4), Color(0xFF34A853)],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4285F4).withValues(alpha: 0.3),
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Icon(Icons.eco_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Agro AI Assistant'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: cs.onSurface,
                  ),
                ),
                Text(
                  _isListening
                      ? tr('Listening...')
                      : _isProcessing
                      ? tr('Thinking...')
                      : _isSpeaking
                      ? tr('Speaking...')
                      : tr('Ready to help'),
                  style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(Icons.close_rounded, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildConversation(ColorScheme cs, bool isDark) {
    if (_messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.mic_rounded,
              size: 64,
              color: cs.primary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              tr('Initializing...'),
              style: TextStyle(fontSize: 16, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];
        return _buildMessageBubble(message, cs, isDark);
      },
    );
  }

  Widget _buildMessageBubble(
    ConversationMessage message,
    ColorScheme cs,
    bool isDark,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: message.isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: message.isError
                      ? [Colors.red.shade400, Colors.red.shade600]
                      : [const Color(0xFF4285F4), const Color(0xFF34A853)],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                message.isError ? Icons.error_outline : Icons.eco_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: message.isUser
                    ? cs.primary.withValues(alpha: 0.2)
                    : message.isError
                    ? Colors.red.withValues(alpha: 0.1)
                    : cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(18),
                border: message.isError
                    ? Border.all(color: Colors.red.shade300)
                    : null,
              ),
              child: Text(
                message.text,
                style: TextStyle(
                  fontSize: 15,
                  color: message.isError ? Colors.red.shade700 : cs.onSurface,
                  height: 1.4,
                ),
              ),
            ),
          ),
          if (message.isUser) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: cs.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVoiceStatus(ColorScheme cs, bool isDark) {
    if (!_isListening && !_isProcessing && !_isSpeaking) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      child: Column(
        children: [
          if (_isListening) ...[
            // Animated sound waves
            AnimatedBuilder(
              animation: _waveController,
              builder: (context, child) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final delay = index * 0.2;
                    final height =
                        40 *
                        (0.3 + 0.7 * (((_waveController.value + delay) % 1.0)));
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: 4,
                      height: height,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF4285F4), Color(0xFF34A853)],
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    );
                  }),
                );
              },
            ),
            const SizedBox(height: 12),
            Text(
              _currentText.isEmpty ? tr('Listening...') : _currentText,
              style: TextStyle(
                fontSize: 14,
                color: cs.onSurfaceVariant,
                fontStyle: _currentText.isEmpty
                    ? FontStyle.italic
                    : FontStyle.normal,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          if (_isProcessing)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(cs.primary),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  tr('Thinking...'),
                  style: TextStyle(
                    fontSize: 14,
                    color: cs.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          if (_isSpeaking)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.volume_up_rounded, color: cs.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  tr('Speaking...'),
                  style: TextStyle(
                    fontSize: 14,
                    color: cs.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildControls(ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Listen button
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              final scale = 1.0 + (_pulseController.value * 0.1);
              return Transform.scale(
                scale: _isListening ? scale : 1.0,
                child: _buildControlButton(
                  icon: _isListening
                      ? Icons.mic_rounded
                      : Icons.mic_none_rounded,
                  label: _isListening ? tr('Stop') : tr('Speak'),
                  gradient: [const Color(0xFFEA4335), const Color(0xFFFBBC04)],
                  onTap: _isListening ? _stopListening : _startListening,
                  enabled: _isInitialized && !_isProcessing && !_isSpeaking,
                ),
              );
            },
          ),

          // Close button
          _buildControlButton(
            icon: Icons.close_rounded,
            label: tr('Close'),
            gradient: [cs.surfaceContainerHighest, cs.surfaceContainerHigh],
            onTap: () => Navigator.of(context).pop(),
            enabled: true,
            useGradient: false,
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required List<Color> gradient,
    required VoidCallback onTap,
    required bool enabled,
    bool useGradient = true,
  }) {
    final cs = Theme.of(context).colorScheme;

    return Opacity(
      opacity: enabled ? 1.0 : 0.5,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: BoxDecoration(
            gradient: useGradient ? LinearGradient(colors: gradient) : null,
            color: useGradient ? null : gradient.first,
            borderRadius: BorderRadius.circular(16),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: gradient.first.withValues(alpha: 0.3),
                      blurRadius: 12,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: useGradient ? Colors.white : cs.onSurface,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: useGradient ? Colors.white : cs.onSurface,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ConversationMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool isError;

  ConversationMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.isError = false,
  });
}
