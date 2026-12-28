import 'package:flutter/material.dart';
import 'package:agroai_pro/features/farmer/chatbot/services/gemini_service.dart';
import 'dart:developer' as developer;

/// Debug screen to test Gemini API and model versions
class GeminiDebugScreen extends StatefulWidget {
  const GeminiDebugScreen({super.key});

  @override
  State<GeminiDebugScreen> createState() => _GeminiDebugScreenState();
}

class _GeminiDebugScreenState extends State<GeminiDebugScreen> {
  final _gemini = GeminiService();
  String _response = '';
  bool _isLoading = false;
  String _modelInfo = 'Initializing...';

  @override
  void initState() {
    super.initState();
    _checkModelVersion();
  }

  Future<void> _checkModelVersion() async {
    setState(() {
      _modelInfo = 'Checking model version...';
    });

    try {
      developer.log('🔍 Testing Gemini model...');
      _gemini.startNewChat();

      final testResponse = await _gemini.sendChatMessage(
        'Respond with: "Model test successful! I am [model version]"',
      );

      setState(() {
        _modelInfo =
            'Model initialized successfully!\n\nTest response:\n$testResponse';
      });

      developer.log('✅ Model test response: $testResponse');
    } catch (e) {
      setState(() {
        _modelInfo = 'Error: $e';
      });
      developer.log('❌ Model test failed: $e');
    }
  }

  Future<void> _testChat() async {
    setState(() {
      _isLoading = true;
      _response = 'Sending message to Gemini...';
    });

    try {
      developer.log('💬 Sending test message...');
      _gemini.startNewChat();

      final response = await _gemini.sendChatMessage(
        'Hello! Can you tell me what Gemini model you are? Please respond in under 50 words.',
      );

      setState(() {
        _response = response;
        _isLoading = false;
      });

      developer.log('✅ Received response: $response');
    } catch (e) {
      setState(() {
        _response = 'Error: $e';
        _isLoading = false;
      });
      developer.log('❌ Chat test failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gemini API Debug'),
        backgroundColor: Colors.green,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Model Information',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(_modelInfo),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _checkModelVersion,
                      child: const Text('Recheck Model'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Test Chat',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _testChat,
                      icon: _isLoading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send),
                      label: Text(
                        _isLoading ? 'Sending...' : 'Send Test Message',
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Response:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        _response.isEmpty ? 'No response yet...' : _response,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '📋 Expected Models (in priority order):',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text('1. gemini-2.0-flash-exp'),
                    const Text('2. gemini-2.0-flash'),
                    const Text('3. gemini-1.5-pro-latest'),
                    const Text('4. gemini-1.5-pro'),
                    const Text('5. gemini-1.5-flash-latest'),
                    const Text('6. gemini-1.5-flash'),
                    const Text('7. gemini-pro (fallback)'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
