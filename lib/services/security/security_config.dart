import 'dart:math';
import 'dart:convert';

/// 🛡️ AgroAI Pro Security Configuration
///
/// Security best practices and guidelines for protecting user data
class SecurityConfig {
  // Encryption settings
  static const String encryptionAlgorithm = 'AES-256-GCM';
  static const int keyLength = 256; // bits
  static const int ivLength = 128; // bits

  // Password/PIN requirements
  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 128;
  static const bool requireUppercase = true;
  static const bool requireLowercase = true;
  static const bool requireNumbers = true;
  static const bool requireSpecialChars = false;

  // Session management
  static const Duration sessionTimeout = Duration(hours: 24);
  static const Duration inactivityTimeout = Duration(minutes: 30);

  // API security
  static const Duration apiTimeout = Duration(seconds: 30);
  static const int maxRetries = 3;

  // Data retention
  static const Duration logRetention = Duration(days: 90);
  static const Duration cacheExpiration = Duration(days: 7);

  // Biometric authentication
  static const bool enableBiometrics = true;
  static const bool requireDeviceAuth = true;

  // Network security
  static const bool enforceTLS = true;
  static const bool allowSelfSignedCerts = false;
  static const bool certificatePinning = true;

  // Sensitive data fields (should always be encrypted)
  static const List<String> sensitiveFields = [
    'password',
    'pin',
    'apiKey',
    'token',
    'secret',
    'creditCard',
    'bankAccount',
    'ssn',
    'aadhaar',
    'pan',
    'phone',
    'email',
    'address',
    'location',
    'coordinates',
  ];

  /// Check if a field name is sensitive
  static bool isSensitiveField(String fieldName) {
    final lowerField = fieldName.toLowerCase();
    return sensitiveFields.any(
      (sensitive) => lowerField.contains(sensitive.toLowerCase()),
    );
  }

  /// Validate password strength
  static bool isPasswordStrong(String password) {
    if (password.length < minPasswordLength) return false;
    if (password.length > maxPasswordLength) return false;

    if (requireUppercase && !password.contains(RegExp(r'[A-Z]'))) {
      return false;
    }

    if (requireLowercase && !password.contains(RegExp(r'[a-z]'))) {
      return false;
    }

    if (requireNumbers && !password.contains(RegExp(r'[0-9]'))) {
      return false;
    }

    if (requireSpecialChars &&
        !password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) {
      return false;
    }

    return true;
  }

  /// Get password strength score (0-100)
  static int getPasswordStrength(String password) {
    int score = 0;

    // Length score (0-40)
    score += (password.length * 2).clamp(0, 40);

    // Character variety (0-60)
    if (password.contains(RegExp(r'[A-Z]'))) score += 15;
    if (password.contains(RegExp(r'[a-z]'))) score += 15;
    if (password.contains(RegExp(r'[0-9]'))) score += 15;
    if (password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) score += 15;

    return score.clamp(0, 100);
  }

  /// Mask sensitive data for logging
  static String maskSensitiveData(String data, {int visibleChars = 4}) {
    if (data.length <= visibleChars) {
      return '*' * data.length;
    }

    final visible = data.substring(0, visibleChars);
    final masked = '*' * (data.length - visibleChars);
    return '$visible$masked';
  }

  /// Sanitize user input to prevent injection attacks
  static String sanitizeInput(String input) {
    // Remove potentially dangerous characters
    String sanitized = input.replaceAll(RegExp(r'[<>]'), ''); // XSS prevention
    sanitized = sanitized.replaceAll("'", ''); // Single quotes
    sanitized = sanitized.replaceAll('"', ''); // Double quotes
    sanitized = sanitized.replaceAll('`', ''); // Backticks
    sanitized = sanitized.replaceAll(';', ''); // Semicolons
    return sanitized.trim();
  }

  /// Generate secure random session ID
  static String generateSessionId() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64Url.encode(bytes);
  }
}

/// Security utilities
class SecurityUtils {
  /// Check if app is running on rooted/jailbroken device
  static Future<bool> isDeviceSecure() async {
    // Implementation would use platform channels to check
    // For now, return true (assume secure)
    return true;
  }

  /// Check if screen recording is active (Android)
  static Future<bool> isScreenRecording() async {
    // Implementation would use platform channels
    return false;
  }

  /// Check if app is in debug mode
  static bool isDebugMode() {
    bool inDebugMode = false;
    assert(inDebugMode = true);
    return inDebugMode;
  }
}

/// Privacy policy URLs
class PrivacyConfig {
  static const String privacyPolicyUrl = 'https://agroai.com/privacy';
  static const String termsOfServiceUrl = 'https://agroai.com/terms';
  static const String dataDeletionUrl = 'https://agroai.com/delete-data';

  /// Data categories collected
  static const Map<String, String> dataCategories = {
    'personal': 'Name, email, phone number',
    'location': 'GPS coordinates, farm location',
    'agricultural': 'Crop data, soil info, weather',
    'financial': 'Insurance details (encrypted)',
    'device': 'Device model, OS version',
    'usage': 'App usage statistics, crash reports',
  };

  /// Data retention periods
  static const Map<String, Duration> retentionPeriods = {
    'user_profiles': Duration(days: 365 * 3), // 3 years
    'crop_records': Duration(days: 365 * 5), // 5 years
    'chat_history': Duration(days: 90), // 90 days
    'location_data': Duration(days: 30), // 30 days
    'analytics': Duration(days: 180), // 180 days
  };
}
