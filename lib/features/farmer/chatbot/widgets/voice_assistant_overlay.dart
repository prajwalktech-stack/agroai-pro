import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../../../services/translation/translation_mixin.dart';

/// Google Gemini-style Voice Assistant Overlay
/// Shows at bottom with floating design like in the screenshot
class VoiceAssistantOverlay extends StatefulWidget {
  final bool isListening;
  final bool isProcessing;
  final String? transcribedText;
  final String? aiResponse;
  final VoidCallback onMicrophoneTap;
  final VoidCallback? onClose;
  final List<String>? suggestedActions;

  const VoiceAssistantOverlay({
    super.key,
    required this.isListening,
    required this.isProcessing,
    this.transcribedText,
    this.aiResponse,
    required this.onMicrophoneTap,
    this.onClose,
    this.suggestedActions,
  });

  @override
  State<VoiceAssistantOverlay> createState() => _VoiceAssistantOverlayState();
}

class _VoiceAssistantOverlayState extends State<VoiceAssistantOverlay>
    with TickerProviderStateMixin, TranslationMixin {
  late AnimationController _pulseController;
  late AnimationController _waveController;
  late AnimationController _colorController;
  late Animation<double> _pulseAnimation;

  // Gemini colors for dynamic animation
  final List<Color> _geminiColors = [
    const Color(0xFF4285F4), // Blue
    const Color(0xFFDB4437), // Red
    const Color(0xFFF4B400), // Yellow
    const Color(0xFF0F9D58), // Green
  ];

  @override
  void initState() {
    super.initState();

    // Preload translations
    preloadTranslations([
      'AgroAI',
      'Agro AI',
      'Listening...',
      'Processing...',
      '🌾 Ask me anything about farming',
      '💧 "How much water for rice crops?"',
      '🐛 "How to control pests naturally?"',
      '🌱 "Best fertilizer for wheat?"',
      '☀️ "When to plant monsoon crops?"',
    ]);

    // Pulse animation for microphone
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.9, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Wave animation for listening state
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    // Color animation for dynamic Gemini-style colors
    _colorController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _waveController.dispose();
    _colorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            (isDark ? Colors.black : Colors.white).withValues(alpha: 0.3),
            (isDark ? Colors.black : Colors.white).withValues(alpha: 0.7),
            isDark ? Colors.black : Colors.white,
          ],
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            // Top header with animated AgroAI logo
            _buildTopHeader(theme),

            // Response area (if AI responded)
            if (widget.aiResponse != null) ...[
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: _buildResponseCard(theme, isDark),
                ),
              ),
            ] else if (widget.transcribedText != null) ...[
              // Transcribed text
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Center(child: _buildTranscriptionCard(theme, isDark)),
                ),
              ),
            ] else if (widget.isListening) ...[
              // Listening indicator - now scrollable to prevent overflow
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: _buildListeningIndicator(theme)),
                ),
              ),
            ] else ...[
              // Default spacer when idle
              const Spacer(),
            ],

            // Suggested actions (if any)
            if (widget.suggestedActions != null &&
                widget.suggestedActions!.isNotEmpty)
              _buildSuggestedActions(theme),

            const SizedBox(height: 16),

            // Bottom control bar (like Google Assistant)
            _buildBottomBar(theme, isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          // Animated AgroAI logo with Gemini-style colors
          AnimatedBuilder(
            animation: _colorController,
            builder: (context, child) {
              // Calculate color index based on animation
              final colorIndex =
                  (_colorController.value * _geminiColors.length).floor() %
                  _geminiColors.length;
              final nextColorIndex = (colorIndex + 1) % _geminiColors.length;
              final colorProgress =
                  (_colorController.value * _geminiColors.length) - colorIndex;

              final currentColor = Color.lerp(
                _geminiColors[colorIndex],
                _geminiColors[nextColorIndex],
                colorProgress,
              )!;

              return Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF0F9D58), // Green
                      const Color(0xFF4285F4), // Blue
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: currentColor.withValues(alpha: 0.4),
                      blurRadius: 15,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: Colors.white,
                  size: 24,
                ),
              );
            },
          ),
          const SizedBox(width: 12),
          // AgroAI text with gradient
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [
                Color(0xFF0F9D58), // Green
                Color(0xFF4285F4), // Blue
              ],
            ).createShader(bounds),
            child: Text(
              tr('AgroAI'),
              style: theme.textTheme.headlineSmall?.copyWith(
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
            icon: Icon(
              Icons.close,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResponseCard(ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User question
          if (widget.transcribedText != null) ...[
            Row(
              children: [
                Icon(Icons.person, color: theme.colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.transcribedText!,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Divider(color: theme.colorScheme.outlineVariant),
            const SizedBox(height: 16),
          ],

          // AI response
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Agro AI icon with gradient
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      theme.colorScheme.primary,
                      theme.colorScheme.secondary,
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.eco, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Agro AI'),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.aiResponse!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.6,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTranscriptionCard(ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.hearing, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              widget.transcribedText!,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListeningIndicator(ThemeData theme) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Animated AgroAI logo with pulsing effect - Fixed Green-Blue Gradient
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _pulseAnimation.value,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF0F9D58), // Green
                      Color(0xFF4285F4), // Blue
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F9D58).withValues(alpha: 0.4),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                    BoxShadow(
                      color: const Color(0xFF4285F4).withValues(alpha: 0.3),
                      blurRadius: 25,
                      spreadRadius: 3,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: Colors.white,
                  size: 40,
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 24),

        // Animated waves
        SizedBox(
          height: 100,
          child: AnimatedBuilder(
            animation: _waveController,
            builder: (context, child) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: List.generate(5, (index) {
                  final delay = index * 0.1;
                  final waveHeight =
                      math.sin(
                            (_waveController.value * 2 * math.pi) +
                                (delay * 2 * math.pi),
                          ) *
                          30 +
                      40;

                  // Each wave bar gets a different Gemini color
                  final barColor = _geminiColors[index % _geminiColors.length];

                  return Container(
                    width: 8,
                    height: waveHeight,
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [barColor.withValues(alpha: 0.5), barColor],
                      ),
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: [
                        BoxShadow(
                          color: barColor.withValues(alpha: 0.3),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  );
                }),
              );
            },
          ),
        ),
        const SizedBox(height: 20),

        // "Listening..." text with fixed Green-Blue gradient
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [
              Color(0xFF0F9D58), // Green
              Color(0xFF4285F4), // Blue
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ).createShader(bounds),
          child: Text(
            tr('Listening...'),
            style: theme.textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 22,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          tr('🌾 Ask me anything about farming'),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        // Helpful prompt examples with emojis
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            children: [
              Text(
                tr('💧 "How much water for rice crops?"'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                  fontSize: 11,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                tr('🐛 "How to control pests naturally?"'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                  fontSize: 11,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                tr('🌱 "Best fertilizer for wheat?"'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                  fontSize: 11,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                tr('☀️ "When to plant monsoon crops?"'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                  fontSize: 11,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSuggestedActions(ThemeData theme) {
    return SizedBox(
      height: 42,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: widget.suggestedActions!.length,
        itemBuilder: (context, index) {
          final action = widget.suggestedActions![index];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              avatar: _getActionIcon(action),
              label: Text(
                _getActionLabel(action),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              side: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.2),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              onPressed: () => _handleAction(context, action),
            ),
          );
        },
      ),
    );
  }

  Widget? _getActionIcon(String action) {
    // Extract emoji from action text
    if (action.startsWith('🌾')) {
      return null; // Emoji is already in the text
    }
    return null;
  }

  String _getActionLabel(String action) {
    // Return the full text with emoji
    return action;
  }

  void _handleAction(BuildContext context, String action) {
    // Close the voice assistant
    if (widget.onClose != null) {
      widget.onClose!();
    }

    // Navigate based on action
    if (action.contains('Crop Advisory') || action.contains('🌾')) {
      // Navigate to crop detection/advisory
      Navigator.pushNamed(context, '/plantix');
    } else if (action.contains('Agricultural Stores') ||
        action.contains('🛒')) {
      // Navigate to agricultural marketplace
      Navigator.pushNamed(context, '/agricultural-stores');
    } else if (action.contains('Weather') || action.contains('☀️')) {
      // Navigate to weather intelligence
      Navigator.pushNamed(context, '/weather');
    } else if (action.contains('Market Prices') || action.contains('📊')) {
      // Navigate to marketplace
      Navigator.pushNamed(context, '/marketplace');
    } else if (action.contains('Finance') || action.contains('💰')) {
      // Navigate to finance & insurance
      Navigator.pushNamed(context, '/finance');
    } else if (action.contains('Govt Schemes') || action.contains('🎓')) {
      // Navigate to government schemes
      Navigator.pushNamed(context, '/govt-schemes');
    }
  }

  Widget _buildBottomBar(ThemeData theme, bool isDark) {
    return AnimatedBuilder(
      animation: _colorController,
      builder: (context, child) {
        // Calculate current color index based on animation
        final colorProgress = _colorController.value * _geminiColors.length;
        final colorIndex = colorProgress.floor() % _geminiColors.length;
        final nextColorIndex = (colorIndex + 1) % _geminiColors.length;
        final colorLerp = colorProgress - colorProgress.floor();

        final currentColor = Color.lerp(
          _geminiColors[colorIndex],
          _geminiColors[nextColorIndex],
          colorLerp,
        )!;

        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: currentColor, width: 2),
            boxShadow: [
              BoxShadow(
                color: currentColor.withValues(alpha: 0.3),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              // AgroAI Logo/Icon with animated colors
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      currentColor,
                      _geminiColors[(colorIndex + 1) % _geminiColors.length],
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: Colors.white,
                  size: 20,
                ),
              ),

              const SizedBox(width: 12),

              // Text prompt area with animated gradient
              Expanded(
                child: widget.isListening || widget.isProcessing
                    ? Text(
                        widget.isListening
                            ? tr('Listening...')
                            : tr('Processing...'),
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      )
                    : ShaderMask(
                        shaderCallback: (bounds) => LinearGradient(
                          colors: [
                            currentColor,
                            _geminiColors[(colorIndex + 2) %
                                _geminiColors.length],
                            currentColor,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ).createShader(bounds),
                        child: Text(
                          tr('AgroAI'),
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
              ),

              const SizedBox(width: 8),

              // Microphone button with animated gradient
              AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: widget.isListening ? _pulseAnimation.value : 1.0,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: widget.isListening
                              ? [
                                  currentColor,
                                  _geminiColors[(colorIndex + 1) %
                                      _geminiColors.length],
                                ]
                              : [
                                  const Color(0xFF34A853),
                                  const Color(0xFF0F9D58),
                                ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: widget.isListening
                            ? [
                                BoxShadow(
                                  color: currentColor.withValues(alpha: 0.5),
                                  blurRadius: 16,
                                  spreadRadius: 2,
                                ),
                              ]
                            : null,
                      ),
                      child: IconButton(
                        icon: Icon(
                          widget.isListening ? Icons.mic : Icons.mic_none,
                          color: Colors.white,
                        ),
                        onPressed: widget.onMicrophoneTap,
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(width: 4),

              // Sound waves button with animated colors
              IconButton(
                icon: Icon(Icons.graphic_eq, color: currentColor),
                onPressed: () {},
              ),
            ],
          ),
        );
      },
    );
  }
}
