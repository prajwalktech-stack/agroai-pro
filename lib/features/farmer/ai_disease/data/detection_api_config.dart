/// Central place to configure the disease detection API.
///
/// Replace [apiBaseUrl] and provide [apiKey] securely (do not commit real keys).
/// For local/dev, consider using --dart-define to pass keys at build/run time.
class DetectionApiConfig {
  // Example: 'https://api.yourdomain.com'
  static const String apiBaseUrl = String.fromEnvironment(
    'DETECTION_API_BASE_URL',
    defaultValue: '',
  );

  // Inject via --dart-define=DETECTION_API_KEY=your_key_here
  static const String apiKey = String.fromEnvironment(
    'DETECTION_API_KEY',
    defaultValue: '',
  );
}
