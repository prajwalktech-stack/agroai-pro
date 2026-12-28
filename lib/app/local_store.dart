import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/services/security/encryption_service.dart';
import '/services/security/secure_storage_service.dart';

/// 🔐 Enhanced Local Store with Encryption
/// All sensitive user data is now encrypted before storage
class LocalStore {
  static const _kProfile = 'profile.v1';
  static const _kLocale = 'locale.v1';
  static const _kVoiceIntroSeen = 'voiceIntroSeen.v1';
  static const _kVoiceIntroSkip = 'voiceIntroSkip.v1';
  static const _kProfileSpokenFields = 'profileSpokenFields.v1';
  static const _kContinuousListeningEnabled = 'continuousListeningEnabled.v1';
  static const _kSpeechIntroSeen = 'speechIntroSeen.v1';
  static const _kUserRole = 'userRole.v1'; // 'farmer' | 'student'

  // Security services
  static final _encryption = EncryptionService();
  static final _secureStorage = SecureStorageService();
  static bool _isInitialized = false;

  // Reactive profile notifier (null if no profile saved)
  static final ValueNotifier<Map<String, dynamic>?> profileNotifier =
      ValueNotifier<Map<String, dynamic>?>(null);

  /// Initialize encryption system
  static Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _encryption.initialize();
      await _secureStorage.initialize();

      // Auto-migrate existing plain data to encrypted storage
      await _migrateExistingData();

      _isInitialized = true;
      debugPrint('✅ LocalStore encryption initialized');
    } catch (e) {
      debugPrint('❌ LocalStore initialization error: $e');
    }
  }

  /// Save profile with encryption
  static Future<void> saveProfile(Map<String, dynamic> json) async {
    await initialize();

    // Convert Firebase Timestamps to strings before encoding
    final sanitizedJson = _sanitizeProfileData(json);

    // Encrypt sensitive profile data
    await _secureStorage.saveSecureProfile(sanitizedJson);

    // Also save encrypted version in SharedPreferences for backward compatibility
    final encrypted = await _encryption.encryptJson(sanitizedJson);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kProfile, encrypted);

    // Update notifier
    profileNotifier.value = Map<String, dynamic>.from(sanitizedJson);
  }

  /// Convert Firestore Timestamps to ISO8601 strings for JSON encoding
  static Map<String, dynamic> _sanitizeProfileData(Map<String, dynamic> data) {
    final sanitized = <String, dynamic>{};

    for (final entry in data.entries) {
      final key = entry.key;
      final value = entry.value;

      if (value == null) {
        sanitized[key] = null;
      } else if (value.toString().contains('Timestamp')) {
        // Firebase Timestamp - convert to ISO8601 string
        try {
          final timestamp = value as dynamic;
          final dateTime = (timestamp as dynamic).toDate() as DateTime;
          sanitized[key] = dateTime.toIso8601String();
        } catch (_) {
          sanitized[key] = value.toString();
        }
      } else if (value is Map) {
        sanitized[key] = _sanitizeProfileData(Map<String, dynamic>.from(value));
      } else if (value is List) {
        sanitized[key] = value.map((item) {
          if (item is Map) {
            return _sanitizeProfileData(Map<String, dynamic>.from(item));
          }
          return item;
        }).toList();
      } else {
        sanitized[key] = value;
      }
    }

    return sanitized;
  }

  /// Load profile with decryption
  static Future<Map<String, dynamic>?> loadProfile() async {
    await initialize();

    try {
      // Try secure storage first
      final secureProfile = await _secureStorage.loadSecureProfile();
      if (secureProfile != null) {
        profileNotifier.value = secureProfile;
        return secureProfile;
      }

      // Fall back to encrypted SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final encrypted = prefs.getString(_kProfile);
      if (encrypted == null) return null;

      // Try to decrypt
      try {
        final decrypted = await _encryption.decryptJson(encrypted);
        profileNotifier.value = decrypted;
        return decrypted;
      } catch (e) {
        // If decryption fails, try as plain JSON (old data)
        try {
          final plain = jsonDecode(encrypted) as Map<String, dynamic>;
          // Migrate to encrypted storage
          await saveProfile(plain);
          return plain;
        } catch (_) {
          return null;
        }
      }
    } catch (e) {
      debugPrint('❌ Error loading profile: $e');
      return null;
    }
  }

  /// Clear profile securely
  static Future<void> clearProfile() async {
    await _secureStorage.deleteSecureData('user_profile');
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kProfile);
    profileNotifier.value = null;
  }

  static Future<void> saveLocale(Locale locale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLocale, locale.languageCode);
  }

  static Future<Locale?> loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_kLocale);
    if (code == null) return null;
    return Locale(code);
  }

  // Generic helpers for simple key/value strings
  static Future<void> saveString(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  static Future<String?> loadString(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  // Voice intro seen flag
  static Future<void> setVoiceIntroSeen(bool v) async {
    await saveString(_kVoiceIntroSeen, v ? '1' : '0');
  }

  static Future<bool> isVoiceIntroSeen() async {
    final v = await loadString(_kVoiceIntroSeen);
    return v == '1';
  }

  static Future<void> setVoiceIntroSkip(bool v) async {
    await saveString(_kVoiceIntroSkip, v ? '1' : '0');
  }

  static Future<bool> isVoiceIntroSkip() async {
    final v = await loadString(_kVoiceIntroSkip);
    return v == '1';
  }

  // Persist set of spoken profile field prompt keys
  static Future<Set<String>> loadProfileSpokenFields() async {
    final s = await loadString(_kProfileSpokenFields);
    if (s == null || s.isEmpty) return <String>{};
    try {
      final decoded = jsonDecode(s);
      if (decoded is List) {
        return decoded.whereType<String>().toSet();
      }
    } catch (_) {}
    return <String>{};
  }

  static Future<void> saveProfileSpokenFields(Set<String> fields) async {
    await saveString(_kProfileSpokenFields, jsonEncode(fields.toList()));
  }

  static Future<void> clearProfileSpokenFields() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kProfileSpokenFields);
  }

  // Continuous listening preference
  static Future<bool> isContinuousListeningEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kContinuousListeningEnabled) ?? false;
  }

  static Future<void> setContinuousListeningEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kContinuousListeningEnabled, value);
  }

  // Speech recognition intro seen
  static Future<void> setSpeechIntroSeen(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSpeechIntroSeen, v);
  }

  static Future<bool> isSpeechIntroSeen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kSpeechIntroSeen) ?? false;
  }

  // User role persistence
  static Future<void> setUserRole(String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUserRole, role);
  }

  static Future<String?> getUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kUserRole);
  }

  static Future<void> clearUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kUserRole);
  }

  /// Migrate existing plain data to encrypted storage
  static Future<void> _migrateExistingData() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Check if migration is needed
      final migrated = prefs.getBool('_encryption_migrated');
      if (migrated == true) return;

      // Migrate profile
      final plainProfile = prefs.getString(_kProfile);
      if (plainProfile != null) {
        try {
          final profile = jsonDecode(plainProfile) as Map<String, dynamic>;
          await saveProfile(profile);
        } catch (_) {}
      }

      // Mark as migrated
      await prefs.setBool('_encryption_migrated', true);
      debugPrint('✅ Data migration to encrypted storage complete');
    } catch (e) {
      debugPrint('❌ Migration error: $e');
    }
  }

  /// Securely save sensitive data (generic)
  static Future<void> saveSecureData(String key, String value) async {
    await initialize();
    await _secureStorage.saveSecureString(key, value);
  }

  /// Securely load sensitive data (generic)
  static Future<String?> loadSecureData(String key) async {
    await initialize();
    return await _secureStorage.loadSecureString(key);
  }

  /// Hash sensitive data (one-way encryption for passwords, etc.)
  static String hashSensitiveData(String data) {
    return _encryption.hashData(data);
  }

  /// Verify hashed data
  static bool verifyHashedData(String data, String hash) {
    return _encryption.verifyHash(data, hash);
  }

  /// Clear all encrypted data (logout/reset)
  static Future<void> clearAllSecureData() async {
    await _secureStorage.clearAllSecureData();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    profileNotifier.value = null;
    debugPrint('✅ All secure data cleared');
  }
}
