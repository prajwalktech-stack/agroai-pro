import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/gemini_service.dart';
import '../services/voice_service.dart';
import '../models/chat_message.dart';
import '../../../../services/translation/translation_mixin.dart';

/// Interactive AI Chat Panel with Qwen-powered assistant integration
class InteractiveAIChatPanel extends StatefulWidget {
  const InteractiveAIChatPanel({super.key});

  @override
  State<InteractiveAIChatPanel> createState() => InteractiveAIChatPanelState();
}

class InteractiveAIChatPanelState extends State<InteractiveAIChatPanel>
    with TranslationMixin {
  final GeminiService _geminiService = GeminiService();
  final VoiceService _voiceService = VoiceService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _imagePicker = ImagePicker();

  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  bool _isSpeaking = false;
  File? _selectedImage;
  Uint8List? _selectedImageBytes; // For web compatibility
  String _language = 'en-IN';

  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'AgroAI Assistant',
      'English',
      'New conversation',
      'Image selected for analysis',
      'Take photo',
      'Choose from gallery',
      'Add a question about the image...',
      'Ask about crops, diseases, weather...',
      'Voice input',
      'Send',
      'Image attached',
      'AgroAI is thinking...',
      'Voice service not available',
      'Error picking image',
      'Image analysis request',
    ]);
    _initializeServices();
    _addWelcomeMessage();
  }

  Future<void> _initializeServices() async {
    await _voiceService.initialize();
    _geminiService.startNewChat();
  }

  void _addWelcomeMessage() {
    final welcomeMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content:
          'Namaste! 🌾 I\'m AgroAI, your intelligent farming assistant powered by open-source Qwen AI. I can help you with:\n\n'
          '• Crop management and planting advice\n'
          '• Disease and pest identification (send photos!)\n'
          '• Weather-based farming decisions\n'
          '• Soil health and fertilizer recommendations\n'
          '• Market prices and selling strategies\n'
          '• Irrigation and water management\n\n'
          'You can ask me questions using:\n'
          '📝 Text - Type your question\n'
          '📷 Photos - Upload crop images for analysis\n'
          '🎤 Voice - Speak your question\n\n'
          '🌐 Supported Languages:\n'
          '• English | हिंदी (Hindi)\n'
          '• ಕನ್ನಡ (Kannada) | తెలుగు (Telugu) | தமிழ் (Tamil)\n\n'
          'How can I help you today?',
      type: MessageType.text,
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
    );

    setState(() {
      _messages.add(welcomeMessage);
    });
  }

  /// Send a quick question from Quick Questions panel
  void sendQuickQuestion(String question) {
    _messageController.text = question;
    _sendMessage();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty && _selectedImage == null && _selectedImageBytes == null) {
      return;
    }

    final userMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: text.isNotEmpty ? text : tr('Image analysis request'),
      type: (_selectedImage != null || _selectedImageBytes != null)
          ? MessageType.image
          : MessageType.text,
      sender: MessageSender.user,
      timestamp: DateTime.now(),
      imageFile: _selectedImage,
    );

    setState(() {
      _messages.add(userMessage);
      _isLoading = true;
      _messageController.clear();
    });

    _scrollToBottom();

    try {
      String response;

      if (_selectedImage != null || _selectedImageBytes != null) {
        // Image analysis - create temporary file if on web
        File imageFile;
        if (kIsWeb && _selectedImageBytes != null) {
          // For web, create a temporary file from bytes
          final tempDir = Directory.systemTemp;
          final tempFile = File(
            '${tempDir.path}/temp_image_${DateTime.now().millisecondsSinceEpoch}.jpg',
          );
          await tempFile.writeAsBytes(_selectedImageBytes!);
          imageFile = tempFile;
        } else {
          imageFile = _selectedImage!;
        }

        if (text.isNotEmpty) {
          response = await _geminiService.analyzeImageWithQuery(
            imageFile,
            text,
          );
        } else {
          response = await _geminiService.diagnoseCropDisease(imageFile);
        }

        // Clean up
        setState(() {
          _selectedImage = null;
          _selectedImageBytes = null;
        });
      } else {
        // Text-only message
        response = await _geminiService.sendChatMessage(text);
      }

      final aiMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: response,
        type: MessageType.text,
        sender: MessageSender.ai,
        timestamp: DateTime.now(),
      );

      setState(() {
        _messages.add(aiMessage);
        _isLoading = false;
      });

      _scrollToBottom();
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('Error: ${e.toString()}');
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (image != null) {
        // Read image bytes for web compatibility
        final bytes = await image.readAsBytes();

        setState(() {
          if (!kIsWeb) {
            _selectedImage = File(image.path);
          }
          _selectedImageBytes = bytes;
        });
      }
    } catch (e) {
      _showError('${tr('Error picking image')}: ${e.toString()}');
    }
  }

  Future<void> _startVoiceInput() async {
    if (!_voiceService.isInitialized) {
      final initialized = await _voiceService.initialize();
      if (!initialized) {
        _showError(tr('Voice service not available'));
        return;
      }
    }

    if (_voiceService.isListening) {
      await _voiceService.stopListening();
      setState(() {});
      return;
    }

    await _voiceService.startListening(
      locale: _language,
      onResult: (text) {
        setState(() {
          _messageController.text = text;
        });
      },
    );

    setState(() {});
  }

  Future<void> _speakMessage(String text) async {
    if (_isSpeaking) {
      await _voiceService.stopSpeaking();
      setState(() => _isSpeaking = false);
      return;
    }

    setState(() => _isSpeaking = true);
    await _voiceService.speak(text, language: _language);
    setState(() => _isSpeaking = false);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _clearChat() {
    setState(() {
      _messages.clear();
      _selectedImage = null;
      _selectedImageBytes = null;
      _geminiService.clearChat();
      _geminiService.startNewChat();
    });
    _addWelcomeMessage();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _geminiService.dispose();
    _voiceService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      height: 600, // Fixed height to provide constraint for Expanded
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            // Header
            Container(
              decoration: BoxDecoration(
                color: Colors.green.shade700,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.agriculture, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr('AgroAI Assistant'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  // Language selector - 5 languages support
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.language, color: Colors.white),
                    onSelected: (value) {
                      setState(() => _language = value);
                      _voiceService.switchLanguage(value);
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(value: 'en-IN', child: Text(tr('English'))),
                      const PopupMenuItem(
                        value: 'hi-IN',
                        child: Text('हिंदी (Hindi)'),
                      ),
                      const PopupMenuItem(
                        value: 'kn-IN',
                        child: Text('ಕನ್ನಡ (Kannada)'),
                      ),
                      const PopupMenuItem(
                        value: 'te-IN',
                        child: Text('తెలుగు (Telugu)'),
                      ),
                      const PopupMenuItem(
                        value: 'ta-IN',
                        child: Text('தமிழ் (Tamil)'),
                      ),
                    ],
                  ),
                  // Clear chat
                  IconButton(
                    icon: const Icon(Icons.refresh, color: Colors.white),
                    onPressed: _clearChat,
                    tooltip: tr('New conversation'),
                  ),
                ],
              ),
            ),

            // Messages area
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(12),
                itemCount: _messages.length + (_isLoading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length) {
                    return const _LoadingIndicator();
                  }

                  final message = _messages[index];
                  return _MessageBubble(
                    message: message,
                    onSpeak: () => _speakMessage(message.content),
                    isSpeaking: _isSpeaking,
                  );
                },
              ),
            ),

            // Selected image preview
            if (_selectedImage != null || _selectedImageBytes != null)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: kIsWeb && _selectedImageBytes != null
                          ? Image.memory(
                              _selectedImageBytes!,
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                            )
                          : Image.file(
                              _selectedImage!,
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                            ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(tr('Image selected for analysis'))),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() {
                        _selectedImage = null;
                        _selectedImageBytes = null;
                      }),
                    ),
                  ],
                ),
              ),

            // Input area
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  top: BorderSide(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: .5,
                    ),
                  ),
                ),
              ),
              child: Row(
                children: [
                  // Camera button
                  IconButton(
                    icon: const Icon(Icons.camera_alt),
                    onPressed: () => _pickImage(ImageSource.camera),
                    tooltip: tr('Take photo'),
                  ),
                  // Gallery button
                  IconButton(
                    icon: const Icon(Icons.photo_library),
                    onPressed: () => _pickImage(ImageSource.gallery),
                    tooltip: tr('Choose from gallery'),
                  ),
                  // Text field
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText:
                            (_selectedImage != null ||
                                _selectedImageBytes != null)
                            ? tr('Add a question about the image...')
                            : tr('Ask about crops, diseases, weather...'),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      maxLines: null,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Voice button
                  IconButton(
                    icon: Icon(
                      _voiceService.isListening ? Icons.mic : Icons.mic_none,
                      color: _voiceService.isListening ? Colors.red : null,
                    ),
                    onPressed: _startVoiceInput,
                    tooltip: tr('Voice input'),
                  ),
                  // Send button
                  IconButton(
                    icon: Icon(Icons.send, color: theme.colorScheme.primary),
                    onPressed: _isLoading ? null : _sendMessage,
                    tooltip: tr('Send'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Message bubble widget
class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback onSpeak;
  final bool isSpeaking;

  const _MessageBubble({
    required this.message,
    required this.onSpeak,
    required this.isSpeaking,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUser = message.isUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isUser
              ? theme.colorScheme.primary.withValues(alpha: 0.1)
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image if present - Note: On web, images in messages won't display as File
            // This is a limitation; images are analyzed but not shown in history on web
            if (message.hasImage && message.imageFile != null && !kIsWeb) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(message.imageFile!, fit: BoxFit.cover),
              ),
              const SizedBox(height: 8),
            ],

            // Show indicator for image messages on web
            if (message.hasImage && kIsWeb) ...[
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.image, size: 16, color: Colors.green),
                    SizedBox(width: 4),
                    Text('Image attached', style: TextStyle(fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],

            // Message text
            SelectableText(message.content, style: theme.textTheme.bodyMedium),

            const SizedBox(height: 4),

            // Footer with time and actions
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatTime(message.timestamp),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (message.isAI) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: onSpeak,
                    child: Icon(
                      isSpeaking ? Icons.volume_up : Icons.volume_off,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

/// Loading indicator
class _LoadingIndicator extends StatelessWidget {
  const _LoadingIndicator();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'AgroAI is thinking...',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
