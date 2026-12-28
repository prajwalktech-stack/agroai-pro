import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'encryption_service.dart';

/// 🔒 Secure Storage Service
///
/// Enhanced storage layer with automatic encryption for sensitive data
/// Replaces plain SharedPreferences with encrypted storage
class SecureStorageService {
  static SecureStorageService? _instance;
  final EncryptionService _encryption = EncryptionService();

  SecureStorageService._internal();

  factory SecureStorageService() {
    _instance ??= SecureStorageService._internal();
    return _instance!;
  }

  /// Initialize the secure storage system
  Future<void> initialize() async {
    await _encryption.initialize();
  }

  /// Save encrypted string
  Future<void> saveSecureString(String key, String value) async {
    try {
      final encrypted = await _encryption.encryptString(value);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('encrypted_$key', encrypted);
    } catch (e) {
      debugPrint('❌ Error saving secure string: $e');
      rethrow;
    }
  }

  /// Load and decrypt string
  Future<String?> loadSecureString(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encrypted = prefs.getString('encrypted_$key');
      if (encrypted == null) return null;

      return await _encryption.decryptString(encrypted);
    } catch (e) {
      debugPrint('❌ Error loading secure string: $e');
      return null;
    }
  }

  /// Save encrypted JSON data
  Future<void> saveSecureJson(String key, Map<String, dynamic> data) async {
    try {
      // Sanitize data before encoding (handle Firestore Timestamps)
      final sanitized = _sanitizeData(data);
      final jsonString = jsonEncode(sanitized);
      await saveSecureString(key, jsonString);
    } catch (e) {
      debugPrint('❌ Error saving secure JSON: $e');
      rethrow;
    }
  }

  /// Convert Firestore Timestamps and other non-JSON types to strings
  Map<String, dynamic> _sanitizeData(Map<String, dynamic> data) {
    final sanitized = <String, dynamic>{};

    for (final entry in data.entries) {
      final key = entry.key;
      final value = entry.value;

      if (value == null) {
        sanitized[key] = null;
      } else if (value.runtimeType.toString().contains('Timestamp')) {
        // Firebase Timestamp - convert to ISO8601 string
        try {
          final timestamp = value as dynamic;
          final dateTime = timestamp.toDate() as DateTime;
          sanitized[key] = dateTime.toIso8601String();
        } catch (_) {
          sanitized[key] = value.toString();
        }
      } else if (value is Map) {
        sanitized[key] = _sanitizeData(Map<String, dynamic>.from(value));
      } else if (value is List) {
        sanitized[key] = value.map((item) {
          if (item is Map) {
            return _sanitizeData(Map<String, dynamic>.from(item));
          } else if (item.runtimeType.toString().contains('Timestamp')) {
            try {
              final timestamp = item as dynamic;
              final dateTime = timestamp.toDate() as DateTime;
              return dateTime.toIso8601String();
            } catch (_) {
              return item.toString();
            }
          }
          return item;
        }).toList();
      } else {
        sanitized[key] = value;
      }
    }

    return sanitized;
  }

  /// Load and decrypt JSON data
  Future<Map<String, dynamic>?> loadSecureJson(String key) async {
    try {
      final jsonString = await loadSecureString(key);
      if (jsonString == null) return null;

      return jsonDecode(jsonString) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('❌ Error loading secure JSON: $e');
      return null;
    }
  }

  /// Save user profile with encryption
  Future<void> saveSecureProfile(Map<String, dynamic> profile) async {
    await saveSecureJson('user_profile', profile);
  }

  /// Load user profile with decryption
  Future<Map<String, dynamic>?> loadSecureProfile() async {
    return await loadSecureJson('user_profile');
  }

  /// Save API keys securely
  Future<void> saveApiKey(String keyName, String apiKey) async {
    await _encryption.secureWrite('api_key_$keyName', apiKey);
  }

  /// Load API key securely
  Future<String?> loadApiKey(String keyName) async {
    return await _encryption.secureRead('api_key_$keyName');
  }

  /// Save authentication token
  Future<void> saveAuthToken(String token) async {
    await _encryption.secureWrite('auth_token', token);
  }

  /// Load authentication token
  Future<String?> loadAuthToken() async {
    return await _encryption.secureRead('auth_token');
  }

  /// Save sensitive user credentials
  Future<void> saveCredentials(String username, String password) async {
    final hashedPassword = _encryption.hashData(password);
    await _encryption.secureWrite('username', username);
    await _encryption.secureWrite('password_hash', hashedPassword);
  }

  /// Verify user credentials
  Future<bool> verifyCredentials(String username, String password) async {
    try {
      final storedUsername = await _encryption.secureRead('username');
      final storedHash = await _encryption.secureRead('password_hash');

      if (storedUsername == null || storedHash == null) return false;
      if (storedUsername != username) return false;

      return _encryption.verifyHash(password, storedHash);
    } catch (e) {
      return false;
    }
  }

  /// Delete specific secure data
  Future<void> deleteSecureData(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('encrypted_$key');
  }

  /// Clear all encrypted data
  Future<void> clearAllSecureData() async {
    await _encryption.clearAllSecureData();
    final prefs = await SharedPreferences.getInstance();

    // Remove all encrypted keys
    final keys = prefs.getKeys();
    for (final key in keys) {
      if (key.startsWith('encrypted_')) {
        await prefs.remove(key);
      }
    }
  }

  /// Migrate plain data to encrypted storage
  Future<void> migratePlainToEncrypted(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final plainData = prefs.getString(key);

      if (plainData != null) {
        // Encrypt and save
        await saveSecureString(key, plainData);
        // Remove plain data
        await prefs.remove(key);
        debugPrint('✅ Migrated $key to encrypted storage');
      }
    } catch (e) {
      debugPrint('❌ Migration error for $key: $e');
    }
  }

  /// Bulk migrate all existing data to encrypted storage
  Future<void> migrateAllToEncrypted() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();

    for (final key in keys) {
      // Skip already encrypted keys
      if (key.startsWith('encrypted_') || key.startsWith('_master_')) {
        continue;
      }

      // Migrate this key
      await migratePlainToEncrypted(key);
    }

    debugPrint('✅ Migration to encrypted storage complete');
  }
}
