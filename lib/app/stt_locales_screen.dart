import 'package:flutter/material.dart';
import 'package:agroai_pro/services/speech_commands.dart';
import 'package:agroai_pro/services/voice_assistant.dart';

// ...existing code...

class SttLocalesScreen extends StatefulWidget {
  const SttLocalesScreen({super.key});

  @override
  State<SttLocalesScreen> createState() => _SttLocalesScreenState();
}

class _SttLocalesScreenState extends State<SttLocalesScreen> {
  List<String> _locales = [];
  List<String> _ttsLangs = [];
  List<Map<String, dynamic>> _ttsVoices = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await SpeechCommandService.instance.getAvailableSttLocales();
    final langs = await VoiceAssistant.instance.getAvailableTtsLanguages();
    final voices = await VoiceAssistant.instance.getAvailableTtsVoices();
    setState(() {
      _locales = list;
      _ttsLangs = langs;
      _ttsVoices = voices;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('STT Locales')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  const Text(
                    'STT Locales reported by plugin:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (_locales.isEmpty) const Text('None'),
                  ..._locales.map(
                    (l) => ListTile(
                      title: Text(l),
                      trailing: IconButton(
                        icon: const Icon(Icons.copy),
                        onPressed: () {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Locale copied: $l')),
                          );
                        },
                      ),
                    ),
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Text(
                    'TTS languages reported:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (_ttsLangs.isEmpty) const Text('None'),
                  ..._ttsLangs.map(
                    (t) => ListTile(
                      title: Text(t),
                      trailing: TextButton(
                        child: const Text('Play sample'),
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.maybeOf(context);
                          final code = t.split('-').first; // heuristically map
                          final ok = await VoiceAssistant.instance.testSpeak(
                            'Testing $t',
                            code,
                          );
                          messenger?.showSnackBar(
                            SnackBar(
                              content: Text(
                                ok ? 'Played $t' : 'Failed to play $t',
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Text(
                    'TTS voices (platform):',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (_ttsVoices.isEmpty) const Text('None'),
                  ..._ttsVoices.map(
                    (v) => ListTile(
                      title: Text(v['name']?.toString() ?? v.toString()),
                      subtitle: v['locale'] != null
                          ? Text(v['locale'].toString())
                          : null,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
