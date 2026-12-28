import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';

/// 🔐 Code Obfuscation Service
///
/// Provides runtime code obfuscation and string encryption
/// to protect sensitive constants and logic from reverse engineering
class CodeObfuscation {
  static CodeObfuscation? _instance;
  static final _random = Random.secure();

  // Obfuscated storage for sensitive strings
  static final Map<String, List<int>> _obfuscatedStrings = {};
  static final Map<String, int> _stringKeys = {};

  CodeObfuscation._internal();

  factory CodeObfuscation() {
    _instance ??= CodeObfuscation._internal();
    return _instance!;
  }

  /// Store sensitive string in obfuscated form
  void storeObfuscated(String key, String value) {
    // Generate random key for XOR encryption
    final xorKey = _random.nextInt(256);
    _stringKeys[key] = xorKey;

    // XOR encrypt the string
    final bytes = utf8.encode(value);
    final encrypted = bytes.map((b) => b ^ xorKey).toList();
    _obfuscatedStrings[key] = encrypted;
  }

  /// Retrieve and decrypt obfuscated string
  String? getObfuscated(String key) {
    try {
      final encrypted = _obfuscatedStrings[key];
      final xorKey = _stringKeys[key];

      if (encrypted == null || xorKey == null) return null;

      // XOR decrypt
      final decrypted = encrypted.map((b) => b ^ xorKey).toList();
      return utf8.decode(decrypted);
    } catch (e) {
      debugPrint('Deobfuscation error: $e');
      return null;
    }
  }

  /// Obfuscate API key at runtime
  static String obfuscateApiKey(String apiKey) {
    // Split into chunks and reverse
    final chunks = <String>[];
    for (int i = 0; i < apiKey.length; i += 4) {
      final end = (i + 4 < apiKey.length) ? i + 4 : apiKey.length;
      chunks.add(apiKey.substring(i, end));
    }

    // Reverse and encode
    final reversed = chunks.reversed.join();
    return base64.encode(utf8.encode(reversed));
  }

  /// Deobfuscate API key
  static String deobfuscateApiKey(String obfuscated) {
    try {
      // Decode and reverse
      final decoded = utf8.decode(base64.decode(obfuscated));

      // Split into chunks and reverse
      final chunks = <String>[];
      for (int i = 0; i < decoded.length; i += 4) {
        final end = (i + 4 < decoded.length) ? i + 4 : decoded.length;
        chunks.add(decoded.substring(i, end));
      }

      return chunks.reversed.join();
    } catch (e) {
      debugPrint('API key deobfuscation error: $e');
      return '';
    }
  }

  /// Generate obfuscated constant at compile time
  /// Use this for sensitive strings in code
  static String obfuscateString(String input) {
    final bytes = utf8.encode(input);
    final key = bytes.length % 256;
    final encrypted = bytes.map((b) => b ^ key).toList();
    return base64.encode(encrypted);
  }

  /// Deobfuscate compile-time constant
  static String deobfuscateString(String obfuscated) {
    try {
      final encrypted = base64.decode(obfuscated);
      final key = encrypted.length % 256;
      final decrypted = encrypted.map((b) => b ^ key).toList();
      return utf8.decode(decrypted);
    } catch (e) {
      debugPrint('String deobfuscation error: $e');
      return '';
    }
  }

  /// Obfuscate method name using hash
  static String obfuscateMethodName(String methodName) {
    final bytes = utf8.encode(methodName);
    final digest = sha256.convert(bytes);
    return 'm_${digest.toString().substring(0, 8)}';
  }

  /// Generate random junk code to confuse decompilers
  static void addJunkCode() {
    // This adds computational complexity without doing anything useful
    // Helps confuse static analysis tools
    var x = 0;
    for (var i = 0; i < 100; i++) {
      x += i * _random.nextInt(100);
      x = x % 1000;
    }
    // Value never used - just there to confuse
  }

  /// Obfuscate control flow
  static T obfuscatedIf<T>(bool condition, T trueValue, T falseValue) {
    // Make control flow harder to follow
    final random = _random.nextInt(100);
    final offset = random % 2;

    return [falseValue, trueValue][(condition ? 1 : 0) ^ offset ^ offset];
  }

  /// Time-based obfuscation (value changes based on time)
  static int getTimeBasedKey() {
    final now = DateTime.now();
    return (now.hour * 3600 + now.minute * 60 + now.second) % 256;
  }

  /// Stack-based string builder (harder to detect in memory)
  static String buildObfuscatedString(List<int> parts) {
    final buffer = StringBuffer();
    for (var i = parts.length - 1; i >= 0; i--) {
      buffer.writeCharCode(parts[i]);
    }
    return buffer.toString();
  }

  /// Encrypt sensitive configuration
  static Map<String, String> encryptConfig(Map<String, String> config) {
    final encrypted = <String, String>{};
    final key = _random.nextInt(256);

    config.forEach((k, v) {
      final keyBytes = utf8.encode(k);
      final valueBytes = utf8.encode(v);

      final encKey = keyBytes.map((b) => b ^ key).toList();
      final encValue = valueBytes.map((b) => b ^ key).toList();

      encrypted[base64.encode(encKey)] = base64.encode(encValue);
    });

    // Store key obfuscated
    encrypted['_k'] = base64.encode([key ^ 0xAA]);

    return encrypted;
  }

  /// Decrypt sensitive configuration
  static Map<String, String> decryptConfig(Map<String, String> encrypted) {
    try {
      final keyData = encrypted['_k'];
      if (keyData == null) return {};

      final key = base64.decode(keyData)[0] ^ 0xAA;
      final decrypted = <String, String>{};

      encrypted.forEach((k, v) {
        if (k == '_k') return;

        try {
          final keyBytes = base64.decode(k).map((b) => b ^ key).toList();
          final valueBytes = base64.decode(v).map((b) => b ^ key).toList();

          decrypted[utf8.decode(keyBytes)] = utf8.decode(valueBytes);
        } catch (_) {}
      });

      return decrypted;
    } catch (e) {
      debugPrint('Config decryption error: $e');
      return {};
    }
  }

  /// Anti-tampering checksum
  static String generateChecksum(String data) {
    final bytes = utf8.encode(data);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Verify data integrity
  static bool verifyChecksum(String data, String expectedChecksum) {
    final actualChecksum = generateChecksum(data);
    return actualChecksum == expectedChecksum;
  }

  /// Polymorphic string encoding (different each time)
  static String polymorphicEncode(String input) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final key = timestamp % 256;

    final bytes = utf8.encode(input);
    final encrypted = bytes.map((b) => b ^ key).toList();

    // Prepend timestamp
    final timestampBytes = [
      (timestamp >> 24) & 0xFF,
      (timestamp >> 16) & 0xFF,
      (timestamp >> 8) & 0xFF,
      timestamp & 0xFF,
    ];

    return base64.encode([...timestampBytes, ...encrypted]);
  }

  /// Decode polymorphic string
  static String polymorphicDecode(String encoded) {
    try {
      final bytes = base64.decode(encoded);

      // Extract timestamp
      final timestamp =
          (bytes[0] << 24) | (bytes[1] << 16) | (bytes[2] << 8) | bytes[3];

      final key = timestamp % 256;
      final encrypted = bytes.sublist(4);
      final decrypted = encrypted.map((b) => b ^ key).toList();

      return utf8.decode(decrypted);
    } catch (e) {
      debugPrint('Polymorphic decode error: $e');
      return '';
    }
  }
}

/// String extension for easy obfuscation
extension ObfuscatedString on String {
  /// Obfuscate this string
  String obfuscate() => CodeObfuscation.obfuscateString(this);

  /// Deobfuscate this string
  String deobfuscate() => CodeObfuscation.deobfuscateString(this);

  /// Polymorphic encode
  String polyEncode() => CodeObfuscation.polymorphicEncode(this);

  /// Polymorphic decode
  String polyDecode() => CodeObfuscation.polymorphicDecode(this);
}
