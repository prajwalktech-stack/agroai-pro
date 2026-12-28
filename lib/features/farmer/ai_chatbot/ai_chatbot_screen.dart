import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '/services/voice_assistant.dart';
import '/services/ai_disease_detector.dart';
import '/services/translation/translation_mixin.dart';

class AiChatbotScreen extends StatefulWidget {
  const AiChatbotScreen({super.key});

  @override
  State<AiChatbotScreen> createState() => _AiChatbotScreenState();
}

class _AiChatbotScreenState extends State<AiChatbotScreen>
    with TranslationMixin {
  final _picker = ImagePicker();
  final TextEditingController _ctrl = TextEditingController();
  final List<_Message> _messages = [];
  bool _listening = false;
  String? _lastPreparedLocale;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    if (_lastPreparedLocale == locale) return;
    _lastPreparedLocale = locale;
    VoiceAssistant.instance.init(locale: locale);

    // Preload translations after localization becomes available.
    preloadTranslations([
      'AI Assistant',
      'Upload Photo',
      'Pick Photo',
      'Ask about crops, pests, weather...',
      'Photo analysis',
    ]);
  }

  Future<void> _pickImage(ImageSource src) async {
    final file = await _picker.pickImage(source: src, maxWidth: 1600);
    if (file == null) return;
    final diagnosis = await AiDiseaseDetector.analyzeImage(File(file.path));
    final text =
        'Photo analysis: ${diagnosis.label} (${(diagnosis.confidence * 100).toStringAsFixed(0)}%). ${diagnosis.advice}';
    setState(() {
      _messages.insert(0, _Message.system(text));
    });
    if (VoiceAssistant.instance.isEnabled) {
      await VoiceAssistant.instance.speak(text);
    }
  }

  Future<void> _sendText() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _messages.insert(0, _Message.user(text)));
    _ctrl.clear();
    // Very light-weight AI simulation: echo with friendly advice
    final reply = await AiDiseaseDetector.simpleReply(text);
    setState(() => _messages.insert(0, _Message.system(reply)));
    if (VoiceAssistant.instance.isEnabled) {
      await VoiceAssistant.instance.speak(reply);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('AI Assistant')),
        actions: [
          IconButton(
            tooltip: tr('Upload Photo'),
            icon: const Icon(Icons.photo_camera_back_outlined),
            onPressed: () => _pickImage(ImageSource.camera),
          ),
          IconButton(
            tooltip: tr('Pick Photo'),
            icon: const Icon(Icons.photo_library_outlined),
            onPressed: () => _pickImage(ImageSource.gallery),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (ctx, i) {
                final m = _messages[i];
                return Align(
                  alignment: m.isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: m.isUser ? Colors.green[100] : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(m.text),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(_listening ? Icons.mic : Icons.mic_none),
                  onPressed: () async {
                    // Placeholder for speech-to-text integration
                    setState(() => _listening = !_listening);
                    if (!_listening) return;
                    // For now simulate a short voice command
                    await Future.delayed(const Duration(milliseconds: 700));
                    final simulated =
                        'How do I treat early blight in tomatoes?';
                    setState(() => _ctrl.text = simulated);
                  },
                ),
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    decoration: InputDecoration(
                      hintText: tr('Ask about crops, pests, weather...'),
                      border: InputBorder.none,
                    ),
                    onSubmitted: (_) => _sendText(),
                  ),
                ),
                IconButton(icon: const Icon(Icons.send), onPressed: _sendText),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Message {
  final String text;
  final bool isUser;
  _Message.user(this.text) : isUser = true;
  _Message.system(this.text) : isUser = false;
}
