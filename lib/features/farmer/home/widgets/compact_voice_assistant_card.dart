/// Compact Voice Assistant Card with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This widget uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Bottom card design similar to Google Assistant.
/// Shows conversation history in a scrollable compact card with conversational mode support.
library;

import 'package:flutter/material.dart';
import 'dart:math' as math;
import '/services/translation/translation_mixin.dart';

/// Compact Voice Assistant Card
/// Bottom card design similar to Google Assistant
/// Shows conversation history in a scrollable compact card
/// Supports conversational mode with automatic mic reactivation
class CompactVoiceAssistantCard extends StatefulWidget {
  final bool isListening;
  final bool isProcessing;
  final bool isSpeaking;
  final bool isConversationalMode;
  final String? transcribedText;
  final String? aiResponse;
  final String? partialText; // NEW: Partial speech recognition text
  final String? languageCode; // NEW: Current language code
  final String? languageName; // NEW: Current language name
  final VoidCallback onMicrophoneTap;
  final VoidCallback? onClose;
  final VoidCallback? onStopConversation;
  final List<Map<String, dynamic>> conversationHistory;

  const CompactVoiceAssistantCard({
    super.key,
    required this.isListening,
    required this.isProcessing,
    this.isSpeaking = false,
    this.isConversationalMode = false,
    this.transcribedText,
    this.aiResponse,
    this.partialText,
    this.languageCode,
    this.languageName,
    required this.onMicrophoneTap,
    this.onClose,
    this.onStopConversation,
    this.conversationHistory = const [],
  });

  @override
  State<CompactVoiceAssistantCard> createState() =>
      _CompactVoiceAssistantCardState();
}

class _CompactVoiceAssistantCardState extends State<CompactVoiceAssistantCard>
    with TickerProviderStateMixin, TranslationMixin {
  late AnimationController _slideController;
  late AnimationController _pulseController;
  late AnimationController _waveController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  final ScrollController _scrollController = ScrollController();

  // Gemini colors
  final List<Color> _geminiColors = [
    const Color(0xFF4285F4), // Blue
    const Color(0xFFDB4437), // Red
    const Color(0xFFF4B400), // Yellow
    const Color(0xFF0F9D58), // Green
  ];

  // Language display names
  static const Map<String, String> _languageDisplayNames = {
    'en': 'English',
    'hi': 'हिंदी',
    'kn': 'ಕನ್ನಡ',
    'te': 'తెలుగు',
    'ta': 'தமிழ்',
  };

  @override
  void initState() {
    super.initState();

    // Preload translations
    preloadTranslations([
      'Hi, how can I help?',
      'Tap the mic to ask a question',
      'Processing your request...',
      '🌾 Crop Advisory',
      '☀️ Weather Today',
      '💰 Market Prices',
      'Speaking...',
      'Listening...',
      'Processing...',
      'Voice Active',
      'AI Capable',
    ]);

    // Slide up animation
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    // Pulse animation for microphone
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    // Wave animation for listening
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _slideController.forward();

    // Auto-scroll to bottom when conversation updates
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom();
    });
  }

  @override
  void didUpdateWidget(CompactVoiceAssistantCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.conversationHistory.length !=
        oldWidget.conversationHistory.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToBottom();
      });
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    _pulseController.dispose();
    _waveController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final cardHeight =
        screenHeight *
        0.7; // 70% of screen height for better conversation viewing

    return Stack(
      children: [
        // Dimmed background
        FadeTransition(
          opacity: _fadeAnimation,
          child: GestureDetector(
            onTap: widget.onClose,
            child: Container(color: Colors.black.withValues(alpha: 0.5)),
          ),
        ),

        // Bottom card
        Align(
          alignment: Alignment.bottomCenter,
          child: SlideTransition(
            position: _slideAnimation,
            child: Container(
              height: cardHeight,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 20,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Header with Gemini dots and close button
                  _buildHeader(),

                  // Divider
                  const Divider(height: 1),

                  // Conversation area (scrollable)
                  Expanded(child: _buildConversationArea()),

                  // Suggestion chips
                  if (widget.conversationHistory.isEmpty)
                    _buildSuggestionChips(),

                  // Bottom control bar
                  _buildBottomBar(),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          // Animated sparkle icon (like home dashboard)
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Transform.rotate(
                angle: _pulseController.value * 2 * math.pi,
                child: Icon(
                  Icons.auto_awesome,
                  size: 20,
                  color: Color.lerp(
                    const Color(0xFF4285F4), // Blue
                    const Color(0xFFEA4335), // Red
                    _pulseController.value,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          // AgroAI text with gradient (Gemini-style, like home dashboard)
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [
                Color(0xFF4285F4), // Blue (like Gemini)
                Color(0xFF34A853), // Green
                Color(0xFF4285F4), // Blue
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(bounds),
            child: const Text(
              'AgroAI',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const Spacer(),
          // Close button
          IconButton(
            onPressed: widget.onClose,
            icon: const Icon(Icons.close, color: Color(0xFF5F6368)),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationArea() {
    // Show animated sparkle logo when AI starts responding (processing state)
    if (widget.isProcessing && widget.conversationHistory.isEmpty) {
      return Center(child: _buildAnimatedSparkleIntro());
    }

    if (widget.conversationHistory.isEmpty && widget.transcribedText == null) {
      // Show welcome message
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.mic, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              tr('Hi, how can I help?'),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w500,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr('Tap the mic to ask a question'),
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(), // Smooth iOS-style bounce
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount:
          widget.conversationHistory.length +
          (widget.transcribedText != null ? 1 : 0),
      itemBuilder: (context, index) {
        if (index < widget.conversationHistory.length) {
          final message = widget.conversationHistory[index];
          return _buildMessageBubble(
            message['text'] as String,
            message['isUser'] as bool,
          );
        } else {
          // Current transcribed text
          return _buildMessageBubble(widget.transcribedText!, true);
        }
      },
    );
  }

  Widget _buildAnimatedSparkleIntro() {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final scale = 1.0 + (_pulseController.value * 0.3);
        final rotation = _pulseController.value * 2 * math.pi;
        final opacity =
            (math.sin(_pulseController.value * math.pi) * 0.3) + 0.7;

        return Opacity(
          opacity: opacity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Animated sparkle logo
              Transform.scale(
                scale: scale,
                child: Transform.rotate(
                  angle: rotation,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _geminiColors,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: _geminiColors[0].withValues(alpha: 0.3),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Text('✨', style: TextStyle(fontSize: 40)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // AgroAI text with gradient
              ShaderMask(
                shaderCallback: (bounds) => LinearGradient(
                  colors: _geminiColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ).createShader(bounds),
                child: const Text(
                  'AgroAI',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                tr('Processing your request...'),
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMessageBubble(String text, bool isUser) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isUser ? const Color(0xFF4285F4) : Colors.grey[200],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 15,
            color: isUser ? Colors.white : const Color(0xFF1F1F1F),
            height: 1.4,
          ),
        ),
      ),
    );
  }

  Widget _buildSuggestionChips() {
    final suggestions = [
      tr('🌾 Crop Advisory'),
      tr('☀️ Weather Today'),
      tr('💰 Market Prices'),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: suggestions.map((suggestion) {
          return ActionChip(
            label: Text(suggestion),
            backgroundColor: Colors.grey[100],
            side: BorderSide(color: Colors.grey[300]!),
            onPressed: () {
              // Handle suggestion tap
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBottomBar() {
    return AnimatedBuilder(
      animation: _waveController,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: const [
                Color(0xFF4285F4), // Blue
                Color(0xFFE91E63), // Pink
                Color(0xFF9C27B0), // Purple
              ],
              begin: Alignment(-1.0 + _waveController.value * 2, -1.0),
              end: Alignment(1.0 + _waveController.value * 2, 1.0),
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          padding: const EdgeInsets.all(2), // Gradient border thickness
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                // Animated sparkle icon (like home dashboard)
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    return Transform.rotate(
                      angle: _pulseController.value * 2 * math.pi,
                      child: Icon(
                        Icons.auto_awesome,
                        size: 20,
                        color: Color.lerp(
                          const Color(0xFF4285F4), // Blue
                          const Color(0xFFEA4335), // Red
                          _pulseController.value,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                // AgroAI text with gradient (matching home dashboard)
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [
                      Color(0xFF4285F4), // Blue
                      Color(0xFF34A853), // Green
                      Color(0xFF4285F4), // Blue
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ).createShader(bounds),
                  child: Text(
                    widget.isSpeaking
                        ? tr('Speaking...')
                        : widget.isListening
                        ? (widget.partialText != null &&
                                  widget.partialText!.isNotEmpty)
                              ? '"${widget.partialText!.length > 25 ? '${widget.partialText!.substring(0, 25)}...' : widget.partialText}"'
                              : tr('Listening...')
                        : widget.isProcessing
                        ? tr('Processing...')
                        : 'AgroAI',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Spacer(),
                // Language indicator when listening (for non-English)
                if (widget.isListening &&
                    widget.languageCode != null &&
                    widget.languageCode != 'en')
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    margin: const EdgeInsets.only(right: 8),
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
                          size: 12,
                          color: Color(0xFF4285F4),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _languageDisplayNames[widget.languageCode] ??
                              widget.languageName ??
                              '',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF4285F4),
                          ),
                        ),
                      ],
                    ),
                  ),
                // Conversational Mode indicator (when active)
                if (widget.isConversationalMode &&
                    !widget.isListening &&
                    !widget.isProcessing &&
                    !widget.isSpeaking)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.green.withValues(alpha: 0.3),
                        width: 1,
                      ),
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
                            fontSize: 12,
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                // AI Capable badge (if not in any active state)
                if (!widget.isListening &&
                    !widget.isProcessing &&
                    !widget.isSpeaking &&
                    !widget.isConversationalMode)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      tr('AI Capable'),
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF5F6368),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                // Waveform indicator (when listening)
                if (widget.isListening) _buildWaveform(),
                // Speaking indicator (when AI is speaking)
                if (widget.isSpeaking) _buildSpeakingIndicator(),
                const SizedBox(width: 12),
                // Mic button (Green like original)
                _buildMicButton(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWaveform() {
    return AnimatedBuilder(
      animation: _waveController,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(4, (index) {
            final height =
                4.0 +
                (math.sin(_waveController.value * 2 * math.pi + index * 0.5) *
                    12);
            return Container(
              width: 3,
              height: height.clamp(4.0, 16.0),
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF4285F4),
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildSpeakingIndicator() {
    return AnimatedBuilder(
      animation: _waveController,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(4, (index) {
            final height =
                6.0 +
                (math.sin(_waveController.value * 2 * math.pi + index * 0.7) *
                    10);
            return Container(
              width: 3,
              height: height.clamp(6.0, 14.0),
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: Colors.green.shade600,
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildMicButton() {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseController, _waveController]),
      builder: (context, child) {
        final scale = widget.isListening || widget.isSpeaking
            ? 1.0 + (_pulseController.value * 0.1)
            : 1.0;

        // Show stop icon when in conversational mode
        final IconData iconData =
            widget.isConversationalMode &&
                (widget.isListening || widget.isSpeaking)
            ? Icons.stop_rounded
            : Icons.mic;

        return Transform.scale(
          scale: scale,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: widget.isSpeaking
                    ? const [
                        Color(0xFF34A853), // Green for speaking
                        Color(0xFF0F9D58),
                      ]
                    : const [
                        Color(0xFF4285F4), // Blue
                        Color(0xFFE91E63), // Pink
                        Color(0xFF9C27B0), // Purple
                      ],
                begin: Alignment(-1.0 + _waveController.value * 2, -1.0),
                end: Alignment(1.0 + _waveController.value * 2, 1.0),
              ),
              boxShadow: widget.isListening || widget.isSpeaking
                  ? [
                      BoxShadow(
                        color: Color.lerp(
                          const Color(0xFF4285F4),
                          widget.isSpeaking
                              ? const Color(0xFF34A853)
                              : const Color(0xFFE91E63),
                          _waveController.value,
                        )!.withValues(alpha: 0.4),
                        blurRadius: 16,
                        spreadRadius: 4,
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap:
                    widget.isConversationalMode &&
                        widget.onStopConversation != null
                    ? widget.onStopConversation
                    : widget.onMicrophoneTap,
                customBorder: const CircleBorder(),
                child: Center(
                  child: Icon(iconData, color: Colors.white, size: 24),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
