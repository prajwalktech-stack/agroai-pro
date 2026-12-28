import 'dart:async';
import 'package:flutter/foundation.dart';
import 'encryption_service.dart';
import 'secure_storage_service.dart';
import 'security_config.dart';

/// 🔐 Security Manager
///
/// Central security management for AgroAI Pro
/// - Monitors security threats
/// - Manages encryption lifecycle
/// - Handles session security
/// - Logs security events
class SecurityManager {
  static SecurityManager? _instance;
  final EncryptionService _encryption = EncryptionService();
  final SecureStorageService _storage = SecureStorageService();

  DateTime? _lastActivity;
  Timer? _inactivityTimer;
  bool _isAppLocked = false;

  SecurityManager._internal();

  factory SecurityManager() {
    _instance ??= SecurityManager._internal();
    return _instance!;
  }

  /// Initialize security manager
  Future<void> initialize() async {
    await _encryption.initialize();
    await _storage.initialize();

    // Check device security
    final isSecure = await SecurityUtils.isDeviceSecure();
    if (!isSecure) {
      debugPrint('⚠️ Warning: Device security compromised');
    }

    // Start inactivity monitoring
    _startInactivityMonitor();

    debugPrint('✅ Security Manager initialized');
  }

  /// Record user activity
  void recordActivity() {
    _lastActivity = DateTime.now();

    if (_isAppLocked) {
      _isAppLocked = false;
    }
  }

  /// Start inactivity monitoring
  void _startInactivityMonitor() {
    _inactivityTimer?.cancel();

    _inactivityTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (_lastActivity != null) {
        final inactiveDuration = DateTime.now().difference(_lastActivity!);

        if (inactiveDuration >= SecurityConfig.inactivityTimeout) {
          _lockApp();
        }
      }
    });
  }

  /// Lock app due to inactivity
  void _lockApp() {
    _isAppLocked = true;
    debugPrint('🔒 App locked due to inactivity');
    // Trigger app lock screen
  }

  /// Check if app is locked
  bool get isAppLocked => _isAppLocked;

  /// Unlock app
  Future<bool> unlockApp(String password) async {
    // Verify password
    final isValid = await _storage.verifyCredentials('user', password);

    if (isValid) {
      _isAppLocked = false;
      recordActivity();
      return true;
    }

    return false;
  }

  /// Log security event
  void logSecurityEvent(String event, {String? details}) {
    final timestamp = DateTime.now().toIso8601String();
    debugPrint('🔐 [$timestamp] Security Event: $event ${details ?? ""}');

    // In production, send to secure logging service
  }

  /// Check for security threats
  Future<List<String>> checkSecurityThreats() async {
    final threats = <String>[];

    // Check device security
    final isSecure = await SecurityUtils.isDeviceSecure();
    if (!isSecure) {
      threats.add('Device is rooted/jailbroken');
    }

    // Check screen recording
    final isRecording = await SecurityUtils.isScreenRecording();
    if (isRecording) {
      threats.add('Screen recording detected');
    }

    // Check debug mode
    if (SecurityUtils.isDebugMode()) {
      threats.add('App is running in debug mode');
    }

    return threats;
  }

  /// Securely delete user data
  Future<void> deleteUserData() async {
    try {
      // Clear all encrypted storage
      await _storage.clearAllSecureData();

      // Clear encryption keys
      await _encryption.clearAllSecureData();

      logSecurityEvent('User data deleted');
      debugPrint('✅ All user data securely deleted');
    } catch (e) {
      logSecurityEvent('Data deletion failed', details: e.toString());
      rethrow;
    }
  }

  /// Export user data (GDPR compliance)
  Future<Map<String, dynamic>> exportUserData() async {
    try {
      final profile = await _storage.loadSecureProfile();

      // Return sanitized data (no passwords, tokens, etc.)
      return {
        'profile': profile,
        'exportDate': DateTime.now().toIso8601String(),
        'version': '1.0',
      };
    } catch (e) {
      logSecurityEvent('Data export failed', details: e.toString());
      rethrow;
    }
  }

  /// Dispose security manager
  void dispose() {
    _inactivityTimer?.cancel();
  }
}
