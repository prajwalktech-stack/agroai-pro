import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Backup SMS Service - Sends OTP when Firebase Phone Auth fails
/// Supports multiple providers: MSG91 (India), Twilio (Global), Fast2SMS (India)
class BackupSmsService {
  static const String _otpPrefix = 'backup_otp_';
  static const int _otpLength = 6;
  static const Duration _otpExpiry = Duration(minutes: 5);

  // ============================================================================
  // SMS Provider Credentials - Add your API keys here
  // ============================================================================

  /// MSG91 API Key (Recommended for India)
  /// Get from: https://msg91.com/
  /// Free: 100 SMS credits on signup
  static const String msg91ApiKey = String.fromEnvironment(
    'MSG91_API_KEY',
    defaultValue: '', // Add your MSG91 API key
  );

  /// MSG91 Template ID (Create template in MSG91 dashboard)
  static const String msg91TemplateId = String.fromEnvironment(
    'MSG91_TEMPLATE_ID',
    defaultValue: '', // Add your template ID after creating template
  );

  /// Twilio Account SID (Global SMS provider)
  /// Get from: https://www.twilio.com/console
  /// Free: Trial credits available
  static const String twilioAccountSid = String.fromEnvironment(
    'TWILIO_ACCOUNT_SID',
    defaultValue: '', // Add your Twilio Account SID
  );

  /// Twilio Auth Token
  static const String twilioAuthToken = String.fromEnvironment(
    'TWILIO_AUTH_TOKEN',
    defaultValue: '', // Add your Twilio Auth Token
  );

  /// Twilio Phone Number (Format: +1234567890)
  static const String twilioPhoneNumber = String.fromEnvironment(
    'TWILIO_PHONE_NUMBER',
    defaultValue: '', // Add your Twilio phone number
  );

  /// Fast2SMS API Key (India only - backup option)
  /// Get from: https://www.fast2sms.com/
  static const String fast2smsApiKey = String.fromEnvironment(
    'FAST2SMS_API_KEY',
    defaultValue: '', // Add your Fast2SMS API key
  );

  // ============================================================================
  // OTP Generation & Storage
  // ============================================================================

  /// Generate a random 6-digit OTP
  static String _generateOtp() {
    final random = Random.secure();
    return List.generate(_otpLength, (_) => random.nextInt(10)).join();
  }

  /// Store OTP with expiry timestamp
  static Future<void> _storeOtp(String phoneNumber, String otp) async {
    final prefs = await SharedPreferences.getInstance();
    final data = {
      'otp': otp,
      'expiry': DateTime.now().add(_otpExpiry).millisecondsSinceEpoch,
      'attempts': 0,
    };
    await prefs.setString('$_otpPrefix$phoneNumber', jsonEncode(data));
    // ignore: avoid_print
    print('📝 Stored OTP for $phoneNumber (expires in 5 minutes)');
  }

  /// Verify OTP against stored value
  static Future<bool> verifyOtp(String phoneNumber, String enteredOtp) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_otpPrefix$phoneNumber';
      final storedData = prefs.getString(key);

      if (storedData == null) {
        // ignore: avoid_print
        print('❌ No OTP found for $phoneNumber');
        return false;
      }

      final data = jsonDecode(storedData) as Map<String, dynamic>;
      final storedOtp = data['otp'] as String;
      final expiry = data['expiry'] as int;
      final attempts = (data['attempts'] as int?) ?? 0;

      // Check expiry
      if (DateTime.now().millisecondsSinceEpoch > expiry) {
        await prefs.remove(key);
        // ignore: avoid_print
        print('❌ OTP expired for $phoneNumber');
        return false;
      }

      // Check attempts (max 3)
      if (attempts >= 3) {
        await prefs.remove(key);
        // ignore: avoid_print
        print('❌ Too many attempts for $phoneNumber');
        return false;
      }

      // Verify OTP
      if (storedOtp == enteredOtp) {
        await prefs.remove(key); // Clear after successful verification
        // ignore: avoid_print
        print('✅ OTP verified successfully for $phoneNumber');
        return true;
      } else {
        // Increment attempts
        data['attempts'] = attempts + 1;
        await prefs.setString(key, jsonEncode(data));
        // ignore: avoid_print
        print('❌ Invalid OTP (${attempts + 1}/3 attempts)');
        return false;
      }
    } catch (e) {
      // ignore: avoid_print
      print('❌ OTP verification error: $e');
      return false;
    }
  }

  /// Clear OTP for phone number
  static Future<void> clearOtp(String phoneNumber) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_otpPrefix$phoneNumber');
  }

  // ============================================================================
  // SMS Sending via Multiple Providers
  // ============================================================================

  /// Send OTP SMS - Tries multiple providers in order
  /// Returns: Success message or error
  static Future<Map<String, dynamic>> sendOtp(String phoneNumber) async {
    final otp = _generateOtp();
    await _storeOtp(phoneNumber, otp);

    // Try providers in order: MSG91 → Twilio → Fast2SMS
    final providers = [
      () => _sendViaMSG91(phoneNumber, otp),
      () => _sendViaTwilio(phoneNumber, otp),
      () => _sendViaFast2SMS(phoneNumber, otp),
    ];

    for (final provider in providers) {
      try {
        final result = await provider();
        if (result['success'] == true) {
          return result;
        }
      } catch (e) {
        // Continue to next provider
        continue;
      }
    }

    return {
      'success': false,
      'error':
          'All SMS providers failed. Please check your API credentials or try Firebase phone auth.',
    };
  }

  // ============================================================================
  // MSG91 SMS Provider (Recommended for India)
  // ============================================================================

  static Future<Map<String, dynamic>> _sendViaMSG91(
    String phoneNumber,
    String otp,
  ) async {
    if (msg91ApiKey.isEmpty || msg91TemplateId.isEmpty) {
      return {
        'success': false,
        'error': 'MSG91 API key or Template ID not configured',
      };
    }

    try {
      // Remove '+' and country code for MSG91 (expects 10-digit number for India)
      final cleanNumber = phoneNumber.replaceAll('+91', '').replaceAll('+', '');

      // MSG91 OTP Send API - v5/otp/send endpoint
      final url = Uri.parse('https://control.msg91.com/api/v5/otp');

      final requestBody = {
        'template_id': msg91TemplateId,
        'mobile': cleanNumber,
        'authkey': msg91ApiKey,
        'otp': otp,
        'otp_expiry': '5', // 5 minutes as string
      };

      // ignore: avoid_print
      print('🔄 MSG91: Sending OTP to $cleanNumber');
      // ignore: avoid_print
      print('📝 MSG91: Template ID: $msg91TemplateId');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'authkey': msg91ApiKey},
        body: jsonEncode(requestBody),
      );

      // ignore: avoid_print
      print('📡 MSG91 Response: ${response.statusCode}');
      // ignore: avoid_print
      print('📄 MSG91 Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        if (responseData['type'] == 'success') {
          // ignore: avoid_print
          print('✅ MSG91: OTP sent successfully to $phoneNumber');
          return {
            'success': true,
            'provider': 'MSG91',
            'message': 'OTP sent successfully via MSG91',
          };
        } else {
          // ignore: avoid_print
          print('❌ MSG91 failed: ${responseData['message']}');
          return {'success': false, 'error': responseData['message']};
        }
      } else {
        // ignore: avoid_print
        print('❌ MSG91 failed: ${response.statusCode} - ${response.body}');
        return {
          'success': false,
          'error': 'MSG91 API error: ${response.statusCode}',
        };
      }
    } catch (e) {
      // ignore: avoid_print
      print('❌ MSG91 error: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================================
  // Twilio SMS Provider (Global)
  // ============================================================================

  static Future<Map<String, dynamic>> _sendViaTwilio(
    String phoneNumber,
    String otp,
  ) async {
    if (twilioAccountSid.isEmpty || twilioAuthToken.isEmpty) {
      return {'success': false, 'error': 'Twilio credentials not configured'};
    }

    try {
      final url = Uri.parse(
        'https://api.twilio.com/2010-04-01/Accounts/$twilioAccountSid/Messages.json',
      );

      final credentials = base64Encode(
        utf8.encode('$twilioAccountSid:$twilioAuthToken'),
      );

      final message =
          'Your AgroAI Pro verification code is: $otp\nValid for 5 minutes.';

      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Basic $credentials',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {'To': phoneNumber, 'From': twilioPhoneNumber, 'Body': message},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        // ignore: avoid_print
        print('✅ Twilio: OTP sent successfully to $phoneNumber');
        return {
          'success': true,
          'provider': 'Twilio',
          'message': 'OTP sent successfully',
        };
      } else {
        // ignore: avoid_print
        print('❌ Twilio failed: ${response.statusCode} - ${response.body}');
        return {'success': false, 'error': 'Twilio failed'};
      }
    } catch (e) {
      // ignore: avoid_print
      print('❌ Twilio error: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================================
  // Fast2SMS Provider (India - backup option)
  // ============================================================================

  static Future<Map<String, dynamic>> _sendViaFast2SMS(
    String phoneNumber,
    String otp,
  ) async {
    if (fast2smsApiKey.isEmpty) {
      return {'success': false, 'error': 'Fast2SMS API key not configured'};
    }

    try {
      // Remove '+91' for Fast2SMS
      final cleanNumber = phoneNumber.replaceAll('+91', '').replaceAll('+', '');

      final url = Uri.parse('https://www.fast2sms.com/dev/bulkV2');
      final message = 'Your AgroAI Pro OTP is $otp. Valid for 5 minutes.';

      final response = await http.post(
        url,
        headers: {
          'authorization': fast2smsApiKey,
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'route': 'v3',
          'sender_id': 'AGROAI',
          'message': message,
          'language': 'english',
          'flash': '0',
          'numbers': cleanNumber,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['return'] == true) {
          // ignore: avoid_print
          print('✅ Fast2SMS: OTP sent successfully to $phoneNumber');
          return {
            'success': true,
            'provider': 'Fast2SMS',
            'message': 'OTP sent successfully',
          };
        }
      }

      // ignore: avoid_print
      print('❌ Fast2SMS failed: ${response.statusCode} - ${response.body}');
      return {'success': false, 'error': 'Fast2SMS failed'};
    } catch (e) {
      // ignore: avoid_print
      print('❌ Fast2SMS error: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  // ============================================================================
  // Utility Methods
  // ============================================================================

  /// Check if any SMS provider is configured
  static bool get hasAnyProvider {
    final has =
        msg91ApiKey.isNotEmpty ||
        (twilioAccountSid.isNotEmpty && twilioAuthToken.isNotEmpty) ||
        fast2smsApiKey.isNotEmpty;

    // Debug: Print provider status
    // ignore: avoid_print
    print('📋 SMS Provider Status:');
    // ignore: avoid_print
    print(
      '   MSG91 API: ${msg91ApiKey.isNotEmpty ? "✅ ${msg91ApiKey.substring(0, 10)}..." : "❌ Empty"}',
    );
    // ignore: avoid_print
    print(
      '   MSG91 Template: ${msg91TemplateId.isNotEmpty ? "✅ $msg91TemplateId" : "❌ Empty"}',
    );
    // ignore: avoid_print
    print(
      '   Twilio: ${(twilioAccountSid.isNotEmpty && twilioAuthToken.isNotEmpty) ? "✅" : "❌"}',
    );
    // ignore: avoid_print
    print('   Fast2SMS: ${fast2smsApiKey.isNotEmpty ? "✅" : "❌"}');

    return has;
  }

  /// Get list of configured providers
  static List<String> get configuredProviders {
    final providers = <String>[];
    if (msg91ApiKey.isNotEmpty) providers.add('MSG91');
    if (twilioAccountSid.isNotEmpty && twilioAuthToken.isNotEmpty) {
      providers.add('Twilio');
    }
    if (fast2smsApiKey.isNotEmpty) providers.add('Fast2SMS');
    return providers;
  }
}
