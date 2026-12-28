/// API Keys Configuration for AgroAI Pro
///
/// SECURITY: This file uses environment variables via --dart-define
/// For production builds, use:
/// flutter build apk --dart-define=GENAI_API_KEY=xxx --dart-define=YOUTUBE_API_KEY=xxx
///
/// Default values are provided for development but should be overridden in production
class ApiKeys {
  // ================================
  // AI Services (Use centralized AppConfig)
  // ================================

  /// Google Gemini AI API Key - uses centralized config
  /// Set via: --dart-define=GENAI_API_KEY=your_key
  static const String gemini = String.fromEnvironment(
    'GENAI_API_KEY',
    defaultValue: '',
  );

  /// Qwen OpenAI-compatible API base URL (self-hosted vLLM/Ollama gateway)
  /// Example: https://ai.example.com/v1
  static const String qwenBaseUrl = String.fromEnvironment(
    'QWEN_API_BASE_URL',
    defaultValue: '',
  );

  /// Qwen API key for your gateway. Keep empty for private network gateways
  /// that don't require auth.
  static const String qwenApiKey = String.fromEnvironment(
    'QWEN_API_KEY',
    defaultValue: '',
  );

  /// Qwen model ID exposed by your OpenAI-compatible backend.
  static const String qwenModel = String.fromEnvironment(
    'QWEN_MODEL',
    defaultValue: 'Qwen/Qwen2.5-7B-Instruct',
  );

  /// OpenAI ChatGPT API Key (GPT-4 Vision) - Optional
  static const String openAI = String.fromEnvironment(
    'OPENAI_API_KEY',
    defaultValue: '',
  );

  // ================================
  // Google Cloud Services
  // ================================

  /// Google Cloud Text-to-Speech API Key
  static const String googleTTS = String.fromEnvironment(
    'GOOGLE_TTS_API_KEY',
    defaultValue: '',
  );

  /// Google Cloud Speech-to-Text API Key
  static const String googleSTT = String.fromEnvironment(
    'GOOGLE_STT_API_KEY',
    defaultValue: '',
  );

  /// Google Cloud Translation API Key
  static const String googleTranslate = String.fromEnvironment(
    'GOOGLE_TRANSLATE_API_KEY',
    defaultValue: '',
  );

  // ================================
  // Microsoft Azure Services
  // ================================

  /// Azure Translator API Key
  /// Get your key from: https://portal.azure.com → Cognitive Services → Translator
  /// Current Status: ⚠️ PASTE YOUR AZURE TRANSLATOR KEY HERE
  static const String azureTranslatorKey = String.fromEnvironment(
    'AZURE_TRANSLATOR_KEY',
    defaultValue: '',
  );

  /// Azure Translator Region (e.g., 'eastus', 'westus2', 'global')
  /// Find in Azure Portal under your Translator resource
  static const String azureTranslatorRegion = String.fromEnvironment(
    'AZURE_TRANSLATOR_REGION',
    defaultValue: '',
  );

  // ================================
  // Helper Methods
  // ================================

  /// Check if Gemini AI is configured
  static bool get hasGeminiKey =>
      gemini.isNotEmpty && !gemini.contains('YOUR_');

  /// Check if Qwen endpoint is configured
  static bool get hasQwenBaseUrl =>
      qwenBaseUrl.isNotEmpty && !qwenBaseUrl.contains('YOUR_');

  /// Check if OpenAI is configured
  static bool get hasOpenAIKey =>
      openAI.isNotEmpty && !openAI.contains('YOUR_');

  /// Check if Google TTS is configured
  static bool get hasGoogleTTSKey =>
      googleTTS.isNotEmpty && !googleTTS.contains('YOUR_');

  /// Check if Google STT is configured
  static bool get hasGoogleSTTKey =>
      googleSTT.isNotEmpty && !googleSTT.contains('YOUR_');

  /// Check if Google Translate is configured
  static bool get hasGoogleTranslateKey =>
      googleTranslate.isNotEmpty && !googleTranslate.contains('YOUR_');

  /// Check if Azure Translator is configured
  static bool get hasAzureTranslatorKey =>
      azureTranslatorKey.isNotEmpty &&
      !azureTranslatorKey.contains('YOUR_') &&
      azureTranslatorRegion.isNotEmpty &&
      !azureTranslatorRegion.contains('YOUR_');

  /// Get status summary
  static String get statusSummary {
    final buffer = StringBuffer();
    buffer.writeln('API Keys Configuration Status:');
    buffer.writeln(
      '${hasQwenBaseUrl ? "✅" : "⚠️"} Qwen Endpoint: ${hasQwenBaseUrl ? "Configured" : "Missing"}',
    );
    buffer.writeln('✅ Gemini AI: ${hasGeminiKey ? "Configured" : "Missing"}');
    buffer.writeln(
      '${hasOpenAIKey ? "✅" : "⚠️"} OpenAI: ${hasOpenAIKey ? "Configured" : "Missing"}',
    );
    buffer.writeln(
      '${hasGoogleTTSKey ? "✅" : "⚠️"} Google TTS: ${hasGoogleTTSKey ? "Configured" : "Missing"}',
    );
    buffer.writeln(
      '${hasGoogleSTTKey ? "✅" : "⚠️"} Google STT: ${hasGoogleSTTKey ? "Configured" : "Missing"}',
    );
    buffer.writeln(
      '${hasGoogleTranslateKey ? "✅" : "⚠️"} Google Translate: ${hasGoogleTranslateKey ? "Configured" : "Missing"}',
    );
    buffer.writeln(
      '${hasAzureTranslatorKey ? "✅" : "⚠️"} Azure Translator: ${hasAzureTranslatorKey ? "Configured" : "Missing"}',
    );
    return buffer.toString();
  }
}

// ================================
// Usage Examples
// ================================

/// Example 1: Initialize Gemini AI
/// ```dart
/// import 'package:agroai_pro/config/api_keys.dart';
///
/// final geminiService = GeminiVisionService(
///   apiKey: ApiKeys.gemini,
/// );
/// ```

/// Example 2: Initialize AI Ensemble Service
/// ```dart
/// final aiService = AIEnsembleDetectionService(
///   ensembleService: EnsembleModelService(),
///   geminiService: GeminiVisionService(apiKey: ApiKeys.gemini),
///   openAIApiKey: ApiKeys.openAI,
/// );
/// ```

/// Example 3: Check if keys are configured
/// ```dart
/// if (ApiKeys.hasGeminiKey) {
///   print('Gemini AI is ready to use!');
/// }
///
/// if (ApiKeys.hasOpenAIKey) {
///   print('ChatGPT is ready to use!');
/// } else {
///   print('ChatGPT key not configured - using Gemini only');
/// }
/// ```

/// Example 4: Print configuration status
/// ```dart
/// void main() {
///   print(ApiKeys.statusSummary);
/// }
/// ```
