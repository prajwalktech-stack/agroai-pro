// Auth Flow Screen with Three-Tier Translation System
// Uses UnifiedTranslationService: Google → Azure → Offline Fallback
// Supports: English, Hindi, Kannada, Telugu, Tamil (195+ phrases each)
// Local fallback translations ensure instant UI display while three-tier system
// provides dynamic translations for the rest of the app

// ignore_for_file: use_build_context_synchronously, curly_braces_in_flow_control_structures
// File contains many UI handlers that intentionally capture context or navigator
// state and use mounted checks; suppressing a couple of analyzer infos to
// reduce noise while keeping explicit runtime guards.
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_routes.dart';
import 'language_selection_screen.dart' show LocaleController;
import '../widgets/role_pill.dart';
// Voice assistant intro screen full dialog removed per new spec
import '../services/voice_assistant.dart';
import '../services/speech_commands.dart';
import 'local_store.dart';
import '../services/firebase_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_errors.dart';
import '../services/user_type_service.dart';
import '../services/translation/translation_mixin.dart';
import '../services/backup_sms_service.dart';

/// Unified auth screen with phone first, matching updated design.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

enum _AuthMode { phone, emailSignIn, emailSignUp }

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  _AuthMode _mode = _AuthMode.phone;
  bool _introSeen = true;
  late final AnimationController _badgeController;
  late final Animation<double> _badgeScaleAnim;
  bool _isFarmer = true; // role gate
  String? _role; // persisted role: 'farmer' | 'student' | 'gardening'
  bool _continuingAsGuest = false;

  // Fallback translations for auth screen
  static const Map<String, Map<String, String>> _fallbackTranslations = {
    'en': {
      'Sign in with Google': 'Sign in with Google',
      'Voice Assistant Info': 'Voice Assistant Info',
      'Voice Assistant': 'Voice Assistant',
      'Reset Voice Guidance': 'Reset Voice Guidance',
      'Enable Continuous Listening': 'Enable Continuous Listening',
      'Disable Continuous Listening': 'Disable Continuous Listening',
      'Screen intros': 'Screen intros',
      'Navigation help': 'Navigation help',
      'Button hints': 'Button hints',
      'One-time tips': 'One-time tips',
      'Got it': 'Got it',
      'Play Sample': 'Play Sample',
      'Google sign-in failed': 'Google sign-in failed',
      'Voice Commands': 'Voice Commands',
      'Create your Account': 'Create your Account',
      'Welcome to AgroAI Pro': 'Welcome to AgroAI Pro',
      'Home Gardener': 'Home Gardener',
      'Farmer': 'Farmer',
      'Student': 'Student',
      'Researcher': 'Researcher',
      'Get started with AgroAI Pro': 'Get started with AgroAI Pro',
      'Sign in to manage your farm': 'Sign in to manage your farm',
      'Email': 'Email',
      'Password': 'Password',
      'Confirm Password': 'Confirm Password',
      'Enter a valid email': 'Enter a valid email',
      'Min 6 characters': 'Min 6 characters',
      'Passwords do not match': 'Passwords do not match',
      'Sign Up': 'Sign Up',
      'Sign In': 'Sign In',
      'Sign in with Phone': 'Sign in with Phone',
      'Continue as guest': 'Continue as guest',
      'Unable to continue as guest': 'Unable to continue as guest',
      'Already have an account?  Sign In': 'Already have an account?  Sign In',
      "Don't have an account?  Register Now":
          "Don't have an account?  Register Now",
      'Unable to sign in': 'Unable to sign in',
      'Phone Number': 'Phone Number',
      'Enter 10-digit phone': 'Enter 10-digit phone',
      'OTP': 'OTP',
      'Resend': 'Resend',
      'Enter 6-digit OTP': 'Enter 6-digit OTP',
      'Send OTP': 'Send OTP',
      'Verify OTP': 'Verify OTP',
      'Sign in with Email': 'Sign in with Email',
      'Play phone sign in help': 'Play phone sign in help',
      'Repeat current instruction': 'Repeat current instruction',
      'Unable to send OTP': 'Unable to send OTP',
      'No verification ID available': 'No verification ID available',
      'OTP verification failed': 'OTP verification failed',
      'Verification email sent! Please check your inbox.':
          'Verification email sent! Please check your inbox.',
      'Verify Your Email': 'Verify Your Email',
      'We sent a verification link to:': 'We sent a verification link to:',
      'Click the link in the email to verify your account, then come back and sign in.':
          'Click the link in the email to verify your account, then come back and sign in.',
      'OK, I\'ll verify now': 'OK, I\'ll verify now',
      'Please verify your email first. Check your inbox.':
          'Please verify your email first. Check your inbox.',
      'Verification email resent!': 'Verification email resent!',
    },
    'hi': {
      'Sign in with Google': 'Google से साइन इन करें',
      'Voice Assistant Info': 'वॉयस असिस्टेंट जानकारी',
      'Voice Assistant': 'वॉयस असिस्टेंट',
      'Reset Voice Guidance': 'वॉयस मार्गदर्शन रीसेट करें',
      'Enable Continuous Listening': 'निरंतर सुनना सक्षम करें',
      'Disable Continuous Listening': 'निरंतर सुनना अक्षम करें',
      'Screen intros': 'स्क्रीन परिचय',
      'Navigation help': 'नेविगेशन सहायता',
      'Button hints': 'बटन संकेत',
      'One-time tips': 'एक बार की सुझाव',
      'Got it': 'समझ गया',
      'Play Sample': 'नमूना चलाएं',
      'Google sign-in failed': 'Google साइन इन विफल',
      'Voice Commands': 'वॉयस कमांड',
      'Create your Account': 'अपना खाता बनाएं',
      'Welcome to AgroAI Pro': 'AgroAI Pro में आपका स्वागत है',
      'Home Gardener': 'घरेलू बागवानी',
      'Farmer': 'किसान',
      'Student': 'छात्र',
      'Researcher': 'शोधकर्ता',
      'Get started with AgroAI Pro': 'AgroAI Pro के साथ शुरू करें',
      'Sign in to manage your farm':
          'अपने खेत का प्रबंधन करने के लिए साइन इन करें',
      'Email': 'ईमेल',
      'Password': 'पासवर्ड',
      'Confirm Password': 'पासवर्ड की पुष्टि करें',
      'Enter a valid email': 'एक वैध ईमेल दर्ज करें',
      'Min 6 characters': 'न्यूनतम 6 वर्ण',
      'Passwords do not match': 'पासवर्ड मेल नहीं खाते',
      'Sign Up': 'साइन अप करें',
      'Sign In': 'साइन इन करें',
      'Sign in with Phone': 'फोन से साइन इन करें',
      'Continue as guest': 'अतिथि के रूप में जारी रखें',
      'Unable to continue as guest': 'अतिथि के रूप में आगे नहीं बढ़ सके',
      'Already have an account?  Sign In': 'पहले से खाता है? साइन इन करें',
      "Don't have an account?  Register Now": 'खाता नहीं है? अभी पंजीकरण करें',
      'Unable to sign in': 'साइन इन करने में असमर्थ',
      'Phone Number': 'फोन नंबर',
      'Enter 10-digit phone': '10 अंकों का फोन दर्ज करें',
      'OTP': 'OTP',
      'Resend': 'फिर से भेजें',
      'Enter 6-digit OTP': '6 अंकों का OTP दर्ज करें',
      'Send OTP': 'OTP भेजें',
      'Verify OTP': 'OTP सत्यापित करें',
      'Sign in with Email': 'ईमेल से साइन इन करें',
      'Play phone sign in help': 'फोन साइन इन सहायता चलाएं',
      'Repeat current instruction': 'वर्तमान निर्देश दोहराएं',
      'Unable to send OTP': 'OTP भेजने में असमर्थ',
      'No verification ID available': 'कोई सत्यापन ID उपलब्ध नहीं',
      'OTP verification failed': 'OTP सत्यापन विफल',
      'Verification email sent! Please check your inbox.':
          'सत्यापन ईमेल भेजा गया! कृपया अपना इनबॉक्स जांचें।',
      'Verify Your Email': 'अपना ईमेल सत्यापित करें',
      'We sent a verification link to:': 'हमने सत्यापन लिंक भेजा है:',
      'Click the link in the email to verify your account, then come back and sign in.':
          'अपने खाते को सत्यापित करने के लिए ईमेल में लिंक पर क्लिक करें, फिर वापस आएं और साइन इन करें।',
      'OK, I\'ll verify now': 'ठीक है, मैं अभी सत्यापित करूंगा',
      'Please verify your email first. Check your inbox.':
          'कृपया पहले अपना ईमेल सत्यापित करें। अपना इनबॉक्स जांचें।',
      'Verification email resent!': 'सत्यापन ईमेल फिर से भेजा गया!',
    },
    'kn': {
      'Sign in with Google': 'Google ನಿಂದ ಸೈನ್ ಇನ್ ಮಾಡಿ',
      'Voice Assistant Info': 'ಧ್ವನಿ ಸಹಾಯಕ ಮಾಹಿತಿ',
      'Voice Assistant': 'ಧ್ವನಿ ಸಹಾಯಕ',
      'Reset Voice Guidance': 'ಧ್ವನಿ ಮಾರ್ಗದರ್ಶನ ಮರುಸೆಟ್ ಮಾಡಿ',
      'Enable Continuous Listening': 'ನಿರಂತರ ಆಲಿಸುವಿಕೆ ಸಕ್ರಿಯಗೊಳಿಸಿ',
      'Disable Continuous Listening': 'ನಿರಂತರ ಆಲಿಸುವಿಕೆ ನಿಷ್ಕ್ರಿಯಗೊಳಿಸಿ',
      'Screen intros': 'ಪರದೆ ಪರಿಚಯ',
      'Navigation help': 'ನೇವಿಗೇಶನ್ ಸಹಾಯ',
      'Button hints': 'ಬಟನ್ ಸಂಕೇತಗಳು',
      'One-time tips': 'ಒಂದು ಬಾರಿ ಸೂಚನೆಗಳು',
      'Got it': 'ಅರ್ಥವಾಯಿತು',
      'Play Sample': 'ನಮೂನೆ ಚಾಲಿಸಿ',
      'Google sign-in failed': 'Google ಸೈನ್ ಇನ್ ವಿಫಲವಾಯಿತು',
      'Voice Commands': 'ಧ್ವನಿ ಆಜ್ಞೆಗಳು',
      'Create your Account': 'ನಿಮ್ಮ ಖಾತೆಯನ್ನು ರಚಿಸಿ',
      'Welcome to AgroAI Pro': 'AgroAI Pro ಗೆ ಸ್ವಾಗತ',
      'Home Gardener': 'ಮನೆ ತೋಟಗಾರ',
      'Farmer': 'ರೈತ',
      'Student': 'ವಿದ್ಯಾರ್ಥಿ',
      'Researcher': 'ಸಂಶೋಧಕ',
      'Get started with AgroAI Pro': 'AgroAI Pro ನೊಂದಿಗೆ ಪ್ರಾರಂಭಿಸಿ',
      'Sign in to manage your farm': 'ನಿಮ್ಮ ಕೃಷಿ ನಿರ್ವಹಿಸಲು ಸೈನ್ ಇನ್ ಮಾಡಿ',
      'Email': 'ಇಮೇಲ್',
      'Password': 'ಪಾಸ್ವರ್ಡ್',
      'Confirm Password': 'ಪಾಸ್ವರ್ಡ್ ದೃಢೀಕರಿಸಿ',
      'Enter a valid email': 'ಮಾನ್ಯವಾದ ಇಮೇಲ್ ನಮೂದಿಸಿ',
      'Min 6 characters': 'ಕನಿಷ್ಠ 6 ಅಕ್ಷರಗಳು',
      'Passwords do not match': 'ಪಾಸ್ವರ್ಡ್ಗಳು ಹೊಂದಿಕೆಯಾಗುತ್ತಿಲ್ಲ',
      'Sign Up': 'ಸೈನ್ ಅಪ್ ಮಾಡಿ',
      'Sign In': 'ಸೈನ್ ಇನ್ ಮಾಡಿ',
      'Sign in with Phone': 'ಫೋನ್ನಿಂದ ಸೈನ್ ಇನ್ ಮಾಡಿ',
      'Continue as guest': 'ಅತಿಥಿಯಾಗಿ ಮುಂದುವರಿಯಿರಿ',
      'Unable to continue as guest': 'ಅತಿಥಿಯಾಗಿ ಮುಂದುವರಿಯಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ',
      'Already have an account?  Sign In': 'ಈಗಾಗಲೇ ಖಾತೆ ಇದೆಯೇ? ಸೈನ್ ಇನ್ ಮಾಡಿ',
      "Don't have an account?  Register Now": 'ಖಾತೆ ಇಲ್ಲವೇ? ಈಗ ನೋಂದಾಯಿಸಿ',
      'Unable to sign in': 'ಸೈನ್ ಇನ್ ಮಾಡಲು ಸಾಧ್ಯವಿಲ್ಲ',
      'Phone Number': 'ಫೋನ್ ಸಂಖ್ಯೆ',
      'Enter 10-digit phone': '10 ಅಂಕಿಯ ಫೋನ್ ನಮೂದಿಸಿ',
      'OTP': 'OTP',
      'Resend': 'ಮರು ಕಳುಹಿಸಿ',
      'Enter 6-digit OTP': '6 ಅಂಕಿಯ OTP ನಮೂದಿಸಿ',
      'Send OTP': 'OTP ಕಳುಹಿಸಿ',
      'Verify OTP': 'OTP ದೃಢೀಕರಿಸಿ',
      'Sign in with Email': 'ಇಮೇಲ್ನಿಂದ ಸೈನ್ ಇನ್ ಮಾಡಿ',
      'Play phone sign in help': 'ಫೋನ್ ಸೈನ್ ಇನ್ ಸಹಾಯ ಚಲಾಯಿಸಿ',
      'Repeat current instruction': 'ಪ್ರಸ್ತುತ ಸೂಚನೆ ಪುನರಾವರ್ತಿಸಿ',
      'Unable to send OTP': 'OTP ಕಳುಹಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ',
      'No verification ID available': 'ಯಾವುದೇ ದೃಢೀಕರಣ ID ಲಭ್ಯವಿಲ್ಲ',
      'OTP verification failed': 'OTP ದೃಢೀಕರಣ ವಿಫಲವಾಗಿದೆ',
      'Verification email sent! Please check your inbox.':
          'ದೃಢೀಕರಣ ಇಮೇಲ್ ಕಳುಹಿಸಲಾಗಿದೆ! ದಯವಿಟ್ಟು ನಿಮ್ಮ ಇನ್ಬಾಕ್ಸ್ ಪರಿಶೀಲಿಸಿ।',
      'Verify Your Email': 'ನಿಮ್ಮ ಇಮೇಲ್ ದೃಢೀಕರಿಸಿ',
      'We sent a verification link to:': 'ನಾವು ದೃಢೀಕರಣ ಲಿಂಕ್ ಕಳುಹಿಸಿದ್ದೇವೆ:',
      'Click the link in the email to verify your account, then come back and sign in.':
          'ನಿಮ್ಮ ಖಾತೆಯನ್ನು ದೃಢೀಕರಿಸಲು ಇಮೇಲ್ನಲ್ಲಿರುವ ಲಿಂಕ್ ಕ್ಲಿಕ್ ಮಾಡಿ, ನಂತರ ಹಿಂತಿರುಗಿ ಸೈನ್ ಇನ್ ಮಾಡಿ।',
      'OK, I\'ll verify now': 'ಸರಿ, ನಾನು ಈಗ ದೃಢೀಕರಿಸುತ್ತೇನೆ',
      'Please verify your email first. Check your inbox.':
          'ದಯವಿಟ್ಟು ಮೊದಲು ನಿಮ್ಮ ಇಮೇಲ್ ದೃಢೀಕರಿಸಿ। ನಿಮ್ಮ ಇನ್ಬಾಕ್ಸ್ ಪರಿಶೀಲಿಸಿ।',
      'Verification email resent!': 'ದೃಢೀಕರಣ ಇಮೇಲ್ ಮರು ಕಳುಹಿಸಲಾಗಿದೆ!',
    },
    'te': {
      'Sign in with Google': 'Google తో సైన్ ఇన్ చేయండి',
      'Voice Assistant Info': 'వాయిస్ అసిస్టెంట్ సమాచారం',
      'Voice Assistant': 'వాయిస్ అసిస్టెంట్',
      'Reset Voice Guidance': 'వాయిస్ మార్గదర్శకం రీసెట్ చేయండి',
      'Enable Continuous Listening': 'నిరంతర వినడం ఎనేబుల్ చేయండి',
      'Disable Continuous Listening': 'నిరంతర వినడం నిష్క్రియం చేయండి',
      'Screen intros': 'స్క్రీన్ పరిచయాలు',
      'Navigation help': 'నావిగేషన్ సహాయం',
      'Button hints': 'బటన్ సూచనలు',
      'One-time tips': 'ఒక్క-సారి సూచనలు',
      'Got it': 'అర్ధమయ్యింది',
      'Play Sample': 'నమూనా ప్లే చేయండి',
      'Google sign-in failed': 'Google సైన్ ఇన్ విఫలమైంది',
      'Voice Commands': 'వాయిస్ కమాండ్స్',
      'Create your Account': 'మీ ఖాతాను సృష్టించండి',
      'Welcome to AgroAI Pro': 'AgroAI Pro కు స్వాగతం',
      'Home Gardener': 'ఇంటి తోటమాలి',
      'Farmer': 'రైతు',
      'Student': 'విద్యార్థి',
      'Researcher': 'పరిశోధకుడు',
      'Get started with AgroAI Pro': 'AgroAI Pro తో ప్రారంభించండి',
      'Sign in to manage your farm':
          'మీ వ్యవసాయం నిర్వహించడానికి సైన్ ఇన్ చేయండి',
      'Email': 'ఇమెయిల్',
      'Password': 'పాస్వర్డ్',
      'Confirm Password': 'పాస్వర్డ్ నిర్ధారించండి',
      'Enter a valid email': 'చెల్లుబాటు అయ్యే ఇమెయిల్ నమోదు చేయండి',
      'Min 6 characters': 'కనీసం 6 అక్షరాలు',
      'Passwords do not match': 'పాస్వర్డ్లు సరిపోలడం లేదు',
      'Sign Up': 'సైన్ అప్ చేయండి',
      'Sign In': 'సైన్ ఇన్ చేయండి',
      'Sign in with Phone': 'ఫోన్ తో సైన్ ఇన్ చేయండి',
      'Continue as guest': 'అతిథిగా కొనసాగించండి',
      'Unable to continue as guest': 'అతిథిగా కొనసాగడం సాధ్యపడలేదు',
      'Already have an account?  Sign In':
          'ఇప్పటికే ఖాతా ఉందా? సైన్ ఇన్ చేయండి',
      "Don't have an account?  Register Now":
          'ఖాతా లేదా? ఇప్పుడే నమోదు చేసుకోండి',
      'Unable to sign in': 'సైన్ ఇన్ చేయడం సాధ్యం కాలేదు',
      'Phone Number': 'ఫోన్ నంబర్',
      'Enter 10-digit phone': '10 అంకెల ఫోన్ నమోదు చేయండి',
      'OTP': 'OTP',
      'Resend': 'మళ్లీ పంపండి',
      'Enter 6-digit OTP': '6 అంకెల OTP నమోదు చేయండి',
      'Send OTP': 'OTP పంపండి',
      'Verify OTP': 'OTP ధృవీకరించండి',
      'Sign in with Email': 'ఇమెయిల్ తో సైన్ ఇన్ చేయండి',
      'Play phone sign in help': 'ఫోన్ సైన్ ఇన్ సహాయం ప్లే చేయండి',
      'Repeat current instruction': 'ప్రస్తుత సూచనను పునరావృతం చేయండి',
      'Unable to send OTP': 'OTP పంపడం సాధ్యం కాలేదు',
      'No verification ID available': 'ధృవీకరణ ID అందుబాటులో లేదు',
      'OTP verification failed': 'OTP ధృవీకరణ విఫలమైంది',
      'Verification email sent! Please check your inbox.':
          'ధృవీకరణ ఇమెయిల్ పంపబడింది! దయచేసి మీ ఇన్బాక్స్ తనిఖీ చేయండి।',
      'Verify Your Email': 'మీ ఇమెయిల్ ధృవీకరించండి',
      'We sent a verification link to:': 'మేము ధృవీకరణ లింక్ పంపాము:',
      'Click the link in the email to verify your account, then come back and sign in.':
          'మీ ఖాతాను ధృవీకరించడానికి ఇమెయిల్లోని లింక్ క్లిక్ చేయండి, ఆపై తిరిగి వచ్చి సైన్ ఇన్ చేయండి।',
      'OK, I\'ll verify now': 'సరే, నేను ఇప్పుడు ధృవీకరిస్తాను',
      'Please verify your email first. Check your inbox.':
          'దయచేసి మొదట మీ ఇమెయిల్ ధృవీకరించండి। మీ ఇన్బాక్స్ తనిఖీ చేయండి।',
      'Verification email resent!': 'ధృవీకరణ ఇమెయిల్ మళ్లీ పంపబడింది!',
    },
    'ta': {
      'Sign in with Google': 'Google உடன் உள்நுழையவும்',
      'Voice Assistant Info': 'குரல் உதவியாளர் தகவல்',
      'Voice Assistant': 'குரல் உதவியாளர்',
      'Reset Voice Guidance': 'குரல் வழிகாட்டலை மீட்டுமைக்கவும்',
      'Enable Continuous Listening': 'தொடர்ச்சியாக கேட்பதை இயக்கவும்',
      'Disable Continuous Listening': 'தொடர்ச்சியாக கேட்பதை முடக்கவும்',
      'Screen intros': 'திரை அறிமுகங்கள்',
      'Navigation help': 'வழிகாட்டல் உதவி',
      'Button hints': 'புட்டன் குறிப்புகள்',
      'One-time tips': 'ஒரு-முறை உத்திகள்',
      'Got it': 'அர்த்தமானது',
      'Play Sample': 'மாதிரியை இயக்கவும்',
      'Google sign-in failed': 'Google உள்நுழைவு தோல்வி',
      'Voice Commands': 'குரல் கட்டளைகள்',
      'Create your Account': 'உங்கள் கணக்கை உருவாக்கவும்',
      'Welcome to AgroAI Pro': 'AgroAI Pro க்கு வரவேற்கிறோம்',
      'Home Gardener': 'வீட்டு தோட்டக்காரர்',
      'Farmer': 'விவசாயி',
      'Student': 'மாணவர்',
      'Researcher': 'ஆராய்ச்சியாளர்',
      'Get started with AgroAI Pro': 'AgroAI Pro உடன் தொடங்குங்கள்',
      'Sign in to manage your farm': 'உங்கள் பண்ணையை நிர்வகிக்க உள்நுழையவும்',
      'Email': 'மின்னஞ்சல்',
      'Password': 'கடவுச்சொல்',
      'Confirm Password': 'கடவுச்சொல்லை உறுதிப்படுத்தவும்',
      'Enter a valid email': 'சரியான மின்னஞ்சலை உள்ளிடவும்',
      'Min 6 characters': 'குறைந்தது 6 எழுத்துகள்',
      'Passwords do not match': 'கடவுச்சொற்கள் பொருந்தவில்லை',
      'Sign Up': 'பதிவு செய்யவும்',
      'Sign In': 'உள்நுழையவும்',
      'Sign in with Phone': 'தொலைபேசி மூலம் உள்நுழையவும்',
      'Continue as guest': 'விருந்தினராகத் தொடரவும்',
      'Unable to continue as guest': 'விருந்தினராகத் தொடர முடியவில்லை',
      'Already have an account?  Sign In':
          'ஏற்கனவே கணக்கு உள்ளதா? உள்நுழையவும்',
      "Don't have an account?  Register Now":
          'கணக்கு இல்லையா? இப்போது பதிவு செய்யவும்',
      'Unable to sign in': 'உள்நுழைய முடியவில்லை',
      'Phone Number': 'தொலைபேசி எண்',
      'Enter 10-digit phone': '10 இலக்க தொலைபேசி எண்ணை உள்ளிடவும்',
      'OTP': 'OTP',
      'Resend': 'மீண்டும் அனுப்பவும்',
      'Enter 6-digit OTP': '6 இலக்க OTP உள்ளிடவும்',
      'Send OTP': 'OTP அனுப்பவும்',
      'Verify OTP': 'OTP சரிபார்க்கவும்',
      'Sign in with Email': 'மின்னஞ்சல் மூலம் உள்நுழையவும்',
      'Play phone sign in help': 'தொலைபேசி உள்நுழைவு உதவியை இயக்கவும்',
      'Repeat current instruction': 'தற்போதைய வழிமுறையை மீண்டும் செய்யவும்',
      'Unable to send OTP': 'OTP அனுப்ப முடியவில்லை',
      'No verification ID available': 'சரிபார்ப்பு ID கிடைக்கவில்லை',
      'OTP verification failed': 'OTP சரிபார்ப்பு தோல்வி',
      'Verification email sent! Please check your inbox.':
          'சரிபார்ப்பு மின்னஞ்சல் அனுப்பப்பட்டது! உங்கள் இன்பாக்ஸை சரிபார்க்கவும்।',
      'Verify Your Email': 'உங்கள் மின்னஞ்சலை சரிபார்க்கவும்',
      'We sent a verification link to:':
          'நாங்கள் சரிபார்ப்பு இணைப்பை அனுப்பினோம்:',
      'Click the link in the email to verify your account, then come back and sign in.':
          'உங்கள் கணக்கை சரிபார்க்க மின்னஞ்சலில் உள்ள இணைப்பை கிளிக் செய்யவும், பின்னர் திரும்பி வந்து உள்நுழையவும்।',
      'OK, I\'ll verify now': 'சரி, நான் இப்போது சரிபார்க்கிறேன்',
      'Please verify your email first. Check your inbox.':
          'முதலில் உங்கள் மின்னஞ்சலை சரிபார்க்கவும்। உங்கள் இன்பாக்ஸை சரிபார்க்கவும்।',
      'Verification email resent!':
          'சரிபார்ப்பு மின்னஞ்சல் மீண்டும் அனுப்பப்பட்டது!',
    },
  };

  String _translate(String text) {
    // Use local fallback translations for instant UI display
    // The three-tier translation system (Google → Azure → Fallback) is used
    // via TranslationMixin for dynamic content throughout the app
    final locale = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    return _fallbackTranslations[locale]?[text] ?? text;
  }

  Future<void> _loadRole() async {
    final role = await LocalStore.getUserRole();
    final farmer = role == null || role == 'farmer';
    if (!farmer && VoiceAssistant.instance.isEnabled) {
      await VoiceAssistant.instance.setEnabled(false);
    }
    if (mounted) {
      setState(() {
        _isFarmer = farmer;
        _role = role;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _loadRole();
    _loadIntroSeen();
    // Preload translations after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _preloadTranslations();
    });
    _badgeController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 1200),
          lowerBound: 0.0,
          upperBound: 1.0,
        )..addStatusListener((s) {
          if (s == AnimationStatus.completed) {
            _badgeController.reverse();
          } else if (s == AnimationStatus.dismissed) {
            if (!_introSeen) _badgeController.forward();
          }
        });
    _badgeScaleAnim = Tween<double>(
      begin: 1.0,
      end: 1.35,
    ).chain(CurveTween(curve: Curves.easeInOut)).animate(_badgeController);
    _badgeController.forward();
    // Speech command subscription
    SpeechCommandService.instance.commands.listen((cmd) {
      if (!mounted) return;
      final code = Localizations.localeOf(context).languageCode;
      switch (cmd) {
        case SpeechCommandType.phone:
          _setMode(_AuthMode.phone);
          VoiceAssistant.instance.speakKey(
            'auth_phone_number_enter_prompt',
            locale: code,
          );
          break;
        case SpeechCommandType.email:
          _setMode(_AuthMode.emailSignIn);
          break;
        case SpeechCommandType.back:
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
          break;
        case SpeechCommandType.resend:
          // Find phone form state and trigger resend
          if (_mode == _AuthMode.phone) {
            // Use a post frame to ensure context tree stable
            WidgetsBinding.instance.addPostFrameCallback((_) {
              final state = context.findAncestorStateOfType<_PhoneFormState>();
              state?._resendOtpVoice();
            });
          }
          break;
        case SpeechCommandType.toggleContinuousOn:
          SpeechCommandService.instance.setContinuous(true, locale: code);
          break;
        case SpeechCommandType.toggleContinuousOff:
          SpeechCommandService.instance.setContinuous(false, locale: code);
          break;
        default:
          break;
      }
      setState(() {});
    });
    // Apply saved continuous listening preference
    _applySavedContinuous();
  }

  Future<void> _preloadTranslations() async {
    // Three-Tier Translation System Preloading
    // All auth-related translations are loaded through the priority chain:
    // 1️⃣ Google Cloud Translation (Primary - Premium quality)
    // 2️⃣ Azure Translator (Secondary - Free tier 2M chars/month)
    // 3️⃣ Static Offline Fallback (Tertiary - 195+ phrases per language)
    //
    // TranslationMixin automatically uses UnifiedTranslationService
    await preloadTranslations([
      // Google sign-in & voice assistant
      'Sign in with Google',
      'Voice Assistant Info',
      'Voice Assistant',
      'Reset Voice Guidance',
      'Enable Continuous Listening',
      'Disable Continuous Listening',
      'Screen intros',
      'Navigation help',
      'Button hints',
      'One-time tips',
      'Got it',
      'Play Sample',
      'Google sign-in failed',
      'Voice Commands',

      // Account creation & welcome
      'Create your Account',
      'Welcome to AgroAI Pro',
      'Home Gardener',
      'Farmer',
      'Student',
      'Researcher',
      'Get started with AgroAI Pro',
      'Sign in to manage your farm',

      // Email authentication
      'Email',
      'Password',
      'Confirm Password',
      'Enter a valid email',
      'Min 6 characters',
      'Passwords do not match',
      'Sign Up',
      'Sign In',
      'Sign in with Email',
      'Already have an account?  Sign In',
      "Don't have an account?  Register Now",

      // Phone authentication
      'Sign in with Phone',
      'Phone Number',
      'Enter 10-digit phone',
      'OTP',
      'Resend',
      'Enter 6-digit OTP',
      'Send OTP',
      'Verify OTP',

      // Error messages & help
      'Unable to sign in',
      'Unable to send OTP',
      'No verification ID available',
      'OTP verification failed',
      'Play phone sign in help',
      'Repeat current instruction',

      // Additional common phrases
      'Continue',
      'Back',
      'Cancel',
      'Submit',
      'Loading',
      'Error',
      'Success',
    ]);
  }

  Future<void> _applySavedContinuous() async {
    final saved = await LocalStore.isContinuousListeningEnabled();
    if (saved) {
      final code =
          WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      SpeechCommandService.instance.setContinuous(true, locale: code);
    }
  }

  Future<void> _loadIntroSeen() async {
    final seen = await LocalStore.isVoiceIntroSeen();
    if (mounted) setState(() => _introSeen = seen);
  }

  void _setMode(_AuthMode m) => setState(() => _mode = m);

  Future<void> _continueAsGuest() async {
    if (_continuingAsGuest) return;
    setState(() => _continuingAsGuest = true);

    try {
      final role = _role ?? await LocalStore.getUserRole() ?? 'farmer';
      await LocalStore.setUserRole(role);
      await LocalStore.setVoiceIntroSeen(true);
      await LocalStore.setSpeechIntroSeen(true);
      if (!mounted) return;

      final destination = switch (role) {
        'student' => AppRoutes.studentHome,
        'gardening' => AppRoutes.gardeningHome,
        _ => AppRoutes.home,
      };
      unawaited(
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(destination, (route) => false),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _continuingAsGuest = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_translate('Unable to continue as guest'))),
      );
    }
  }

  Future<void> _goToProfileSetup() async {
    final role = await LocalStore.getUserRole();
    final user = FirebaseService.auth.currentUser;

    if (user == null || role == null || !mounted) return;

    // Fetch user profile from Firebase to check if data exists
    final firebaseProfile = await UserTypeService.fetchUserProfile(
      userId: user.uid,
      userType: role,
    );

    // Check if profile setup is complete (has crops/plants selected)
    final hasCompletedSetup = await UserTypeService.hasCompletedProfileSetup(
      userId: user.uid,
      userType: role,
    );

    if (!mounted) return;

    // If user has completed setup, navigate directly to appropriate screen
    if (hasCompletedSetup && firebaseProfile != null) {
      // Sync Firebase data to local storage
      await LocalStore.saveProfile(firebaseProfile);

      // Check if post-onboarding was seen
      final prefs = await SharedPreferences.getInstance();

      switch (role) {
        case 'farmer':
          final seen = prefs.getBool('onboarding.postCrop.seen') ?? false;
          if (!mounted) return;
          if (seen) {
            // Already seen onboarding, go to home
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil(AppRoutes.home, (r) => false);
          } else {
            // Show post-onboarding cards
            Navigator.of(context).pushNamed(AppRoutes.cropSelection);
          }
          break;

        case 'student':
          final seen = prefs.getBool('onboarding.postStudent.seen') ?? false;
          if (!mounted) return;
          if (seen) {
            // Already seen onboarding, go to home
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil(AppRoutes.studentHome, (r) => false);
          } else {
            // Show post-onboarding cards - clear navigation stack
            Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.medicalCropSelection,
              (r) => false,
            );
          }
          break;

        case 'gardening':
          final seen = prefs.getBool('onboarding.postGardening.seen') ?? false;
          if (!mounted) return;
          if (seen) {
            // Already seen onboarding, go to home
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil(AppRoutes.gardeningHome, (r) => false);
          } else {
            // Show post-onboarding cards - pass isFirstTimeSetup: true
            Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.gardeningCropsSelection,
              (r) => false,
              arguments: {'isFirstTimeSetup': true},
            );
          }
          break;

        default:
          Navigator.of(context).pushNamed(AppRoutes.home);
      }
    } else {
      // User is new or hasn't completed profile setup
      // Navigate to profile setup flow - clear navigation stack
      if (role == 'gardening') {
        Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.gardeningCropsSelection,
          (r) => false,
          arguments: {'isFirstTimeSetup': true},
        );
      } else if (role == 'student') {
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(AppRoutes.medicalCropSelection, (r) => false);
      } else {
        // Farmer - go to profile setup
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(AppRoutes.profileSetup, (r) => false);
      }
    }
  }

  @override
  void dispose() {
    _badgeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget buildChild() {
      switch (_mode) {
        case _AuthMode.phone:
          return _PhoneForm(
            key: const ValueKey('phone'),
            onSwitchEmail: () => _setMode(_AuthMode.emailSignIn),
            isFarmer: _isFarmer,
            role: _role,
          );
        case _AuthMode.emailSignIn:
          return _EmailForm(
            key: const ValueKey('emailSignIn'),
            isSignUp: false,
            onToggle: () => _setMode(_AuthMode.emailSignUp),
            onBackToPhone: () => _setMode(_AuthMode.phone),
            isFarmer: _isFarmer,
            role: _role,
          );
        case _AuthMode.emailSignUp:
          return _EmailForm(
            key: const ValueKey('emailSignUp'),
            isSignUp: true,
            onToggle: () => _setMode(_AuthMode.emailSignIn),
            onBackToPhone: () => _setMode(_AuthMode.phone),
            isFarmer: _isFarmer,
            role: _role,
          );
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.of(context).canPop()) Navigator.of(context).pop();
          },
        ),
        actions: [
          // Top-level quick Google sign-in action (async allowed here)
          IconButton(
            icon: const Icon(Icons.g_mobiledata),
            tooltip: _translate('Sign in with Google'),
            onPressed: () async {
              try {
                final cred = await FirebaseService.signInWithGoogle();
                if (cred == null) return; // cancelled
                final user = cred.user;
                if (user != null) {
                  // Validate cross-collection for Google sign-in
                  final targetCollection = UserTypeService.getRoleCollection(
                    _role ?? 'farmer',
                  );
                  final validationError =
                      await UserTypeService.validateCrossCollection(
                        email: user.email,
                        targetCollection: targetCollection,
                      );

                  if (validationError != null) {
                    final messenger = ScaffoldMessenger.of(context);
                    messenger.showSnackBar(
                      SnackBar(content: Text(validationError)),
                    );
                    await user
                        .delete(); // Delete the newly created Google account
                    return;
                  }

                  final profile = {
                    'email': user.email,
                    'authProvider': 'google',
                    'uid': user.uid,
                    'displayName': user.displayName,
                  };
                  await LocalStore.saveProfile(profile);

                  // Save to correct collection based on user type
                  await UserTypeService.saveUserProfile(
                    userId: user.uid,
                    profileData: profile,
                    userType: _role ?? 'farmer',
                  );

                  if (mounted)
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _goToProfileSetup();
                    });
                }
              } catch (e) {
                final messenger = ScaffoldMessenger.of(context);
                messenger.showSnackBar(
                  SnackBar(content: Text(_translate('Google sign-in failed'))),
                );
              }
            },
          ),
          if (_isFarmer)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    tooltip: _translate('Voice Assistant Info'),
                    icon: const Icon(Icons.record_voice_over_outlined),
                    onPressed: () async {
                      _showAssistantInfoSheet(context);
                    },
                  ),
                  if (!_introSeen)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: ScaleTransition(
                        scale: _badgeScaleAnim,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.error,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Theme.of(
                                  context,
                                ).colorScheme.error.withValues(alpha: 0.5),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (_isFarmer)
            PopupMenuButton<String>(
              onSelected: (value) async {
                final code = Localizations.localeOf(context).languageCode;
                if (value == 'reset') {
                  VoiceAssistant.instance.resetCooldowns();
                  await LocalStore.clearProfileSpokenFields();
                  if (VoiceAssistant.instance.isEnabled) {
                    VoiceAssistant.instance.speakKey(
                      'voice_guidance_reset_done',
                      locale: code,
                    );
                  }
                } else if (value == 'continuous') {
                  final enable = !SpeechCommandService.instance.isContinuous;
                  await LocalStore.setContinuousListeningEnabled(enable);
                  SpeechCommandService.instance.setContinuous(
                    enable,
                    locale: code,
                  );
                  setState(() {});
                }
              },
              itemBuilder: (ctx) => [
                PopupMenuItem(
                  value: 'reset',
                  child: Text(_translate('Reset Voice Guidance')),
                ),
                PopupMenuItem(
                  value: 'continuous',
                  child: Text(
                    SpeechCommandService.instance.isContinuous
                        ? _translate('Disable Continuous Listening')
                        : _translate('Enable Continuous Listening'),
                  ),
                ),
              ],
            ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        transitionBuilder: (child, animation) {
          final offsetAnim =
              Tween<Offset>(
                begin: const Offset(0.1, 0),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              );
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: offsetAnim, child: child),
          );
        },
        child: buildChild(),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: OutlinedButton.icon(
            onPressed: _continuingAsGuest ? null : _continueAsGuest,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            icon: _continuingAsGuest
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.explore_outlined),
            label: Text(_translate('Continue as guest')),
          ),
        ),
      ),
    );
  }

  void _showAssistantInfoSheet(BuildContext context) async {
    final locale = Localizations.localeOf(context).languageCode;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.record_voice_over_outlined, size: 28),
                    const SizedBox(width: 12),
                    Text(
                      _translate('Voice Assistant'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  _assistantDescription(locale),
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.black87),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FeatureChip(
                      icon: Icons.login,
                      label: _translate('Screen intros'),
                    ),
                    _FeatureChip(
                      icon: Icons.explore_outlined,
                      label: _translate('Navigation help'),
                    ),
                    _FeatureChip(
                      icon: Icons.touch_app_outlined,
                      label: _translate('Button hints'),
                    ),
                    _FeatureChip(
                      icon: Icons.timer,
                      label: _translate('One-time tips'),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: () async {
                    final nav = Navigator.of(ctx);
                    await LocalStore.setVoiceIntroSeen(true);
                    if (!mounted) return;
                    setState(() => _introSeen = true);
                    nav.pop();
                  },
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(_translate('Got it')),
                ),
                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: () => VoiceAssistant.instance.speakKey(
                    'voice_assistant_help',
                    locale: locale,
                  ),
                  icon: const Icon(Icons.volume_up_outlined),
                  label: Text(_translate('Play Sample')),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _assistantDescription(String locale) {
    const map = {
      'en':
          'Hear quick intros and guidance on each screen. Tap the speaker icon anytime for contextual help.',
      'hi':
          'हर स्क्रीन पर त्वरित परिचय और मार्गदर्शन सुनें। संदर्भ सहायता के लिए किसी भी समय स्पीकर आइकन टैप करें।',
      'kn':
          'ಪ್ರತಿ ಪರದೆಯಲ್ಲೂ ಕ್ಷಿಪ್ರ ಪರಿಚಯ ಹಾಗೂ ಮಾರ್ಗದರ್ಶನ ಕೇಳಿ. ಸಂದರ್ಭ ಸಹಾಯಕ್ಕಾಗಿ ಯಾವಾಗ ಬೇಕಾದರೂ ಸ್ಪೀಕರ್ ಐಕಾನ್ ಒತ್ತಿ.',
      'te':
          'ప్రతి స్క్రీన్ పై త్వరిత పరిచయాలు మరియు మార్గనిర్దేశం వినండి. సందర్భ సహాయం కోసం ఎప్పుడు అయినా స్పీకర్ ఐకాన్‌ను తట్టండి.',
      'ta':
          'ஒவ்வொரு திரையிலும் விரைவான அறிமுகம் மற்றும் வழிகாட்டுதலைக் கேளுங்கள். தேவையான போது ஸ்பீக்கர் ஐகானை தட்டவும்.',
    };
    return map[locale] ?? map['en']!;
  }
}

// Small green role chip used on welcome headings.
// ... role chips now use the shared RoleChoice widget

class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _FeatureChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: cs.surfaceContainerHighest,
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: cs.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _EmailForm extends StatefulWidget {
  final bool isSignUp;
  final VoidCallback onToggle; // switch between sign in/up
  final VoidCallback onBackToPhone;
  final bool isFarmer;
  final String? role;
  const _EmailForm({
    super.key,
    this.isSignUp = false,
    required this.onToggle,
    required this.onBackToPhone,
    required this.isFarmer,
    this.role,
  });

  @override
  State<_EmailForm> createState() => _EmailFormState();
}

class _EmailFormState extends State<_EmailForm> with TranslationMixin {
  final _form = GlobalKey<FormState>();

  String _translate(String text) {
    // Use local fallback translations for instant UI display
    // Three-tier system (Google → Azure → Fallback) is active via TranslationMixin
    final locale = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    return _AuthScreenState._fallbackTranslations[locale]?[text] ?? text;
  }

  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _submitting = false;
  bool _showPassword = false;
  bool _showConfirm = false;
  late final FocusNode _emailFocus;
  late final FocusNode _passwordFocus;
  late final FocusNode _confirmFocus;
  bool _spokenIntro = false;
  Timer? _focusDebounce;
  bool _spokeValidEmail = false;
  bool _spokeSigningIn = false;
  bool _spokeCreating = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _focusDebounce?.cancel();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _emailFocus = FocusNode();
    _passwordFocus = FocusNode();
    _confirmFocus = FocusNode();
    _emailFocus.addListener(_handleFocusChange);
    _passwordFocus.addListener(_handleFocusChange);
    _confirmFocus.addListener(_handleFocusChange);
    // Delay to allow build & locale
    WidgetsBinding.instance.addPostFrameCallback((_) => _speakIntro());
  }

  void _handleFocusChange() {
    if (!VoiceAssistant.instance.isEnabled) return;
    final code = Localizations.localeOf(context).languageCode;
    _focusDebounce?.cancel();
    _focusDebounce = Timer(const Duration(milliseconds: 180), () {
      if (_emailFocus.hasFocus) {
        VoiceAssistant.instance.speakKey('email_focus', locale: code);
      } else if (_passwordFocus.hasFocus) {
        VoiceAssistant.instance.speakKey('password_focus', locale: code);
      } else if (_confirmFocus.hasFocus) {
        VoiceAssistant.instance.speak(
          code == 'en' ? 'Re enter your password to confirm' : '',
          locale: code,
        );
      }
    });
  }

  Future<void> _speakIntro() async {
    if (_spokenIntro) return;
    if (!widget.isFarmer) return; // skip for non-farmer roles
    final code = Localizations.localeOf(context).languageCode;
    if (VoiceAssistant.instance.isEnabled) {
      await VoiceAssistant.instance.speakKeyOnce('auth_intro', locale: code);
    }
    _spokenIntro = true;
  }

  Future<void> _goToProfileSetup() async {
    final role = await LocalStore.getUserRole();
    final user = FirebaseService.auth.currentUser;

    if (user == null || role == null || !mounted) return;

    // Fetch user profile from Firebase to check if data exists
    final firebaseProfile = await UserTypeService.fetchUserProfile(
      userId: user.uid,
      userType: role,
    );

    // Check if profile setup is complete (has crops/plants selected)
    final hasCompletedSetup = await UserTypeService.hasCompletedProfileSetup(
      userId: user.uid,
      userType: role,
    );

    if (!mounted) return;

    // If user has completed setup, navigate directly to appropriate screen
    if (hasCompletedSetup && firebaseProfile != null) {
      // Sync Firebase data to local storage
      await LocalStore.saveProfile(firebaseProfile);

      // Check if post-onboarding was seen
      final prefs = await SharedPreferences.getInstance();

      switch (role) {
        case 'farmer':
          final seen = prefs.getBool('onboarding.postCrop.seen') ?? false;
          if (!mounted) return;
          if (seen) {
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil(AppRoutes.home, (r) => false);
          } else {
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil(AppRoutes.cropSelection, (r) => false);
          }
          break;

        case 'student':
          final seen = prefs.getBool('onboarding.postStudent.seen') ?? false;
          if (!mounted) return;
          if (seen) {
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil(AppRoutes.studentHome, (r) => false);
          } else {
            Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.medicalCropSelection,
              (r) => false,
            );
          }
          break;

        case 'gardening':
          final seen = prefs.getBool('onboarding.postGardening.seen') ?? false;
          if (!mounted) return;
          if (seen) {
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil(AppRoutes.gardeningHome, (r) => false);
          } else {
            Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.gardeningCropsSelection,
              (r) => false,
              arguments: {'isFirstTimeSetup': true},
            );
          }
          break;

        default:
          Navigator.of(context).pushNamed(AppRoutes.home);
      }
    } else {
      // User is new or hasn't completed profile setup - clear navigation stack
      if (role == 'gardening') {
        Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.gardeningCropsSelection,
          (r) => false,
          arguments: {'isFirstTimeSetup': true},
        );
      } else if (role == 'student') {
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(AppRoutes.medicalCropSelection, (r) => false);
      } else {
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(AppRoutes.profileSetup, (r) => false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isUp = widget.isSignUp;
    return SafeArea(
      child: Form(
        key: _form,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              children: [
                if (widget.isFarmer) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip: _translate('Voice Commands'),
                        icon: Icon(
                          SpeechCommandService.instance.isListening
                              ? Icons.mic
                              : Icons.mic_none,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        onPressed: () async {
                          final code = Localizations.localeOf(
                            context,
                          ).languageCode;
                          if (SpeechCommandService.instance.isListening) {
                            await SpeechCommandService.instance.stop();
                          } else {
                            await SpeechCommandService.instance.init(
                              locale: code,
                            );
                            await SpeechCommandService.instance.startListening(
                              locale: code,
                            );
                          }
                          if (mounted) setState(() {});
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                  isUp
                      ? _translate('Create your Account')
                      : _translate('Welcome to AgroAI Pro'),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.center,
                  child: widget.role == 'gardening'
                      ? RolePill(
                          roleKey: 'gardening',
                          label: _translate('Home Gardener'),
                          icon: Icons.yard_outlined,
                          selected: true,
                        )
                      : (widget.isFarmer
                            ? RolePill(
                                roleKey: 'farmer',
                                label: _translate('Farmer'),
                                icon: Icons.agriculture_outlined,
                                selected: true,
                              )
                            : const SizedBox.shrink()),
                ),
                const SizedBox(height: 8),
                Text(
                  isUp
                      ? _translate('Get started with AgroAI Pro')
                      : _translate('Sign in to manage your farm'),
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.black54),
                ),
                const SizedBox(height: 28),
                TextFormField(
                  controller: _email,
                  focusNode: _emailFocus,
                  decoration: InputDecoration(
                    labelText: _translate('Email'),
                    prefixIcon: const Icon(Icons.mail_outline),
                    border: const OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => (v == null || !v.contains('@'))
                      ? _translate('Enter a valid email')
                      : null,
                  onChanged: (v) {
                    if (!VoiceAssistant.instance.isEnabled) return;
                    if (_spokeValidEmail) return;
                    final code = Localizations.localeOf(context).languageCode;
                    if (v.contains('@') && v.contains('.')) {
                      _spokeValidEmail = true;
                      VoiceAssistant.instance.speakKey(
                        'email_valid_enter_password',
                        locale: code,
                      );
                    }
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  focusNode: _passwordFocus,
                  decoration: InputDecoration(
                    labelText: _translate('Password'),
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _showPassword ? Icons.visibility_off : Icons.visibility,
                      ),
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                    ),
                  ),
                  obscureText: !_showPassword,
                  validator: (v) => (v == null || v.length < 6)
                      ? _translate('Min 6 characters')
                      : null,
                ),
                if (isUp) ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _confirm,
                    focusNode: _confirmFocus,
                    decoration: InputDecoration(
                      labelText: _translate('Confirm Password'),
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _showConfirm
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () =>
                            setState(() => _showConfirm = !_showConfirm),
                      ),
                    ),
                    obscureText: !_showConfirm,
                    validator: (v) => v != _password.text
                        ? _translate('Passwords do not match')
                        : null,
                  ),
                ],
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: () async {
                    if (_submitting) return;
                    if (!_form.currentState!.validate()) return;
                    setState(() => _submitting = true);
                    final code = Localizations.localeOf(context).languageCode;
                    if (VoiceAssistant.instance.isEnabled) {
                      if (widget.isSignUp) {
                        if (!_spokeCreating) {
                          _spokeCreating = true;
                          VoiceAssistant.instance.speakKey(
                            'registration_creating_account',
                            locale: code,
                          );
                        }
                      } else {
                        if (!_spokeSigningIn) {
                          _spokeSigningIn = true;
                          VoiceAssistant.instance.speakKey(
                            'signing_in_wait',
                            locale: code,
                          );
                        }
                      }
                    }
                    final messenger = ScaffoldMessenger.of(context);
                    await Future.delayed(const Duration(milliseconds: 400));
                    try {
                      UserCredential cred;
                      if (widget.isSignUp) {
                        // Validate cross-collection before creating account
                        final targetCollection =
                            UserTypeService.getRoleCollection(
                              widget.role ?? 'farmer',
                            );
                        final validationError =
                            await UserTypeService.validateCrossCollection(
                              email: _email.text.trim(),
                              targetCollection: targetCollection,
                            );

                        if (validationError != null) {
                          messenger.showSnackBar(
                            SnackBar(content: Text(validationError)),
                          );
                          if (mounted) setState(() => _submitting = false);
                          return;
                        }

                        cred = await FirebaseService.auth
                            .createUserWithEmailAndPassword(
                              email: _email.text.trim(),
                              password: _password.text,
                            );

                        // Send email verification for new registrations
                        final newUser = cred.user;
                        if (newUser != null && !newUser.emailVerified) {
                          await newUser.sendEmailVerification();
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                _translate(
                                  'Verification email sent! Please check your inbox.',
                                ),
                              ),
                              duration: const Duration(seconds: 5),
                            ),
                          );

                          // Sign out the user until they verify email
                          await FirebaseService.auth.signOut();

                          if (mounted) {
                            setState(() => _submitting = false);
                            // Show email verification pending dialog
                            showDialog(
                              context: context,
                              barrierDismissible: false,
                              builder: (context) => AlertDialog(
                                title: Text(_translate('Verify Your Email')),
                                content: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.email_outlined,
                                      size: 64,
                                      color: Colors.green,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      _translate(
                                        'We sent a verification link to:',
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _email.text.trim(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      _translate(
                                        'Click the link in the email to verify your account, then come back and sign in.',
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: Text(
                                      _translate('OK, I\'ll verify now'),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          return;
                        }
                      } else {
                        // Validate cross-collection before login
                        final targetCollection =
                            UserTypeService.getRoleCollection(
                              widget.role ?? 'farmer',
                            );
                        final validationError =
                            await UserTypeService.validateCrossCollection(
                              email: _email.text.trim(),
                              targetCollection: targetCollection,
                            );

                        if (validationError != null) {
                          messenger.showSnackBar(
                            SnackBar(content: Text(validationError)),
                          );
                          if (mounted) setState(() => _submitting = false);
                          return;
                        }

                        cred = await FirebaseService.auth
                            .signInWithEmailAndPassword(
                              email: _email.text.trim(),
                              password: _password.text,
                            );

                        // Check if email is verified for existing users
                        final existingUser = cred.user;
                        if (existingUser != null &&
                            !existingUser.emailVerified) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                _translate(
                                  'Please verify your email first. Check your inbox.',
                                ),
                              ),
                              duration: const Duration(seconds: 4),
                              action: SnackBarAction(
                                label: _translate('Resend'),
                                onPressed: () async {
                                  await existingUser.sendEmailVerification();
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        _translate(
                                          'Verification email resent!',
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          );
                          await FirebaseService.auth.signOut();
                          if (mounted) setState(() => _submitting = false);
                          return;
                        }
                      }
                      final user = cred.user;
                      if (user != null) {
                        // persist locally and in Firestore
                        final profile = {
                          'email': user.email,
                          'authProvider': 'password',
                          'uid': user.uid,
                        };
                        await LocalStore.saveProfile(profile);

                        // Save to correct collection based on user type
                        await UserTypeService.saveUserProfile(
                          userId: user.uid,
                          profileData: profile,
                          userType: widget.role ?? 'farmer',
                        );

                        await FirebaseService.addLoginEvent(
                          user: user,
                          provider: 'password',
                        );
                      }
                    } on FirebaseAuthException catch (e) {
                      final messenger = ScaffoldMessenger.of(context);
                      messenger.showSnackBar(
                        SnackBar(content: Text(mapAuthErrorCode(e.code))),
                      );
                    } catch (e) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(_translate('Unable to sign in')),
                        ),
                      );
                    } finally {
                      // Ensure we always clear submitting state. Navigation will be
                      // performed after the finally block to avoid using BuildContext
                      // inside finally clause across async gaps.
                      if (mounted) setState(() => _submitting = false);
                    }
                    if (!mounted) return;
                    _goToProfileSetup();
                  },
                  child: _submitting
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        )
                      : Text(
                          isUp ? _translate('Sign Up') : _translate('Sign In'),
                        ),
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      final cred = await FirebaseService.signInWithGoogle();
                      if (cred == null) return; // cancelled
                      final user = cred.user;
                      if (user != null) {
                        // Validate cross-collection for Google sign-in
                        final targetCollection =
                            UserTypeService.getRoleCollection(
                              widget.role ?? 'farmer',
                            );
                        final validationError =
                            await UserTypeService.validateCrossCollection(
                              email: user.email,
                              targetCollection: targetCollection,
                            );

                        if (validationError != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(validationError)),
                          );
                          await user
                              .delete(); // Delete the newly created Google account
                          return;
                        }

                        final profile = {
                          'email': user.email,
                          'authProvider': 'google',
                          'uid': user.uid,
                          'displayName': user.displayName,
                        };
                        await LocalStore.saveProfile(profile);

                        // Save to correct collection based on user type
                        await UserTypeService.saveUserProfile(
                          userId: user.uid,
                          profileData: profile,
                          userType: widget.role ?? 'farmer',
                        );

                        await FirebaseService.addLoginEvent(
                          user: user,
                          provider: 'google',
                        );
                        _goToProfileSetup();
                      }
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(_translate('Google sign-in failed')),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.g_mobiledata),
                  label: Text(_translate('Sign in with Google')),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: widget.onBackToPhone,
                  icon: const Icon(Icons.phone),
                  label: Text(_translate('Sign in with Phone')),
                ),
                const SizedBox(height: 20),
                Center(
                  child: GestureDetector(
                    onTap: widget.onToggle,
                    child: Text(
                      isUp
                          ? _translate('Already have an account?  Sign In')
                          : _translate("Don't have an account?  Register Now"),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhoneForm extends StatefulWidget {
  final VoidCallback onSwitchEmail;
  final bool isFarmer;
  final String? role;
  const _PhoneForm({
    super.key,
    required this.onSwitchEmail,
    required this.isFarmer,
    this.role,
  });
  @override
  State<_PhoneForm> createState() => _PhoneFormState();
}

class _PhoneFormState extends State<_PhoneForm> with TranslationMixin {
  final _form = GlobalKey<FormState>();

  String _translate(String text) {
    // Use local fallback translations for instant UI display
    // Three-tier system (Google → Azure → Fallback) is active via TranslationMixin
    final locale = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    return _AuthScreenState._fallbackTranslations[locale]?[text] ?? text;
  }

  final _phone = TextEditingController();
  final _otp = TextEditingController();
  bool _sent = false;
  bool _submitting = false;
  int _secondsLeft = 0;
  Timer? _timer;
  late final FocusNode _phoneFocus;
  late final FocusNode _otpFocus;
  bool _spokenIntro = false;
  Timer? _focusDebounce;
  // Staged guidance flags
  bool _spokeEnterPhone = false;
  bool _spokeReadySend = false;
  bool _spokeOtpSent = false;
  bool _spokeVerifying = false;
  bool _spokeVerifiedNext = false;
  bool _networkOfflineSpoken = false;
  String? _verificationId;
  int? _resendToken;
  bool _usingBackupSms = false; // Track if using backup SMS service
  String? _backupSmsPhone; // Store phone for backup SMS verification

  Future<bool> _checkOnline() async {
    // Simple lookup using geolocator's service or a lightweight test could be added;
    // For now simulate always online. Extend with connectivity_plus later.
    return true;
  }

  Future<void> _goToProfileSetup() async {
    final role = await LocalStore.getUserRole();
    final user = FirebaseService.auth.currentUser;

    if (user == null || role == null || !mounted) return;

    // Fetch user profile from Firebase to check if data exists
    final firebaseProfile = await UserTypeService.fetchUserProfile(
      userId: user.uid,
      userType: role,
    );

    // Check if profile setup is complete (has crops/plants selected)
    final hasCompletedSetup = await UserTypeService.hasCompletedProfileSetup(
      userId: user.uid,
      userType: role,
    );

    if (!mounted) return;

    // If user has completed setup, navigate directly to appropriate screen
    if (hasCompletedSetup && firebaseProfile != null) {
      // Sync Firebase data to local storage
      await LocalStore.saveProfile(firebaseProfile);

      // Check if post-onboarding was seen
      final prefs = await SharedPreferences.getInstance();

      switch (role) {
        case 'farmer':
          final seen = prefs.getBool('onboarding.postCrop.seen') ?? false;
          if (!mounted) return;
          if (seen) {
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil(AppRoutes.home, (r) => false);
          } else {
            Navigator.of(context).pushNamed(AppRoutes.cropSelection);
          }
          break;

        case 'student':
          final seen = prefs.getBool('onboarding.postStudent.seen') ?? false;
          if (!mounted) return;
          if (seen) {
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil(AppRoutes.studentHome, (r) => false);
          } else {
            Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.medicalCropSelection,
              (r) => false,
            );
          }
          break;

        case 'gardening':
          final seen = prefs.getBool('onboarding.postGardening.seen') ?? false;
          if (!mounted) return;
          if (seen) {
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil(AppRoutes.gardeningHome, (r) => false);
          } else {
            Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.gardeningCropsSelection,
              (r) => false,
              arguments: {'isFirstTimeSetup': true},
            );
          }
          break;

        default:
          Navigator.of(context).pushNamed(AppRoutes.home);
      }
    } else {
      // User is new or hasn't completed profile setup - clear navigation stack
      if (role == 'gardening') {
        Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.gardeningCropsSelection,
          (r) => false,
          arguments: {'isFirstTimeSetup': true},
        );
      } else if (role == 'student') {
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(AppRoutes.medicalCropSelection, (r) => false);
      } else {
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(AppRoutes.profileSetup, (r) => false);
      }
    }
  }

  Future<void> _resendOtpVoice() async {
    if (_secondsLeft > 0) return;
    final code = Localizations.localeOf(context).languageCode;
    if (VoiceAssistant.instance.isEnabled) {
      VoiceAssistant.instance.speakKey('otp_resending', locale: code);
    }
    _startTimer();
    if (VoiceAssistant.instance.isEnabled) {
      VoiceAssistant.instance.speakKey('otp_resend_sent', locale: code);
    }
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _phoneFocus = FocusNode();
    _otpFocus = FocusNode();
    _phoneFocus.addListener(_handleFocusChange);
    _otpFocus.addListener(_handleFocusChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _speakIntro());
    SpeechCommandService.instance.commands.listen(_handleSpeechCommand);
  }

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    _timer?.cancel();
    _focusDebounce?.cancel();
    _phoneFocus.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  void _handleSpeechCommand(SpeechCommandType cmd) {
    if (!mounted) return;
    switch (cmd) {
      case SpeechCommandType.focusPhone:
        _phoneFocus.requestFocus();
        break;
      case SpeechCommandType.focusOtp:
        _otpFocus.requestFocus();
        break;
      default:
        break;
    }
  }

  void _handleFocusChange() {
    if (!VoiceAssistant.instance.isEnabled) return;
    final code = Localizations.localeOf(context).languageCode;
    _focusDebounce?.cancel();
    _focusDebounce = Timer(const Duration(milliseconds: 180), () {
      if (_phoneFocus.hasFocus) {
        VoiceAssistant.instance.speakKey('phone_focus', locale: code);
      } else if (_otpFocus.hasFocus) {
        VoiceAssistant.instance.speakKey('otp_focus', locale: code);
      }
    });
  }

  Future<void> _speakIntro() async {
    if (_spokenIntro) return;
    if (!mounted || !VoiceAssistant.instance.isEnabled || !widget.isFarmer) {
      return;
    }
    final code = Localizations.localeOf(context).languageCode;
    if (VoiceAssistant.instance.isEnabled) {
      await VoiceAssistant.instance.speakKeyOnce('auth_intro', locale: code);
    }
    _spokenIntro = true;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          children: [
            if (widget.isFarmer) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Voice Commands',
                    icon: Icon(
                      SpeechCommandService.instance.isListening
                          ? Icons.mic
                          : Icons.mic_none,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    onPressed: () async {
                      final code = Localizations.localeOf(context).languageCode;
                      if (SpeechCommandService.instance.isListening) {
                        await SpeechCommandService.instance.stop();
                      } else {
                        await SpeechCommandService.instance.init(locale: code);
                        await SpeechCommandService.instance.startListening(
                          locale: code,
                        );
                      }
                      if (mounted) setState(() {});
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            Text(
              'Welcome to AgroAI Pro',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.center,
              child: widget.role == 'gardening'
                  ? RolePill(
                      roleKey: 'gardening',
                      label: _translate('Home Gardener'),
                      icon: Icons.yard_outlined,
                      selected: true,
                    )
                  : (widget.isFarmer
                        ? RolePill(
                            roleKey: 'farmer',
                            label: _translate('Farmer'),
                            icon: Icons.agriculture_outlined,
                            selected: true,
                          )
                        : RoleSelector(
                            roles: [
                              {
                                'roleKey': 'student',
                                'label': 'Student',
                                'icon': Icons.school_outlined,
                              },
                            ],
                            onChanged: (_) => setState(() {}),
                          )),
            ),
            const SizedBox(height: 12),
            if (widget.isFarmer) ...[
              Align(
                alignment: Alignment.center,
                child: Wrap(
                  spacing: 8,
                  children: [
                    IconButton(
                      tooltip: 'Play phone sign in help',
                      icon: const Icon(Icons.help_outline),
                      onPressed: () {
                        final code = Localizations.localeOf(
                          context,
                        ).languageCode;
                        if (VoiceAssistant.instance.isEnabled) {
                          VoiceAssistant.instance.speakKey(
                            'auth_phone_overview',
                            locale: code,
                          );
                        }
                      },
                    ),
                    IconButton(
                      tooltip: _translate('Repeat current instruction'),
                      icon: const Icon(Icons.refresh),
                      onPressed: () {
                        final code = Localizations.localeOf(
                          context,
                        ).languageCode;
                        if (!VoiceAssistant.instance.isEnabled) return;
                        if (!_sent) {
                          if (_phone.text
                                  .replaceAll(RegExp(r'[^0-9]'), '')
                                  .length ==
                              10) {
                            VoiceAssistant.instance.speakKey(
                              'auth_phone_number_ready_send',
                              locale: code,
                            );
                          } else {
                            VoiceAssistant.instance.speakKey(
                              'auth_phone_number_enter_prompt',
                              locale: code,
                            );
                          }
                        } else {
                          if (_otp.text.length == 6) {
                            VoiceAssistant.instance.speakKey(
                              'otp_verifying',
                              locale: code,
                            );
                          } else {
                            VoiceAssistant.instance.speakKey(
                              'otp_sent_enter_code',
                              locale: code,
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ] else ...[
              const SizedBox(height: 24),
            ],
            TextFormField(
              controller: _phone,
              focusNode: _phoneFocus,
              decoration: InputDecoration(
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(left: 12, right: 4),
                  child: Text(
                    '+91',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 0,
                  minHeight: 0,
                ),
                border: const OutlineInputBorder(),
                labelText: _translate('Phone Number'),
              ),
              keyboardType: TextInputType.phone,
              validator: (v) =>
                  (v == null ||
                      v.replaceAll(RegExp(r'[^0-9]'), '').length != 10)
                  ? _translate('Enter 10-digit phone')
                  : null,
              onChanged: (v) {
                if (!VoiceAssistant.instance.isEnabled) return;
                final code = Localizations.localeOf(context).languageCode;
                final digits = v.replaceAll(RegExp(r'[^0-9]'), '');
                if (digits.isEmpty && !_spokeEnterPhone) {
                  _spokeEnterPhone = true;
                  VoiceAssistant.instance.speakKey(
                    'auth_phone_number_enter_prompt',
                    locale: code,
                  );
                } else if (digits.length == 10 && !_spokeReadySend) {
                  _spokeReadySend = true;
                  VoiceAssistant.instance.speakKey(
                    'auth_phone_number_ready_send',
                    locale: code,
                  );
                }
              },
            ),
            const SizedBox(height: 24),
            if (_sent)
              TextFormField(
                controller: _otp,
                focusNode: _otpFocus,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: const OutlineInputBorder(),
                  labelText: _translate('OTP'),
                  suffixIcon: _secondsLeft > 0
                      ? Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Text(
                            '${_secondsLeft}s',
                            style: const TextStyle(fontSize: 12),
                          ),
                        )
                      : TextButton(
                          onPressed: () async {
                            if (_secondsLeft > 0) return;
                            final code = Localizations.localeOf(
                              context,
                            ).languageCode;
                            if (VoiceAssistant.instance.isEnabled) {
                              VoiceAssistant.instance.speakKey(
                                'otp_resending',
                                locale: code,
                              );
                            }
                            _startTimer();
                            try {
                              // Accept numbers entered with +country code; otherwise default to +91
                              final raw = _phone.text.trim();
                              final compact = raw.replaceAll(
                                RegExp(r'\s+'),
                                '',
                              );
                              String phoneWithCountry;
                              if (compact.startsWith('+')) {
                                // Keep leading '+' and digits only
                                phoneWithCountry = compact.replaceAll(
                                  RegExp(r'[^0-9+]'),
                                  '',
                                );
                              } else {
                                final digits = compact.replaceAll(
                                  RegExp(r'[^0-9]'),
                                  '',
                                );
                                phoneWithCountry = '+91$digits';
                              }
                              await FirebaseService.verifyPhoneNumber(
                                phoneNumber: phoneWithCountry,
                                forceResendingToken: _resendToken,
                                verificationCompleted: (PhoneAuthCredential credential) async {
                                  final cred = await FirebaseService.auth
                                      .signInWithCredential(credential);
                                  final user = cred.user;
                                  if (user != null) {
                                    final profile = {
                                      'phone': user.phoneNumber,
                                      'authProvider': 'phone',
                                      'uid': user.uid,
                                    };
                                    // Persist profile locally and navigate immediately so
                                    // Firestore write failures do not block the user flow.
                                    await LocalStore.saveProfile(profile);
                                    if (mounted) {
                                      _goToProfileSetup();
                                    }
                                    // Attempt to save profile to correct collection
                                    try {
                                      // Diagnostic: print current auth user and token to
                                      // confirm the Firestore request is authenticated.
                                      final current =
                                          FirebaseService.auth.currentUser;
                                      // ignore: avoid_print
                                      print(
                                        'Post-signin: currentUser.uid=${current?.uid}',
                                      );
                                      try {
                                        final token = await FirebaseService
                                            .auth
                                            .currentUser
                                            ?.getIdToken();
                                        // ignore: avoid_print
                                        print(
                                          'Post-signin: idToken present=${token != null}',
                                        );
                                      } catch (_) {}

                                      // Save to correct collection based on user type
                                      await UserTypeService.saveUserProfile(
                                        userId: user.uid,
                                        profileData: profile,
                                        userType: widget.role ?? 'farmer',
                                      );

                                      await FirebaseService.addLoginEvent(
                                        user: user,
                                        provider: 'phone',
                                      );
                                    } catch (e, st) {
                                      // ignore: avoid_print
                                      print(
                                        'Firestore write after sign-in failed: $e',
                                      );
                                      // ignore: avoid_print
                                      print(st);
                                    }
                                  }
                                },
                                verificationFailed: (e) {
                                  // Log exact error for diagnosis
                                  // ignore: avoid_print
                                  print(
                                    '[PhoneAuth][resend] verificationFailed code=${e.code} msg=${e.message}',
                                  );
                                  final messenger = ScaffoldMessenger.of(
                                    context,
                                  );
                                  String message =
                                      e.message ?? 'Verification failed';
                                  // Friendlier guidance for common issues
                                  try {
                                    final code = e.code;
                                    final msg = e.message ?? '';
                                    if (msg.contains('BILLING_NOT_ENABLED') ||
                                        code == 'internal-error') {
                                      message =
                                          'Phone verification is not fully configured. In Firebase Console → Authentication → Settings → Phone → App verification, select Play Integrity (no billing). Then uninstall and try again.';
                                    } else if (code == 'invalid-phone-number') {
                                      message =
                                          'That phone number looks invalid. Use +country code format (e.g., +91XXXXXXXXXX).';
                                    } else if (code == 'quota-exceeded' ||
                                        code == 'too-many-requests') {
                                      message =
                                          'SMS quota/rate limit hit. Add a test phone number in Firebase while developing.';
                                    } else if (code == 'unauthorized-domain') {
                                      message =
                                          'Web auth domain not authorized. In Firebase → Authentication → Settings → Authorized domains, add localhost and 127.0.0.1.';
                                    } else if (code == 'captcha-check-failed' ||
                                        code == 'missing-recaptcha-token') {
                                      message =
                                          'reCAPTCHA failed. Allow popups/third‑party cookies for localhost and try again.';
                                    } else if (code ==
                                        'network-request-failed') {
                                      message =
                                          'Network error. Check your internet connection and any ad/tracker blockers.';
                                    }
                                  } catch (_) {}
                                  messenger.showSnackBar(
                                    SnackBar(content: Text(message)),
                                  );
                                },
                                codeSent: (verificationId, resendToken) {
                                  _verificationId = verificationId;
                                  _resendToken = resendToken;
                                },
                                codeAutoRetrievalTimeout: (verificationId) {
                                  _verificationId = verificationId;
                                },
                              );
                            } catch (_) {}
                            if (VoiceAssistant.instance.isEnabled) {
                              VoiceAssistant.instance.speakKey(
                                'otp_resend_sent',
                                locale: code,
                              );
                            }
                          },
                          child: Text(_translate('Resend')),
                        ),
                ),
                inputFormatters: [LengthLimitingTextInputFormatter(6)],
                validator: (v) => (v == null || v.length != 6)
                    ? _translate('Enter 6-digit OTP')
                    : null,
                onChanged: (v) {
                  if (!VoiceAssistant.instance.isEnabled) return;
                  final code = Localizations.localeOf(context).languageCode;
                  if (v.length == 6 && !_spokeVerifying) {
                    _spokeVerifying = true;
                    VoiceAssistant.instance.speakKey(
                      'otp_verifying',
                      locale: code,
                    );
                  }
                },
              ),
            if (_sent) const SizedBox(height: 24),
            FilledButton(
              onPressed: () async {
                if (_submitting) return;
                if (!_form.currentState!.validate()) {
                  final code = Localizations.localeOf(context).languageCode;
                  // Phone invalid length feedback (only before OTP sent)
                  if (!_sent && VoiceAssistant.instance.isEnabled) {
                    final digits = _phone.text.replaceAll(
                      RegExp(r'[^0-9]'),
                      '',
                    );
                    if (digits.length != 10) {
                      VoiceAssistant.instance.speakKey(
                        'phone_invalid_length',
                        locale: code,
                      );
                    }
                  }
                  if (_sent && VoiceAssistant.instance.isEnabled) {
                    VoiceAssistant.instance.speakKey(
                      'otp_incorrect_try_again',
                      locale: code,
                    );
                  }
                  return;
                }
                if (!_sent) {
                  // Send OTP via Firebase OR Backup SMS
                  // Accept numbers entered with +country code; otherwise default to +91
                  final raw = _phone.text.trim();
                  final compact = raw.replaceAll(RegExp(r'\s+'), '');
                  String phoneWithCountry;
                  if (compact.startsWith('+')) {
                    // Keep leading '+' and digits only
                    phoneWithCountry = compact.replaceAll(
                      RegExp(r'[^0-9+]'),
                      '',
                    );
                  } else {
                    final digits = compact.replaceAll(RegExp(r'[^0-9]'), '');
                    phoneWithCountry = '+91$digits';
                  }
                  // Do not set _sent here — wait until codeSent callback confirms
                  // that an OTP (or test code) was dispatched. This avoids showing
                  // the OTP input before Firebase actually sends a code.

                  // Validate cross-collection before verifying phone
                  final targetCollection = UserTypeService.getRoleCollection(
                    widget.role ?? 'farmer',
                  );
                  final validationError =
                      await UserTypeService.validateCrossCollection(
                        phone: phoneWithCountry,
                        targetCollection: targetCollection,
                      );

                  if (validationError != null) {
                    final messenger = ScaffoldMessenger.of(context);
                    messenger.showSnackBar(
                      SnackBar(content: Text(validationError)),
                    );
                    return;
                  }

                  // Try Firebase Phone Auth first
                  // If Firebase fails, backup SMS will be triggered in verificationFailed
                  // ignore: avoid_print
                  print(
                    '📱 Starting phone verification for: $phoneWithCountry',
                  );

                  try {
                    final phoneForVerification = phoneWithCountry;
                    await FirebaseService.verifyPhoneNumber(
                      phoneNumber: phoneWithCountry,
                      verificationCompleted:
                          (PhoneAuthCredential credential) async {
                            // Auto-retrieval or instant validation
                            final cred = await FirebaseService.auth
                                .signInWithCredential(credential);
                            final user = cred.user;
                            if (user != null) {
                              final profile = {
                                'phone': user.phoneNumber,
                                'authProvider': 'phone',
                                'uid': user.uid,
                              };
                              await LocalStore.saveProfile(profile);

                              // Save to correct collection based on user type
                              await UserTypeService.saveUserProfile(
                                userId: user.uid,
                                profileData: profile,
                                userType: widget.role ?? 'farmer',
                              );

                              await FirebaseService.addLoginEvent(
                                user: user,
                                provider: 'phone',
                              );
                              if (!mounted) return;
                              _goToProfileSetup();
                            }
                          },
                      verificationFailed: (e) async {
                        // Log exact error for diagnosis
                        // ignore: avoid_print
                        print(
                          '❌ [PhoneAuth] verificationFailed code=${e.code} msg=${e.message}',
                        );
                        // ignore: avoid_print
                        print('🔍 Error details: $e');

                        // Try backup SMS service if Firebase fails with quota/rate limit
                        if ((e.code == 'quota-exceeded' ||
                                e.code == 'too-many-requests') &&
                            BackupSmsService.hasAnyProvider) {
                          // ignore: avoid_print
                          print('🔄 Attempting backup SMS service...');

                          try {
                            final result = await BackupSmsService.sendOtp(
                              phoneWithCountry,
                            );

                            if (result['success'] == true) {
                              // Success! Switch to backup SMS mode
                              setState(() {
                                _usingBackupSms = true;
                                _backupSmsPhone = phoneWithCountry;
                                _sent = true;
                                _startTimer();
                              });

                              if (!mounted) return;
                              final messenger = ScaffoldMessenger.of(context);
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'OTP sent via ${result['provider']} to $phoneWithCountry',
                                  ),
                                  backgroundColor: Colors.green,
                                  duration: const Duration(seconds: 4),
                                ),
                              );

                              // Voice feedback
                              final code = Localizations.localeOf(
                                context,
                              ).languageCode;
                              if (VoiceAssistant.instance.isEnabled &&
                                  !_spokeOtpSent) {
                                _spokeOtpSent = true;
                                VoiceAssistant.instance.speakKey(
                                  'otp_sent_enter_code',
                                  locale: code,
                                );
                              }
                              return; // Don't show error message
                            }
                          } catch (backupError) {
                            // ignore: avoid_print
                            print('❌ Backup SMS failed: $backupError');
                          }
                        }

                        // Show original error if backup SMS not available or failed
                        final messenger = ScaffoldMessenger.of(context);
                        String message = e.message ?? 'Verification failed';
                        // Friendlier guidance for common issues
                        try {
                          final code = e.code;
                          final msg = e.message ?? '';
                          if (msg.contains('BILLING_NOT_ENABLED') ||
                              code == 'internal-error') {
                            message =
                                'Phone verification is not fully configured. In Firebase Console → Authentication → Settings → Phone → App verification, select Play Integrity (no billing). Then uninstall and try again.';
                          } else if (code == 'invalid-phone-number') {
                            message =
                                'That phone number looks invalid. Use +country code format (e.g., +91XXXXXXXXXX).';
                          } else if (code == 'quota-exceeded' ||
                              code == 'too-many-requests') {
                            message =
                                'SMS quota/rate limit hit. ${BackupSmsService.hasAnyProvider ? "Backup SMS also unavailable." : "Configure backup SMS providers (MSG91/Twilio) for production use."}';
                          } else if (code == 'unauthorized-domain') {
                            message =
                                'Web auth domain not authorized. In Firebase → Authentication → Settings → Authorized domains, add localhost and 127.0.0.1.';
                          } else if (code == 'captcha-check-failed' ||
                              code == 'missing-recaptcha-token') {
                            message =
                                'reCAPTCHA failed. Allow popups/third‑party cookies for localhost and try again.';
                          } else if (code == 'network-request-failed') {
                            message =
                                'Network error. Check your internet connection and any ad/tracker blockers.';
                          }
                        } catch (_) {}
                        // Append raw error code for easier debugging
                        final display = '$message (${e.code})';
                        messenger.showSnackBar(
                          SnackBar(content: Text(display)),
                        );
                      },
                      codeSent: (verificationId, resendToken) {
                        _verificationId = verificationId;
                        _resendToken = resendToken;
                        // Mark sent and start the resend timer when we know code was sent
                        if (!mounted) return;
                        setState(() {
                          _sent = true;
                          _startTimer();
                        });
                        final code = Localizations.localeOf(
                          context,
                        ).languageCode;
                        if (VoiceAssistant.instance.isEnabled) {
                          if (!_spokeOtpSent) {
                            _spokeOtpSent = true;
                            VoiceAssistant.instance.speakKey(
                              'otp_sent_enter_code',
                              locale: code,
                            );
                          }
                        }
                        setState(() {});
                        // Inform the user that the OTP was sent (helps confirm reCAPTCHA worked)
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          final messenger = ScaffoldMessenger.of(context);
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                'OTP sent to $phoneForVerification',
                              ),
                            ),
                          );
                        });
                      },
                      codeAutoRetrievalTimeout: (verificationId) {
                        _verificationId = verificationId;
                      },
                    );
                  } catch (e) {
                    final messenger = ScaffoldMessenger.of(context);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(_translate('Unable to send OTP')),
                        ),
                      );
                    });
                    setState(() {
                      _sent = false;
                      _timer?.cancel();
                      _secondsLeft = 0;
                    });
                  }
                } else {
                  setState(() => _submitting = true);
                  final code = Localizations.localeOf(context).languageCode;
                  if (VoiceAssistant.instance.isEnabled && !_spokeVerifying) {
                    _spokeVerifying = true;
                    VoiceAssistant.instance.speakKey(
                      'otp_verifying',
                      locale: code,
                    );
                  }
                  final online = await _checkOnline();
                  if (!online) {
                    if (VoiceAssistant.instance.isEnabled &&
                        !_networkOfflineSpoken) {
                      _networkOfflineSpoken = true;
                      VoiceAssistant.instance.speakKey(
                        'network_offline',
                        locale: code,
                      );
                    }
                    if (!mounted) return;
                    setState(() => _submitting = false);
                    return;
                  }
                  // Simulated verification logic: treat code '000000' as expired, '111111' as incorrect, others success
                  await Future.delayed(const Duration(milliseconds: 400));
                  try {
                    // Check if we're using backup SMS
                    if (_usingBackupSms && _backupSmsPhone != null) {
                      // Verify via backup SMS service
                      final isValid = await BackupSmsService.verifyOtp(
                        _backupSmsPhone!,
                        _otp.text.trim(),
                      );

                      if (!isValid) {
                        // Invalid OTP
                        final messenger = ScaffoldMessenger.of(context);
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Invalid or expired OTP. Please try again.',
                              ),
                            ),
                          );
                        });
                        setState(() => _submitting = false);
                        return;
                      }

                      // OTP verified! Now create anonymous Firebase user or link
                      // Since we verified via backup SMS, we need to create a user in Firebase
                      try {
                        // Sign in anonymously first
                        final anonCred =
                            await FirebaseService.signInAnonymously();
                        final user = anonCred.user;

                        if (user != null) {
                          final profile = {
                            'phone': _backupSmsPhone,
                            'authProvider': 'phone_backup',
                            'uid': user.uid,
                          };

                          await LocalStore.saveProfile(profile);

                          if (VoiceAssistant.instance.isEnabled &&
                              !_spokeVerifiedNext) {
                            _spokeVerifiedNext = true;
                            VoiceAssistant.instance.speakKey(
                              'otp_verified_next',
                              locale: code,
                            );
                          }

                          if (mounted) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted) _goToProfileSetup();
                            });
                          }

                          // Background Firestore writes
                          try {
                            await FirebaseService.upsertUserProfile(
                              user,
                              profile,
                            );
                            await FirebaseService.addLoginEvent(
                              user: user,
                              provider: 'phone_backup',
                            );
                          } catch (e) {
                            // ignore: avoid_print
                            print(
                              'Firestore write after backup SMS verify failed: $e',
                            );
                          }
                        }
                        return; // Exit after backup SMS verification
                      } catch (e) {
                        // ignore: avoid_print
                        print(
                          '❌ Failed to create Firebase user after backup SMS: $e',
                        );
                        final messenger = ScaffoldMessenger.of(context);
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Verification successful but account creation failed',
                              ),
                            ),
                          );
                        });
                        setState(() => _submitting = false);
                        return;
                      }
                    }

                    // Original Firebase verification
                    final verificationId = _verificationId;
                    if (verificationId == null) {
                      final messenger = ScaffoldMessenger.of(context);
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              _translate('No verification ID available'),
                            ),
                          ),
                        );
                      });
                      setState(() => _submitting = false);
                      return;
                    }
                    final credential = PhoneAuthProvider.credential(
                      verificationId: verificationId,
                      smsCode: _otp.text.trim(),
                    );
                    final cred = await FirebaseService.auth
                        .signInWithCredential(credential);
                    final user = cred.user;
                    if (user != null) {
                      final profile = {
                        'phone': user.phoneNumber,
                        'authProvider': 'phone',
                        'uid': user.uid,
                      };
                      // Save profile locally and navigate now; do Firestore writes
                      // in a background try/catch so permission errors don't block UX.
                      await LocalStore.saveProfile(profile);
                      if (VoiceAssistant.instance.isEnabled &&
                          !_spokeVerifiedNext) {
                        _spokeVerifiedNext = true;
                        VoiceAssistant.instance.speakKey(
                          'otp_verified_next',
                          locale: code,
                        );
                      }
                      if (mounted) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) _goToProfileSetup();
                        });
                      }
                      try {
                        final current = FirebaseService.auth.currentUser;
                        // ignore: avoid_print
                        print('Post-verify: currentUser.uid=${current?.uid}');
                        try {
                          final token = await FirebaseService.auth.currentUser
                              ?.getIdToken();
                          // ignore: avoid_print
                          print(
                            'Post-verify: idToken present=${token != null}',
                          );
                        } catch (_) {}
                        await FirebaseService.upsertUserProfile(user, profile);
                        await FirebaseService.addLoginEvent(
                          user: user,
                          provider: 'phone',
                        );
                      } catch (e, st) {
                        // Log but don't block the user
                        // ignore: avoid_print
                        print('Firestore write after phone verify failed: $e');
                        // ignore: avoid_print
                        print(st);
                      }
                    }
                  } on FirebaseAuthException catch (e) {
                    final messenger = ScaffoldMessenger.of(context);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      final msg = mapAuthErrorCode(e.code);
                      messenger.showSnackBar(
                        SnackBar(content: Text('$msg (${e.code})')),
                      );
                    });
                    setState(() => _submitting = false);
                  } catch (e, st) {
                    // Log unexpected error to console (visible in browser DevTools)
                    // so we can see the exact exception and stack trace.
                    // ignore: avoid_print
                    print('OTP verification exception: $e');
                    // ignore: avoid_print
                    print(st);
                    final messenger = ScaffoldMessenger.of(context);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(_translate('OTP verification failed')),
                        ),
                      );
                    });
                    if (mounted) setState(() => _submitting = false);
                  }
                }
              },
              child: _submitting
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4),
                    )
                  : Text(_sent ? 'Verify OTP' : 'Send OTP'),
            ),
            const SizedBox(height: 8),
            // DEBUG: Direct MSG91 test button
            if (!_sent && kIsWeb)
              TextButton.icon(
                onPressed: () async {
                  if (!_form.currentState!.validate()) return;

                  final raw = _phone.text.trim();
                  final compact = raw.replaceAll(RegExp(r'\s+'), '');
                  String phoneWithCountry;
                  if (compact.startsWith('+')) {
                    phoneWithCountry = compact.replaceAll(
                      RegExp(r'[^0-9+]'),
                      '',
                    );
                  } else {
                    final digits = compact.replaceAll(RegExp(r'[^0-9]'), '');
                    phoneWithCountry = '+91$digits';
                  }

                  // ignore: avoid_print
                  print('🧪 Testing MSG91 directly...');
                  final result = await BackupSmsService.sendOtp(
                    phoneWithCountry,
                  );

                  if (result['success'] == true) {
                    setState(() {
                      _usingBackupSms = true;
                      _backupSmsPhone = phoneWithCountry;
                      _sent = true;
                      _startTimer();
                    });

                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('✅ OTP sent via ${result['provider']}!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  } else {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('❌ Failed: ${result['error']}'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.bug_report, size: 16),
                label: const Text(
                  'Test MSG91 Directly',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                try {
                  final cred = await FirebaseService.signInWithGoogle();
                  if (cred == null) return; // cancelled
                  final user = cred.user;
                  if (user != null) {
                    final profile = {
                      'email': user.email,
                      'authProvider': 'google',
                      'uid': user.uid,
                      'displayName': user.displayName,
                    };
                    await LocalStore.saveProfile(profile);
                    await FirebaseService.upsertUserProfile(user, profile);
                    _goToProfileSetup();
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_translate('Google sign-in failed')),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.g_mobiledata),
              label: Text(_translate('Sign in with Google')),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: widget.onSwitchEmail,
              icon: const Icon(Icons.email_outlined),
              label: Text(_translate('Sign in with Email')),
            ),
            const SizedBox(height: 24),
            Center(
              child: GestureDetector(
                onTap: widget.onSwitchEmail, // navigate to email sign up there
                child: Text(
                  _translate("Don't have an account?  Register Now"),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        t.cancel();
        setState(() => _secondsLeft = 0);
        if (VoiceAssistant.instance.isEnabled) {
          final code = Localizations.localeOf(context).languageCode;
          VoiceAssistant.instance.speakKey('otp_can_resend', locale: code);
        }
      } else {
        setState(() => _secondsLeft -= 1);
      }
    });
  }
}

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});
  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _districtCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _villageCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  Locale _language = const Locale('en');
  String _country = 'India';
  final Set<String> _communityLangs = {};
  bool _spokenIntro = false;
  // Added focus nodes for per-field guidance
  late final FocusNode _nameFocus;
  late final FocusNode _districtFocus;
  late final FocusNode _cityFocus;
  late final FocusNode _villageFocus;
  late final FocusNode _pinFocus;
  Timer? _focusDebounce;
  bool _focusListenersAdded = false;
  final Set<String> _spokenFields = {}; // cache to avoid repetition
  bool _loadedSpoken = false;

  // Indian States only (no Union Territories)
  static const List<String> _indianStates = [
    'Andhra Pradesh',
    'Arunachal Pradesh',
    'Assam',
    'Bihar',
    'Chhattisgarh',
    'Goa',
    'Gujarat',
    'Haryana',
    'Himachal Pradesh',
    'Jharkhand',
    'Karnataka',
    'Kerala',
    'Madhya Pradesh',
    'Maharashtra',
    'Manipur',
    'Meghalaya',
    'Mizoram',
    'Nagaland',
    'Odisha',
    'Punjab',
    'Rajasthan',
    'Sikkim',
    'Tamil Nadu',
    'Telangana',
    'Tripura',
    'Uttar Pradesh',
    'Uttarakhand',
    'West Bengal',
  ];

  static const _langs = [
    ('en', 'English'),
    ('hi', 'हिंदी'),
    ('kn', 'ಕನ್ನಡ'),
    ('te', 'తెలుగు'),
    ('ta', 'தமிழ்'),
  ];

  @override
  void dispose() {
    _name.dispose();
    _stateCtrl.dispose();
    _districtCtrl.dispose();
    _cityCtrl.dispose();
    _villageCtrl.dispose();
    _pinCtrl.dispose();
    _focusDebounce?.cancel();
    _nameFocus.dispose();
    _districtFocus.dispose();
    _cityFocus.dispose();
    _villageFocus.dispose();
    _pinFocus.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedSpoken) {
      _loadedSpoken = true;
      LocalStore.loadProfileSpokenFields().then((set) {
        if (mounted) {
          _spokenFields.addAll(set);
        }
      });
    }
    if (!_spokenIntro && VoiceAssistant.instance.isEnabled) {
      _spokenIntro = true;
      final code = Localizations.localeOf(context).languageCode;
      // Post frame to avoid layout jank
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          VoiceAssistant.instance.speakKeyOnce(
            'profile_setup_intro',
            locale: code,
          );
        }
      });
    }
    // Attach listeners once context is ready
    if (!_focusListenersAdded) {
      _nameFocus.addListener(_onFocusChange);
      _districtFocus.addListener(_onFocusChange);
      _cityFocus.addListener(_onFocusChange);
      _villageFocus.addListener(_onFocusChange);
      _pinFocus.addListener(_onFocusChange);
      _focusListenersAdded = true;
    }
  }

  @override
  void initState() {
    super.initState();
    _nameFocus = FocusNode();
    _districtFocus = FocusNode();
    _cityFocus = FocusNode();
    _villageFocus = FocusNode();
    _pinFocus = FocusNode();
    // Note: Role-based navigation is now handled in _goToProfileSetup()
    // to prevent the brief flash of farmer profile screen for students
  }

  void _onFocusChange() {
    if (!VoiceAssistant.instance.isEnabled) return;
    final code = Localizations.localeOf(context).languageCode;
    _focusDebounce?.cancel();
    _focusDebounce = Timer(const Duration(milliseconds: 160), () {
      void speakOnce(String key) {
        if (_spokenFields.contains(key)) return;
        _spokenFields.add(key);
        VoiceAssistant.instance.speakKey(key, locale: code);
        // Persist asynchronously
        LocalStore.saveProfileSpokenFields(_spokenFields);
      }

      if (_nameFocus.hasFocus) {
        speakOnce('profile_name_focus');
      } else if (_districtFocus.hasFocus) {
        speakOnce('profile_district_focus');
      } else if (_cityFocus.hasFocus) {
        speakOnce('profile_city_focus');
      } else if (_villageFocus.hasFocus) {
        speakOnce('profile_village_focus');
      } else if (_pinFocus.hasFocus) {
        speakOnce('profile_pin_focus');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Profile setup'),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            TextFormField(
              controller: _name,
              focusNode: _nameFocus,
              decoration: const InputDecoration(labelText: 'Your name'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<Locale>(
              decoration: const InputDecoration(labelText: 'App language'),
              initialValue: _language,
              items: [
                for (final pair in _langs)
                  DropdownMenuItem(
                    value: Locale(pair.$1),
                    child: Text(pair.$2),
                  ),
              ],
              onChanged: (v) => setState(() => _language = v ?? _language),
              onTap: () {
                if (VoiceAssistant.instance.isEnabled) {
                  VoiceAssistant.instance.speakKey(
                    'profile_language_focus',
                    locale: Localizations.localeOf(context).languageCode,
                  );
                }
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'Country'),
              initialValue: _country,
              items: const [
                DropdownMenuItem(value: 'India', child: Text('India')),
              ],
              onChanged: (v) => setState(() => _country = v ?? _country),
              onTap: () {
                if (VoiceAssistant.instance.isEnabled) {
                  VoiceAssistant.instance.speakKey(
                    'profile_country_focus',
                    locale: Localizations.localeOf(context).languageCode,
                  );
                }
              },
            ),
            const SizedBox(height: 16),
            Text(
              'Address',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Where are you located?',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    if (VoiceAssistant.instance.isEnabled) {
                      VoiceAssistant.instance.speakKey(
                        'profile_use_location',
                        locale: Localizations.localeOf(context).languageCode,
                      );
                    }
                    _useMyLocation();
                  },
                  icon: const Icon(Icons.my_location, size: 18),
                  label: const Text('Use my location'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              key: ValueKey('state_${_stateCtrl.text}'),
              initialValue: _indianStates.contains(_stateCtrl.text)
                  ? _stateCtrl.text
                  : null,
              items: _indianStates
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (v) => setState(() => _stateCtrl.text = v ?? ''),
              decoration: const InputDecoration(labelText: 'State'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _districtCtrl,
              focusNode: _districtFocus,
              decoration: const InputDecoration(labelText: 'District'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cityCtrl,
              focusNode: _cityFocus,
              decoration: const InputDecoration(labelText: 'City'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _villageCtrl,
              focusNode: _villageFocus,
              decoration: const InputDecoration(
                labelText: 'Village / Taluka',
                hintText: 'Enter your village or taluka name',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('setup_pin_field'),
              controller: _pinCtrl,
              focusNode: _pinFocus,
              decoration: const InputDecoration(labelText: 'PIN code'),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (v) {
                final value = (v ?? '').trim();
                if (value.isEmpty) return 'Enter a valid 6-digit PIN code';
                final isValid = RegExp(r'^\d{6}$').hasMatch(value);
                return isValid ? null : 'Enter a valid 6-digit PIN code';
              },
            ),
            const SizedBox(height: 12),
            Text(
              'Community languages',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.primary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final pair in _langs)
                  FilterChip(
                    label: Text(pair.$2),
                    selected: _communityLangs.contains(pair.$1),
                    onSelected: (s) {
                      setState(() {
                        if (s) {
                          _communityLangs.add(pair.$1);
                        } else {
                          _communityLangs.remove(pair.$1);
                        }
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('setup_finish_btn'),
              onPressed: () async {
                if (!_form.currentState!.validate()) return;
                // Apply chosen app language immediately
                try {
                  LocaleController.of(context).setLocale(_language);
                } catch (_) {}
                await LocalStore.saveLocale(_language);
                // Merge previous auth identifiers (email/phone) with profile info
                final prev = await LocalStore.loadProfile() ?? {};
                final merged = {
                  ...prev,
                  'name': _name.text.trim(),
                  'language': _language.languageCode,
                  'country': _country,
                  'state': _stateCtrl.text.trim(),
                  'district': _districtCtrl.text.trim(),
                  'city': _cityCtrl.text.trim(),
                  'village': _villageCtrl.text.trim(),
                  'pincode': _pinCtrl.text.trim(),
                  'communityLanguages': _communityLangs.toList(),
                };
                await LocalStore.saveProfile(merged);

                // Save profile to Firebase (critical fix - was missing)
                final currentUser = FirebaseAuth.instance.currentUser;
                final role = await LocalStore.getUserRole();
                if (currentUser != null) {
                  await UserTypeService.saveUserProfile(
                    userId: currentUser.uid,
                    profileData: merged,
                    userType: role ?? 'farmer',
                  );
                }

                if (!context.mounted) return;
                final code = Localizations.localeOf(context).languageCode;
                if (VoiceAssistant.instance.isEnabled) {
                  // Fire and forget to reduce perceived latency
                  VoiceAssistant.instance.speakKey(
                    'profile_saved_crops',
                    locale: code,
                  );
                }
                // Only navigate to crop selection for farmers (or default null role).
                if (!context.mounted) return;
                if (role == null || role == 'farmer') {
                  Navigator.of(context).pushNamed(AppRoutes.cropSelection);
                } else {
                  // For students/researchers (and other non-farmer roles) skip crop selection
                  // and go to the student home flow.
                  Navigator.of(
                    context,
                  ).pushReplacementNamed(AppRoutes.studentHome);
                }
              },
              child: const Text('Finish'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _useMyLocation() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        await Geolocator.openLocationSettings();
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever ||
          perm == LocationPermission.denied) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Location permission denied')),
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );
      final places = await geocoding.placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );
      if (places.isNotEmpty && mounted) {
        final p = places.first;
        setState(() {
          final gpsState = p.administrativeArea;
          if (gpsState != null && _indianStates.contains(gpsState)) {
            _stateCtrl.text = gpsState;
          }
          _districtCtrl.text = p.subAdministrativeArea ?? _districtCtrl.text;
          _cityCtrl.text =
              (p.locality?.isNotEmpty == true ? p.locality : p.subLocality) ??
              _cityCtrl.text;
          // Populate village from subLocality or thoroughfare
          _villageCtrl.text =
              p.subLocality ?? p.thoroughfare ?? _villageCtrl.text;
        });
        messenger.showSnackBar(
          const SnackBar(content: Text('Location filled from GPS')),
        );
      }
    } catch (e) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Unable to fetch location')),
      );
    }
  }
}
