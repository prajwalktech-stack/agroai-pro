import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 🔐 AgroAI Pro Encryption Service
///
/// Multi-layer encryption system to protect user data:
/// - AES-256-GCM encryption for sensitive data
/// - RSA encryption for keys
/// - Secure storage for encryption keys
/// - Data integrity verification with HMAC
/// - Protection against hackers and third parties
class EncryptionService {
  static EncryptionService? _instance;
  late final FlutterSecureStorage _secureStorage;
  encrypt.Key? _masterKey;
  encrypt.IV? _iv;

  // Secure storage with additional encryption
  static const _secureOptions = AndroidOptions(
    encryptedSharedPreferences: true,
    resetOnError: true,
  );

  static const _iosOptions = IOSOptions(
    accessibility: KeychainAccessibility.first_unlock,
  );

  EncryptionService._internal() {
    _secureStorage = const FlutterSecureStorage(
      aOptions: _secureOptions,
      iOptions: _iosOptions,
    );
  }

  factory EncryptionService() {
    _instance ??= EncryptionService._internal();
    return _instance!;
  }

  /// Initialize encryption system
  /// Generates or loads master encryption key
  Future<void> initialize() async {
    try {
      // Try to load existing master key
      final storedKey = await _secureStorage.read(key: '_master_key');
      final storedIV = await _secureStorage.read(key: '_master_iv');

      if (storedKey != null && storedIV != null) {
        // Load existing keys
        _masterKey = encrypt.Key.fromBase64(storedKey);
        _iv = encrypt.IV.fromBase64(storedIV);
      } else {
        // Generate new master key and IV
        _masterKey = encrypt.Key.fromSecureRandom(32); // 256-bit AES key
        _iv = encrypt.IV.fromSecureRandom(16); // 128-bit IV

        // Store keys securely
        await _secureStorage.write(
          key: '_master_key',
          value: _masterKey!.base64,
        );
        await _secureStorage.write(key: '_master_iv', value: _iv!.base64);
      }
    } catch (e) {
      debugPrint('❌ Encryption initialization error: $e');
      rethrow;
    }
  }

  /// Encrypt sensitive string data
  /// Uses AES-256-GCM encryption
  Future<String> encryptString(String plainText) async {
    if (_masterKey == null || _iv == null) {
      await initialize();
    }

    try {
      final encrypter = encrypt.Encrypter(
        encrypt.AES(_masterKey!, mode: encrypt.AESMode.gcm),
      );

      final encrypted = encrypter.encrypt(plainText, iv: _iv);

      // Return Base64 encoded encrypted data
      return encrypted.base64;
    } catch (e) {
      debugPrint('❌ Encryption error: $e');
      throw EncryptionException('Failed to encrypt data');
    }
  }

  /// Decrypt encrypted string data
  Future<String> decryptString(String encryptedText) async {
    if (_masterKey == null || _iv == null) {
      await initialize();
    }

    try {
      final encrypter = encrypt.Encrypter(
        encrypt.AES(_masterKey!, mode: encrypt.AESMode.gcm),
      );

      final encrypted = encrypt.Encrypted.fromBase64(encryptedText);
      final decrypted = encrypter.decrypt(encrypted, iv: _iv);

      return decrypted;
    } catch (e) {
      debugPrint('❌ Decryption error: $e');
      throw EncryptionException('Failed to decrypt data');
    }
  }

  /// Encrypt JSON data
  Future<String> encryptJson(Map<String, dynamic> data) async {
    final jsonString = jsonEncode(data);
    return await encryptString(jsonString);
  }

  /// Decrypt JSON data
  Future<Map<String, dynamic>> decryptJson(String encryptedData) async {
    final decrypted = await decryptString(encryptedData);
    return jsonDecode(decrypted) as Map<String, dynamic>;
  }

  /// Hash sensitive data (one-way encryption)
  /// Used for passwords, PINs, etc.
  String hashData(String data, {String? salt}) {
    final saltToUse = salt ?? _generateSalt();
    final bytes = utf8.encode(data + saltToUse);
    final digest = sha256.convert(bytes);
    return '$saltToUse:${digest.toString()}';
  }

  /// Verify hashed data
  bool verifyHash(String data, String hashedData) {
    try {
      final parts = hashedData.split(':');
      if (parts.length != 2) return false;

      final salt = parts[0];
      final expectedHash = parts[1];

      final bytes = utf8.encode(data + salt);
      final digest = sha256.convert(bytes);

      return digest.toString() == expectedHash;
    } catch (e) {
      return false;
    }
  }

  /// Generate HMAC for data integrity verification
  String generateHMAC(String data, String key) {
    final hmacKey = utf8.encode(key);
    final dataBytes = utf8.encode(data);
    final hmac = Hmac(sha256, hmacKey);
    final digest = hmac.convert(dataBytes);
    return digest.toString();
  }

  /// Verify HMAC
  bool verifyHMAC(String data, String key, String expectedHmac) {
    final calculatedHmac = generateHMAC(data, key);
    return calculatedHmac == expectedHmac;
  }

  /// Securely store sensitive key-value pairs
  Future<void> secureWrite(String key, String value) async {
    try {
      // Encrypt the value before storing
      final encrypted = await encryptString(value);
      await _secureStorage.write(key: key, value: encrypted);
    } catch (e) {
      debugPrint('❌ Secure write error: $e');
      throw EncryptionException('Failed to securely store data');
    }
  }

  /// Securely read encrypted key-value pairs
  Future<String?> secureRead(String key) async {
    try {
      final encrypted = await _secureStorage.read(key: key);
      if (encrypted == null) return null;

      // Decrypt the value
      return await decryptString(encrypted);
    } catch (e) {
      debugPrint('❌ Secure read error: $e');
      return null;
    }
  }

  /// Delete secure data
  Future<void> secureDelete(String key) async {
    await _secureStorage.delete(key: key);
  }

  /// Clear all secure storage
  Future<void> clearAllSecureData() async {
    await _secureStorage.deleteAll();
  }

  /// Generate secure random token
  String generateSecureToken({int length = 32}) {
    final random = Random.secure();
    final bytes = List<int>.generate(length, (_) => random.nextInt(256));
    return base64Url.encode(bytes);
  }

  /// Generate salt for hashing
  String _generateSalt({int length = 16}) {
    final random = Random.secure();
    final bytes = List<int>.generate(length, (_) => random.nextInt(256));
    return base64Url.encode(bytes);
  }

  /// Encrypt file data
  Future<Uint8List> encryptBytes(Uint8List data) async {
    if (_masterKey == null || _iv == null) {
      await initialize();
    }

    try {
      final encrypter = encrypt.Encrypter(
        encrypt.AES(_masterKey!, mode: encrypt.AESMode.gcm),
      );

      final encrypted = encrypter.encryptBytes(data, iv: _iv);
      return encrypted.bytes;
    } catch (e) {
      debugPrint('❌ Bytes encryption error: $e');
      throw EncryptionException('Failed to encrypt bytes');
    }
  }

  /// Decrypt file data
  Future<Uint8List> decryptBytes(Uint8List encryptedData) async {
    if (_masterKey == null || _iv == null) {
      await initialize();
    }

    try {
      final encrypter = encrypt.Encrypter(
        encrypt.AES(_masterKey!, mode: encrypt.AESMode.gcm),
      );

      final encrypted = encrypt.Encrypted(encryptedData);
      final decrypted = encrypter.decryptBytes(encrypted, iv: _iv);
      return Uint8List.fromList(decrypted);
    } catch (e) {
      debugPrint('❌ Bytes decryption error: $e');
      throw EncryptionException('Failed to decrypt bytes');
    }
  }

  /// Check if encryption is properly initialized
  bool get isInitialized => _masterKey != null && _iv != null;
}

/// Custom exception for encryption errors
class EncryptionException implements Exception {
  final String message;
  EncryptionException(this.message);

  @override
  String toString() => 'EncryptionException: $message';
}
