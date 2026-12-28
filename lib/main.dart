import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'firebase_options.dart';
import 'widgets/profile_button.dart';
import 'dart:io';
import 'package:flutter/services.dart';
import 'services/voice_nav_observer.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart';
import 'app/app_routes.dart';
import 'app/voice_assistant_intro_screen.dart';
import 'app/speech_recognition_intro_screen.dart';
import 'app/role_selection_screen.dart';
import 'app/splash_screen.dart';
import 'features/features.dart';
import 'app/language_selection_screen.dart';
import 'app/auth_flow.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'app/local_store.dart';
import 'app/auth_service.dart';
import 'services/security/advanced_security_orchestrator.dart';
import 'features/farmer/user_profiles/crop_selection_screen.dart';
import 'features/farmer/home/home_dashboard.dart';
import 'features/farmer/home/agroai_demo_screen.dart';
import 'features/farmer/home/video_library_screen.dart';
import 'features/farmer/ai_advisory/ai_crop_detail_screen.dart';
import 'features/farmer/ai_disease/diagnosis_history_screen.dart';
import 'features/farmer/ai_disease/camera_capture_screen.dart';
import 'services/market/price_alert_poller.dart';
import 'features/farmer/marketplace/agri_store_screen.dart';
import 'features/farmer/fertilizer/fertilizer_calculator_screen.dart';
import 'features/farmer/fertilizer/fertilizer_recommendations_screen.dart';
import 'features/farmer/crop_health/crop_recommendations_screen.dart';
import 'features/farmer/marketplace/market_map_screen.dart';
import 'features/farmer/fields/add_field_screen.dart';
import 'features/farmer/fields/field_detail_screen.dart';
import 'features/farmer/cultivation_tips/cultivation_tips.dart';
import 'features/farmer/pests_and_diseases/pests_and_diseases.dart';
import 'features/farmer/pests_and_diseases/pests_diseases_alerts.dart';
import 'services/voice_assistant.dart';
import 'features/farmer/home/voice_enabled_home.dart';
import 'features/farmer/chatbot/voice_assistant_screen.dart';

import 'app/student_root_scaffold.dart';
import 'app/gardening_root_scaffold.dart';
import 'app/stt_locales_screen.dart';
import 'features/student&researcher/student/medical_crops/medical_crop_selection_screen.dart';
import 'features/home_gardening/gardening_plants/gardening_crops_selection.dart';
import 'features/auth/upload_example_screen.dart';
import 'features/farmer/profile/agroai_info_screen.dart';
import 'features/farmer/community/ask_community_screen.dart';
import 'features/student&researcher/student/education/video_library_screen.dart'
    as student_video;
import 'features/student&researcher/student/home/plant_doctor_screen.dart';
import 'features/student&researcher/student/home/study_groups_screen.dart';
import 'features/student&researcher/student/knowledge/plant_encyclopedia_screen.dart';
import 'features/student&researcher/student/home/pest_disease_database_screen.dart';
import 'features/student&researcher/student/home/internship_screen.dart';
import 'features/student&researcher/student/home/scholarship_screen.dart';
import 'features/farmer/settings/privacy_center_screen.dart';
import 'features/farmer/settings/about_screen.dart';
import 'features/farmer/settings/settings_screen.dart';
import 'services/google_cloud_tts_service_v2.dart';
import 'services/translation/unified_translation_service.dart';
import 'services/translation/translation_service.dart';
import 'services/translation/translation_mixin.dart';
import 'widgets/translated_text.dart';
import 'config/api_keys.dart';
// Removed web JS interop for Google Maps key injection; index.html loads the script directly.

/// Global helper to get fallback translations
/// Used by TranslationMixin when Google API fails
String? getFallbackTranslation(String text, String languageCode) {
  return _RootScaffoldState.fallbackTranslations[languageCode]?[text];
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 🔐 Initialize Security System (Encryption & Data Protection)
  try {
    await LocalStore.initialize();
    // ignore: avoid_print
    print('✓ Security System initialized (AES-256-GCM encryption)');
  } catch (e) {
    // ignore: avoid_print
    print('⚠️ Security initialization error: $e');
  }

  // 🛡️ Initialize Advanced Security System (Apple-Level Protection)
  try {
    final security = AdvancedSecurityOrchestrator();
    final result = await security.initializeAll();

    if (result.success) {
      final status = await security.getSecurityStatus();
      // ignore: avoid_print
      print('✅ Advanced Security Active - Score: ${status.score}/100');
      // ignore: avoid_print
      print('   └─ Biometric: ${status.biometricAvailable ? "✓" : "✗"}');
      // ignore: avoid_print
      print('   └─ Anti-RE: ${status.antiREActive ? "✓" : "✗"}');
      // ignore: avoid_print
      print('   └─ Network: ${status.networkSecure ? "✓" : "✗"}');
      // ignore: avoid_print
      print('   └─ Privacy: ${status.privacyScore}/100');

      if (!security.isSecure) {
        final recommendations = await security.getRecommendations();
        if (recommendations.isNotEmpty) {
          // ignore: avoid_print
          print('⚠️ Security Recommendations:');
          for (final rec in recommendations.take(3)) {
            // ignore: avoid_print
            print('   • $rec');
          }
        }
      }
    } else {
      // ignore: avoid_print
      print('⚠️ Security initialization: ${result.message}');
    }
  } catch (e) {
    // ignore: avoid_print
    print('⚠️ Security initialization error: $e');
  }

  // Initialize Google Cloud TTS Service (premium Neural2 voices)
  try {
    final cloudTTSService = GoogleCloudTTSService();
    await cloudTTSService.initialize();
    // ignore: avoid_print
    print('✓ Google Cloud TTS initialized (Neural2 voices available)');
  } catch (e) {
    // ignore: avoid_print
    print('⚠️ Google Cloud TTS not available: $e');
    // App will fallback to device TTS automatically
  }

  // Initialize Three-Tier Translation Service (Google → Azure → Fallback)
  try {
    await UnifiedTranslationService().initialize();
    // Initialize comprehensive translation service (for backward compatibility)
    await TranslationService().initialize(
      apiKey: ApiKeys.googleTranslate,
      targetLanguage: 'en', // Will be updated based on user preference
    );
    // Initialize common app translations
    await AppTranslations().initialize();
    // ignore: avoid_print
    print('✓ Unified Translation Service initialized');
    // ignore: avoid_print
    print('  Priority: Google Cloud → Azure → Fallback');
    // ignore: avoid_print
    print('✓ Multi-language support ready for all roles');
  } catch (e) {
    // ignore: avoid_print
    print('⚠️ Translation service error: $e');
    // ignore: avoid_print
    print('  Fallback translations will be used');
  }

  // Guard Firebase initialization so web/debug exceptions are surfaced cleanly
  // instead of terminating the app/main isolate silently.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Initialize Firebase App Check. Only activate providers appropriate to the
    // current platform to avoid calling native providers from web (which can
    // cause JS interop type errors). For web, require a ReCaptcha site key; if
    // absent, skip App Check activation on web.
    const webSiteKey = String.fromEnvironment(
      'APP_CHECK_RECAPTCHA_KEY',
      // reCAPTCHA v3 Site Key from Google Cloud Console
      // This enables phone authentication on web without test numbers
      defaultValue: '6LfxAkQsAAAAAK2pNVBihWw64qOlwUSEnzekfdEw',
    );
    if (kIsWeb) {
      if (webSiteKey.isNotEmpty) {
        await FirebaseAppCheck.instance.activate(
          providerWeb: ReCaptchaV3Provider(webSiteKey),
        );
        // ignore: avoid_print
        print('✅ Firebase App Check activated with reCAPTCHA v3');
      } else {
        // Intentionally skip App Check activation on web when no site key is
        // provided. This prevents calling android/apple providers in a browser
        // context which triggers JS interop errors.
        // ignore: avoid_print
        print(
          '⚠️ No reCAPTCHA key provided. Phone auth will only work with test numbers.',
        );
        // ignore: avoid_print
        print(
          '   Add test numbers in Firebase Console → Authentication → Phone → Phone numbers for testing',
        );
      }
    } else {
      // Firebase App Check is disabled on Android/iOS to avoid conflicts with Phone Authentication
      // Phone Auth uses its own Play Integrity verification through Firebase Authentication settings
      // App Check is only needed for additional API protection (Firestore, Storage, etc.)
      // and can interfere with phone auth flow if enabled
      // ignore: avoid_print
      print('⚠️ Firebase App Check disabled on native platforms');
      // ignore: avoid_print
      print(
        '   Phone authentication uses Play Integrity directly via Firebase Auth settings',
      );

      // If you need App Check for other Firebase services (Firestore, Storage), uncomment:
      // if (Platform.isAndroid) {
      //   await FirebaseAppCheck.instance.activate(
      //     providerAndroid: AndroidPlayIntegrityProvider(),
      //   );
      // } else if (Platform.isIOS) {
      //   await FirebaseAppCheck.instance.activate(
      //     providerApple: AppleDeviceCheckProvider(),
      //   );
      // }
    }

    runApp(const AgroAIPro());
  } catch (e, st) {
    // Print full error so terminal/devtools show the cause.
    // Also start a minimal app that displays the error so the UI doesn't stay blank
    // when initialization on web fails (commonly due to interop/version mismatches).
    // This prevents the main isolate from terminating silently and makes debugging easier.
    // ignore: avoid_print
    print('Firebase initialization failed:');
    // ignore: avoid_print
    print(e);
    // ignore: avoid_print
    print(st);
    runApp(ErrorInitApp(error: e));
  }
}

class ErrorInitApp extends StatelessWidget {
  final Object error;
  const ErrorInitApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AgroAI Pro - Init Error',
      home: Scaffold(
        appBar: AppBar(title: const Text('Initialization Error')),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Firebase failed to initialize. See console for details.',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                Text(error.toString()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Simple widget that routes users based on Firebase auth state.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  void initState() {
    super.initState();
    // Listen once and navigate based on sign-in state
    FirebaseAuth.instance.authStateChanges().listen((user) async {
      // If signed in, go to home; otherwise go to auth flow
      if (user != null) {
        // Ensure LocalStore has uid if needed
        await LocalStore.saveProfile({'uid': user.uid});
        if (mounted) Navigator.of(context).pushReplacementNamed(AppRoutes.home);
      } else {
        if (mounted) Navigator.of(context).pushReplacementNamed(AppRoutes.auth);
      }
    });
  }

  @override
  Widget build(BuildContext context) => const SplashScreen();
}

class AgroAIPro extends StatefulWidget {
  const AgroAIPro({super.key});

  @override
  State<AgroAIPro> createState() => _AgroAIProState();
}

class _AgroAIProState extends State<AgroAIPro> {
  Locale _locale = const Locale('en');

  @override
  void initState() {
    super.initState();
    _restoreLocale();
    // Start market alert poller in foreground
    MarketPriceAlertPoller.instance.start();
  }

  Future<void> _restoreLocale() async {
    final loc = await LocalStore.loadLocale();
    if (loc != null && mounted) {
      setState(() => _locale = loc);
      // Sync unified translation service with locale
      await UnifiedTranslationService().setTargetLanguage(loc.languageCode);
      await TranslationService().setLanguage(loc.languageCode);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF2E7D32), // green primary
      brightness: Brightness.light,
    );

    return LocaleController(
      locale: _locale,
      setLocale: (loc) async {
        setState(() => _locale = loc);
        await LocalStore.saveLocale(loc);
        // Sync unified translation service (Google → Azure → Fallback)
        await UnifiedTranslationService().setTargetLanguage(loc.languageCode);
        await TranslationService().setLanguage(loc.languageCode);
        // Clear all translation caches to force fresh translations
        UnifiedTranslationService().clearCache();
        // ignore: avoid_print
        print(
          '🔄 Language changed to: ${loc.languageCode} - All translation caches cleared',
        );
      },
      child: MaterialApp(
        title: 'AgroAI Pro',
        debugShowCheckedModeBanner: false,
        locale: _locale,
        navigatorObservers: [VoiceAssistantNavObserver()],
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: 0.9,
          maxScaleFactor: 1.3,
          child: child!,
        ),
        theme: ThemeData(
          colorScheme: colorScheme,
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFF7F9F7),
          appBarTheme: AppBarTheme(
            backgroundColor: colorScheme.surface,
            foregroundColor: colorScheme.onSurface,
            elevation: 0,
          ),
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: colorScheme.surface,
            // Slightly darker pill tint per request
            indicatorColor: colorScheme.primaryContainer.withValues(
              alpha: 0.40,
            ),
            indicatorShape: const StadiumBorder(),
            iconTheme: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return IconThemeData(
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
                size: 26,
              );
            }),
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return TextStyle(
                fontSize: selected ? 13 : 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              );
            }),
          ),
        ),
        localizationsDelegates: const [
          ...AppLocalizations.localizationsDelegates,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        initialRoute: const bool.fromEnvironment('AGROAI_DEMO')
            ? AppRoutes.demo
            : AppRoutes.splash,
        routes: {
          '/auth-gate': (_) => const AuthGate(),
          AppRoutes.splash: (_) => const SplashScreen(),
          AppRoutes.language: (_) => const LanguageSelectionScreen(),
          AppRoutes.auth: (_) => const AuthScreen(),
          AppRoutes.voiceAssistantIntro: (_) =>
              const VoiceAssistantIntroScreen(),
          AppRoutes.voiceAssistant: (_) => const VoiceAssistantScreen(),
          AppRoutes.speechRecognitionIntro: (_) =>
              const SpeechRecognitionIntroScreen(),
          AppRoutes.roleSelection: (_) => const RoleSelectionScreen(),
          AppRoutes.profileSetup: (_) => const ProfileSetupScreen(),
          AppRoutes.cropSelection: (_) => const CropSelectionScreen(),
          AppRoutes.medicalCropSelection: (_) =>
              const MedicalCropSelectionScreen(),
          AppRoutes.home: (ctx) => FutureBuilder<String?>(
            future: LocalStore.getUserRole(),
            builder: (c, s) {
              final role = s.data ?? 'farmer';
              if (role == 'student') return const StudentRootScaffold();
              if (role == 'gardening') return const GardeningRootScaffold();
              return const RootScaffold();
            },
          ),
          AppRoutes.demo: (_) => const AgroAIDemoScreen(),
          AppRoutes.userProfiles: (_) => const UserProfilesScreen(),
          // Profile hub: reuse the _ProfileTab UI as a standalone screen
          '/profile-hub': (_) => const Scaffold(body: _ProfileTab()),
          AppRoutes.aiDiseaseDetection: (_) => const AiDiseaseDetectionScreen(),
          AppRoutes.aiDiseaseCamera: (_) => const CameraCaptureScreen(),
          AppRoutes.diagnosisHistory: (_) => const DiagnosisHistoryScreen(),
          AppRoutes.aiCropAdvisory: (_) => const AiCropAdvisoryScreen(),
          AppRoutes.aiCropAdvisoryDetail: (_) => const AiCropDetailScreen(),
          AppRoutes.soilHealth: (_) => const SoilHealthScreen(),
          AppRoutes.weatherIntelligence: (_) =>
              const WeatherIntelligenceScreen(),
          AppRoutes.aiGrowthDashboard: (_) => const AiGrowthDashboardScreen(),
          AppRoutes.addField: (_) => const AddFieldScreen(),
          AppRoutes.fieldDetail: (ctx) {
            final id = ModalRoute.of(ctx)?.settings.arguments as String?;
            if (id == null) {
              return const Scaffold(
                body: Center(child: Text('Field id missing')),
              );
            }
            return FieldDetailScreen(fieldId: id);
          },
          AppRoutes.pestForecasting: (_) => const PestForecastingScreen(),
          AppRoutes.marketplace: (_) => const NewMarketplaceScreen(),
          AppRoutes.agriStore: (_) => const AgriStoreScreen(),
          AppRoutes.agriOrderHistory: (_) => const AgriOrderHistoryScreen(),
          AppRoutes.financeInsurance: (_) => const FinanceInsuranceScreen(),
          AppRoutes.community: (_) => const CommunityScreen(),
          '/ask-community': (_) => const AskCommunityScreen(),
          AppRoutes.govtSchemes: (_) => const GovtSchemesScreen(),
          AppRoutes.offlineMode: (_) => const OfflineModeScreen(),
          AppRoutes.aiChatbot: (_) => const AiChatbotScreen(),
          AppRoutes.smartNotifications: (_) => const SmartNotificationsScreen(),
          AppRoutes.videoLibrary: (_) => const VideoLibraryScreen(),
          AppRoutes.cultivationTips: (_) => const CultivationTipsScreen(),
          AppRoutes.pestsAndDiseases: (_) => const PestsAndDiseasesScreen(),
          AppRoutes.pestsDiseasesAlerts: (_) =>
              const PestsDiseasesAlertsScreen(),

          AppRoutes.gardeningLogin: (_) => const HomeGardeningLoginScreen(),
          AppRoutes.gardeningHome: (_) => const GardeningRootScaffold(),
          AppRoutes.gardeningProfile: (_) => const HomeGardeningProfileScreen(),
          AppRoutes.gardeningCropsSelection: (context) {
            // Check if we have arguments to determine if this is first-time setup
            final args =
                ModalRoute.of(context)?.settings.arguments
                    as Map<String, dynamic>?;
            final isFirstTime = args?['isFirstTimeSetup'] as bool? ?? false;
            return GardeningCropsSelection(isFirstTimeSetup: isFirstTime);
          },
          AppRoutes.studentHome: (_) => const StudentRootScaffold(),
          '/student-profile': (_) => const StudentProfileScreen(),
          '/student-video-library': (_) =>
              const student_video.VideoLibraryScreen(),
          '/plant-doctor': (_) => const PlantDoctorScreen(),
          '/plant-encyclopedia': (_) => const PlantEncyclopediaScreen(),
          '/study-groups': (_) => const StudyGroupsScreen(),
          '/pest-disease-database': (_) => const PestDiseaseDatabaseScreen(),
          '/internships': (_) => const InternshipScreen(),
          '/scholarships': (_) => const ScholarshipScreen(),
          '/market-map': (_) => const MarketMapScreen(),
          AppRoutes.fertilizerCalculator: (_) =>
              const FertilizerCalculatorScreen(),
          AppRoutes.fertilizerRecommendations: (_) =>
              const FertilizerRecommendationsScreen(),
          AppRoutes.cropRecommendations: (_) =>
              const CropRecommendationsScreen(),

          '/stt-locales': (_) => const SttLocalesScreen(),
          '/upload-example': (_) => const UploadExampleScreen(),
          AppRoutes.privacyCenter: (_) => const PrivacyCenterScreen(),
          AppRoutes.about: (_) => const AboutScreen(),
          AppRoutes.settings: (_) => const SettingsScreen(),
        },
      ),
    );
  }
}

class RootScaffold extends StatefulWidget {
  const RootScaffold({super.key});

  @override
  State<RootScaffold> createState() => _RootScaffoldState();
}

class _RootScaffoldState extends State<RootScaffold> with TranslationMixin {
  int _index = 0;

  final _tabs = const [
    _HomeTab(),
    _AssistantTab(),
    _MarketplaceTab(),
    _AnalyticsTab(),
    _CommunityTab(),
  ];

  // Fallback translations for bottom navigation tabs, drawer menu, and features
  // Made public (removed _) so it can be accessed by TranslationMixin
  static const Map<String, Map<String, String>> fallbackTranslations = {
    'en': {
      'Home': 'Home',
      'Assistant': 'Assistant',
      'Market': 'Market',
      'Analytics': 'Analytics',
      'Community': 'Community',
      'AI Assistant': 'AI Assistant',
      'Marketplace': 'Marketplace',
      'Profile': 'Profile',
      'Sign out': 'Sign out',
      'Sign out?': 'Sign out?',
      'You will be returned to the sign-in screen.':
          'You will be returned to the sign-in screen.',
      'Cancel': 'Cancel',
      'Offline Mode': 'Offline Mode',
      'AI Chatbot\n(Assistant)': 'AI Chatbot\n(Assistant)',
      'AI Disease\nDetection': 'AI Disease\nDetection',
      'Marketplace\n& Supply': 'Marketplace\n& Supply',
      'Agri Store\n(Products)': 'Agri Store\n(Products)',
      'Finance\n& Insurance': 'Finance\n& Insurance',
      'Govt Schemes\n& Subsidies': 'Govt Schemes\n& Subsidies',
      'Nearby Stores\n& Map': 'Nearby Stores\n& Map',
      'Growth\nDashboard': 'Growth\nDashboard',
      'Soil\nHealth & Fertility': 'Soil\nHealth & Fertility',
      'Pest & Disease\nForecasting': 'Pest & Disease\nForecasting',
      'Community\n& Q&A': 'Community\n& Q&A',
      'Smart\nNotifications': 'Smart\nNotifications',
      'User Profiles\n& Farm Mgmt': 'User Profiles\n& Farm Mgmt',
      'Offline\nMode': 'Offline\nMode',
      'Voice\nAssistant': 'Voice\nAssistant',
      'AgroAI\nInfo': 'AgroAI\nInfo',
      // Crop Advisory - English
      'Crop Advisory': 'Crop Advisory',
      'Database Crops': 'Database Crops',
      'AI Search': 'AI Search',
      'All Seasons': 'All Seasons',
      'Kharif (Monsoon Season)': 'Kharif (Monsoon Season)',
      'Rabi (Winter Season)': 'Rabi (Winter Season)',
      'Zaid (Summer Season)': 'Zaid (Summer Season)',
      'Summer': 'Summer',
      'Winter': 'Winter',
      'Monsoon': 'Monsoon',
      'Search crops… (e.g., Rice, Wheat)': 'Search crops… (e.g., Rice, Wheat)',
      'Natural Farming Techniques': 'Natural Farming Techniques',
      'Duration': 'Duration',
      'Water Need': 'Water Need',
      'Difficulty': 'Difficulty',
      'View Details': 'View Details',
      'Search any crop (e.g., Sunflower, Cabbage)':
          'Search any crop (e.g., Sunflower, Cabbage)',
      'Hide Crop Selector': 'Hide Crop Selector',
      'Clear': 'Clear',
      'AI Generated Crops': 'AI Generated Crops',
      'Generating AI information...': 'Generating AI information...',
      'Please wait...': 'Please wait...',
      'Processing': 'Processing',
      'crops': 'crops',
      'No crops generated yet': 'No crops generated yet',
      'Select crops from list or search to generate AI info':
          'Select crops from list or search to generate AI info',
      'Tip: AI will generate comprehensive farming info':
          'Tip: AI will generate comprehensive farming info',
      'Very High': 'Very High',
      'High': 'High',
      'Medium': 'Medium',
      'Low': 'Low',
      'Easy': 'Easy',
      'Hard': 'Hard',
      'Fruits': 'Fruits',
      'Vegetables': 'Vegetables',
      'Cereals': 'Cereals',
      'Pulses': 'Pulses',
      'Cash Crops': 'Cash Crops',
      'Spices': 'Spices',
      'Oil Seeds': 'Oil Seeds',
      'Plantation Crops': 'Plantation Crops',
      'Fodder': 'Fodder',
      'Flowers': 'Flowers',
      'Select up to 10 crops you are interested in.':
          'Select up to 10 crops you are interested in.',
      // Post Crop Onboarding Screen
      'Skip': 'Skip',
      'Next': 'Next',
      'Finish': 'Finish',
      'Instant Disease Detection': 'Instant Disease Detection',
      'Snap a photo to get instant AI diagnosis and advice.':
          'Snap a photo to get instant AI diagnosis and advice.',
      'Great Product Deals': 'Great Product Deals',
      'Find quality inputs at the best prices near you.':
          'Find quality inputs at the best prices near you.',
      'Supportive Farming Community': 'Supportive Farming Community',
      'Ask questions and learn from fellow farmers.':
          'Ask questions and learn from fellow farmers.',
      'Helpful Growing Tips': 'Helpful Growing Tips',
      'Timely insights to improve yield and reduce losses.':
          'Timely insights to improve yield and reduce losses.',
      'Access to device location': 'Access to device location',
      "To provide you with localized content, AgroAI Pro needs access to your device's location.":
          "To provide you with localized content, AgroAI Pro needs access to your device's location.",
      "To provide you with localized content, we may need your device's location.":
          "To provide you with localized content, we may need your device's location.",
      'View Full Details': 'View Full Details',
      'Season': 'Season',
      'Generate': 'Generate',
      'Enter Crop Name': 'Enter Crop Name',
      'e.g., Sunflower, Cabbage, Cucumber...':
          'e.g., Sunflower, Cabbage, Cucumber...',
      'Generating crop information...': 'Generating crop information...',
      'AI will generate comprehensive farming information including NPK requirements, growth stages, diseases, and tips.':
          'AI will generate comprehensive farming information including NPK requirements, growth stages, diseases, and tips.',
      // Crop Detail Screen - English
      'Back': 'Back',
      'Back to Crops': 'Back to Crops',
      'Expected Yield': 'Expected Yield',
      'Natural Farming Guide for': 'Natural Farming Guide for',
      'Quick Actions': 'Quick Actions',
      'Set Planting Reminder': 'Set Planting Reminder',
      'View scheduled reminders': 'View scheduled reminders',
      'Set irrigation reminders': 'Set irrigation reminders',
      'Cancel irrigation reminders': 'Cancel irrigation reminders',
      'NPK Calculator': 'NPK Calculator',
      'Connect with Farmers': 'Connect with Farmers',
      'Download Guide PDF': 'Download Guide PDF',
      'Current Season': 'Current Season',
      'Optimal planting time': 'Optimal planting time',
      'Regional Experts': 'Regional Experts',
      'Contact Expert': 'Contact Expert',
      'Coming soon': 'Coming soon',
      'Coming Soon': 'Coming Soon',
      'This feature is under development': 'This feature is under development',
      'Stay tuned for updates': 'Stay tuned for updates',
      // Soil Health Screen
      'Smart Soil Analysis': 'Smart Soil Analysis',
      'Soil Test History': 'Soil Test History',
      'Your previous soil tests will appear here.':
          'Your previous soil tests will appear here.',
      'Start by taking an AI analysis or lab test!':
          'Start by taking an AI analysis or lab test!',
      'How to Use Smart Soil Analysis': 'How to Use Smart Soil Analysis',
      '📸 AI Analysis': '📸 AI Analysis',
      'Take a photo of your soil and get instant AI-powered analysis with recommendations.':
          'Take a photo of your soil and get instant AI-powered analysis with recommendations.',
      '📊 Dashboard': '📊 Dashboard',
      'View your soil health score, NPK levels, and personalized recommendations.':
          'View your soil health score, NPK levels, and personalized recommendations.',
      '🧪 Lab Test': '🧪 Lab Test',
      'Record professional lab test results for accurate tracking and analysis.':
          'Record professional lab test results for accurate tracking and analysis.',
      '🌱 Fertilizer': '🌱 Fertilizer',
      'Get AI-powered fertilizer recommendations based on your soil and crops.':
          'Get AI-powered fertilizer recommendations based on your soil and crops.',
      '📅 Calendar': '📅 Calendar',
      'Follow seasonal soil management activities for optimal soil health.':
          'Follow seasonal soil management activities for optimal soil health.',
      '🌿 Organic': '🌿 Organic',
      'Discover organic and natural solutions for soil improvement.':
          'Discover organic and natural solutions for soil improvement.',
      'AI-Powered Soil Analysis': 'AI-Powered Soil Analysis',
      'Take a photo of your soil and get instant AI analysis':
          'Take a photo of your soil and get instant AI analysis',
      'Error taking photo: ': 'Error taking photo: ',
      'Error picking image: ': 'Error picking image: ',
      'Failed to speak: ': 'Failed to speak: ',
      'Analyzing soil image...': 'Analyzing soil image...',
      'Please wait while our AI examines your soil':
          'Please wait while our AI examines your soil',
      '🔊 Listen to Analysis': '🔊 Listen to Analysis',
      '⏸ Stop Speaking': '⏸ Stop Speaking',
      '📝 Analysis Results': '📝 Analysis Results',
      'Take a Clear Photo': 'Take a Clear Photo',
      'Capture soil from 6-8 inches depth in good lighting':
          'Capture soil from 6-8 inches depth in good lighting',
      'Our AI examines color, texture, moisture, and more':
          'Our AI examines color, texture, moisture, and more',
      'Receive actionable advice for soil improvement':
          'Receive actionable advice for soil improvement',
      'No scheduled reminders found': 'No scheduled reminders found',
      'Scheduled reminders': 'Scheduled reminders',
      'Close': 'Close',
      'Cancel reminders': 'Cancel reminders',
      'Cancelled scheduled reminders': 'Cancelled scheduled reminders',
      'Failed to cancel reminders': 'Failed to cancel reminders',
      'Start time': 'Start time',
      'Pick time': 'Pick time',
      'Recurrence': 'Recurrence',
      'Daily': 'Daily',
      'Every 2 days': 'Every 2 days',
      'Weekdays': 'Weekdays',
      'Pick end date': 'Pick end date',
      'Repeat count:': 'Repeat count:',
      'Pick weekdays to include:': 'Pick weekdays to include:',
      'Schedule': 'Schedule',
      'Irrigation reminders scheduled': 'Irrigation reminders scheduled',
      'Irrigation reminders cancelled': 'Irrigation reminders cancelled',
      'Current N (kg/ha)': 'Current N (kg/ha)',
      'Current P (kg/ha)': 'Current P (kg/ha)',
      'Current K (kg/ha)': 'Current K (kg/ha)',
      'Area': 'Area',
      'Calculate': 'Calculate',
      'Recommended additions': 'Recommended additions',
      'No NPK targets available for': 'No NPK targets available for',
      // Crop Detail Screen (crop_detail_screen.dart) - unique strings only
      'Download PDF': 'Download PDF',
      'Share': 'Share',
      'Overview': 'Overview',
      'Growth': 'Growth',
      'Diseases': 'Diseases',
      'Tips': 'Tips',
      'Category': 'Category',
      'Water Requirement': 'Water Requirement',
      'Difficulty Level': 'Difficulty Level',
      'Plant Spacing': 'Plant Spacing',
      'Growth Stages': 'Growth Stages',
      'Stage': 'Stage',
      'Timeline': 'Timeline',
      'Activities': 'Activities',
      'days': 'days',
      'NPK Fertilizer Calculator': 'NPK Fertilizer Calculator',
      'Calculate fertilizer requirements based on your field area':
          'Calculate fertilizer requirements based on your field area',
      'Enter your field area to calculate precise NPK requirements':
          'Enter your field area to calculate precise NPK requirements',
      'Field Area (acres)': 'Field Area (acres)',
      'Enter area in acres': 'Enter area in acres',
      'acres': 'acres',
      'Recommended NPK Dosage': 'Recommended NPK Dosage',
      'Nitrogen (N)': 'Nitrogen (N)',
      'Phosphorus (P)': 'Phosphorus (P)',
      'Potassium (K)': 'Potassium (K)',
      'Per acre:': 'Per acre:',
      'For your field:': 'For your field:',
      'Application Timing': 'Application Timing',
      'Basal (at planting)': 'Basal (at planting)',
      'Top dressing': 'Top dressing',
      'Organic Alternatives': 'Organic Alternatives',
      'Common Diseases': 'Common Diseases',
      'Disease': 'Disease',
      'Symptoms': 'Symptoms',
      'Treatment': 'Treatment',
      'Cultivation Tips': 'Cultivation Tips',
      'PDF Generated Successfully!': 'PDF Generated Successfully!',
      'PDF saved:': 'PDF saved:',
      'Open PDF': 'Open PDF',
      'SHARE': 'SHARE',
      'Failed to generate PDF:': 'Failed to generate PDF:',
      'Share feature coming soon!': 'Share feature coming soon!',
      'Generated by AgroAI Pro - Smart Farming Assistant':
          'Generated by AgroAI Pro - Smart Farming Assistant',
      'Date:': 'Date:',
      // AI Disease Detection Screen
      'AI Disease Detection': 'AI Disease Detection',
      'AI Plant Disease Detection': 'AI Plant Disease Detection',
      'Clear history': 'Clear history',
      'Clear history?': 'Clear history?',
      'This will remove all recent detections on this device.':
          'This will remove all recent detections on this device.',
      'Upload Plant Image for Analysis': 'Upload Plant Image for Analysis',
      'Our AI can detect 50+ common pests and diseases with 90%+ accuracy':
          'Our AI can detect 50+ common pests and diseases with 90%+ accuracy',
      'Take Photo': 'Take Photo',
      'Capture image directly with your camera for instant analysis':
          'Capture image directly with your camera for instant analysis',
      'Upload Image': 'Upload Image',
      'Select image from your device gallery or files':
          'Select image from your device gallery or files',
      'Analyze Image': 'Analyze Image',
      'Try Another': 'Try Another',
      'Try with iNaturalist': 'Try with iNaturalist',
      'Nearby Species (iNaturalist) — Explore recent local observations of pests and beneficial insects.':
          'Nearby Species (iNaturalist) — Explore recent local observations of pests and beneficial insects.',
      'Open': 'Open',
      'Recent Detections': 'Recent Detections',
      'No detections yet. Analyze an image to get started.':
          'No detections yet. Analyze an image to get started.',
      'Advanced Detection': 'Advanced Detection',
      'AI identifies 50+ pests and diseases with 90%+ accuracy using deep learning':
          'AI identifies 50+ pests and diseases with 90%+ accuracy using deep learning',
      'Organic Solutions': 'Organic Solutions',
      'Get natural, organic treatment recommendations for sustainable farming':
          'Get natural, organic treatment recommendations for sustainable farming',
      'Track Progress': 'Track Progress',
      'Monitor treatment effectiveness and get follow-up recommendations':
          'Monitor treatment effectiveness and get follow-up recommendations',
      'Treated': 'Treated',
      'Under Treatment': 'Under Treatment',
      'Detected': 'Detected',
      'iNaturalist suggestions': 'iNaturalist suggestions',
      'No suggestions returned.': 'No suggestions returned.',
      'iNaturalist CV failed:': 'iNaturalist CV failed:',
      'Diagnose Tips': 'Diagnose Tips',
      'Got it': 'Got it',
      // AI Disease Result Screen
      'Diagnosis': 'Diagnosis',
      'Date': 'Date',
      'Saved to your diagnoses': 'Saved to your diagnoses',
      'Contact Support': 'Contact Support',
      'Save to your diagnoses': 'Save to your diagnoses',
      'Recommended by AgroAI': 'Recommended by AgroAI',
      'View All': 'View All',
      'Based on active ingredient and availability':
          'Based on active ingredient and availability',
      'See product information on': 'See product information on',
      'Select and apply ONLY ONE of the products to your crops.':
          'Select and apply ONLY ONE of the products to your crops.',
      'Product recommendations are based on the following active ingredients:':
          'Product recommendations are based on the following active ingredients:',
      'Application instructions': 'Application instructions',
      'Find out how to use your plant medicine':
          'Find out how to use your plant medicine',
      'Dosage calculator': 'Dosage calculator',
      'Which product do you have?': 'Which product do you have?',
      'Search product or active ingredient':
          'Search product or active ingredient',
      'Area (acres)': 'Area (acres)',
      'Application rate (ml per acre)': 'Application rate (ml per acre)',
      'Dilution (ml per liter of water)': 'Dilution (ml per liter of water)',
      'Calculate dosage': 'Calculate dosage',
      'Get the exact dosage, dilution, application frequency, and pre-harvest interval for your plot.':
          'Get the exact dosage, dilution, application frequency, and pre-harvest interval for your plot.',
      'Dosage for': 'Dosage for',
      'Recommended rate': 'Recommended rate',
      'ml/acre': 'ml/acre',
      'ml per liter of water': 'ml per liter of water',
      'Total product': 'Total product',
      'Water required': 'Water required',
      'Foliar spray, every 7-10 days': 'Foliar spray, every 7-10 days',
      'PHI': 'PHI',
      'Survey': 'Survey',
      'Answering the following questions will help us build a better service for you. Thank you!':
          'Answering the following questions will help us build a better service for you. Thank you!',
      'How much of your crop looks damaged or has symptoms right now?':
          'How much of your crop looks damaged or has symptoms right now?',
      'The field looks completely healthy - no visible symptoms.':
          'The field looks completely healthy - no visible symptoms.',
      'Only a few individual plants are affected here and there.':
          'Only a few individual plants are affected here and there.',
      'Some areas of the field show symptoms (less than 50% of the field).':
          'Some areas of the field show symptoms (less than 50% of the field).',
      'Half of the field shows symptoms - every second crop is affected.':
          'Half of the field shows symptoms - every second crop is affected.',
      'Most of the field is affected (more than 50% of the crops)':
          'Most of the field is affected (more than 50% of the crops)',
      'Whole field is affected (every crop has symptoms)':
          'Whole field is affected (every crop has symptoms)',
      'How useful did you find this diagnosis?':
          'How useful did you find this diagnosis?',
      'AI Recommendations': 'AI Recommendations',
      'Powered by Gemini AI': 'Powered by Gemini AI',
      'Listen to recommendations': 'Listen to recommendations',
      'Stop reading': 'Stop reading',
      'Severity': 'Severity',
      'Recovery': 'Recovery',
      'Estimated Harvest': 'Estimated Harvest',
      'Listen to this section': 'Listen to this section',
      'Action': 'Action',
      'Maintain': 'Maintain',
      'Treat': 'Treat',
      'AI-generated recommendations. Always consult local agricultural experts for critical decisions.':
          'AI-generated recommendations. Always consult local agricultural experts for critical decisions.',
      'Support Team Notified': 'Support Team Notified',
      'Our agricultural experts will review your image and contact you within 24 hours.':
          'Our agricultural experts will review your image and contact you within 24 hours.',
      'AI Analysis Results': 'AI Analysis Results',
      'Powered by': 'Powered by',
      'Plant': 'Plant',
      'Expected Recovery': 'Expected Recovery',
      'Symptoms Observed': 'Symptoms Observed',
      'Treatment Recommendations': 'Treatment Recommendations',
      'Prevention Measures': 'Prevention Measures',
      'View Complete Analysis': 'View Complete Analysis',
      'AI-powered analysis. Consult agricultural experts for critical decisions.':
          'AI-powered analysis. Consult agricultural experts for critical decisions.',
      'Listen': 'Listen',
      'Mild': 'Mild',
      'Moderate': 'Moderate',
      'Severe': 'Severe',
      'by': 'by',
      // Camera Capture Screen
      'AgroAi Pro works best with crops 😎':
          'AgroAi Pro works best with crops 😎',
      'Fit the crop damage\nwithin the frame':
          'Fit the crop damage\nwithin the frame',
      '1. Get close to the crop and make sure to fit the crop damage within the frame.':
          '1. Get close to the crop and make sure to fit the crop damage within the frame.',
      '2. Make sure the camera is properly focused on the crop damage.':
          '2. Make sure the camera is properly focused on the crop damage.',
      "3. Make sure the crop is clearly visible and it's not too dark or bright.":
          "3. Make sure the crop is clearly visible and it's not too dark or bright.",
      // Diagnosis History Screen
      'Your diagnoses': 'Your diagnoses',
      'Clear all': 'Clear all',
      'No diagnoses yet': 'No diagnoses yet',
      'Capture a crop damage photo to get started':
          'Capture a crop damage photo to get started',
      // iNaturalist Map Screen
      'Map: iNaturalist Observations': 'Map: iNaturalist Observations',
      'Markers are clustered by proximity. Zoom in to see individual observations.':
          'Markers are clustered by proximity. Zoom in to see individual observations.',
      'observations': 'observations',
      'Observation': 'Observation',
      // iNaturalist Nearby Screen
      'Nearby Species (iNaturalist)': 'Nearby Species (iNaturalist)',
      'Pests only': 'Pests only',
      'Radius': 'Radius',
      'Show on Map': 'Show on Map',
      'View on iNaturalist': 'View on iNaturalist',
      'Research Grade': 'Research Grade',
      'Needs ID': 'Needs ID',
      'Casual': 'Casual',
      'Error': 'Error',
      'Map view': 'Map view',
      'Open on iNaturalist': 'Open on iNaturalist',
      'Unknown': 'Unknown',
      'Observed': 'Observed',
      'km': 'km',
      // AI Chatbot Screen
      'AgroAI': 'AgroAI',
      'Chat History': 'Chat History',
      'Clear Chat History': 'Clear Chat History',
      'Are you sure you want to delete all your chat history? This action cannot be undone.':
          'Are you sure you want to delete all your chat history? This action cannot be undone.',
      'Delete All': 'Delete All',
      'Chat history cleared': 'Chat history cleared',
      'No response to read': 'No response to read',
      'Failed to read response': 'Failed to read response',
      'Unable to initialize voice input. Please check microphone permissions.':
          'Unable to initialize voice input. Please check microphone permissions.',
      'Select Image Source': 'Select Image Source',
      'Camera': 'Camera',
      'Gallery': 'Gallery',
      'Failed to get response. Please try again.':
          'Failed to get response. Please try again.',
      'Failed to analyze image. Please try again.':
          'Failed to analyze image. Please try again.',
      'Get instant answers powered by Gemini AI':
          'Get instant answers powered by Gemini AI',
      'AgroAI is thinking...': 'AgroAI is thinking...',
      'Try Again': 'Try Again',
      'No chat history yet': 'No chat history yet',
      'Menu': 'Menu',
      'New Chat': 'New Chat',
      'AgroAI Search': 'AgroAI Search',
      'Type your question...': 'Type your question...',
      'Send': 'Send',
      'Voice Input': 'Voice Input',
      'Stop Recording': 'Stop Recording',
      'Welcome to AgroAI': 'Welcome to AgroAI',
      'Your AI farming assistant': 'Your AI farming assistant',
      'Smart Answers': 'Smart Answers',
      'Get expert farming advice instantly':
          'Get expert farming advice instantly',
      'Voice Assistant': 'Voice Assistant',
      'Speak naturally, get answers': 'Speak naturally, get answers',
      'Image Analysis': 'Image Analysis',
      'Upload photos for AI diagnosis': 'Upload photos for AI diagnosis',
      'Real-Time Data': 'Real-Time Data',
      'Live weather, prices, and market info':
          'Live weather, prices, and market info',
      'Sign Out': 'Sign Out',
      'Suggested Prompts': 'Suggested Prompts',
      'What crop should I plant this season?':
          'What crop should I plant this season?',
      '🌾 Best fertilizers for rice?': '🌾 Best fertilizers for rice?',
      '☀️ How to protect crops from heat?':
          '☀️ How to protect crops from heat?',
      '🐛 Common pests in my area?': '🐛 Common pests in my area?',
      '💰 Current market prices?': '💰 Current market prices?',
      '🚜 Modern farming techniques?': '🚜 Modern farming techniques?',
      'Read Aloud': 'Read Aloud',
      'Stop Reading': 'Stop Reading',
      'Copy': 'Copy',
      'Copied to clipboard': 'Copied to clipboard',
      'Product Details': 'Product Details',
      'Loading product information...': 'Loading product information...',
      'View More': 'View More',
      'Search Google': 'Search Google',
      'Could not fetch product details': 'Could not fetch product details',
      'Conversation ended. Voice mode stopped.':
          'Conversation ended. Voice mode stopped.',
      'Analyzing image...': 'Analyzing image...',
      '📸 Image Analysis': '📸 Image Analysis',
      // Voice Assistant Screen
      'Retry': 'Retry',
      'Initializing voice services...': 'Initializing voice services...',
      'Failed to initialize voice services':
          'Failed to initialize voice services',
      '🌾 Crop Advisory': '🌾 Crop Advisory',
      '🛒 Agricultural Stores': '🛒 Agricultural Stores',
      '☀️ Weather Intelligence': '☀️ Weather Intelligence',
      '📊 Market Prices': '📊 Market Prices',
      '💰 Finance & Insurance': '💰 Finance & Insurance',
      '🎓 Govt Schemes': '🎓 Govt Schemes',
      // AI Response Widgets
      'Current Location': 'Current Location',
      'Clear Sky': 'Clear Sky',
      'Humidity': 'Humidity',
      'Wind': 'Wind',
      'Rain': 'Rain',
      'Crop Information': 'Crop Information',
      'Best Season': 'Best Season',
      'Soil Type': 'Soil Type',
      'Growth Duration': 'Growth Duration',
      'Pest/Disease Alert': 'Pest/Disease Alert',
      'Plant Disease': 'Plant Disease',
      'Pest Attack': 'Pest Attack',
      'Prevention': 'Prevention',
      'Action Steps': 'Action Steps',
      'Cost Information': 'Cost Information',
      'Item': 'Item',
      'Available products & prices': 'Available products & prices',
      'Product': 'Product',
      'Contact for price': 'Contact for price',
      'Price on request': 'Price on request',
      'Tap products for more details': 'Tap products for more details',
      'Nearby': 'Nearby',
      'Finding locations near you...': 'Finding locations near you...',
      'Popular locations': 'Popular locations',
      'View Map': 'View Map',
      'Get Directions': 'Get Directions',
      'Using your location to find nearest':
          'Using your location to find nearest',
      'AI Response': 'AI Response',
      'more products available': 'more products available',
      'In Stock': 'In Stock',
      'Out of Stock': 'Out of Stock',
      // Interactive Chat Panel
      'AgroAI Assistant': 'AgroAI Assistant',
      'English': 'English',
      // User Profiles Screen
      'My profile': 'My profile',
      'Give Feedback': 'Give Feedback',
      'Recommend AgroAI Pro': 'Recommend AgroAI Pro',
      'Contact & Social': 'Contact & Social',
      'Thanks': 'Thanks',
      'Thanks to our community and contributors!':
          'Thanks to our community and contributors!',
      'Legal Notices': 'Legal Notices',
      'Address.': 'Address',
      'Edit profile': 'Edit profile',
      'Enter your name': 'Enter your name',
      'Describe yourself to others': 'Describe yourself to others',
      'Language & Country': 'Language & Country',
      'Select app language': 'Select app language',
      'Where are you located?': 'Where are you located?',
      'Use my location': 'Use my location',
      'Detect again': 'Detect again',
      'Taluka (optional)': 'Taluka (optional)',
      'Enter a valid 6-digit PIN code': 'Enter a valid 6-digit PIN code',
      'Your Community languages': 'Your Community languages',
      'Location permission denied': 'Location permission denied',
      'Error saving to cloud:': 'Error saving to cloud:',
      'Unable to fetch location:': 'Unable to fetch location:',
      '📍 Location detected via': '📍 Location detected via',
      'GPS:': 'GPS:',
      'Primary location for weather & nearby stores':
          'Primary location for weather & nearby stores',
      // Detailed Weather Screen
      'Detailed Weather': 'Detailed Weather',
      'Detailed Weather Screen': 'Detailed Weather Screen',
      'This screen will show comprehensive weather information including forecasts, spraying conditions, and detailed analytics.':
          'This screen will show comprehensive weather information including forecasts, spraying conditions, and detailed analytics.',
      'Temperature: 27°C': 'Temperature: 27°C',
      'Humidity: 65%': 'Humidity: 65%',
      'Wind: 12 km/h': 'Wind: 12 km/h',
      'Condition: Partly Cloudy': 'Condition: Partly Cloudy',
      // Weather Demo App
      'AgroAI Pro - Weather Demo': 'AgroAI Pro - Weather Demo',
      'Weather & Spraying Conditions': 'Weather & Spraying Conditions',
      'Enhanced feature following Plantix app patterns':
          'Enhanced feature following Plantix app patterns',
      'Open Weather Details': 'Open Weather Details',
      'View Feature Demo': 'View Feature Demo',
      // Weather Feature Demo
      'Weather Features Demo': 'Weather Features Demo',
      'Real-time temp + min/max': 'Real-time temp + min/max',
      'Levels': 'Levels',
      'Optimal humidity tracking': 'Optimal humidity tracking',
      'Speed & Dir': 'Speed & Dir',
      'For spraying & irrigation': 'For spraying & irrigation',
      'Sun exposure levels': 'Sun exposure levels',
      'AI-based recommendations': 'AI-based recommendations',
      '7-Day': '7-Day',
      'Extended weekly outlook': 'Extended weekly outlook',
      'feature coming soon!': 'feature coming soon!',
      // Weather Intelligence Screen - weather_intelligence_screen_backup.dart
      'Pressure': 'Pressure',
      'Cloud Cover': 'Cloud Cover',
      'Air Quality': 'Air Quality',
      'AQI': 'AQI',
      "Today's Hourly": "Today's Hourly",
      'Set Alert': 'Set Alert',
      'Soil & Crop Live Insights': 'Soil & Crop Live Insights',
      'Location unavailable:': 'Location unavailable:',
      'unknown error': 'unknown error',
      'Today': 'Today',
      'Tomorrow': 'Tomorrow',
      '0% rain': '0% rain',
      '10% rain': '10% rain',
      '85% rain': '85% rain',
      '45% rain': '45% rain',
      '20% rain': '20% rain',
      '5% rain': '5% rain',
      'Perfect for irrigation and field work':
          'Perfect for irrigation and field work',
      'Good day for planting activities': 'Good day for planting activities',
      'Avoid outdoor farming activities': 'Avoid outdoor farming activities',
      'Light work possible, monitor soil drainage':
          'Light work possible, monitor soil drainage',
      'Resume normal farming activities': 'Resume normal farming activities',
      'Excellent for harvesting and spraying':
          'Excellent for harvesting and spraying',
      'Perfect weather for all farm activities':
          'Perfect weather for all farm activities',
      'Farm Advisory': 'Farm Advisory',
      'Irrigation Recommendation': 'Irrigation Recommendation',
      'high': 'high',
      'medium': 'medium',
      'urgent': 'urgent',
      'High evaporation expected. Increase irrigation frequency by 20% for the next 3 days.':
          'High evaporation expected. Increase irrigation frequency by 20% for the next 3 days.',
      'Early morning (5-7 AM) and evening (6-8 PM)':
          'Early morning (5-7 AM) and evening (6-8 PM)',
      'Pesticide Spraying Alert': 'Pesticide Spraying Alert',
      'Low wind conditions ideal for spraying tomorrow morning. Wind speed: 6 km/h':
          'Low wind conditions ideal for spraying tomorrow morning. Wind speed: 6 km/h',
      'Tomorrow 6-9 AM': 'Tomorrow 6-9 AM',
      'Optimal Planting Window': 'Optimal Planting Window',
      'Soil moisture and temperature perfect for sowing kharif crops in next 2 days.':
          'Soil moisture and temperature perfect for sowing kharif crops in next 2 days.',
      'Next 48 hours': 'Next 48 hours',
      'Heavy Rain Warning': 'Heavy Rain Warning',
      'Heavy rainfall (85mm) expected Wednesday. Ensure proper drainage and protect crops.':
          'Heavy rainfall (85mm) expected Wednesday. Ensure proper drainage and protect crops.',
      'Wednesday 12-6 PM': 'Wednesday 12-6 PM',
      'Sugarcane': 'Sugarcane',
      'Transplanting': 'Transplanting',
      'Flowering': 'Flowering',
      'Grand Growth': 'Grand Growth',
      'Fruiting': 'Fruiting',
      'Favorable': 'Favorable',
      'Caution': 'Caution',
      'Excellent': 'Excellent',
      'Warning': 'Warning',
      'Maintain 2-3 cm water level. Current weather ideal for transplanting.':
          'Maintain 2-3 cm water level. Current weather ideal for transplanting.',
      'Continue transplanting over next 3 days':
          'Continue transplanting over next 3 days',
      'Reduce irrigation frequency due to high humidity. Monitor for bollworm.':
          'Reduce irrigation frequency due to high humidity. Monitor for bollworm.',
      'Apply organic pest control if needed':
          'Apply organic pest control if needed',
      'Increase irrigation due to high temperature. Perfect growing conditions.':
          'Increase irrigation due to high temperature. Perfect growing conditions.',
      'Apply fertilizer after irrigation': 'Apply fertilizer after irrigation',
      'Protect from rain on Wednesday. Ensure staking is secure.':
          'Protect from rain on Wednesday. Ensure staking is secure.',
      'Cover plants before rain': 'Cover plants before rain',
      'Growth Stage:': 'Growth Stage:',
      'Weather Guidance': 'Weather Guidance',
      'Recommended Action': 'Recommended Action',
      'Confidence:': 'Confidence:',
      'Pre-Monsoon': 'Pre-Monsoon',
      'Upcoming Season: Monsoon (Kharif)': 'Upcoming Season: Monsoon (Kharif)',
      'Millet': 'Millet',
      'Highly Recommended Plants': 'Highly Recommended Plants',
      'Vegetable': 'Vegetable',
      'Legume': 'Legume',
      'Perfect temperature (25-30°C) and moderate humidity for growth':
          'Perfect temperature (25-30°C) and moderate humidity for growth',
      'Immediate planting recommended': 'Immediate planting recommended',
      '90-120 days': '90-120 days',
      '300-500 quintals/hectare': '300-500 quintals/hectare',
      '₹15-25/kg': '₹15-25/kg',
      'Plant in well-drained soil': 'Plant in well-drained soil',
      'Provide support for climbing': 'Provide support for climbing',
      'Regular watering in morning': 'Regular watering in morning',
      'Protect from heavy rain': 'Protect from heavy rain',
      'Start Growing': 'Start Growing',
      'Current humidity (72%) and temperature ideal for capsicum cultivation':
          'Current humidity (72%) and temperature ideal for capsicum cultivation',
      'Next 2 weeks optimal': 'Next 2 weeks optimal',
      '100-130 days': '100-130 days',
      'Medium-High': 'Medium-High',
      '200-400 quintals/hectare': '200-400 quintals/hectare',
      '₹30-50/kg': '₹30-50/kg',
      'Requires consistent moisture': 'Requires consistent moisture',
      'Shade during extreme heat': 'Shade during extreme heat',
      'Good for greenhouse cultivation': 'Good for greenhouse cultivation',
      'Regular fertilization needed': 'Regular fertilization needed',
      'Excellent growing conditions with upcoming rain forecast':
          'Excellent growing conditions with upcoming rain forecast',
      'Plant before heavy rain (2 day)': 'Plant before heavy rain (2 day)',
      '60-80 days': '60-80 days',
      'Low-Medium': 'Low-Medium',
      '80-120 quintals/hectare': '80-120 quintals/hectare',
      '₹20-35/kg': '₹20-35/kg',
      'Fast growing crop': 'Fast growing crop',
      'Nitrogen-fixing benefits soil': 'Nitrogen-fixing benefits soil',
      'Good companion crop': 'Good companion crop',
      'Harvest before full maturity': 'Harvest before full maturity',
      'Suitable Plants': 'Suitable Plants',
      'Cucumber': 'Cucumber',
      'Good conditions but monitor for high humidity diseases':
          'Good conditions but monitor for high humidity diseases',
      'Suitable with precautions': 'Suitable with precautions',
      '50-70 days': '50-70 days',
      '150-300 quintals/hectare': '150-300 quintals/hectare',
      '₹10-20/kg': '₹10-20/kg',
      'Ensure good drainage': 'Ensure good drainage',
      'Mulching recommended': 'Mulching recommended',
      'Monitor for mildew': 'Monitor for mildew',
      'Harvest regularly for continuous production':
          'Harvest regularly for continuous production',
      'Consider Growing': 'Consider Growing',
      'Okra': 'Okra',
      'Heat tolerant, suitable for current conditions':
          'Heat tolerant, suitable for current conditions',
      'Good time to plant': 'Good time to plant',
      '50-60 days': '50-60 days',
      '100-150 quintals/hectare': '100-150 quintals/hectare',
      '₹15-30/kg': '₹15-30/kg',
      'Drought tolerant crop': 'Drought tolerant crop',
      'Regular harvesting extends season': 'Regular harvesting extends season',
      'Choose warm climate variety': 'Choose warm climate variety',
      'Minimal pest problems': 'Minimal pest problems',
      'Spinach': 'Spinach',
      'Leafy Green': 'Leafy Green',
      'Cool weather preferred, current conditions acceptable':
          'Cool weather preferred, current conditions acceptable',
      'Plant in shaded areas': 'Plant in shaded areas',
      '30-45 days': '30-45 days',
      '50-80 quintals/hectare': '50-80 quintals/hectare',
      '₹12-25/kg': '₹12-25/kg',
      'Prefers partial shade': 'Prefers partial shade',
      'Protect from afternoon heat': 'Protect from afternoon heat',
      'Regular soil moisture': 'Regular soil moisture',
      'Cool season crop': 'Cool season crop',
      'Not Recommended Now': 'Not Recommended Now',
      'Cauliflower': 'Cauliflower',
      'Too warm for optimal growth, wait for cooler weather':
          'Too warm for optimal growth, wait for cooler weather',
      'Wait 2-3 months': 'Wait 2-3 months',
      'Plan after monsoon': 'Plan after monsoon',
      'Consider greenhouse': 'Consider greenhouse',
      'Wait for Better Weather': 'Wait for Better Weather',
      'Cabbage': 'Cabbage',
      'Prefers cooler temperatures, current weather too warm':
          'Prefers cooler temperatures, current weather too warm',
      'October-November better': 'October-November better',
      'Wait for winter season': 'Wait for winter season',
      'Try heat-tolerant varieties': 'Try heat-tolerant varieties',
      'Carrot': 'Carrot',
      'Root Vegetable': 'Root Vegetable',
      'High soil temperature affects root development':
          'High soil temperature affects root development',
      'Post-monsoon recommended': 'Post-monsoon recommended',
      'Plant in raised beds': 'Plant in raised beds',
      'Avoid extreme heat': 'Avoid extreme heat',
      'Wait for cooler weather': 'Wait for cooler weather',
      'Why Now?': 'Why Now?',
      'Harvest': 'Harvest',
      'Profit': 'Profit',
      'Market Price': 'Market Price',
      'Growing Tips:': 'Growing Tips:',
      // Weather Intelligence Screen - weather_intelligence_screen.dart
      'Refresh Weather': 'Refresh Weather',
      'Using real-time GPS location': 'Using real-time GPS location',
      'Using saved location': 'Using saved location',
      'Farm Guide': 'Farm Guide',
      'Error:': 'Error:',
      'Weather Details': 'Weather Details',
      "Today's Hourly Forecast": "Today's Hourly Forecast",
      'Now': 'Now',
      'Farm Guidance': 'Farm Guidance',
      'Location Info': 'Location Info',
      'Using Real-Time GPS': 'Using Real-Time GPS',
      'Using Saved Location': 'Using Saved Location',
      'Location': 'Location',
      'Latitude': 'Latitude',
      'Longitude': 'Longitude',
      'Enable GPS for accurate weather at your current location':
          'Enable GPS for accurate weather at your current location',
      'Use GPS': 'Use GPS',
      'Updated:': 'Updated:',
      'Thundery outbreaks': 'Thundery outbreaks',
      'Thunderstorm': 'Thunderstorm',
      'Patchy rain': 'Patchy rain',
      'Light rain': 'Light rain',
      'Moderate rain': 'Moderate rain',
      'Heavy rain': 'Heavy rain',
      'Freezing rain': 'Freezing rain',
      'Rain showers': 'Rain showers',
      'Drizzle': 'Drizzle',
      'Snow': 'Snow',
      'Snow showers': 'Snow showers',
      'Sleet': 'Sleet',
      'Mist': 'Mist',
      'Fog': 'Fog',
      'Partly cloudy': 'Partly cloudy',
      'Cloudy': 'Cloudy',
      'Overcast': 'Overcast',
      'Sunny': 'Sunny',
      'Heavy Rain': 'Heavy Rain',
      'Moderate Rain': 'Moderate Rain',
      'Light Rain': 'Light Rain',
      'Clear Night': 'Clear Night',
      'Welcome to': 'Welcome to',
      'Profile setup': 'Profile setup',
      'Your name': 'Your name',
      'App language': 'App language',
      'Country': 'Country',
      'Village / Taluka': 'Village / Taluka',
      'Enter your village or taluka name': 'Enter your village or taluka name',
      'Community languages': 'Community languages',
      'Required': 'Required',
      'Location filled from GPS': 'Location filled from GPS',
      'Unable to fetch location': 'Unable to fetch location',
      'New conversation': 'New conversation',
      'Image selected for analysis': 'Image selected for analysis',
      'Take photo': 'Take photo',
      'Choose from gallery': 'Choose from gallery',
      'Add a question about the image...': 'Add a question about the image...',
      'Ask about crops, diseases, weather...':
          'Ask about crops, diseases, weather...',
      'Voice input': 'Voice input',
      'Image attached': 'Image attached',
      'Voice service not available': 'Voice service not available',
      'Error picking image': 'Error picking image',
      'Image analysis request': 'Image analysis request',

      // Voice Assistant Overlay
      'Agro AI': 'Agro AI',
      'Listening...': 'Listening...',
      'Processing...': 'Processing...',
      '🌾 Ask me anything about farming': '🌾 Ask me anything about farming',
      '💧 "How much water for rice crops?"':
          '💧 "How much water for rice crops?"',
      '🐛 "How to control pests naturally?"':
          '🐛 "How to control pests naturally?"',
      '🌱 "Best fertilizer for wheat?"': '🌱 "Best fertilizer for wheat?"',
      '☀️ "When to plant monsoon crops?"': '☀️ "When to plant monsoon crops?"',

      // Ask Community Screen
      'Ask Community': 'Ask Community',
      'Post to Community': 'Post to Community',
      'Select Community Group': 'Select Community Group',
      'Agricultural Advice 🌱': 'Agricultural Advice 🌱',
      'Pest Control 🐛': 'Pest Control 🐛',
      'Weather Updates 🌦️': 'Weather Updates 🌦️',
      'Market Prices 💰': 'Market Prices 💰',
      'Your Question': 'Your Question',
      'Describe your farming problem or question...\n\nExample:\n• My tomato plants have yellow leaves, what should I do?\n• Which fertilizer is best for rice cultivation?\n• How to control pests naturally?':
          'Describe your farming problem or question...\n\nExample:\n• My tomato plants have yellow leaves, what should I do?\n• Which fertilizer is best for rice cultivation?\n• How to control pests naturally?',
      'Add Photo (Optional)': 'Add Photo (Optional)',
      'Add Photo of Your Crop/Problem': 'Add Photo of Your Crop/Problem',
      'Change Photo': 'Change Photo',
      'Posting...': 'Posting...',
      '💡 Tip: Add a clear photo for better responses':
          '💡 Tip: Add a clear photo for better responses',
      'Ask your farming questions here. The community and AgroAI will help you!':
          'Ask your farming questions here. The community and AgroAI will help you!',
      'Please write a question or select an image':
          'Please write a question or select an image',
      '✅ Question posted successfully!\n💡 AgroAI will respond in 5 min if no one replies':
          '✅ Question posted successfully!\n💡 AgroAI will respond in 5 min if no one replies',
      'View': 'View',
      'Sorry, I encountered an error. Please try asking again or wait for community members to respond.':
          'Sorry, I encountered an error. Please try asking again or wait for community members to respond.',

      // Community Groups Screen
      'Community Groups': 'Community Groups',
      'Ask the Community': 'Ask the Community',
      'Tap to start chatting': 'Tap to start chatting',
      'No messages yet': 'No messages yet',
      'Yesterday': 'Yesterday',
      'm ago': 'm ago',
      'h ago': 'h ago',
      'd ago': 'd ago',
      'members': 'members',
      'Pest Control Experts 🐛': 'Pest Control Experts 🐛',

      // Chat Screen
      'How it Works': 'How it Works',
      'Type a message': 'Type a message',
      'Photo attached': 'Photo attached',
      'Be the first to start the conversation!':
          'Be the first to start the conversation!',
      'Uploading image...': 'Uploading image...',
      '✓ Image uploaded successfully!': '✓ Image uploaded successfully!',
      '🤖 AI is thinking...': '🤖 AI is thinking...',
      'Type a question first, then tap AI button':
          'Type a question first, then tap AI button',
      'Ask AI for help': 'Ask AI for help',
      'AI Auto-Response: ON': 'AI Auto-Response: ON',
      'AI Auto-Response: OFF': 'AI Auto-Response: OFF',
      '🤖 AI will respond if no one replies within 5 minutes':
          '🤖 AI will respond if no one replies within 5 minutes',
      '❌ AI auto-responses disabled': '❌ AI auto-responses disabled',
      'AI auto-responses are disabled': 'AI auto-responses are disabled',
      '✓ Message sent!': '✓ Message sent!',
      'AgroAI Assistant ✨': 'AgroAI Assistant ✨',

      // How it Works Dialog
      'How Community Chat Works': 'How Community Chat Works',
      'Got it!': 'Got it!',
      '💬 Real-time Messaging': '💬 Real-time Messaging',
      'All messages are synced in real-time with other farmers. You can share text, images, and get instant responses from the community.':
          'All messages are synced in real-time with other farmers. You can share text, images, and get instant responses from the community.',
      '🤖 AI Assistant': '🤖 AI Assistant',
      'AgroAI automatically responds if no one replies within 30 seconds. You can also manually ask AI by tapping the 🧠 button.':
          'AgroAI automatically responds if no one replies within 30 seconds. You can also manually ask AI by tapping the 🧠 button.',
      '🌍 Language Support': '🌍 Language Support',
      'AI responds in your selected language':
          'AI responds in your selected language',
      'Set your language in Profile > Language Preferences.':
          'Set your language in Profile > Language Preferences.',
      '🔔 AI Auto-Response Toggle': '🔔 AI Auto-Response Toggle',
      'Use the robot icon (🤖) in the top bar to enable/disable automatic AI responses. When disabled, AI only responds when you tap the 🧠 button.':
          'Use the robot icon (🤖) in the top bar to enable/disable automatic AI responses. When disabled, AI only responds when you tap the 🧠 button.',
      '📷 Image Sharing': '📷 Image Sharing',
      'Tap the image icon to share photos of crops, pests, or diseases. AI can analyze images and provide advice.':
          'Tap the image icon to share photos of crops, pests, or diseases. AI can analyze images and provide advice.',
      '🗑️ Chat History': '🗑️ Chat History',
      'Messages older than 7 days are automatically deleted to keep chats relevant and storage-efficient.':
          'Messages older than 7 days are automatically deleted to keep chats relevant and storage-efficient.',

      // Clear History Dialog
      'Clear Chat History?': 'Clear Chat History?',
      'This will permanently delete all messages in this group. This action cannot be undone.\n\nNote: This only clears messages, not the group itself.':
          'This will permanently delete all messages in this group. This action cannot be undone.\n\nNote: This only clears messages, not the group itself.',
      'Clear History': 'Clear History',
      'Clearing chat history...': 'Clearing chat history...',
      '✓ Cleared': '✓ Cleared',
      'Error clearing history': 'Error clearing history',

      // Crop Health Screen
      'Crop Health (NDVI/LAI/Chl)': 'Crop Health (NDVI/LAI/Chl)',
      'No data': 'No data',
      'Loading crop health data...': 'Loading crop health data...',
      'NDVI': 'NDVI',
      'LAI (proxy)': 'LAI (proxy)',
      'Chlorophyll idx (proxy)': 'Chlorophyll idx (proxy)',
      'Vegetation Index': 'Vegetation Index',
      'Leaf Area Index': 'Leaf Area Index',
      'Chlorophyll Content': 'Chlorophyll Content',
      'See relevant information on': 'See relevant information on',
      'Sowing Date': 'Sowing Date',
      'By Task': 'By Task',
      'By Stage': 'By Stage',
      'Plant Selection': 'Plant Selection',
      'Planting': 'Planting',
      'Plant Training': 'Plant Training',
      'Monitoring': 'Monitoring',
      'Site Selection': 'Site Selection',
      'Field Preparation': 'Field Preparation',
      'Weeding': 'Weeding',
      'Fertilization Organic': 'Fertilization Organic',
      'Fertilization Chemical': 'Fertilization Chemical',
      'Preventive Measure': 'Preventive Measure',
      'Plant Protection Chemical': 'Plant Protection Chemical',
      'Plant Protection Organic': 'Plant Protection Organic',
      'Harvesting': 'Harvesting',
      'Post Harvest': 'Post Harvest',
      '🤖 AI is creating your cultivation plan...':
          '🤖 AI is creating your cultivation plan...',
      'Generating stage-by-stage tasks for':
          'Generating stage-by-stage tasks for',
      'Cultivation Plan': 'Cultivation Plan',
      'Regenerate Plan': 'Regenerate Plan',
      'Overall Progress': 'Overall Progress',
      'Complete': 'Complete',
      'Completed on': 'Completed on',
      'Tasks:': 'Tasks:',
      'Generate Your Cultivation Plan': 'Generate Your Cultivation Plan',
      'AI will create a personalized stage-by-stage checklist for':
          'AI will create a personalized stage-by-stage checklist for',
      'cultivation based on your sowing date.':
          'cultivation based on your sowing date.',
      'Choose the date your sowing was done or\\nplanned.':
          'Choose the date your sowing was done or\\nplanned.',
      'Add sowing date to start': 'Add sowing date to start',
      '✓ Stage marked as complete!': '✓ Stage marked as complete!',
      'Stage marked as incomplete': 'Stage marked as incomplete',
      'For': 'For',
      'Cultivation': 'Cultivation',
      'Read aloud': 'Read aloud',
      '🤖 AI is generating detailed information...':
          '🤖 AI is generating detailed information...',
      'This may take 10-15 seconds': 'This may take 10-15 seconds',
      'AI-Generated Expert Advice': 'AI-Generated Expert Advice',
      'This information is AI-generated. Always consult with local agricultural experts for best results.':
          'This information is AI-generated. Always consult with local agricultural experts for best results.',
      // Fertilizer Calculator - English
      'Fertilizer Calculator': 'Fertilizer Calculator',
      'Nutrient quantities': 'Nutrient quantities',
      'Reset': 'Reset',
      'Save': 'Save',
      'Edit': 'Edit',
      'Based on your field size and crop, we\'ve selected a nutrient ratio for you':
          'Based on your field size and crop, we\'ve selected a nutrient ratio for you',
      'Unit': 'Unit',
      'Plot size': 'Plot size',
      'Sizes smaller than one unit are expressed as 0. Example: half acre = 0.5':
          'Sizes smaller than one unit are expressed as 0. Example: half acre = 0.5',
      'The amount of nutrients is based on your field size and assumes no existing nutrients. If you\'ve tested your field and found nutrient levels, please adjust the recommended amount accordingly':
          'The amount of nutrients is based on your field size and assumes no existing nutrients. If you\'ve tested your field and found nutrient levels, please adjust the recommended amount accordingly',
      'Choose your crop': 'Choose your crop',
      'Search crops': 'Search crops',
      'Your crops': 'Your crops',
      'Select your crop': 'Select your crop',
      'Search': 'Search',
      'Other crops': 'Other crops',
      'Choose your preferred fertilizer combination (recommended amount for one season):':
          'Choose your preferred fertilizer combination (recommended amount for one season):',
      'Opening products soon': 'Opening products soon',
      'Find Products': 'Find Products',
      'Benefits of': 'Benefits of',
      'fertilizer': 'fertilizer',
      'Acre': 'Acre',
      'Hectare': 'Hectare',
      'Gunta': 'Gunta',
      'Bags': 'Bags',
      'Plan your fertilizer needs for your crops here. First, enter your field size and crop, then tap Calculate.':
          'Plan your fertilizer needs for your crops here. First, enter your field size and crop, then tap Calculate.',
      // Add Field Screen - English
      'Draw your field': 'Draw your field',
      'Point': 'Point',
      'added': 'added',
      'Point inserted between points': 'Point inserted between points',
      'and': 'and',
      'Point removed.': 'Point removed.',
      'points remaining.': 'points remaining.',
      'Clear All Points': 'Clear All Points',
      'Are you sure you want to remove all':
          'Are you sure you want to remove all',
      'points?': 'points?',
      'All points cleared': 'All points cleared',
      'Field too large. Please draw a smaller area.':
          'Field too large. Please draw a smaller area.',
      'Polygon self-intersects. Undo last points.':
          'Polygon self-intersects. Undo last points.',
      'Congratulations 🎉': 'Congratulations 🎉',
      'You created another field': 'You created another field',
      'Now you can start managing your field and get a tailored fertilization scheme':
          'Now you can start managing your field and get a tailored fertilization scheme',
      'Go to your field': 'Go to your field',
      'Tap on the corners of your field to draw the shape':
          'Tap on the corners of your field to draw the shape',
      'points added': 'points added',
      'Tap blue edges to insert points • Drag points to adjust • Area:':
          'Tap blue edges to insert points • Drag points to adjust • Area:',
      'Undo': 'Undo',
      'Create field': 'Create field',
      'Map failed to load': 'Map failed to load',
      'Unknown error. Open browser console for details.':
          'Unknown error. Open browser console for details.',
      'Troubleshooting steps:': 'Troubleshooting steps:',
      'Getting your location...': 'Getting your location...',
      '📍 Moved to your current location': '📍 Moved to your current location',
      'Location Error:': 'Location Error:',
      'gunta': 'gunta',
      'hectares': 'hectares',
      'Drag to move • Tap to adjust': 'Drag to move • Tap to adjust',
      '📍 Your Location': '📍 Your Location',
      'GPS tracked position': 'GPS tracked position',
      'Ensure a valid Google Maps JavaScript API key with billing enabled.':
          'Ensure a valid Google Maps JavaScript API key with billing enabled.',
      'Enable required APIs: Maps JavaScript API, Geocoding API (if reverse geocode), Geolocation API.':
          'Enable required APIs: Maps JavaScript API, Geocoding API (if reverse geocode), Geolocation API.',
      'Check network console for quota or referrer errors.':
          'Check network console for quota or referrer errors.',
      'If using key via --dart-define=GOOGLE_MAPS_API_KEY, confirm build command included it.':
          'If using key via --dart-define=GOOGLE_MAPS_API_KEY, confirm build command included it.',
      'Clear browser cache / hard reload if key recently added.':
          'Clear browser cache / hard reload if key recently added.',
      // Field Detail Screen - English (only unique keys not already present)
      'My field': 'My field',
      'Edit field name': 'Edit field name',
      'Enter a name that helps you identify this field':
          'Enter a name that helps you identify this field',
      'Field renamed to': 'Field renamed to',
      'Delete field': 'Delete field',
      'Are you sure you want to delete': 'Are you sure you want to delete',
      'this field': 'this field',
      'This action cannot be undone. All field data will be permanently deleted.':
          'This action cannot be undone. All field data will be permanently deleted.',
      'Field deleted successfully': 'Field deleted successfully',
      'Failed to delete field': 'Failed to delete field',
      'Could not open Google Maps': 'Could not open Google Maps',
      'View on Maps': 'View on Maps',
      'Spray Advisory': 'Spray Advisory',
      'Fertilizer Calc': 'Fertilizer Calc',
      'Add Notes': 'Add Notes',
      'Share Field': 'Share Field',
      'Field Statistics': 'Field Statistics',
      'Days Active': 'Days Active',
      'Crop Status': 'Crop Status',
      'No crop': 'No crop',
      'Total Nutrients': 'Total Nutrients',
      'kg required': 'kg required',
      'Spray Status': 'Spray Status',
      'Last:': 'Last:',
      'Add a crop to your field': 'Add a crop to your field',
      'Unlock personalized insights tailored to your crop and field':
          'Unlock personalized insights tailored to your crop and field',
      'Add crop': 'Add crop',
      'TAP': 'TAP',
      'Recent Activity': 'Recent Activity',
      'activities': 'activities',
      'Field Created': 'Field Created',
      'was created': 'was created',
      'Crop Selected': 'Crop Selected',
      'was selected for this field': 'was selected for this field',
      'Nutrients Calculated': 'Nutrients Calculated',
      'NPK requirements calculated and fertilizer plan generated':
          'NPK requirements calculated and fertilizer plan generated',
      'Spray Advisory Updated': 'Spray Advisory Updated',
      'Weather-based spray recommendations updated':
          'Weather-based spray recommendations updated',
      'Just now': 'Just now',
      'Notes saved successfully!': 'Notes saved successfully!',
      'Location updated successfully!': 'Location updated successfully!',
      'Field data ready to share!': 'Field data ready to share!',
      'Copied to clipboard!': 'Copied to clipboard!',
      'Optimal': 'Optimal',
      'Unfavourable': 'Unfavourable',
      'Poor': 'Poor',
      'Perfect conditions for spraying. Go ahead!':
          'Perfect conditions for spraying. Go ahead!',
      'Proceed with caution. Monitor conditions closely.':
          'Proceed with caution. Monitor conditions closely.',
      'Not recommended to spray right now.':
          'Not recommended to spray right now.',
      'Current Weather Conditions': 'Current Weather Conditions',
      'Wind Speed': 'Wind Speed',
      'Delta T': 'Delta T',
      'Action Required': 'Action Required',
      '24-Hour Forecast': '24-Hour Forecast',
      'Plan your spraying schedule based on weather predictions':
          'Plan your spraying schedule based on weather predictions',
      'Best Times to Spray': 'Best Times to Spray',
      'Spraying Guidelines': 'Spraying Guidelines',
      'Safety Guidelines': 'Safety Guidelines',
      'Equipment Recommendations': 'Equipment Recommendations',
      'Best Practices': 'Best Practices',
      'Cool': 'Cool',
      'Check wind direction before spraying':
          'Check wind direction before spraying',
      'Ensure proper PPE is worn': 'Ensure proper PPE is worn',
      'Follow label instructions carefully':
          'Follow label instructions carefully',
      'Keep bystanders away from spray area':
          'Keep bystanders away from spray area',
      'Calibrate your sprayer before use': 'Calibrate your sprayer before use',
      'Use appropriate nozzle types': 'Use appropriate nozzle types',
      'Maintain proper spray pressure': 'Maintain proper spray pressure',
      'Clean equipment after use': 'Clean equipment after use',
      'Spray during early morning or late evening':
          'Spray during early morning or late evening',
      'Avoid spraying during high temperatures':
          'Avoid spraying during high temperatures',
      'Check weather forecast before spraying':
          'Check weather forecast before spraying',
      'Maintain proper spray overlap': 'Maintain proper spray overlap',
      'Specific Advice for': 'Specific Advice for',
      'Save Field Information': 'Save Field Information',
      'Saving field information...': 'Saving field information...',
      'Field information saved successfully!':
          'Field information saved successfully!',
      'Failed to save field information': 'Failed to save field information',
      'Spraying Conditions': 'Spraying Conditions',
      'Current Status': 'Current Status',
      'What\'s This?': 'What\'s This?',
      'Delta T measures the evaporation potential':
          'Delta T measures the evaporation potential',
      'How It Works': 'How It Works',
      'Our spray advisory system analyzes multiple weather factors':
          'Our spray advisory system analyzes multiple weather factors',
      'Temperature & Humidity': 'Temperature & Humidity',
      'Delta T combines temperature and relative humidity':
          'Delta T combines temperature and relative humidity',
      'The difference between temperature and humidity gives us the Delta T value':
          'The difference between temperature and humidity gives us the Delta T value',
      'Delta T Range': 'Delta T Range',
      'No rain expected. Perfect for spraying.':
          'No rain expected. Perfect for spraying.',
      'Light winds help with spray distribution without causing drift.':
          'Light winds help with spray distribution without causing drift.',
      'Can I Trust This?': 'Can I Trust This?',
      'Our recommendations are based on proven agricultural science':
          'Our recommendations are based on proven agricultural science',
      'Start spraying operations now': 'Start spraying operations now',
      'Use recommended spray pressure and nozzles':
          'Use recommended spray pressure and nozzles',
      'Monitor wind direction continuously':
          'Monitor wind direction continuously',
      'Complete spraying before conditions change':
          'Complete spraying before conditions change',
      'Consider postponing if possible': 'Consider postponing if possible',
      'If spraying, reduce drift potential':
          'If spraying, reduce drift potential',
      'Use larger droplet sizes': 'Use larger droplet sizes',
      'Monitor weather conditions closely':
          'Monitor weather conditions closely',
      'Be ready to stop if conditions worsen':
          'Be ready to stop if conditions worsen',
      'Wait for better conditions': 'Wait for better conditions',
      'Check forecast for optimal windows':
          'Check forecast for optimal windows',
      'Prepare equipment for when conditions improve':
          'Prepare equipment for when conditions improve',
      'Consider alternative pest management if urgent':
          'Consider alternative pest management if urgent',
      "What's this?": "What's this?",
      'This is our recommendation for the best time to spray your crops considering the current weather conditions.':
          'This is our recommendation for the best time to spray your crops considering the current weather conditions.',
      'Optimal spraying conditions.': 'Optimal spraying conditions.',
      'Moderate spraying conditions: Mixed environmental parameters require careful consideration before spraying.':
          'Moderate spraying conditions: Mixed environmental parameters require careful consideration before spraying.',
      'Unfavourable spraying conditions: Spraying your crops at this time is not recommended. Avoid spraying if possible.':
          'Unfavourable spraying conditions: Spraying your crops at this time is not recommended. Avoid spraying if possible.',
      'How does it work?': 'How does it work?',
      'Spraying time depends on precipitation, wind speed, air humidity, and temperature.':
          'Spraying time depends on precipitation, wind speed, air humidity, and temperature.',
      'Temperature and humidity': 'Temperature and humidity',
      'Optimal spraying conditions depend on the evaporation rate and how long a droplet lasts. These factors are affected by air temperature and humidity.':
          'Optimal spraying conditions depend on the evaporation rate and how long a droplet lasts. These factors are affected by air temperature and humidity.',
      'Check the graph below for the best conditions, where current humidity and temperature meet in the green area.':
          'Check the graph below for the best conditions, where current humidity and temperature meet in the green area.',
      'Can I trust this?': 'Can I trust this?',
      'Trust but verify. While we are confident in our recommendations, actual field conditions may not always align with ideals. So rely on your practical experience first.':
          'Trust but verify. While we are confident in our recommendations, actual field conditions may not always align with ideals. So rely on your practical experience first.',
      'Select only the crop you are growing this season':
          'Select only the crop you are growing this season',
      '24-Hour Spray Forecast': '24-Hour Spray Forecast',
      'Plan your spraying activities with weather predictions':
          'Plan your spraying activities with weather predictions',
      'Safety First': 'Safety First',
      'Equipment Setup': 'Equipment Setup',
      'Spraying time': 'Spraying time',
      // Field Measurement Service translations
      'sq m': 'sq m',
      'of': 'of',
      'seeds needed': 'seeds needed',
      'Rate': 'Rate',
      'hectare': 'hectare',
      'ML': 'ML',
      'cubic meters': 'cubic meters',
      'mm/day': 'mm/day',
      'A field must have at least 3 points':
          'A field must have at least 3 points',
      'Field boundary cannot intersect itself':
          'Field boundary cannot intersect itself',
      'Field area is too small (< 100 sq m)':
          'Field area is too small (< 100 sq m)',
      'Field area is too large (> 1000 hectares)':
          'Field area is too large (> 1000 hectares)',
      // Fertilizer plan names
      'Straight sources': 'Straight sources',
      'DAP based': 'DAP based',
      '10-26-26 based': '10-26-26 based',
      '19-19-19 based': '19-19-19 based',
      // Finance & Insurance Screen translations
      'Smart Finance': 'Smart Finance',
      'Connect government-style services securely, calculate EMIs, check eligibility, and manage insurance.':
          'Connect government-style services securely, calculate EMIs, check eligibility, and manage insurance.',
      'Government Agricultural Insurance Schemes':
          'Government Agricultural Insurance Schemes',
      'Official schemes by Government of India with subsidized premiums for farmers':
          'Official schemes by Government of India with subsidized premiums for farmers',
      'EMI Calculator': 'EMI Calculator',
      'Loan amount (₹)': 'Loan amount (₹)',
      'Interest rate (% p.a.)': 'Interest rate (% p.a.)',
      'Tenure (months)': 'Tenure (months)',
      'Schemes Eligibility': 'Schemes Eligibility',
      'Finance Updates & Benefits': 'Finance Updates & Benefits',
      'State Resources —': 'State Resources —',
      'No links available for': 'No links available for',
      'yet.': 'yet.',
      'Government Resources': 'Government Resources',
      'State Schemes & Benefits': 'State Schemes & Benefits',
      'Bookmarked:': 'Bookmarked:',
      'Search schemes': 'Search schemes',
      'No schemes match your filters.': 'No schemes match your filters.',
      'Remove bookmark': 'Remove bookmark',
      'Official Portal': 'Official Portal',
      'PDF not available for': 'PDF not available for',
      'Opening PDF brochure for': 'Opening PDF brochure for',
      'Unable to open PDF. Please try again later.':
          'Unable to open PDF. Please try again later.',
      'Error opening PDF:': 'Error opening PDF:',
      'Eligible for multiple schemes (subject to verification).':
          'Eligible for multiple schemes (subject to verification).',
      'Not eligible based on provided details.':
          'Not eligible based on provided details.',
      'New Interest Subvention for KCC Loans':
          'New Interest Subvention for KCC Loans',
      'Govt announces subvention on short-term crop loans under Kisan Credit Card.':
          'Govt announces subvention on short-term crop loans under Kisan Credit Card.',
      'PMFBY Enrollment Window Open': 'PMFBY Enrollment Window Open',
      'Farmers can enroll for Kharif season insurance under PMFBY until the deadline.':
          'Farmers can enroll for Kharif season insurance under PMFBY until the deadline.',
      'Subsidy Update: Farm Machinery': 'Subsidy Update: Farm Machinery',
      'State-level subsidies updated for tractors and implements; check eligibility.':
          'State-level subsidies updated for tractors and implements; check eligibility.',
      'PMFBY - Pradhan Mantri Fasal Bima Yojana':
          'PMFBY - Pradhan Mantri Fasal Bima Yojana',
      'Comprehensive crop insurance with premium: 2% (Kharif), 1.5% (Rabi), 5% (Horticulture)':
          'Comprehensive crop insurance with premium: 2% (Kharif), 1.5% (Rabi), 5% (Horticulture)',
      'Premium varies by crop & sum insured':
          'Premium varies by crop & sum insured',
      'Weather Based Crop Insurance (WBCIS)':
          'Weather Based Crop Insurance (WBCIS)',
      'Parametric insurance for rainfall, temperature, humidity deviations affecting crops':
          'Parametric insurance for rainfall, temperature, humidity deviations affecting crops',
      'Government subsidized premium': 'Government subsidized premium',
      'Livestock Insurance Scheme': 'Livestock Insurance Scheme',
      'Coverage for cattle, buffalo, sheep, goat, pig & poultry against death due to diseases':
          'Coverage for cattle, buffalo, sheep, goat, pig & poultry against death due to diseases',
      'Subsidy up to 50% for small farmers':
          'Subsidy up to 50% for small farmers',
      'Kisan Credit Card (KCC) Insurance': 'Kisan Credit Card (KCC) Insurance',
      'Personal accident insurance (₹50,000) & asset insurance for KCC holders':
          'Personal accident insurance (₹50,000) & asset insurance for KCC holders',
      'Included with KCC benefits': 'Included with KCC benefits',
      'Coconut Palm Insurance Scheme (CPIS)':
          'Coconut Palm Insurance Scheme (CPIS)',
      'Insurance for coconut palms against natural calamities & pest attacks':
          'Insurance for coconut palms against natural calamities & pest attacks',
      '50% premium subsidy by govt': '50% premium subsidy by govt',
      'Unified Package Insurance Scheme (UPIS)':
          'Unified Package Insurance Scheme (UPIS)',
      'Life, asset & crop insurance package for farmers with financial assistance':
          'Life, asset & crop insurance package for farmers with financial assistance',
      'Comprehensive farmer protection': 'Comprehensive farmer protection',
      // Government Schemes Screen translations
      'Schemes': 'Schemes',
      'Facilities': 'Facilities',
      'Machinery': 'Machinery',
      'Tech': 'Tech',
      'Links': 'Links',
      'Search schemes...': 'Search schemes...',
      'Search facilities...': 'Search facilities...',
      'Search machinery...': 'Search machinery...',
      'Search technologies...': 'Search technologies...',
      'Search links...': 'Search links...',
      'No schemes found': 'No schemes found',
      'Try adjusting your search or filters':
          'Try adjusting your search or filters',
      'No schemes available': 'No schemes available',
      'Government Facilities & Resources': 'Government Facilities & Resources',
      'State Resources (quick find)': 'State Resources (quick find)',
      'Search State Agri Dept': 'Search State Agri Dept',
      'Schemes in': 'Schemes in',
      'Tip: Use the buttons above to quickly find official portals and state-specific schemes.':
          'Tip: Use the buttons above to quickly find official portals and state-specific schemes.',
      'Popular State Portals': 'Popular State Portals',
      'Central Government Portals': 'Central Government Portals',
      'Quick Searches': 'Quick Searches',
      'Remove favorite': 'Remove favorite',
      'Add to favorites': 'Add to favorites',
      'Open Portal': 'Open Portal',
      'Government Schemes': 'Government Schemes',
      'Total': 'Total',
      'Saved': 'Saved',
      'Cannot open link': 'Cannot open link',
      'irrigation': 'irrigation',
      'postharvest': 'postharvest',
      'power': 'power',
      'drones': 'drones',
      'sensors': 'sensors',
      'remote-sensing': 'remote-sensing',
      'weather': 'weather',
      'protected': 'protected',
      'Andaman and Nicobar Islands': 'Andaman and Nicobar Islands',
      'Chandigarh': 'Chandigarh',
      'Dadra and Nagar Haveli and Daman and Diu':
          'Dadra and Nagar Haveli and Daman and Diu',
      'Delhi': 'Delhi',
      'Jammu and Kashmir': 'Jammu and Kashmir',
      'Ladakh': 'Ladakh',
      'Lakshadweep': 'Lakshadweep',
      'Puducherry': 'Puducherry',
      // AI Growth Dashboard Screen translations
      'Capture': 'Capture',
      'History': 'History',
      'Insights': 'Insights',
      '📸 Take Plant Photo': '📸 Take Plant Photo',
      'Capture or upload a photo to track growth, get AI analysis, and predictions.':
          'Capture or upload a photo to track growth, get AI analysis, and predictions.',
      'Plant Name': 'Plant Name',
      'e.g., Tomato Plant #1, Rose Bush': 'e.g., Tomato Plant #1, Rose Bush',
      'Analysis Complete!': 'Analysis Complete!',
      'Read analysis aloud': 'Read analysis aloud',
      'How it works': 'How it works',
      'No records yet': 'No records yet',
      'Start by capturing your first plant photo!':
          'Start by capturing your first plant photo!',
      'days ago': 'days ago',
      'No data yet. Start tracking your plants!':
          'No data yet. Start tracking your plants!',
      'Plants Tracked': 'Plants Tracked',
      'Total Photos': 'Total Photos',
      'Avg Health': 'Avg Health',
      'plant needs attention': 'plant needs attention',
      'plants need attention': 'plants need attention',
      'Need at least 2 photos to compare': 'Need at least 2 photos to compare',
      'Growth Progress': 'Growth Progress',
      'days between photos': 'days between photos',
      'Plant is improving!': 'Plant is improving!',
      'points': 'points',
      'Plant health is stable': 'Plant health is stable',
      'Plant needs attention': 'Plant needs attention',
      'Comparing photos taken': 'Comparing photos taken',
      'days apart': 'days apart',

      // AI Voice Assistant Screen
      'AgroAI Voice Assistant': 'AgroAI Voice Assistant',
      'Stop Conversation': 'Stop Conversation',
      'Unable to initialize voice. Please check permissions.':
          'Unable to initialize voice. Please check permissions.',
      'Failed to start listening:': 'Failed to start listening:',
      'Voice conversation stopped. Tap mic to start again.':
          'Voice conversation stopped. Tap mic to start again.',
      'Voice conversation ended. Tap mic to start new conversation.':
          'Voice conversation ended. Tap mic to start new conversation.',
      '⚙️ Processing your request...': '⚙️ Processing your request...',
      '🎤 I\'m listening...\nSpeak now': '🎤 I\'m listening...\nSpeak now',
      '🔊 Speaking...': '🔊 Speaking...',
      'Initializing Voice Assistant...': 'Initializing Voice Assistant...',
      '✓ Ready\nTap the microphone to speak':
          '✓ Ready\nTap the microphone to speak',
      'You': 'You',
      '🔊 AI is speaking...': '🔊 AI is speaking...',
      '🎤 Listening... (speak now)': '🎤 Listening... (speak now)',
      '⚙️ Processing...': '⚙️ Processing...',
      '✓ Ready - Tap mic to speak': '✓ Ready - Tap mic to speak',
      'Voice Active': 'Voice Active',
      'Sorry': 'Sorry',
      'I encountered an error. Please tap mic to try again.':
          'I encountered an error. Please tap mic to try again.',

      // Home Dashboard Screen
      'Farmer features are hidden for your current role.':
          'Farmer features are hidden for your current role.',
      'Change role': 'Change role',
      'Heal your crop': 'Heal your crop',
      'Manage your fields': 'Manage your fields',
      'Start precision farming': 'Start precision farming',
      'Fertilizer\ncalculator': 'Fertilizer\ncalculator',
      'Pests &\ndiseases': 'Pests &\ndiseases',
      'Pests and\nDisease Alert': 'Pests and\nDisease Alert',
      'Add field': 'Add field',
      'Field Profit Estimator': 'Field Profit Estimator',
      'Refreshing videos...': 'Refreshing videos...',
      'Agricultural Videos 📹': 'Agricultural Videos 📹',
      'Most Relevant': 'Most Relevant',
      'Most Recent': 'Most Recent',
      'Most Popular': 'Most Popular',
      'Search videos...': 'Search videos...',
      'Loading videos for': 'Loading videos for',
      'No videos found': 'No videos found',
      'This video is not available yet. Coming soon!':
          'This video is not available yet. Coming soon!',
      'No diagnoses yet. Take a picture to get started.':
          'No diagnoses yet. Take a picture to get started.',
      'Failed to open camera:': 'Failed to open camera:',
      'Voice input error:': 'Voice input error:',
      'Thanks for feedback!': 'Thanks for feedback!',
      'Natural & organic techniques for Indian crops':
          'Natural & organic techniques for Indian crops',
      'AI Pest Detection': 'AI Pest Detection',
      'Upload images for instant pest & disease diagnosis':
          'Upload images for instant pest & disease diagnosis',
      'Weather Forecast': 'Weather Forecast',
      'Real-time updates for agriculture planning':
          'Real-time updates for agriculture planning',
      'Soil Health': 'Soil Health',
      'Soil analysis & organic fertilizer recommendations':
          'Soil analysis & organic fertilizer recommendations',
      'Farmer Forum': 'Farmer Forum',
      'Connect with fellow farmers & share experiences':
          'Connect with fellow farmers & share experiences',
      'Market Prices': 'Market Prices',
      'Live mandi prices & crop market trends':
          'Live mandi prices & crop market trends',
      'AI Support': 'AI Support',
      'Assistance for students & researchers':
          'Assistance for students & researchers',
      'Select Crops': 'Select Crops',
      'Weather unavailable:': 'Weather unavailable:',
      'Comprehensive weather information for today':
          'Comprehensive weather information for today',
      'Weather Features': 'Weather Features',
      'UV Index': 'UV Index',
      'Moderate exposure': 'Moderate exposure',
      'Light rain expected': 'Light rain expected',
      'No rain expected': 'No rain expected',
      'Normal pressure': 'Normal pressure',
      'Next 6 days': 'Next 6 days',
      'No weather data': 'No weather data',
      'No upcoming weather data': 'No upcoming weather data',
      'No weather data available': 'No weather data available',
      'No forecast data available': 'No forecast data available',
      '• Optimal spraying conditions.': '• Optimal spraying conditions.',
      'Delta T 0–2': 'Delta T 0–2',
      '2–8 (best)': '2–8 (best)',
      '8–10': '8–10',
      '> 10': '> 10',
      'Dry weather prevents wash-off': 'Dry weather prevents wash-off',
      'Go to Profile': 'Go to Profile',

      // Video Library Screen
      'Video Library': 'Video Library',
      ' English': ' English',
      ' हिंदी': ' हिंदी',
      ' తెలుగు': ' తెలుగు',
      ' தமிழ்': ' தமிழ்',
      ' ಕನ್ನಡ': ' ಕನ್ನಡ',
      'Search agricultural videos...': 'Search agricultural videos...',
      'All': 'All',
      'Techniques': 'Techniques',
      'Equipment': 'Equipment',
      'Pest Control': 'Pest Control',
      'Sustainability': 'Sustainability',
      'Irrigation': 'Irrigation',
      'General': 'General',
      'Load videos': 'Load videos',

      // Voice Enabled Home Screen
      'Voice assistant initialization failed. Please check microphone permissions.':
          'Voice assistant initialization failed. Please check microphone permissions.',
      'Voice conversation stopped.': 'Voice conversation stopped.',
      'Failed to capture photo:': 'Failed to capture photo:',
      'Failed to pick photo:': 'Failed to pick photo:',
      'Please enter a plant name first': 'Please enter a plant name first',
      'Analysis failed:': 'Analysis failed:',
      'AI': 'AI',
      'Analysis': 'Analysis',

      // Compact Voice Assistant Card
      'Hi, how can I help?': 'Hi, how can I help?',
      'Tap the mic to ask a question': 'Tap the mic to ask a question',
      '☀️ Weather Today': '☀️ Weather Today',
      'AI Capable': 'AI Capable',

      // Voice Conversation Dialog
      'Unable to initialize voice services. Please check microphone permissions.':
          'Unable to initialize voice services. Please check microphone permissions.',
      'Hello! I\'m your Agro AI assistant. I can help you with all your farming needs. How can I assist you today?':
          'Hello! I\'m your Agro AI assistant. I can help you with all your farming needs. How can I assist you today?',
      'Great question!': 'Great question!',
      'Would you like to know more?': 'Would you like to know more?',
      'Excellent questions! Anything else?':
          'Excellent questions! Anything else?',
      'Agro AI Assistant': 'Agro AI Assistant',
      'Thinking...': 'Thinking...',
      'Ready to help': 'Ready to help',
      'Initializing...': 'Initializing...',
      'Stop': 'Stop',
      'Speak': 'Speak',

      // Google Maps Search Screen
      'Search Places': 'Search Places',
      'Location services are disabled': 'Location services are disabled',
      'Location permissions are denied': 'Location permissions are denied',
      'Location permissions are permanently denied':
          'Location permissions are permanently denied',
      'Error getting location': 'Error getting location',
      'Error searching': 'Error searching',
      'Your Location': 'Your Location',
      'Search nearby (e.g., "cow hospital", "ATM", "stores")':
          'Search nearby (e.g., "cow hospital", "ATM", "stores")',
      'Directions': 'Directions',
      'Call': 'Call',
      'Opening Hours': 'Opening Hours',
      'Photos': 'Photos',
      'Quick Search': 'Quick Search',
      'Cow Hospital': 'Cow Hospital',
      'Veterinary': 'Veterinary',
      'ATM': 'ATM',
      'Bank': 'Bank',
      'Agricultural Store': 'Agricultural Store',
      'Fertilizer Shop': 'Fertilizer Shop',
      'Tractor Repair': 'Tractor Repair',
      'Restaurant': 'Restaurant',
      'Gas Station': 'Gas Station',
      'Pharmacy': 'Pharmacy',
      'Visit Website': 'Visit Website',

      // Smart Notifications Screen
      'Smart Notifications': 'Smart Notifications',
      'Refresh alerts': 'Refresh alerts',
      'Unread': 'Unread',
      'Critical': 'Critical',
      'Price': 'Price',
      'Notifications On': 'Notifications On',
      'Notify': 'Notify',
      'AI Grouping': 'AI Grouping',
      'Group': 'Group',
      'Critical Only': 'Critical Only',
      'Alert Subscriptions': 'Alert Subscriptions',
      'Crop Health Alerts': 'Crop Health Alerts',
      'Pests, diseases, nutrient issues': 'Pests, diseases, nutrient issues',
      'Weather Alerts': 'Weather Alerts',
      'Rain, heatwave, frost, wind': 'Rain, heatwave, frost, wind',
      'Market Price Alerts': 'Market Price Alerts',
      'Price surges/dips and Mandi prices':
          'Price surges/dips and Mandi prices',
      'Task Reminders': 'Task Reminders',
      'Sowing, irrigation, fertilization': 'Sowing, irrigation, fertilization',
      'Channels': 'Channels',
      'Push': 'Push',
      'SMS': 'SMS',
      'Email': 'Email',
      'Location & Fields': 'Location & Fields',
      'Farm/Location': 'Farm/Location',
      'All Farms': 'All Farms',
      'Farm A': 'Farm A',
      'Farm B': 'Farm B',
      'Field': 'Field',
      'All Fields': 'All Fields',
      'Field 1': 'Field 1',
      'Field 2': 'Field 2',
      'Quiet Hours': 'Quiet Hours',
      'Start': 'Start',
      'End': 'End',
      'Mute non-critical': 'Mute non-critical',
      'Allow alarms': 'Allow alarms',
      'Daily/Weekly Digest': 'Daily/Weekly Digest',
      'Frequency': 'Frequency',
      'Weekly': 'Weekly',
      'Delivery time': 'Delivery time',
      'Preview': 'Preview',
      'Today: 2 weather alerts, 1 crop health alert, 1 market price spike.':
          'Today: 2 weather alerts, 1 crop health alert, 1 market price spike.',
      'Recent Alerts': 'Recent Alerts',
      'Reset filters': 'Reset filters',
      'Grouped alerts': 'Grouped alerts',
      '…and': '…and',
      'more': 'more',
      'Mark all read': 'Mark all read',
      'Snooze group': 'Snooze group',
      'Mark read': 'Mark read',
      'Snooze 1h': 'Snooze 1h',
      'Dismiss': 'Dismiss',
      'Read': 'Read',
      '1h': '1h',
      'Notifications are turned off. Turn them on to view and interact with alerts.':
          'Notifications are turned off. Turn them on to view and interact with alerts.',
      'Turn on': 'Turn on',
      'Hide feed when notifications are off':
          'Hide feed when notifications are off',
      'Crop': 'Crop',
      'All Crops': 'All Crops',
      'Tomato': 'Tomato',
      'Rice': 'Rice',
      'Cotton': 'Cotton',
      'Price (₹)': 'Price (₹)',
      'Mandi Price': 'Mandi Price',
      'Weather based': 'Weather based',
      'Crop Health': 'Crop Health',
      'Alert snoozed for': 'Alert snoozed for',
      'Alert dismissed': 'Alert dismissed',
      'Opened in': 'Opened in',
      'Opening': 'Opening',

      // Agri Store Screen
      'Agri Store': 'Agri Store',
      'Wishlist': 'Wishlist',
      'Order history': 'Order history',
      'Pesticides': 'Pesticides',
      'Fertilizers': 'Fertilizers',
      'Seeds': 'Seeds',
      'Organic Protection': 'Organic Protection',
      'Organic Nutrition': 'Organic Nutrition',
      'Cattle Feed': 'Cattle Feed',
      'Tools & Machinery': 'Tools & Machinery',
      'Search products, brands, categories...':
          'Search products, brands, categories...',
      'More': 'More',
      'Welcome to Agri Store': 'Welcome to Agri Store',
      'Quality products for modern farming':
          'Quality products for modern farming',
      'Shop by Category': 'Shop by Category',
      'products': 'products',
      'Filter': 'Filter',
      'Price: Low to High': 'Price: Low to High',
      'Price: High to Low': 'Price: High to Low',
      'No products found': 'No products found',
      'No products available': 'No products available',
      'Try adjusting your filters or search terms':
          'Try adjusting your filters or search terms',
      'Check back later for new products': 'Check back later for new products',
      'Added to wishlist': 'Added to wishlist',
      'Removed from wishlist': 'Removed from wishlist',
      'Wishlist feature coming soon': 'Wishlist feature coming soon',
      'Saved to order history. Opening': 'Saved to order history. Opening',
      'View Orders': 'View Orders',
      'Buy on': 'Buy on',
      'Deals': 'Deals',
      'e-NAM': 'e-NAM',
      'Amazon': 'Amazon',
      'Flipkart': 'Flipkart',
      'AgriMarket': 'AgriMarket',
      'BigHaat': 'BigHaat',
      'DeHaat': 'DeHaat',

      // Market Map Screen
      'Welcome to Google Maps': 'Welcome to Google Maps',
      'Location required': 'Location required',
      'Turn on location services': 'Turn on location services',
      'CANCEL': 'CANCEL',
      'Location permission denied. Please grant permission to find nearby stores.':
          'Location permission denied. Please grant permission to find nearby stores.',
      'Grant permission': 'Grant permission',
      'RETRY': 'RETRY',
      'Permission Required': 'Permission Required',
      'Location permission is permanently denied. Please enable it in app settings to find nearby stores.':
          'Location permission is permanently denied. Please enable it in app settings to find nearby stores.',
      'OPEN SETTINGS': 'OPEN SETTINGS',
      'Location found': 'Location found',
      'Failed to get location': 'Failed to get location',
      'Centered on your location': 'Centered on your location',
      'Error centering on location': 'Error centering on location',
      'Loading stores': 'Loading stores',
      'Searching for stores': 'Searching for stores',
      'No stores found': 'No stores found',
      'Try adjusting your search or location':
          'Try adjusting your search or location',
      'Search history cleared': 'Search history cleared',
      'Failed to clear search history': 'Failed to clear search history',
      'from field': 'from field',
      'Website': 'Website',
      'Favorite': 'Favorite',
      'Remove from favorites': 'Remove from favorites',
      'Reviews': 'Reviews',
      'Route Options': 'Route Options',
      'Select Route': 'Select Route',
      'Start Navigation': 'Start Navigation',
      'Bike': 'Bike',
      'Tractor': 'Tractor',
      'Truck': 'Truck',
      'Search stores': 'Search stores',
      'Search for places': 'Search for places',
      'Recent Searches': 'Recent Searches',
      'No recent searches': 'No recent searches',
      'No favorites yet': 'No favorites yet',
      'Select a category': 'Select a category',
      'Open now': 'Open now',
      'Top-rated': 'Top-rated',
      'Relevance': 'Relevance',
      'More filters': 'More filters',
      'Stores sorted by rating - best rated first':
          'Stores sorted by rating - best rated first',
      'Showing': 'Showing',
      'stores that are open now': 'stores that are open now',
      'Could not open website': 'Could not open website',
      'Error opening website': 'Error opening website',
      'Failed to load place': 'Failed to load place',
      'Search failed': 'Search failed',
      'No results found': 'No results found',
      'Store Details': 'Store Details',
      'Inventory': 'Inventory',
      'No inventory data available': 'No inventory data available',
      'Low Stock': 'Low Stock',
      'Updated': 'Updated',
      'Agricultural Stores': 'Agricultural Stores',
      'Fertilizer Shops': 'Fertilizer Shops',
      'Farm Machinery': 'Farm Machinery',
      'Seed Suppliers': 'Seed Suppliers',
      'Mandis & Markets': 'Mandis & Markets',
      'Pesticide Dealers': 'Pesticide Dealers',
      'Veterinary Clinics': 'Veterinary Clinics',
      'Organic Farming': 'Organic Farming',
      'Irrigation Equipment': 'Irrigation Equipment',
      'Dairy Products': 'Dairy Products',
      'Poultry Supplies': 'Poultry Supplies',
      'Greenhouse Supplies': 'Greenhouse Supplies',
      'Farm Tools': 'Farm Tools',
      'Storage Solutions': 'Storage Solutions',
      'Soil Testing Labs': 'Soil Testing Labs',
      'Crop Insurance': 'Crop Insurance',
      'Equipment Repair': 'Equipment Repair',
      'Search within category': 'Search within category',
      'No stores available': 'No stores available',
      'Away': 'Away',
      // Marketplace Screen
      'Market Price Tracker': 'Market Price Tracker',
      'Voice Help': 'Voice Help',
      'Live': 'Live',
      'Live Prices': 'Live Prices',
      'Quick Category Search': 'Quick Category Search',
      'Select a category to find prices near your location':
          'Select a category to find prices near your location',
      'Searching for': 'Searching for',
      'prices...': 'prices...',
      'Search crops or commodities...': 'Search crops or commodities...',
      'Sort by Price': 'Sort by Price',
      'Daily Trade Volume': 'Daily Trade Volume',
      'Tonnes Traded': 'Tonnes Traded',
      'Active Traders': 'Active Traders',
      'Grade A': 'Grade A',
      'per kg': 'per kg',
      '7D Pred.': '7D Pred.',
      'Season High': 'Season High',
      'Season Low': 'Season Low',
      'Available at Mandis:': 'Available at Mandis:',
      'Market Comparison': 'Market Comparison',
      'Local Price (Yeshwanthpur)': 'Local Price (Yeshwanthpur)',
      'International Price': 'International Price',
      'Unit Conversion': 'Unit Conversion',
      'Show INR/kg': 'Show INR/kg',
      'Show Original Units': 'Show Original Units',
      'Fetch': 'Fetch',
      'Loading prices...': 'Loading prices...',
      'Failed to load price comparison': 'Failed to load price comparison',
      'Modal Price': 'Modal Price',
      'Min Price': 'Min Price',
      'Max Price': 'Max Price',
      'Reported On': 'Reported On',
      'Predictions': 'Predictions',
      'AI Price Predictions': 'AI Price Predictions',
      'Advanced machine learning models predict future crop prices based on historical data, weather patterns, and market trends':
          'Advanced machine learning models predict future crop prices based on historical data, weather patterns, and market trends',
      'Tomato Price Forecast': 'Tomato Price Forecast',
      'Onion Price Forecast': 'Onion Price Forecast',
      'Potato Price Forecast': 'Potato Price Forecast',
      'Rice Price Forecast': 'Rice Price Forecast',
      'Prices expected to rise due to increased demand and supply constraints.':
          'Prices expected to rise due to increased demand and supply constraints.',
      'Prices may decline due to oversupply and reduced demand.':
          'Prices may decline due to oversupply and reduced demand.',
      'Prices expected to remain stable with minor fluctuations.':
          'Prices expected to remain stable with minor fluctuations.',
      'Prices expected to rise due to demand and supply constraints.':
          'Prices expected to rise due to demand and supply constraints.',
      '7 Days': '7 Days',
      '30 Days': '30 Days',
      '7-Day Confidence': '7-Day Confidence',
      'Price Alert': 'Price Alert',
      'Detailed Chart': 'Detailed Chart',
      'Market Insights & Analysis': 'Market Insights & Analysis',
      'Tomato Price Surge': 'Tomato Price Surge',
      'Tomato prices up 27% due to reduced supply from Andhra Pradesh':
          'Tomato prices up 27% due to reduced supply from Andhra Pradesh',
      'Positive for Karnataka farmers': 'Positive for Karnataka farmers',
      'High Priority': 'High Priority',
      'Sell within next 3 days for maximum profit':
          'Sell within next 3 days for maximum profit',
      'Festive Demand Expected': 'Festive Demand Expected',
      'Upcoming festivals will increase vegetable demand by 35%':
          'Upcoming festivals will increase vegetable demand by 35%',
      'Price increase expected': 'Price increase expected',
      'Medium Priority': 'Medium Priority',
      'Hold stock for better prices during festival season':
          'Hold stock for better prices during festival season',
      'Impact:': 'Impact:',
      'Recommendation:': 'Recommendation:',
      'Future Crops': 'Future Crops',
      'Future Crop Recommendations': 'Future Crop Recommendations',
      'AI-powered analysis of market trends, weather patterns, and demand forecasts to recommend the most profitable crops for future planting':
          'AI-powered analysis of market trends, weather patterns, and demand forecasts to recommend the most profitable crops for future planting',
      'Bell Pepper': 'Bell Pepper',
      'Cherry Tomato': 'Cherry Tomato',
      'Broccoli': 'Broccoli',
      'Current Price': 'Current Price',
      'Predicted Price': 'Predicted Price',
      'Planting Time': 'Planting Time',
      'Harvest Time': 'Harvest Time',
      'Investment/acre': 'Investment/acre',
      'Expected Revenue': 'Expected Revenue',
      'Profit Margin': 'Profit Margin',
      'Weather Suitability': 'Weather Suitability',
      'High export demand': 'High export demand',
      'Urban market growth': 'Urban market growth',
      'Health consciousness trend': 'Health consciousness trend',
      'Medium Risk': 'Medium Risk',
      'Low Risk': 'Low Risk',
      'Investment Calculator': 'Investment Calculator',
      'Mandis': 'Mandis',
      'Nearby Mandi Locations': 'Nearby Mandi Locations',
      'Find the best markets near you with real-time pricing and trade volume information':
          'Find the best markets near you with real-time pricing and trade volume information',
      'from you': 'from you',
      'Active today': 'Active today',
      'Daily volume': 'Daily volume',
      'Kolar Market Yard': 'Kolar Market Yard',
      'Mysore Wholesale Market': 'Mysore Wholesale Market',
      'Hassan APMC': 'Hassan APMC',
      'View Prices': 'View Prices',
      'Market Analytics & Insights': 'Market Analytics & Insights',
      'Comprehensive market analysis with advanced charts and predictive insights':
          'Comprehensive market analysis with advanced charts and predictive insights',
      'Active Price Alerts': 'Active Price Alerts',
      'Approaching': 'Approaching',
      'Below Target': 'Below Target',
      'Above Target': 'Above Target',
      'Top Performers (24h)': 'Top Performers (24h)',
      'Declining Prices (24h)': 'Declining Prices (24h)',
      'Crops Rising': 'Crops Rising',
      'Crops Falling': 'Crops Falling',
      'Stable Prices': 'Stable Prices',
      'Total Volume': 'Total Volume',
      // New Marketplace Screen
      'Marketplace & Prices': 'Marketplace & Prices',
      'Crops': 'Crops',
      'Kharif Season': 'Kharif Season',
      'Rabi Season': 'Rabi Season',
      'Zaid Season': 'Zaid Season',
      'Monsoon crops (June-October)': 'Monsoon crops (June-October)',
      'Winter crops (November-March)': 'Winter crops (November-March)',
      'Summer crops (April-May)': 'Summer crops (April-May)',
      'Season:': 'Season:',
      'just now': 'just now',
      'Select a crop to view prices': 'Select a crop to view prices',
      'In Season': 'In Season',
      'Off Season': 'Off Season',
      'Current Prices in': 'Current Prices in',
      'No prices available': 'No prices available',
      'Try selecting another crop or check back later':
          'Try selecting another crop or check back later',
      'Arrival Date': 'Arrival Date',
      'AI Market Analysis': 'AI Market Analysis',
      'Powered by Gemini 2.0': 'Powered by Gemini 2.0',
      'Future Price Predictions': 'Future Price Predictions',
      'AI-Powered Forecast': 'AI-Powered Forecast',
      'Weather Impact Analysis': 'Weather Impact Analysis',
      'Climate & Market Correlation': 'Climate & Market Correlation',
      'Next Season Recommendations': 'Next Season Recommendations',
      'Plan Ahead': 'Plan Ahead',
      'quintal': 'quintal',
      'Could not get location. Please enable GPS or update your profile with village/city information.':
          'Could not get location. Please enable GPS or update your profile with village/city information.',
      'Loading mandis...': 'Loading mandis...',
      'Location not available': 'Location not available',
      'Enable GPS or update profile': 'Enable GPS or update profile',
      'No mandis found nearby': 'No mandis found nearby',
      'Try refreshing or check your location':
          'Try refreshing or check your location',
      'away': 'away',
      'Timings': 'Timings',
      'About': 'About',
      'Weighing Scale': 'Weighing Scale',
      'Real-time data': 'Real-time data',
      'Last updated': 'Last updated',
      'Live market data from': 'Live market data from',
      'mandis': 'mandis',
      'Opening Google Maps for': 'Opening Google Maps for',
      'Unable to open Google Maps': 'Unable to open Google Maps',
      'Opening directions to': 'Opening directions to',
      'Copy Link': 'Copy Link',
      'Calling': 'Calling',
      'Government API Data': 'Government API Data',
      'AI-Generated Estimates': 'AI-Generated Estimates',
      'Data from official agricultural markets':
          'Data from official agricultural markets',
      'Real-time AI predictions when government data unavailable':
          'Real-time AI predictions when government data unavailable',
      'Generating AI analysis...': 'Generating AI analysis...',
      'Analyzing weather impact...': 'Analyzing weather impact...',
      'Preparing predictions...': 'Preparing predictions...',
      'Unable to generate prediction at this time. Please check your internet connection and try again.':
          'Unable to generate prediction at this time. Please check your internet connection and try again.',
      'Unable to generate future price predictions.':
          'Unable to generate future price predictions.',
      'Unable to generate season recommendations.':
          'Unable to generate season recommendations.',
      'Unable to generate weather impact analysis.':
          'Unable to generate weather impact analysis.',
      'Select Season': 'Select Season',
      'Season crops': 'Season crops',
      'Data Source': 'Data Source',
      'Official': 'Official',
      'AI Estimate': 'AI Estimate',
      'm': 'm',
      'now': 'now',
      'Closed now': 'Closed now',
      'Details': 'Details',
      'Contact': 'Contact',
      // Offline Mode Screen
      'Sync Now': 'Sync Now',
      'Sync now': 'Sync now',
      'Status:': 'Status:',
      'Check': 'Check',
      'Last sync:': 'Last sync:',
      'Local cache:': 'Local cache:',
      'Retry failed': 'Retry failed',
      'Add sample work': 'Add sample work',
      'Clear cache': 'Clear cache',
      'Settings': 'Settings',
      'Auto-sync on Wi‑Fi': 'Auto-sync on Wi‑Fi',
      'Sync queued items automatically when on Wi‑Fi':
          'Sync queued items automatically when on Wi‑Fi',
      'Allow cellular data': 'Allow cellular data',
      'Permit sync over mobile networks': 'Permit sync over mobile networks',
      'Background sync': 'Background sync',
      'Run periodic sync in background when permitted':
          'Run periodic sync in background when permitted',
      'Online': 'Online',
      'Offline': 'Offline',
      'Checking…': 'Checking…',
      'Never': 'Never',
      'Syncing…': 'Syncing…',
      'Done': 'Done',
      'Failed': 'Failed',
      'Queue': 'Queue',
      'Failed Items': 'Failed Items',
      'Pending queue': 'Pending queue',
      'Failed items': 'Failed items',
      'No pending items': 'No pending items',
      'No failed items': 'No failed items',
      'You are offline. Connect to sync.': 'You are offline. Connect to sync.',
      'Sync complete. All items': 'Sync complete. All items',
      'pending': 'pending',
      'failed': 'failed',
      'Moved failed items back to queue.': 'Moved failed items back to queue.',
      'Local cache cleared.': 'Local cache cleared.',
      'Upload photo': 'Upload photo',
      'Save field note': 'Save field note',
      'Sync analytics': 'Sync analytics',
      'MB': 'MB',
      'min ago': 'min ago',
      '…and more': '…and more',
      'Available Offline Features': 'Available Offline Features',
      '✓ Full Offline Support': '✓ Full Offline Support',
      '⚡ Requires Internet Connection': '⚡ Requires Internet Connection',
      'Crop Database': 'Crop Database',
      'Browse 94 crops with NPK calculator, growth stages, diseases & farming tips':
          'Browse 94 crops with NPK calculator, growth stages, diseases & farming tips',
      'Weather Cache': 'Weather Cache',
      'View previously loaded weather data when offline':
          'View previously loaded weather data when offline',
      'Local Data Storage': 'Local Data Storage',
      'Access SharedPreferences & locally cached information':
          'Access SharedPreferences & locally cached information',
      'NPK calculations for 94 crops, acre/gunta conversions - fully offline':
          'NPK calculations for 94 crops, acre/gunta conversions - fully offline',
      'Browse schemes, facilities & machinery info completely offline':
          'Browse schemes, facilities & machinery info completely offline',
      'Finance & Insurance Info': 'Finance & Insurance Info',
      'Browse schemes, EMI calculator & insurance plans offline':
          'Browse schemes, EMI calculator & insurance plans offline',
      'Pests & Diseases (AI)': 'Pests & Diseases (AI)',
      'Stage-wise disease info for 94 crops - uses Gemini AI, needs internet':
          'Stage-wise disease info for 94 crops - uses Gemini AI, needs internet',
      'Pest Forecasting': 'Pest Forecasting',
      'AI pest predictions with weather data - uses Gemini & OpenWeather API':
          'AI pest predictions with weather data - uses Gemini & OpenWeather API',
      'AI soil analysis & recommendations - uses Gemini AI, save to Firestore':
          'AI soil analysis & recommendations - uses Gemini AI, save to Firestore',
      'AI Chatbot': 'AI Chatbot',
      'View chat history offline, new queries need Gemini AI':
          'View chat history offline, new queries need Gemini AI',
      'Voice Assistant (Hey Agro AI)': 'Voice Assistant (Hey Agro AI)',
      'Speech recognition & Gemini AI responses - needs internet for Q&A':
          'Speech recognition & Gemini AI responses - needs internet for Q&A',
      'Camera works offline, but image analysis requires Gemini API':
          'Camera works offline, but image analysis requires Gemini API',
      'AI Detection Analysis': 'AI Detection Analysis',
      'View past results offline, new detections require internet':
          'View past results offline, new detections require internet',
      'AI Crop Search': 'AI Crop Search',
      'Database mode works offline (94 crops), AI generation needs internet':
          'Database mode works offline (94 crops), AI generation needs internet',
      'Generate stage-wise plans with Gemini AI, save to Firestore - needs internet':
          'Generate stage-wise plans with Gemini AI, save to Firestore - needs internet',
      'Community Posts': 'Community Posts',
      'Draft posts offline, view/publish requires Firestore':
          'Draft posts offline, view/publish requires Firestore',
      'Weather Intelligence': 'Weather Intelligence',
      'Real-time weather from OpenWeather API - needs connection':
          'Real-time weather from OpenWeather API - needs connection',
      'Crop Management': 'Crop Management',
      'View local fields offline, sync with Firebase needs internet':
          'View local fields offline, sync with Firebase needs internet',
      'Agri Store (Product Catalog)': 'Agri Store (Product Catalog)',
      'Browse 200+ products offline, place orders needs internet':
          'Browse 200+ products offline, place orders needs internet',
      'Nearby Stores & Map': 'Nearby Stores & Map',
      'Google Maps & Places API for real-time store locations - needs internet':
          'Google Maps & Places API for real-time store locations - needs internet',
      'Tip: All data entered offline will automatically sync when connection is restored':
          'Tip: All data entered offline will automatically sync when connection is restored',
      'Core features work fully offline. When internet is available, background sync will upload drafts and fetch recommendations.':
          'Core features work fully offline. When internet is available, background sync will upload drafts and fetch recommendations.',

      // Pest Forecasting Screen
      'Smart Pest Management': 'Smart Pest Management',
      'AI Detection': 'AI Detection',
      'Dashboard': 'Dashboard',
      'Organic': 'Organic',
      'Detection History': 'Detection History',
      'View your past pest detections and treatments here.':
          'View your past pest detections and treatments here.',
      'How to Use': 'How to Use',
      '1. AI Detection': '1. AI Detection',
      'Take photos of affected plants for instant pest identification.':
          'Take photos of affected plants for instant pest identification.',
      '2. Dashboard': '2. Dashboard',
      'Monitor pest risk levels and get alerts.':
          'Monitor pest risk levels and get alerts.',
      '3. Treatment Guide': '3. Treatment Guide',
      'Get treatment recommendations for common pests.':
          'Get treatment recommendations for common pests.',
      '4. Prevention Calendar': '4. Prevention Calendar',
      'Follow seasonal pest prevention schedule.':
          'Follow seasonal pest prevention schedule.',
      '5. Organic Control': '5. Organic Control',
      'Learn natural pest control methods.':
          'Learn natural pest control methods.',
      'Loading...': 'Loading...',
      'Error taking photo:': 'Error taking photo:',
      'Error picking image:': 'Error picking image:',
      'AI-Powered Pest Detection': 'AI-Powered Pest Detection',
      'Instant pest identification with treatment recommendations':
          'Instant pest identification with treatment recommendations',
      '95% Accuracy': '95% Accuracy',
      'Instant Results': 'Instant Results',
      'AI is identifying pests and diseases':
          'AI is identifying pests and diseases',
      'Analysis Results': 'Analysis Results',
      'Failed to speak:': 'Failed to speak:',
      'Capture Image': 'Capture Image',
      'Take a clear photo of the affected plant parts':
          'Take a clear photo of the affected plant parts',
      'AI Analysis': 'AI Analysis',
      'Our AI identifies pests, diseases, and damage severity':
          'Our AI identifies pests, diseases, and damage severity',
      'Get Treatment': 'Get Treatment',
      'Receive instant treatment and prevention recommendations':
          'Receive instant treatment and prevention recommendations',
      'Current Pest Risk Level': 'Current Pest Risk Level',
      'Based on current weather conditions':
          'Based on current weather conditions',
      'Detections': 'Detections',
      'Alerts': 'Alerts',
      'Treatments': 'Treatments',
      'This Week': 'This Week',
      'Seasonal Pests in Your Area': 'Seasonal Pests in Your Area',
      'Fall Armyworm': 'Fall Armyworm',
      'Maize, Rice': 'Maize, Rice',
      'Leaf Folder': 'Leaf Folder',
      'Rice, Wheat': 'Rice, Wheat',
      'Stem Borer': 'Stem Borer',
      'Rice, Sugarcane': 'Rice, Sugarcane',
      'Aphids': 'Aphids',
      'Tomato, Cotton': 'Tomato, Cotton',
      'Whitefly': 'Whitefly',
      'Tomato, Chili': 'Tomato, Chili',
      'Thrips': 'Thrips',
      'Onion, Cotton': 'Onion, Cotton',
      'Wheat, Mustard': 'Wheat, Mustard',
      'Pod Borer': 'Pod Borer',
      'Chickpea, Pigeon pea': 'Chickpea, Pigeon pea',
      'Leaf Miner': 'Leaf Miner',
      'Tomato, Potato': 'Tomato, Potato',
      'Severity:': 'Severity:',
      'Affected:': 'Affected:',
      'Weather Impact': 'Weather Impact',
      'Temperature:': 'Temperature:',
      'Humidity:': 'Humidity:',
      'Wind:': 'Wind:',
      'Loading real-time data...': 'Loading real-time data...',
      'HIGH': 'HIGH',
      'MEDIUM': 'MEDIUM',
      'LOW': 'LOW',
      'Loading weather data...': 'Loading weather data...',
      'High humidity and warm temperature - Ideal for fungal diseases. Apply preventive fungicides.':
          'High humidity and warm temperature - Ideal for fungal diseases. Apply preventive fungicides.',
      'Very high humidity increases pest and disease risk. Monitor crops closely.':
          'Very high humidity increases pest and disease risk. Monitor crops closely.',
      'Recent heavy rain may increase pest activity. Inspect crops for damage.':
          'Recent heavy rain may increase pest activity. Inspect crops for damage.',
      'High winds detected. Delay pesticide application to avoid drift.':
          'High winds detected. Delay pesticide application to avoid drift.',
      'Very high temperature may stress crops. Maintain adequate irrigation.':
          'Very high temperature may stress crops. Maintain adequate irrigation.',
      'Dry conditions with low wind - Good time for pesticide application.':
          'Dry conditions with low wind - Good time for pesticide application.',
      'Weather conditions are favorable. Continue regular crop monitoring.':
          'Weather conditions are favorable. Continue regular crop monitoring.',
      'Common Pest Treatments': 'Common Pest Treatments',
      'Curled leaves, sticky honeydew, stunted growth':
          'Curled leaves, sticky honeydew, stunted growth',
      'Imidacloprid 17.8% SL @ 0.3 ml/liter':
          'Imidacloprid 17.8% SL @ 0.3 ml/liter',
      'Neem oil spray @ 5 ml/liter': 'Neem oil spray @ 5 ml/liter',
      'Yellow sticky traps, remove affected parts':
          'Yellow sticky traps, remove affected parts',
      'Yellow leaves, sooty mold, premature leaf drop':
          'Yellow leaves, sooty mold, premature leaf drop',
      'Thiamethoxam 25% WG @ 0.2 gm/liter':
          'Thiamethoxam 25% WG @ 0.2 gm/liter',
      'Garlic-chili spray, neem cake': 'Garlic-chili spray, neem cake',
      'Use sticky traps, maintain field hygiene':
          'Use sticky traps, maintain field hygiene',
      'Holes in leaves, frass presence, damaged fruits':
          'Holes in leaves, frass presence, damaged fruits',
      'Chlorantraniliprole 18.5% SC @ 0.3 ml/liter':
          'Chlorantraniliprole 18.5% SC @ 0.3 ml/liter',
      'Bt spray, bird perches, hand picking':
          'Bt spray, bird perches, hand picking',
      'Early sowing, pheromone traps': 'Early sowing, pheromone traps',
      'Late Blight': 'Late Blight',
      'Water-soaked lesions, white mold, rapid spread':
          'Water-soaked lesions, white mold, rapid spread',
      'Mancozeb 75% WP @ 2.5 gm/liter': 'Mancozeb 75% WP @ 2.5 gm/liter',
      'Bordeaux mixture, proper drainage': 'Bordeaux mixture, proper drainage',
      'Remove infected plants, avoid overhead irrigation':
          'Remove infected plants, avoid overhead irrigation',
      '💊 Chemical Treatment': '💊 Chemical Treatment',
      '🌱 Organic Treatment': '🌱 Organic Treatment',
      '🛡️ Preventive Measures': '🛡️ Preventive Measures',
      'Seasonal Pest Prevention Schedule': 'Seasonal Pest Prevention Schedule',
      'January - March (Rabi Season)': 'January - March (Rabi Season)',
      'Install yellow sticky traps for whitefly monitoring':
          'Install yellow sticky traps for whitefly monitoring',
      'Apply neem cake @ 200 kg/ha before sowing':
          'Apply neem cake @ 200 kg/ha before sowing',
      'Deep plowing to expose hibernating pests':
          'Deep plowing to expose hibernating pests',
      'Remove crop residues to reduce pest breeding':
          'Remove crop residues to reduce pest breeding',
      'April - June (Summer)': 'April - June (Summer)',
      'Deep summer plowing to kill soil pests':
          'Deep summer plowing to kill soil pests',
      'Clean field borders and remove weeds':
          'Clean field borders and remove weeds',
      'Store seeds with neem leaves': 'Store seeds with neem leaves',
      'Set up light traps for moth monitoring':
          'Set up light traps for moth monitoring',
      'July - September (Kharif/Monsoon)': 'July - September (Kharif/Monsoon)',
      'Install pheromone traps @ 12/ha': 'Install pheromone traps @ 12/ha',
      'Weekly scouting for pest eggs and larvae':
          'Weekly scouting for pest eggs and larvae',
      'Apply Bt spray for caterpillar control':
          'Apply Bt spray for caterpillar control',
      'Maintain proper drainage to reduce diseases':
          'Maintain proper drainage to reduce diseases',
      'October - December (Post-Monsoon)': 'October - December (Post-Monsoon)',
      'Harvest crop residues immediately': 'Harvest crop residues immediately',
      'Spray Bordeaux mixture for disease prevention':
          'Spray Bordeaux mixture for disease prevention',
      'Set up bird perches @ 25/ha': 'Set up bird perches @ 25/ha',
      'Apply organic mulch to suppress weeds':
          'Apply organic mulch to suppress weeds',
      'Natural Pest Control Methods': 'Natural Pest Control Methods',
      'Neem-Based Solutions': 'Neem-Based Solutions',
      'Neem oil spray': 'Neem oil spray',
      '• Mix 5 ml neem oil + 1 ml liquid soap per liter\n• Shake well before use':
          '• Mix 5 ml neem oil + 1 ml liquid soap per liter\n• Shake well before use',
      'Spray early morning or evening on both sides of leaves':
          'Spray early morning or evening on both sides of leaves',
      'Effective against aphids, whitefly, mites':
          'Effective against aphids, whitefly, mites',
      'Apply every 7-10 days': 'Apply every 7-10 days',
      'Botanical Extracts': 'Botanical Extracts',
      'Garlic-Chili spray': 'Garlic-Chili spray',
      '• Crush 100g garlic + 100g green chili\n• Soak in 1 liter water overnight\n• Strain and dilute 1:10':
          '• Crush 100g garlic + 100g green chili\n• Soak in 1 liter water overnight\n• Strain and dilute 1:10',
      'Spray directly on pests': 'Spray directly on pests',
      'Repels aphids, caterpillars, beetles':
          'Repels aphids, caterpillars, beetles',
      'Weekly application': 'Weekly application',
      'Biological Control': 'Biological Control',
      'Beneficial insects': 'Beneficial insects',
      '• Introduce ladybugs for aphid control\n• Use Trichogramma wasps for egg parasitism\n• Attract lacewings with flowering plants':
          '• Introduce ladybugs for aphid control\n• Use Trichogramma wasps for egg parasitism\n• Attract lacewings with flowering plants',
      'Release during early morning': 'Release during early morning',
      'Long-term pest suppression': 'Long-term pest suppression',
      'Release at pest onset': 'Release at pest onset',
      'Cultural Practices': 'Cultural Practices',
      'Trap cropping & intercropping': 'Trap cropping & intercropping',
      '• Plant marigold borders\n• Intercrop with coriander, fennel\n• Use mustard as trap crop':
          '• Plant marigold borders\n• Intercrop with coriander, fennel\n• Use mustard as trap crop',
      'Plant at field borders': 'Plant at field borders',
      'Diverts pests from main crop': 'Diverts pests from main crop',
      'Every season': 'Every season',
      'Physical Controls': 'Physical Controls',
      'Traps and barriers': 'Traps and barriers',
      '• Yellow sticky traps @ 12/ha\n• Light traps for night-flying moths\n• Bird perches @ 25/ha':
          '• Yellow sticky traps @ 12/ha\n• Light traps for night-flying moths\n• Bird perches @ 25/ha',
      'Install before pest emergence': 'Install before pest emergence',
      'Reduces pest population': 'Reduces pest population',
      'Replace weekly': 'Replace weekly',
      '🔬 Preparation': '🔬 Preparation',
      '🎯 Application': '🎯 Application',
      '✅ Effectiveness': '✅ Effectiveness',
      '📅 Frequency': '📅 Frequency',

      // Disease Detail Screen
      'Get AI-Powered Diagnosis': 'Get AI-Powered Diagnosis',
      'Take a photo of your crop for instant disease identification':
          'Take a photo of your crop for instant disease identification',

      // Pests and Diseases Screen
      'Pests & diseases': 'Pests & diseases',
      'Diseases By Stage': 'Diseases By Stage',
      'All pests and diseases that might appear in your crop at different stages.':
          'All pests and diseases that might appear in your crop at different stages.',
      'Seedling Stage': 'Seedling Stage',
      'Vegetative Stage': 'Vegetative Stage',
      'Flowering Stage': 'Flowering Stage',
      'Fruiting Stage': 'Fruiting Stage',
      'Harvesting Stage': 'Harvesting Stage',
      'Loading disease information...': 'Loading disease information...',
      'Failed to load diseases': 'Failed to load diseases',
      'No disease data available': 'No disease data available',
      'Tap for details': 'Tap for details',
      'Crop diagnosis': 'Crop diagnosis',
      'Identify your crop\'s issue in a few seconds':
          'Identify your crop\'s issue in a few seconds',
      'Quickly identify the exact problem with your crop.':
          'Quickly identify the exact problem with your crop.',
      'Start Diagnosis': 'Start Diagnosis',
      'Start Crop Diagnosis': 'Start Crop Diagnosis',
      'This will open the camera to capture images of your crop for AI-powered disease identification.':
          'This will open the camera to capture images of your crop for AI-powered disease identification.',

      // Pests Diseases Alerts Screen
      'Pest & Disease Management': 'Pest & Disease Management',
      'Active Alerts': 'Active Alerts',
      'Current Risk Level': 'Current Risk Level',
      'No active weather alerts. Conditions are favorable.':
          'No active weather alerts. Conditions are favorable.',
      'Weather-Based Alerts': 'Weather-Based Alerts',
      'Seasonal Alerts': 'Seasonal Alerts',
      'Select Your Crop': 'Select Your Crop',
      'Common Pests & Diseases in ': 'Common Pests & Diseases in ',
      'Pest Identification Tips': 'Pest Identification Tips',
      'Check the underside of leaves for eggs and larvae':
          'Check the underside of leaves for eggs and larvae',
      'Look for feeding damage patterns on leaves and stems':
          'Look for feeding damage patterns on leaves and stems',
      'Observe plant wilting or discoloration':
          'Observe plant wilting or discoloration',
      'Take photos for comparison with pest guides':
          'Take photos for comparison with pest guides',
      'Monitor at different times (morning, evening)':
          'Monitor at different times (morning, evening)',
      'Use sticky traps for small flying insects':
          'Use sticky traps for small flying insects',
      'Scout twice per week': 'Scout twice per week',
      'Scout 2-3 times per week': 'Scout 2-3 times per week',
      'Scout daily (critical period)': 'Scout daily (critical period)',
      'Grain Filling': 'Grain Filling',
      'Scout 3 times per week': 'Scout 3 times per week',
      'Best time: Early morning (6-9 AM) or late evening (4-6 PM)':
          'Best time: Early morning (6-9 AM) or late evening (4-6 PM)',
      'Showing treatments for: ': 'Showing treatments for: ',
      'Treatment Methods': 'Treatment Methods',
      'Choose the right treatment based on severity and preferences':
          'Choose the right treatment based on severity and preferences',
      'Cultural Control': 'Cultural Control',
      'Crop rotation to break pest life cycles':
          'Crop rotation to break pest life cycles',
      'Proper field sanitation and weed removal':
          'Proper field sanitation and weed removal',
      'Maintain optimal plant spacing for air circulation':
          'Maintain optimal plant spacing for air circulation',
      'Remove and destroy infected plants':
          'Remove and destroy infected plants',
      'Use certified disease-free seeds': 'Use certified disease-free seeds',
      'Adjust planting time to avoid peak pest periods':
          'Adjust planting time to avoid peak pest periods',
      'Best for: Prevention and long-term management':
          'Best for: Prevention and long-term management',
      'Release natural predators (ladybugs, parasitic wasps)':
          'Release natural predators (ladybugs, parasitic wasps)',
      'Use Bacillus thuringiensis (Bt) for caterpillars':
          'Use Bacillus thuringiensis (Bt) for caterpillars',
      'Apply Trichoderma for soil-borne diseases':
          'Apply Trichoderma for soil-borne diseases',
      'Introduce beneficial nematodes': 'Introduce beneficial nematodes',
      'Use neem-based products': 'Use neem-based products',
      'Apply bio-pesticides from agricultural stores':
          'Apply bio-pesticides from agricultural stores',
      'Best for: Organic farming and early-stage infestations':
          'Best for: Organic farming and early-stage infestations',
      'Chemical Control': 'Chemical Control',
      'Use only when pest population exceeds economic threshold':
          'Use only when pest population exceeds economic threshold',
      'Follow recommended dosage strictly':
          'Follow recommended dosage strictly',
      'Rotate different chemical groups to avoid resistance':
          'Rotate different chemical groups to avoid resistance',
      'Observe Pre-Harvest Interval (PHI) period':
          'Observe Pre-Harvest Interval (PHI) period',
      'Wear protective equipment during application':
          'Wear protective equipment during application',
      'Best for: Severe infestations requiring quick action':
          'Best for: Severe infestations requiring quick action',
      'Always consult agricultural expert before chemical use':
          'Always consult agricultural expert before chemical use',
      'Recommended Sequence:': 'Recommended Sequence:',
      'Start with cultural control methods':
          'Start with cultural control methods',
      'Add biological control if needed': 'Add biological control if needed',
      'Use chemicals only as last resort': 'Use chemicals only as last resort',
      'Monitor effectiveness and adjust': 'Monitor effectiveness and adjust',
      '💡 Tip: Combining methods is more effective than relying on one approach':
          '💡 Tip: Combining methods is more effective than relying on one approach',
      'Wear protective gear (mask, gloves, long sleeves)':
          'Wear protective gear (mask, gloves, long sleeves)',
      'Never eat, drink, or smoke during application':
          'Never eat, drink, or smoke during application',
      'Store pesticides safely away from children and animals':
          'Store pesticides safely away from children and animals',
      'Dispose of empty containers properly':
          'Dispose of empty containers properly',
      'Follow label instructions exactly': 'Follow label instructions exactly',
      'Observe re-entry intervals after spraying':
          'Observe re-entry intervals after spraying',
      'Wash hands and clothes thoroughly after use':
          'Wash hands and clothes thoroughly after use',
      'Prevention & Best Practices': 'Prevention & Best Practices',
      'Proactive measures to keep your crops healthy':
          'Proactive measures to keep your crops healthy',
      'Monitor crops regularly for early pest detection':
          'Monitor crops regularly for early pest detection',
      'Use biological control methods when possible':
          'Use biological control methods when possible',
      'Rotate crops to break pest cycles': 'Rotate crops to break pest cycles',
      'Maintain field hygiene and remove crop residues':
          'Maintain field hygiene and remove crop residues',
      'Use resistant crop varieties': 'Use resistant crop varieties',
      'Weather-Based Precautions': 'Weather-Based Precautions',
      'High humidity increases fungal disease risk':
          'High humidity increases fungal disease risk',
      'Warm temperatures favor pest reproduction':
          'Warm temperatures favor pest reproduction',
      'Avoid irrigation before rain to reduce moisture':
          'Avoid irrigation before rain to reduce moisture',
      'Check weather forecasts before spraying':
          'Check weather forecasts before spraying',
      'Increase vigilance during favorable pest conditions':
          'Increase vigilance during favorable pest conditions',
      'Scout fields at least twice per week':
          'Scout fields at least twice per week',
      'Check different areas, not just field edges':
          'Check different areas, not just field edges',
      'Look for early symptoms and pest egg masses':
          'Look for early symptoms and pest egg masses',
      'Use pheromone traps for monitoring':
          'Use pheromone traps for monitoring',
      'Keep detailed records with photos': 'Keep detailed records with photos',
      'Identify the pest/disease accurately before treatment':
          'Identify the pest/disease accurately before treatment',
      'Use recommended pesticide doses only':
          'Use recommended pesticide doses only',
      'Follow safety precautions and PHI periods':
          'Follow safety precautions and PHI periods',
      'Prefer organic options when infestation is low':
          'Prefer organic options when infestation is low',
      'Monitor treatment effectiveness': 'Monitor treatment effectiveness',
      'Seasonal Pest Calendar': 'Seasonal Pest Calendar',
      'Monsoon (Jun-Sep)': 'Monsoon (Jun-Sep)',
      'High risk Fungal diseases, stem borers, leaf folders':
          'High risk Fungal diseases, stem borers, leaf folders',
      'Winter (Oct-Feb)': 'Winter (Oct-Feb)',
      'Monitor Aphids, mites, bacterial diseases':
          'Monitor Aphids, mites, bacterial diseases',
      'Summer (Mar-May)': 'Summer (Mar-May)',
      'Watch for Thrips, whiteflies, viral diseases':
          'Watch for Thrips, whiteflies, viral diseases',
      'Small brown insects (3-4mm) found on lower stem. Nymphs are greenish-white, adults have dark brown color.':
          'Small brown insects (3-4mm) found on lower stem. Nymphs are greenish-white, adults have dark brown color.',
      'Look for dead heart in early stage or white ear in later stages. Moth lays eggs on leaf blades.':
          'Look for dead heart in early stage or white ear in later stages. Moth lays eggs on leaf blades.',
      'Longitudinal leaf folding with white streaks. Small greenish caterpillars inside folded leaves.':
          'Longitudinal leaf folding with white streaks. Small greenish caterpillars inside folded leaves.',
      'Small soft-bodied insects (1-2mm) in clusters on leaves and stems. Colors vary from green to black.':
          'Small soft-bodied insects (1-2mm) in clusters on leaves and stems. Colors vary from green to black.',
      'Large caterpillars (30-40mm) feeding on bolls. Look for circular holes in bolls with entry/exit points.':
          'Large caterpillars (30-40mm) feeding on bolls. Look for circular holes in bolls with entry/exit points.',
      'Large caterpillars with distinctive inverted Y on head. Feed on leaves creating ragged holes.':
          'Large caterpillars with distinctive inverted Y on head. Feed on leaves creating ragged holes.',
      'Visual inspection required for accurate identification.':
          'Visual inspection required for accurate identification.',
      'Yellowing and drying of plants (hopper burn). Stunted growth. Plants appear burnt from bottom.':
          'Yellowing and drying of plants (hopper burn). Stunted growth. Plants appear burnt from bottom.',
      'Dead heart in vegetative stage, white ear in reproductive stage. Stem tunneling visible on splitting.':
          'Dead heart in vegetative stage, white ear in reproductive stage. Stem tunneling visible on splitting.',
      'Longitudinal folding of leaves. White transparent patches on leaves. Reduced photosynthesis.':
          'Longitudinal folding of leaves. White transparent patches on leaves. Reduced photosynthesis.',
      'Leaf curling and yellowing. Sticky honeydew secretion. Stunted plant growth. Transmits viral diseases.':
          'Leaf curling and yellowing. Sticky honeydew secretion. Stunted plant growth. Transmits viral diseases.',
      'Damaged bolls with holes. Shedding of squares and bolls. Reduced yield and quality.':
          'Damaged bolls with holes. Shedding of squares and bolls. Reduced yield and quality.',
      'Ragged holes in leaves. Defoliation in severe cases. Frass (caterpillar droppings) visible.':
          'Ragged holes in leaves. Defoliation in severe cases. Frass (caterpillar droppings) visible.',
      'Monitor for abnormal plant behavior.':
          'Monitor for abnormal plant behavior.',
      'Peak during monsoon (July-September). Builds up in warm humid weather.':
          'Peak during monsoon (July-September). Builds up in warm humid weather.',
      'All seasons but peaks in July-August and November-December.':
          'All seasons but peaks in July-August and November-December.',
      'Peak during vegetative stage (July-September). Favored by high humidity.':
          'Peak during vegetative stage (July-September). Favored by high humidity.',
      'Winter and spring (November-March). Populations increase in cooler weather.':
          'Winter and spring (November-March). Populations increase in cooler weather.',
      'Peak during flowering and boll formation (August-October).':
          'Peak during flowering and boll formation (August-October).',
      'Year-round but peaks in monsoon (June-September). Rapid multiplication in warm weather.':
          'Year-round but peaks in monsoon (June-September). Rapid multiplication in warm weather.',
      'Monitor throughout growing season.':
          'Monitor throughout growing season.',
      'ETL: 10-15 hoppers per hill. Monitor weekly during vulnerable stages.':
          'ETL: 10-15 hoppers per hill. Monitor weekly during vulnerable stages.',
      'ETL: 5% dead hearts or 2 egg masses per sq meter. Early action prevents damage.':
          'ETL: 5% dead hearts or 2 egg masses per sq meter. Early action prevents damage.',
      'ETL: 1-2 fresh damaged leaves per hill. Monitor at tillering and flowering.':
          'ETL: 1-2 fresh damaged leaves per hill. Monitor at tillering and flowering.',
      'ETL: 50-60 aphids per plant or presence on 10% plants. Check young plants regularly.':
          'ETL: 50-60 aphids per plant or presence on 10% plants. Check young plants regularly.',
      'ETL: 8-10 larvae per 100 plants or 10% damaged squares/bolls. Critical at flowering.':
          'ETL: 8-10 larvae per 100 plants or 10% damaged squares/bolls. Critical at flowering.',
      'ETL: 5% plants with fresh damage or 1 larva per 10 plants. Early detection crucial.':
          'ETL: 5% plants with fresh damage or 1 larva per 10 plants. Early detection crucial.',
      'Consult local agricultural expert for threshold levels.':
          'Consult local agricultural expert for threshold levels.',
      'High risk conditions detected. Immediate monitoring recommended.':
          'High risk conditions detected. Immediate monitoring recommended.',
      'Moderate risk. Regular field scouting advised.':
          'Moderate risk. Regular field scouting advised.',
      'Low risk. Continue routine monitoring.':
          'Low risk. Continue routine monitoring.',
      'Weather Data Loading': 'Weather Data Loading',
      'Fetching weather information for your location...':
          'Fetching weather information for your location...',
      'High Humidity Alert': 'High Humidity Alert',
      'Humidity above 85%. Increased risk of fungal diseases like blast and sheath blight.':
          'Humidity above 85%. Increased risk of fungal diseases like blast and sheath blight.',
      'Heavy Rain Expected': 'Heavy Rain Expected',
      'Significant rainfall expected in next 24 hours. Delay pesticide application.':
          'Significant rainfall expected in next 24 hours. Delay pesticide application.',
      'High Temperature': 'High Temperature',
      'Temperature above 35°C. Thrips and mites activity may increase.':
          'Temperature above 35°C. Thrips and mites activity may increase.',
      'Windy Conditions': 'Windy Conditions',
      'High wind speed. Not ideal for pesticide spraying.':
          'High wind speed. Not ideal for pesticide spraying.',
      'Favorable Conditions': 'Favorable Conditions',
      'Weather conditions are currently favorable for crop health.':
          'Weather conditions are currently favorable for crop health.',
      'Peak season for stem borer. Monitor for dead hearts and egg masses.':
          'Peak season for stem borer. Monitor for dead hearts and egg masses.',
      'Monsoon season increases BPH risk. Check for hopper burn symptoms.':
          'Monsoon season increases BPH risk. Check for hopper burn symptoms.',
      'Favorable conditions for leaf folder. Inspect folded leaves regularly.':
          'Favorable conditions for leaf folder. Inspect folded leaves regularly.',
      'Winter season favorable for aphids. Monitor young plants closely.':
          'Winter season favorable for aphids. Monitor young plants closely.',
      'Secondary peak for stem borer. Continue monitoring.':
          'Secondary peak for stem borer. Continue monitoring.',
      'Summer heat can increase thrips population. Check leaf undersides.':
          'Summer heat can increase thrips population. Check leaf undersides.',
      'Dry conditions may favor mite buildup. Maintain field hygiene.':
          'Dry conditions may favor mite buildup. Maintain field hygiene.',
      'Identification': 'Identification',
      'Symptoms & Damage': 'Symptoms & Damage',
      'Peak Season': 'Peak Season',
      'Economic Threshold': 'Economic Threshold',

      // AgroAI Info Screen
      'About AgroAI': 'About AgroAI',
      'Voice Settings': 'Voice Settings',
      'AgroAI Pro helps you make better farming decisions with these powerful features:':
          'AgroAI Pro helps you make better farming decisions with these powerful features:',
      'Skip Introduction': 'Skip Introduction',
      'Powered by Google Gemini AI': 'Powered by Google Gemini AI',
      'Advanced AI technology to support farmers':
          'Advanced AI technology to support farmers',
      'Smart Crop Advisory': 'Smart Crop Advisory',
      'Disease Detection': 'Disease Detection',
      'Finance & Insurance': 'Finance & Insurance',
      'Agricultural Marketplace': 'Agricultural Marketplace',
      'AI-powered recommendations for your crops':
          'AI-powered recommendations for your crops',
      'Ask questions and get instant answers':
          'Ask questions and get instant answers',
      'Identify crop diseases from photos':
          'Identify crop diseases from photos',
      'Real-time weather forecasts': 'Real-time weather forecasts',
      'Live agricultural market rates': 'Live agricultural market rates',
      'Loan and insurance information': 'Loan and insurance information',
      'Access to farmer welfare programs': 'Access to farmer welfare programs',
      'Buy seeds, fertilizers, and equipment':
          'Buy seeds, fertilizers, and equipment',
      'Choose Your Voice Assistant': 'Choose Your Voice Assistant',
      'Select a voice for your AI assistant:':
          'Select a voice for your AI assistant:',
      'Female Voices': 'Female Voices',
      'Male Voices': 'Male Voices',
      'Debug Voices': 'Debug Voices',
      'Available Voices on Device': 'Available Voices on Device',
      'No voices found on this device': 'No voices found on this device',
      'Sophia': 'Sophia',
      'Elegant and natural voice ⭐ (Recommended)':
          'Elegant and natural voice ⭐ (Recommended)',
      'Sarah': 'Sarah',
      'Warm and friendly voice': 'Warm and friendly voice',
      'Alexander': 'Alexander',
      'Natural and mature male ⭐ (Recommended)':
          'Natural and mature male ⭐ (Recommended)',
      'David': 'David',
      'Deep bass and authoritative 🎙️': 'Deep bass and authoritative 🎙️',
      'Voice changed to': 'Voice changed to',
      '(Neural2 Premium)': '(Neural2 Premium)',
      '- Listen to the full test': '- Listen to the full test',
      'Error changing voice:': 'Error changing voice:',
      'Error loading voices:': 'Error loading voices:',
      'Hello farmer! I am': 'Hello farmer! I am',
      ', your AgroAI Pro assistant with a deep and clear male voice. I am here to help you with all your farming needs, from crop advisory to weather forecasting, disease detection to market prices. My voice is designed to be natural and easy to understand. You can ask me any question about farming, and I will provide detailed answers. Let me know if you need any assistance with your agricultural activities.':
          ', your AgroAI Pro assistant with a deep and clear male voice. I am here to help you with all your farming needs, from crop advisory to weather forecasting, disease detection to market prices. My voice is designed to be natural and easy to understand. You can ask me any question about farming, and I will provide detailed answers. Let me know if you need any assistance with your agricultural activities.',
      'Hello! I am': 'Hello! I am',
      ', your friendly AgroAI Pro assistant. I have a warm and natural voice to help you with all your farming needs. Whether you need crop advice, weather updates, disease detection, or market information, I am here to assist you. My voice is clear and easy to understand, making it perfect for getting quick farming information. Feel free to ask me anything about agriculture!':
          ', your friendly AgroAI Pro assistant. I have a warm and natural voice to help you with all your farming needs. Whether you need crop advice, weather updates, disease detection, or market information, I am here to assist you. My voice is clear and easy to understand, making it perfect for getting quick farming information. Feel free to ask me anything about agriculture!',

      // Field Profit Estimator Screen - Additional
      '1. Select your crop and enter field area\n\n2. Enter expected yield and selling price\n\n3. Review pre-filled average costs or customize them\n\n4. View profit analysis and recommendations\n\n💡 All costs are per acre. Total costs are calculated automatically.':
          '1. Select your crop and enter field area\n\n2. Enter expected yield and selling price\n\n3. Review pre-filled average costs or customize them\n\n4. View profit analysis and recommendations\n\n💡 All costs are per acre. Total costs are calculated automatically.',
      '⚠️ Your estimated costs exceed revenue. Consider reducing costs or improving yield.':
          '⚠️ Your estimated costs exceed revenue. Consider reducing costs or improving yield.',
      'Year-round': 'Year-round',
      'Melon': 'Melon',
      'Muskmelon': 'Muskmelon',
      'Dragon Fruit': 'Dragon Fruit',
      'Currant': 'Currant',
      'Cherry': 'Cherry',
      'Apricot': 'Apricot',
      'Sapota': 'Sapota',
      'Custard Apple': 'Custard Apple',
      'Jackfruit': 'Jackfruit',
      'Litchi': 'Litchi',
      'Bottle Gourd': 'Bottle Gourd',
      'Bitter Gourd': 'Bitter Gourd',
      'Ridge Gourd': 'Ridge Gourd',
      'Zucchini': 'Zucchini',
      'Green Chilli': 'Green Chilli',
      'Capsicum': 'Capsicum',
      'Sugar Beet': 'Sugar Beet',
      'Ratoon Sugarcane': 'Ratoon Sugarcane',
      'Peanut (Groundnut)': 'Peanut (Groundnut)',
      'Pistachio': 'Pistachio',
      'Olive': 'Olive',
      'Dry Chilli': 'Dry Chilli',
      'Paddy': 'Paddy',
      'Sorghum': 'Sorghum',
      'Sweet Potato': 'Sweet Potato',
      'Pea': 'Pea',
      'Green Pea': 'Green Pea',
      'Red Gram': 'Red Gram',
      'Bengal Gram': 'Bengal Gram',
      'Chickpea & Gram': 'Chickpea & Gram',
      'Beans': 'Beans',
      'Peas': 'Peas',
      'Beetroot': 'Beetroot',
      'Jute': 'Jute',
      'Rubber': 'Rubber',
      'Arecanut': 'Arecanut',
      'Black Pepper': 'Black Pepper',
      'Cardamom': 'Cardamom',
      'Coriander Seed': 'Coriander Seed',
      'Fennel': 'Fennel',
      'Fenugreek Seed': 'Fenugreek Seed',
      'Ajwain': 'Ajwain',
      'Safflower': 'Safflower',
      'Linseed': 'Linseed',
      'Niger': 'Niger',
      'Oat': 'Oat',
      'Black Gram': 'Black Gram',
      'Green Gram': 'Green Gram',
      'Lentil': 'Lentil',
      'Napier Hybrid': 'Napier Hybrid',
      'Chrysanthemum': 'Chrysanthemum',
      'Rose': 'Rose',
      'Marigold': 'Marigold',

      // Reminders Screen
      'Reminders': 'Reminders',
      'No reminders scheduled': 'No reminders scheduled',
      'No metadata': 'No metadata',
      'No occurrences': 'No occurrences',
      'Reminders updated': 'Reminders updated',
      'Start:': 'Start:',
      'Pick': 'Pick',
      'Repeat:': 'Repeat:',
      'Mon': 'Mon',
      'Tue': 'Tue',
      'Wed': 'Wed',
      'Thu': 'Thu',
      'Fri': 'Fri',
      'Sat': 'Sat',
      'Sun': 'Sun',
      'Recurrence:': 'Recurrence:',
      'Count:': 'Count:',
      'Scheduled reminder': 'Scheduled reminder',
      'daily': 'Daily',
      'every2': 'Every 2 days',
      'weekdays': 'Weekdays',

      // Settings Screen
      'Notifications': 'Notifications',
      'AI & Integrations': 'AI & Integrations',
      'Application': 'Application',
      'Voice assistant': 'Voice assistant',
      'Spoken guidance across the app': 'Spoken guidance across the app',
      'voice_enabled': 'Voice assistant enabled',
      'voice_disabled': 'Voice assistant disabled',
      'Select your language': 'Select your language',
      'App country': 'App country',
      'India': 'India',
      'Information about my crops': 'Information about my crops',
      'Popular Posts': 'Popular Posts',
      'Answer to your post': 'Answer to your post',
      'Upvote to your post': 'Upvote to your post',
      'New Follower!': 'New Follower!',
      'Post from someone you follow': 'Post from someone you follow',
      'Comment from someone you follow': 'Comment from someone you follow',
      'Use Plant.id for photo identification':
          'Use Plant.id for photo identification',
      'Enable iNaturalist CV upload': 'Enable iNaturalist CV upload',
      'iNaturalist OAuth Token': 'iNaturalist OAuth Token',
      'Optional. Stored locally to authorize CV uploads.':
          'Optional. Stored locally to authorize CV uploads.',
      'Weather temperature units': 'Weather temperature units',
      'Choose your preferred weather temperature unit. Current is':
          'Choose your preferred weather temperature unit. Current is',
      'Fahrenheit': 'Fahrenheit',
      'No Google Analytics': 'No Google Analytics',
      'No Crash Reporting': 'No Crash Reporting',

      // Quickstart Screen
      'Quickstart': 'Quickstart',
      'Welcome to AgroAI Pro!': 'Welcome to AgroAI Pro!',
      '• Capture crop photos to get instant AI analysis.':
          '• Capture crop photos to get instant AI analysis.',
      '• Use Pest Forecasting to plan protection in advance.':
          '• Use Pest Forecasting to plan protection in advance.',
      '• Sync when online from the Offline screen to save data.':
          '• Sync when online from the Offline screen to save data.',
      'Explore the tabs to discover more features.':
          'Explore the tabs to discover more features.',
    },
    'hi': {
      'Home': 'होम',
      'Assistant': 'सहायक',
      'Market': 'बाज़ार',
      'Analytics': 'विश्लेषण',
      'Community': 'समुदाय',
      'AI Assistant': 'एआई सहायक',
      'Marketplace': 'बाज़ार',
      'Profile': 'प्रोफ़ाइल',
      'Sign out': 'साइन आउट',
      'Sign out?': 'साइन आउट करें?',
      'You will be returned to the sign-in screen.':
          'आप साइन-इन स्क्रीन पर वापस आ जाएंगे।',
      'Cancel': 'रद्द करें',
      'Offline Mode': 'ऑफ़लाइन मोड',
      'AI Chatbot\n(Assistant)': 'एआई चैटबॉट\n(सहायक)',
      'AI Disease\nDetection': 'एआई रोग\nपहचान',
      'Marketplace\n& Supply': 'बाज़ार और\nआपूर्ति',
      'Agri Store\n(Products)': 'कृषि स्टोर\n(उत्पाद)',
      'Finance\n& Insurance': 'वित्त और\nबीमा',
      'Govt Schemes\n& Subsidies': 'सरकारी योजनाएं\nऔर सब्सिडी',
      'Nearby Stores\n& Map': 'नजदीकी स्टोर\nऔर मैप',
      'Growth\nDashboard': 'वृद्धि\nडैशबोर्ड',
      'Soil\nHealth & Fertility': 'मिट्टी का\nस्वास्थ्य',
      'Pest & Disease\nForecasting': 'कीट और रोग\nपूर्वानुमान',
      'Community\n& Q&A': 'समुदाय और\nप्रश्नोत्तर',
      'Smart\nNotifications': 'स्मार्ट\nसूचनाएं',
      'User Profiles\n& Farm Mgmt': 'प्रोफाइल और\nफार्म प्रबंधन',
      'Offline\nMode': 'ऑफ़लाइन\nमोड',
      'Voice\nAssistant': 'वॉइस\nसहायक',
      'AgroAI\nInfo': 'AgroAI\nजानकारी',
      // Crop Advisory - Hindi
      'Crop Advisory': 'फसल सलाह',
      'Database Crops': 'डेटाबेस फसलें',
      'AI Search': 'AI खोज',
      'All Seasons': 'सभी मौसम',
      'Kharif (Monsoon Season)': 'खरीफ (मानसून मौसम)',
      'Rabi (Winter Season)': 'रबी (शीतकालीन मौसम)',
      'Zaid (Summer Season)': 'जायद (ग्रीष्म मौसम)',
      'Summer': 'गर्मी',
      'Winter': 'सर्दी',
      'Monsoon': 'मानसून',
      'Search crops… (e.g., Rice, Wheat)': 'फसलें खोजें... (जैसे, चावल, गेहूं)',
      'Natural Farming Techniques': 'प्राकृतिक खेती तकनीकें',
      'Duration': 'अवधि',
      'Water Need': 'जल आवश्यकता',
      'Difficulty': 'कठिनाई',
      'View Details': 'विवरण देखें',
      'Search any crop (e.g., Sunflower, Cabbage)':
          'कोई भी फसल खोजें (जैसे, सूरजमुखी, पत्तागोभी)',
      'Hide Crop Selector': 'फसल चयनकर्ता छुपाएं',
      'Clear': 'साफ़ करें',
      'AI Generated Crops': 'AI द्वारा उत्पन्न फसलें',
      'Generating AI information...': 'AI जानकारी उत्पन्न हो रही है...',
      'Please wait...': 'कृपया प्रतीक्षा करें...',
      'Processing': 'प्रसंस्करण',
      'crops': 'फसलें',
      'No crops generated yet': 'अभी तक कोई फसल उत्पन्न नहीं हुई',
      'Select crops from list or search to generate AI info':
          'AI जानकारी उत्पन्न करने के लिए सूची से फसलें चुनें या खोजें',
      'Tip: AI will generate comprehensive farming info':
          'टिप: AI व्यापक खेती की जानकारी उत्पन्न करेगा',
      'Very High': 'बहुत अधिक',
      'High': 'अधिक',
      'Medium': 'मध्यम',
      'Low': 'कम',
      'Easy': 'आसान',
      'Hard': 'कठिन',
      'Fruits': 'फल',
      'Vegetables': 'सब्जियां',
      'Cereals': 'अनाज',
      'Pulses': 'दालें',
      'Cash Crops': 'नकदी फसलें',
      'Spices': 'मसाले',
      'Oil Seeds': 'तिलहन',
      'Plantation Crops': 'बागान फसलें',
      'Fodder': 'चारा',
      'Flowers': 'फूल',
      'Select up to 10 crops you are interested in.':
          'आप जिन 10 फसलों में रुचि रखते हैं उन्हें चुनें।',
      // Post Crop Onboarding Screen
      'Skip': 'छोड़ें',
      'Next': 'अगला',
      'Finish': 'समाप्त',
      'Instant Disease Detection': 'तत्काल रोग पहचान',
      'Snap a photo to get instant AI diagnosis and advice.':
          'तुरंत AI निदान और सलाह पाने के लिए फोटो लें।',
      'Great Product Deals': 'बेहतरीन उत्पाद सौदे',
      'Find quality inputs at the best prices near you.':
          'अपने पास सर्वोत्तम कीमतों पर गुणवत्तापूर्ण उत्पाद खोजें।',
      'Supportive Farming Community': 'सहायक किसान समुदाय',
      'Ask questions and learn from fellow farmers.':
          'सवाल पूछें और साथी किसानों से सीखें।',
      'Helpful Growing Tips': 'उपयोगी खेती सुझाव',
      'Timely insights to improve yield and reduce losses.':
          'उपज बढ़ाने और नुकसान कम करने के लिए समय पर सुझाव।',
      'Access to device location': 'डिवाइस स्थान एक्सेस',
      "To provide you with localized content, AgroAI Pro needs access to your device's location.":
          "आपको स्थानीय सामग्री प्रदान करने के लिए, AgroAI Pro को आपके डिवाइस के स्थान की आवश्यकता है।",
      "To provide you with localized content, we may need your device's location.":
          "आपको स्थानीय सामग्री प्रदान करने के लिए, हमें आपके डिवाइस के स्थान की आवश्यकता हो सकती है।",
      'View Full Details': 'पूर्ण विवरण देखें',
      'Season': 'मौसम',
      'Generate': 'उत्पन्न करें',
      'Enter Crop Name': 'फसल का नाम दर्ज करें',
      'e.g., Sunflower, Cabbage, Cucumber...':
          'जैसे, सूरजमुखी, पत्तागोभी, खीरा...',
      'Generating crop information...': 'फसल की जानकारी उत्पन्न हो रही है...',
      'AI will generate comprehensive farming information including NPK requirements, growth stages, diseases, and tips.':
          'AI NPK आवश्यकताओं, वृद्धि चरणों, रोगों और सुझावों सहित व्यापक खेती की जानकारी उत्पन्न करेगा।',
      // Crop Detail Screen - Hindi
      'Back': 'पीछे',
      'Back to Crops': 'फसलों पर वापस जाएं',
      'Expected Yield': 'अपेक्षित उपज',
      'Natural Farming Guide for': 'के लिए प्राकृतिक खेती मार्गदर्शिका',
      'Quick Actions': 'त्वरित कार्य',
      'Set Planting Reminder': 'रोपण अनुस्मारक सेट करें',
      'View scheduled reminders': 'निर्धारित अनुस्मारक देखें',
      'Set irrigation reminders': 'सिंचाई अनुस्मारक सेट करें',
      'Cancel irrigation reminders': 'सिंचाई अनुस्मारक रद्द करें',
      'NPK Calculator': 'NPK कैलकुलेटर',
      'Connect with Farmers': 'किसानों से जुड़ें',
      'Download Guide PDF': 'मार्गदर्शिका PDF डाउनलोड करें',
      'Current Season': 'वर्तमान मौसम',
      'Optimal planting time': 'इष्टतम रोपण समय',
      'Regional Experts': 'क्षेत्रीय विशेषज्ञ',
      'Contact Expert': 'विशेषज्ञ से संपर्क करें',
      'Coming soon': 'जल्द आ रहा है',
      'Coming Soon': 'जल्द आ रहा है',
      'This feature is under development': 'यह सुविधा विकास के तहत है',
      'Stay tuned for updates': 'अपडेट के लिए बने रहें',
      // Soil Health Screen
      'Smart Soil Analysis': 'स्मार्ट मृदा विश्लेषण',
      'Soil Test History': 'मृदा परीक्षण इतिहास',
      'Your previous soil tests will appear here.':
          'आपके पिछले मृदा परीक्षण यहां दिखाई देंगे।',
      'Start by taking an AI analysis or lab test!':
          'AI विश्लेषण या प्रयोगशाला परीक्षण से शुरू करें!',
      'How to Use Smart Soil Analysis':
          'स्मार्ट मृदा विश्लेषण का उपयोग कैसे करें',
      '📸 AI Analysis': '📸 AI विश्लेषण',
      'Take a photo of your soil and get instant AI-powered analysis with recommendations.':
          'अपनी मिट्टी की फोटो लें और सिफारिशों के साथ तत्काल AI विश्लेषण प्राप्त करें।',
      '📊 Dashboard': '📊 डैशबोर्ड',
      'View your soil health score, NPK levels, and personalized recommendations.':
          'अपना मृदा स्वास्थ्य स्कोर, NPK स्तर और व्यक्तिगत सिफारिशें देखें।',
      '🧪 Lab Test': '🧪 प्रयोगशाला परीक्षण',
      'Record professional lab test results for accurate tracking and analysis.':
          'सटीक ट्रैकिंग और विश्लेषण के लिए पेशेवर प्रयोगशाला परीक्षण परिणाम रिकॉर्ड करें।',
      '🌱 Fertilizer': '🌱 उर्वरक',
      'Get AI-powered fertilizer recommendations based on your soil and crops.':
          'अपनी मिट्टी और फसलों के आधार पर AI संचालित उर्वरक सिफारिशें प्राप्त करें।',
      '📅 Calendar': '📅 कैलेंडर',
      'Follow seasonal soil management activities for optimal soil health.':
          'इष्टतम मृदा स्वास्थ्य के लिए मौसमी मृदा प्रबंधन गतिविधियों का पालन करें।',
      '🌿 Organic': '🌿 जैविक',
      'Discover organic and natural solutions for soil improvement.':
          'मृदा सुधार के लिए जैविक और प्राकृतिक समाधान खोजें।',
      'AI-Powered Soil Analysis': 'AI संचालित मृदा विश्लेषण',
      'Take a photo of your soil and get instant AI analysis':
          'अपनी मिट्टी की फोटो लें और तुरंत AI विश्लेषण प्राप्त करें',
      'Error taking photo: ': 'फोटो लेने में त्रुटि: ',
      'Error picking image: ': 'छवि चुनने में त्रुटि: ',
      'Failed to speak: ': 'बोलने में विफल: ',
      'Analyzing soil image...': 'मृदा छवि का विश्लेषण कर रहे हैं...',
      'Please wait while our AI examines your soil':
          'कृपया प्रतीक्षा करें जबकि हमारा AI आपकी मिट्टी की जांच करता है',
      '🔊 Listen to Analysis': '🔊 विश्लेषण सुनें',
      '⏸ Stop Speaking': '⏸ बोलना बंद करें',
      '📝 Analysis Results': '📝 विश्लेषण परिणाम',
      'Take a Clear Photo': 'स्पष्ट फोटो लें',
      'Capture soil from 6-8 inches depth in good lighting':
          'अच्छी रोशनी में 6-8 इंच गहराई से मिट्टी की फोटो लें',
      'Our AI examines color, texture, moisture, and more':
          'हमारा AI रंग, बनावट, नमी और अधिक की जांच करता है',
      'Receive actionable advice for soil improvement':
          'मिट्टी सुधार के लिए व्यावहारिक सलाह प्राप्त करें',
      'No scheduled reminders found': 'कोई निर्धारित अनुस्मारक नहीं मिला',
      'Scheduled reminders': 'निर्धारित अनुस्मारक',
      'Close': 'बंद करें',
      'Cancel reminders': 'अनुस्मारक रद्द करें',
      'Cancelled scheduled reminders': 'निर्धारित अनुस्मारक रद्द किए गए',
      'Failed to cancel reminders': 'अनुस्मारक रद्द करने में विफल',
      'Start time': 'प्रारंभ समय',
      'Pick time': 'समय चुनें',
      'Recurrence': 'पुनरावृत्ति',
      'Daily': 'दैनिक',
      'Every 2 days': 'हर 2 दिन',
      'Weekdays': 'सप्ताह के दिन',
      'Pick end date': 'समाप्ति तिथि चुनें',
      'Repeat count:': 'पुनरावृत्ति संख्या:',
      'Pick weekdays to include:': 'शामिल करने के लिए सप्ताह के दिन चुनें:',
      'Schedule': 'निर्धारित करें',
      'Irrigation reminders scheduled': 'सिंचाई अनुस्मारक निर्धारित किए गए',
      'Irrigation reminders cancelled': 'सिंचाई अनुस्मारक रद्द किए गए',
      'Current N (kg/ha)': 'वर्तमान N (किग्रा/हेक्टेयर)',
      'Current P (kg/ha)': 'वर्तमान P (किग्रा/हेक्टेयर)',
      'Current K (kg/ha)': 'वर्तमान K (किग्रा/हेक्टेयर)',
      'Area': 'क्षेत्रफल',
      'Calculate': 'गणना करें',
      'Recommended additions': 'अनुशंसित जोड़',
      'No NPK targets available for': 'के लिए कोई NPK लक्ष्य उपलब्ध नहीं',
      // Crop Detail Screen (crop_detail_screen.dart) - Hindi
      'Download PDF': 'PDF डाउनलोड करें',
      'Share': 'साझा करें',
      'Overview': 'अवलोकन',
      'Growth': 'विकास',
      'Diseases': 'रोग',
      'Tips': 'सुझाव',
      'Category': 'श्रेणी',
      'Water Requirement': 'जल आवश्यकता',
      'Difficulty Level': 'कठिनाई स्तर',
      'Plant Spacing': 'पौधों की दूरी',
      'Growth Stages': 'विकास चरण',
      'Stage': 'चरण',
      'Timeline': 'समयरेखा',
      'Activities': 'गतिविधियाँ',
      'days': 'दिन',
      'NPK Fertilizer Calculator': 'NPK उर्वरक कैलकुलेटर',
      'Calculate fertilizer requirements based on your field area':
          'अपने खेत के क्षेत्रफल के आधार पर उर्वरक की आवश्यकता की गणना करें',
      'Enter your field area to calculate precise NPK requirements':
          'सटीक NPK आवश्यकताओं की गणना के लिए अपने खेत का क्षेत्रफल दर्ज करें',
      'Field Area (acres)': 'खेत का क्षेत्रफल (एकड़)',
      'Enter area in acres': 'एकड़ में क्षेत्रफल दर्ज करें',
      'acres': 'एकड़',
      'Recommended NPK Dosage': 'अनुशंसित NPK खुराक',
      'Nitrogen (N)': 'नाइट्रोजन (N)',
      'Phosphorus (P)': 'फास्फोरस (P)',
      'Potassium (K)': 'पोटेशियम (K)',
      'Per acre:': 'प्रति एकड़:',
      'For your field:': 'आपके खेत के लिए:',
      'Application Timing': 'प्रयोग का समय',
      'Basal (at planting)': 'बेसल (रोपण के समय)',
      'Top dressing': 'टॉप ड्रेसिंग',
      'Organic Alternatives': 'जैविक विकल्प',
      'Common Diseases': 'सामान्य रोग',
      'Disease': 'रोग',
      'Symptoms': 'लक्षण',
      'Treatment': 'उपचार',
      'Cultivation Tips': 'खेती के सुझाव',
      'PDF Generated Successfully!': 'PDF सफलतापूर्वक जेनरेट हुआ!',
      'PDF saved:': 'PDF सहेजा गया:',
      'Open PDF': 'PDF खोलें',
      'SHARE': 'साझा करें',
      'Failed to generate PDF:': 'PDF जेनरेट करने में विफल:',
      'Share feature coming soon!': 'साझा करने की सुविधा जल्द आ रही है!',
      'Generated by AgroAI Pro - Smart Farming Assistant':
          'AgroAI Pro द्वारा जेनरेट किया गया - स्मार्ट फार्मिंग सहायक',
      'Date:': 'तारीख:',
      // AI Disease Detection Screen - Hindi
      'AI Disease Detection': 'AI रोग पहचान',
      'AI Plant Disease Detection': 'AI पौधा रोग पहचान',
      'Clear history': 'इतिहास साफ़ करें',
      'Clear history?': 'इतिहास साफ़ करें?',
      'This will remove all recent detections on this device.':
          'यह इस डिवाइस पर सभी हाल की पहचान हटा देगा।',
      'Upload Plant Image for Analysis':
          'विश्लेषण के लिए पौधे की छवि अपलोड करें',
      'Our AI can detect 50+ common pests and diseases with 90%+ accuracy':
          'हमारा AI 90%+ सटीकता के साथ 50+ सामान्य कीटों और रोगों का पता लगा सकता है',
      'Take Photo': 'फोटो लें',
      'Capture image directly with your camera for instant analysis':
          'त्वरित विश्लेषण के लिए अपने कैमरे से सीधे छवि कैप्चर करें',
      'Upload Image': 'छवि अपलोड करें',
      'Select image from your device gallery or files':
          'अपने डिवाइस गैलरी या फाइलों से छवि चुनें',
      'Analyze Image': 'छवि का विश्लेषण करें',
      'Try Another': 'दूसरी कोशिश करें',
      'Try with iNaturalist': 'iNaturalist के साथ प्रयास करें',
      'Nearby Species (iNaturalist) — Explore recent local observations of pests and beneficial insects.':
          'आस-पास की प्रजातियां (iNaturalist) — कीटों और लाभकारी कीड़ों की हाल की स्थानीय टिप्पणियों का अन्वेषण करें।',
      'Open': 'खोलें',
      'Recent Detections': 'हाल की पहचान',
      'No detections yet. Analyze an image to get started.':
          'अभी तक कोई पहचान नहीं। शुरू करने के लिए एक छवि का विश्लेषण करें।',
      'Advanced Detection': 'उन्नत पहचान',
      'AI identifies 50+ pests and diseases with 90%+ accuracy using deep learning':
          'AI डीप लर्निंग का उपयोग करके 90%+ सटीकता के साथ 50+ कीटों और रोगों की पहचान करता है',
      'Organic Solutions': 'जैविक समाधान',
      'Get natural, organic treatment recommendations for sustainable farming':
          'टिकाऊ खेती के लिए प्राकृतिक, जैविक उपचार सिफारिशें प्राप्त करें',
      'Track Progress': 'प्रगति ट्रैक करें',
      'Monitor treatment effectiveness and get follow-up recommendations':
          'उपचार प्रभावशीलता की निगरानी करें और अनुवर्ती सिफारिशें प्राप्त करें',
      'Treated': 'उपचारित',
      'Under Treatment': 'उपचार के तहत',
      'Detected': 'पता चला',
      'iNaturalist suggestions': 'iNaturalist सुझाव',
      'No suggestions returned.': 'कोई सुझाव नहीं मिला।',
      'iNaturalist CV failed:': 'iNaturalist CV विफल:',
      'Diagnose Tips': 'निदान सुझाव',
      'Got it': 'समझ गया',
      // AI Disease Result Screen
      'Diagnosis': 'निदान',
      'Date': 'तारीख',
      'Saved to your diagnoses': 'आपके निदान में सहेजा गया',
      'Contact Support': 'समर्थन से संपर्क करें',
      'Save to your diagnoses': 'अपने निदान में सहेजें',
      'Recommended by AgroAI': 'AgroAI द्वारा अनुशंसित',
      'View All': 'सभी देखें',
      'Based on active ingredient and availability':
          'सक्रिय घटक और उपलब्धता के आधार पर',
      'See product information on': 'उत्पाद जानकारी देखें',
      'Select and apply ONLY ONE of the products to your crops.':
          'अपनी फसलों पर केवल एक उत्पाद चुनें और लागू करें।',
      'Product recommendations are based on the following active ingredients:':
          'उत्पाद सिफारिशें निम्नलिखित सक्रिय घटकों पर आधारित हैं:',
      'Application instructions': 'आवेदन निर्देश',
      'Find out how to use your plant medicine':
          'अपनी पौध दवा का उपयोग कैसे करें जानें',
      'Dosage calculator': 'खुराक कैलकुलेटर',
      'Which product do you have?': 'आपके पास कौन सा उत्पाद है?',
      'Search product or active ingredient': 'उत्पाद या सक्रिय घटक खोजें',
      'Area (acres)': 'क्षेत्र (एकड़)',
      'Application rate (ml per acre)': 'आवेदन दर (मिली प्रति एकड़)',
      'Dilution (ml per liter of water)': 'पतलापन (मिली प्रति लीटर पानी)',
      'Calculate dosage': 'खुराक की गणना करें',
      'Get the exact dosage, dilution, application frequency, and pre-harvest interval for your plot.':
          'अपने भूखंड के लिए सटीक खुराक, पतलापन, आवेदन आवृत्ति और फसल-पूर्व अंतराल प्राप्त करें।',
      'Dosage for': 'के लिए खुराक',
      'Recommended rate': 'अनुशंसित दर',
      'ml/acre': 'मिली/एकड़',
      'ml per liter of water': 'मिली प्रति लीटर पानी',
      'Total product': 'कुल उत्पाद',
      'Water required': 'आवश्यक पानी',
      'Foliar spray, every 7-10 days': 'पर्णीय स्प्रे, हर 7-10 दिन',
      'PHI': 'PHI',
      'Survey': 'सर्वेक्षण',
      'Answering the following questions will help us build a better service for you. Thank you!':
          'निम्नलिखित प्रश्नों के उत्तर देने से हमें आपके लिए बेहतर सेवा बनाने में मदद मिलेगी। धन्यवाद!',
      'How much of your crop looks damaged or has symptoms right now?':
          'अभी आपकी फसल का कितना हिस्सा क्षतिग्रस्त दिखता है या लक्षण हैं?',
      'The field looks completely healthy - no visible symptoms.':
          'खेत पूरी तरह से स्वस्थ दिखता है - कोई दिखाई देने वाले लक्षण नहीं।',
      'Only a few individual plants are affected here and there.':
          'केवल कुछ व्यक्तिगत पौधे यहां और वहां प्रभावित हैं।',
      'Some areas of the field show symptoms (less than 50% of the field).':
          'खेत के कुछ क्षेत्रों में लक्षण दिखाई देते हैं (खेत का 50% से कम)।',
      'Half of the field shows symptoms - every second crop is affected.':
          'खेत का आधा हिस्सा लक्षण दिखाता है - हर दूसरी फसल प्रभावित है।',
      'Most of the field is affected (more than 50% of the crops)':
          'अधिकांश खेत प्रभावित है (50% से अधिक फसलें)',
      'Whole field is affected (every crop has symptoms)':
          'पूरा खेत प्रभावित है (हर फसल में लक्षण हैं)',
      'How useful did you find this diagnosis?':
          'आपको यह निदान कितना उपयोगी लगा?',
      'AI Recommendations': 'AI सिफारिशें',
      'Powered by Gemini AI': 'Gemini AI द्वारा संचालित',
      'Listen to recommendations': 'सिफारिशें सुनें',
      'Stop reading': 'पढ़ना बंद करें',
      'Severity': 'गंभीरता',
      'Recovery': 'पुनर्प्राप्ति',
      'Estimated Harvest': 'अनुमानित फसल',
      'Listen to this section': 'इस अनुभाग को सुनें',
      'Action': 'कार्रवाई',
      'Maintain': 'बनाए रखें',
      'Treat': 'उपचार करें',
      'AI-generated recommendations. Always consult local agricultural experts for critical decisions.':
          'AI-जनित सिफारिशें। महत्वपूर्ण निर्णयों के लिए हमेशा स्थानीय कृषि विशेषज्ञों से परामर्श करें।',
      'Support Team Notified': 'समर्थन टीम को सूचित किया गया',
      'Our agricultural experts will review your image and contact you within 24 hours.':
          'हमारे कृषि विशेषज्ञ आपकी छवि की समीक्षा करेंगे और 24 घंटों के भीतर आपसे संपर्क करेंगे।',
      'AI Analysis Results': 'AI विश्लेषण परिणाम',
      'Powered by': 'द्वारा संचालित',
      'Plant': 'पौधा',
      'Expected Recovery': 'अपेक्षित पुनर्प्राप्ति',
      'Symptoms Observed': 'देखे गए लक्षण',
      'Treatment Recommendations': 'उपचार सिफारिशें',
      'Prevention Measures': 'रोकथाम के उपाय',
      'View Complete Analysis': 'पूर्ण विश्लेषण देखें',
      'AI-powered analysis. Consult agricultural experts for critical decisions.':
          'AI-संचालित विश्लेषण। महत्वपूर्ण निर्णयों के लिए कृषि विशेषज्ञों से परामर्श करें।',
      'Listen': 'सुनें',
      'Mild': 'हल्का',
      'Moderate': 'मध्यम',
      'Severe': 'गंभीर',
      'by': 'द्वारा',
      // Camera Capture Screen
      'AgroAi Pro works best with crops 😎':
          'AgroAi Pro फसलों के साथ सबसे अच्छा काम करता है 😎',
      'Fit the crop damage\nwithin the frame':
          'फ्रेम के भीतर\nफसल क्षति को फिट करें',
      '1. Get close to the crop and make sure to fit the crop damage within the frame.':
          '1. फसल के करीब जाएं और सुनिश्चित करें कि फ्रेम के भीतर फसल क्षति फिट हो।',
      '2. Make sure the camera is properly focused on the crop damage.':
          '2. सुनिश्चित करें कि कैमरा फसल क्षति पर ठीक से फोकस किया गया है।',
      "3. Make sure the crop is clearly visible and it's not too dark or bright.":
          '3. सुनिश्चित करें कि फसल स्पष्ट रूप से दिखाई दे रही है और यह बहुत अंधेरा या उज्ज्वल नहीं है।',
      // Diagnosis History Screen
      'Your diagnoses': 'आपके निदान',
      'Clear all': 'सभी हटाएं',
      'No diagnoses yet': 'अभी तक कोई निदान नहीं',
      'Capture a crop damage photo to get started':
          'शुरू करने के लिए फसल क्षति की तस्वीर लें',
      // iNaturalist Map Screen
      'Map: iNaturalist Observations': 'मैप: iNaturalist अवलोकन',
      'Markers are clustered by proximity. Zoom in to see individual observations.':
          'मार्कर निकटता के आधार पर समूहीकृत हैं। व्यक्तिगत अवलोकन देखने के लिए ज़ूम इन करें।',
      'observations': 'अवलोकन',
      'Observation': 'अवलोकन',
      // iNaturalist Nearby Screen
      'Nearby Species (iNaturalist)': 'नजदीकी प्रजातियाँ (iNaturalist)',
      'Pests only': 'केवल कीट',
      'Radius': 'त्रिज्या',
      'Show on Map': 'मैप पर दिखाएं',
      'View on iNaturalist': 'iNaturalist पर देखें',
      'Research Grade': 'शोध ग्रेड',
      'Needs ID': 'ID की जरूरत',
      'Casual': 'आकस्मिक',
      'Error': 'त्रुटि',
      'Map view': 'मैप दृश्य',
      'Open on iNaturalist': 'iNaturalist पर खोलें',
      'Unknown': 'अज्ञात',
      'Observed': 'अवलोकित',
      'km': 'किमी',
      // AI Chatbot Screen
      'AgroAI': 'AgroAI',
      'Chat History': 'चैट इतिहास',
      'Clear Chat History': 'चैट इतिहास साफ़ करें',
      'Are you sure you want to delete all your chat history? This action cannot be undone.':
          'क्या आप अपना सभी चैट इतिहास हटाना चाहते हैं? यह क्रिया पूर्ववत नहीं की जा सकती।',
      'Delete All': 'सभी हटाएं',
      'Chat history cleared': 'चैट इतिहास साफ़ हो गया',
      'No response to read': 'पढ़ने के लिए कोई प्रतिक्रिया नहीं',
      'Failed to read response': 'प्रतिक्रिया पढ़ने में विफल',
      'Unable to initialize voice input. Please check microphone permissions.':
          'वॉइस इनपुट प्रारंभ करने में असमर्थ। कृपया माइक्रोफ़ोन अनुमतियाँ जांचें।',
      'Select Image Source': 'छवि स्रोत चुनें',
      'Camera': 'कैमरा',
      'Gallery': 'गैलरी',
      'Failed to get response. Please try again.':
          'प्रतिक्रिया प्राप्त करने में विफल। कृपया पुनः प्रयास करें।',
      'Failed to analyze image. Please try again.':
          'छवि विश्लेषण में विफल। कृपया पुनः प्रयास करें।',
      'Get instant answers powered by Gemini AI':
          'Gemini AI द्वारा संचालित तुरंत उत्तर प्राप्त करें',
      'AgroAI is thinking...': 'AgroAI सोच रहा है...',
      'Try Again': 'पुनः प्रयास करें',
      'No chat history yet': 'अभी तक कोई चैट इतिहास नहीं',
      'Menu': 'मेनू',
      'New Chat': 'नई चैट',
      'AgroAI Search': 'AgroAI खोज',
      'Type your question...': 'अपना प्रश्न लिखें...',
      'Send': 'भेजें',
      'Voice Input': 'वॉइस इनपुट',
      'Stop Recording': 'रिकॉर्डिंग बंद करें',
      'Welcome to AgroAI': 'AgroAI में आपका स्वागत है',
      'Your AI farming assistant': 'आपका AI कृषि सहायक',
      'Smart Answers': 'स्मार्ट उत्तर',
      'Get expert farming advice instantly':
          'तुरंत विशेषज्ञ कृषि सलाह प्राप्त करें',
      'Voice Assistant': 'वॉइस असिस्टेंट',
      'Speak naturally, get answers':
          'स्वाभाविक रूप से बोलें, उत्तर प्राप्त करें',
      'Image Analysis': 'छवि विश्लेषण',
      'Upload photos for AI diagnosis': 'AI निदान के लिए फ़ोटो अपलोड करें',
      'Real-Time Data': 'रीयल-टाइम डेटा',
      'Live weather, prices, and market info':
          'लाइव मौसम, कीमतें और बाजार जानकारी',
      'Sign Out': 'साइन आउट',
      'Suggested Prompts': 'सुझाए गए संकेत',
      'What crop should I plant this season?':
          'इस मौसम में मुझे कौन सी फसल लगानी चाहिए?',
      '🌾 Best fertilizers for rice?': '🌾 चावल के लिए सर्वोत्तम उर्वरक?',
      '☀️ How to protect crops from heat?':
          '☀️ गर्मी से फसलों की रक्षा कैसे करें?',
      '🐛 Common pests in my area?': '🐛 मेरे क्षेत्र में सामान्य कीट?',
      '💰 Current market prices?': '💰 वर्तमान बाजार मूल्य?',
      '🚜 Modern farming techniques?': '🚜 आधुनिक कृषि तकनीक?',
      'Read Aloud': 'जोर से पढ़ें',
      'Stop Reading': 'पढ़ना बंद करें',
      'Copy': 'कॉपी करें',
      'Copied to clipboard': 'क्लिपबोर्ड पर कॉपी किया गया',
      'Product Details': 'उत्पाद विवरण',
      'Loading product information...': 'उत्पाद जानकारी लोड हो रही है...',
      'View More': 'और देखें',
      'Search Google': 'Google खोजें',
      'Could not fetch product details': 'उत्पाद विवरण प्राप्त नहीं हो सका',
      'Conversation ended. Voice mode stopped.':
          'बातचीत समाप्त हुई। वॉइस मोड बंद हो गया।',
      'Analyzing image...': 'छवि का विश्लेषण किया जा रहा है...',
      '📸 Image Analysis': '📸 छवि विश्लेषण',
      // Voice Assistant Screen
      'Retry': 'पुनः प्रयास करें',
      'Initializing voice services...': 'वॉइस सेवाएं प्रारंभ हो रही हैं...',
      'Failed to initialize voice services':
          'वॉइस सेवाएं प्रारंभ करने में विफल',
      '🌾 Crop Advisory': '🌾 फसल सलाह',
      '🛒 Agricultural Stores': '🛒 कृषि भंडार',
      '☀️ Weather Intelligence': '☀️ मौसम जानकारी',
      '📊 Market Prices': '📊 बाजार मूल्य',
      '💰 Finance & Insurance': '💰 वित्त और बीमा',
      '🎓 Govt Schemes': '🎓 सरकारी योजनाएं',
      // AI Response Widgets
      'Current Location': 'वर्तमान स्थान',
      'Clear Sky': 'साफ आकाश',
      'Humidity': 'नमी',
      'Wind': 'हवा',
      'Rain': 'बारिश',
      'Crop Information': 'फसल जानकारी',
      'Best Season': 'सर्वोत्तम मौसम',
      'Soil Type': 'मिट्टी का प्रकार',
      'Growth Duration': 'वृद्धि अवधि',
      'Pest/Disease Alert': 'कीट/रोग चेतावनी',
      'Plant Disease': 'पौधे का रोग',
      'Pest Attack': 'कीट हमला',
      'Prevention': 'रोकथाम',
      'Action Steps': 'कार्यवाही के कदम',
      'Cost Information': 'लागत जानकारी',
      'Item': 'वस्तु',
      'Available products & prices': 'उपलब्ध उत्पाद और कीमतें',
      'Product': 'उत्पाद',
      'Contact for price': 'कीमत के लिए संपर्क करें',
      'Price on request': 'अनुरोध पर कीमत',
      'Tap products for more details': 'अधिक जानकारी के लिए उत्पाद पर टैप करें',
      'Nearby': 'नजदीक',
      'Finding locations near you...': 'आपके नजदीक स्थान ढूंढ रहे हैं...',
      'Popular locations': 'लोकप्रिय स्थान',
      'View Map': 'मैप देखें',
      'Get Directions': 'दिशानिर्देश प्राप्त करें',
      'Using your location to find nearest':
          'निकटतम खोजने के लिए आपका स्थान उपयोग कर रहे हैं',
      'AI Response': 'AI प्रतिक्रिया',
      'more products available': 'और उत्पाद उपलब्ध',
      'In Stock': 'स्टॉक में',
      'Out of Stock': 'स्टॉक में नहीं',
      // Interactive Chat Panel
      'AgroAI Assistant': 'AgroAI सहायक',
      'English': 'अंग्रेज़ी',
      // User Profiles Screen
      'My profile': 'मेरी प्रोफ़ाइल',
      'Give Feedback': 'प्रतिक्रिया दें',
      'Recommend AgroAI Pro': 'AgroAI Pro की सिफारिश करें',
      'Contact & Social': 'संपर्क और सोशल',
      'Thanks': 'धन्यवाद',
      'Thanks to our community and contributors!':
          'हमारे समुदाय और योगदानकर्ताओं को धन्यवाद!',
      'Legal Notices': 'कानूनी नोटिस',
      'Address.': 'पता',
      'Edit profile': 'प्रोफ़ाइल संपादित करें',
      'Enter your name': 'अपना नाम दर्ज करें',
      'Describe yourself to others': 'दूसरों को अपने बारे में बताएं',
      'Language & Country': 'भाषा और देश',
      'Select app language': 'ऐप भाषा चुनें',
      'Where are you located?': 'आप कहाँ स्थित हैं?',
      'Use my location': 'मेरे स्थान का उपयोग करें',
      'Detect again': 'फिर से पता लगाएं',
      'Taluka (optional)': 'तालुका (वैकल्पिक)',
      'Enter a valid 6-digit PIN code': 'मान्य 6-अंकीय पिन कोड दर्ज करें',
      'Your Community languages': 'आपकी सामुदायिक भाषाएँ',
      'Error saving to cloud:': 'क्लाउड में सहेजने में त्रुटि:',
      'Unable to fetch location:': 'स्थान प्राप्त करने में असमर्थ:',
      '📍 Location detected via': '📍 स्थान का पता लगाया गया',
      'GPS:': 'जीपीएस:',
      'Primary location for weather & nearby stores':
          'मौसम और निकटवर्ती दुकानों के लिए प्राथमिक स्थान',
      // Detailed Weather Screen
      'Detailed Weather': 'विस्तृत मौसम',
      'Detailed Weather Screen': 'विस्तृत मौसम स्क्रीन',
      'This screen will show comprehensive weather information including forecasts, spraying conditions, and detailed analytics.':
          'यह स्क्रीन पूर्वानुमान, छिड़काव की स्थिति और विस्तृत विश्लेषण सहित व्यापक मौसम जानकारी दिखाएगी।',
      'Temperature: 27°C': 'तापमान: 27°C',
      'Humidity: 65%': 'आर्द्रता: 65%',
      'Wind: 12 km/h': 'हवा: 12 किमी/घंटा',
      'Condition: Partly Cloudy': 'स्थिति: आंशिक बादल',
      // Weather Demo App
      'AgroAI Pro - Weather Demo': 'AgroAI Pro - मौसम डेमो',
      'Weather & Spraying Conditions': 'मौसम और छिड़काव की स्थिति',
      'Enhanced feature following Plantix app patterns':
          'Plantix ऐप पैटर्न के बाद बेहतर सुविधा',
      'Open Weather Details': 'मौसम विवरण खोलें',
      'View Feature Demo': 'सुविधा डेमो देखें',
      // Weather Feature Demo
      'Weather Features Demo': 'मौसम सुविधाएं डेमो',
      'Real-time temp + min/max': 'वास्तविक समय तापमान + न्यूनतम/अधिकतम',
      'Levels': 'स्तर',
      'Optimal humidity tracking': 'इष्टतम नमी ट्रैकिंग',
      'Speed & Dir': 'गति और दिशा',
      'For spraying & irrigation': 'छिड़काव और सिंचाई के लिए',
      'Sun exposure levels': 'सूर्य के संपर्क स्तर',
      'AI-based recommendations': 'AI-आधारित सिफारिशें',
      '7-Day': '7-दिन',
      'Extended weekly outlook': 'विस्तारित साप्ताहिक दृष्टिकोण',
      'feature coming soon!': 'सुविधा जल्द आ रही है!',
      // Weather Intelligence Screen - Hindi translations
      'Pressure': 'दबाव',
      'Cloud Cover': 'बादल आवरण',
      'Air Quality': 'हवा की गुणवत्ता',
      'AQI': 'AQI',
      "Today's Hourly": "आज की घंटेवार",
      'Set Alert': 'अलर्ट सेट करें',
      'Soil & Crop Live Insights': 'मिट्टी और फसल लाइव जानकारी',
      'Location unavailable:': 'स्थान उपलब्ध नहीं:',
      'unknown error': 'अज्ञात त्रुटि',
      'Today': 'आज',
      'Tomorrow': 'कल',
      '0% rain': '0% बारिश',
      '10% rain': '10% बारिश',
      '85% rain': '85% बारिश',
      '45% rain': '45% बारिश',
      '20% rain': '20% बारिश',
      '5% rain': '5% बारिश',
      'Perfect for irrigation and field work':
          'सिंचाई और खेती के काम के लिए बिल्कुल सही',
      'Good day for planting activities': 'रोपण गतिविधियों के लिए अच्छा दिन',
      'Avoid outdoor farming activities': 'बाहरी खेती गतिविधियों से बचें',
      'Light work possible, monitor soil drainage':
          'हल्का काम संभव है, मिट्टी की जल निकासी की निगरानी करें',
      'Resume normal farming activities':
          'सामान्य खेती गतिविधियाँ फिर से शुरू करें',
      'Excellent for harvesting and spraying':
          'कटाई और छिड़काव के लिए उत्कृष्ट',
      'Perfect weather for all farm activities':
          'सभी खेती गतिविधियों के लिए बेहतरीन मौसम',
      'Farm Advisory': 'खेत सलाह',
      'Irrigation Recommendation': 'सिंचाई सिफारिश',
      'high': 'उच्च',
      'medium': 'मध्यम',
      'urgent': 'जरूरी',
      'High evaporation expected. Increase irrigation frequency by 20% for the next 3 days.':
          'उच्च वाष्पीकरण की उम्मीद है। अगले 3 दिनों के लिए सिंचाई की आवृत्ति 20% बढ़ाएं।',
      'Early morning (5-7 AM) and evening (6-8 PM)':
          'सुबह (5-7 AM) और शाम (6-8 PM)',
      'Pesticide Spraying Alert': 'कीटनाशक छिड़काव अलर्ट',
      'Low wind conditions ideal for spraying tomorrow morning. Wind speed: 6 km/h':
          'कम हवा की स्थिति कल सुबह छिड़काव के लिए आदर्श। हवा की गति: 6 km/h',
      'Tomorrow 6-9 AM': 'कल सुबह 6-9 बजे',
      'Optimal Planting Window': 'इष्टतम रोपण समय',
      'Soil moisture and temperature perfect for sowing kharif crops in next 2 days.':
          'अगले 2 दिनों में खरीफ फसलों की बुवाई के लिए मिट्टी की नमी और तापमान बिल्कुल सही है।',
      'Next 48 hours': 'अगले 48 घंटे',
      'Heavy Rain Warning': 'भारी बारिश की चेतावनी',
      'Heavy rainfall (85mm) expected Wednesday. Ensure proper drainage and protect crops.':
          'बुधवार को भारी बारिश (85mm) की उम्मीद है। उचित जल निकासी सुनिश्चित करें और फसलों की रक्षा करें।',
      'Wednesday 12-6 PM': 'बुधवार 12-6 PM',
      'Sugarcane': 'गन्ना',
      'Transplanting': 'प्रत्यारोपण',
      'Flowering': 'फूल आना',
      'Grand Growth': 'बड़ी वृद्धि',
      'Fruiting': 'फल लगना',
      'Favorable': 'अनुकूल',
      'Caution': 'सावधानी',
      'Excellent': 'उत्कृष्ट',
      'Warning': 'चेतावनी',
      'Maintain 2-3 cm water level. Current weather ideal for transplanting.':
          '2-3 cm पानी का स्तर बनाए रखें। वर्तमान मौसम प्रत्यारोपण के लिए आदर्श है।',
      'Continue transplanting over next 3 days':
          'अगले 3 दिनों में प्रत्यारोपण जारी रखें',
      'Reduce irrigation frequency due to high humidity. Monitor for bollworm.':
          'उच्च नमी के कारण सिंचाई की आवृत्ति कम करें। गुलाबी सुंडी की निगरानी करें।',
      'Apply organic pest control if needed':
          'यदि आवश्यक हो तो जैविक कीट नियंत्रण लागू करें',
      'Increase irrigation due to high temperature. Perfect growing conditions.':
          'उच्च तापमान के कारण सिंचाई बढ़ाएं। बेहतरीन उगाने की स्थिति।',
      'Apply fertilizer after irrigation': 'सिंचाई के बाद उर्वरक डालें',
      'Protect from rain on Wednesday. Ensure staking is secure.':
          'बुधवार को बारिश से बचाएं। सुनिश्चित करें कि सहारा सुरक्षित है।',
      'Cover plants before rain': 'बारिश से पहले पौधों को ढकें',
      'Growth Stage:': 'वृद्धि चरण:',
      'Weather Guidance': 'मौसम मार्गदर्शन',
      'Recommended Action': 'अनुशंसित कार्रवाई',
      'Confidence:': 'विश्वास:',
      'Pre-Monsoon': 'पूर्व-मानसून',
      'Upcoming Season: Monsoon (Kharif)': 'आगामी मौसम: मानसून (खरीफ)',
      'Millet': 'बाजरा',
      'Highly Recommended Plants': 'अत्यधिक अनुशंसित पौधे',
      'Vegetable': 'सब्जी',
      'Legume': 'दलहन',
      'Perfect temperature (25-30°C) and moderate humidity for growth':
          'वृद्धि के लिए बेहतरीन तापमान (25-30°C) और मध्यम नमी',
      'Immediate planting recommended': 'तुरंत रोपण की सिफारिश',
      '90-120 days': '90-120 दिन',
      '300-500 quintals/hectare': '300-500 क्विंटल/हेक्टेयर',
      '₹15-25/kg': '₹15-25/kg',
      'Plant in well-drained soil': 'अच्छी जल निकासी वाली मिट्टी में रोपें',
      'Provide support for climbing': 'चढ़ने के लिए सहारा प्रदान करें',
      'Regular watering in morning': 'सुबह नियमित पानी दें',
      'Protect from heavy rain': 'भारी बारिश से बचाएं',
      'Start Growing': 'उगाना शुरू करें',
      'Current humidity (72%) and temperature ideal for capsicum cultivation':
          'वर्तमान नमी (72%) और तापमान शिमला मिर्च की खेती के लिए आदर्श है',
      'Next 2 weeks optimal': 'अगले 2 सप्ताह इष्टतम',
      '100-130 days': '100-130 दिन',
      'Medium-High': 'मध्यम-उच्च',
      '200-400 quintals/hectare': '200-400 क्विंटल/हेक्टेयर',
      '₹30-50/kg': '₹30-50/kg',
      'Requires consistent moisture': 'लगातार नमी की आवश्यकता है',
      'Shade during extreme heat': 'अत्यधिक गर्मी में छाया',
      'Good for greenhouse cultivation': 'ग्रीनहाउस खेती के लिए अच्छा',
      'Regular fertilization needed': 'नियमित उर्वरक की आवश्यकता',
      'Excellent growing conditions with upcoming rain forecast':
          'आगामी बारिश के पूर्वानुमान के साथ बेहतरीन उगाने की स्थिति',
      'Plant before heavy rain (2 day)': 'भारी बारिश से पहले रोपें (2 दिन)',
      '60-80 days': '60-80 दिन',
      'Low-Medium': 'कम-मध्यम',
      '80-120 quintals/hectare': '80-120 क्विंटल/हेक्टेयर',
      '₹20-35/kg': '₹20-35/kg',
      'Fast growing crop': 'तेजी से बढ़ने वाली फसल',
      'Nitrogen-fixing benefits soil': 'नाइट्रोजन-फिक्सिंग से मिट्टी को लाभ',
      'Good companion crop': 'अच्छी साथी फसल',
      'Harvest before full maturity': 'पूर्ण परिपक्वता से पहले कटाई करें',
      'Suitable Plants': 'उपयुक्त पौधे',
      'Cucumber': 'खीरा',
      'Good conditions but monitor for high humidity diseases':
          'अच्छी स्थिति लेकिन उच्च नमी वाली बीमारियों की निगरानी करें',
      'Suitable with precautions': 'सावधानियों के साथ उपयुक्त',
      '50-70 days': '50-70 दिन',
      '150-300 quintals/hectare': '150-300 क्विंटल/हेक्टेयर',
      '₹10-20/kg': '₹10-20/kg',
      'Ensure good drainage': 'अच्छी जल निकासी सुनिश्चित करें',
      'Mulching recommended': 'मल्चिंग की सिफारिश',
      'Monitor for mildew': 'फफूंदी की निगरानी करें',
      'Harvest regularly for continuous production':
          'निरंतर उत्पादन के लिए नियमित रूप से कटाई करें',
      'Consider Growing': 'उगाने पर विचार करें',
      'Okra': 'भिंडी',
      'Heat tolerant, suitable for current conditions':
          'गर्मी सहनशील, वर्तमान स्थितियों के लिए उपयुक्त',
      'Good time to plant': 'रोपने का अच्छा समय',
      '50-60 days': '50-60 दिन',
      '100-150 quintals/hectare': '100-150 क्विंटल/हेक्टेयर',
      '₹15-30/kg': '₹15-30/kg',
      'Drought tolerant crop': 'सूखा सहिष्णु फसल',
      'Regular harvesting extends season': 'नियमित कटाई मौसम बढ़ाती है',
      'Choose warm climate variety': 'गर्म जलवायु की किस्म चुनें',
      'Minimal pest problems': 'न्यूनतम कीट समस्याएं',
      'Spinach': 'पालक',
      'Leafy Green': 'पत्तेदार हरा',
      'Cool weather preferred, current conditions acceptable':
          'ठंडा मौसम पसंदीदा, वर्तमान स्थितियां स्वीकार्य',
      'Plant in shaded areas': 'छायादार क्षेत्रों में रोपें',
      '30-45 days': '30-45 दिन',
      '50-80 quintals/hectare': '50-80 क्विंटल/हेक्टेयर',
      '₹12-25/kg': '₹12-25/kg',
      'Prefers partial shade': 'आंशिक छाया पसंद करता है',
      'Protect from afternoon heat': 'दोपहर की गर्मी से बचाएं',
      'Regular soil moisture': 'नियमित मिट्टी की नमी',
      'Cool season crop': 'ठंडी मौसम की फसल',
      'Not Recommended Now': 'अभी अनुशंसित नहीं',
      'Cauliflower': 'फूलगोभी',
      'Too warm for optimal growth, wait for cooler weather':
          'इष्टतम वृद्धि के लिए बहुत गर्म, ठंडे मौसम का इंतजार करें',
      'Wait 2-3 months': '2-3 महीने प्रतीक्षा करें',
      'Plan after monsoon': 'मानसून के बाद योजना बनाएं',
      'Consider greenhouse': 'ग्रीनहाउस पर विचार करें',
      'Wait for Better Weather': 'बेहतर मौसम का इंतजार करें',
      'Cabbage': 'बंदगोभी',
      'Prefers cooler temperatures, current weather too warm':
          'ठंडे तापमान को पसंद करता है, वर्तमान मौसम बहुत गर्म है',
      'October-November better': 'अक्टूबर-नवंबर बेहतर',
      'Wait for winter season': 'सर्दियों के मौसम का इंतजार करें',
      'Try heat-tolerant varieties': 'गर्मी सहिष्णु किस्मों का प्रयास करें',
      'Carrot': 'गाजर',
      'Root Vegetable': 'जड़ वाली सब्जी',
      'High soil temperature affects root development':
          'उच्च मिट्टी तापमान जड़ विकास को प्रभावित करता है',
      'Post-monsoon recommended': 'मानसून के बाद अनुशंसित',
      'Plant in raised beds': 'उठी हुई क्यारियों में रोपें',
      'Avoid extreme heat': 'अत्यधिक गर्मी से बचें',
      'Wait for cooler weather': 'ठंडे मौसम का इंतजार करें',
      'Why Now?': 'अभी क्यों?',
      'Harvest': 'कटाई',
      'Profit': 'लाभ',
      'Market Price': 'बाजार मूल्य',
      'Growing Tips:': 'उगाने के टिप्स:',
      // Weather Intelligence Screen - Hindi translations
      'Refresh Weather': 'मौसम रीफ्रेश करें',
      'Using real-time GPS location': 'वास्तविक समय GPS स्थान का उपयोग',
      'Using saved location': 'सहेजे गए स्थान का उपयोग',
      'Farm Guide': 'खेती गाइड',
      'Error:': 'त्रुटि:',
      'Weather Details': 'मौसम विवरण',
      "Today's Hourly Forecast": "आज का घंटेवार पूर्वानुमान",
      'Now': 'अभी',
      'Farm Guidance': 'खेती मार्गदर्शन',
      'Location Info': 'स्थान जानकारी',
      'Using Real-Time GPS': 'वास्तविक समय GPS का उपयोग',
      'Using Saved Location': 'सहेजे गए स्थान का उपयोग',
      'Location': 'स्थान',
      'Latitude': 'अक्षांश',
      'Longitude': 'देशांतर',
      'Enable GPS for accurate weather at your current location':
          'अपने वर्तमान स्थान पर सटीक मौसम के लिए GPS सक्षम करें',
      'Use GPS': 'GPS उपयोग करें',
      'Updated:': 'अपडेट किया:',
      'Thundery outbreaks': 'गरजदार तूफान',
      'Thunderstorm': 'आंधी तूफान',
      'Patchy rain': 'असमान बारिश',
      'Light rain': 'हल्की बारिश',
      'Moderate rain': 'मध्यम बारिश',
      'Heavy rain': 'भारी बारिश',
      'Freezing rain': 'जमने वाली बारिश',
      'Rain showers': 'बौछारें',
      'Drizzle': 'बूंदाबांदी',
      'Snow': 'बर्फ',
      'Snow showers': 'बर्फ की बौछारें',
      'Sleet': 'ओले',
      'Mist': 'धुंध',
      'Fog': 'कोहरा',
      'Partly cloudy': 'आंशिक बादल',
      'Cloudy': 'बादल',
      'Overcast': 'घटाटोप',
      'Sunny': 'धूप',
      'Heavy Rain': 'भारी बारिश',
      'Moderate Rain': 'मध्यम बारिश',
      'Light Rain': 'हल्की बारिश',
      'Clear Night': 'साफ रात',
      'Welcome to': 'स्वागत है',
      'Profile setup': 'प्रोफाइल सेटअप',
      'Your name': 'आपका नाम',
      'App language': 'ऐप भाषा',
      'Country': 'देश',
      'Village / Taluka': 'गांव / तालुका',
      'Enter your village or taluka name':
          'अपने गांव या तालुका का नाम दर्ज करें',
      'Community languages': 'समुदाय भाषाएं',
      'Required': 'आवश्यक',
      'Location filled from GPS': 'GPS से स्थान भर दिया गया',
      'Unable to fetch location': 'स्थान प्राप्त करने में असमर्थ',
      'New conversation': 'नई बातचीत',
      'Image selected for analysis': 'विश्लेषण के लिए छवि चयनित',
      'Take photo': 'फ़ोटो लें',
      'Choose from gallery': 'गैलरी से चुनें',
      'Add a question about the image...': 'छवि के बारे में प्रश्न जोड़ें...',
      'Ask about crops, diseases, weather...':
          'फसलों, रोगों, मौसम के बारे में पूछें...',
      'Voice input': 'वॉइस इनपुट',
      'Image attached': 'छवि संलग्न',
      'Voice service not available': 'वॉइस सेवा उपलब्ध नहीं',
      'Error picking image': 'छवि चयन में त्रुटि',
      'Image analysis request': 'छवि विश्लेषण अनुरोध',

      // Voice Assistant Overlay
      'Agro AI': 'कृषि AI',
      'Listening...': 'सुन रहा है...',
      'Processing...': 'प्रक्रिया कर रहा है...',
      '🌾 Ask me anything about farming':
          '🌾 मुझसे खेती के बारे में कुछ भी पूछें',
      '💧 "How much water for rice crops?"':
          '💧 "चावल की फसलों के लिए कितना पानी?"',
      '🐛 "How to control pests naturally?"':
          '🐛 "कीटों को प्राकृतिक रूप से कैसे नियंत्रित करें?"',
      '🌱 "Best fertilizer for wheat?"': '🌱 "गेहूं के लिए सबसे अच्छा उर्वरक?"',
      '☀️ "When to plant monsoon crops?"': '☀️ "मानसून की फसलें कब लगाएं?"',

      // Ask Community Screen
      'Ask Community': 'समुदाय से पूछें',
      'Post to Community': 'समुदाय में पोस्ट करें',
      'Select Community Group': 'समुदाय समूह चुनें',
      'Agricultural Advice 🌱': 'कृषि सलाह 🌱',
      'Pest Control 🐛': 'कीट नियंत्रण 🐛',
      'Weather Updates 🌦️': 'मौसम अपडेट 🌦️',
      'Market Prices 💰': 'बाजार मूल्य 💰',
      'Your Question': 'आपका प्रश्न',
      'Describe your farming problem or question...\n\nExample:\n• My tomato plants have yellow leaves, what should I do?\n• Which fertilizer is best for rice cultivation?\n• How to control pests naturally?':
          'अपनी खेती की समस्या या प्रश्न का वर्णन करें...\n\nउदाहरण:\n• मेरे टमाटर के पौधों की पत्तियां पीली हो रही हैं, मुझे क्या करना चाहिए?\n• धान की खेती के लिए कौन सा उर्वरक सबसे अच्छा है?\n• कीटों को प्राकृतिक रूप से कैसे नियंत्रित करें?',
      'Add Photo (Optional)': 'फ़ोटो जोड़ें (वैकल्पिक)',
      'Add Photo of Your Crop/Problem': 'अपनी फसल/समस्या की फ़ोटो जोड़ें',
      'Change Photo': 'फ़ोटो बदलें',
      'Posting...': 'पोस्ट कर रहे हैं...',
      '💡 Tip: Add a clear photo for better responses':
          '💡 सुझाव: बेहतर प्रतिक्रिया के लिए स्पष्ट फ़ोटो जोड़ें',
      'Ask your farming questions here. The community and AgroAI will help you!':
          'यहां अपने खेती के प्रश्न पूछें। समुदाय और AgroAI आपकी मदद करेंगे!',
      'Please write a question or select an image':
          'कृपया एक प्रश्न लिखें या छवि चुनें',
      '✅ Question posted successfully!\n💡 AgroAI will respond in 5 min if no one replies':
          '✅ प्रश्न सफलतापूर्वक पोस्ट किया गया!\n💡 यदि कोई जवाब नहीं देता है तो AgroAI 5 मिनट में जवाब देगा',
      'View': 'देखें',
      'Sorry, I encountered an error. Please try asking again or wait for community members to respond.':
          'क्षमा करें, मुझे एक त्रुटि का सामना करना पड़ा। कृपया फिर से पूछने का प्रयास करें या समुदाय के सदस्यों की प्रतिक्रिया की प्रतीक्षा करें।',

      // Community Groups Screen
      'Community Groups': 'समुदाय समूह',
      'Ask the Community': 'समुदाय से पूछें',
      'Tap to start chatting': 'चैट शुरू करने के लिए टैप करें',
      'No messages yet': 'अभी तक कोई संदेश नहीं',
      'Yesterday': 'कल',
      'm ago': 'मिनट पहले',
      'h ago': 'घंटे पहले',
      'd ago': 'दिन पहले',
      'members': 'सदस्य',
      'Pest Control Experts 🐛': 'कीट नियंत्रण विशेषज्ञ 🐛',

      // Chat Screen
      'How it Works': 'यह कैसे काम करता है',
      'Type a message': 'एक संदेश लिखें',
      'Photo attached': 'फ़ोटो संलग्न',
      'Be the first to start the conversation!':
          'बातचीत शुरू करने वाले पहले व्यक्ति बनें!',
      'Uploading image...': 'छवि अपलोड हो रही है...',
      '✓ Image uploaded successfully!': '✓ छवि सफलतापूर्वक अपलोड हुई!',
      '🤖 AI is thinking...': '🤖 AI सोच रहा है...',
      'Type a question first, then tap AI button':
          'पहले एक प्रश्न लिखें, फिर AI बटन टैप करें',
      'Ask AI for help': 'AI से मदद मांगें',
      'AI Auto-Response: ON': 'AI स्वचालित प्रतिक्रिया: चालू',
      'AI Auto-Response: OFF': 'AI स्वचालित प्रतिक्रिया: बंद',
      '🤖 AI will respond if no one replies within 5 minutes':
          '🤖 यदि 5 मिनट में कोई जवाब नहीं देता है तो AI जवाब देगा',
      '❌ AI auto-responses disabled': '❌ AI स्वचालित प्रतिक्रियाएं अक्षम',
      'AI auto-responses are disabled': 'AI स्वचालित प्रतिक्रियाएं अक्षम हैं',
      '✓ Message sent!': '✓ संदेश भेजा गया!',
      'AgroAI Assistant ✨': 'AgroAI सहायक ✨',

      // How it Works Dialog
      'How Community Chat Works': 'सामुदायिक चैट कैसे काम करती है',
      'Got it!': 'समझ गया!',
      '💬 Real-time Messaging': '💬 रियल-टाइम संदेश',
      'All messages are synced in real-time with other farmers. You can share text, images, and get instant responses from the community.':
          'सभी संदेश अन्य किसानों के साथ रियल-टाइम में सिंक होते हैं। आप टेक्स्ट, छवियां साझा कर सकते हैं और समुदाय से तत्काल प्रतिक्रियाएं प्राप्त कर सकते हैं।',
      '🤖 AI Assistant': '🤖 AI सहायक',
      'AgroAI automatically responds if no one replies within 30 seconds. You can also manually ask AI by tapping the 🧠 button.':
          'यदि 30 सेकंड में कोई जवाब नहीं देता है तो AgroAI स्वचालित रूप से जवाब देता है। आप 🧠 बटन टैप करके मैन्युअल रूप से भी AI से पूछ सकते हैं।',
      '🌍 Language Support': '🌍 भाषा समर्थन',
      'AI responds in your selected language':
          'AI आपकी चयनित भाषा में जवाब देता है',
      'Set your language in Profile > Language Preferences.':
          'प्रोफ़ाइल > भाषा प्राथमिकताओं में अपनी भाषा सेट करें।',
      '🔔 AI Auto-Response Toggle': '🔔 AI स्वचालित-प्रतिक्रिया टॉगल',
      'Use the robot icon (🤖) in the top bar to enable/disable automatic AI responses. When disabled, AI only responds when you tap the 🧠 button.':
          'स्वचालित AI प्रतिक्रियाओं को सक्षम/अक्षम करने के लिए शीर्ष बार में रोबोट आइकन (🤖) का उपयोग करें। जब अक्षम हो, तो AI केवल तब जवाब देता है जब आप 🧠 बटन टैप करते हैं।',
      '📷 Image Sharing': '📷 छवि साझाकरण',
      'Tap the image icon to share photos of crops, pests, or diseases. AI can analyze images and provide advice.':
          'फसलों, कीटों या बीमारियों की तस्वीरें साझा करने के लिए छवि आइकन टैप करें। AI छवियों का विश्लेषण कर सकता है और सलाह दे सकता है।',
      '🗑️ Chat History': '🗑️ चैट इतिहास',
      'Messages older than 7 days are automatically deleted to keep chats relevant and storage-efficient.':
          'चैट को प्रासंगिक और स्टोरेज-कुशल रखने के लिए 7 दिन से पुराने संदेश स्वचालित रूप से हटा दिए जाते हैं।',

      // Clear History Dialog
      'Clear Chat History?': 'चैट इतिहास साफ़ करें?',
      'This will permanently delete all messages in this group. This action cannot be undone.\n\nNote: This only clears messages, not the group itself.':
          'यह इस समूह के सभी संदेशों को स्थायी रूप से हटा देगा। इस क्रिया को पूर्ववत नहीं किया जा सकता।\n\nनोट: यह केवल संदेशों को साफ़ करता है, समूह को नहीं।',
      'Clear History': 'इतिहास साफ़ करें',
      'Clearing chat history...': 'चैट इतिहास साफ़ हो रहा है...',
      '✓ Cleared': '✓ साफ़ किया गया',
      'Error clearing history': 'इतिहास साफ़ करने में त्रुटि',

      // Crop Health Screen - Hindi
      'Crop Health (NDVI/LAI/Chl)': 'फसल स्वास्थ्य (NDVI/LAI/Chl)',
      'No data': 'कोई डेटा नहीं',
      'Loading crop health data...': 'फसल स्वास्थ्य डेटा लोड हो रहा है...',
      'NDVI': 'NDVI',
      'LAI (proxy)': 'LAI (प्रॉक्सी)',
      'Chlorophyll idx (proxy)': 'क्लोरोफिल सूचकांक (प्रॉक्सी)',
      'Vegetation Index': 'वनस्पति सूचकांक',
      'Leaf Area Index': 'पत्ती क्षेत्र सूचकांक',
      'Chlorophyll Content': 'क्लोरोफिल सामग्री',
      'See relevant information on': 'पर प्रासंगिक जानकारी देखें',
      'Sowing Date': 'बुवाई की तारीख',
      'By Task': 'कार्य द्वारा',
      'By Stage': 'चरण द्वारा',
      'Plant Selection': 'पौधे का चयन',
      'Planting': 'रोपण',
      'Plant Training': 'पौधे का प्रशिक्षण',
      'Monitoring': 'निगरानी',
      'Site Selection': 'स्थल चयन',
      'Field Preparation': 'खेत की तैयारी',
      'Weeding': 'निराई',
      'Fertilization Organic': 'जैविक उर्वरक',
      'Fertilization Chemical': 'रासायनिक उर्वरक',
      'Preventive Measure': 'निवारक उपाय',
      'Plant Protection Chemical': 'रासायनिक पौधा संरक्षण',
      'Plant Protection Organic': 'जैविक पौधा संरक्षण',
      'Harvesting': 'कटाई',
      'Post Harvest': 'कटाई के बाद',
      '🤖 AI is creating your cultivation plan...':
          '🤖 AI आपकी खेती योजना बना रहा है...',
      'Generating stage-by-stage tasks for':
          'के लिए चरण-दर-चरण कार्य तैयार किए जा रहे हैं',
      'Cultivation Plan': 'खेती योजना',
      'Regenerate Plan': 'योजना पुनर्जनित करें',
      'Overall Progress': 'समग्र प्रगति',
      'Complete': 'पूर्ण',
      'Completed on': 'को पूर्ण किया गया',
      'Tasks:': 'कार्य:',
      'Generate Your Cultivation Plan': 'अपनी खेती योजना बनाएं',
      'AI will create a personalized stage-by-stage checklist for':
          'AI आपके लिए व्यक्तिगत चरण-दर-चरण चेकलिस्ट बनाएगा',
      'cultivation based on your sowing date.':
          'आपकी बुवाई तिथि के आधार पर खेती।',
      'Choose the date your sowing was done or\\nplanned.':
          'वह तारीख चुनें जब आपकी बुवाई की गई थी या\\nयोजनाबद्ध है।',
      'Add sowing date to start': 'शुरू करने के लिए बुवाई की तारीख जोड़ें',
      '✓ Stage marked as complete!': '✓ चरण पूर्ण के रूप में चिह्नित!',
      'Stage marked as incomplete': 'चरण अपूर्ण के रूप में चिह्नित',
      'For': 'के लिए',
      'Cultivation': 'खेती',
      'Read aloud': 'जोर से पढ़ें',
      '🤖 AI is generating detailed information...':
          '🤖 AI विस्तृत जानकारी उत्पन्न कर रहा है...',
      'This may take 10-15 seconds': 'इसमें 10-15 सेकंड लग सकते हैं',
      'AI-Generated Expert Advice': 'AI-उत्पन्न विशेषज्ञ सलाह',
      'This information is AI-generated. Always consult with local agricultural experts for best results.':
          'यह जानकारी AI-उत्पन्न है। सर्वोत्तम परिणामों के लिए हमेशा स्थानीय कृषि विशेषज्ञों से परामर्श करें।',
      // Fertilizer Calculator - Hindi
      'Fertilizer Calculator': 'उर्वरक कैलकुलेटर',
      'Nutrient quantities': 'पोषक तत्वों की मात्रा',
      'Reset': 'रीसेट',
      'Save': 'सहेजें',
      'Edit': 'संपादित करें',
      'Based on your field size and crop, we\'ve selected a nutrient ratio for you':
          'आपके खेत के आकार और फसल के आधार पर, हमने आपके लिए एक पोषक तत्व अनुपात चुना है',
      'Unit': 'इकाई',
      'Plot size': 'भूखंड का आकार',
      'Sizes smaller than one unit are expressed as 0. Example: half acre = 0.5':
          'एक इकाई से छोटे आकार को 0 के रूप में व्यक्त किया जाता है। उदाहरण: आधा एकड़ = 0.5',
      'The amount of nutrients is based on your field size and assumes no existing nutrients. If you\'ve tested your field and found nutrient levels, please adjust the recommended amount accordingly':
          'पोषक तत्वों की मात्रा आपके खेत के आकार पर आधारित है और मानती है कि कोई मौजूदा पोषक तत्व नहीं हैं। यदि आपने अपने खेत का परीक्षण किया है और पोषक तत्व स्तर पाए हैं, तो कृपया अनुशंसित मात्रा को तदनुसार समायोजित करें',
      'Choose your crop': 'अपनी फसल चुनें',
      'Search crops': 'फसलें खोजें',
      'Your crops': 'आपकी फसलें',
      'Select your crop': 'अपनी फसल चुनें',
      'Search': 'खोजें',
      'Other crops': 'अन्य फसलें',
      'Choose your preferred fertilizer combination (recommended amount for one season):':
          'अपना पसंदीदा उर्वरक संयोजन चुनें (एक सीजन के लिए अनुशंसित मात्रा):',
      'Opening products soon': 'जल्द ही उत्पाद खुल रहे हैं',
      'Find Products': 'उत्पाद खोजें',
      'Benefits of': 'के लाभ',
      'fertilizer': 'उर्वरक',
      'Acre': 'एकड़',
      'Hectare': 'हेक्टेयर',
      'Gunta': 'गुंठा',
      'Bags': 'बैग',
      'Plan your fertilizer needs for your crops here. First, enter your field size and crop, then tap Calculate.':
          'यहां अपनी फसलों के लिए उर्वरक की जरूरतों की योजना बनाएं। पहले, अपने खेत का आकार और फसल दर्ज करें, फिर गणना करें पर टैप करें।',
      // Add Field Screen - Hindi
      'Draw your field': 'अपना खेत बनाएं',
      'Point': 'बिंदु',
      'added': 'जोड़ा गया',
      'Point inserted between points': 'बिंदुओं के बीच बिंदु डाला गया',
      'and': 'और',
      'Point removed.': 'बिंदु हटाया गया।',
      'points remaining.': 'बिंदु शेष हैं।',
      'Clear All Points': 'सभी बिंदु साफ़ करें',
      'Are you sure you want to remove all':
          'क्या आप वाकई सभी को हटाना चाहते हैं',
      'points?': 'बिंदु?',
      'All points cleared': 'सभी बिंदु साफ़ कर दिए गए',
      'Field too large. Please draw a smaller area.':
          'खेत बहुत बड़ा है। कृपया एक छोटा क्षेत्र बनाएं।',
      'Polygon self-intersects. Undo last points.':
          'बहुभुज स्वयं-प्रतिच्छेद करता है। अंतिम बिंदुओं को पूर्ववत करें।',
      'Congratulations 🎉': 'बधाई हो 🎉',
      'You created another field': 'आपने एक और खेत बनाया',
      'Now you can start managing your field and get a tailored fertilization scheme':
          'अब आप अपने खेत का प्रबंधन शुरू कर सकते हैं और एक अनुकूलित उर्वरक योजना प्राप्त कर सकते हैं',
      'Go to your field': 'अपने खेत पर जाएं',
      'Tap on the corners of your field to draw the shape':
          'आकृति बनाने के लिए अपने खेत के कोनों पर टैप करें',
      'points added': 'बिंदु जोड़े गए',
      'Tap blue edges to insert points • Drag points to adjust • Area:':
          'बिंदु डालने के लिए नीले किनारों पर टैप करें • समायोजित करने के लिए बिंदुओं को खींचें • क्षेत्रफल:',
      'Undo': 'पूर्ववत करें',
      'Create field': 'खेत बनाएं',
      'Map failed to load': 'मानचित्र लोड नहीं हो सका',
      'Unknown error. Open browser console for details.':
          'अज्ञात त्रुटि। विवरण के लिए ब्राउज़र कंसोल खोलें।',
      'Troubleshooting steps:': 'समस्या निवारण चरण:',
      'Getting your location...': 'आपका स्थान प्राप्त किया जा रहा है...',
      '📍 Moved to your current location':
          '📍 आपके वर्तमान स्थान पर ले जाया गया',
      'Location Error:': 'स्थान त्रुटि:',
      'gunta': 'गुंठा',
      'hectares': 'हेक्टेयर',
      'Drag to move • Tap to adjust':
          'स्थानांतरित करने के लिए खींचें • समायोजित करने के लिए टैप करें',
      '📍 Your Location': '📍 आपका स्थान',
      'GPS tracked position': 'GPS ट्रैक किया गया स्थान',
      'Ensure a valid Google Maps JavaScript API key with billing enabled.':
          'बिलिंग सक्षम के साथ एक वैध Google मानचित्र JavaScript API कुंजी सुनिश्चित करें।',
      'Enable required APIs: Maps JavaScript API, Geocoding API (if reverse geocode), Geolocation API.':
          'आवश्यक API सक्षम करें: मानचित्र JavaScript API, जियोकोडिंग API (यदि रिवर्स जियोकोड), जियोलोकेशन API।',
      'Check network console for quota or referrer errors.':
          'कोटा या रेफ़रर त्रुटियों के लिए नेटवर्क कंसोल जांचें।',
      'If using key via --dart-define=GOOGLE_MAPS_API_KEY, confirm build command included it.':
          'यदि --dart-define=GOOGLE_MAPS_API_KEY के माध्यम से कुंजी का उपयोग कर रहे हैं, तो बिल्ड कमांड में इसे शामिल करने की पुष्टि करें।',
      'Clear browser cache / hard reload if key recently added.':
          'यदि कुंजी हाल ही में जोड़ी गई है तो ब्राउज़र कैश साफ़ करें / हार्ड रीलोड करें।',
      // Field Detail Screen - Hindi
      'My field': 'मेरा खेत',
      'Edit field name': 'खेत का नाम संपादित करें',
      'Enter a name that helps you identify this field':
          'एक नाम दर्ज करें जो इस खेत की पहचान में मदद करे',
      'Field renamed to': 'खेत का नाम बदलकर रखा गया',
      'Delete field': 'खेत हटाएं',
      'Are you sure you want to delete': 'क्या आप वाकई हटाना चाहते हैं',
      'this field': 'यह खेत',
      'This action cannot be undone. All field data will be permanently deleted.':
          'इस क्रिया को पूर्ववत नहीं किया जा सकता। सभी खेत डेटा स्थायी रूप से हटा दिया जाएगा।',
      'Field deleted successfully': 'खेत सफलतापूर्वक हटाया गया',
      'Failed to delete field': 'खेत हटाने में विफल',
      'Could not open Google Maps': 'Google Maps नहीं खोल सका',
      'View on Maps': 'मानचित्र पर देखें',
      'Spray Advisory': 'छिड़काव सलाह',
      'Fertilizer Calc': 'उर्वरक कैलक्युलेटर',
      'Add Notes': 'नोट्स जोड़ें',
      'Share Field': 'खेत साझा करें',
      'Field Statistics': 'खेत के आंकड़े',
      'Days Active': 'सक्रिय दिन',
      'Crop Status': 'फसल की स्थिति',
      'No crop': 'कोई फसल नहीं',
      'Total Nutrients': 'कुल पोषक तत्व',
      'kg required': 'किलो आवश्यक',
      'Spray Status': 'छिड़काव की स्थिति',
      'Last:': 'अंतिम:',
      'Add a crop to your field': 'अपने खेत में फसल जोड़ें',
      'Unlock personalized insights tailored to your crop and field':
          'अपनी फसल और खेत के अनुरूप व्यक्तिगत जानकारी प्राप्त करें',
      'Add crop': 'फसल जोड़ें',
      'TAP': 'टैप करें',
      'Recent Activity': 'हाल की गतिविधि',
      'activities': 'गतिविधियां',
      'Field Created': 'खेत बनाया गया',
      'was created': 'बनाया गया था',
      'Crop Selected': 'फसल चुनी गई',
      'was selected for this field': 'इस खेत के लिए चुना गया था',
      'Nutrients Calculated': 'पोषक तत्वों की गणना की गई',
      'NPK requirements calculated and fertilizer plan generated':
          'NPK आवश्यकताओं की गणना और उर्वरक योजना तैयार की गई',
      'Spray Advisory Updated': 'छिड़काव सलाह अपडेट की गई',
      'Weather-based spray recommendations updated':
          'मौसम आधारित छिड़काव सिफारिशें अपडेट की गईं',
      'Just now': 'अभी-अभी',
      'Notes saved successfully!': 'नोट्स सफलतापूर्वक सहेजे गए!',
      'Location updated successfully!': 'स्थान सफलतापूर्वक अपडेट किया गया!',
      'Field data ready to share!': 'खेत का डेटा साझा करने के लिए तैयार!',
      'Copied to clipboard!': 'क्लिपबोर्ड पर कॉपी किया गया!',
      'Optimal': 'इष्टतम',
      'Unfavourable': 'प्रतिकूल',
      'Poor': 'खराब',
      'Perfect conditions for spraying. Go ahead!':
          'छिड़काव के लिए उत्तम परिस्थितियां। आगे बढ़ें!',
      'Proceed with caution. Monitor conditions closely.':
          'सावधानी से आगे बढ़ें। परिस्थितियों की बारीकी से निगरानी करें।',
      'Not recommended to spray right now.':
          'अभी छिड़काव करने की सिफारिश नहीं की जाती।',
      'Current Weather Conditions': 'वर्तमान मौसम की स्थिति',
      'Wind Speed': 'हवा की गति',
      'Delta T': 'डेल्टा टी',
      'Action Required': 'कार्रवाई आवश्यक',
      '24-Hour Forecast': '24 घंटे का पूर्वानुमान',
      'Plan your spraying schedule based on weather predictions':
          'मौसम के पूर्वानुमान के आधार पर अपनी छिड़काव अनुसूची की योजना बनाएं',
      'Best Times to Spray': 'छिड़काव के लिए सर्वोत्तम समय',
      'Spraying Guidelines': 'छिड़काव दिशानिर्देश',
      'Safety Guidelines': 'सुरक्षा दिशानिर्देश',
      'Equipment Recommendations': 'उपकरण अनुशंसाएं',
      'Best Practices': 'सर्वोत्तम प्रथाएं',
      'Cool': 'ठंडा',
      'Check wind direction before spraying':
          'छिड़काव से पहले हवा की दिशा जांचें',
      'Ensure proper PPE is worn':
          'सुनिश्चित करें कि उचित सुरक्षा उपकरण पहने गए हों',
      'Follow label instructions carefully':
          'लेबल निर्देशों का सावधानीपूर्वक पालन करें',
      'Keep bystanders away from spray area':
          'राहगीरों को छिड़काव क्षेत्र से दूर रखें',
      'Calibrate your sprayer before use':
          'उपयोग से पहले अपने स्प्रेयर को कैलिब्रेट करें',
      'Use appropriate nozzle types': 'उपयुक्त नोजल प्रकारों का उपयोग करें',
      'Maintain proper spray pressure': 'उचित स्प्रे दबाव बनाए रखें',
      'Clean equipment after use': 'उपयोग के बाद उपकरण साफ करें',
      'Spray during early morning or late evening':
          'सुबह जल्दी या देर शाम को छिड़काव करें',
      'Avoid spraying during high temperatures':
          'उच्च तापमान के दौरान छिड़काव से बचें',
      'Check weather forecast before spraying':
          'छिड़काव से पहले मौसम का पूर्वानुमान जांचें',
      'Maintain proper spray overlap': 'उचित स्प्रे ओवरलैप बनाए रखें',
      'Specific Advice for': 'के लिए विशिष्ट सलाह',
      'Save Field Information': 'खेत की जानकारी सहेजें',
      'Saving field information...': 'खेत की जानकारी सहेजी जा रही है...',
      'Field information saved successfully!':
          'खेत की जानकारी सफलतापूर्वक सहेजी गई!',
      'Failed to save field information': 'खेत की जानकारी सहेजने में विफल',
      'Spraying Conditions': 'छिड़काव की स्थितियां',
      'Current Status': 'वर्तमान स्थिति',
      'What\'s This?': 'यह क्या है?',
      'Delta T measures the evaporation potential':
          'डेल्टा टी वाष्पीकरण क्षमता को मापता है',
      'How It Works': 'यह कैसे काम करता है',
      'Our spray advisory system analyzes multiple weather factors':
          'हमारी छिड़काव सलाह प्रणाली कई मौसम कारकों का विश्लेषण करती है',
      'Temperature & Humidity': 'तापमान और आर्द्रता',
      'Delta T combines temperature and relative humidity':
          'डेल्टा टी तापमान और सापेक्ष आर्द्रता को जोड़ता है',
      'The difference between temperature and humidity gives us the Delta T value':
          'तापमान और आर्द्रता के बीच का अंतर हमें डेल्टा टी मान देता है',
      'Delta T Range': 'डेल्टा टी रेंज',
      'No rain expected. Perfect for spraying.':
          'बारिश की उम्मीद नहीं। छिड़काव के लिए उत्तम।',
      'Light winds help with spray distribution without causing drift.':
          'हल्की हवाएं बहाव के बिना छिड़काव वितरण में मदद करती हैं।',
      'Can I Trust This?': 'क्या मैं इस पर भरोसा कर सकता हूं?',
      'Our recommendations are based on proven agricultural science':
          'हमारी सिफारिशें सिद्ध कृषि विज्ञान पर आधारित हैं',
      'Start spraying operations now': 'अभी छिड़काव कार्य शुरू करें',
      'Use recommended spray pressure and nozzles':
          'अनुशंसित स्प्रे दबाव और नोजल का उपयोग करें',
      'Monitor wind direction continuously':
          'हवा की दिशा की लगातार निगरानी करें',
      'Complete spraying before conditions change':
          'स्थितियां बदलने से पहले छिड़काव पूरा करें',
      'Consider postponing if possible': 'संभव हो तो स्थगित करने पर विचार करें',
      'If spraying, reduce drift potential':
          'छिड़काव करते समय, बहाव की संभावना कम करें',
      'Use larger droplet sizes': 'बड़े बूंद आकार का उपयोग करें',
      'Monitor weather conditions closely':
          'मौसम की स्थिति की बारीकी से निगरानी करें',
      'Be ready to stop if conditions worsen':
          'स्थिति बिगड़ने पर रुकने के लिए तैयार रहें',
      'Wait for better conditions': 'बेहतर परिस्थितियों का इंतजार करें',
      'Check forecast for optimal windows':
          'इष्टतम समय के लिए पूर्वानुमान जांचें',
      'Prepare equipment for when conditions improve':
          'स्थिति में सुधार होने पर उपकरण तैयार रखें',
      'Consider alternative pest management if urgent':
          'यदि जरूरी हो तो वैकल्पिक कीट प्रबंधन पर विचार करें',
      "What's this?": 'यह क्या है?',
      'This is our recommendation for the best time to spray your crops considering the current weather conditions.':
          'यह मौजूदा मौसम की स्थिति को ध्यान में रखते हुए आपकी फसलों पर छिड़काव के लिए सबसे अच्छे समय के लिए हमारी सिफारिश है।',
      'Optimal spraying conditions.': 'इष्टतम छिड़काव स्थितियाँ।',
      'Moderate spraying conditions: Mixed environmental parameters require careful consideration before spraying.':
          'मध्यम छिड़काव स्थितियाँ: मिश्रित पर्यावरणीय मापदंडों के लिए छिड़काव से पहले सावधानीपूर्वक विचार की आवश्यकता है।',
      'Unfavourable spraying conditions: Spraying your crops at this time is not recommended. Avoid spraying if possible.':
          'प्रतिकूल छिड़काव स्थितियाँ: इस समय अपनी फसलों पर छिड़काव करने की सिफारिश नहीं की जाती है। यदि संभव हो तो छिड़काव से बचें।',
      'How does it work?': 'यह कैसे काम करता है?',
      'Spraying time depends on precipitation, wind speed, air humidity, and temperature.':
          'छिड़काव का समय वर्षा, हवा की गति, हवा की नमी और तापमान पर निर्भर करता है।',
      'Temperature and humidity': 'तापमान और नमी',
      'Optimal spraying conditions depend on the evaporation rate and how long a droplet lasts. These factors are affected by air temperature and humidity.':
          'इष्टतम छिड़काव स्थितियाँ वाष्पीकरण दर और बूंद कितने समय तक टिकती है, इस पर निर्भर करती हैं। ये कारक हवा के तापमान और नमी से प्रभावित होते हैं।',
      'Check the graph below for the best conditions, where current humidity and temperature meet in the green area.':
          'सर्वोत्तम स्थितियों के लिए नीचे दिया गया ग्राफ देखें, जहां वर्तमान नमी और तापमान हरे क्षेत्र में मिलते हैं।',
      'Can I trust this?': 'क्या मैं इस पर भरोसा कर सकता हूँ?',
      'Trust but verify. While we are confident in our recommendations, actual field conditions may not always align with ideals. So rely on your practical experience first.':
          'विश्वास करें लेकिन सत्यापित करें। हालांकि हम अपनी सिफारिशों पर विश्वास रखते हैं, वास्तविक क्षेत्र की स्थितियाँ हमेशा आदर्शों के साथ मेल नहीं खा सकती हैं। इसलिए पहले अपने व्यावहारिक अनुभव पर भरोसा करें।',
      'Select only the crop you are growing this season':
          'केवल वह फसल चुनें जो आप इस मौसम में उगा रहे हैं',
      '24-Hour Spray Forecast': '24-घंटे छिड़काव पूर्वानुमान',
      'Plan your spraying activities with weather predictions':
          'मौसम की भविष्यवाणियों के साथ अपनी छिड़काव गतिविधियों की योजना बनाएं',
      'Safety First': 'सुरक्षा पहले',
      'Equipment Setup': 'उपकरण सेटअप',
      'Spraying time': 'छिड़काव का समय',
      // Field Measurement Service translations
      'sq m': 'वर्ग मी',
      'of': 'का',
      'seeds needed': 'बीज की आवश्यकता है',
      'Rate': 'दर',
      'hectare': 'हेक्टेयर',
      'ML': 'एमएल',
      'cubic meters': 'घन मीटर',
      'mm/day': 'मिमी/दिन',
      'A field must have at least 3 points':
          'एक खेत में कम से कम 3 बिंदु होने चाहिए',
      'Field boundary cannot intersect itself':
          'खेत की सीमा स्वयं को प्रतिच्छेद नहीं कर सकती',
      'Field area is too small (< 100 sq m)':
          'खेत का क्षेत्रफल बहुत छोटा है (< 100 वर्ग मी)',
      'Field area is too large (> 1000 hectares)':
          'खेत का क्षेत्रफल बहुत बड़ा है (> 1000 हेक्टेयर)',
      // Fertilizer plan names
      'Straight sources': 'सीधे स्रोत',
      'DAP based': 'DAP आधारित',
      '10-26-26 based': '10-26-26 आधारित',
      '19-19-19 based': '19-19-19 आधारित',
      'Smart Finance': 'स्मार्ट फाइनेंस',
      'EMI Calculator': 'ईएमआई कैलकुलेटर',
      'Schemes Eligibility': 'योजनाओं की पात्रता',
      'Government Agricultural Insurance Schemes': 'सरकारी कृषि बीमा योजनाएं',
      'Finance Updates & Benefits': 'वित्त अपडेट और लाभ',
      'Pradhan Mantri Fasal Bima Yojana (PMFBY)':
          'प्रधानमंत्री फसल बीमा योजना (पीएमएफबीवाई)',
      'Weather-Based Crop Insurance Scheme (WBCIS)':
          'मौसम आधारित फसल बीमा योजना (डब्ल्यूबीसीआईएस)',
      'Livestock Insurance Scheme': 'पशुधन बीमा योजना',
      'Kisan Credit Card (KCC)': 'किसान क्रेडिट कार्ड (केसीसी)',
      'Comprehensive Crop Insurance Scheme': 'व्यापक फसल बीमा योजना',
      'Unified Package Insurance Scheme': 'एकीकृत पैकेज बीमा योजना',
      'Comprehensive crop insurance with premium subsidy of 50-90% for farmers':
          'किसानों के लिए 50-90% प्रीमियम सब्सिडी के साथ व्यापक फसल बीमा',
      'Coverage against weather conditions like rainfall, temperature, humidity':
          'वर्षा, तापमान, आर्द्रता जैसी मौसम स्थितियों के खिलाफ कवरेज',
      'Protecting livestock against death due to disease, accidents, natural calamities':
          'बीमारी, दुर्घटनाओं, प्राकृतिक आपदाओं के कारण मृत्यु से पशुधन की रक्षा',
      'Easy farm credit access with flexible repayment, low interest rates':
          'लचीली पुनर्भुगतान, कम ब्याज दरों के साथ आसान कृषि ऋण पहुंच',
      'Covers multiple perils including prevented sowing and post-harvest losses':
          'रोकी गई बुवाई और कटाई के बाद के नुकसान सहित कई खतरों को कवर करता है',
      'Combines life, accident and property insurance for comprehensive protection':
          'व्यापक सुरक्षा के लिए जीवन, दुर्घटना और संपत्ति बीमा को जोड़ता है',
      '₹X/Year': '₹X/वर्ष',
      'Loan amount (₹)': 'ऋण राशि (₹)',
      'Interest rate (% p.a.)': 'ब्याज दर (% प्रति वर्ष)',
      'Tenure (months)': 'अवधि (महीने)',
      'Calculate EMI': 'ईएमआई कैलकुलेट करें',
      'Monthly EMI': 'मासिक ईएमआई',
      'Total Interest': 'कुल ब्याज',
      'Total Payment': 'कुल भुगतान',
      'State': 'राज्य',
      'Crop': 'फसल',
      'Area (e.g., acres)': 'क्षेत्रफल (जैसे, एकड़)',
      'Check Eligibility': 'पात्रता जांचें',
      'Enter all required fields': 'सभी आवश्यक फ़ील्ड दर्ज करें',
      'View Scheme Details': 'योजना विवरण देखें',
      'You are eligible for the following schemes:':
          'आप निम्नलिखित योजनाओं के लिए पात्र हैं:',
      'Select State': 'राज्य चुनें',
      'Select Crop': 'फसल चुनें',
      'Andhra Pradesh': 'आंध्र प्रदेश',
      'Arunachal Pradesh': 'अरुणाचल प्रदेश',
      'Assam': 'असम',
      'Bihar': 'बिहार',
      'Chhattisgarh': 'छत्तीसगढ़',
      'Goa': 'गोवा',
      'Gujarat': 'गुजरात',
      'Haryana': 'हरियाणा',
      'Himachal Pradesh': 'हिमाचल प्रदेश',
      'Jharkhand': 'झारखंड',
      'Karnataka': 'कर्नाटक',
      'Kerala': 'केरल',
      'Madhya Pradesh': 'मध्य प्रदेश',
      'Maharashtra': 'महाराष्ट्र',
      'Manipur': 'मणिपुर',
      'Meghalaya': 'मेघालय',
      'Mizoram': 'मिजोरम',
      'Nagaland': 'नागालैंड',
      'Odisha': 'ओडिशा',
      'Punjab': 'पंजाब',
      'Rajasthan': 'राजस्थान',
      'Sikkim': 'सिक्किम',
      'Tamil Nadu': 'तमिलनाडु',
      'Telangana': 'तेलंगाना',
      'Tripura': 'त्रिपुरा',
      'Uttar Pradesh': 'उत्तर प्रदेश',
      'Uttarakhand': 'उत्तराखंड',
      'West Bengal': 'पश्चिम बंगाल',
      'More Info': 'और जानकारी',
      'State-Specific Resources': 'राज्य-विशिष्ट संसाधन',
      'Government Resources': 'सरकारी संसाधन',
      'Failed to load PDF. Please try again.':
          'पीडीएफ लोड करने में विफल। कृपया पुनः प्रयास करें।',
      'PDF downloaded successfully': 'पीडीएफ सफलतापूर्वक डाउनलोड हुआ',
      'Failed to download PDF': 'पीडीएफ डाउनलोड करने में विफल',
      // Government Schemes Screen translations
      'Schemes': 'योजनाएं',
      'Facilities': 'सुविधाएं',
      'Machinery': 'मशीनरी',
      'Tech': 'तकनीक',
      'Links': 'लिंक',
      'Search schemes...': 'योजनाएं खोजें...',
      'Search facilities...': 'सुविधाएं खोजें...',
      'Search machinery...': 'मशीनरी खोजें...',
      'Search technologies...': 'तकनीकें खोजें...',
      'Search links...': 'लिंक खोजें...',
      'No schemes found': 'कोई योजना नहीं मिली',
      'Try adjusting your search or filters':
          'अपनी खोज या फ़िल्टर समायोजित करने का प्रयास करें',
      'No schemes available': 'कोई योजना उपलब्ध नहीं',
      'Government Facilities & Resources': 'सरकारी सुविधाएं और संसाधन',
      'State Resources (quick find)': 'राज्य संसाधन (त्वरित खोज)',
      'Search State Agri Dept': 'राज्य कृषि विभाग खोजें',
      'Schemes in': 'योजनाएं',
      'Tip: Use the buttons above to quickly find official portals and state-specific schemes.':
          'सुझाव: आधिकारिक पोर्टल और राज्य-विशिष्ट योजनाओं को शीघ्रता से खोजने के लिए ऊपर के बटन का उपयोग करें।',
      'Popular State Portals': 'लोकप्रिय राज्य पोर्टल',
      'Central Government Portals': 'केंद्र सरकार के पोर्टल',
      'Quick Searches': 'त्वरित खोजें',
      'Remove favorite': 'पसंदीदा हटाएं',
      'Add to favorites': 'पसंदीदा में जोड़ें',
      'Open Portal': 'पोर्टल खोलें',
      'Government Schemes': 'सरकारी योजनाएं',
      'Total': 'कुल',
      'Saved': 'सहेजा गया',
      'Cannot open link': 'लिंक नहीं खोल सकते',
      'irrigation': 'सिंचाई',
      'postharvest': 'कटाई के बाद',
      'power': 'शक्ति',
      'drones': 'ड्रोन',
      'sensors': 'सेंसर',
      'remote-sensing': 'रिमोट सेंसिंग',
      'weather': 'मौसम',
      'protected': 'संरक्षित',
      'Andaman and Nicobar Islands': 'अंडमान और निकोबार द्वीप समूह',
      'Chandigarh': 'चंडीगढ़',
      'Dadra and Nagar Haveli and Daman and Diu':
          'दादरा और नगर हवेली और दमन और दीव',
      'Delhi': 'दिल्ली',
      'Jammu and Kashmir': 'जम्मू और कश्मीर',
      'Ladakh': 'लद्दाख',
      'Lakshadweep': 'लक्षद्वीप',
      'Puducherry': 'पुडुचेरी',
      // AI Growth Dashboard Screen translations
      'Capture': 'कैप्चर',
      'History': 'इतिहास',
      'Insights': 'अंतर्दृष्टि',
      '📸 Take Plant Photo': '📸 पौधे की फोटो लें',
      'Capture or upload a photo to track growth, get AI analysis, and predictions.':
          'विकास को ट्रैक करने, AI विश्लेषण और भविष्यवाणियां प्राप्त करने के लिए एक फोटो कैप्चर या अपलोड करें।',
      'Plant Name': 'पौधे का नाम',
      'e.g., Tomato Plant #1, Rose Bush':
          'जैसे, टमाटर का पौधा #1, गुलाब की झाड़ी',
      'Analysis Complete!': 'विश्लेषण पूर्ण!',
      'Read analysis aloud': 'विश्लेषण जोर से पढ़ें',
      'How it works': 'यह कैसे काम करता है',
      'No records yet': 'अभी तक कोई रिकॉर्ड नहीं',
      'Start by capturing your first plant photo!':
          'अपने पहले पौधे की फोटो कैप्चर करके शुरू करें!',
      'days ago': 'दिन पहले',
      'No data yet. Start tracking your plants!':
          'अभी तक कोई डेटा नहीं। अपने पौधों को ट्रैक करना शुरू करें!',
      'Plants Tracked': 'ट्रैक किए गए पौधे',
      'Total Photos': 'कुल फोटो',
      'Avg Health': 'औसत स्वास्थ्य',
      'plant needs attention': 'पौधे को ध्यान देने की आवश्यकता है',
      'plants need attention': 'पौधों को ध्यान देने की आवश्यकता है',
      'Need at least 2 photos to compare': 'तुलना के लिए कम से कम 2 फोटो चाहिए',
      'Growth Progress': 'विकास प्रगति',
      'days between photos': 'फोटो के बीच दिन',
      'Plant is improving!': 'पौधा सुधर रहा है!',
      'points': 'अंक',
      'Plant health is stable': 'पौधे का स्वास्थ्य स्थिर है',
      'Plant needs attention': 'पौधे को ध्यान देने की आवश्यकता है',
      'Comparing photos taken': 'ली गई फोटो की तुलना',
      'days apart': 'दिनों का अंतर',

      // AI Voice Assistant Screen
      'AgroAI Voice Assistant': 'AgroAI वॉयस असिस्टेंट',
      'Stop Conversation': 'बातचीत बंद करें',
      'Unable to initialize voice. Please check permissions.':
          'आवाज़ शुरू नहीं कर सकते। कृपया अनुमतियाँ जांचें।',
      'Failed to start listening:': 'सुनना शुरू करने में विफल:',
      'Voice conversation stopped. Tap mic to start again.':
          'वॉयस वार्तालाप बंद हो गया। फिर से शुरू करने के लिए माइक पर टैप करें।',
      'Voice conversation ended. Tap mic to start new conversation.':
          'वॉयस वार्तालाप समाप्त हुआ। नई बातचीत शुरू करने के लिए माइक पर टैप करें।',
      '⚙️ Processing your request...':
          '⚙️ आपके अनुरोध को संसाधित कर रहे हैं...',
      '🎤 I\'m listening...\nSpeak now': '🎤 मैं सुन रहा हूँ...\nअब बोलें',
      '🔊 Speaking...': '🔊 बोल रहा हूँ...',
      'Initializing Voice Assistant...': 'वॉयस असिस्टेंट शुरू कर रहे हैं...',
      '✓ Ready\nTap the microphone to speak':
          '✓ तैयार\nबोलने के लिए माइक पर टैप करें',
      'You': 'आप',
      '🔊 AI is speaking...': '🔊 AI बोल रहा है...',
      '🎤 Listening... (speak now)': '🎤 सुन रहा हूँ... (अब बोलें)',
      '⚙️ Processing...': '⚙️ संसाधित कर रहे हैं...',
      '✓ Ready - Tap mic to speak': '✓ तैयार - बोलने के लिए माइक पर टैप करें',
      'Voice Active': 'वॉयस सक्रिय',
      'Sorry': 'क्षमा करें',
      'I encountered an error. Please tap mic to try again.':
          'मुझे एक त्रुटि का सामना करना पड़ा। कृपया पुनः प्रयास के लिए माइक पर टैप करें।',

      // Home Dashboard Screen
      'Farmer features are hidden for your current role.':
          'आपकी वर्तमान भूमिका के लिए किसान सुविधाएं छुपी हुई हैं।',
      'Change role': 'भूमिका बदलें',
      'Heal your crop': 'अपनी फसल ठीक करें',
      'Manage your fields': 'अपने खेतों का प्रबंधन करें',
      'Start precision farming': 'सटीक खेती शुरू करें',
      'Fertilizer\ncalculator': 'उर्वरक\nकैलकुलेटर',
      'Pests &\ndiseases': 'कीट और\nरोग',
      'Pests and\nDisease Alert': 'कीट और\nरोग अलर्ट',
      'Add field': 'खेत जोड़ें',
      'Field Profit Estimator': 'खेत लाभ अनुमानक',
      'Refreshing videos...': 'वीडियो रीफ्रेश किए जा रहे हैं...',
      'Agricultural Videos 📹': 'कृषि वीडियो 📹',
      'Most Relevant': 'सबसे प्रासंगिक',
      'Most Recent': 'सबसे हाल का',
      'Most Popular': 'सबसे लोकप्रिय',
      'Search videos...': 'वीडियो खोजें...',
      'Loading videos for': 'वीडियो लोड हो रहे हैं',
      'No videos found': 'कोई वीडियो नहीं मिला',
      'This video is not available yet. Coming soon!':
          'यह वीडियो अभी उपलब्ध नहीं है। जल्द आ रहा है!',
      'No diagnoses yet. Take a picture to get started.':
          'अभी तक कोई निदान नहीं। शुरू करने के लिए एक तस्वीर लें।',
      'Failed to open camera:': 'कैमरा खोलने में विफल:',
      'Voice input error:': 'वॉयस इनपुट त्रुटि:',
      'Thanks for feedback!': 'फीडबैक के लिए धन्यवाद!',
      'Natural & organic techniques for Indian crops':
          'भारतीय फसलों के लिए प्राकृतिक और जैविक तकनीक',
      'AI Pest Detection': 'AI कीट पहचान',
      'Upload images for instant pest & disease diagnosis':
          'तत्काल कीट और रोग निदान के लिए छवियां अपलोड करें',
      'Weather Forecast': 'मौसम पूर्वानुमान',
      'Real-time updates for agriculture planning':
          'कृषि योजना के लिए रियल-टाइम अपडेट',
      'Soil Health': 'मिट्टी स्वास्थ्य',
      'Soil analysis & organic fertilizer recommendations':
          'मिट्टी विश्लेषण और जैविक उर्वरक सिफारिशें',
      'Farmer Forum': 'किसान मंच',
      'Connect with fellow farmers & share experiences':
          'साथी किसानों से जुड़ें और अनुभव साझा करें',
      'Market Prices': 'बाजार मूल्य',
      'Live mandi prices & crop market trends':
          'लाइव मंडी मूल्य और फसल बाजार रुझान',
      'AI Support': 'AI सहायता',
      'Assistance for students & researchers':
          'छात्रों और शोधकर्ताओं के लिए सहायता',
      'Select Crops': 'फसलें चुनें',
      'Weather unavailable:': 'मौसम उपलब्ध नहीं:',
      'Comprehensive weather information for today':
          'आज के लिए व्यापक मौसम जानकारी',
      'Weather Features': 'मौसम की विशेषताएं',
      'UV Index': 'UV सूचकांक',
      'Moderate exposure': 'मध्यम जोखिम',
      'Light rain expected': 'हल्की बारिश की उम्मीद',
      'No rain expected': 'बारिश की उम्मीद नहीं',
      'Normal pressure': 'सामान्य दबाव',
      'Next 6 days': 'अगले 6 दिन',
      'No weather data': 'कोई मौसम डेटा नहीं',
      'No upcoming weather data': 'कोई आगामी मौसम डेटा नहीं',
      'No weather data available': 'कोई मौसम डेटा उपलब्ध नहीं',
      'No forecast data available': 'कोई पूर्वानुमान डेटा उपलब्ध नहीं',
      '• Optimal spraying conditions.': '• इष्टतम छिड़काव की स्थिति।',
      'Delta T 0–2': 'डेल्टा T 0–2',
      '2–8 (best)': '2–8 (सर्वोत्तम)',
      '8–10': '8–10',
      '> 10': '> 10',
      'Dry weather prevents wash-off': 'शुष्क मौसम धुलाई को रोकता है',
      'Go to Profile': 'प्रोफाइल पर जाएं',

      // Video Library Screen
      'Video Library': 'वीडियो लाइब्रेरी',
      ' English': ' English',
      ' हिंदी': ' हिंदी',
      ' తెలుగు': ' తెలుగు',
      ' தமிழ்': ' தமிழ்',
      ' ಕನ್ನಡ': ' ಕನ್ನಡ',
      'Search agricultural videos...': 'कृषि वीडियो खोजें...',
      'All': 'सभी',
      'Techniques': 'तकनीकें',
      'Equipment': 'उपकरण',
      'Pest Control': 'कीट नियंत्रण',
      'Sustainability': 'स्थिरता',
      'Irrigation': 'सिंचाई',
      'General': 'सामान्य',
      'Load videos': 'वीडियो लोड करें',

      // Voice Enabled Home Screen
      'Voice assistant initialization failed. Please check microphone permissions.':
          'वॉयस असिस्टेंट इनिशियलाइज़ेशन विफल। कृपया माइक्रोफोन अनुमतियाँ जांचें।',
      'Voice conversation stopped.': 'वॉयस वार्तालाप बंद हो गया।',
      'Failed to capture photo:': 'फोटो कैप्चर करने में विफल:',
      'Failed to pick photo:': 'फोटो चुनने में विफल:',
      'Please enter a plant name first': 'पहले पौधे का नाम दर्ज करें',
      'Analysis failed:': 'विश्लेषण विफल:',
      'AI': 'AI',
      'Analysis': 'विश्लेषण',

      // Compact Voice Assistant Card
      'Hi, how can I help?': 'नमस्ते, मैं आपकी कैसे मदद कर सकता हूं?',
      'Tap the mic to ask a question': 'प्रश्न पूछने के लिए माइक पर टैप करें',
      '☀️ Weather Today': '☀️ आज का मौसम',
      'AI Capable': 'एआई सक्षम',

      // Voice Conversation Dialog
      'Unable to initialize voice services. Please check microphone permissions.':
          'वॉयस सेवाएं शुरू नहीं हो सकीं। कृपया माइक्रोफोन अनुमतियाँ जांचें।',
      'Hello! I\'m your Agro AI assistant. I can help you with all your farming needs. How can I assist you today?':
          'नमस्ते! मैं आपका एग्रो एआई सहायक हूं। मैं आपकी सभी कृषि आवश्यकताओं में मदद कर सकता हूं। आज मैं आपकी कैसे सहायता कर सकता हूं?',
      'Great question!': 'बढ़िया सवाल!',
      'Would you like to know more?': 'क्या आप और जानना चाहेंगे?',
      'Excellent questions! Anything else?': 'उत्कृष्ट प्रश्न! कुछ और?',
      'Agro AI Assistant': 'एग्रो एआई सहायक',
      'Thinking...': 'सोच रहा है...',
      'Ready to help': 'मदद के लिए तैयार',
      'Initializing...': 'शुरू हो रहा है...',
      'Stop': 'रोकें',
      'Speak': 'बोलें',

      // Google Maps Search Screen
      'Search Places': 'स्थान खोजें',
      'Location services are disabled': 'लोकेशन सेवाएं बंद हैं',
      'Location permissions are denied': 'लोकेशन अनुमतियां अस्वीकृत हैं',
      'Location permissions are permanently denied':
          'लोकेशन अनुमतियां स्थायी रूप से अस्वीकृत हैं',
      'Error getting location': 'लोकेशन प्राप्त करने में त्रुटि',
      'Error searching': 'खोजने में त्रुटि',
      'Your Location': 'आपका स्थान',
      'Search nearby (e.g., "cow hospital", "ATM", "stores")':
          'आस-पास खोजें (जैसे, "गाय अस्पताल", "ATM", "दुकानें")',
      'Directions': 'दिशा-निर्देश',
      'Call': 'कॉल करें',
      'Opening Hours': 'खुलने का समय',
      'Photos': 'फोटो',
      'Quick Search': 'त्वरित खोज',
      'Cow Hospital': 'गाय अस्पताल',
      'Veterinary': 'पशु चिकित्सालय',
      'ATM': 'एटीएम',
      'Bank': 'बैंक',
      'Agricultural Store': 'कृषि स्टोर',
      'Fertilizer Shop': 'उर्वरक दुकान',
      'Tractor Repair': 'ट्रैक्टर मरम्मत',
      'Restaurant': 'रेस्टोरेंट',
      'Gas Station': 'पेट्रोल पंप',
      'Pharmacy': 'दवा की दुकान',
      'Visit Website': 'वेबसाइट पर जाएं',

      // Smart Notifications Screen
      'Smart Notifications': 'स्मार्ट सूचनाएं',
      'Refresh alerts': 'अलर्ट रीफ्रेश करें',
      'Unread': 'अपठित',
      'Notifications On': 'सूचनाएं चालू',
      'Notify': 'सूचित करें',
      'AI Grouping': 'एआई समूहीकरण',
      'Group': 'समूह',
      'Critical Only': 'केवल गंभीर',
      'Alert Subscriptions': 'अलर्ट सदस्यता',
      'Crop Health Alerts': 'फसल स्वास्थ्य अलर्ट',
      'Pests, diseases, nutrient issues': 'कीट, रोग, पोषक तत्व समस्याएं',
      'Weather Alerts': 'मौसम अलर्ट',
      'Rain, heatwave, frost, wind': 'बारिश, गर्मी की लहर, ठंढ, हवा',
      'Market Price Alerts': 'बाजार मूल्य अलर्ट',
      'Price surges/dips and Mandi prices':
          'मूल्य वृद्धि/गिरावट और मंडी कीमतें',
      'Task Reminders': 'कार्य अनुस्मारक',
      'Sowing, irrigation, fertilization': 'बुवाई, सिंचाई, उर्वरीकरण',
      'Channels': 'चैनल',
      'Push': 'पुश',
      'Location & Fields': 'स्थान और खेत',
      'Farm/Location': 'फार्म/स्थान',
      'All Farms': 'सभी फार्म',
      'Farm A': 'फार्म A',
      'Farm B': 'फार्म B',
      'Field': 'खेत',
      'All Fields': 'सभी खेत',
      'Field 1': 'खेत 1',
      'Field 2': 'खेत 2',
      'Quiet Hours': 'शांत घंटे',
      'Mute non-critical': 'गैर-गंभीर म्यूट करें',
      'Allow alarms': 'अलार्म की अनुमति दें',
      'Daily/Weekly Digest': 'दैनिक/साप्ताहिक सारांश',
      'Frequency': 'आवृत्ति',
      'Weekly': 'साप्ताहिक',
      'Delivery time': 'डिलीवरी समय',
      'Preview': 'पूर्वावलोकन',
      'Today: 2 weather alerts, 1 crop health alert, 1 market price spike.':
          'आज: 2 मौसम अलर्ट, 1 फसल स्वास्थ्य अलर्ट, 1 बाजार मूल्य स्पाइक।',
      'Recent Alerts': 'हाल के अलर्ट',
      'Reset filters': 'फ़िल्टर रीसेट करें',
      'Grouped alerts': 'समूहीकृत अलर्ट',
      '…and': '…और',
      'Mark all read': 'सभी को पढ़ा हुआ चिह्नित करें',
      'Snooze group': 'समूह स्नूज़ करें',
      'Mark read': 'पढ़ा हुआ चिह्नित करें',
      'Snooze 1h': '1 घंटे स्नूज़ करें',
      'Notifications are turned off. Turn them on to view and interact with alerts.':
          'सूचनाएं बंद हैं। अलर्ट देखने और इंटरैक्ट करने के लिए उन्हें चालू करें।',
      'Turn on': 'चालू करें',
      'Hide feed when notifications are off': 'सूचनाएं बंद होने पर फ़ीड छिपाएं',
      'All Crops': 'सभी फसलें',
      'Tomato': 'टमाटर',
      'Rice': 'चावल',
      'Cotton': 'कपास',
      'Price (₹)': 'मूल्य (₹)',
      'Mandi Price': 'मंडी मूल्य',
      'Weather based': 'मौसम आधारित',
      'Crop Health': 'फसल स्वास्थ्य',
      'Alert snoozed for': 'अलर्ट स्नूज़ किया गया',
      'Alert dismissed': 'अलर्ट खारिज कर दिया गया',
      'Opened in': 'में खोला गया',
      'Opening': 'खोल रहे हैं',

      // Agri Store Screen - Hindi
      'Agri Store': 'कृषि स्टोर',
      'Wishlist': 'पसंदीदा सूची',
      'Order history': 'ऑर्डर इतिहास',
      'Pesticides': 'कीटनाशक',
      'Fertilizers': 'उर्वरक',
      'Seeds': 'बीज',
      'Organic Protection': 'जैविक सुरक्षा',
      'Organic Nutrition': 'जैविक पोषण',
      'Cattle Feed': 'पशु चारा',
      'Tools & Machinery': 'औजार और मशीनरी',
      'Search products, brands, categories...':
          'उत्पाद, ब्रांड, श्रेणियां खोजें...',
      'More': 'और',
      'Welcome to Agri Store': 'कृषि स्टोर में आपका स्वागत है',
      'Quality products for modern farming':
          'आधुनिक खेती के लिए गुणवत्ता उत्पाद',
      'Shop by Category': 'श्रेणी के अनुसार खरीदें',
      'products': 'उत्पाद',
      'Filter': 'फ़िल्टर',
      'Price: Low to High': 'कीमत: कम से अधिक',
      'Price: High to Low': 'कीमत: अधिक से कम',
      'No products found': 'कोई उत्पाद नहीं मिला',
      'No products available': 'कोई उत्पाद उपलब्ध नहीं',
      'Try adjusting your filters or search terms':
          'अपने फ़िल्टर या खोज शर्तें समायोजित करने का प्रयास करें',
      'Check back later for new products': 'नए उत्पादों के लिए बाद में देखें',
      'Added to wishlist': 'पसंदीदा सूची में जोड़ा गया',
      'Removed from wishlist': 'पसंदीदा सूची से हटाया गया',
      'Wishlist feature coming soon': 'पसंदीदा सूची सुविधा जल्द आ रही है',
      'Saved to order history. Opening':
          'ऑर्डर इतिहास में सहेजा गया। खोल रहे हैं',
      'View Orders': 'ऑर्डर देखें',
      'Buy on': 'पर खरीदें',
      'Bestseller': 'बेस्टसेलर',
      'Organic': 'जैविक',
      'Add to cart': 'कार्ट में डालें',
      'Sort by': 'इसके अनुसार क्रमबद्ध करें',
      'Popularity': 'लोकप्रियता',
      'Price Low to High': 'कीमत कम से अधिक',
      'Price High to Low': 'कीमत अधिक से कम',
      'Price range': 'कीमत सीमा',
      'Apply Filters': 'फ़िल्टर लागू करें',
      'No orders yet': 'अभी तक कोई ऑर्डर नहीं',
      'Order Details': 'ऑर्डर विवरण',
      'Order ID': 'ऑर्डर आईडी',
      'Brand': 'ब्रांड',
      'Pack': 'पैक',
      'e-NAM': 'e-NAM',
      'Amazon': 'Amazon',
      'Flipkart': 'Flipkart',
      'AgriMarket': 'AgriMarket',
      'BigHaat': 'BigHaat',
      'DeHaat': 'DeHaat',
      // Market Map Screen
      'Welcome to Google Maps': 'गूगल मैप्स में आपका स्वागत है',
      'Location required': 'स्थान आवश्यक है',
      'Turn on location services': 'स्थान सेवाएं चालू करें',
      'Location permission denied': 'स्थान अनुमति अस्वीकृत',
      'Location permission denied. Please grant permission to find nearby stores.':
          'स्थान अनुमति अस्वीकृत। कृपया आस-पास के स्टोर खोजने के लिए अनुमति दें।',
      'Grant permission': 'अनुमति दें',
      'Permission Required': 'अनुमति आवश्यक है',
      'Location permission is permanently denied. Please enable it in app settings to find nearby stores.':
          'स्थान अनुमति स्थायी रूप से अस्वीकृत है। कृपया आस-पास के स्टोर खोजने के लिए इसे ऐप सेटिंग्स में सक्षम करें।',
      'Location found': 'स्थान मिला',
      'Failed to get location': 'स्थान प्राप्त करने में विफल',
      'Centered on your location': 'आपके स्थान पर केंद्रित',
      'Error centering on location': 'स्थान पर केंद्रित करने में त्रुटि',
      'Loading stores': 'स्टोर लोड हो रहे हैं',
      'Searching for stores': 'स्टोर खोज रहे हैं',
      'No stores found': 'कोई स्टोर नहीं मिला',
      'Try adjusting your search or location':
          'अपनी खोज या स्थान समायोजित करने का प्रयास करें',
      'Search history cleared': 'खोज इतिहास साफ़ हो गया',
      'Failed to clear search history': 'खोज इतिहास साफ़ करने में विफल',
      'from field': 'खेत से',
      'Closed': 'बंद',
      'Website': 'वेबसाइट',
      'Favorite': 'पसंदीदा',
      'Remove from favorites': 'पसंदीदा से हटाएं',
      'Reviews': 'समीक्षाएं',
      'Distance': 'दूरी',
      'Phone': 'फोन',
      'Address': 'पता',
      'Route Options': 'मार्ग विकल्प',
      'Select Route': 'मार्ग चुनें',
      'Start Navigation': 'नेविगेशन शुरू करें',
      'Bike': 'बाइक',
      'Tractor': 'ट्रैक्टर',
      'Truck': 'ट्रक',
      'Search stores': 'स्टोर खोजें',
      'Search for places': 'स्थान खोजें',
      'Recent Searches': 'हाल की खोजें',
      'No recent searches': 'कोई हाल की खोज नहीं',
      'Favorites': 'पसंदीदा',
      'No favorites yet': 'अभी तक कोई पसंदीदा नहीं',
      'Categories': 'श्रेणियां',
      'Select a category': 'एक श्रेणी चुनें',
      'Open now': 'अभी खुला',
      'Top-rated': 'शीर्ष-रेटेड',
      'Relevance': 'प्रासंगिकता',
      'More filters': 'अधिक फ़िल्टर',
      'Stores sorted by rating - best rated first':
          'रेटिंग के अनुसार क्रमबद्ध स्टोर - सर्वश्रेष्ठ रेटेड पहले',
      'Showing': 'दिखा रहा है',
      'stores that are open now': 'स्टोर जो अभी खुले हैं',
      'Could not open website': 'वेबसाइट नहीं खोली जा सकी',
      'Error opening website': 'वेबसाइट खोलने में त्रुटि',
      'Failed to load place': 'स्थान लोड करने में विफल',
      'Search failed': 'खोज विफल',
      'No results found': 'कोई परिणाम नहीं मिला',
      'Store Details': 'स्टोर विवरण',
      'Inventory': 'सूची',
      'No inventory data available': 'कोई सूची डेटा उपलब्ध नहीं',
      'Low Stock': 'कम स्टॉक',
      'Updated': 'अपडेट किया गया',
      'Agricultural Stores': 'कृषि स्टोर',
      'Fertilizer Shops': 'उर्वरक दुकानें',
      'Farm Machinery': 'कृषि मशीनरी',
      'Seed Suppliers': 'बीज आपूर्तिकर्ता',
      'Mandis & Markets': 'मंडियां और बाज़ार',
      'Pesticide Dealers': 'कीटनाशक विक्रेता',
      'Veterinary Clinics': 'पशु चिकित्सा क्लीनिक',
      'Organic Farming': 'जैविक खेती',
      'Irrigation Equipment': 'सिंचाई उपकरण',
      'Dairy Products': 'डेयरी उत्पाद',
      'Poultry Supplies': 'पोल्ट्री आपूर्ति',
      'Greenhouse Supplies': 'ग्रीनहाउस आपूर्ति',
      'Farm Tools': 'कृषि उपकरण',
      'Storage Solutions': 'भंडारण समाधान',
      'Soil Testing Labs': 'मिट्टी परीक्षण प्रयोगशालाएं',
      'Crop Insurance': 'फसल बीमा',
      'Equipment Repair': 'उपकरण मरम्मत',
      'Search within category': 'श्रेणी के भीतर खोजें',
      'No stores available': 'कोई स्टोर उपलब्ध नहीं',
      'Away': 'दूर',
      // Marketplace Screen
      'Market Price Tracker': 'बाजार मूल्य ट्रैकर',
      'Voice Help': 'आवाज सहायता',
      'Live': 'लाइव',
      'Live Prices': 'लाइव मूल्य',
      'Quick Category Search': 'त्वरित श्रेणी खोज',
      'Select a category to find prices near your location':
          'अपने स्थान के पास कीमतें खोजने के लिए एक श्रेणी चुनें',
      'Searching for': 'खोज रहे हैं',
      'prices...': 'कीमतें...',
      'Search crops or commodities...': 'फसलें या वस्तुएं खोजें...',
      'Sort by Price': 'कीमत के अनुसार क्रमबद्ध करें',
      'Daily Trade Volume': 'दैनिक व्यापार मात्रा',
      'Tonnes Traded': 'व्यापार किए गए टन',
      'Active Traders': 'सक्रिय व्यापारी',
      'Grade A': 'ग्रेड ए',
      'per kg': 'प्रति किलो',
      '7D Pred.': '7 दिन पूर्व.',
      'Season High': 'सीजन उच्च',
      'Season Low': 'सीजन निम्न',
      'Available at Mandis:': 'मंडियों में उपलब्ध:',
      'Market Comparison': 'बाजार तुलना',
      'Local Price (Yeshwanthpur)': 'स्थानीय मूल्य (येशवंतपुर)',
      'International Price': 'अंतर्राष्ट्रीय मूल्य',
      'Unit Conversion': 'इकाई रूपांतरण',
      'Show INR/kg': 'INR/kg दिखाएं',
      'Show Original Units': 'मूल इकाइयां दिखाएं',
      'Fetch': 'प्राप्त करें',
      'Loading prices...': 'कीमतें लोड हो रही हैं...',
      'Failed to load price comparison': 'मूल्य तुलना लोड करने में विफल',
      'Modal Price': 'मॉडल मूल्य',
      'Min Price': 'न्यूनतम मूल्य',
      'Max Price': 'अधिकतम मूल्य',
      'Reported On': 'रिपोर्ट किया गया',
      'Predictions': 'पूर्वानुमान',
      'AI Price Predictions': 'एआई मूल्य पूर्वानुमान',
      'Advanced machine learning models predict future crop prices based on historical data, weather patterns, and market trends':
          'उन्नत मशीन लर्निंग मॉडल ऐतिहासिक डेटा, मौसम पैटर्न और बाजार रुझानों के आधार पर भविष्य की फसल कीमतों की भविष्यवाणी करते हैं',
      'Tomato Price Forecast': 'टमाटर मूल्य पूर्वानुमान',
      'Onion Price Forecast': 'प्याज मूल्य पूर्वानुमान',
      'Potato Price Forecast': 'आलू मूल्य पूर्वानुमान',
      'Rice Price Forecast': 'चावल मूल्य पूर्वानुमान',
      'Prices expected to rise due to increased demand and supply constraints.':
          'बढ़ती मांग और आपूर्ति बाधाओं के कारण कीमतों में वृद्धि की उम्मीद है।',
      'Prices may decline due to oversupply and reduced demand.':
          'अधिक आपूर्ति और कम मांग के कारण कीमतें गिर सकती हैं।',
      'Prices expected to remain stable with minor fluctuations.':
          'मामूली उतार-चढ़ाव के साथ कीमतें स्थिर रहने की उम्मीद है।',
      'Prices expected to rise due to demand and supply constraints.':
          'मांग और आपूर्ति बाधाओं के कारण कीमतों में वृद्धि की उम्मीद है।',
      '7 Days': '7 दिन',
      '30 Days': '30 दिन',
      '7-Day Confidence': '7-दिन का विश्वास',
      'Price Alert': 'मूल्य अलर्ट',
      'Detailed Chart': 'विस्तृत चार्ट',
      'Market Insights & Analysis': 'बाजार अंतर्दृष्टि और विश्लेषण',
      'Tomato Price Surge': 'टमाटर की कीमत में उछाल',
      'Tomato prices up 27% due to reduced supply from Andhra Pradesh':
          'आंध्र प्रदेश से कम आपूर्ति के कारण टमाटर की कीमतें 27% बढ़ीं',
      'Positive for Karnataka farmers': 'कर्नाटक किसानों के लिए सकारात्मक',
      'High Priority': 'उच्च प्राथमिकता',
      'Sell within next 3 days for maximum profit':
          'अधिकतम लाभ के लिए अगले 3 दिनों में बेचें',
      'Festive Demand Expected': 'त्योहारी मांग की उम्मीद',
      'Upcoming festivals will increase vegetable demand by 35%':
          'आगामी त्योहार सब्जियों की मांग में 35% की वृद्धि करेंगे',
      'Price increase expected': 'मूल्य वृद्धि की उम्मीद',
      'Medium Priority': 'मध्यम प्राथमिकता',
      'Hold stock for better prices during festival season':
          'त्योहारी सीजन के दौरान बेहतर कीमतों के लिए स्टॉक रखें',
      'Impact:': 'प्रभाव:',
      'Recommendation:': 'सिफारिश:',
      'Future Crops': 'भविष्य की फसलें',
      'Future Crop Recommendations': 'भविष्य की फसल सिफारिशें',
      'AI-powered analysis of market trends, weather patterns, and demand forecasts to recommend the most profitable crops for future planting':
          'भविष्य की रोपण के लिए सबसे लाभदायक फसलों की सिफारिश करने के लिए बाजार रुझान, मौसम पैटर्न और मांग पूर्वानुमानों का एआई-संचालित विश्लेषण',
      'Bell Pepper': 'शिमला मिर्च',
      'Cherry Tomato': 'चेरी टमाटर',
      'Broccoli': 'ब्रोकोली',
      'Current Price': 'वर्तमान मूल्य',
      'Predicted Price': 'अनुमानित मूल्य',
      'Planting Time': 'रोपण समय',
      'Harvest Time': 'कटाई का समय',
      'Investment/acre': 'निवेश/एकड़',
      'Expected Revenue': 'अपेक्षित राजस्व',
      'Profit Margin': 'लाभ मार्जिन',
      'Weather Suitability': 'मौसम उपयुक्तता',
      'High export demand': 'उच्च निर्यात मांग',
      'Urban market growth': 'शहरी बाजार वृद्धि',
      'Health consciousness trend': 'स्वास्थ्य जागरूकता प्रवृत्ति',
      'Medium Risk': 'मध्यम जोखिम',
      'Low Risk': 'कम जोखिम',
      'Investment Calculator': 'निवेश कैलकुलेटर',
      'Mandis': 'मंडियां',
      'Nearby Mandi Locations': 'पास की मंडी स्थान',
      'Find the best markets near you with real-time pricing and trade volume information':
          'वास्तविक समय मूल्य निर्धारण और व्यापार मात्रा जानकारी के साथ अपने पास सबसे अच्छे बाजार खोजें',
      'from you': 'आपसे',
      'Active today': 'आज सक्रिय',
      'Daily volume': 'दैनिक मात्रा',
      'Kolar Market Yard': 'कोलार मार्केट यार्ड',
      'Mysore Wholesale Market': 'मैसूर थोक बाजार',
      'Hassan APMC': 'हसन एपीएमसी',
      'View Prices': 'कीमतें देखें',
      'Market Analytics & Insights': 'बाजार विश्लेषण और अंतर्दृष्टि',
      'Comprehensive market analysis with advanced charts and predictive insights':
          'उन्नत चार्ट और भविष्यवाणी अंतर्दृष्टि के साथ व्यापक बाजार विश्लेषण',
      'Active Price Alerts': 'सक्रिय मूल्य अलर्ट',
      'Approaching': 'पहुंच रहा है',
      'Below Target': 'लक्ष्य से नीचे',
      'Above Target': 'लक्ष्य से ऊपर',
      'Top Performers (24h)': 'शीर्ष प्रदर्शनकर्ता (24घं)',
      'Declining Prices (24h)': 'गिरती कीमतें (24घं)',
      'Crops Rising': 'फसलें बढ़ रही हैं',
      'Crops Falling': 'फसलें गिर रही हैं',
      'Stable Prices': 'स्थिर कीमतें',
      'Total Volume': 'कुल मात्रा',
      // New Marketplace Screen
      'Marketplace & Prices': 'बाज़ार और कीमतें',
      'Crops': 'फसलें',
      'Kharif Season': 'खरीफ मौसम',
      'Rabi Season': 'रबी मौसम',
      'Zaid Season': 'जायद मौसम',
      'Monsoon crops (June-October)': 'मानसून फसलें (जून-अक्टूबर)',
      'Winter crops (November-March)': 'सर्दियों की फसलें (नवंबर-मार्च)',
      'Summer crops (April-May)': 'गर्मियों की फसलें (अप्रैल-मई)',
      'Season:': 'मौसम:',
      'just now': 'अभी',
      'Select a crop to view prices': 'कीमतें देखने के लिए फसल चुनें',
      'In Season': 'सीजन में',
      'Off Season': 'सीजन के बाहर',
      'Current Prices in': 'वर्तमान कीमतें',
      'No prices available': 'कोई कीमत उपलब्ध नहीं',
      'Try selecting another crop or check back later':
          'दूसरी फसल चुनें या बाद में जांचें',
      'Arrival Date': 'आगमन तिथि',
      'AI Market Analysis': 'AI बाज़ार विश्लेषण',
      'Powered by Gemini 2.0': 'Gemini 2.0 द्वारा संचालित',
      'Future Price Predictions': 'भविष्य की कीमत भविष्यवाणियाँ',
      'AI-Powered Forecast': 'AI-संचालित पूर्वानुमान',
      'Weather Impact Analysis': 'मौसम प्रभाव विश्लेषण',
      'Climate & Market Correlation': 'जलवायु और बाज़ार संबंध',
      'Next Season Recommendations': 'अगले मौसम की सिफारिशें',
      'Plan Ahead': 'आगे की योजना',
      'quintal': 'क्विंटल',
      'Could not get location. Please enable GPS or update your profile with village/city information.':
          'स्थान नहीं मिल सका। कृपया GPS सक्षम करें या अपनी प्रोफ़ाइल में गांव/शहर जानकारी अपडेट करें।',
      'Loading mandis...': 'मंडियां लोड हो रही हैं...',
      'Location not available': 'स्थान उपलब्ध नहीं',
      'Enable GPS or update profile': 'GPS सक्षम करें या प्रोफ़ाइल अपडेट करें',
      'No mandis found nearby': 'आस-पास कोई मंडी नहीं मिली',
      'Try refreshing or check your location':
          'रीफ्रेश करें या अपना स्थान जांचें',
      'away': 'दूर',
      'Timings': 'समय',
      'About': 'के बारे में',
      'Weighing Scale': 'तौल मशीन',
      'Real-time data': 'रियल-टाइम डेटा',
      'Last updated': 'अंतिम अपडेट',
      'Live market data from': 'लाइव बाज़ार डेटा',
      'mandis': 'मंडियों से',
      'Opening Google Maps for': 'Google Maps खोल रहे हैं',
      'Unable to open Google Maps': 'Google Maps नहीं खोल सके',
      'Opening directions to': 'दिशा-निर्देश खोल रहे हैं',
      'Copy Link': 'लिंक कॉपी करें',
      'Calling': 'कॉल कर रहे हैं',
      'Government API Data': 'सरकारी API डेटा',
      'AI-Generated Estimates': 'AI-उत्पन्न अनुमान',
      'Data from official agricultural markets':
          'आधिकारिक कृषि बाज़ारों से डेटा',
      'Real-time AI predictions when government data unavailable':
          'सरकारी डेटा अनुपलब्ध होने पर रियल-टाइम AI भविष्यवाणियां',
      'Generating AI analysis...': 'AI विश्लेषण तैयार किया जा रहा है...',
      'Analyzing weather impact...':
          'मौसम प्रभाव का विश्लेषण किया जा रहा है...',
      'Preparing predictions...': 'भविष्यवाणियाँ तैयार की जा रही हैं...',
      'Unable to generate prediction at this time. Please check your internet connection and try again.':
          'इस समय भविष्यवाणी नहीं बना सके। कृपया अपना इंटरनेट कनेक्शन जांचें और पुनः प्रयास करें।',
      'Unable to generate future price predictions.':
          'भविष्य की कीमत भविष्यवाणियाँ नहीं बना सके।',
      'Unable to generate season recommendations.':
          'मौसम की सिफारिशें नहीं बना सके।',
      'Unable to generate weather impact analysis.':
          'मौसम प्रभाव विश्लेषण नहीं बना सके।',
      'Select Season': 'मौसम चुनें',
      'Season crops': 'मौसम फसलें',
      'Data Source': 'डेटा स्रोत',
      'Official': 'आधिकारिक',
      'AI Estimate': 'AI अनुमान',
      'm': 'मी',
      'now': 'अब',
      'Closed now': 'अब बंद',
      'Details': 'विवरण',
      'Contact': 'संपर्क',
      // Offline Mode Screen
      'Sync Now': 'अभी सिंक करें',
      'Sync now': 'अभी सिंक करें',
      'Status:': 'स्थिति:',
      'Check': 'जांचें',
      'Last sync:': 'आखिरी सिंक:',
      'Local cache:': 'स्थानीय कैश:',
      'Retry failed': 'विफल पुनः प्रयास',
      'Add sample work': 'नमूना कार्य जोड़ें',
      'Clear cache': 'कैश साफ़ करें',
      'Settings': 'सेटिंग्स',
      'Auto-sync on Wi‑Fi': 'Wi‑Fi पर ऑटो-सिंक',
      'Sync queued items automatically when on Wi‑Fi':
          'Wi‑Fi पर होने पर कतारबद्ध आइटम स्वचालित रूप से सिंक करें',
      'Allow cellular data': 'सेलुलर डेटा की अनुमति दें',
      'Permit sync over mobile networks':
          'मोबाइल नेटवर्क पर सिंक की अनुमति दें',
      'Background sync': 'पृष्ठभूमि सिंक',
      'Run periodic sync in background when permitted':
          'अनुमति होने पर पृष्ठभूमि में आवधिक सिंक चलाएं',
      'Online': 'ऑनलाइन',
      'Offline': 'ऑफ़लाइन',
      'Checking…': 'जांच रहे हैं…',
      'Never': 'कभी नहीं',
      'Syncing…': 'सिंक हो रहा है…',
      'Done': 'पूर्ण',
      'Failed': 'विफल',
      'Queue': 'कतार',
      'Failed Items': 'विफल आइटम',
      'Pending queue': 'लंबित कतार',
      'Failed items': 'विफल आइटम',
      'No pending items': 'कोई लंबित आइटम नहीं',
      'No failed items': 'कोई विफल आइटम नहीं',
      'You are offline. Connect to sync.':
          'आप ऑफ़लाइन हैं। सिंक करने के लिए कनेक्ट करें।',
      'Sync complete. All items': 'सिंक पूर्ण। सभी आइटम',
      'pending': 'लंबित',
      'failed': 'विफल',
      'Moved failed items back to queue.':
          'विफल आइटम को कतार में वापस ले जाया गया।',
      'Local cache cleared.': 'स्थानीय कैश साफ़ कर दिया गया।',
      'Upload photo': 'फोटो अपलोड करें',
      'Save field note': 'फ़ील्ड नोट सहेजें',
      'Sync analytics': 'विश्लेषण सिंक करें',
      'MB': 'MB',
      'min ago': 'मिनट पहले',
      '…and more': '…और अधिक',
      'Available Offline Features': 'उपलब्ध ऑफ़लाइन सुविधाएं',
      '✓ Full Offline Support': '✓ पूर्ण ऑफ़लाइन समर्थन',
      '⚡ Requires Internet Connection': '⚡ इंटरनेट कनेक्शन आवश्यक',
      'Crop Database': 'फसल डेटाबेस',
      'Browse 94 crops with NPK calculator, growth stages, diseases & farming tips':
          'NPK कैलकुलेटर, विकास चरण, रोग और खेती के सुझावों के साथ 94 फसलें ब्राउज़ करें',
      'Weather Cache': 'मौसम कैश',
      'View previously loaded weather data when offline':
          'ऑफ़लाइन होने पर पहले लोड किया गया मौसम डेटा देखें',
      'Local Data Storage': 'स्थानीय डेटा संग्रहण',
      'Access SharedPreferences & locally cached information':
          'SharedPreferences और स्थानीय रूप से कैश की गई जानकारी एक्सेस करें',
      'NPK calculations for 94 crops, acre/gunta conversions - fully offline':
          '94 फसलों के लिए NPK गणना, एकड़/गुंठा रूपांतरण - पूरी तरह से ऑफ़लाइन',
      'Browse schemes, facilities & machinery info completely offline':
          'योजनाएं, सुविधाएं और मशीनरी जानकारी पूरी तरह से ऑफ़लाइन ब्राउज़ करें',
      'Finance & Insurance Info': 'वित्त और बीमा जानकारी',
      'Browse schemes, EMI calculator & insurance plans offline':
          'योजनाएं, EMI कैलकुलेटर और बीमा योजनाएं ऑफ़लाइन ब्राउज़ करें',
      'Pests & Diseases (AI)': 'कीट और रोग (AI)',
      'Stage-wise disease info for 94 crops - uses Gemini AI, needs internet':
          '94 फसलों के लिए चरणवार रोग जानकारी - Gemini AI का उपयोग करता है, इंटरनेट आवश्यक',
      'Pest Forecasting': 'कीट पूर्वानुमान',
      'AI pest predictions with weather data - uses Gemini & OpenWeather API':
          'मौसम डेटा के साथ AI कीट भविष्यवाणी - Gemini और OpenWeather API का उपयोग करता है',
      'AI soil analysis & recommendations - uses Gemini AI, save to Firestore':
          'AI मिट्टी विश्लेषण और सिफारिशें - Gemini AI का उपयोग करता है, Firestore में सहेजें',
      'AI Chatbot': 'AI चैटबॉट',
      'View chat history offline, new queries need Gemini AI':
          'चैट इतिहास ऑफ़लाइन देखें, नई क्वेरी के लिए Gemini AI आवश्यक',
      'Voice Assistant (Hey Agro AI)': 'वॉयस असिस्टेंट (Hey Agro AI)',
      'Speech recognition & Gemini AI responses - needs internet for Q&A':
          'स्पीच रिकग्निशन और Gemini AI प्रतिक्रियाएं - Q&A के लिए इंटरनेट आवश्यक',
      'Camera works offline, but image analysis requires Gemini API':
          'कैमरा ऑफ़लाइन काम करता है, लेकिन छवि विश्लेषण के लिए Gemini API आवश्यक',
      'AI Detection Analysis': 'AI पहचान विश्लेषण',
      'View past results offline, new detections require internet':
          'पिछले परिणाम ऑफ़लाइन देखें, नई पहचान के लिए इंटरनेट आवश्यक',
      'AI Crop Search': 'AI फसल खोज',
      'Database mode works offline (94 crops), AI generation needs internet':
          'डेटाबेस मोड ऑफ़लाइन काम करता है (94 फसलें), AI जनरेशन के लिए इंटरनेट आवश्यक',
      'Generate stage-wise plans with Gemini AI, save to Firestore - needs internet':
          'Gemini AI के साथ चरणवार योजनाएं बनाएं, Firestore में सहेजें - इंटरनेट आवश्यक',
      'Community Posts': 'समुदाय पोस्ट',
      'Draft posts offline, view/publish requires Firestore':
          'ड्राफ्ट पोस्ट ऑफ़लाइन, देखने/प्रकाशित करने के लिए Firestore आवश्यक',
      'Weather Intelligence': 'मौसम बुद्धिमत्ता',
      'Real-time weather from OpenWeather API - needs connection':
          'OpenWeather API से रियल-टाइम मौसम - कनेक्शन आवश्यक',
      'Crop Management': 'फसल प्रबंधन',
      'View local fields offline, sync with Firebase needs internet':
          'स्थानीय खेत ऑफ़लाइन देखें, Firebase के साथ सिंक के लिए इंटरनेट आवश्यक',
      'Agri Store (Product Catalog)': 'एग्री स्टोर (उत्पाद सूची)',
      'Browse 200+ products offline, place orders needs internet':
          '200+ उत्पाद ऑफ़लाइन ब्राउज़ करें, ऑर्डर देने के लिए इंटरनेट आवश्यक',
      'Nearby Stores & Map': 'आस-पास की दुकानें और मानचित्र',
      'Google Maps & Places API for real-time store locations - needs internet':
          'रियल-टाइम स्टोर स्थानों के लिए Google Maps और Places API - इंटरनेट आवश्यक',
      'Tip: All data entered offline will automatically sync when connection is restored':
          'सुझाव: ऑफ़लाइन दर्ज किया गया सभी डेटा कनेक्शन बहाल होने पर स्वचालित रूप से सिंक हो जाएगा',
      'Core features work fully offline. When internet is available, background sync will upload drafts and fetch recommendations.':
          'मुख्य सुविधाएं पूरी तरह से ऑफ़लाइन काम करती हैं। जब इंटरनेट उपलब्ध हो, तो पृष्ठभूमि सिंक ड्राफ्ट अपलोड करेगा और सिफारिशें लाएगा।',

      // Pest Forecasting Screen
      'Smart Pest Management': 'स्मार्ट कीट प्रबंधन',
      'AI Detection': 'एआई पहचान',
      'Dashboard': 'डैशबोर्ड',
      'Detection History': 'पहचान इतिहास',
      'View your past pest detections and treatments here.':
          'यहां अपने पिछले कीट पहचान और उपचार देखें।',
      'How to Use': 'उपयोग कैसे करें',
      '1. AI Detection': '1. एआई पहचान',
      'Take photos of affected plants for instant pest identification.':
          'त्वरित कीट पहचान के लिए प्रभावित पौधों की तस्वीरें लें।',
      '2. Dashboard': '2. डैशबोर्ड',
      'Monitor pest risk levels and get alerts.':
          'कीट जोखिम स्तर की निगरानी करें और अलर्ट प्राप्त करें।',
      '3. Treatment Guide': '3. उपचार गाइड',
      'Get treatment recommendations for common pests.':
          'सामान्य कीटों के लिए उपचार सिफारिशें प्राप्त करें।',
      '4. Prevention Calendar': '4. रोकथाम कैलेंडर',
      'Follow seasonal pest prevention schedule.':
          'मौसमी कीट रोकथाम कार्यक्रम का पालन करें।',
      '5. Organic Control': '5. जैविक नियंत्रण',
      'Learn natural pest control methods.':
          'प्राकृतिक कीट नियंत्रण विधियां सीखें।',
      'Loading...': 'लोड हो रहा है...',
      'Error taking photo:': 'फोटो लेने में त्रुटि:',
      'Error picking image:': 'छवि चुनने में त्रुटि:',
      'AI-Powered Pest Detection': 'एआई-संचालित कीट पहचान',
      'Instant pest identification with treatment recommendations':
          'उपचार सिफारिशों के साथ त्वरित कीट पहचान',
      '95% Accuracy': '95% सटीकता',
      'Instant Results': 'तत्काल परिणाम',
      'AI is identifying pests and diseases':
          'एआई कीटों और रोगों की पहचान कर रहा है',
      'Analysis Results': 'विश्लेषण परिणाम',
      'Failed to speak:': 'बोलने में विफल:',
      'Capture Image': 'छवि कैप्चर करें',
      'Take a clear photo of the affected plant parts':
          'प्रभावित पौधे के हिस्सों की स्पष्ट तस्वीर लें',
      'AI Analysis': 'एआई विश्लेषण',
      'Our AI identifies pests, diseases, and damage severity':
          'हमारा एआई कीट, रोग और क्षति की गंभीरता की पहचान करता है',
      'Get Treatment': 'उपचार प्राप्त करें',
      'Receive instant treatment and prevention recommendations':
          'तत्काल उपचार और रोकथाम सिफारिशें प्राप्त करें',
      'Current Pest Risk Level': 'वर्तमान कीट जोखिम स्तर',
      'Based on current weather conditions':
          'वर्तमान मौसम स्थितियों के आधार पर',
      'Detections': 'पहचान',
      'Alerts': 'अलर्ट',
      'Treatments': 'उपचार',
      'This Week': 'इस सप्ताह',
      'Seasonal Pests in Your Area': 'आपके क्षेत्र में मौसमी कीट',
      'Fall Armyworm': 'फॉल आर्मीवर्म',
      'Maize, Rice': 'मक्का, चावल',
      'Leaf Folder': 'लीफ फोल्डर',
      'Rice, Wheat': 'चावल, गेहूं',
      'Stem Borer': 'तना छेदक',
      'Rice, Sugarcane': 'चावल, गन्ना',
      'Aphids': 'एफिड्स',
      'Tomato, Cotton': 'टमाटर, कपास',
      'Whitefly': 'सफेद मक्खी',
      'Tomato, Chili': 'टमाटर, मिर्च',
      'Thrips': 'थ्रिप्स',
      'Onion, Cotton': 'प्याज, कपास',
      'Wheat, Mustard': 'गेहूं, सरसों',
      'Pod Borer': 'फली छेदक',
      'Chickpea, Pigeon pea': 'चना, अरहर',
      'Leaf Miner': 'लीफ माइनर',
      'Tomato, Potato': 'टमाटर, आलू',
      'Severity:': 'गंभीरता:',
      'Affected:': 'प्रभावित:',
      'Weather Impact': 'मौसम प्रभाव',
      'Temperature:': 'तापमान:',
      'Humidity:': 'आर्द्रता:',
      'Wind:': 'हवा:',
      'Loading real-time data...': 'वास्तविक समय डेटा लोड हो रहा है...',
      'HIGH': 'उच्च',
      'MEDIUM': 'मध्यम',
      'LOW': 'निम्न',
      'Loading weather data...': 'मौसम डेटा लोड हो रहा है...',
      'High humidity and warm temperature - Ideal for fungal diseases. Apply preventive fungicides.':
          'उच्च आर्द्रता और गर्म तापमान - फंगल रोगों के लिए आदर्श। निवारक कवकनाशी लगाएं।',
      'Very high humidity increases pest and disease risk. Monitor crops closely.':
          'बहुत अधिक आर्द्रता कीट और रोग जोखिम बढ़ाती है। फसलों की बारीकी से निगरानी करें।',
      'Recent heavy rain may increase pest activity. Inspect crops for damage.':
          'हाल की भारी बारिश कीट गतिविधि बढ़ा सकती है। क्षति के लिए फसलों का निरीक्षण करें।',
      'High winds detected. Delay pesticide application to avoid drift.':
          'तेज हवाएं पाई गईं। बहाव से बचने के लिए कीटनाशक छिड़काव में देरी करें।',
      'Very high temperature may stress crops. Maintain adequate irrigation.':
          'बहुत अधिक तापमान फसलों पर दबाव डाल सकता है। पर्याप्त सिंचाई बनाए रखें।',
      'Dry conditions with low wind - Good time for pesticide application.':
          'कम हवा के साथ शुष्क स्थितियां - कीटनाशक छिड़काव के लिए अच्छा समय।',
      'Weather conditions are favorable. Continue regular crop monitoring.':
          'मौसम की स्थिति अनुकूल है। नियमित फसल निगरानी जारी रखें।',
      'Common Pest Treatments': 'सामान्य कीट उपचार',
      'Curled leaves, sticky honeydew, stunted growth':
          'मुड़ी हुई पत्तियां, चिपचिपा मधुरस, बौनी वृद्धि',
      'Imidacloprid 17.8% SL @ 0.3 ml/liter':
          'इमिडाक्लोप्रिड 17.8% एसएल @ 0.3 मिली/लीटर',
      'Neem oil spray @ 5 ml/liter': 'नीम तेल स्प्रे @ 5 मिली/लीटर',
      'Yellow sticky traps, remove affected parts':
          'पीले चिपचिपे जाल, प्रभावित भागों को हटाएं',
      'Yellow leaves, sooty mold, premature leaf drop':
          'पीली पत्तियां, कालिख फफूंद, समय से पहले पत्ती गिरना',
      'Thiamethoxam 25% WG @ 0.2 gm/liter':
          'थायमेथोक्सम 25% डब्ल्यूजी @ 0.2 ग्राम/लीटर',
      'Garlic-chili spray, neem cake': 'लहसुन-मिर्च स्प्रे, नीम खली',
      'Use sticky traps, maintain field hygiene':
          'चिपचिपे जाल का उपयोग करें, खेत की स्वच्छता बनाए रखें',
      'Holes in leaves, frass presence, damaged fruits':
          'पत्तियों में छेद, मल की उपस्थिति, क्षतिग्रस्त फल',
      'Chlorantraniliprole 18.5% SC @ 0.3 ml/liter':
          'क्लोरेंट्रानिलिप्रोल 18.5% एससी @ 0.3 मिली/लीटर',
      'Bt spray, bird perches, hand picking':
          'बीटी स्प्रे, पक्षी बैठक, हाथ से चुनना',
      'Early sowing, pheromone traps': 'जल्दी बुवाई, फेरोमोन जाल',
      'Late Blight': 'लेट ब्लाइट',
      'Water-soaked lesions, white mold, rapid spread':
          'पानी भरे घाव, सफेद फफूंद, तेजी से फैलाव',
      'Mancozeb 75% WP @ 2.5 gm/liter':
          'मैनकोजेब 75% डब्ल्यूपी @ 2.5 ग्राम/लीटर',
      'Bordeaux mixture, proper drainage': 'बोर्डो मिश्रण, उचित जल निकासी',
      'Remove infected plants, avoid overhead irrigation':
          'संक्रमित पौधों को हटाएं, ऊपरी सिंचाई से बचें',
      '💊 Chemical Treatment': '💊 रासायनिक उपचार',
      '🌱 Organic Treatment': '🌱 जैविक उपचार',
      '🛡️ Preventive Measures': '🛡️ निवारक उपाय',
      'Seasonal Pest Prevention Schedule': 'मौसमी कीट रोकथाम कार्यक्रम',
      'January - March (Rabi Season)': 'जनवरी - मार्च (रबी मौसम)',
      'Install yellow sticky traps for whitefly monitoring':
          'सफेद मक्खी निगरानी के लिए पीले चिपचिपे जाल लगाएं',
      'Apply neem cake @ 200 kg/ha before sowing':
          'बुवाई से पहले नीम खली @ 200 किग्रा/हेक्टेयर लगाएं',
      'Deep plowing to expose hibernating pests':
          'शीतनिद्रा में रहने वाले कीटों को उजागर करने के लिए गहरी जुताई',
      'Remove crop residues to reduce pest breeding':
          'कीट प्रजनन को कम करने के लिए फसल अवशेष हटाएं',
      'April - June (Summer)': 'अप्रैल - जून (गर्मी)',
      'Deep summer plowing to kill soil pests':
          'मिट्टी के कीटों को मारने के लिए गहरी गर्मी की जुताई',
      'Clean field borders and remove weeds':
          'खेत की सीमाएं साफ करें और खरपतवार हटाएं',
      'Store seeds with neem leaves':
          'नीम की पत्तियों के साथ बीज संग्रहीत करें',
      'Set up light traps for moth monitoring':
          'पतंगे की निगरानी के लिए प्रकाश जाल लगाएं',
      'July - September (Kharif/Monsoon)': 'जुलाई - सितंबर (खरीफ/मानसून)',
      'Install pheromone traps @ 12/ha': 'फेरोमोन जाल @ 12/हेक्टेयर लगाएं',
      'Weekly scouting for pest eggs and larvae':
          'कीट अंडे और लार्वा के लिए साप्ताहिक निगरानी',
      'Apply Bt spray for caterpillar control':
          'इल्ली नियंत्रण के लिए बीटी स्प्रे लगाएं',
      'Maintain proper drainage to reduce diseases':
          'रोगों को कम करने के लिए उचित जल निकासी बनाए रखें',
      'October - December (Post-Monsoon)': 'अक्टूबर - दिसंबर (मानसून के बाद)',
      'Harvest crop residues immediately': 'फसल अवशेषों की तुरंत कटाई करें',
      'Spray Bordeaux mixture for disease prevention':
          'रोग रोकथाम के लिए बोर्डो मिश्रण का छिड़काव करें',
      'Set up bird perches @ 25/ha': 'पक्षी बैठक @ 25/हेक्टेयर लगाएं',
      'Apply organic mulch to suppress weeds':
          'खरपतवार को दबाने के लिए जैविक गीली घास लगाएं',
      'Natural Pest Control Methods': 'प्राकृतिक कीट नियंत्रण विधियां',
      'Neem-Based Solutions': 'नीम-आधारित समाधान',
      'Neem oil spray': 'नीम तेल स्प्रे',
      '• Mix 5 ml neem oil + 1 ml liquid soap per liter\n• Shake well before use':
          '• 5 मिली नीम तेल + 1 मिली तरल साबुन प्रति लीटर मिलाएं\n• उपयोग से पहले अच्छी तरह हिलाएं',
      'Spray early morning or evening on both sides of leaves':
          'सुबह या शाम को पत्तियों के दोनों तरफ छिड़काव करें',
      'Effective against aphids, whitefly, mites':
          'एफिड्स, सफेद मक्खी, माइट्स के खिलाफ प्रभावी',
      'Apply every 7-10 days': 'हर 7-10 दिनों में लगाएं',
      'Botanical Extracts': 'वनस्पति अर्क',
      'Garlic-Chili spray': 'लहसुन-मिर्च स्प्रे',
      '• Crush 100g garlic + 100g green chili\n• Soak in 1 liter water overnight\n• Strain and dilute 1:10':
          '• 100 ग्राम लहसुन + 100 ग्राम हरी मिर्च पीसें\n• 1 लीटर पानी में रात भर भिगोएं\n• छानें और 1:10 पतला करें',
      'Spray directly on pests': 'कीटों पर सीधे छिड़काव करें',
      'Repels aphids, caterpillars, beetles':
          'एफिड्स, इल्लियों, भृंगों को दूर भगाता है',
      'Weekly application': 'साप्ताहिक आवेदन',
      'Biological Control': 'जैविक नियंत्रण',
      'Beneficial insects': 'लाभकारी कीड़े',
      '• Introduce ladybugs for aphid control\n• Use Trichogramma wasps for egg parasitism\n• Attract lacewings with flowering plants':
          '• एफिड नियंत्रण के लिए लेडीबग्स पेश करें\n• अंडा परजीवीवाद के लिए ट्राइकोग्रामा तत्तैया का उपयोग करें\n• फूलों वाले पौधों से लेसविंग्स को आकर्षित करें',
      'Release during early morning': 'सुबह जल्दी छोड़ें',
      'Long-term pest suppression': 'दीर्घकालिक कीट दमन',
      'Release at pest onset': 'कीट की शुरुआत में छोड़ें',
      'Cultural Practices': 'सांस्कृतिक प्रथाएं',
      'Trap cropping & intercropping': 'ट्रैप क्रॉपिंग और इंटरक्रॉपिंग',
      '• Plant marigold borders\n• Intercrop with coriander, fennel\n• Use mustard as trap crop':
          '• गेंदे की सीमाएं लगाएं\n• धनिया, सौंफ के साथ अंतर फसल\n• सरसों को ट्रैप फसल के रूप में उपयोग करें',
      'Plant at field borders': 'खेत की सीमाओं पर लगाएं',
      'Diverts pests from main crop': 'मुख्य फसल से कीटों को हटाता है',
      'Every season': 'हर मौसम',
      'Physical Controls': 'भौतिक नियंत्रण',
      'Traps and barriers': 'जाल और बाधाएं',
      '• Yellow sticky traps @ 12/ha\n• Light traps for night-flying moths\n• Bird perches @ 25/ha':
          '• पीले चिपचिपे जाल @ 12/हेक्टेयर\n• रात में उड़ने वाले पतंगों के लिए प्रकाश जाल\n• पक्षी बैठक @ 25/हेक्टेयर',
      'Install before pest emergence': 'कीट उभरने से पहले लगाएं',
      'Reduces pest population': 'कीट आबादी को कम करता है',
      'Replace weekly': 'साप्ताहिक बदलें',
      '🔬 Preparation': '🔬 तैयारी',
      '🎯 Application': '🎯 आवेदन',
      '✅ Effectiveness': '✅ प्रभावशीलता',
      '📅 Frequency': '📅 आवृत्ति',

      // Disease Detail Screen
      'Get AI-Powered Diagnosis': 'एआई-संचालित निदान प्राप्त करें',
      'Take a photo of your crop for instant disease identification':
          'त्वरित रोग पहचान के लिए अपनी फसल की तस्वीर लें',

      // Pests and Diseases Screen
      'Pests & diseases': 'कीट और रोग',
      'Diseases By Stage': 'चरण के अनुसार रोग',
      'All pests and diseases that might appear in your crop at different stages.':
          'विभिन्न चरणों में आपकी फसल में दिखाई दे सकने वाले सभी कीट और रोग।',
      'Seedling Stage': 'बीज चरण',
      'Vegetative Stage': 'वनस्पति चरण',
      'Flowering Stage': 'फूल चरण',
      'Fruiting Stage': 'फल चरण',
      'Harvesting Stage': 'कटाई चरण',
      'Loading disease information...': 'रोग जानकारी लोड हो रही है...',
      'Failed to load diseases': 'रोग लोड करने में विफल',
      'No disease data available': 'कोई रोग डेटा उपलब्ध नहीं',
      'Tap for details': 'विवरण के लिए टैप करें',
      'Crop diagnosis': 'फसल निदान',
      'Identify your crop\'s issue in a few seconds':
          'कुछ सेकंड में अपनी फसल की समस्या की पहचान करें',
      'Quickly identify the exact problem with your crop.':
          'अपनी फसल की सही समस्या को जल्दी से पहचानें।',
      'Start Diagnosis': 'निदान शुरू करें',
      'Start Crop Diagnosis': 'फसल निदान शुरू करें',
      'This will open the camera to capture images of your crop for AI-powered disease identification.':
          'यह एआई-संचालित रोग पहचान के लिए आपकी फसल की छवियां लेने के लिए कैमरा खोलेगा।',

      // Pests Diseases Alerts Screen
      'Pest & Disease Management': 'कीट और रोग प्रबंधन',
      'Active Alerts': 'सक्रिय अलर्ट',
      'Current Risk Level': 'वर्तमान जोखिम स्तर',
      'No active weather alerts. Conditions are favorable.':
          'कोई सक्रिय मौसम अलर्ट नहीं। स्थितियां अनुकूल हैं।',
      'Weather-Based Alerts': 'मौसम-आधारित अलर्ट',
      'Seasonal Alerts': 'मौसमी अलर्ट',
      'Select Your Crop': 'अपनी फसल चुनें',
      'Common Pests & Diseases in ': 'सामान्य कीट और रोग ',
      'Pest Identification Tips': 'कीट पहचान युक्तियाँ',
      'Check the underside of leaves for eggs and larvae':
          'अंडे और लार्वा के लिए पत्तियों के नीचे की जाँच करें',
      'Look for feeding damage patterns on leaves and stems':
          'पत्तियों और तनों पर खाने के नुकसान के पैटर्न देखें',
      'Observe plant wilting or discoloration':
          'पौधे मुरझाने या रंग बदलने का निरीक्षण करें',
      'Take photos for comparison with pest guides':
          'कीट गाइड के साथ तुलना के लिए फोटो लें',
      'Monitor at different times (morning, evening)':
          'विभिन्न समय पर निगरानी करें (सुबह, शाम)',
      'Use sticky traps for small flying insects':
          'छोटे उड़ने वाले कीड़ों के लिए चिपचिपे जाल का उपयोग करें',
      'Scout twice per week': 'सप्ताह में दो बार स्काउट करें',
      'Scout 2-3 times per week': 'सप्ताह में 2-3 बार स्काउट करें',
      'Scout daily (critical period)': 'रोजाना स्काउट करें (महत्वपूर्ण अवधि)',
      'Grain Filling': 'अनाज भरना',
      'Scout 3 times per week': 'सप्ताह में 3 बार स्काउट करें',
      'Best time: Early morning (6-9 AM) or late evening (4-6 PM)':
          'सर्वोत्तम समय: सुबह जल्दी (6-9 AM) या देर शाम (4-6 PM)',
      'Showing treatments for: ': 'उपचार दिखा रहा है: ',
      'Treatment Methods': 'उपचार विधियाँ',
      'Choose the right treatment based on severity and preferences':
          'गंभीरता और प्राथमिकताओं के आधार पर सही उपचार चुनें',
      'Cultural Control': 'सांस्कृतिक नियंत्रण',
      'Crop rotation to break pest life cycles':
          'कीट जीवन चक्र तोड़ने के लिए फसल चक्र',
      'Proper field sanitation and weed removal':
          'उचित खेत स्वच्छता और खरपतवार हटाना',
      'Maintain optimal plant spacing for air circulation':
          'वायु संचार के लिए इष्टतम पौधा रिक्ति बनाए रखें',
      'Remove and destroy infected plants':
          'संक्रमित पौधों को हटाएं और नष्ट करें',
      'Use certified disease-free seeds':
          'प्रमाणित रोग-मुक्त बीजों का उपयोग करें',
      'Adjust planting time to avoid peak pest periods':
          'शिखर कीट अवधि से बचने के लिए रोपण समय समायोजित करें',
      'Best for: Prevention and long-term management':
          'सर्वोत्तम: रोकथाम और दीर्घकालिक प्रबंधन',
      'Release natural predators (ladybugs, parasitic wasps)':
          'प्राकृतिक शिकारियों को छोड़ें (लेडीबग, परजीवी ततैया)',
      'Use Bacillus thuringiensis (Bt) for caterpillars':
          'कैटरपिलर के लिए बैसिलस थुरिंजेंसिस (Bt) का उपयोग करें',
      'Apply Trichoderma for soil-borne diseases':
          'मिट्टी जनित रोगों के लिए ट्राइकोडर्मा लगाएं',
      'Introduce beneficial nematodes': 'लाभकारी नेमाटोड शुरू करें',
      'Use neem-based products': 'नीम-आधारित उत्पादों का उपयोग करें',
      'Apply bio-pesticides from agricultural stores':
          'कृषि स्टोर से जैव कीटनाशक लगाएं',
      'Best for: Organic farming and early-stage infestations':
          'सर्वोत्तम: जैविक खेती और प्रारंभिक चरण संक्रमण',
      'Chemical Control': 'रासायनिक नियंत्रण',
      'Use only when pest population exceeds economic threshold':
          'केवल तभी उपयोग करें जब कीट जनसंख्या आर्थिक सीमा से अधिक हो',
      'Follow recommended dosage strictly':
          'अनुशंसित खुराक का सख्ती से पालन करें',
      'Rotate different chemical groups to avoid resistance':
          'प्रतिरोध से बचने के लिए विभिन्न रासायनिक समूहों को घुमाएं',
      'Observe Pre-Harvest Interval (PHI) period':
          'प्री-हार्वेस्ट इंटरवल (PHI) अवधि का पालन करें',
      'Wear protective equipment during application':
          'आवेदन के दौरान सुरक्षात्मक उपकरण पहनें',
      'Best for: Severe infestations requiring quick action':
          'सर्वोत्तम: तेज कार्रवाई की आवश्यकता वाले गंभीर संक्रमण',
      'Always consult agricultural expert before chemical use':
          'रासायनिक उपयोग से पहले हमेशा कृषि विशेषज्ञ से परामर्श करें',
      'Recommended Sequence:': 'अनुशंसित क्रम:',
      'Start with cultural control methods':
          'सांस्कृतिक नियंत्रण विधियों से शुरू करें',
      'Add biological control if needed':
          'यदि आवश्यक हो तो जैविक नियंत्रण जोड़ें',
      'Use chemicals only as last resort':
          'केवल अंतिम उपाय के रूप में रसायनों का उपयोग करें',
      'Monitor effectiveness and adjust':
          'प्रभावशीलता की निगरानी करें और समायोजित करें',
      '💡 Tip: Combining methods is more effective than relying on one approach':
          '💡 सुझाव: विधियों को संयोजित करना एक दृष्टिकोण पर निर्भर रहने से अधिक प्रभावी है',
      'Wear protective gear (mask, gloves, long sleeves)':
          'सुरक्षात्मक गियर पहनें (मास्क, दस्ताने, लंबी आस्तीन)',
      'Never eat, drink, or smoke during application':
          'आवेदन के दौरान कभी न खाएं, न पिएं, न धूम्रपान करें',
      'Store pesticides safely away from children and animals':
          'कीटनाशकों को बच्चों और जानवरों से दूर सुरक्षित रूप से रखें',
      'Dispose of empty containers properly': 'खाली कंटेनरों को ठीक से निपटाएं',
      'Follow label instructions exactly': 'लेबल निर्देशों का सटीक पालन करें',
      'Observe re-entry intervals after spraying':
          'छिड़काव के बाद पुनः प्रवेश अंतराल का पालन करें',
      'Wash hands and clothes thoroughly after use':
          'उपयोग के बाद हाथ और कपड़े अच्छी तरह धोएं',
      'Prevention & Best Practices': 'रोकथाम और सर्वोत्तम प्रथाएं',
      'Proactive measures to keep your crops healthy':
          'अपनी फसलों को स्वस्थ रखने के लिए सक्रिय उपाय',
      'Monitor crops regularly for early pest detection':
          'प्रारंभिक कीट पहचान के लिए फसलों की नियमित निगरानी करें',
      'Use biological control methods when possible':
          'जब संभव हो जैविक नियंत्रण विधियों का उपयोग करें',
      'Rotate crops to break pest cycles':
          'कीट चक्र तोड़ने के लिए फसलों को घुमाएं',
      'Maintain field hygiene and remove crop residues':
          'खेत की स्वच्छता बनाए रखें और फसल अवशेष हटाएं',
      'Use resistant crop varieties': 'प्रतिरोधी फसल किस्मों का उपयोग करें',
      'Weather-Based Precautions': 'मौसम-आधारित सावधानियां',
      'High humidity increases fungal disease risk':
          'उच्च आर्द्रता कवक रोग जोखिम बढ़ाती है',
      'Warm temperatures favor pest reproduction':
          'गर्म तापमान कीट प्रजनन के लिए अनुकूल है',
      'Avoid irrigation before rain to reduce moisture':
          'नमी कम करने के लिए बारिश से पहले सिंचाई से बचें',
      'Check weather forecasts before spraying':
          'छिड़काव से पहले मौसम पूर्वानुमान जांचें',
      'Increase vigilance during favorable pest conditions':
          'अनुकूल कीट परिस्थितियों के दौरान सतर्कता बढ़ाएं',
      'Scout fields at least twice per week':
          'सप्ताह में कम से कम दो बार खेतों की जांच करें',
      'Check different areas, not just field edges':
          'केवल खेत के किनारे नहीं, विभिन्न क्षेत्रों की जांच करें',
      'Look for early symptoms and pest egg masses':
          'प्रारंभिक लक्षण और कीट अंडे के समूह देखें',
      'Use pheromone traps for monitoring':
          'निगरानी के लिए फेरोमोन जाल का उपयोग करें',
      'Keep detailed records with photos': 'फोटो के साथ विस्तृत रिकॉर्ड रखें',
      'Identify the pest/disease accurately before treatment':
          'उपचार से पहले कीट/रोग की सटीक पहचान करें',
      'Use recommended pesticide doses only':
          'केवल अनुशंसित कीटनाशक खुराक का उपयोग करें',
      'Follow safety precautions and PHI periods':
          'सुरक्षा सावधानियों और PHI अवधि का पालन करें',
      'Prefer organic options when infestation is low':
          'जब संक्रमण कम हो तो जैविक विकल्प पसंद करें',
      'Monitor treatment effectiveness': 'उपचार प्रभावशीलता की निगरानी करें',
      'Seasonal Pest Calendar': 'मौसमी कीट कैलेंडर',
      'Monsoon (Jun-Sep)': 'मानसून (जून-सितंबर)',
      'High risk Fungal diseases, stem borers, leaf folders':
          'उच्च जोखिम कवक रोग, तना छेदक, पत्ती मोड़ने वाले',
      'Winter (Oct-Feb)': 'सर्दी (अक्टूबर-फरवरी)',
      'Monitor Aphids, mites, bacterial diseases':
          'एफिड्स, माइट्स, बैक्टीरियल रोगों की निगरानी करें',
      'Summer (Mar-May)': 'गर्मी (मार्च-मई)',
      'Watch for Thrips, whiteflies, viral diseases':
          'थ्रिप्स, सफेद मक्खियों, वायरल रोगों के लिए देखें',
      'Small brown insects (3-4mm) found on lower stem. Nymphs are greenish-white, adults have dark brown color.':
          'निचले तने पर पाए जाने वाले छोटे भूरे कीड़े (3-4mm)। निम्फ हरे-सफेद होते हैं, वयस्क गहरे भूरे रंग के होते हैं।',
      'Look for dead heart in early stage or white ear in later stages. Moth lays eggs on leaf blades.':
          'प्रारंभिक चरण में मृत हृदय या बाद के चरणों में सफेद कान देखें। पतंगा पत्ती के ब्लेड पर अंडे देती है।',
      'Longitudinal leaf folding with white streaks. Small greenish caterpillars inside folded leaves.':
          'सफेद धारियों के साथ अनुदैर्ध्य पत्ती मोड़ना। मुड़ी हुई पत्तियों के अंदर छोटे हरे रंग के कैटरपिलर।',
      'Small soft-bodied insects (1-2mm) in clusters on leaves and stems. Colors vary from green to black.':
          'पत्तियों और तनों पर समूहों में छोटे नरम शरीर वाले कीड़े (1-2mm)। रंग हरे से काले तक भिन्न होते हैं।',
      'Large caterpillars (30-40mm) feeding on bolls. Look for circular holes in bolls with entry/exit points.':
          'बोल्स पर खाने वाले बड़े कैटरपिलर (30-40mm)। प्रवेश/निकास बिंदुओं के साथ बोल्स में गोलाकार छेद देखें।',
      'Large caterpillars with distinctive inverted Y on head. Feed on leaves creating ragged holes.':
          'सिर पर विशिष्ट उल्टे Y के साथ बड़े कैटरपिलर। पत्तियों पर खाते हुए फटे छेद बनाते हैं।',
      'Visual inspection required for accurate identification.':
          'सटीक पहचान के लिए दृश्य निरीक्षण आवश्यक है।',
      'Yellowing and drying of plants (hopper burn). Stunted growth. Plants appear burnt from bottom.':
          'पौधों का पीला पड़ना और सूखना (होपर बर्न)। बौनी वृद्धि। पौधे नीचे से जले हुए दिखाई देते हैं।',
      'Dead heart in vegetative stage, white ear in reproductive stage. Stem tunneling visible on splitting.':
          'वानस्पतिक चरण में मृत हृदय, प्रजनन चरण में सफेद कान। विभाजन पर तने की सुरंग दिखाई देती है।',
      'Longitudinal folding of leaves. White transparent patches on leaves. Reduced photosynthesis.':
          'पत्तियों की अनुदैर्ध्य तह। पत्तियों पर सफेद पारदर्शी धब्बे। कम प्रकाश संश्लेषण।',
      'Leaf curling and yellowing. Sticky honeydew secretion. Stunted plant growth. Transmits viral diseases.':
          'पत्ती मुड़ना और पीला होना। चिपचिपा हनीड्यू स्राव। बौनी पौधे की वृद्धि। वायरल रोग संचारित करता है।',
      'Damaged bolls with holes. Shedding of squares and bolls. Reduced yield and quality.':
          'छेद वाले क्षतिग्रस्त बोल्स। वर्गों और बोल्स का झड़ना। कम उपज और गुणवत्ता।',
      'Ragged holes in leaves. Defoliation in severe cases. Frass (caterpillar droppings) visible.':
          'पत्तियों में फटे छेद। गंभीर मामलों में पत्ती झड़ना। फ्रास (कैटरपिलर की बूंदें) दिखाई देती हैं।',
      'Monitor for abnormal plant behavior.':
          'असामान्य पौधे के व्यवहार की निगरानी करें।',
      'Peak during monsoon (July-September). Builds up in warm humid weather.':
          'मानसून के दौरान चरम (जुलाई-सितंबर)। गर्म आर्द्र मौसम में बनता है।',
      'All seasons but peaks in July-August and November-December.':
          'सभी मौसम लेकिन जुलाई-अगस्त और नवंबर-दिसंबर में चरम पर।',
      'Peak during vegetative stage (July-September). Favored by high humidity.':
          'वानस्पतिक चरण के दौरान चरम (जुलाई-सितंबर)। उच्च आर्द्रता द्वारा पसंदीदा।',
      'Winter and spring (November-March). Populations increase in cooler weather.':
          'सर्दी और वसंत (नवंबर-मार्च)। ठंडे मौसम में आबादी बढ़ती है।',
      'Peak during flowering and boll formation (August-October).':
          'फूल और बोल निर्माण के दौरान चरम (अगस्त-अक्टूबर)।',
      'Year-round but peaks in monsoon (June-September). Rapid multiplication in warm weather.':
          'साल भर लेकिन मानसून में चरम (जून-सितंबर)। गर्म मौसम में तेजी से गुणा।',
      'Monitor throughout growing season.': 'पूरे बढ़ते मौसम में निगरानी करें।',
      'ETL: 10-15 hoppers per hill. Monitor weekly during vulnerable stages.':
          'ETL: प्रति पहाड़ी 10-15 होपर। कमजोर चरणों के दौरान साप्ताहिक निगरानी करें।',
      'ETL: 5% dead hearts or 2 egg masses per sq meter. Early action prevents damage.':
          'ETL: 5% मृत हृदय या प्रति वर्ग मीटर 2 अंडे समूह। प्रारंभिक कार्रवाई नुकसान को रोकती है।',
      'ETL: 1-2 fresh damaged leaves per hill. Monitor at tillering and flowering.':
          'ETL: प्रति पहाड़ी 1-2 ताजा क्षतिग्रस्त पत्तियां। कल्ले और फूलने पर निगरानी करें।',
      'ETL: 50-60 aphids per plant or presence on 10% plants. Check young plants regularly.':
          'ETL: प्रति पौधा 50-60 एफिड या 10% पौधों पर उपस्थिति। युवा पौधों की नियमित जांच करें।',
      'ETL: 8-10 larvae per 100 plants or 10% damaged squares/bolls. Critical at flowering.':
          'ETL: 100 पौधों पर 8-10 लार्वा या 10% क्षतिग्रस्त वर्ग/बोल्स। फूलने पर महत्वपूर्ण।',
      'ETL: 5% plants with fresh damage or 1 larva per 10 plants. Early detection crucial.':
          'ETL: 5% ताजा नुकसान वाले पौधे या 10 पौधों पर 1 लार्वा। प्रारंभिक पहचान महत्वपूर्ण।',
      'Consult local agricultural expert for threshold levels.':
          'सीमा स्तरों के लिए स्थानीय कृषि विशेषज्ञ से परामर्श करें।',
      'High risk conditions detected. Immediate monitoring recommended.':
          'उच्च जोखिम की स्थिति का पता लगा। तत्काल निगरानी की सिफारिश की जाती है।',
      'Moderate risk. Regular field scouting advised.':
          'मध्यम जोखिम। नियमित क्षेत्र स्काउटिंग की सलाह दी जाती है।',
      'Low risk. Continue routine monitoring.':
          'कम जोखिम। नियमित निगरानी जारी रखें।',
      'Weather Data Loading': 'मौसम डेटा लोड हो रहा है',
      'Fetching weather information for your location...':
          'आपके स्थान के लिए मौसम की जानकारी प्राप्त की जा रही है...',
      'High Humidity Alert': 'उच्च आर्द्रता अलर्ट',
      'Humidity above 85%. Increased risk of fungal diseases like blast and sheath blight.':
          '85% से अधिक आर्द्रता। ब्लास्ट और शीथ ब्लाइट जैसे कवक रोगों का बढ़ा हुआ जोखिम।',
      'Heavy Rain Expected': 'भारी बारिश की उम्मीद',
      'Significant rainfall expected in next 24 hours. Delay pesticide application.':
          'अगले 24 घंटों में महत्वपूर्ण वर्षा की उम्मीद है। कीटनाशक अनुप्रयोग में देरी करें।',
      'High Temperature': 'उच्च तापमान',
      'Temperature above 35°C. Thrips and mites activity may increase.':
          '35°C से ऊपर तापमान। थ्रिप्स और माइट्स गतिविधि बढ़ सकती है।',
      'Windy Conditions': 'हवादार परिस्थितियां',
      'High wind speed. Not ideal for pesticide spraying.':
          'तेज हवा की गति। कीटनाशक छिड़काव के लिए आदर्श नहीं।',
      'Favorable Conditions': 'अनुकूल परिस्थितियां',
      'Weather conditions are currently favorable for crop health.':
          'मौसम की स्थिति वर्तमान में फसल स्वास्थ्य के लिए अनुकूल है।',
      'Peak season for stem borer. Monitor for dead hearts and egg masses.':
          'तना छेदक के लिए चरम मौसम। मृत हृदय और अंडे समूहों की निगरानी करें।',
      'Monsoon season increases BPH risk. Check for hopper burn symptoms.':
          'मानसून का मौसम BPH जोखिम बढ़ाता है। होपर बर्न लक्षणों की जांच करें।',
      'Favorable conditions for leaf folder. Inspect folded leaves regularly.':
          'पत्ती मोड़ने वाले के लिए अनुकूल परिस्थितियां। मुड़ी हुई पत्तियों का नियमित निरीक्षण करें।',
      'Winter season favorable for aphids. Monitor young plants closely.':
          'सर्दियों का मौसम एफिड्स के लिए अनुकूल। युवा पौधों की बारीकी से निगरानी करें।',
      'Secondary peak for stem borer. Continue monitoring.':
          'तना छेदक के लिए द्वितीयक चरम। निगरानी जारी रखें।',
      'Summer heat can increase thrips population. Check leaf undersides.':
          'गर्मी की गर्मी थ्रिप्स आबादी बढ़ा सकती है। पत्तियों के नीचे की जांच करें।',
      'Dry conditions may favor mite buildup. Maintain field hygiene.':
          'सूखी परिस्थितियां माइट बिल्डअप के लिए अनुकूल हो सकती हैं। खेत की स्वच्छता बनाए रखें।',
      'Identification': 'पहचान',
      'Symptoms & Damage': 'लक्षण और नुकसान',
      'Peak Season': 'चरम मौसम',
      'Economic Threshold': 'आर्थिक सीमा',

      // AgroAI Info Screen
      'About AgroAI': 'AgroAI के बारे में',
      'Voice Settings': 'आवाज सेटिंग्स',
      'AgroAI Pro helps you make better farming decisions with these powerful features:':
          'AgroAI Pro इन शक्तिशाली सुविधाओं के साथ बेहतर खेती निर्णय लेने में मदद करता है:',
      'Skip Introduction': 'परिचय छोड़ें',
      'Powered by Google Gemini AI': 'Google Gemini AI द्वारा संचालित',
      'Advanced AI technology to support farmers':
          'किसानों का समर्थन करने के लिए उन्नत AI तकनीक',
      'Smart Crop Advisory': 'स्मार्ट फसल सलाह',
      'Disease Detection': 'रोग पहचान',
      'Finance & Insurance': 'वित्त और बीमा',
      'Agricultural Marketplace': 'कृषि बाज़ार',
      'AI-powered recommendations for your crops':
          'आपकी फसलों के लिए AI-संचालित सिफारिशें',
      'Ask questions and get instant answers': 'सवाल पूछें और तुरंत जवाब पाएं',
      'Identify crop diseases from photos': 'फोटो से फसल रोगों की पहचान करें',
      'Real-time weather forecasts': 'रियल-टाइम मौसम पूर्वानुमान',
      'Live agricultural market rates': 'लाइव कृषि बाजार दरें',
      'Loan and insurance information': 'ऋण और बीमा जानकारी',
      'Access to farmer welfare programs': 'किसान कल्याण कार्यक्रमों तक पहुंच',
      'Buy seeds, fertilizers, and equipment': 'बीज, उर्वरक और उपकरण खरीदें',
      'Choose Your Voice Assistant': 'अपना आवाज सहायक चुनें',
      'Select a voice for your AI assistant:':
          'अपने AI सहायक के लिए एक आवाज चुनें:',
      'Female Voices': 'महिला आवाजें',
      'Male Voices': 'पुरुष आवाजें',
      'Debug Voices': 'डिबग आवाजें',
      'Available Voices on Device': 'डिवाइस पर उपलब्ध आवाजें',
      'No voices found on this device': 'इस डिवाइस पर कोई आवाज नहीं मिली',
      'Sophia': 'सोफिया',
      'Elegant and natural voice ⭐ (Recommended)':
          'सुरुचिपूर्ण और प्राकृतिक आवाज ⭐ (अनुशंसित)',
      'Sarah': 'सारा',
      'Warm and friendly voice': 'गर्म और मैत्रीपूर्ण आवाज',
      'Alexander': 'अलेक्जेंडर',
      'Natural and mature male ⭐ (Recommended)':
          'प्राकृतिक और परिपक्व पुरुष ⭐ (अनुशंसित)',
      'David': 'डेविड',
      'Deep bass and authoritative 🎙️': 'गहरा बास और आधिकारिक 🎙️',
      'Voice changed to': 'आवाज बदली गई',
      '(Neural2 Premium)': '(न्यूरल2 प्रीमियम)',
      '- Listen to the full test': '- पूरा परीक्षण सुनें',
      'Error changing voice:': 'आवाज बदलने में त्रुटि:',
      'Error loading voices:': 'आवाजें लोड करने में त्रुटि:',
      'Hello farmer! I am': 'नमस्ते किसान! मैं हूं',
      ', your AgroAI Pro assistant with a deep and clear male voice. I am here to help you with all your farming needs, from crop advisory to weather forecasting, disease detection to market prices. My voice is designed to be natural and easy to understand. You can ask me any question about farming, and I will provide detailed answers. Let me know if you need any assistance with your agricultural activities.':
          ', आपका AgroAI Pro सहायक गहरी और स्पष्ट पुरुष आवाज के साथ। मैं आपकी सभी खेती की जरूरतों में मदद करने के लिए यहां हूं, फसल सलाह से लेकर मौसम पूर्वानुमान, रोग पहचान से बाजार मूल्य तक। मेरी आवाज प्राकृतिक और समझने में आसान बनाई गई है। आप मुझसे खेती के बारे में कोई भी सवाल पूछ सकते हैं, और मैं विस्तृत उत्तर प्रदान करूंगा। अगर आपको अपनी कृषि गतिविधियों में किसी सहायता की आवश्यकता हो तो मुझे बताएं।',
      'Hello! I am': 'नमस्ते! मैं हूं',
      ', your friendly AgroAI Pro assistant. I have a warm and natural voice to help you with all your farming needs. Whether you need crop advice, weather updates, disease detection, or market information, I am here to assist you. My voice is clear and easy to understand, making it perfect for getting quick farming information. Feel free to ask me anything about agriculture!':
          ', आपकी मैत्रीपूर्ण AgroAI Pro सहायक। मेरे पास आपकी सभी खेती की जरूरतों में मदद करने के लिए एक गर्म और प्राकृतिक आवाज है। चाहे आपको फसल सलाह, मौसम अपडेट, रोग पहचान या बाजार जानकारी की आवश्यकता हो, मैं आपकी सहायता के लिए यहां हूं। मेरी आवाज स्पष्ट और समझने में आसान है, जो त्वरित खेती जानकारी प्राप्त करने के लिए एकदम सही है। कृषि के बारे में मुझसे कुछ भी पूछने के लिए स्वतंत्र महसूस करें!',

      // Field Profit Estimator Screen - Additional
      '1. Select your crop and enter field area\n\n2. Enter expected yield and selling price\n\n3. Review pre-filled average costs or customize them\n\n4. View profit analysis and recommendations\n\n💡 All costs are per acre. Total costs are calculated automatically.':
          '1. अपनी फसल चुनें और खेत का क्षेत्र दर्ज करें\n\n2. अपेक्षित उपज और बिक्री मूल्य दर्ज करें\n\n3. पूर्व-भरी हुई औसत लागतों की समीक्षा करें या उन्हें अनुकूलित करें\n\n4. लाभ विश्लेषण और सिफारिशें देखें\n\n💡 सभी लागतें प्रति एकड़ हैं। कुल लागतें स्वचालित रूप से गणना की जाती हैं।',
      '⚠️ Your estimated costs exceed revenue. Consider reducing costs or improving yield.':
          '⚠️ आपकी अनुमानित लागत राजस्व से अधिक है। लागत कम करने या उपज में सुधार पर विचार करें।',
      'Year-round': 'साल भर',
      'Melon': 'खरबूजा',
      'Muskmelon': 'खरबूजा',
      'Dragon Fruit': 'ड्रैगन फ्रूट',
      'Currant': 'करंट',
      'Cherry': 'चेरी',
      'Apricot': 'खुबानी',
      'Sapota': 'चीकू',
      'Custard Apple': 'सीताफल',
      'Jackfruit': 'कटहल',
      'Litchi': 'लीची',
      'Bottle Gourd': 'लौकी',
      'Bitter Gourd': 'करेला',
      'Ridge Gourd': 'तोरी',
      'Zucchini': 'तोरी',
      'Green Chilli': 'हरी मिर्च',
      'Capsicum': 'शिमला मिर्च',
      'Sugar Beet': 'चुकंदर',
      'Ratoon Sugarcane': 'पेड़ी गन्ना',
      'Peanut (Groundnut)': 'मूंगफली',
      'Pistachio': 'पिस्ता',
      'Olive': 'जैतून',
      'Dry Chilli': 'सूखी मिर्च',
      'Paddy': 'धान',
      'Sorghum': 'ज्वार',
      'Sweet Potato': 'शकरकंद',
      'Pea': 'मटर',
      'Green Pea': 'हरी मटर',
      'Red Gram': 'लाल अरहर',
      'Bengal Gram': 'बंगाल चना',
      'Chickpea & Gram': 'चना और दाल',
      'Beans': 'सेम',
      'Peas': 'मटर',
      'Beetroot': 'चुकंदर',
      'Jute': 'जूट',
      'Rubber': 'रबर',
      'Arecanut': 'सुपारी',
      'Black Pepper': 'काली मिर्च',
      'Cardamom': 'इलायची',
      'Coriander Seed': 'धनिया के बीज',
      'Fennel': 'सौंफ',
      'Fenugreek Seed': 'मेथी के बीज',
      'Ajwain': 'अजवाइन',
      'Safflower': 'कुसुम',
      'Linseed': 'अलसी',
      'Niger': 'रामतिल',
      'Oat': 'जई',
      'Black Gram': 'उड़द',
      'Green Gram': 'मूंग',
      'Lentil': 'मसूर',
      'Napier Hybrid': 'नेपियर हाइब्रिड',
      'Chrysanthemum': 'गुलदाउदी',
      'Rose': 'गुलाब',
      'Marigold': 'गेंदा',

      // Reminders Screen
      'Reminders': 'अनुस्मारक',
      'No reminders scheduled': 'कोई अनुस्मारक निर्धारित नहीं',
      'No metadata': 'कोई मेटाडेटा नहीं',
      'No occurrences': 'कोई घटना नहीं',
      'Reminders updated': 'अनुस्मारक अपडेट किए गए',
      'Start:': 'प्रारंभ:',
      'Pick': 'चुनें',
      'Repeat:': 'दोहराएं:',
      'Mon': 'सोम',
      'Tue': 'मंगल',
      'Wed': 'बुध',
      'Thu': 'गुरु',
      'Fri': 'शुक्र',
      'Sat': 'शनि',
      'Sun': 'रवि',
      'Recurrence:': 'पुनरावृत्ति:',
      'Count:': 'संख्या:',
      'Scheduled reminder': 'निर्धारित अनुस्मारक',
      'daily': 'दैनिक',
      'every2': 'प्रत्येक 2 दिन',
      'weekdays': 'कार्यदिवस',

      // Settings Screen
      'Notifications': 'सूचनाएं',
      'AI & Integrations': 'AI और एकीकरण',
      'Application': 'एप्लिकेशन',
      'Voice assistant': 'वॉइस सहायक',
      'Spoken guidance across the app': 'ऐप में बोली जाने वाली मार्गदर्शन',
      'voice_enabled': 'वॉइस सहायक सक्षम',
      'voice_disabled': 'वॉइस सहायक अक्षम',
      'Select your language': 'अपनी भाषा चुनें',
      'App country': 'ऐप देश',
      'India': 'भारत',
      'Information about my crops': 'मेरी फसलों के बारे में जानकारी',
      'Popular Posts': 'लोकप्रिय पोस्ट',
      'Answer to your post': 'आपकी पोस्ट का जवाब',
      'Upvote to your post': 'आपकी पोस्ट को अपवोट',
      'New Follower!': 'नया फॉलोअर!',
      'Post from someone you follow': 'आपके फॉलो किए गए व्यक्ति की पोस्ट',
      'Comment from someone you follow': 'आपके फॉलो किए गए व्यक्ति की टिप्पणी',
      'Use Plant.id for photo identification':
          'फोटो पहचान के लिए Plant.id का उपयोग करें',
      'Enable iNaturalist CV upload': 'iNaturalist CV अपलोड सक्षम करें',
      'iNaturalist OAuth Token': 'iNaturalist OAuth टोकन',
      'Optional. Stored locally to authorize CV uploads.':
          'वैकल्पिक। CV अपलोड को अधिकृत करने के लिए स्थानीय रूप से संग्रहीत।',
      'Weather temperature units': 'मौसम तापमान इकाइयाँ',
      'Choose your preferred weather temperature unit. Current is':
          'अपनी पसंदीदा मौसम तापमान इकाई चुनें। वर्तमान है',
      'Fahrenheit': 'फ़ारेनहाइट',
      'No Google Analytics': 'Google Analytics नहीं',
      'No Crash Reporting': 'क्रैश रिपोर्टिंग नहीं',

      // Quickstart Screen
      'Quickstart': 'त्वरित प्रारंभ',
      'Welcome to AgroAI Pro!': 'AgroAI Pro में आपका स्वागत है!',
      '• Capture crop photos to get instant AI analysis.':
          '• तुरंत AI विश्लेषण पाने के लिए फसल की तस्वीरें लें।',
      '• Use Pest Forecasting to plan protection in advance.':
          '• सुरक्षा की योजना बनाने के लिए कीट पूर्वानुमान का उपयोग करें।',
      '• Sync when online from the Offline screen to save data.':
          '• डेटा सहेजने के लिए ऑफलाइन स्क्रीन से ऑनलाइन होने पर सिंक करें।',
      'Explore the tabs to discover more features.':
          'अधिक सुविधाओं को खोजने के लिए टैब्स देखें।',
    },
    'kn': {
      'Home': 'ಮುಖಪುಟ',
      'Assistant': 'ಸಹಾಯಕ',
      'Market': 'ಮಾರುಕಟ್ಟೆ',
      'Analytics': 'ವಿಶ್ಲೇಷಣೆ',
      'Community': 'ಸಮುದಾಯ',
      'AI Assistant': 'ಎಐ ಸಹಾಯಕ',
      'Marketplace': 'ಮಾರುಕಟ್ಟೆ',
      'Profile': 'ಪ್ರೊಫೈಲ್',
      'Sign out': 'ಸೈನ್ ಔಟ್',
      'Sign out?': 'ಸೈನ್ ಔಟ್ ಮಾಡುವುದೇ?',
      'You will be returned to the sign-in screen.':
          'ನೀವು ಸೈನ್-ಇನ್ ಪರದೆಗೆ ಹಿಂತಿರುಗುತ್ತೀರಿ.',
      'Cancel': 'ರದ್ದುಮಾಡಿ',
      'Offline Mode': 'ಆಫ್‌ಲೈನ್ ಮೋಡ್',
      'AI Chatbot\n(Assistant)': 'ಎಐ ಚಾಟ್‌ಬಾಟ್\n(ಸಹಾಯಕ)',
      'AI Disease\nDetection': 'ಎಐ ರೋಗ\nಪತ್ತೆ',
      'Marketplace\n& Supply': 'ಮಾರುಕಟ್ಟೆ ಮತ್ತು\nಪೂರೈಕೆ',
      'Agri Store\n(Products)': 'ಕೃಷಿ ಅಂಗಡಿ\n(ಉತ್ಪನ್ನಗಳು)',
      'Finance\n& Insurance': 'ಹಣಕಾಸು ಮತ್ತು\nವಿಮೆ',
      'Govt Schemes\n& Subsidies': 'ಸರ್ಕಾರಿ ಯೋಜನೆಗಳು\nಮತ್ತು ಸಬ್ಸಿಡಿಗಳು',
      'Nearby Stores\n& Map': 'ಹತ್ತಿರದ ಅಂಗಡಿಗಳು\nಮತ್ತು ನಕ್ಷೆ',
      'Growth\nDashboard': 'ಬೆಳವಣಿಗೆ\nಡ್ಯಾಶ್‌ಬೋರ್ಡ್',
      'Soil\nHealth & Fertility': 'ಮಣ್ಣಿನ\nಆರೋಗ್ಯ',
      'Pest & Disease\nForecasting': 'ಕೀಟ ಮತ್ತು ರೋಗ\nಮುನ್ಸೂಚನೆ',
      'Community\n& Q&A': 'ಸಮುದಾಯ ಮತ್ತು\nಪ್ರಶ್ನೆ-ಉತ್ತರ',
      'Smart\nNotifications': 'ಸ್ಮಾರ್ಟ್\nಅಧಿಸೂಚನೆಗಳು',
      'User Profiles\n& Farm Mgmt': 'ಪ್ರೊಫೈಲ್ ಮತ್ತು\nಕೃಷಿ ನಿರ್ವಹಣೆ',
      'Offline\nMode': 'ಆಫ್‌ಲೈನ್\nಮೋಡ್',
      'Voice\nAssistant': 'ವಾಯ್ಸ್\nಸಹಾಯಕ',
      'AgroAI\nInfo': 'AgroAI\nಮಾಹಿತಿ',
      // Crop Advisory - Kannada
      'Crop Advisory': 'ಬೆಳೆ ಸಲಹೆ',
      'Database Crops': 'ಡೇಟಾಬೇಸ್ ಬೆಳೆಗಳು',
      'AI Search': 'AI ಹುಡುಕಾಟ',
      'All Seasons': 'ಎಲ್ಲಾ ಋತುಗಳು',
      'Kharif (Monsoon Season)': 'ಖರೀಫ್ (ಮಾನ್ಸೂನ್ ಋತು)',
      'Rabi (Winter Season)': 'ರಬಿ (ಚಳಿಗಾಲದ ಋತು)',
      'Zaid (Summer Season)': 'ಜೈದ್ (ಬೇಸಿಗೆ ಋತು)',
      'Summer': 'ಬೇಸಿಗೆ',
      'Winter': 'ಚಳಿಗಾಲ',
      'Monsoon': 'ಮಾನ್ಸೂನ್',
      'Search crops… (e.g., Rice, Wheat)':
          'ಬೆಳೆಗಳನ್ನು ಹುಡುಕಿ... (ಉದಾ., ಅಕ್ಕಿ, ಗೋಧಿ)',
      'Natural Farming Techniques': 'ಸಹಜ ಕೃಷಿ ತಂತ್ರಗಳು',
      'Duration': 'ಅವಧಿ',
      'Water Need': 'ನೀರಿನ ಅಗತ್ಯ',
      'Difficulty': 'ಕಷ್ಟತೆ',
      'View Details': 'ವಿವರಗಳನ್ನು ನೋಡಿ',
      'Search any crop (e.g., Sunflower, Cabbage)':
          'ಯಾವುದೇ ಬೆಳೆಯನ್ನು ಹುಡುಕಿ (ಉದಾ., ಸೂರ್ಯಕಾಂತಿ, ಎಲೆಕೋಸು)',
      'Hide Crop Selector': 'ಬೆಳೆ ಆಯ್ಕೆಕಾರವನ್ನು ಮರೆಮಾಡಿ',
      'Clear': 'ತೆರವುಗೊಳಿಸಿ',
      'AI Generated Crops': 'AI ರಚಿಸಿದ ಬೆಳೆಗಳು',
      'Generating AI information...': 'AI ಮಾಹಿತಿ ರಚಿಸಲಾಗುತ್ತಿದೆ...',
      'Please wait...': 'ದಯವಿಟ್ಟು ನಿರೀಕ್ಷಿಸಿ...',
      'Processing': 'ಪ್ರಕ್ರಿಯೆಗೊಳಿಸಲಾಗುತ್ತಿದೆ',
      'crops': 'ಬೆಳೆಗಳು',
      'No crops generated yet': 'ಇನ್ನೂ ಯಾವುದೇ ಬೆಳೆಗಳನ್ನು ರಚಿಸಲಾಗಿಲ್ಲ',
      'Select crops from list or search to generate AI info':
          'AI ಮಾಹಿತಿ ರಚಿಸಲು ಪಟ್ಟಿಯಿಂದ ಬೆಳೆಗಳನ್ನು ಆಯ್ಕೆಮಾಡಿ ಅಥವಾ ಹುಡುಕಿ',
      'Tip: AI will generate comprehensive farming info':
          'ಸಲಹೆ: AI ಸಮಗ್ರ ಕೃಷಿ ಮಾಹಿತಿ ರಚಿಸುತ್ತದೆ',
      'Very High': 'ಅತಿ ಹೆಚ್ಚು',
      'High': 'ಹೆಚ್ಚು',
      'Medium': 'ಮಧ್ಯಮ',
      'Low': 'ಕಡಿಮೆ',
      'Easy': 'ಸುಲಭ',
      'Hard': 'ಕಠಿಣ',
      'Fruits': 'ಹಣ್ಣುಗಳು',
      'Vegetables': 'ತರಕಾರಿಗಳು',
      'Cereals': 'ಧಾನ್ಯಗಳು',
      'Pulses': 'ದಾಳಿಗಳು',
      'Cash Crops': 'ನಗದು ಬೆಳೆಗಳು',
      'Spices': 'ಮಸಾಲೆಗಳು',
      'Oil Seeds': 'ಎಣ್ಣೆ ಬೀಜಗಳು',
      'Plantation Crops': 'ತೋಟ ಬೆಳೆಗಳು',
      'Fodder': 'ಮೇವು',
      'Flowers': 'ಹೂವುಗಳು',
      'Select up to 10 crops you are interested in.':
          'ನೀವು ಆಸಕ್ತಿ ಹೊಂದಿರುವ 10 ಬೆಳೆಗಳವರೆಗೆ ಆಯ್ಕೆಮಾಡಿ.',
      // Post Crop Onboarding Screen
      'Skip': 'ಬಿಟ್ಟುಬಿಡಿ',
      'Next': 'ಮುಂದೆ',
      'Finish': 'ಮುಗಿಸಿ',
      'Instant Disease Detection': 'ತ್ವರಿತ ರೋಗ ಪತ್ತೆ',
      'Snap a photo to get instant AI diagnosis and advice.':
          'ತ್ವರಿತ AI ರೋಗನಿರ್ಣಯ ಮತ್ತು ಸಲಹೆ ಪಡೆಯಲು ಫೋಟೋ ತೆಗೆಯಿರಿ.',
      'Great Product Deals': 'ಅದ್ಭುತ ಉತ್ಪನ್ನ ಒಪ್ಪಂದಗಳು',
      'Find quality inputs at the best prices near you.':
          'ನಿಮ್ಮ ಹತ್ತಿರ ಅತ್ಯುತ್ತಮ ಬೆಲೆಗಳಲ್ಲಿ ಗುಣಮಟ್ಟದ ಉತ್ಪನ್ನಗಳನ್ನು ಹುಡುಕಿ.',
      'Supportive Farming Community': 'ಬೆಂಬಲಕಾರಿ ಕೃಷಿ ಸಮುದಾಯ',
      'Ask questions and learn from fellow farmers.':
          'ಪ್ರಶ್ನೆಗಳನ್ನು ಕೇಳಿ ಮತ್ತು ಸಹ ರೈತರಿಂದ ಕಲಿಯಿರಿ.',
      'Helpful Growing Tips': 'ಉಪಯುಕ್ತ ಬೆಳೆ ಸಲಹೆಗಳು',
      'Timely insights to improve yield and reduce losses.':
          'ಇಳುವರಿ ಸುಧಾರಿಸಲು ಮತ್ತು ನಷ್ಟವನ್ನು ಕಡಿಮೆ ಮಾಡಲು ಸಮಯೋಚಿತ ಸಲಹೆಗಳು.',
      'Access to device location': 'ಸಾಧನ ಸ್ಥಳ ಪ್ರವೇಶ',
      "To provide you with localized content, AgroAI Pro needs access to your device's location.":
          "ನಿಮಗೆ ಸ್ಥಳೀಯ ವಿಷಯವನ್ನು ಒದಗಿಸಲು, AgroAI Pro ಗೆ ನಿಮ್ಮ ಸಾಧನದ ಸ್ಥಳ ಪ್ರವೇಶ ಅಗತ್ಯವಿದೆ.",
      "To provide you with localized content, we may need your device's location.":
          "ನಿಮಗೆ ಸ್ಥಳೀಯ ವಿಷಯವನ್ನು ಒದಗಿಸಲು, ನಮಗೆ ನಿಮ್ಮ ಸಾಧನದ ಸ್ಥಳ ಅಗತ್ಯವಿರಬಹುದು.",
      'View Full Details': 'ಸಂಪೂರ್ಣ ವಿವರಗಳನ್ನು ನೋಡಿ',
      'Season': 'ಋತು',
      'Generate': 'ರಚಿಸಿ',
      'Enter Crop Name': 'ಬೆಳೆಯ ಹೆಸರನ್ನು ನಮೂದಿಸಿ',
      'e.g., Sunflower, Cabbage, Cucumber...':
          'ಉದಾ., ಸೂರ್ಯಕಾಂತಿ, ಎಲೆಕೋಸು, ಸೌತೆಕಾಯಿ...',
      'Generating crop information...': 'ಬೆಳೆ ಮಾಹಿತಿ ರಚಿಸಲಾಗುತ್ತಿದೆ...',
      'AI will generate comprehensive farming information including NPK requirements, growth stages, diseases, and tips.':
          'AI NPK ಅವಶ್ಯಕತೆಗಳು, ಬೆಳವಣಿಗೆ ಹಂತಗಳು, ರೋಗಗಳು ಮತ್ತು ಸಲಹೆಗಳನ್ನು ಒಳಗೊಂಡಂತೆ ಸಮಗ್ರ ಕೃಷಿ ಮಾಹಿತಿಯನ್ನು ರಚಿಸುತ್ತದೆ.',
      // Crop Detail Screen - Kannada
      'Back': 'ಹಿಂದೆ',
      'Back to Crops': 'ಬೆಳೆಗಳಿಗೆ ಹಿಂತಿರುಗಿ',
      'Expected Yield': 'ಅಪೇಕ್ಷಿತ ಉತ್ಪಾದನೆ',
      'Natural Farming Guide for': 'ಗಾಗಿ ಸಹಜ ಕೃಷಿ ಮಾರ್ಗದರ್ಶಿ',
      'Quick Actions': 'ಶೀಘ್ರ ಕ್ರಿಯೆಗಳು',
      'Set Planting Reminder': 'ನೆಡುವ ನೆನಪಿನನ್ನು ಹೊಂದಿಸಿ',
      'View scheduled reminders': 'ನಿಗದಿತ ನೆನಪಿನಗಳನ್ನು ನೋಡಿ',
      'Set irrigation reminders': 'ನೀರಾವರಿ ನೆನಪಿನಗಳನ್ನು ಹೊಂದಿಸಿ',
      'Cancel irrigation reminders': 'ನೀರಾವರಿ ನೆನಪಿನಗಳನ್ನು ರದ್ದುಮಾಡಿ',
      'NPK Calculator': 'NPK ಲೆಕ್ಕಾಚಾರ',
      'Connect with Farmers': 'ರೈತರೊಂದಿಗೆ ಸಂಪರ್ಕಿಸಿ',
      'Download Guide PDF': 'ಗೈಡ್ PDF ಡೌನ್‌ಲೋಡ್ ಮಾಡಿ',
      'Current Season': 'ಪ್ರಸ್ತುತ ಋತು',
      'Optimal planting time': 'ಉತ್ತಮ ನೆಡುವ ಸಮಯ',
      'Regional Experts': 'ಪ್ರಾದೇಶಿಕ ಪರಿಣಿತರು',
      'Contact Expert': 'ಪರಿಣಿತರನ್ನು ಸಂಪರ್ಕಿಸಿ',
      'Coming soon': 'ಶೀಘ್ರದಲ್ಲೇ ಬರುತ್ತಿದೆ',
      'Coming Soon': 'ಶೀಘ್ರದಲ್ಲೇ ಬರಲಿದೆ',
      // Soil Health Screen
      'Smart Soil Analysis': 'ಸ್ಮಾರ್ಟ್ ಮಣ್ಣಿನ ವಿಶ್ಲೇಷಣೆ',
      'Soil Test History': 'ಮಣ್ಣಿನ ಪರೀಕ್ಷೆ ಇತಿಹಾಸ',
      'AI-Powered Soil Analysis': 'AI ಚಾಲಿತ ಮಣ್ಣಿನ ವಿಶ್ಲೇಷಣೆ',
      'Take a photo of your soil and get instant AI analysis':
          'ನಿಮ್ಮ ಮಣ್ಣಿನ ಫೋಟೋ ತೆಗೆಯಿರಿ ಮತ್ತು ತ್ವರಿತ AI ವಿಶ್ಲೇಷಣೆ ಪಡೆಯಿರಿ',
      'Soil Health Score': 'ಮಣ್ಣಿನ ಆರೋಗ್ಯ ಸ್ಕೋರ್',
      '✅ Excellent Soil Health': '✅ ಅತ್ಯುತ್ತಮ ಮಣ್ಣಿನ ಆರೋಗ್ಯ',
      '⚠️ Needs Improvement': '⚠️ ಸುಧಾರಣೆ ಅಗತ್ಯ',
      '❌ Critical Attention Required': '❌ ತುರ್ತು ಗಮನ ಅಗತ್ಯ',
      'Nitrogen (N) kg/ha': 'ನೈಟ್ರೋಜನ್ (N) ಕೆಜಿ/ಹೆಕ್ಟೇರ್',
      'Phosphorus (P) kg/ha': 'ಫಾಸ್ಫರಸ್ (P) ಕೆಜಿ/ಹೆಕ್ಟೇರ್',
      'Potassium (K) kg/ha': 'ಪೊಟ್ಯಾಸಿಯಮ್ (K) ಕೆಜಿ/ಹೆಕ್ಟೇರ್',
      'Organic Carbon %': 'ಸಾವಯವ ಕಾರ್ಬನ್ %',
      'Save Lab Test Results': 'ಲ್ಯಾಬ್ ಪರೀಕ್ಷೆ ಫಲಿತಾಂಶಗಳನ್ನು ಉಳಿಸಿ',
      'AI-Powered Fertilizer Recommendations': 'AI ಚಾಲಿತ ಗೊಬ್ಬರ ಶಿಫಾರಸುಗಳು',
      'Organic Fertilizers': 'ಸಾವಯವ ಗೊಬ್ಬರಗಳು',
      'Vermicompost': 'ವರ್ಮಿಕಂಪೋಸ್ಟ್',
      'Neem Cake': 'ಬೇವಿನ ಖಲಿ',
      'Farm Yard Manure': 'ಹಟ್ಟಿ ಗೊಬ್ಬರ',
      'Chemical Fertilizers': 'ರಾಸಾಯನಿಕ ಗೊಬ್ಬರಗಳು',
      'Urea': 'ಯೂರಿಯಾ',
      'DAP': 'DAP',
      'This feature is under development': 'ಈ ವೈಶಿಷ್ಟ್ಯವು ಅಭಿವೃದ್ಧಿಯಲ್ಲಿದೆ',
      'Stay tuned for updates': 'ನವೀಕರಣಗಳಿಗಾಗಿ ಟ್ಯೂನ್ ಆಗಿರಿ',
      'No scheduled reminders found': 'ನಿಗದಿತ ನೆನಪಿನಗಳು ಕಂಡುಬಂದಿಲ್ಲ',
      'Scheduled reminders': 'ನಿಗದಿತ ನೆನಪಿನಗಳು',
      'Close': 'ಮುಚ್ಚಿ',
      'Cancel reminders': 'ನೆನಪಿನಗಳನ್ನು ರದ್ದುಮಾಡಿ',
      'Cancelled scheduled reminders': 'ನಿಗದಿತ ನೆನಪಿನಗಳನ್ನು ರದ್ದುಮಾಡಲಾಗಿದೆ',
      'Failed to cancel reminders': 'ನೆನಪಿನಗಳನ್ನು ರದ್ದುಮಾಡಲು ವಿಫಲವಾಗಿದೆ',
      'Start time': 'ಪ್ರಾರಂಭ ಸಮಯ',
      'Pick time': 'ಸಮಯ ಆಯ್ಕೆಮಾಡಿ',
      'Recurrence': 'ಪುನರಾವರ್ತನೆ',
      'Daily': 'ದೈನಂದಿನ',
      'Every 2 days': 'ಪ್ರತಿ 2 ದಿನಗಳು',
      'Weekdays': 'ವಾರದ ದಿನಗಳು',
      'Pick end date': 'ಅಂತಿಮ ದಿನಾಂಕ ಆಯ್ಕೆಮಾಡಿ',
      'Repeat count:': 'ಪುನರಾವರ್ತನೆ ಎಣಿಕೆ:',
      'Pick weekdays to include:': 'ಸೇರಿಸಲು ವಾರದ ದಿನಗಳನ್ನು ಆಯ್ಕೆಮಾಡಿ:',
      'Schedule': 'ನಿಗದಿಪಡಿಸಿ',
      'Irrigation reminders scheduled': 'ನೀರಾವರಿ ನೆನಪಿನಗಳನ್ನು ನಿಗದಿಪಡಿಸಲಾಗಿದೆ',
      'Irrigation reminders cancelled': 'ನೀರಾವರಿ ನೆನಪಿನಗಳನ್ನು ರದ್ದುಮಾಡಲಾಗಿದೆ',
      'Current N (kg/ha)': 'ಪ್ರಸ್ತುತ N (ಕೆಜಿ/ಹೆಕ್ಟೇರ್)',
      'Current P (kg/ha)': 'ಪ್ರಸ್ತುತ P (ಕೆಜಿ/ಹೆಕ್ಟೇರ್)',
      'Current K (kg/ha)': 'ಪ್ರಸ್ತುತ K (ಕೆಜಿ/ಹೆಕ್ಟೇರ್)',
      'Area': 'ಪ್ರದೇಶ',
      'Calculate': 'ಲೆಕ್ಕಾಚಾರ ಮಾಡಿ',
      'Recommended additions': 'ಶಿಫಾರಸು ಮಾಡಿದ ಸೇರ್ಪಡೆಗಳು',
      'No NPK targets available for': 'ಗಾಗಿ NPK ಗುರಿಗಳು ಲಭ್ಯವಿಲ್ಲ',
      // Crop Detail Screen (crop_detail_screen.dart) - Kannada
      'Download PDF': 'PDF ಡೌನ್‌ಲೋಡ್ ಮಾಡಿ',
      'Share': 'ಹಂಚಿಕೊಳ್ಳಿ',
      'Overview': 'ಅವಲೋಕನ',
      'Growth': 'ಬೆಳವಣಿಗೆ',
      'Diseases': 'ರೋಗಗಳು',
      'Tips': 'ಸುಳಿವುಗಳು',
      'Category': 'ವರ್ಗ',
      'Water Requirement': 'ನೀರಿನ ಅಗತ್ಯ',
      'Difficulty Level': 'ಕಷ್ಟತೆಯ ಮಟ್ಟ',
      'Plant Spacing': 'ಸಸ್ಯ ಅಂತರ',
      'Growth Stages': 'ಬೆಳವಣಿಗೆಯ ಹಂತಗಳು',
      'Stage': 'ಹಂತ',
      'Timeline': 'ಸಮಯರೇಖೆ',
      'Activities': 'ಚಟುವಟಿಕೆಗಳು',
      'days': 'ದಿನಗಳು',
      'NPK Fertilizer Calculator': 'NPK ಗೊಬ್ಬರ ಲೆಕ್ಕಾಚಾರ',
      'Calculate fertilizer requirements based on your field area':
          'ನಿಮ್ಮ ಹೊಲದ ವಿಸ್ತೀರ್ಣದ ಆಧಾರದ ಮೇಲೆ ಗೊಬ್ಬರ ಅಗತ್ಯತೆಗಳನ್ನು ಲೆಕ್ಕಾಚಾರ ಮಾಡಿ',
      'Enter your field area to calculate precise NPK requirements':
          'ನಿಖರವಾದ NPK ಅಗತ್ಯತೆಗಳನ್ನು ಲೆಕ್ಕಾಚಾರ ಮಾಡಲು ನಿಮ್ಮ ಹೊಲದ ವಿಸ್ತೀರ್ಣವನ್ನು ನಮೂದಿಸಿ',
      'Field Area (acres)': 'ಹೊಲದ ವಿಸ್ತೀರ್ಣ (ಎಕರೆ)',
      'Enter area in acres': 'ಎಕರೆಯಲ್ಲಿ ವಿಸ್ತೀರ್ಣವನ್ನು ನಮೂದಿಸಿ',
      'acres': 'ಎಕರೆ',
      'Recommended NPK Dosage': 'ಶಿಫಾರಸು ಮಾಡಿದ NPK ಪ್ರಮಾಣ',
      'Nitrogen (N)': 'ಸಾರಜನಕ (N)',
      'Phosphorus (P)': 'ರಂಜಕ (P)',
      'Potassium (K)': 'ಪೊಟ್ಯಾಸಿಯಮ್ (K)',
      'Per acre:': 'ಪ್ರತಿ ಎಕರೆಗೆ:',
      'For your field:': 'ನಿಮ್ಮ ಹೊಲಕ್ಕಾಗಿ:',
      'Application Timing': 'ಅನ್ವಯದ ಸಮಯ',
      'Basal (at planting)': 'ಬೇಸಲ್ (ನೆಟ್ಟ ಸಮಯದಲ್ಲಿ)',
      'Top dressing': 'ಟಾಪ್ ಡ್ರೆಸ್ಸಿಂಗ್',
      'Organic Alternatives': 'ಸಾವಯವ ಪರ್ಯಾಯಗಳು',
      'Common Diseases': 'ಸಾಮಾನ್ಯ ರೋಗಗಳು',
      'Disease': 'ರೋಗ',
      'Symptoms': 'ಲಕ್ಷಣಗಳು',
      'Treatment': 'ಚಿಕಿತ್ಸೆ',
      'Cultivation Tips': 'ಕೃಷಿ ಸುಳಿವುಗಳು',
      'PDF Generated Successfully!': 'PDF ಯಶಸ್ವಿಯಾಗಿ ರಚಿಸಲಾಗಿದೆ!',
      'PDF saved:': 'PDF ಉಳಿಸಲಾಗಿದೆ:',
      'Open PDF': 'PDF ತೆರೆಯಿರಿ',
      'SHARE': 'ಹಂಚಿಕೊಳ್ಳಿ',
      'Failed to generate PDF:': 'PDF ರಚಿಸಲು ವಿಫಲವಾಗಿದೆ:',
      'Share feature coming soon!': 'ಹಂಚಿಕೆ ವೈಶಿಷ್ಟ್ಯ ಶೀಘ್ರದಲ್ಲೇ ಬರುತ್ತಿದೆ!',
      'Generated by AgroAI Pro - Smart Farming Assistant':
          'AgroAI Pro ನಿಂದ ರಚಿಸಲಾಗಿದೆ - ಸ್ಮಾರ್ಟ್ ಫಾರ್ಮಿಂಗ್ ಸಹಾಯಕ',
      'Date:': 'ದಿನಾಂಕ:',
      // AI Disease Detection Screen - Kannada
      'AI Disease Detection': 'AI ರೋಗ ಪತ್ತೆ',
      'AI Plant Disease Detection': 'AI ಸಸ್ಯ ರೋಗ ಪತ್ತೆ',
      'Clear history': 'ಇತಿಹಾಸ ತೆರವುಗೊಳಿಸಿ',
      'Clear history?': 'ಇತಿಹಾಸ ತೆರವುಗೊಳಿಸಬೇಕೆ?',
      'This will remove all recent detections on this device.':
          'ಇದು ಈ ಸಾಧನದಲ್ಲಿನ ಎಲ್ಲಾ ಇತ್ತೀಚಿನ ಪತ್ತೆಗಳನ್ನು ತೆಗೆದುಹಾಕುತ್ತದೆ.',
      'Upload Plant Image for Analysis':
          'ವಿಶ್ಲೇಷಣೆಗಾಗಿ ಸಸ್ಯ ಚಿತ್ರವನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡಿ',
      'Our AI can detect 50+ common pests and diseases with 90%+ accuracy':
          'ನಮ್ಮ AI 90%+ ನಿಖರತೆಯೊಂದಿಗೆ 50+ ಸಾಮಾನ್ಯ ಕೀಟಗಳು ಮತ್ತು ರೋಗಗಳನ್ನು ಪತ್ತೆಹಚ್ಚಬಹುದು',
      'Take Photo': 'ಫೋಟೋ ತೆಗೆಯಿರಿ',
      'Capture image directly with your camera for instant analysis':
          'ತ್ವರಿತ ವಿಶ್ಲೇಷಣೆಗಾಗಿ ನಿಮ್ಮ ಕ್ಯಾಮೆರಾದೊಂದಿಗೆ ನೇರವಾಗಿ ಚಿತ್ರವನ್ನು ಸೆರೆಹಿಡಿಯಿರಿ',
      'Upload Image': 'ಚಿತ್ರ ಅಪ್‌ಲೋಡ್ ಮಾಡಿ',
      'Select image from your device gallery or files':
          'ನಿಮ್ಮ ಸಾಧನ ಗ್ಯಾಲರಿ ಅಥವಾ ಫೈಲ್‌ಗಳಿಂದ ಚಿತ್ರವನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'Analyze Image': 'ಚಿತ್ರ ವಿಶ್ಲೇಷಿಸಿ',
      'Try Another': 'ಇನ್ನೊಂದನ್ನು ಪ್ರಯತ್ನಿಸಿ',
      'Try with iNaturalist': 'iNaturalist ನೊಂದಿಗೆ ಪ್ರಯತ್ನಿಸಿ',
      'Nearby Species (iNaturalist) — Explore recent local observations of pests and beneficial insects.':
          'ಹತ್ತಿರದ ಜಾತಿಗಳು (iNaturalist) — ಕೀಟಗಳು ಮತ್ತು ಪ್ರಯೋಜನಕಾರಿ ಕೀಟಗಳ ಇತ್ತೀಚಿನ ಸ್ಥಳೀಯ ವೀಕ್ಷಣೆಗಳನ್ನು ಅನ್ವೇಷಿಸಿ.',
      'Open': 'ತೆರೆಯಿರಿ',
      'Recent Detections': 'ಇತ್ತೀಚಿನ ಪತ್ತೆಗಳು',
      'No detections yet. Analyze an image to get started.':
          'ಇನ್ನೂ ಪತ್ತೆಗಳಿಲ್ಲ. ಪ್ರಾರಂಭಿಸಲು ಚಿತ್ರವನ್ನು ವಿಶ್ಲೇಷಿಸಿ.',
      'Advanced Detection': 'ಸುಧಾರಿತ ಪತ್ತೆ',
      'AI identifies 50+ pests and diseases with 90%+ accuracy using deep learning':
          'AI ಡೀಪ್ ಲರ್ನಿಂಗ್ ಬಳಸಿ 90%+ ನಿಖರತೆಯೊಂದಿಗೆ 50+ ಕೀಟಗಳು ಮತ್ತು ರೋಗಗಳನ್ನು ಗುರುತಿಸುತ್ತದೆ',
      'Organic Solutions': 'ಸಾವಯವ ಪರಿಹಾರಗಳು',
      'Get natural, organic treatment recommendations for sustainable farming':
          'ಸುಸ್ಥಿರ ಕೃಷಿಗಾಗಿ ನೈಸರ್ಗಿಕ, ಸಾವಯವ ಚಿಕಿತ್ಸೆ ಶಿಫಾರಸುಗಳನ್ನು ಪಡೆಯಿರಿ',
      'Track Progress': 'ಪ್ರಗತಿ ಟ್ರ್ಯಾಕ್ ಮಾಡಿ',
      'Monitor treatment effectiveness and get follow-up recommendations':
          'ಚಿಕಿತ್ಸೆ ಪರಿಣಾಮಕಾರಿತ್ವವನ್ನು ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಿ ಮತ್ತು ಅನುಸರಣಾ ಶಿಫಾರಸುಗಳನ್ನು ಪಡೆಯಿರಿ',
      'Treated': 'ಚಿಕಿತ್ಸೆ ನೀಡಲಾಗಿದೆ',
      'Under Treatment': 'ಚಿಕಿತ್ಸೆಯಲ್ಲಿದೆ',
      'Detected': 'ಪತ್ತೆಯಾಗಿದೆ',
      'iNaturalist suggestions': 'iNaturalist ಸಲಹೆಗಳು',
      'No suggestions returned.': 'ಯಾವುದೇ ಸಲಹೆಗಳು ಹಿಂತಿರುಗಲಿಲ್ಲ.',
      'iNaturalist CV failed:': 'iNaturalist CV ವಿಫಲವಾಗಿದೆ:',
      'Diagnose Tips': 'ರೋಗನಿರ್ಣಯ ಸುಳಿವುಗಳು',
      'Got it': 'ಅರ್ಥವಾಯಿತು',
      // Diagnosis History Screen
      'Your diagnoses': 'ನಿಮ್ಮ ರೋಗನಿರ್ಣಯಗಳು',
      'Clear all': 'ಎಲ್ಲವನ್ನೂ ತೆರವುಗೊಳಿಸಿ',
      'No diagnoses yet': 'ಇನ್ನೂ ರೋಗನಿರ್ಣಯಗಳಿಲ್ಲ',
      'Capture a crop damage photo to get started':
          'ಪ್ರಾರಂಭಿಸಲು ಬೆಳೆ ಹಾನಿಯ ಫೋಟೋವನ್ನು ತೆಗೆಯಿರಿ',
      // iNaturalist Map Screen
      'Map: iNaturalist Observations': 'ನಕ್ಷೆ: iNaturalist ವೀಕ್ಷಣೆಗಳು',
      'Markers are clustered by proximity. Zoom in to see individual observations.':
          'ಮಾರ್ಕರ್‌ಗಳು ಸಮೀಪತೆಯಿಂದ ಗುಂಪುಗೊಳಿಸಲಾಗಿವೆ. ವೈಯಕ್ತಿಕ ವೀಕ್ಷಣೆಗಳನ್ನು ಕಾಣಲು ಜೂಮ್ ಇನ್ ಮಾಡಿ.',
      'observations': 'ವೀಕ್ಷಣೆಗಳು',
      'Observation': 'ವೀಕ್ಷಣೆ',
      // iNaturalist Nearby Screen
      'Nearby Species (iNaturalist)': 'ಹತ್ತಿರದ ಜಾತಿಗಳು (iNaturalist)',
      'Pests only': 'ಕೇವಲ ಕೀಟಗಳು',
      'Radius': 'ವ್ಯಾಸಾರ್ಧ',
      'Show on Map': 'ನಕ್ಷೆಯಲ್ಲಿ ತೋರಿಸಿ',
      'View on iNaturalist': 'iNaturalist ಲ್ಲಿ ವೀಕ್ಷಿಸಿ',
      'Research Grade': 'ಸಂಶೋಧನೆ ಗುಣಮಟ್ಟ',
      'Needs ID': 'ID ಅವಶ್ಯಕತೆ',
      'Casual': 'ಆಕಸ್ಮಿಕ',
      'Error': 'ತ್ರುಟಿ',
      'Map view': 'ನಕ್ಷೆ ದೃಶ್ಯ',
      'Open on iNaturalist': 'iNaturalist ಲ್ಲಿ ತೆರೆಯಿರಿ',
      'Unknown': 'ಅಜ್ಞಾತ',
      'Observed': 'ಗಮನಿಸಿದ',
      'km': 'ಕಿ.ಮೀ.',
      // AI Chatbot Screen
      'AgroAI': 'AgroAI',
      'Chat History': 'ಚಾಟ್ ಇತಿಹಾಸ',
      'Clear Chat History': 'ಚಾಟ್ ಇತಿಹಾಸ ತೆರವುಗೊಳಿಸಿ',
      'Are you sure you want to delete all your chat history? This action cannot be undone.':
          'ನಿಮ್ಮ ಎಲ್ಲಾ ಚಾಟ್ ಇತಿಹಾಸವನ್ನು ಅಳಿಸಲು ನೀವು ಖಚಿತವಾಗಿ ಬಯಸುವಿರಾ? ಈ ಕ್ರಿಯೆಯನ್ನು ರದ್ದುಗೊಳಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ.',
      'Delete All': 'ಎಲ್ಲವನ್ನೂ ಅಳಿಸಿ',
      'Chat history cleared': 'ಚಾಟ್ ಇತಿಹಾಸ ತೆರವುಗೊಳಿಸಲಾಗಿದೆ',
      'No response to read': 'ಓದಲು ಯಾವುದೇ ಪ್ರತಿಕ್ರಿಯೆ ಇಲ್ಲ',
      'Failed to read response': 'ಪ್ರತಿಕ್ರಿಯೆ ಓದಲು ವಿಫಲವಾಗಿದೆ',
      'Unable to initialize voice input. Please check microphone permissions.':
          'ಧ್ವನಿ ಇನ್‌ಪುಟ್ ಪ್ರಾರಂಭಿಸಲು ಸಾಧ್ಯವಾಗುತ್ತಿಲ್ಲ. ದಯವಿಟ್ಟು ಮೈಕ್ರೊಫೋನ್ ಅನುಮತಿಗಳನ್ನು ಪರಿಶೀಲಿಸಿ.',
      'Select Image Source': 'ಚಿತ್ರ ಮೂಲವನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'Camera': 'ಕ್ಯಾಮೆರಾ',
      'Gallery': 'ಗ್ಯಾಲರಿ',
      'Failed to get response. Please try again.':
          'ಪ್ರತಿಕ್ರಿಯೆ ಪಡೆಯಲು ವಿಫಲವಾಗಿದೆ. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.',
      'Failed to analyze image. Please try again.':
          'ಚಿತ್ರ ವಿಶ್ಲೇಷಣೆ ವಿಫಲವಾಗಿದೆ. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.',
      'Get instant answers powered by Gemini AI':
          'Gemini AI ನಿಂದ ನಡೆಸಲ್ಪಡುವ ತ್ವರಿತ ಉತ್ತರಗಳನ್ನು ಪಡೆಯಿರಿ',
      'AgroAI is thinking...': 'AgroAI ಯೋಚಿಸುತ್ತಿದೆ...',
      'Try Again': 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ',
      'No chat history yet': 'ಇನ್ನೂ ಯಾವುದೇ ಚಾಟ್ ಇತಿಹಾಸವಿಲ್ಲ',
      'Menu': 'ಮೆನು',
      'New Chat': 'ಹೊಸ ಚಾಟ್',
      'AgroAI Search': 'AgroAI ಹುಡುಕಾಟ',
      'Type your question...': 'ನಿಮ್ಮ ಪ್ರಶ್ನೆಯನ್ನು ಟೈಪ್ ಮಾಡಿ...',
      'Send': 'ಕಳುಹಿಸಿ',
      'Voice Input': 'ಧ್ವನಿ ಇನ್‌ಪುಟ್',
      'Stop Recording': 'ರೆಕಾರ್ಡಿಂಗ್ ನಿಲ್ಲಿಸಿ',
      'Welcome to AgroAI': 'AgroAI ಗೆ ಸ್ವಾಗತ',
      'Your AI farming assistant': 'ನಿಮ್ಮ AI ಕೃಷಿ ಸಹಾಯಕ',
      'Smart Answers': 'ಸ್ಮಾರ್ಟ್ ಉತ್ತರಗಳು',
      'Get expert farming advice instantly':
          'ತಕ್ಷಣ ತಜ್ಞ ಕೃಷಿ ಸಲಹೆಯನ್ನು ಪಡೆಯಿರಿ',
      'Voice Assistant': 'ಧ್ವನಿ ಸಹಾಯಕ',
      'Speak naturally, get answers': 'ಸಹಜವಾಗಿ ಮಾತನಾಡಿ, ಉತ್ತರಗಳನ್ನು ಪಡೆಯಿರಿ',
      'Image Analysis': 'ಚಿತ್ರ ವಿಶ್ಲೇಷಣೆ',
      'Upload photos for AI diagnosis':
          'AI ರೋಗನಿರ್ಣಯಕ್ಕಾಗಿ ಫೋಟೋಗಳನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡಿ',
      'Real-Time Data': 'ರಿಯಲ್-ಟೈಮ್ ಡೇಟಾ',
      'Live weather, prices, and market info':
          'ಲೈವ್ ಹವಾಮಾನ, ಬೆಲೆಗಳು ಮತ್ತು ಮಾರುಕಟ್ಟೆ ಮಾಹಿತಿ',
      'Sign Out': 'ಸೈನ್ ಔಟ್',
      'Suggested Prompts': 'ಸೂಚಿಸಲಾದ ಸಂಕೇತಗಳು',
      'What crop should I plant this season?':
          'ಈ ಋತುವಿನಲ್ಲಿ ನಾನು ಯಾವ ಬೆಳೆಯನ್ನು ನೆಡಬೇಕು?',
      '🌾 Best fertilizers for rice?': '🌾 ಅಕ್ಕಿಗೆ ಉತ್ತಮ ಗೊಬ್ಬರಗಳು?',
      '☀️ How to protect crops from heat?':
          '☀️ ಶಾಖದಿಂದ ಬೆಳೆಗಳನ್ನು ರಕ್ಷಿಸುವುದು ಹೇಗೆ?',
      '🐛 Common pests in my area?': '🐛 ನನ್ನ ಪ್ರದೇಶದಲ್ಲಿ ಸಾಮಾನ್ಯ ಕೀಟಗಳು?',
      '💰 Current market prices?': '💰 ಪ್ರಸ್ತುತ ಮಾರುಕಟ್ಟೆ ಬೆಲೆಗಳು?',
      '🚜 Modern farming techniques?': '🚜 ಆಧುನಿಕ ಕೃಷಿ ತಂತ್ರಗಳು?',
      'Read Aloud': 'ಗಟ್ಟಿಯಾಗಿ ಓದಿ',
      'Stop Reading': 'ಓದುವುದನ್ನು ನಿಲ್ಲಿಸಿ',
      'Copy': 'ಕಾಪಿ ಮಾಡಿ',
      'Copied to clipboard': 'ಕ್ಲಿಪ್‌ಬೋರ್ಡ್‌ಗೆ ಕಾಪಿ ಮಾಡಲಾಗಿದೆ',
      'Product Details': 'ಉತ್ಪನ್ನ ವಿವರಗಳು',
      'Loading product information...':
          'ಉತ್ಪನ್ನ ಮಾಹಿತಿಯನ್ನು ಲೋಡ್ ಮಾಡಲಾಗುತ್ತಿದೆ...',
      'View More': 'ಇನ್ನಷ್ಟು ವೀಕ್ಷಿಸಿ',
      'Search Google': 'Google ಹುಡುಕಿ',
      'Could not fetch product details':
          'ಉತ್ಪನ್ನ ವಿವರಗಳನ್ನು ಪಡೆಯಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ',
      'Conversation ended. Voice mode stopped.':
          'ಸಂಭಾಷಣೆ ಮುಗಿದಿದೆ. ಧ್ವನಿ ಮೋಡ್ ನಿಲ್ಲಿಸಲಾಗಿದೆ.',
      'Analyzing image...': 'ಚಿತ್ರವನ್ನು ವಿಶ್ಲೇಷಿಸಲಾಗುತ್ತಿದೆ...',
      '📸 Image Analysis': '📸 ಚಿತ್ರ ವಿಶ್ಲೇಷಣೆ',
      // Voice Assistant Screen
      'Retry': 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ',
      'Initializing voice services...':
          'ಧ್ವನಿ ಸೇವೆಗಳನ್ನು ಪ್ರಾರಂಭಿಸಲಾಗುತ್ತಿದೆ...',
      'Failed to initialize voice services':
          'ಧ್ವನಿ ಸೇವೆಗಳನ್ನು ಪ್ರಾರಂಭಿಸಲು ವಿಫಲವಾಗಿದೆ',
      '🌾 Crop Advisory': '🌾 ಬೆಳೆ ಸಲಹೆ',
      '🛒 Agricultural Stores': '🛒 ಕೃಷಿ ಭಂಡಾರಗಳು',
      '☀️ Weather Intelligence': '☀️ ಹವಾಮಾನ ಮಾಹಿತಿ',
      '📊 Market Prices': '📊 ಮಾರುಕಟ್ಟೆ ಬೆಲೆಗಳು',
      '💰 Finance & Insurance': '💰 ವಿತ್ತ ಮತ್ತು ವಿಮೆ',
      '🎓 Govt Schemes': '🎓 ಸರ್ಕಾರಿ ಯೋಜನೆಗಳು',
      // AI Response Widgets
      'Current Location': 'ಪ್ರಸ್ತುತ ಸ್ಥಾನ',
      'Clear Sky': 'ಸ್ವಚ್ಛ ಆಕಾಶ',
      'Humidity': 'ಆರ್ದ್ರತೆ',
      'Wind': 'ಗಾಳಿ',
      'Rain': 'ಮಳೆ',
      'Crop Information': 'ಬೆಳೆ ಮಾಹಿತಿ',
      'Best Season': 'ಉತ್ತಮ ಸೀಜನ್',
      'Soil Type': 'ಮಣ್ಣಿನ ಪ್ರಕಾರ',
      'Growth Duration': 'ವೃದ್ಧಿ ಅವಧಿ',
      'Pest/Disease Alert': 'ಕೀಟ/ರೋಗ ೧ೕನಿಸು',
      'Plant Disease': 'ಪಾದಪ ರೋಗ',
      'Pest Attack': 'ಕೀಟ ಆಕ್ರಮಣ',
      'Prevention': 'ನಿವಾರಣೆ',
      'Action Steps': 'ಕ್ರಿಯೆ ಹಂತಗಳು',
      'Cost Information': 'ಬೆಲೆ ಮಾಹಿತಿ',
      'Item': 'ವಸ್ತು',
      'Available products & prices': 'ಲಭ್ಯವಿರುವ ಉತ್ಪನ್ನಗಳು ಮತ್ತು ಬೆಲೆಗಳು',
      'Product': 'ಉತ್ಪನ್ನ',
      'Contact for price': 'ಬೆಲೆಗಾಗಿ ಸಂಪರ್ಕಿಸಿ',
      'Price on request': 'ಅಭ್ಯರ್ಥನೆಯ ಮೇಲೆ ಬೆಲೆ',
      'Tap products for more details':
          'ಅಧಿಕ ವಿವರಗಳಿಗಾಗಿ ಉತ್ಪನ್ನಗಳನ್ನು ಟ್ಯಾಪ್ ಮಾಡಿ',
      'Nearby': 'ಹತ್ತಿರದ',
      'Finding locations near you...':
          'ನಿಮ್ಮ ಹತ್ತಿರ ಸ್ಥಾನಗಳನ್ನು ಹುಡುಕುತ್ತಿದೆ...',
      'Popular locations': 'ಲೋಕಪ್ರಿಯ ಸ್ಥಾನಗಳು',
      'View Map': 'ನಕ್ಷೆ ನೋಡಿ',
      'Get Directions': 'ದಿಶೆಗಳನ್ನು ಪಡೆಯಿರಿ',
      'Using your location to find nearest':
          'ನಿಕಟವನ್ನು ಹುಡುಕಲು ನಿಮ್ಮ ಸ್ಥಾನವನ್ನು ಬಳಸುತ್ತಿದೆ',
      'AI Response': 'AI ಪ್ರತಿಕ್ರಿಯೆ',
      'more products available': 'ಇನ್ನೂ ಉತ್ಪನ್ನಗಳು ಲಭ್ಯವಿದೆ',
      'In Stock': 'ಸ್ಟಾಕ್‌ನಲ್ಲಿದೆ',
      'Out of Stock': 'ಸ್ಟಾಕ್‌ನಲ್ಲಿಲ್ಲ',
      // Interactive Chat Panel
      'AgroAI Assistant': 'AgroAI ಸಹಾಯಕ',
      'English': 'ಇಂಗ್ಲಿಷ್',
      // User Profiles Screen
      'My profile': 'ನನ್ನ ಪ್ರೊಫೈಲ್',
      'Give Feedback': 'ಪ್ರತಿಕ್ರಿಯೆ ನೀಡಿ',
      'Recommend AgroAI Pro': 'AgroAI Pro ಅನ್ನು ಶಿಫಾರಸು ಮಾಡಿ',
      'Contact & Social': 'ಸಂಪರ್ಕ ಮತ್ತು ಸಾಮಾಜಿಕ',
      'Thanks': 'ಧನ್ಯವಾದಗಳು',
      'Thanks to our community and contributors!':
          'ನಮ್ಮ ಸಮುದಾಯ ಮತ್ತು ಕೊಡುಗೆದಾರರಿಗೆ ಧನ್ಯವಾದಗಳು!',
      'Legal Notices': 'ಕಾನೂನು ಸೂಚನೆಗಳು',
      'Address.': 'ವಿಳಾಸ',
      'Edit profile': 'ಪ್ರೊಫೈಲ್ ಸಂಪಾದಿಸಿ',
      'Enter your name': 'ನಿಮ್ಮ ಹೆಸರನ್ನು ನಮೂದಿಸಿ',
      'Describe yourself to others': 'ಇತರರಿಗೆ ನಿಮ್ಮ ಬಗ್ಗೆ ವಿವರಿಸಿ',
      'Language & Country': 'ಭಾಷೆ ಮತ್ತು ದೇಶ',
      'Select app language': 'ಅಪ್ಲಿಕೇಶನ್ ಭಾಷೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'Where are you located?': 'ನೀವು ಎಲ್ಲಿದ್ದೀರಿ?',
      'Use my location': 'ನನ್ನ ಸ್ಥಳವನ್ನು ಬಳಸಿ',
      'Detect again': 'ಮತ್ತೆ ಪತ್ತೆಹಚ್ಚಿ',
      'Taluka (optional)': 'ತಾಲೂಕು (ಐಚ್ಛಿಕ)',
      'Enter a valid 6-digit PIN code': 'ಮಾನ್ಯವಾದ 6-ಅಂಕಿಯ ಪಿನ್ ಕೋಡ್ ನಮೂದಿಸಿ',
      'Your Community languages': 'ನಿಮ್ಮ ಸಮುದಾಯ ಭಾಷೆಗಳು',
      'Error saving to cloud:': 'ಕ್ಲೌಡ್‌ಗೆ ಉಳಿಸುವಲ್ಲಿ ದೋಷ:',
      'Unable to fetch location:': 'ಸ್ಥಳವನ್ನು ಪಡೆಯಲು ಸಾಧ್ಯವಾಗುತ್ತಿಲ್ಲ:',
      '📍 Location detected via': '📍 ಸ್ಥಳವನ್ನು ಪತ್ತೆಹಚ್ಚಲಾಗಿದೆ',
      'GPS:': 'GPS:',
      'Primary location for weather & nearby stores':
          'ಹವಾಮಾನ ಮತ್ತು ಹತ್ತಿರದ ಅಂಗಡಿಗಳಿಗಾಗಿ ಪ್ರಾಥಮಿಕ ಸ್ಥಳ',
      // Detailed Weather Screen
      'Detailed Weather': 'ವಿವರವಾದ ಹವಾಮಾನ',
      'Detailed Weather Screen': 'ವಿವರವಾದ ಹವಾಮಾನ ಪರದೆ',
      'This screen will show comprehensive weather information including forecasts, spraying conditions, and detailed analytics.':
          'ಈ ಪರದೆಯು ಮುನ್ಸೂಚನೆಗಳು, ಸಿಂಪಡಿಸುವ ಪರಿಸ್ಥಿತಿಗಳು ಮತ್ತು ವಿವರವಾದ ವಿಶ್ಲೇಷಣೆಗಳನ್ನು ಒಳಗೊಂಡಂತೆ ಸಮಗ್ರ ಹವಾಮಾನ ಮಾಹಿತಿಯನ್ನು ತೋರಿಸುತ್ತದೆ।',
      'Temperature: 27°C': 'ತಾಪಮಾನ: 27°C',
      'Humidity: 65%': 'ತೇವಾಂಶ: 65%',
      'Wind: 12 km/h': 'ಗಾಳಿ: 12 ಕಿ.ಮೀ/ಗಂ',
      'Condition: Partly Cloudy': 'ಸ್ಥಿತಿ: ಭಾಗಶಃ ಮೋಡ',
      // Weather Demo App
      'AgroAI Pro - Weather Demo': 'AgroAI Pro - ಹವಾಮಾನ ಡೆಮೊ',
      'Weather & Spraying Conditions': 'ಹವಾಮಾನ ಮತ್ತು ಸಿಂಪಡಿಸುವ ಪರಿಸ್ಥಿತಿಗಳು',
      'Enhanced feature following Plantix app patterns':
          'Plantix ಅಪ್ಲಿಕೇಶನ್ ಮಾದರಿಗಳನ್ನು ಅನುಸರಿಸುವ ವರ್ಧಿತ ವೈಶಿಷ್ಟ್ಯ',
      'Open Weather Details': 'ಹವಾಮಾನ ವಿವರಗಳನ್ನು ತೆರೆಯಿರಿ',
      'View Feature Demo': 'ವೈಶಿಷ್ಟ್ಯ ಡೆಮೊವನ್ನು ವೀಕ್ಷಿಸಿ',
      // Weather Feature Demo
      'Weather Features Demo': 'ಹವಾಮಾನ ವೈಶಿಷ್ಟ್ಯಗಳ ಡೆಮೊ',
      'Real-time temp + min/max': 'ನೈಜ-ಸಮಯದ ತಾಪಮಾನ + ಕನಿಷ್ಠ/ಗರಿಷ್ಠ',
      'Levels': 'ಮಟ್ಟಗಳು',
      'Optimal humidity tracking': 'ಅತ್ಯುತ್ತಮ ಆರ್ದ್ರತೆ ಟ್ರ್ಯಾಕಿಂಗ್',
      'Speed & Dir': 'ವೇಗ ಮತ್ತು ದಿಕ್ಕು',
      'For spraying & irrigation': 'ಸಿಂಪಡಿಸುವಿಕೆ ಮತ್ತು ನೀರಾವರಿಗಾಗಿ',
      'Sun exposure levels': 'ಸೂರ್ಯನ ಒಡ್ಡುವಿಕೆ ಮಟ್ಟಗಳು',
      'AI-based recommendations': 'AI-ಆಧಾರಿತ ಶಿಫಾರಸುಗಳು',
      '7-Day': '7-ದಿನಗಳ',
      'Extended weekly outlook': 'ವಿಸ್ತೃತ ಸಾಪ್ತಾಹಿಕ ದೃಷ್ಟಿಕೋನ',
      'feature coming soon!': 'ವೈಶಿಷ್ಟ್ಯ ಶೀಘ್ರದಲ್ಲೇ ಬರಲಿದೆ!',
      // Weather Intelligence Screen - Kannada translations
      'Pressure': 'ಒತ್ತಡ',
      'Cloud Cover': 'ಮೋಡದ ಹೊದಿಕೆ',
      'Air Quality': 'ಗಾಳಿಯ ಗುಣಮಟ್ಟ',
      'AQI': 'AQI',
      "Today's Hourly": "ಇಂದಿನ ಗಂಟೆವಾರು",
      'Set Alert': 'ಎಚ್ಚರಿಕೆ ಹೊಂದಿಸಿ',
      'Soil & Crop Live Insights': 'ಮಣ್ಣು ಮತ್ತು ಬೆಳೆ ನೇರ ಒಳನೋಟಗಳು',
      'Location unavailable:': 'ಸ್ಥಳ ಲಭ್ಯವಿಲ್ಲ:',
      'unknown error': 'ಅಜ್ಞಾತ ದೋಷ',
      'Today': 'ಇಂದು',
      'Tomorrow': 'ನಾಳೆ',
      '0% rain': '0% ಮಳೆ',
      '10% rain': '10% ಮಳೆ',
      '85% rain': '85% ಮಳೆ',
      '45% rain': '45% ಮಳೆ',
      '20% rain': '20% ಮಳೆ',
      '5% rain': '5% ಮಳೆ',
      'Perfect for irrigation and field work':
          'ನೀರಾವರಿ ಮತ್ತು ಹೊಲ ಕೆಲಸಕ್ಕೆ ಸೂಕ್ತ',
      'Good day for planting activities': 'ನೆಟ್ಟ ಚಟುವಟಿಕೆಗಳಿಗೆ ಒಳ್ಳೆಯ ದಿನ',
      'Avoid outdoor farming activities': 'ಹೊರಾಂಗಣ ಕೃಷಿ ಚಟುವಟಿಕೆಗಳನ್ನು ತಪ್ಪಿಸಿ',
      'Light work possible, monitor soil drainage':
          'ಹಗುರವಾದ ಕೆಲಸ ಸಾಧ್ಯ, ಮಣ್ಣಿನ ನೀರಾವರಿಯನ್ನು ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಿ',
      'Resume normal farming activities':
          'ಸಾಮಾನ್ಯ ಕೃಷಿ ಚಟುವಟಿಕೆಗಳನ್ನು ಮರುಪ್ರಾರಂಭಿಸಿ',
      'Excellent for harvesting and spraying':
          'ಕೊಯ್ಲು ಮತ್ತು ಸಿಂಪಡಣೆಗೆ ಅತ್ಯುತ್ತಮ',
      'Perfect weather for all farm activities':
          'ಎಲ್ಲಾ ಕೃಷಿ ಚಟುವಟಿಕೆಗಳಿಗೆ ಸೂಕ್ತ ಹವಾಮಾನ',
      'Farm Advisory': 'ಕೃಷಿ ಸಲಹೆ',
      'Irrigation Recommendation': 'ನೀರಾವರಿ ಶಿಫಾರಸು',
      'high': 'ಹೆಚ್ಚು',
      'medium': 'ಮಧ್ಯಮ',
      'urgent': 'ತುರ್ತು',
      'High evaporation expected. Increase irrigation frequency by 20% for the next 3 days.':
          'ಹೆಚ್ಚಿನ ಆವಿಯಾಗುವಿಕೆ ನಿರೀಕ್ಷಿತ. ಮುಂದಿನ 3 ದಿನಗಳಲ್ಲಿ ನೀರಾವರಿ ಆವರ್ತನವನ್ನು 20% ಹೆಚ್ಚಿಸಿ.',
      'Early morning (5-7 AM) and evening (6-8 PM)':
          'ಮುಂಜಾನೆ (5-7 AM) ಮತ್ತು ಸಂಜೆ (6-8 PM)',
      'Pesticide Spraying Alert': 'ಕೀಟನಾಶಕ ಸಿಂಪಡಣೆ ಎಚ್ಚರಿಕೆ',
      'Low wind conditions ideal for spraying tomorrow morning. Wind speed: 6 km/h':
          'ನಾಳೆ ಬೆಳಿಗ್ಗೆ ಸಿಂಪಡಣೆಗೆ ಕಡಿಮೆ ಗಾಳಿ ಪರಿಸ್ಥಿತಿಗಳು ಸೂಕ್ತ. ಗಾಳಿ ವೇಗ: 6 km/h',
      'Tomorrow 6-9 AM': 'ನಾಳೆ ಬೆಳಿಗ್ಗೆ 6-9 ಗಂಟೆ',
      'Optimal Planting Window': 'ಅತ್ಯುತ್ತಮ ನೆಟ್ಟ ಸಮಯ',
      'Soil moisture and temperature perfect for sowing kharif crops in next 2 days.':
          'ಮುಂದಿನ 2 ದಿನಗಳಲ್ಲಿ ಖರೀಫ್ ಬೆಳೆಗಳ ಬಿತ್ತನೆಗೆ ಮಣ್ಣಿನ ತೇವಾಂಶ ಮತ್ತು ತಾಪಮಾನ ಪರಿಪೂರ್ಣ.',
      'Next 48 hours': 'ಮುಂದಿನ 48 ಗಂಟೆಗಳು',
      'Heavy Rain Warning': 'ಭಾರೀ ಮಳೆ ಎಚ್ಚರಿಕೆ',
      'Heavy rainfall (85mm) expected Wednesday. Ensure proper drainage and protect crops.':
          'ಬುಧವಾರ ಭಾರೀ ಮಳೆ (85mm) ನಿರೀಕ್ಷಿತ. ಸರಿಯಾದ ನೀರಾವರಿ ಖಚಿತಪಡಿಸಿ ಮತ್ತು ಬೆಳೆಗಳನ್ನು ರಕ್ಷಿಸಿ.',
      'Wednesday 12-6 PM': 'ಬುಧವಾರ 12-6 PM',
      'Sugarcane': 'ಕಬ್ಬು',
      'Transplanting': 'ನಾಟಿ ಮಾಡುವುದು',
      'Flowering': 'ಹೂಬಿಡುವುದು',
      'Grand Growth': 'ದೊಡ್ಡ ಬೆಳವಣಿಗೆ',
      'Fruiting': 'ಫಲ ಬಿಡುವುದು',
      'Favorable': 'ಅನುಕೂಲಕರ',
      'Caution': 'ಎಚ್ಚರಿಕೆ',
      'Excellent': 'ಅತ್ಯುತ್ತಮ',
      'Warning': 'ಎಚ್ಚರಿಕೆ',
      'Maintain 2-3 cm water level. Current weather ideal for transplanting.':
          '2-3 cm ನೀರಿನ ಮಟ್ಟವನ್ನು ನಿರ್ವಹಿಸಿ. ಪ್ರಸ್ತುತ ಹವಾಮಾನ ನಾಟಿ ಮಾಡಲು ಸೂಕ್ತ.',
      'Continue transplanting over next 3 days':
          'ಮುಂದಿನ 3 ದಿನಗಳಲ್ಲಿ ನಾಟಿ ಮಾಡುವುದನ್ನು ಮುಂದುವರಿಸಿ',
      'Reduce irrigation frequency due to high humidity. Monitor for bollworm.':
          'ಹೆಚ್ಚಿನ ತೇವಾಂಶದಿಂದಾಗಿ ನೀರಾವರಿ ಆವರ್ತನವನ್ನು ಕಡಿಮೆ ಮಾಡಿ. ಗುಲಾಬಿ ಹುಳು ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಿ.',
      'Apply organic pest control if needed':
          'ಅಗತ್ಯವಿದ್ದರೆ ಸಾವಯವ ಕೀಟ ನಿಯಂತ್ರಣವನ್ನು ಅನ್ವಯಿಸಿ',
      'Increase irrigation due to high temperature. Perfect growing conditions.':
          'ಹೆಚ್ಚಿನ ತಾಪಮಾನದಿಂದಾಗಿ ನೀರಾವರಿ ಹೆಚ್ಚಿಸಿ. ಪರಿಪೂರ್ಣ ಬೆಳವಣಿಗೆಯ ಪರಿಸ್ಥಿತಿಗಳು.',
      'Apply fertilizer after irrigation': 'ನೀರಾವರಿ ನಂತರ ಗೊಬ್ಬರ ಹಾಕಿ',
      'Protect from rain on Wednesday. Ensure staking is secure.':
          'ಬುಧವಾರ ಮಳೆಯಿಂದ ರಕ್ಷಿಸಿ. ಆಧಾರವು ಸುರಕ್ಷಿತವಾಗಿದೆ ಎಂದು ಖಚಿತಪಡಿಸಿ.',
      'Cover plants before rain': 'ಮಳೆಗೆ ಮೊದಲು ಸಸ್ಯಗಳನ್ನು ಮುಚ್ಚಿ',
      'Growth Stage:': 'ಬೆಳವಣಿಗೆಯ ಹಂತ:',
      'Weather Guidance': 'ಹವಾಮಾನ ಮಾರ್ಗದರ್ಶನ',
      'Recommended Action': 'ಶಿಫಾರಸು ಮಾಡಿದ ಕ್ರಮ',
      'Confidence:': 'ವಿಶ್ವಾಸ:',
      'Pre-Monsoon': 'ಪೂರ್ವ-ಮುಂಗಾರು',
      'Upcoming Season: Monsoon (Kharif)': 'ಮುಂಬರುವ ಋತು: ಮುಂಗಾರು (ಖರೀಫ್)',
      'Millet': 'ರಾಗಿ',
      'Highly Recommended Plants': 'ಹೆಚ್ಚು ಶಿಫಾರಸು ಮಾಡಿದ ಸಸ್ಯಗಳು',
      'Vegetable': 'ತರಕಾರಿ',
      'Legume': 'ದಾಳಿ',
      'Perfect temperature (25-30°C) and moderate humidity for growth':
          'ಬೆಳವಣಿಗೆಗೆ ಪರಿಪೂರ್ಣ ತಾಪಮಾನ (25-30°C) ಮತ್ತು ಮಧ್ಯಮ ತೇವಾಂಶ',
      'Immediate planting recommended': 'ತಕ್ಷಣದ ನೆಟ್ಟ ಶಿಫಾರಸು',
      '90-120 days': '90-120 ದಿನಗಳು',
      '300-500 quintals/hectare': '300-500 ಕ್ವಿಂಟಲ್/ಹೆಕ್ಟೇರ್',
      '₹15-25/kg': '₹15-25/kg',
      'Plant in well-drained soil': 'ಚೆನ್ನಾಗಿ ನೀರಾವರಿ ಮಾಡಿದ ಮಣ್ಣಿನಲ್ಲಿ ನೆಡಿ',
      'Provide support for climbing': 'ಏರಲು ಆಧಾರ ನೀಡಿ',
      'Regular watering in morning': 'ಬೆಳಿಗ್ಗೆ ನಿಯಮಿತ ನೀರು',
      'Protect from heavy rain': 'ಭಾರೀ ಮಳೆಯಿಂದ ರಕ್ಷಿಸಿ',
      'Start Growing': 'ಬೆಳೆಯಲು ಪ್ರಾರಂಭಿಸಿ',
      'Current humidity (72%) and temperature ideal for capsicum cultivation':
          'ಪ್ರಸ್ತುತ ತೇವಾಂಶ (72%) ಮತ್ತು ತಾಪಮಾನ ಕ್ಯಾಪ್ಸಿಕಮ್ ಕೃಷಿಗೆ ಸೂಕ್ತ',
      'Next 2 weeks optimal': 'ಮುಂದಿನ 2 ವಾರಗಳು ಅತ್ಯುತ್ತಮ',
      '100-130 days': '100-130 ದಿನಗಳು',
      'Medium-High': 'ಮಧ್ಯಮ-ಹೆಚ್ಚು',
      '200-400 quintals/hectare': '200-400 ಕ್ವಿಂಟಲ್/ಹೆಕ್ಟೇರ್',
      '₹30-50/kg': '₹30-50/kg',
      'Requires consistent moisture': 'ನಿರಂತರ ತೇವಾಂಶ ಅಗತ್ಯವಿದೆ',
      'Shade during extreme heat': 'ಅತ್ಯಂತ ಶಾಖದಲ್ಲಿ ನೆರಳು',
      'Good for greenhouse cultivation': 'ಹಸಿರುಮನೆ ಕೃಷಿಗೆ ಉತ್ತಮ',
      'Regular fertilization needed': 'ನಿಯಮಿತ ಗೊಬ್ಬರದ ಅಗತ್ಯವಿದೆ',
      'Excellent growing conditions with upcoming rain forecast':
          'ಮುಂಬರುವ ಮಳೆ ಮುನ್ಸೂಚನೆಯೊಂದಿಗೆ ಅತ್ಯುತ್ತಮ ಬೆಳವಣಿಗೆಯ ಪರಿಸ್ಥಿತಿಗಳು',
      'Plant before heavy rain (2 day)': 'ಭಾರೀ ಮಳೆಗೆ ಮೊದಲು ನೆಡಿ (2 ದಿನ)',
      '60-80 days': '60-80 ದಿನಗಳು',
      'Low-Medium': 'ಕಡಿಮೆ-ಮಧ್ಯಮ',
      '80-120 quintals/hectare': '80-120 ಕ್ವಿಂಟಲ್/ಹೆಕ್ಟೇರ್',
      '₹20-35/kg': '₹20-35/kg',
      'Fast growing crop': 'ವೇಗವಾಗಿ ಬೆಳೆಯುವ ಬೆಳೆ',
      'Nitrogen-fixing benefits soil': 'ನೈಟ್ರೋಜನ್-ಫಿಕ್ಸಿಂಗ್ ಮಣ್ಣಿಗೆ ಪ್ರಯೋಜನ',
      'Good companion crop': 'ಉತ್ತಮ ಸಹ ಬೆಳೆ',
      'Harvest before full maturity': 'ಸಂಪೂರ್ಣ ಪರಿಪಕ್ವತೆಗೆ ಮೊದಲು ಕೊಯ್ಲು',
      'Suitable Plants': 'ಸೂಕ್ತ ಸಸ್ಯಗಳು',
      'Cucumber': 'ಸೌತೆಕಾಯಿ',
      'Good conditions but monitor for high humidity diseases':
          'ಉತ್ತಮ ಪರಿಸ್ಥಿತಿಗಳು ಆದರೆ ಹೆಚ್ಚಿನ ತೇವಾಂಶ ರೋಗಗಳಿಗೆ ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಿ',
      'Suitable with precautions': 'ಮುನ್ನೆಚ್ಚರಿಕೆಗಳೊಂದಿಗೆ ಸೂಕ್ತ',
      '50-70 days': '50-70 ದಿನಗಳು',
      '150-300 quintals/hectare': '150-300 ಕ್ವಿಂಟಲ್/ಹೆಕ್ಟೇರ್',
      '₹10-20/kg': '₹10-20/kg',
      'Ensure good drainage': 'ಉತ್ತಮ ನೀರಾವರಿ ಖಚಿತಪಡಿಸಿ',
      'Mulching recommended': 'ಮಲ್ಚಿಂಗ್ ಶಿಫಾರಸು',
      'Monitor for mildew': 'ಶಿಲೀಂಧ್ರ ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಿ',
      'Harvest regularly for continuous production':
          'ನಿರಂತರ ಉತ್ಪಾದನೆಗಾಗಿ ನಿಯಮಿತವಾಗಿ ಕೊಯ್ಲು ಮಾಡಿ',
      'Consider Growing': 'ಬೆಳೆಯಲು ಪರಿಗಣಿಸಿ',
      'Okra': 'ಬೆಂಡೆಕಾಯಿ',
      'Heat tolerant, suitable for current conditions':
          'ಶಾಖ ಸಹಿಷ್ಣು, ಪ್ರಸ್ತುತ ಪರಿಸ್ಥಿತಿಗಳಿಗೆ ಸೂಕ್ತ',
      'Good time to plant': 'ನೆಡಲು ಉತ್ತಮ ಸಮಯ',
      '50-60 days': '50-60 ದಿನಗಳು',
      '100-150 quintals/hectare': '100-150 ಕ್ವಿಂಟಲ್/ಹೆಕ್ಟೇರ್',
      '₹15-30/kg': '₹15-30/kg',
      'Drought tolerant crop': 'ಬರ ಸಹಿಷ್ಣು ಬೆಳೆ',
      'Regular harvesting extends season':
          'ನಿಯಮಿತ ಕೊಯ್ಲು ಋತುವನ್ನು ವಿಸ್ತರಿಸುತ್ತದೆ',
      'Choose warm climate variety':
          'ಬೆಚ್ಚಗಿನ ಹವಾಮಾನದ ವೈವಿಧ್ಯತೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'Minimal pest problems': 'ಕನಿಷ್ಠ ಕೀಟ ಸಮಸ್ಯೆಗಳು',
      'Spinach': 'ಪಾಲಕ್',
      'Leafy Green': 'ಎಲೆಗಳ ಹಸಿರು',
      'Cool weather preferred, current conditions acceptable':
          'ತಂಪಾದ ಹವಾಮಾನ ಆದ್ಯತೆ, ಪ್ರಸ್ತುತ ಪರಿಸ್ಥಿತಿಗಳು ಸ್ವೀಕಾರಾರ್ಹ',
      'Plant in shaded areas': 'ನೆರಳು ಪ್ರದೇಶಗಳಲ್ಲಿ ನೆಡಿ',
      '30-45 days': '30-45 ದಿನಗಳು',
      '50-80 quintals/hectare': '50-80 ಕ್ವಿಂಟಲ್/ಹೆಕ್ಟೇರ್',
      '₹12-25/kg': '₹12-25/kg',
      'Prefers partial shade': 'ಭಾಗಶಃ ನೆರಳನ್ನು ಬಯಸುತ್ತದೆ',
      'Protect from afternoon heat': 'ಮಧ್ಯಾಹ್ನ ಶಾಖದಿಂದ ರಕ್ಷಿಸಿ',
      'Regular soil moisture': 'ನಿಯಮಿತ ಮಣ್ಣಿನ ತೇವಾಂಶ',
      'Cool season crop': 'ತಂಪಾದ ಋತುವಿನ ಬೆಳೆ',
      'Not Recommended Now': 'ಈಗ ಶಿಫಾರಸು ಮಾಡಲಾಗಿಲ್ಲ',
      'Cauliflower': 'ಹೂಕೋಸು',
      'Too warm for optimal growth, wait for cooler weather':
          'ಅತ್ಯುತ್ತಮ ಬೆಳವಣಿಗೆಗೆ ತುಂಬಾ ಬಿಸಿ, ತಂಪಾದ ಹವಾಮಾನಕ್ಕಾಗಿ ಕಾಯಿರಿ',
      'Wait 2-3 months': '2-3 ತಿಂಗಳು ಕಾಯಿರಿ',
      'Plan after monsoon': 'ಮುಂಗಾರು ನಂತರ ಯೋಜಿಸಿ',
      'Consider greenhouse': 'ಹಸಿರುಮನೆ ಪರಿಗಣಿಸಿ',
      'Wait for Better Weather': 'ಉತ್ತಮ ಹವಾಮಾನಕ್ಕಾಗಿ ಕಾಯಿರಿ',
      'Cabbage': 'ಎಲೆಕೋಸು',
      'Prefers cooler temperatures, current weather too warm':
          'ತಂಪಾದ ತಾಪಮಾನವನ್ನು ಬಯಸುತ್ತದೆ, ಪ್ರಸ್ತುತ ಹವಾಮಾನ ತುಂಬಾ ಬಿಸಿ',
      'October-November better': 'ಅಕ್ಟೋಬರ್-ನವೆಂಬರ್ ಉತ್ತಮ',
      'Wait for winter season': 'ಚಳಿಗಾಲದ ಋತುವಿಗಾಗಿ ಕಾಯಿರಿ',
      'Try heat-tolerant varieties': 'ಶಾಖ-ಸಹಿಷ್ಣು ವೈವಿಧ್ಯಗಳನ್ನು ಪ್ರಯತ್ನಿಸಿ',
      'Carrot': 'ಕ್ಯಾರೆಟ್',
      'Root Vegetable': 'ಬೇರು ತರಕಾರಿ',
      'High soil temperature affects root development':
          'ಹೆಚ್ಚಿನ ಮಣ್ಣಿನ ತಾಪಮಾನ ಬೇರು ಬೆಳವಣಿಗೆಯನ್ನು ಪ್ರಭಾವಿಸುತ್ತದೆ',
      'Post-monsoon recommended': 'ಮುಂಗಾರು ನಂತರ ಶಿಫಾರಸು',
      'Plant in raised beds': 'ಎತ್ತರದ ಹಾಸಿಗೆಗಳಲ್ಲಿ ನೆಡಿ',
      'Avoid extreme heat': 'ಅತ್ಯಂತ ಶಾಖವನ್ನು ತಪ್ಪಿಸಿ',
      'Wait for cooler weather': 'ತಂಪಾದ ಹವಾಮಾನಕ್ಕಾಗಿ ಕಾಯಿರಿ',
      'Why Now?': 'ಈಗ ಏಕೆ?',
      'Harvest': 'ಕೊಯ್ಲು',
      'Profit': 'ಲಾಭ',
      'Market Price': 'ಮಾರುಕಟ್ಟೆ ಬೆಲೆ',
      'Growing Tips:': 'ಬೆಳೆಯುವ ಸಲಹೆಗಳು:',
      // Weather Intelligence Screen - Kannada translations
      'Refresh Weather': 'ಹವಾಮಾನ ರಿಫ್ರೆಶ್ ಮಾಡಿ',
      'Using real-time GPS location': 'ನೈಜ-ಸಮಯದ GPS ಸ್ಥಳ ಬಳಸುತ್ತಿದೆ',
      'Using saved location': 'ಉಳಿಸಿದ ಸ್ಥಳ ಬಳಸುತ್ತಿದೆ',
      'Farm Guide': 'ಕೃಷಿ ಮಾರ್ಗದರ್ಶಿ',
      'Error:': 'ದೋಷ:',
      'Weather Details': 'ಹವಾಮಾನ ವಿವರಗಳು',
      "Today's Hourly Forecast": "ಇಂದಿನ ಗಂಟೆಯ ಮುನ್ಸೂಚನೆ",
      'Now': 'ಈಗ',
      'Farm Guidance': 'ಕೃಷಿ ಮಾರ್ಗದರ್ಶನ',
      'Location Info': 'ಸ್ಥಳ ಮಾಹಿತಿ',
      'Using Real-Time GPS': 'ನೈಜ-ಸಮಯದ GPS ಬಳಸುತ್ತಿದೆ',
      'Using Saved Location': 'ಉಳಿಸಿದ ಸ್ಥಳ ಬಳಸುತ್ತಿದೆ',
      'Location': 'ಸ್ಥಳ',
      'Latitude': 'ಅಕ್ಷಾಂಶ',
      'Longitude': 'ರೇಖಾಂಶ',
      'Enable GPS for accurate weather at your current location':
          'ನಿಮ್ಮ ಪ್ರಸ್ತುತ ಸ್ಥಳದಲ್ಲಿ ನಿಖರ ಹವಾಮಾನಕ್ಕಾಗಿ GPS ಸಕ್ರಿಯಗೊಳಿಸಿ',
      'Use GPS': 'GPS ಬಳಸಿ',
      'Updated:': 'ನವೀಕರಿಸಲಾಗಿದೆ:',
      'Thundery outbreaks': 'ಗುಡುಗು ಸಿಡಿಲು',
      'Thunderstorm': 'ಗುಡುಗು ಸಹಿತ ಮಳೆ',
      'Patchy rain': 'ಅಸಮಾನ ಮಳೆ',
      'Light rain': 'ಲಘು ಮಳೆ',
      'Moderate rain': 'ಮಧ್ಯಮ ಮಳೆ',
      'Heavy rain': 'ಭಾರೀ ಮಳೆ',
      'Freezing rain': 'ಘನೀಕರಿಸುವ ಮಳೆ',
      'Rain showers': 'ಮಳೆ ಸುರಿಯುವಿಕೆ',
      'Drizzle': 'ಸಣ್ಣ ಮಳೆ',
      'Snow': 'ಹಿಮ',
      'Snow showers': 'ಹಿಮ ಸುರಿಯುವಿಕೆ',
      'Sleet': 'ಕಾಳುಗಡ್ಡೆ',
      'Mist': 'ಮಂಜು',
      'Fog': 'ದಟ್ಟ ಮಂಜು',
      'Partly cloudy': 'ಭಾಗಶಃ ಮೋಡ',
      'Cloudy': 'ಮೋಡ',
      'Overcast': 'ಘನ ಮೋಡ',
      'Sunny': 'ಬಿಸಿಲು',
      'Heavy Rain': 'ಭಾರೀ ಮಳೆ',
      'Moderate Rain': 'ಮಧ್ಯಮ ಮಳೆ',
      'Light Rain': 'ಲಘು ಮಳೆ',
      'Clear Night': 'ಸ್ಪಷ್ಟ ರಾತ್ರಿ',
      'Welcome to': 'ಸ್ವಾಗತ',
      'Profile setup': 'ಪ್ರೊಫೈಲ್ ಸೆಟಪ್',
      'Your name': 'ನಿಮ್ಮ ಹೆಸರು',
      'App language': 'ಅಪ್ಲಿಕೇಶನ್ ಭಾಷೆ',
      'Country': 'ದೇಶ',
      'Village / Taluka': 'ಗ್ರಾಮ / ತಾಲ್ಲೂಕು',
      'Enter your village or taluka name':
          'ನಿಮ್ಮ ಗ್ರಾಮ ಅಥವಾ ತಾಲ್ಲೂಕು ಹೆಸರು ನಮೂದಿಸಿ',
      'Community languages': 'ಸಮುದಾಯ ಭಾಷೆಗಳು',
      'Required': 'ಅಗತ್ಯ',
      'Location filled from GPS': 'GPS ನಿಂದ ಸ್ಥಳ ತುಂಬಿದೆ',
      'Unable to fetch location': 'ಸ್ಥಳ ಪಡೆಯಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ',
      'New conversation': 'ಹೊಸ ಸಂಭಾಷಣೆ',
      'Image selected for analysis': 'ವಿಶ್ಲೇಷಣೆಗಾಗಿ ಚಿತ್ರ ಆಯ್ಕೆಮಾಡಲಾಗಿದೆ',
      'Take photo': 'ಫೋಟೋ ತೆಗೆಯಿರಿ',
      'Choose from gallery': 'ಗ್ಯಾಲರಿಯಿಂದ ಆಯ್ಕೆಮಾಡಿ',
      'Add a question about the image...':
          'ಚಿತ್ರದ ಬಗ್ಗೆ ಪ್ರಶ್ನೆಯನ್ನು ಜೋಡಿಸಿ...',
      'Ask about crops, diseases, weather...':
          'ಬೆಳೆಗಳು, ರೋಗಗಳು, ಹವಾಮಾನದ ಬಗ್ಗೆ ಕೇಳಿ...',
      'Voice input': 'ಧ್ವನಿ ಇನ್‌ಪುಟ್',
      'Image attached': 'ಚಿತ್ರ ಅನುಬಂಧಿಸಲಾಗಿದೆ',
      'Voice service not available': 'ಧ್ವನಿ ಸೇವೆ ಲಭ್ಯವಿಲ್ಲ',
      'Error picking image': 'ಚಿತ್ರ ಆಯ್ಕೆಯಲ್ಲಿ ತ್ರುಟಿ',
      'Image analysis request': 'ಚಿತ್ರ ವಿಶ್ಲೇಷಣೆ ಅಭ್ಯರ್ಥನೆ',

      // Voice Assistant Overlay
      'Agro AI': 'ಕೃಷಿ AI',
      'Listening...': 'ಕೇಳುತ್ತಿದೆ...',
      'Processing...': 'ಪ್ರಕ್ರಿಯೆಗೊಳಿಸುತ್ತಿದೆ...',
      '🌾 Ask me anything about farming': '🌾 ಕೃಷಿ ಬಗ್ಗೆ ನನಗೆ ಏನು ಬೇಕಾದರೂ ಕೇಳಿ',
      '💧 "How much water for rice crops?"': '💧 "ಭತ್ತದ ಬೆಳೆಗಳಿಗೆ ಎಷ್ಟು ನೀರು?"',
      '🐛 "How to control pests naturally?"':
          '🐛 "ಕೀಟಗಳನ್ನು ನೈಸರ್ಗಿಕವಾಗಿ ಹೇಗೆ ನಿಯಂತ್ರಿಸುವುದು?"',
      '🌱 "Best fertilizer for wheat?"': '🌱 "ಗೋಧಿಗೆ ಉತ್ತಮ ರಸಗೊಬ್ಬರ?"',
      '☀️ "When to plant monsoon crops?"':
          '☀️ "ಮಾನ್ಸೂನ್ ಬೆಳೆಗಳನ್ನು ಯಾವಾಗ ನೆಡುವುದು?"',

      // Ask Community Screen
      'Ask Community': 'ಸಮುದಾಯವನ್ನು ಕೇಳಿ',
      'Post to Community': 'ಸಮುದಾಯಕ್ಕೆ ಪೋಸ್ಟ್ ಮಾಡಿ',
      'Select Community Group': 'ಸಮುದಾಯ ಗುಂಪು ಆಯ್ಕೆಮಾಡಿ',
      'Agricultural Advice 🌱': 'ಕೃಷಿ ಸಲಹೆ 🌱',
      'Pest Control 🐛': 'ಕೀಟ ನಿಯಂತ್ರಣ 🐛',
      'Weather Updates 🌦️': 'ಹವಾಮಾನ ನವೀಕರಣಗಳು 🌦️',
      'Market Prices 💰': 'ಮಾರುಕಟ್ಟೆ ಬೆಲೆಗಳು 💰',
      'Your Question': 'ನಿಮ್ಮ ಪ್ರಶ್ನೆ',
      'Describe your farming problem or question...\n\nExample:\n• My tomato plants have yellow leaves, what should I do?\n• Which fertilizer is best for rice cultivation?\n• How to control pests naturally?':
          'ನಿಮ್ಮ ಕೃಷಿ ಸಮಸ್ಯೆ ಅಥವಾ ಪ್ರಶ್ನೆಯನ್ನು ವಿವರಿಸಿ...\n\nಉದಾಹರಣೆ:\n• ನನ್ನ ಟೊಮೇಟೊ ಗಿಡಗಳಿಗೆ ಹಳದಿ ಎಲೆಗಳಿವೆ, ನಾನು ಏನು ಮಾಡಬೇಕು?\n• ಭತ್ತದ ಕೃಷಿಗೆ ಯಾವ ರಸಗೊಬ್ಬರ ಉತ್ತಮ?\n• ಕೀಟಗಳನ್ನು ನೈಸರ್ಗಿಕವಾಗಿ ಹೇಗೆ ನಿಯಂತ್ರಿಸುವುದು?',
      'Add Photo (Optional)': 'ಫೋಟೋ ಸೇರಿಸಿ (ಐಚ್ಛಿಕ)',
      'Add Photo of Your Crop/Problem': 'ನಿಮ್ಮ ಬೆಳೆ/ಸಮಸ್ಯೆಯ ಫೋಟೋ ಸೇರಿಸಿ',
      'Change Photo': 'ಫೋಟೋ ಬದಲಿಸಿ',
      'Posting...': 'ಪೋಸ್ಟ್ ಮಾಡಲಾಗುತ್ತಿದೆ...',
      '💡 Tip: Add a clear photo for better responses':
          '💡 ಸಲಹೆ: ಉತ್ತಮ ಪ್ರತಿಕ್ರಿಯೆಗಾಗಿ ಸ್ಪಷ್ಟ ಫೋಟೋ ಸೇರಿಸಿ',
      'Ask your farming questions here. The community and AgroAI will help you!':
          'ಇಲ್ಲಿ ನಿಮ್ಮ ಕೃಷಿ ಪ್ರಶ್ನೆಗಳನ್ನು ಕೇಳಿ. ಸಮುದಾಯ ಮತ್ತು AgroAI ನಿಮಗೆ ಸಹಾಯ ಮಾಡುತ್ತದೆ!',
      'Please write a question or select an image':
          'ದಯವಿಟ್ಟು ಪ್ರಶ್ನೆ ಬರೆಯಿರಿ ಅಥವಾ ಚಿತ್ರ ಆಯ್ಕೆಮಾಡಿ',
      '✅ Question posted successfully!\n💡 AgroAI will respond in 5 min if no one replies':
          '✅ ಪ್ರಶ್ನೆ ಯಶಸ್ವಿಯಾಗಿ ಪೋಸ್ಟ್ ಆಗಿದೆ!\n💡 ಯಾರೂ ಪ್ರತ್ಯುತ್ತರಿಸದಿದ್ದರೆ AgroAI 5 ನಿಮಿಷದಲ್ಲಿ ಪ್ರತಿಕ್ರಿಯಿಸುತ್ತದೆ',
      'View': 'ವೀಕ್ಷಿಸಿ',
      'Sorry, I encountered an error. Please try asking again or wait for community members to respond.':
          'ಕ್ಷಮಿಸಿ, ನನಗೆ ದೋಷ ಎದುರಾಗಿದೆ. ದಯವಿಟ್ಟು ಮತ್ತೆ ಕೇಳಲು ಪ್ರಯತ್ನಿಸಿ ಅಥವಾ ಸಮುದಾಯದ ಸದಸ್ಯರು ಪ್ರತಿಕ್ರಿಯಿಸುವವರೆಗೆ ನಿರೀಕ್ಷಿಸಿ.',

      // Community Groups Screen - Kannada
      'Community Groups': 'ಸಮುದಾಯ ಗುಂಪುಗಳು',
      'Ask the Community': 'ಸಮುದಾಯವನ್ನು ಕೇಳಿ',
      'Tap to start chatting': 'ಚಾಟ್ ಪ್ರಾರಂಭಿಸಲು ಟ್ಯಾಪ್ ಮಾಡಿ',
      'No messages yet': 'ಇನ್ನೂ ಯಾವುದೇ ಸಂದೇಶಗಳಿಲ್ಲ',
      'Yesterday': 'ನಿನ್ನೆ',
      'm ago': 'ನಿಮಿಷಗಳ ಹಿಂದೆ',
      'h ago': 'ಗಂಟೆಗಳ ಹಿಂದೆ',
      'd ago': 'ದಿನಗಳ ಹಿಂದೆ',
      'members': 'ಸದಸ್ಯರು',
      'Pest Control Experts 🐛': 'ಕೀಟ ನಿಯಂತ್ರಣ ತಜ್ಞರು 🐛',
      'How it Works': 'ಇದು ಹೇಗೆ ಕೆಲಸ ಮಾಡುತ್ತದೆ',
      'Type a message': 'ಸಂದೇಶವನ್ನು ಟೈಪ್ ಮಾಡಿ',
      'Photo attached': 'ಫೋಟೋ ಲಗತ್ತಿಸಲಾಗಿದೆ',
      'Be the first to start the conversation!':
          'ಸಂಭಾಷಣೆಯನ್ನು ಪ್ರಾರಂಭಿಸುವ ಮೊದಲಿಗರಾಗಿ!',
      'Uploading image...': 'ಚಿತ್ರವನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡಲಾಗುತ್ತಿದೆ...',
      '✓ Image uploaded successfully!':
          '✓ ಚಿತ್ರವನ್ನು ಯಶಸ್ವಿಯಾಗಿ ಅಪ್‌ಲೋಡ್ ಮಾಡಲಾಗಿದೆ!',
      '🤖 AI is thinking...': '🤖 AI ಯೋಚಿಸುತ್ತಿದೆ...',
      'Type a question first, then tap AI button':
          'ಮೊದಲು ಪ್ರಶ್ನೆಯನ್ನು ಟೈಪ್ ಮಾಡಿ, ನಂತರ AI ಬಟನ್ ಟ್ಯಾಪ್ ಮಾಡಿ',
      'Ask AI for help': 'ಸಹಾಯಕ್ಕಾಗಿ AI ಅನ್ನು ಕೇಳಿ',
      'AI Auto-Response: ON': 'AI ಸ್ವಯಂ-ಪ್ರತಿಕ್ರಿಯೆ: ಆನ್',
      'AI Auto-Response: OFF': 'AI ಸ್ವಯಂ-ಪ್ರತಿಕ್ರಿಯೆ: ಆಫ್',
      '🤖 AI will respond if no one replies within 5 minutes':
          '🤖 5 ನಿಮಿಷಗಳಲ್ಲಿ ಯಾರೂ ಪ್ರತಿಕ್ರಿಯಿಸದಿದ್ದರೆ AI ಪ್ರತಿಕ್ರಿಯಿಸುತ್ತದೆ',
      '❌ AI auto-responses disabled':
          '❌ AI ಸ್ವಯಂ-ಪ್ರತಿಕ್ರಿಯೆಗಳನ್ನು ನಿಷ್ಕ್ರಿಯಗೊಳಿಸಲಾಗಿದೆ',
      'AI auto-responses are disabled':
          'AI ಸ್ವಯಂ-ಪ್ರತಿಕ್ರಿಯೆಗಳನ್ನು ನಿಷ್ಕ್ರಿಯಗೊಳಿಸಲಾಗಿದೆ',
      '✓ Message sent!': '✓ ಸಂದೇಶವನ್ನು ಕಳುಹಿಸಲಾಗಿದೆ!',
      'AgroAI Assistant ✨': 'AgroAI ಸಹಾಯಕ ✨',
      'How Community Chat Works': 'ಸಮುದಾಯ ಚಾಟ್ ಹೇಗೆ ಕೆಲಸ ಮಾಡುತ್ತದೆ',
      'Got it!': 'ಅರ್ಥವಾಯಿತು!',
      '💬 Real-time Messaging': '💬 ರಿಯಲ್-ಟೈಮ್ ಸಂದೇಶ',
      'All messages are synced in real-time with other farmers. You can share text, images, and get instant responses from the community.':
          'ಎಲ್ಲಾ ಸಂದೇಶಗಳು ಇತರ ರೈತರೊಂದಿಗೆ ರಿಯಲ್-ಟೈಮ್‌ನಲ್ಲಿ ಸಿಂಕ್ ಆಗುತ್ತವೆ. ನೀವು ಪಠ್ಯ, ಚಿತ್ರಗಳನ್ನು ಹಂಚಿಕೊಳ್ಳಬಹುದು ಮತ್ತು ಸಮುದಾಯದಿಂದ ತ್ವರಿತ ಪ್ರತಿಕ್ರಿಯೆಗಳನ್ನು ಪಡೆಯಬಹುದು.',
      '🤖 AI Assistant': '🤖 AI ಸಹಾಯಕ',
      'AgroAI automatically responds if no one replies within 30 seconds. You can also manually ask AI by tapping the 🧠 button.':
          '30 ಸೆಕೆಂಡುಗಳಲ್ಲಿ ಯಾರೂ ಪ್ರತಿಕ್ರಿಯಿಸದಿದ್ದರೆ AgroAI ಸ್ವಯಂಚಾಲಿತವಾಗಿ ಪ್ರತಿಕ್ರಿಯಿಸುತ್ತದೆ. ನೀವು 🧠 ಬಟನ್ ಟ್ಯಾಪ್ ಮಾಡುವ ಮೂಲಕ ಹಸ್ತಚಾಲಿತವಾಗಿ AI ಅನ್ನು ಕೇಳಬಹುದು.',
      '🌍 Language Support': '🌍 ಭಾಷಾ ಬೆಂಬಲ',
      'AI responds in your selected language':
          'AI ನಿಮ್ಮ ಆಯ್ದ ಭಾಷೆಯಲ್ಲಿ ಪ್ರತಿಕ್ರಿಯಿಸುತ್ತದೆ',
      'Set your language in Profile > Language Preferences.':
          'ಪ್ರೊಫೈಲ್ > ಭಾಷಾ ಆದ್ಯತೆಗಳಲ್ಲಿ ನಿಮ್ಮ ಭಾಷೆಯನ್ನು ಹೊಂದಿಸಿ.',
      '🔔 AI Auto-Response Toggle': '🔔 AI ಸ್ವಯಂ-ಪ್ರತಿಕ್ರಿಯೆ ಟಾಗಲ್',
      'Use the robot icon (🤖) in the top bar to enable/disable automatic AI responses. When disabled, AI only responds when you tap the 🧠 button.':
          'ಸ್ವಯಂಚಾಲಿತ AI ಪ್ರತಿಕ್ರಿಯೆಗಳನ್ನು ಸಕ್ರಿಯಗೊಳಿಸಲು/ನಿಷ್ಕ್ರಿಯಗೊಳಿಸಲು ಮೇಲಿನ ಪಟ್ಟಿಯಲ್ಲಿರುವ ರೋಬೋಟ್ ಐಕಾನ್ (🤖) ಬಳಸಿ. ನಿಷ್ಕ್ರಿಯಗೊಳಿಸಿದಾಗ, ನೀವು 🧠 ಬಟನ್ ಟ್ಯಾಪ್ ಮಾಡಿದಾಗ ಮಾತ್ರ AI ಪ್ರತಿಕ್ರಿಯಿಸುತ್ತದೆ.',
      '📷 Image Sharing': '📷 ಚಿತ್ರ ಹಂಚಿಕೆ',
      'Tap the image icon to share photos of crops, pests, or diseases. AI can analyze images and provide advice.':
          'ಬೆಳೆಗಳು, ಕೀಟಗಳು ಅಥವಾ ರೋಗಗಳ ಫೋಟೋಗಳನ್ನು ಹಂಚಿಕೊಳ್ಳಲು ಚಿತ್ರ ಐಕಾನ್ ಟ್ಯಾಪ್ ಮಾಡಿ. AI ಚಿತ್ರಗಳನ್ನು ವಿಶ್ಲೇಷಿಸಬಹುದು ಮತ್ತು ಸಲಹೆಯನ್ನು ನೀಡಬಹುದು.',
      '🗑️ Chat History': '🗑️ ಚಾಟ್ ಇತಿಹಾಸ',
      'Messages older than 7 days are automatically deleted to keep chats relevant and storage-efficient.':
          'ಚಾಟ್‌ಗಳನ್ನು ಸಂಬಂಧಿತ ಮತ್ತು ಸಂಗ್ರಹಣೆ-ಸಮರ್ಥವಾಗಿ ಇರಿಸಲು 7 ದಿನಗಳಿಗಿಂತ ಹಳೆಯ ಸಂದೇಶಗಳನ್ನು ಸ್ವಯಂಚಾಲಿತವಾಗಿ ಅಳಿಸಲಾಗುತ್ತದೆ.',
      'Clear Chat History?': 'ಚಾಟ್ ಇತಿಹಾಸವನ್ನು ತೆರವುಗೊಳಿಸುವುದೇ?',
      'This will permanently delete all messages in this group. This action cannot be undone.\n\nNote: This only clears messages, not the group itself.':
          'ಇದು ಈ ಗುಂಪಿನಲ್ಲಿರುವ ಎಲ್ಲಾ ಸಂದೇಶಗಳನ್ನು ಶಾಶ್ವತವಾಗಿ ಅಳಿಸುತ್ತದೆ. ಈ ಕ್ರಿಯೆಯನ್ನು ರದ್ದುಗೊಳಿಸಲಾಗುವುದಿಲ್ಲ.\n\nಗಮನಿಸಿ: ಇದು ಸಂದೇಶಗಳನ್ನು ಮಾತ್ರ ತೆರವುಗೊಳಿಸುತ್ತದೆ, ಗುಂಪನ್ನು ಅಲ್ಲ.',
      'Clear History': 'ಇತಿಹಾಸವನ್ನು ತೆರವುಗೊಳಿಸಿ',
      'Clearing chat history...': 'ಚಾಟ್ ಇತಿಹಾಸವನ್ನು ತೆರವುಗೊಳಿಸಲಾಗುತ್ತಿದೆ...',
      '✓ Cleared': '✓ ತೆರವುಗೊಳಿಸಲಾಗಿದೆ',
      'Error clearing history': 'ಇತಿಹಾಸವನ್ನು ತೆರವುಗೊಳಿಸುವಲ್ಲಿ ದೋಷ',
      'Crop Health (NDVI/LAI/Chl)': 'ಬೆಳೆ ಆರೋಗ್ಯ (NDVI/LAI/Chl)',
      'No data': 'ಡೇಟಾ ಇಲ್ಲ',
      'Loading crop health data...':
          'ಬೆಳೆ ಆರೋಗ್ಯ ಡೇಟಾವನ್ನು ಲೋಡ್ ಮಾಡಲಾಗುತ್ತಿದೆ...',
      'NDVI': 'NDVI',
      'LAI (proxy)': 'LAI (ಪ್ರಾಕ್ಸಿ)',
      'Chlorophyll idx (proxy)': 'ಕ್ಲೋರೊಫಿಲ್ idx (ಪ್ರಾಕ್ಸಿ)',
      'Vegetation Index': 'ಸಸ್ಯವರ್ಗ ಸೂಚ್ಯಂಕ',
      'Leaf Area Index': 'ಎಲೆ ವಿಸ್ತೀರ್ಣ ಸೂಚ್ಯಂಕ',
      'Chlorophyll Content': 'ಕ್ಲೋರೊಫಿಲ್ ವಿಷಯ',
      'See relevant information on': 'ಸಂಬಂಧಿತ ಮಾಹಿತಿಯನ್ನು ನೋಡಿ',
      'Sowing Date': 'ಬಿತ್ತನೆ ದಿನಾಂಕ',
      'By Task': 'ಕಾರ್ಯದ ಮೂಲಕ',
      'By Stage': 'ಹಂತದ ಮೂಲಕ',
      'Plant Selection': 'ಸಸ್ಯ ಆಯ್ಕೆ',
      'Planting': 'ನೆಟ್ಟಿಗೆ',
      'Plant Training': 'ಸಸ್ಯ ತರಬೇತಿ',
      'Monitoring': 'ಮೇಲ್ವಿಚಾರಣೆ',
      'Site Selection': 'ಸ್ಥಳ ಆಯ್ಕೆ',
      'Field Preparation': 'ಹೊಲ ತಯಾರಿಕೆ',
      'Weeding': 'ಕಳೆ ತೆಗೆಯುವಿಕೆ',
      'Fertilization Organic': 'ಜೈವಿಕ ಗೊಬ್ಬರ',
      'Fertilization Chemical': 'ರಾಸಾಯನಿಕ ಗೊಬ್ಬರ',
      'Preventive Measure': 'ತಡೆಗಟ್ಟುವ ಕ್ರಮ',
      'Plant Protection Chemical': 'ರಾಸಾಯನಿಕ ಸಸ್ಯ ರಕ್ಷಣೆ',
      'Plant Protection Organic': 'ಜೈವಿಕ ಸಸ್ಯ ರಕ್ಷಣೆ',
      'Harvesting': 'ಕೊಯ್ಲು',
      'Post Harvest': 'ಕೊಯ್ಲು ನಂತರ',
      '🤖 AI is creating your cultivation plan...':
          '🤖 AI ನಿಮ್ಮ ಕೃಷಿ ಯೋಜನೆಯನ್ನು ರಚಿಸುತ್ತಿದೆ...',
      'Generating stage-by-stage tasks for':
          'ಗಾಗಿ ಹಂತ-ಹಂತದ ಕಾರ್ಯಗಳನ್ನು ಉತ್ಪಾದಿಸಲಾಗುತ್ತಿದೆ',
      'Cultivation Plan': 'ಕೃಷಿ ಯೋಜನೆ',
      'Regenerate Plan': 'ಯೋಜನೆಯನ್ನು ಮರುಸೃಷ್ಟಿಸಿ',
      'Overall Progress': 'ಒಟ್ಟಾರೆ ಪ್ರಗತಿ',
      'Complete': 'ಪೂರ್ಣಗೊಂಡಿತು',
      'Completed on': 'ಅನ್ನು ಪೂರ್ಣಗೊಳಿಸಲಾಗಿದೆ',
      'Tasks:': 'ಕಾರ್ಯಗಳು:',
      'Generate Your Cultivation Plan': 'ನಿಮ್ಮ ಕೃಷಿ ಯೋಜನೆಯನ್ನು ರಚಿಸಿ',
      'AI will create a personalized stage-by-stage checklist for':
          'AI ನಿಮಗಾಗಿ ವೈಯಕ್ತಿಕಗೊಳಿಸಿದ ಹಂತ-ಹಂತದ ಪರಿಶೀಲನಾಪಟ್ಟಿಯನ್ನು ರಚಿಸುತ್ತದೆ',
      'cultivation based on your sowing date.':
          'ನಿಮ್ಮ ಬಿತ್ತನೆ ದಿನಾಂಕದ ಆಧಾರದ ಮೇಲೆ ಕೃಷಿ.',
      'Choose the date your sowing was done or\\nplanned.':
          'ನಿಮ್ಮ ಬಿತ್ತನೆ ಮಾಡಿದ ಅಥವಾ\\nಯೋಜಿಸಿದ ದಿನಾಂಕವನ್ನು ಆರಿಸಿ.',
      'Add sowing date to start': 'ಪ್ರಾರಂಭಿಸಲು ಬಿತ್ತನೆ ದಿನಾಂಕವನ್ನು ಸೇರಿಸಿ',
      '✓ Stage marked as complete!':
          '✓ ಹಂತವನ್ನು ಪೂರ್ಣಗೊಳಿಸಲಾಗಿದೆ ಎಂದು ಗುರುತಿಸಲಾಗಿದೆ!',
      'Stage marked as incomplete': 'ಹಂತವನ್ನು ಅಪೂರ್ಣವೆಂದು ಗುರುತಿಸಲಾಗಿದೆ',
      'For': 'ಗಾಗಿ',
      'Cultivation': 'ಕೃಷಿ',
      'Read aloud': 'ಜೋರಾಗಿ ಓದಿ',
      '🤖 AI is generating detailed information...':
          '🤖 AI ವಿವರವಾದ ಮಾಹಿತಿಯನ್ನು ಉತ್ಪಾದಿಸುತ್ತಿದೆ...',
      'This may take 10-15 seconds': 'ಇದು 10-15 ಸೆಕೆಂಡುಗಳನ್ನು ತೆಗೆದುಕೊಳ್ಳಬಹುದು',
      'AI-Generated Expert Advice': 'AI-ಉತ್ಪಾದಿತ ತಜ್ಞ ಸಲಹೆ',
      'This information is AI-generated. Always consult with local agricultural experts for best results.':
          'ಈ ಮಾಹಿತಿ AI-ಉತ್ಪಾದಿತವಾಗಿದೆ. ಉತ್ತಮ ಫಲಿತಾಂಶಗಳಿಗಾಗಿ ಯಾವಾಗಲೂ ಸ್ಥಳೀಯ ಕೃಷಿ ತಜ್ಞರೊಂದಿಗೆ ಸಂಪರ್ಕಿಸಿ.',
      // Fertilizer Calculator - Kannada
      'Fertilizer Calculator': 'ಗೊಬ್ಬರ ಲೆಕ್ಕಾಚಾರ',
      'Nutrient quantities': 'ಪೋಷಕಾಂಶಗಳ ಪ್ರಮಾಣ',
      'Reset': 'ಮರುಹೊಂದಿಸು',
      'Save': 'ಉಳಿಸು',
      'Edit': 'ಸಂಪಾದಿಸು',
      'Based on your field size and crop, we\'ve selected a nutrient ratio for you':
          'ನಿಮ್ಮ ಹೊಲದ ಗಾತ್ರ ಮತ್ತು ಬೆಳೆಯ ಆಧಾರದ ಮೇಲೆ, ನಾವು ನಿಮಗಾಗಿ ಪೋಷಕಾಂಶ ಅನುಪಾತವನ್ನು ಆಯ್ಕೆ ಮಾಡಿದ್ದೇವೆ',
      'Unit': 'ಘಟಕ',
      'Plot size': 'ಜಮೀನಿನ ಗಾತ್ರ',
      'Sizes smaller than one unit are expressed as 0. Example: half acre = 0.5':
          'ಒಂದು ಘಟಕಕ್ಕಿಂತ ಚಿಕ್ಕ ಗಾತ್ರಗಳನ್ನು 0 ಎಂದು ವ್ಯಕ್ತಪಡಿಸಲಾಗುತ್ತದೆ. ಉದಾಹರಣೆ: ಅರ್ಧ ಎಕರೆ = 0.5',
      'The amount of nutrients is based on your field size and assumes no existing nutrients. If you\'ve tested your field and found nutrient levels, please adjust the recommended amount accordingly':
          'ಪೋಷಕಾಂಶಗಳ ಪ್ರಮಾಣವು ನಿಮ್ಮ ಹೊಲದ ಗಾತ್ರವನ್ನು ಆಧರಿಸಿದೆ ಮತ್ತು ಯಾವುದೇ ಅಸ್ತಿತ್ವದಲ್ಲಿರುವ ಪೋಷಕಾಂಶಗಳಿಲ್ಲ ಎಂದು ಭಾವಿಸುತ್ತದೆ. ನೀವು ನಿಮ್ಮ ಹೊಲವನ್ನು ಪರೀಕ್ಷಿಸಿದ್ದರೆ ಮತ್ತು ಪೋಷಕಾಂಶ ಮಟ್ಟವನ್ನು ಕಂಡುಕೊಂಡಿದ್ದರೆ, ದಯವಿಟ್ಟು ಶಿಫಾರಸು ಮಾಡಿದ ಪ್ರಮಾಣವನ್ನು ಅದಕ್ಕೆ ಅನುಗುಣವಾಗಿ ಸರಿಹೊಂದಿಸಿ',
      'Choose your crop': 'ನಿಮ್ಮ ಬೆಳೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'Search crops': 'ಬೆಳೆಗಳನ್ನು ಹುಡುಕಿ',
      'Your crops': 'ನಿಮ್ಮ ಬೆಳೆಗಳು',
      'Select your crop': 'ನಿಮ್ಮ ಬೆಳೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'Search': 'ಹುಡುಕಿ',
      'Other crops': 'ಇತರ ಬೆಳೆಗಳು',
      'Choose your preferred fertilizer combination (recommended amount for one season):':
          'ನಿಮ್ಮ ಆದ್ಯತೆಯ ಗೊಬ್ಬರ ಸಂಯೋಜನೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ (ಒಂದು ಋತುವಿಗೆ ಶಿಫಾರಸು ಮಾಡಿದ ಪ್ರಮಾಣ):',
      'Opening products soon': 'ಶೀಘ್ರದಲ್ಲೇ ಉತ್ಪನ್ನಗಳನ್ನು ತೆರೆಯಲಾಗುತ್ತಿದೆ',
      'Find Products': 'ಉತ್ಪನ್ನಗಳನ್ನು ಹುಡುಕಿ',
      'Benefits of': 'ಪ್ರಯೋಜನಗಳು',
      'fertilizer': 'ಗೊಬ್ಬರ',
      'Acre': 'ಎಕರೆ',
      'Hectare': 'ಹೆಕ್ಟೇರ್',
      'Gunta': 'ಗುಂಠೆ',
      'Bags': 'ಚೀಲಗಳು',
      'Plan your fertilizer needs for your crops here. First, enter your field size and crop, then tap Calculate.':
          'ನಿಮ್ಮ ಬೆಳೆಗಳಿಗೆ ಗೊಬ್ಬರದ ಅಗತ್ಯತೆಗಳನ್ನು ಇಲ್ಲಿ ಯೋಜಿಸಿ. ಮೊದಲು, ನಿಮ್ಮ ಹೊಲದ ಗಾತ್ರ ಮತ್ತು ಬೆಳೆಯನ್ನು ನಮೂದಿಸಿ, ನಂತರ ಲೆಕ್ಕಾಚಾರ ಮಾಡಿ ಟ್ಯಾಪ್ ಮಾಡಿ.',
      // Add Field Screen - Kannada
      'Draw your field': 'ನಿಮ್ಮ ಹೊಲವನ್ನು ಬರೆಯಿರಿ',
      'Point': 'ಬಿಂದು',
      'added': 'ಸೇರಿಸಲಾಗಿದೆ',
      'Point inserted between points': 'ಬಿಂದುಗಳ ನಡುವೆ ಬಿಂದು ಸೇರಿಸಲಾಗಿದೆ',
      'and': 'ಮತ್ತು',
      'Point removed.': 'ಬಿಂದು ತೆಗೆದುಹಾಕಲಾಗಿದೆ.',
      'points remaining.': 'ಬಿಂದುಗಳು ಉಳಿದಿವೆ.',
      'Clear All Points': 'ಎಲ್ಲಾ ಬಿಂದುಗಳನ್ನು ತೆರವುಗೊಳಿಸಿ',
      'Are you sure you want to remove all':
          'ನೀವು ನಿಜವಾಗಿಯೂ ಎಲ್ಲವನ್ನೂ ತೆಗೆದುಹಾಕಲು ಬಯಸುವಿರಾ',
      'points?': 'ಬಿಂದುಗಳು?',
      'All points cleared': 'ಎಲ್ಲಾ ಬಿಂದುಗಳನ್ನು ತೆರವುಗೊಳಿಸಲಾಗಿದೆ',
      'Field too large. Please draw a smaller area.':
          'ಹೊಲ ತುಂಬಾ ದೊಡ್ಡದಾಗಿದೆ. ದಯವಿಟ್ಟು ಸಣ್ಣ ಪ್ರದೇಶವನ್ನು ಬರೆಯಿರಿ.',
      'Polygon self-intersects. Undo last points.':
          'ಬಹುಭುಜಾಕೃತಿ ಸ್ವಯಂ-ಛೇದನೆಯಾಗುತ್ತದೆ. ಕೊನೆಯ ಬಿಂದುಗಳನ್ನು ರದ್ದುಗೊಳಿಸಿ.',
      'Congratulations 🎉': 'ಅಭಿನಂದನೆಗಳು 🎉',
      'You created another field': 'ನೀವು ಇನ್ನೊಂದು ಹೊಲವನ್ನು ರಚಿಸಿದ್ದೀರಿ',
      'Now you can start managing your field and get a tailored fertilization scheme':
          'ಈಗ ನೀವು ನಿಮ್ಮ ಹೊಲವನ್ನು ನಿರ್ವಹಿಸಲು ಪ್ರಾರಂಭಿಸಬಹುದು ಮತ್ತು ಅನುಕೂಲಿತ ಗೊಬ್ಬರ ಯೋಜನೆಯನ್ನು ಪಡೆಯಬಹುದು',
      'Go to your field': 'ನಿಮ್ಮ ಹೊಲಕ್ಕೆ ಹೋಗಿ',
      'Tap on the corners of your field to draw the shape':
          'ಆಕಾರವನ್ನು ಬರೆಯಲು ನಿಮ್ಮ ಹೊಲದ ಮೂಲೆಗಳ ಮೇಲೆ ಟ್ಯಾಪ್ ಮಾಡಿ',
      'points added': 'ಬಿಂದುಗಳನ್ನು ಸೇರಿಸಲಾಗಿದೆ',
      'Tap blue edges to insert points • Drag points to adjust • Area:':
          'ಬಿಂದುಗಳನ್ನು ಸೇರಿಸಲು ನೀಲಿ ಅಂಚುಗಳ ಮೇಲೆ ಟ್ಯಾಪ್ ಮಾಡಿ • ಸರಿಹೊಂದಿಸಲು ಬಿಂದುಗಳನ್ನು ಎಳೆಯಿರಿ • ವಿಸ್ತೀರ್ಣ:',
      'Undo': 'ರದ್ದುಗೊಳಿಸು',
      'Create field': 'ಹೊಲವನ್ನು ರಚಿಸಿ',
      'Map failed to load': 'ನಕ್ಷೆ ಲೋಡ್ ವಿಫಲವಾಗಿದೆ',
      'Unknown error. Open browser console for details.':
          'ಅಜ್ಞಾತ ದೋಷ. ವಿವರಗಳಿಗಾಗಿ ಬ್ರೌಸರ್ ಕನ್ಸೋಲ್ ತೆರೆಯಿರಿ.',
      'Troubleshooting steps:': 'ಸಮಸ್ಯೆ ನಿವಾರಣೆ ಹಂತಗಳು:',
      'Getting your location...': 'ನಿಮ್ಮ ಸ್ಥಳವನ್ನು ಪಡೆಯಲಾಗುತ್ತಿದೆ...',
      '📍 Moved to your current location':
          '📍 ನಿಮ್ಮ ಪ್ರಸ್ತುತ ಸ್ಥಳಕ್ಕೆ ಸ್ಥಳಾಂತರಿಸಲಾಗಿದೆ',
      'Location Error:': 'ಸ್ಥಾನ ದೋಷ:',
      'gunta': 'ಗುಂಠೆ',
      'hectares': 'ಹೆಕ್ಟೇರ್‌ಗಳು',
      'Drag to move • Tap to adjust':
          'ಸ್ಥಳಾಂತರಿಸಲು ಎಳೆಯಿರಿ • ಸರಿಹೊಂದಿಸಲು ಟ್ಯಾಪ್ ಮಾಡಿ',
      '📍 Your Location': '📍 ನಿಮ್ಮ ಸ್ಥಳ',
      'GPS tracked position': 'GPS ಟ್ರ್ಯಾಕ್ ಮಾಡಿದ ಸ್ಥಾನ',
      'Ensure a valid Google Maps JavaScript API key with billing enabled.':
          'ಬಿಲ್ಲಿಂಗ್ ಸಕ್ರಿಯಗೊಳಿಸಿದ ಮಾನ್ಯ Google ನಕ್ಷೆಗಳ JavaScript API ಕೀ ಖಚಿತಪಡಿಸಿಕೊಳ್ಳಿ.',
      'Enable required APIs: Maps JavaScript API, Geocoding API (if reverse geocode), Geolocation API.':
          'ಅಗತ್ಯವಿರುವ API ಗಳನ್ನು ಸಕ್ರಿಯಗೊಳಿಸಿ: ನಕ್ಷೆಗಳ JavaScript API, ಜಿಯೋಕೋಡಿಂಗ್ API (ರಿವರ್ಸ್ ಜಿಯೋಕೋಡ್ ಆಗಿದ್ದರೆ), ಜಿಯೋಲೊಕೇಶನ್ API.',
      'Check network console for quota or referrer errors.':
          'ಕೋಟಾ ಅಥವಾ ರೆಫರರ್ ದೋಷಗಳಿಗಾಗಿ ನೆಟ್‌ವರ್ಕ್ ಕನ್ಸೋಲ್ ಪರಿಶೀಲಿಸಿ.',
      'If using key via --dart-define=GOOGLE_MAPS_API_KEY, confirm build command included it.':
          '--dart-define=GOOGLE_MAPS_API_KEY ಮೂಲಕ ಕೀ ಬಳಸುತ್ತಿದ್ದರೆ, ಬಿಲ್ಡ್ ಕಮಾಂಡ್ ಅದನ್ನು ಸೇರಿಸಿದೆ ಎಂದು ದೃಢೀಕರಿಸಿ.',
      'Clear browser cache / hard reload if key recently added.':
          'ಕೀ ಇತ್ತೀಚೆಗೆ ಸೇರಿಸಿದ್ದರೆ ಬ್ರೌಸರ್ ಕ್ಯಾಶ್ ತೆರವುಗೊಳಿಸಿ / ಹಾರ್ಡ್ ರೀಲೋಡ್ ಮಾಡಿ.',
      // Field Detail Screen - Kannada
      'My field': 'ನನ್ನ ಹೊಲ',
      'Edit field name': 'ಹೊಲದ ಹೆಸರನ್ನು ಬದಲಾಯಿಸಿ',
      'Enter a name that helps you identify this field':
          'ಈ ಹೊಲವನ್ನು ಗುರುತಿಸಲು ಸಹಾಯ ಮಾಡುವ ಹೆಸರನ್ನು ನಮೂದಿಸಿ',
      'Field renamed to': 'ಹೊಲದ ಹೆಸರನ್ನು ಬದಲಾಯಿಸಲಾಗಿದೆ',
      'Delete field': 'ಹೊಲವನ್ನು ಅಳಿಸಿ',
      'Are you sure you want to delete': 'ನೀವು ಖಚಿತವಾಗಿ ಅಳಿಸಲು ಬಯಸುವಿರಾ',
      'this field': 'ಈ ಹೊಲ',
      'This action cannot be undone. All field data will be permanently deleted.':
          'ಈ ಕ್ರಿಯೆಯನ್ನು ರದ್ದು ಮಾಡಲಾಗುವುದಿಲ್ಲ. ಎಲ್ಲಾ ಹೊಲದ ಮಾಹಿತಿಯನ್ನು ಶಾಶ್ವತವಾಗಿ ಅಳಿಸಲಾಗುತ್ತದೆ.',
      'Field deleted successfully': 'ಹೊಲವನ್ನು ಯಶಸ್ವಿಯಾಗಿ ಅಳಿಸಲಾಗಿದೆ',
      'Failed to delete field': 'ಹೊಲವನ್ನು ಅಳಿಸಲು ವಿಫಲವಾಗಿದೆ',
      'Could not open Google Maps': 'ಗೂಗಲ್ ನಕ್ಷೆಗಳನ್ನು ತೆರೆಯಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ',
      'View on Maps': 'ನಕ್ಷೆಯಲ್ಲಿ ನೋಡಿ',
      'Spray Advisory': 'ಸಿಂಪಡಣೆ ಸಲಹೆ',
      'Fertilizer Calc': 'ಗೊಬ್ಬರ ಲೆಕ್ಕಾಚಾರ',
      'Add Notes': 'ಟಿಪ್ಪಣಿಗಳನ್ನು ಸೇರಿಸಿ',
      'Share Field': 'ಹೊಲವನ್ನು ಹಂಚಿಕೊಳ್ಳಿ',
      'Field Statistics': 'ಹೊಲದ ಅಂಕಿಅಂಶಗಳು',
      'Days Active': 'ಸಕ್ರಿಯ ದಿನಗಳು',
      'Crop Status': 'ಬೆಳೆ ಸ್ಥಿತಿ',
      'No crop': 'ಬೆಳೆ ಇಲ್ಲ',
      'Total Nutrients': 'ಒಟ್ಟು ಪೋಷಕಾಂಶಗಳು',
      'kg required': 'ಕೆಜಿ ಅಗತ್ಯ',
      'Spray Status': 'ಸಿಂಪಡಣೆ ಸ್ಥಿತಿ',
      'Last:': 'ಕೊನೆಯದು:',
      'Add a crop to your field': 'ನಿಮ್ಮ ಹೊಲಕ್ಕೆ ಬೆಳೆಯನ್ನು ಸೇರಿಸಿ',
      'Unlock personalized insights tailored to your crop and field':
          'ನಿಮ್ಮ ಬೆಳೆ ಮತ್ತು ಹೊಲಕ್ಕೆ ಸರಿಹೊಂದುವ ವೈಯಕ್ತಿಕ ಒಳನೋಟಗಳನ್ನು ಅನ್ಲಾಕ್ ಮಾಡಿ',
      'Add crop': 'ಬೆಳೆಯನ್ನು ಸೇರಿಸಿ',
      'TAP': 'ಟ್ಯಾಪ್',
      'Recent Activity': 'ಇತ್ತೀಚಿನ ಚಟುವಟಿಕೆ',
      'activities': 'ಚಟುವಟಿಕೆಗಳು',
      'Field Created': 'ಹೊಲವನ್ನು ರಚಿಸಲಾಗಿದೆ',
      'was created': 'ರಚಿಸಲಾಗಿದೆ',
      'Crop Selected': 'ಬೆಳೆಯನ್ನು ಆಯ್ಕೆ ಮಾಡಲಾಗಿದೆ',
      'was selected for this field': 'ಈ ಹೊಲಕ್ಕಾಗಿ ಆಯ್ಕೆ ಮಾಡಲಾಗಿದೆ',
      'Nutrients Calculated': 'ಪೋಷಕಾಂಶಗಳನ್ನು ಲೆಕ್ಕಹಾಕಲಾಗಿದೆ',
      'NPK requirements calculated and fertilizer plan generated':
          'ಎನ್‌ಪಿಕೆ ಅಗತ್ಯಗಳನ್ನು ಲೆಕ್ಕಹಾಕಲಾಗಿದೆ ಮತ್ತು ಗೊಬ್ಬರ ಯೋಜನೆಯನ್ನು ರಚಿಸಲಾಗಿದೆ',
      'Spray Advisory Updated': 'ಸಿಂಪಡಣೆ ಸಲಹೆಯನ್ನು ನವೀಕರಿಸಲಾಗಿದೆ',
      'Weather-based spray recommendations updated':
          'ಹವಾಮಾನ ಆಧಾರಿತ ಸಿಂಪಡಣೆ ಶಿಫಾರಸುಗಳನ್ನು ನವೀಕರಿಸಲಾಗಿದೆ',
      'Just now': 'ಈಗಷ್ಟೇ',
      'Notes saved successfully!': 'ಟಿಪ್ಪಣಿಗಳನ್ನು ಯಶಸ್ವಿಯಾಗಿ ಉಳಿಸಲಾಗಿದೆ!',
      'Location updated successfully!': 'ಸ್ಥಳವನ್ನು ಯಶಸ್ವಿಯಾಗಿ ನವೀಕರಿಸಲಾಗಿದೆ!',
      'Field data ready to share!': 'ಹೊಲದ ಮಾಹಿತಿಯನ್ನು ಹಂಚಿಕೊಳ್ಳಲು ಸಿದ್ಧವಾಗಿದೆ!',
      'Copied to clipboard!': 'ಕ್ಲಿಪ್‌ಬೋರ್ಡ್‌ಗೆ ನಕಲಿಸಲಾಗಿದೆ!',
      'Optimal': 'ಅತ್ಯುತ್ತಮ',
      'Unfavourable': 'ಪ್ರತಿಕೂಲ',
      'Poor': 'ಕೆಟ್ಟ',
      'Perfect conditions for spraying. Go ahead!':
          'ಸಿಂಪಡಣೆಗೆ ಪರಿಪೂರ್ಣ ಪರಿಸ್ಥಿತಿಗಳು. ಮುಂದುವರಿಯಿರಿ!',
      'Proceed with caution. Monitor conditions closely.':
          'ಎಚ್ಚರಿಕೆಯಿಂದ ಮುಂದುವರಿಯಿರಿ. ಪರಿಸ್ಥಿತಿಗಳನ್ನು ನಿಕಟವಾಗಿ ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಿ.',
      'Not recommended to spray right now.':
          'ಇದೀಗ ಸಿಂಪಡಣೆ ಮಾಡಲು ಶಿಫಾರಸು ಮಾಡಲಾಗಿಲ್ಲ.',
      'Current Weather Conditions': 'ಪ್ರಸ್ತುತ ಹವಾಮಾನ ಪರಿಸ್ಥಿತಿಗಳು',
      'Wind Speed': 'ಗಾಳಿಯ ವೇಗ',
      'Delta T': 'ಡೆಲ್ಟಾ ಟಿ',
      'Action Required': 'ಕ್ರಿಯೆ ಅಗತ್ಯ',
      '24-Hour Forecast': '24-ಗಂಟೆಗಳ ಮುನ್ಸೂಚನೆ',
      'Plan your spraying schedule based on weather predictions':
          'ಹವಾಮಾನ ಮುನ್ಸೂಚನೆಗಳ ಆಧಾರದ ಮೇಲೆ ನಿಮ್ಮ ಸಿಂಪಡಣೆ ವೇಳಾಪಟ್ಟಿಯನ್ನು ಯೋಜಿಸಿ',
      'Best Times to Spray': 'ಸಿಂಪಡಣೆಗೆ ಉತ್ತಮ ಸಮಯಗಳು',
      'Spraying Guidelines': 'ಸಿಂಪಡಣೆ ಮಾರ್ಗಸೂಚಿಗಳು',
      'Safety Guidelines': 'ಸುರಕ್ಷತಾ ಮಾರ್ಗಸೂಚಿಗಳು',
      'Equipment Recommendations': 'ಉಪಕರಣ ಶಿಫಾರಸುಗಳು',
      'Best Practices': 'ಉತ್ತಮ ಅಭ್ಯಾಸಗಳು',
      'Cool': 'ತಂಪಾಗಿದೆ',
      'Check wind direction before spraying':
          'ಸಿಂಪಡಣೆ ಮಾಡುವ ಮೊದಲು ಗಾಳಿಯ ದಿಕ್ಕನ್ನು ಪರಿಶೀಲಿಸಿ',
      'Ensure proper PPE is worn':
          'ಸರಿಯಾದ ವೈಯಕ್ತಿಕ ರಕ್ಷಣಾ ಸಾಧನಗಳನ್ನು ಧರಿಸಿರುವುದನ್ನು ಖಚಿತಪಡಿಸಿಕೊಳ್ಳಿ',
      'Follow label instructions carefully':
          'ಲೇಬಲ್ ಸೂಚನೆಗಳನ್ನು ಎಚ್ಚರಿಕೆಯಿಂದ ಅನುಸರಿಸಿ',
      'Keep bystanders away from spray area':
          'ಪಕ್ಕದವರನ್ನು ಸಿಂಪಡಣೆ ಪ್ರದೇಶದಿಂದ ದೂರವಿರಿಸಿ',
      'Calibrate your sprayer before use':
          'ಬಳಕೆ ಮಾಡುವ ಮೊದಲು ನಿಮ್ಮ ಸಿಂಪಡಣೆ ಯಂತ್ರವನ್ನು ಮಾಪನಾಂಕ ನಿರ್ಣಯಿಸಿ',
      'Use appropriate nozzle types': 'ಸೂಕ್ತ ನಳಿಕೆ ಪ್ರಕಾರಗಳನ್ನು ಬಳಸಿ',
      'Maintain proper spray pressure': 'ಸರಿಯಾದ ಸಿಂಪಡಣೆ ಒತ್ತಡವನ್ನು ನಿರ್ವಹಿಸಿ',
      'Clean equipment after use': 'ಬಳಕೆಯ ನಂತರ ಉಪಕರಣಗಳನ್ನು ಸ್ವಚ್ಛಗೊಳಿಸಿ',
      'Spray during early morning or late evening':
          'ಮುಂಜಾನೆ ಅಥವಾ ಸಂಜೆ ಸಿಂಪಡಣೆ ಮಾಡಿ',
      'Avoid spraying during high temperatures':
          'ಹೆಚ್ಚಿನ ತಾಪಮಾನದ ಸಮಯದಲ್ಲಿ ಸಿಂಪಡಣೆ ಮಾಡುವುದನ್ನು ತಪ್ಪಿಸಿ',
      'Check weather forecast before spraying':
          'ಸಿಂಪಡಣೆ ಮಾಡುವ ಮೊದಲು ಹವಾಮಾನ ಮುನ್ಸೂಚನೆಯನ್ನು ಪರಿಶೀಲಿಸಿ',
      'Maintain proper spray overlap': 'ಸರಿಯಾದ ಸಿಂಪಡಣೆ ಅತಿಕ್ರಮಣವನ್ನು ನಿರ್ವಹಿಸಿ',
      'Specific Advice for': 'ನಿರ್ದಿಷ್ಟ ಸಲಹೆ',
      'Save Field Information': 'ಹೊಲದ ಮಾಹಿತಿಯನ್ನು ಉಳಿಸಿ',
      'Saving field information...': 'ಹೊಲದ ಮಾಹಿತಿಯನ್ನು ಉಳಿಸಲಾಗುತ್ತಿದೆ...',
      'Field information saved successfully!':
          'ಹೊಲದ ಮಾಹಿತಿಯನ್ನು ಯಶಸ್ವಿಯಾಗಿ ಉಳಿಸಲಾಗಿದೆ!',
      'Failed to save field information': 'ಹೊಲದ ಮಾಹಿತಿಯನ್ನು ಉಳಿಸಲು ವಿಫಲವಾಗಿದೆ',
      'Spraying Conditions': 'ಸಿಂಪಡಣೆ ಪರಿಸ್ಥಿತಿಗಳು',
      'Current Status': 'ಪ್ರಸ್ತುತ ಸ್ಥಿತಿ',
      'What\'s This?': 'ಇದೇನು?',
      'Delta T measures the evaporation potential':
          'ಡೆಲ್ಟಾ ಟಿ ಆವಿಯಾಗುವ ಸಾಮರ್ಥ್ಯವನ್ನು ಅಳೆಯುತ್ತದೆ',
      'How It Works': 'ಇದು ಹೇಗೆ ಕೆಲಸ ಮಾಡುತ್ತದೆ',
      'Our spray advisory system analyzes multiple weather factors':
          'ನಮ್ಮ ಸಿಂಪಡಣೆ ಸಲಹಾ ವ್ಯವಸ್ಥೆಯು ಅನೇಕ ಹವಾಮಾನ ಅಂಶಗಳನ್ನು ವಿಶ್ಲೇಷಿಸುತ್ತದೆ',
      'Temperature & Humidity': 'ತಾಪಮಾನ ಮತ್ತು ಆರ್ದ್ರತೆ',
      'Delta T combines temperature and relative humidity':
          'ಡೆಲ್ಟಾ ಟಿ ತಾಪಮಾನ ಮತ್ತು ಸಾಪೇಕ್ಷ ಆರ್ದ್ರತೆಯನ್ನು ಸಂಯೋಜಿಸುತ್ತದೆ',
      'The difference between temperature and humidity gives us the Delta T value':
          'ತಾಪಮಾನ ಮತ್ತು ಆರ್ದ್ರತೆಯ ನಡುವಿನ ವ್ಯತ್ಯಾಸವು ನಮಗೆ ಡೆಲ್ಟಾ ಟಿ ಮೌಲ್ಯವನ್ನು ನೀಡುತ್ತದೆ',
      'Delta T Range': 'ಡೆಲ್ಟಾ ಟಿ ವ್ಯಾಪ್ತಿ',
      'No rain expected. Perfect for spraying.':
          'ಮಳೆಯ ನಿರೀಕ್ಷೆ ಇಲ್ಲ. ಸಿಂಪಡಣೆಗೆ ಪರಿಪೂರ್ಣ.',
      'Light winds help with spray distribution without causing drift.':
          'ಹಗುರವಾದ ಗಾಳಿಯು ವಿಚಲನವನ್ನು ಉಂಟುಮಾಡದೆ ಸಿಂಪಡಣೆ ವಿತರಣೆಗೆ ಸಹಾಯ ಮಾಡುತ್ತದೆ.',
      'Can I Trust This?': 'ನಾನು ಇದನ್ನು ನಂಬಬಹುದೇ?',
      'Our recommendations are based on proven agricultural science':
          'ನಮ್ಮ ಶಿಫಾರಸುಗಳು ಸಾಬೀತಾದ ಕೃಷಿ ವಿಜ್ಞಾನದ ಆಧಾರದ ಮೇಲೆ ಇವೆ',
      'Start spraying operations now': 'ಈಗ ಸಿಂಪಡಣೆ ಕಾರ್ಯಾಚರಣೆಗಳನ್ನು ಪ್ರಾರಂಭಿಸಿ',
      'Use recommended spray pressure and nozzles':
          'ಶಿಫಾರಸು ಮಾಡಲಾದ ಸಿಂಪಡಣೆ ಒತ್ತಡ ಮತ್ತು ನಳಿಕೆಗಳನ್ನು ಬಳಸಿ',
      'Monitor wind direction continuously':
          'ಗಾಳಿಯ ದಿಕ್ಕನ್ನು ನಿರಂತರವಾಗಿ ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಿ',
      'Complete spraying before conditions change':
          'ಪರಿಸ್ಥಿತಿಗಳು ಬದಲಾಗುವ ಮೊದಲು ಸಿಂಪಡಣೆಯನ್ನು ಪೂರ್ಣಗೊಳಿಸಿ',
      'Consider postponing if possible': 'ಸಾಧ್ಯವಾದರೆ ಮುಂದೂಡಲು ಪರಿಗಣಿಸಿ',
      'If spraying, reduce drift potential':
          'ಸಿಂಪಡಣೆ ಮಾಡುತ್ತಿದ್ದರೆ, ವಿಚಲನ ಸಾಧ್ಯತೆಯನ್ನು ಕಡಿಮೆ ಮಾಡಿ',
      'Use larger droplet sizes': 'ದೊಡ್ಡ ಹನಿ ಗಾತ್ರಗಳನ್ನು ಬಳಸಿ',
      'Monitor weather conditions closely':
          'ಹವಾಮಾನ ಪರಿಸ್ಥಿತಿಗಳನ್ನು ನಿಕಟವಾಗಿ ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಿ',
      'Be ready to stop if conditions worsen':
          'ಪರಿಸ್ಥಿತಿಗಳು ಹದಗೆಟ್ಟರೆ ನಿಲ್ಲಿಸಲು ಸಿದ್ಧರಾಗಿರಿ',
      'Wait for better conditions': 'ಉತ್ತಮ ಪರಿಸ್ಥಿತಿಗಳಿಗಾಗಿ ಕಾಯಿರಿ',
      'Check forecast for optimal windows':
          'ಅತ್ಯುತ್ತಮ ಸಮಯಗಳಿಗಾಗಿ ಮುನ್ಸೂಚನೆಯನ್ನು ಪರಿಶೀಲಿಸಿ',
      'Prepare equipment for when conditions improve':
          'ಪರಿಸ್ಥಿತಿಗಳು ಸುಧಾರಿಸಿದಾಗ ಉಪಕರಣಗಳನ್ನು ತಯಾರಿಸಿ',
      'Consider alternative pest management if urgent':
          'ತುರ್ತಾಗಿದ್ದರೆ ಪರ್ಯಾಯ ಕೀಟ ನಿರ್ವಹಣೆಯನ್ನು ಪರಿಗಣಿಸಿ',
      "What's this?": 'ಇದು ಏನು?',
      'This is our recommendation for the best time to spray your crops considering the current weather conditions.':
          'ಪ್ರಸ್ತುತ ಹವಾಮಾನ ಪರಿಸ್ಥಿತಿಗಳನ್ನು ಪರಿಗಣಿಸಿ ನಿಮ್ಮ ಬೆಳೆಗಳಿಗೆ ಸಿಂಪಡಿಸಲು ಉತ್ತಮ ಸಮಯಕ್ಕಾಗಿ ಇದು ನಮ್ಮ ಶಿಫಾರಸು.',
      'Optimal spraying conditions.': 'ಅತ್ಯುತ್ತಮ ಸಿಂಪಡಣೆ ಪರಿಸ್ಥಿತಿಗಳು.',
      'Moderate spraying conditions: Mixed environmental parameters require careful consideration before spraying.':
          'ಮಧ್ಯಮ ಸಿಂಪಡಣೆ ಪರಿಸ್ಥಿತಿಗಳು: ಮಿಶ್ರ ಪರಿಸರ ನಿಯತಾಂಕಗಳಿಗೆ ಸಿಂಪಡಣೆ ಮೊದಲು ಎಚ್ಚರಿಕೆಯಿಂದ ಪರಿಗಣನೆ ಅಗತ್ಯವಿದೆ.',
      'Unfavourable spraying conditions: Spraying your crops at this time is not recommended. Avoid spraying if possible.':
          'ಪ್ರತಿಕೂಲ ಸಿಂಪಡಣೆ ಪರಿಸ್ಥಿತಿಗಳು: ಈ ಸಮಯದಲ್ಲಿ ನಿಮ್ಮ ಬೆಳೆಗಳಿಗೆ ಸಿಂಪಡಿಸುವುದು ಶಿಫಾರಸು ಮಾಡಲಾಗಿಲ್ಲ. ಸಾಧ್ಯವಾದರೆ ಸಿಂಪಡಣೆಯನ್ನು ತಪ್ಪಿಸಿ.',
      'How does it work?': 'ಇದು ಹೇಗೆ ಕೆಲಸ ಮಾಡುತ್ತದೆ?',
      'Spraying time depends on precipitation, wind speed, air humidity, and temperature.':
          'ಸಿಂಪಡಣೆ ಸಮಯವು ಮಳೆ, ಗಾಳಿಯ ವೇಗ, ಗಾಳಿಯ ತೇವಾಂಶ ಮತ್ತು ತಾಪಮಾನವನ್ನು ಅವಲಂಬಿಸಿರುತ್ತದೆ.',
      'Temperature and humidity': 'ತಾಪಮಾನ ಮತ್ತು ತೇವಾಂಶ',
      'Optimal spraying conditions depend on the evaporation rate and how long a droplet lasts. These factors are affected by air temperature and humidity.':
          'ಅತ್ಯುತ್ತಮ ಸಿಂಪಡಣೆ ಪರಿಸ್ಥಿತಿಗಳು ಆವಿಯಾಗುವಿಕೆ ದರ ಮತ್ತು ಹನಿ ಎಷ್ಟು ಕಾಲ ಉಳಿಯುತ್ತದೆ ಎನ್ನುವುದರ ಮೇಲೆ ಅವಲಂಬಿಸಿರುತ್ತದೆ. ಈ ಅಂಶಗಳು ಗಾಳಿಯ ತಾಪಮಾನ ಮತ್ತು ತೇವಾಂಶದಿಂದ ಪ್ರಭಾವಿತವಾಗಿವೆ.',
      'Check the graph below for the best conditions, where current humidity and temperature meet in the green area.':
          'ಉತ್ತಮ ಪರಿಸ್ಥಿತಿಗಳಿಗಾಗಿ ಕೆಳಗಿನ ಗ್ರಾಫ್ ಅನ್ನು ಪರಿಶೀಲಿಸಿ, ಅಲ್ಲಿ ಪ್ರಸ್ತುತ ತೇವಾಂಶ ಮತ್ತು ತಾಪಮಾನವು ಹಸಿರು ಪ್ರದೇಶದಲ್ಲಿ ಭೇಟಿಯಾಗುತ್ತವೆ.',
      'Can I trust this?': 'ನಾನು ಇದನ್ನು ನಂಬಬಹುದೇ?',
      'Trust but verify. While we are confident in our recommendations, actual field conditions may not always align with ideals. So rely on your practical experience first.':
          'ನಂಬಿರಿ ಆದರೆ ಪರಿಶೀಲಿಸಿ. ನಾವು ನಮ್ಮ ಶಿಫಾರಸುಗಳಲ್ಲಿ ವಿಶ್ವಾಸ ಹೊಂದಿದ್ದರೂ, ನಿಜವಾದ ಕ್ಷೇತ್ರ ಪರಿಸ್ಥಿತಿಗಳು ಯಾವಾಗಲೂ ಆದರ್ಶಗಳೊಂದಿಗೆ ಹೊಂದಿಕೆಯಾಗದಿರಬಹುದು. ಆದ್ದರಿಂದ ಮೊದಲು ನಿಮ್ಮ ಪ್ರಾಯೋಗಿಕ ಅನುಭವದ ಮೇಲೆ ಅವಲಂಬಿಸಿ.',
      'Select only the crop you are growing this season':
          'ಈ ಋತುವಿನಲ್ಲಿ ನೀವು ಬೆಳೆಯುತ್ತಿರುವ ಬೆಳೆಯನ್ನು ಮಾತ್ರ ಆಯ್ಕೆಮಾಡಿ',
      '24-Hour Spray Forecast': '24-ಗಂಟೆಗಳ ಸಿಂಪಡಣೆ ಮುನ್ಸೂಚನೆ',
      'Plan your spraying activities with weather predictions':
          'ಹವಾಮಾನ ಮುನ್ಸೂಚನೆಗಳೊಂದಿಗೆ ನಿಮ್ಮ ಸಿಂಪಡಣೆ ಚಟುವಟಿಕೆಗಳನ್ನು ಯೋಜಿಸಿ',
      'Safety First': 'ಸುರಕ್ಷತೆ ಮೊದಲು',
      'Equipment Setup': 'ಉಪಕರಣ ಸೆಟಪ್',
      'Spraying time': 'ಸಿಂಪಡಣೆ ಸಮಯ',
      // Field Measurement Service translations
      'sq m': 'ಚ ಮೀ',
      'of': 'ನ',
      'seeds needed': 'ಬೀಜಗಳು ಬೇಕಾಗಿದೆ',
      'Rate': 'ದರ',
      'hectare': 'ಹೆಕ್ಟೇರ್',
      'ML': 'ಎಂಎಲ್',
      'cubic meters': 'ಘನ ಮೀಟರ್',
      'mm/day': 'ಮಿಮೀ/ದಿನ',
      'A field must have at least 3 points':
          'ಒಂದು ಕ್ಷೇತ್ರವು ಕನಿಷ್ಠ 3 ಬಿಂದುಗಳನ್ನು ಹೊಂದಿರಬೇಕು',
      'Field boundary cannot intersect itself':
          'ಕ್ಷೇತ್ರ ಗಡಿ ತನ್ನನ್ನು ತಾನೇ ಛೇದಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ',
      'Field area is too small (< 100 sq m)':
          'ಕ್ಷೇತ್ರ ವಿಸ್ತೀರ್ಣ ತುಂಬಾ ಚಿಕ್ಕದಾಗಿದೆ (< 100 ಚ ಮೀ)',
      'Field area is too large (> 1000 hectares)':
          'ಕ್ಷೇತ್ರ ವಿಸ್ತೀರ್ಣ ತುಂಬಾ ದೊಡ್ಡದಾಗಿದೆ (> 1000 ಹೆಕ್ಟೇರ್)',
      // Fertilizer plan names
      'Straight sources': 'ನೇರ ಮೂಲಗಳು',
      'DAP based': 'DAP ಆಧಾರಿತ',
      '10-26-26 based': '10-26-26 ಆಧಾರಿತ',
      '19-19-19 based': '19-19-19 ಆಧಾರಿತ',
      'Smart Finance': 'ಸ್ಮಾರ್ಟ್ ಫೈನಾನ್ಸ್',
      'EMI Calculator': 'ಇಎಂಐ ಕ್ಯಾಲ್ಕುಲೇಟರ್',
      'Schemes Eligibility': 'ಯೋಜನೆಗಳ ಅರ್ಹತೆ',
      'Government Agricultural Insurance Schemes': 'ಸರ್ಕಾರಿ ಕೃಷಿ ವಿಮಾ ಯೋಜನೆಗಳು',
      'Finance Updates & Benefits': 'ಹಣಕಾಸು ನವೀಕರಣಗಳು ಮತ್ತು ಪ್ರಯೋಜನಗಳು',
      'Pradhan Mantri Fasal Bima Yojana (PMFBY)':
          'ಪ್ರಧಾನಮಂತ್ರಿ ಫಸಲ್ ಬೀಮಾ ಯೋಜನೆ (PMFBY)',
      'Weather-Based Crop Insurance Scheme (WBCIS)':
          'ಹವಾಮಾನ ಆಧಾರಿತ ಬೆಳೆ ವಿಮಾ ಯೋಜನೆ (WBCIS)',
      'Livestock Insurance Scheme': 'ಜಾನುವಾರು ವಿಮಾ ಯೋಜನೆ',
      'Kisan Credit Card (KCC)': 'ಕಿಸಾನ್ ಕ್ರೆಡಿಟ್ ಕಾರ್ಡ್ (KCC)',
      'Comprehensive Crop Insurance Scheme': 'ಸಮಗ್ರ ಬೆಳೆ ವಿಮಾ ಯೋಜನೆ',
      'Unified Package Insurance Scheme': 'ಏಕೀಕೃತ ಪ್ಯಾಕೇಜ್ ವಿಮಾ ಯೋಜನೆ',
      'Comprehensive crop insurance with premium subsidy of 50-90% for farmers':
          'ರೈತರಿಗೆ 50-90% ಪ್ರೀಮಿಯಂ ಸಬ್ಸಿಡಿಯೊಂದಿಗೆ ಸಮಗ್ರ ಬೆಳೆ ವಿಮೆ',
      'Coverage against weather conditions like rainfall, temperature, humidity':
          'ಮಳೆ, ತಾಪಮಾನ, ಆರ್ದ್ರತೆಯಂತಹ ಹವಾಮಾನ ಪರಿಸ್ಥಿತಿಗಳ ವಿರುದ್ಧ ರಕ್ಷಣೆ',
      'Protecting livestock against death due to disease, accidents, natural calamities':
          'ರೋಗ, ಅಪಘಾತಗಳು, ನೈಸರ್ಗಿಕ ವಿಪತ್ತುಗಳಿಂದ ಮರಣದಿಂದ ಜಾನುವಾರುಗಳ ರಕ್ಷಣೆ',
      'Easy farm credit access with flexible repayment, low interest rates':
          'ಹೊಂದಿಕೊಳ್ಳುವ ಮರುಪಾವತಿ, ಕಡಿಮೆ ಬಡ್ಡಿ ದರಗಳೊಂದಿಗೆ ಸುಲಭ ಕೃಷಿ ಸಾಲ ಲಭ್ಯತೆ',
      'Covers multiple perils including prevented sowing and post-harvest losses':
          'ತಡೆಗಟ್ಟಿದ ಬಿತ್ತನೆ ಮತ್ತು ಕೊಯ್ಲಿನ ನಂತರದ ನಷ್ಟಗಳನ್ನು ಒಳಗೊಂಡಂತೆ ಅನೇಕ ಅಪಾಯಗಳನ್ನು ಒಳಗೊಳ್ಳುತ್ತದೆ',
      'Combines life, accident and property insurance for comprehensive protection':
          'ಸಮಗ್ರ ರಕ್ಷಣೆಗಾಗಿ ಜೀವ, ಅಪಘಾತ ಮತ್ತು ಆಸ್ತಿ ವಿಮೆಯನ್ನು ಸಂಯೋಜಿಸುತ್ತದೆ',
      '₹X/Year': '₹X/ವರ್ಷ',
      'Loan amount (₹)': 'ಸಾಲ ಮೊತ್ತ (₹)',
      'Interest rate (% p.a.)': 'ಬಡ್ಡಿ ದರ (% ವರ್ಷಕ್ಕೆ)',
      'Tenure (months)': 'ಅವಧಿ (ತಿಂಗಳುಗಳು)',
      'Calculate EMI': 'ಇಎಂಐ ಲೆಕ್ಕಾಚಾರ ಮಾಡಿ',
      'Monthly EMI': 'ಮಾಸಿಕ ಇಎಂಐ',
      'Total Interest': 'ಒಟ್ಟು ಬಡ್ಡಿ',
      'Total Payment': 'ಒಟ್ಟು ಪಾವತಿ',
      'State': 'ರಾಜ್ಯ',
      'Crop': 'ಬೆಳೆ',
      'Area (e.g., acres)': 'ವಿಸ್ತೀರ್ಣ (ಉದಾ., ಎಕರೆಗಳು)',
      'Check Eligibility': 'ಅರ್ಹತೆ ಪರಿಶೀಲಿಸಿ',
      'Enter all required fields': 'ಎಲ್ಲಾ ಅಗತ್ಯವಿರುವ ಕ್ಷೇತ್ರಗಳನ್ನು ನಮೂದಿಸಿ',
      'View Scheme Details': 'ಯೋಜನೆ ವಿವರಗಳನ್ನು ವೀಕ್ಷಿಸಿ',
      'You are eligible for the following schemes:':
          'ನೀವು ಈ ಕೆಳಗಿನ ಯೋಜನೆಗಳಿಗೆ ಅರ್ಹರಾಗಿದ್ದೀರಿ:',
      'Select State': 'ರಾಜ್ಯ ಆಯ್ಕೆಮಾಡಿ',
      'Select Crop': 'ಬೆಳೆ ಆಯ್ಕೆಮಾಡಿ',
      'Andhra Pradesh': 'ಆಂಧ್ರ ಪ್ರದೇಶ',
      'Arunachal Pradesh': 'ಅರುಣಾಚಲ ಪ್ರದೇಶ',
      'Assam': 'ಅಸ್ಸಾಂ',
      'Bihar': 'ಬಿಹಾರ',
      'Chhattisgarh': 'ಛತ್ತೀಸ್ಗಢ',
      'Goa': 'ಗೋವಾ',
      'Gujarat': 'ಗುಜರಾತ್',
      'Haryana': 'ಹರಿಯಾಣ',
      'Himachal Pradesh': 'ಹಿಮಾಚಲ ಪ್ರದೇಶ',
      'Jharkhand': 'ಝಾರ್ಖಂಡ್',
      'Karnataka': 'ಕರ್ನಾಟಕ',
      'Kerala': 'ಕೇರಳ',
      'Madhya Pradesh': 'ಮಧ್ಯ ಪ್ರದೇಶ',
      'Maharashtra': 'ಮಹಾರಾಷ್ಟ್ರ',
      'Manipur': 'ಮಣಿಪುರ',
      'Meghalaya': 'ಮೇಘಾಲಯ',
      'Mizoram': 'ಮಿಜೋರಾಂ',
      'Nagaland': 'ನಾಗಾಲ್ಯಾಂಡ್',
      'Odisha': 'ಒಡಿಶಾ',
      'Punjab': 'ಪಂಜಾಬ್',
      'Rajasthan': 'ರಾಜಸ್ಥಾನ',
      'Sikkim': 'ಸಿಕ್ಕಿಂ',
      'Tamil Nadu': 'ತಮಿಳು ನಾಡು',
      'Telangana': 'ತೆಲಂಗಾಣ',
      'Tripura': 'ತ್ರಿಪುರಾ',
      'Uttar Pradesh': 'ಉತ್ತರ ಪ್ರದೇಶ',
      'Uttarakhand': 'ಉತ್ತರಾಖಂಡ್',
      'West Bengal': 'ಪಶ್ಚಿಮ ಬಂಗಾಳ',
      'More Info': 'ಹೆಚ್ಚಿನ ಮಾಹಿತಿ',
      'State-Specific Resources': 'ರಾಜ್ಯ-ನಿರ್ದಿಷ್ಟ ಸಂಪನ್ಮೂಲಗಳು',
      'Government Resources': 'ಸರ್ಕಾರಿ ಸಂಪನ್ಮೂಲಗಳು',
      'Failed to load PDF. Please try again.':
          'PDF ಲೋಡ್ ಮಾಡಲು ವಿಫಲವಾಗಿದೆ. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.',
      'PDF downloaded successfully': 'PDF ಯಶಸ್ವಿಯಾಗಿ ಡೌನ್ಲೋಡ್ ಆಗಿದೆ',
      'Failed to download PDF': 'PDF ಡೌನ್ಲೋಡ್ ಮಾಡಲು ವಿಫಲವಾಗಿದೆ',
      // Government Schemes Screen translations
      'Schemes': 'ಯೋಜನೆಗಳು',
      'Facilities': 'ಸೌಲಭ್ಯಗಳು',
      'Machinery': 'ಯಂತ್ರೋಪಕರಣಗಳು',
      'Tech': 'ತಂತ್ರಜ್ಞಾನ',
      'Links': 'ಲಿಂಕ್‌ಗಳು',
      'Search schemes...': 'ಯೋಜನೆಗಳನ್ನು ಹುಡುಕಿ...',
      'Search facilities...': 'ಸೌಲಭ್ಯಗಳನ್ನು ಹುಡುಕಿ...',
      'Search machinery...': 'ಯಂತ್ರೋಪಕರಣಗಳನ್ನು ಹುಡುಕಿ...',
      'Search technologies...': 'ತಂತ್ರಜ್ಞಾನಗಳನ್ನು ಹುಡುಕಿ...',
      'Search links...': 'ಲಿಂಕ್‌ಗಳನ್ನು ಹುಡುಕಿ...',
      'No schemes found': 'ಯಾವುದೇ ಯೋಜನೆಗಳು ಕಂಡುಬಂದಿಲ್ಲ',
      'Try adjusting your search or filters':
          'ನಿಮ್ಮ ಹುಡುಕಾಟ ಅಥವಾ ಫಿಲ್ಟರ್‌ಗಳನ್ನು ಹೊಂದಿಸಲು ಪ್ರಯತ್ನಿಸಿ',
      'No schemes available': 'ಯಾವುದೇ ಯೋಜನೆಗಳು ಲಭ್ಯವಿಲ್ಲ',
      'Government Facilities & Resources':
          'ಸರ್ಕಾರಿ ಸೌಲಭ್ಯಗಳು ಮತ್ತು ಸಂಪನ್ಮೂಲಗಳು',
      'State Resources (quick find)': 'ರಾಜ್ಯ ಸಂಪನ್ಮೂಲಗಳು (ತ್ವರಿತ ಹುಡುಕಾಟ)',
      'Search State Agri Dept': 'ರಾಜ್ಯ ಕೃಷಿ ಇಲಾಖೆಯನ್ನು ಹುಡುಕಿ',
      'Schemes in': 'ಯೋಜನೆಗಳು',
      'Tip: Use the buttons above to quickly find official portals and state-specific schemes.':
          'ಸಲಹೆ: ಅಧಿಕೃತ ಪೋರ್ಟಲ್‌ಗಳು ಮತ್ತು ರಾಜ್ಯ-ನಿರ್ದಿಷ್ಟ ಯೋಜನೆಗಳನ್ನು ತ್ವರಿತವಾಗಿ ಹುಡುಕಲು ಮೇಲಿನ ಬಟನ್‌ಗಳನ್ನು ಬಳಸಿ.',
      'Popular State Portals': 'ಜನಪ್ರಿಯ ರಾಜ್ಯ ಪೋರ್ಟಲ್‌ಗಳು',
      'Central Government Portals': 'ಕೇಂದ್ರ ಸರ್ಕಾರದ ಪೋರ್ಟಲ್‌ಗಳು',
      'Quick Searches': 'ತ್ವರಿತ ಹುಡುಕಾಟಗಳು',
      'Remove favorite': 'ಮೆಚ್ಚಿನವನ್ನು ತೆಗೆದುಹಾಕಿ',
      'Add to favorites': 'ಮೆಚ್ಚಿನವುಗಳಿಗೆ ಸೇರಿಸಿ',
      'Open Portal': 'ಪೋರ್ಟಲ್ ತೆರೆಯಿರಿ',
      'Government Schemes': 'ಸರ್ಕಾರಿ ಯೋಜನೆಗಳು',
      'Total': 'ಒಟ್ಟು',
      'Saved': 'ಉಳಿಸಲಾಗಿದೆ',
      'Cannot open link': 'ಲಿಂಕ್ ತೆರೆಯಲು ಸಾಧ್ಯವಿಲ್ಲ',
      'irrigation': 'ನೀರಾವರಿ',
      'postharvest': 'ಕೊಯ್ಲು ನಂತರ',
      'power': 'ಶಕ್ತಿ',
      'drones': 'ಡ್ರೋನ್‌ಗಳು',
      'sensors': 'ಸಂವೇದಕಗಳು',
      'remote-sensing': 'ರಿಮೋಟ್ ಸೆನ್ಸಿಂಗ್',
      'weather': 'ಹವಾಮಾನ',
      'protected': 'ಸಂರಕ್ಷಿತ',
      'Andaman and Nicobar Islands': 'ಅಂಡಮಾನ್ ಮತ್ತು ನಿಕೋಬಾರ್ ದ್ವೀಪಗಳು',
      'Chandigarh': 'ಚಂಡೀಗಢ',
      'Dadra and Nagar Haveli and Daman and Diu':
          'ದಾದರಾ ಮತ್ತು ನಗರ್ ಹವೇಲಿ ಮತ್ತು ದಮನ್ ಮತ್ತು ದಿಯು',
      'Delhi': 'ದೆಹಲಿ',
      'Jammu and Kashmir': 'ಜಮ್ಮು ಮತ್ತು ಕಾಶ್ಮೀರ',
      'Ladakh': 'ಲಡಾಖ್',
      'Lakshadweep': 'ಲಕ್ಷದ್ವೀಪ',
      'Puducherry': 'ಪುದುಚೇರಿ',
      // AI Growth Dashboard Screen translations
      'Capture': 'ಸೆರೆಹಿಡಿಯಿರಿ',
      'History': 'ಇತಿಹಾಸ',
      'Insights': 'ಒಳನೋಟಗಳು',
      '📸 Take Plant Photo': '📸 ಸಸ್ಯದ ಫೋಟೋ ತೆಗೆಯಿರಿ',
      'Capture or upload a photo to track growth, get AI analysis, and predictions.':
          'ಬೆಳವಣಿಗೆಯನ್ನು ಟ್ರ್ಯಾಕ್ ಮಾಡಲು, AI ವಿಶ್ಲೇಷಣೆ ಮತ್ತು ಮುನ್ಸೂಚನೆಗಳನ್ನು ಪಡೆಯಲು ಫೋಟೋವನ್ನು ಸೆರೆಹಿಡಿಯಿರಿ ಅಥವಾ ಅಪ್‌ಲೋಡ್ ಮಾಡಿ.',
      'Plant Name': 'ಸಸ್ಯದ ಹೆಸರು',
      'e.g., Tomato Plant #1, Rose Bush': 'ಉದಾ., ಟೊಮ್ಯಾಟೊ ಸಸ್ಯ #1, ಗುಲಾಬಿ ಪೊದೆ',
      'Analysis Complete!': 'ವಿಶ್ಲೇಷಣೆ ಪೂರ್ಣಗೊಂಡಿದೆ!',
      'Read analysis aloud': 'ವಿಶ್ಲೇಷಣೆಯನ್ನು ಜೋರಾಗಿ ಓದಿ',
      'How it works': 'ಇದು ಹೇಗೆ ಕೆಲಸ ಮಾಡುತ್ತದೆ',
      'No records yet': 'ಇನ್ನೂ ಯಾವುದೇ ದಾಖಲೆಗಳಿಲ್ಲ',
      'Start by capturing your first plant photo!':
          'ನಿಮ್ಮ ಮೊದಲ ಸಸ್ಯದ ಫೋಟೋವನ್ನು ಸೆರೆಹಿಡಿಯುವ ಮೂಲಕ ಪ್ರಾರಂಭಿಸಿ!',
      'days ago': 'ದಿನಗಳ ಹಿಂದೆ',
      'No data yet. Start tracking your plants!':
          'ಇನ್ನೂ ಡೇಟಾ ಇಲ್ಲ. ನಿಮ್ಮ ಸಸ್ಯಗಳನ್ನು ಟ್ರ್ಯಾಕ್ ಮಾಡಲು ಪ್ರಾರಂಭಿಸಿ!',
      'Plants Tracked': 'ಟ್ರ್ಯಾಕ್ ಮಾಡಿದ ಸಸ್ಯಗಳು',
      'Total Photos': 'ಒಟ್ಟು ಫೋಟೋಗಳು',
      'Avg Health': 'ಸರಾಸರಿ ಆರೋಗ್ಯ',
      'plant needs attention': 'ಸಸ್ಯಕ್ಕೆ ಗಮನ ಬೇಕು',
      'plants need attention': 'ಸಸ್ಯಗಳಿಗೆ ಗಮನ ಬೇಕು',
      'Need at least 2 photos to compare': 'ಹೋಲಿಕೆ ಮಾಡಲು ಕನಿಷ್ಠ 2 ಫೋಟೋಗಳು ಬೇಕು',
      'Growth Progress': 'ಬೆಳವಣಿಗೆಯ ಪ್ರಗತಿ',
      'days between photos': 'ಫೋಟೋಗಳ ನಡುವೆ ದಿನಗಳು',
      'Plant is improving!': 'ಸಸ್ಯ ಸುಧಾರಿಸುತ್ತಿದೆ!',
      'points': 'ಅಂಕಗಳು',
      'Plant health is stable': 'ಸಸ್ಯದ ಆರೋಗ್ಯ ಸ್ಥಿರವಾಗಿದೆ',
      'Plant needs attention': 'ಸಸ್ಯಕ್ಕೆ ಗಮನ ಬೇಕು',
      'Comparing photos taken': 'ತೆಗೆದ ಫೋಟೋಗಳನ್ನು ಹೋಲಿಸಲಾಗುತ್ತಿದೆ',
      'days apart': 'ದಿನಗಳ ಅಂತರ',

      // AI Voice Assistant Screen
      'AgroAI Voice Assistant': 'AgroAI ಧ್ವನಿ ಸಹಾಯಕ',
      'Stop Conversation': 'ಸಂಭಾಷಣೆ ನಿಲ್ಲಿಸಿ',
      'Unable to initialize voice. Please check permissions.':
          'ಧ್ವನಿಯನ್ನು ಪ್ರಾರಂಭಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ. ದಯವಿಟ್ಟು ಅನುಮತಿಗಳನ್ನು ಪರಿಶೀಲಿಸಿ।',
      'Failed to start listening:': 'ಕೇಳಲು ಪ್ರಾರಂಭಿಸಲು ವಿಫಲವಾಗಿದೆ:',
      'Voice conversation stopped. Tap mic to start again.':
          'ಧ್ವನಿ ಸಂಭಾಷಣೆ ನಿಲ್ಲಿಸಲಾಗಿದೆ. ಮತ್ತೆ ಪ್ರಾರಂಭಿಸಲು ಮೈಕ್ ಟ್ಯಾಪ್ ಮಾಡಿ।',
      'Voice conversation ended. Tap mic to start new conversation.':
          'ಧ್ವನಿ ಸಂಭಾಷಣೆ ಕೊನೆಗೊಂಡಿದೆ. ಹೊಸ ಸಂಭಾಷಣೆ ಪ್ರಾರಂಭಿಸಲು ಮೈಕ್ ಟ್ಯಾಪ್ ಮಾಡಿ।',
      '⚙️ Processing your request...':
          '⚙️ ನಿಮ್ಮ ವಿನಂತಿಯನ್ನು ಸಂಸ್ಕರಿಸಲಾಗುತ್ತಿದೆ...',
      '🎤 I\'m listening...\nSpeak now':
          '🎤 ನಾನು ಕೇಳುತ್ತಿದ್ದೇನೆ...\nಈಗ ಮಾತನಾಡಿ',
      '🔊 Speaking...': '🔊 ಮಾತನಾಡುತ್ತಿದೆ...',
      'Initializing Voice Assistant...':
          'ಧ್ವನಿ ಸಹಾಯಕವನ್ನು ಪ್ರಾರಂಭಿಸಲಾಗುತ್ತಿದೆ...',
      '✓ Ready\nTap the microphone to speak':
          '✓ ಸಿದ್ಧ\nಮಾತನಾಡಲು ಮೈಕ್ರೋಫೋನ್ ಟ್ಯಾಪ್ ಮಾಡಿ',
      'You': 'ನೀವು',
      '🔊 AI is speaking...': '🔊 AI ಮಾತನಾಡುತ್ತಿದೆ...',
      '🎤 Listening... (speak now)': '🎤 ಕೇಳುತ್ತಿದೆ... (ಈಗ ಮಾತನಾಡಿ)',
      '⚙️ Processing...': '⚙️ ಸಂಸ್ಕರಿಸಲಾಗುತ್ತಿದೆ...',
      '✓ Ready - Tap mic to speak': '✓ ಸಿದ್ಧ - ಮಾತನಾಡಲು ಮೈಕ್ ಟ್ಯಾಪ್ ಮಾಡಿ',
      'Voice Active': 'ಧ್ವನಿ ಸಕ್ರಿಯ',
      'Sorry': 'ಕ್ಷಮಿಸಿ',
      'I encountered an error. Please tap mic to try again.':
          'ನನಗೆ ದೋಷ ಎದುರಾಗಿದೆ. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಲು ಮೈಕ್ ಟ್ಯಾಪ್ ಮಾಡಿ।',

      // Home Dashboard Screen
      'Farmer features are hidden for your current role.':
          'ನಿಮ್ಮ ಪ್ರಸ್ತುತ ಪಾತ್ರಕ್ಕಾಗಿ ರೈತ ವೈಶಿಷ್ಟ್ಯಗಳು ಮರೆಯಾಗಿವೆ।',
      'Change role': 'ಪಾತ್ರವನ್ನು ಬದಲಾಯಿಸಿ',
      'Heal your crop': 'ನಿಮ್ಮ ಬೆಳೆ ಗುಣಪಡಿಸಿ',
      'Manage your fields': 'ನಿಮ್ಮ ಹೊಲಗಳನ್ನು ನಿರ್ವಹಿಸಿ',
      'Start precision farming': 'ನಿಖರ ಕೃಷಿ ಪ್ರಾರಂಭಿಸಿ',
      'Fertilizer\ncalculator': 'ರಸಗೊಬ್ಬರ\nಕ್ಯಾಲ್ಕುಲೇಟರ್',
      'Pests &\ndiseases': 'ಕೀಟಗಳು ಮತ್ತು\nರೋಗಗಳು',
      'Pests and\nDisease Alert': 'ಕೀಟಗಳು ಮತ್ತು\nರೋಗ ಎಚ್ಚರಿಕೆ',
      'Add field': 'ಹೊಲ ಸೇರಿಸಿ',
      'Field Profit Estimator': 'ಹೊಲ ಲಾಭ ಅಂದಾಜುಗಾರ',
      'Refreshing videos...': 'ವೀಡಿಯೊಗಳನ್ನು ರಿಫ್ರೆಶ್ ಮಾಡಲಾಗುತ್ತಿದೆ...',
      'Agricultural Videos 📹': 'ಕೃಷಿ ವೀಡಿಯೊಗಳು 📹',
      'Most Relevant': 'ಅತ್ಯಂತ ಪ್ರಸ್ತುತ',
      'Most Recent': 'ಇತ್ತೀಚಿನ',
      'Most Popular': 'ಅತ್ಯಂತ ಜನಪ್ರಿಯ',
      'Search videos...': 'ವೀಡಿಯೊಗಳನ್ನು ಹುಡುಕಿ...',
      'Loading videos for': 'ವೀಡಿಯೊಗಳನ್ನು ಲೋಡ್ ಮಾಡಲಾಗುತ್ತಿದೆ',
      'No videos found': 'ಯಾವುದೇ ವೀಡಿಯೊಗಳು ಕಂಡುಬಂದಿಲ್ಲ',
      'This video is not available yet. Coming soon!':
          'ಈ ವೀಡಿಯೊ ಇನ್ನೂ ಲಭ್ಯವಿಲ್ಲ। ಶೀಘ್ರವಾಗಿ ಬರುತ್ತಿದೆ!',
      'No diagnoses yet. Take a picture to get started.':
          'ಇನ್ನೂ ಯಾವುದೇ ರೋಗನಿರ್ಣಯಗಳಿಲ್ಲ। ಪ್ರಾರಂಭಿಸಲು ಚಿತ್ರ ತೆಗೆಯಿರಿ।',
      'Failed to open camera:': 'ಕ್ಯಾಮೆರಾ ತೆರೆಯಲು ವಿಫಲವಾಗಿದೆ:',
      'Voice input error:': 'ಧ್ವನಿ ಇನ್‌ಪುಟ್ ದೋಷ:',
      'Thanks for feedback!': 'ಪ್ರತಿಕ್ರಿಯೆಗಾಗಿ ಧನ್ಯವಾದಗಳು!',
      'Natural & organic techniques for Indian crops':
          'ಭಾರತೀಯ ಬೆಳೆಗಳಿಗೆ ನೈಸರ್ಗಿಕ ಮತ್ತು ಸಾವಯವ ತಂತ್ರಗಳು',
      'AI Pest Detection': 'AI ಕೀಟ ಪತ್ತೆ',
      'Upload images for instant pest & disease diagnosis':
          'ತತ್ಕ್ಷಣ ಕೀಟ ಮತ್ತು ರೋಗ ರೋಗನಿರ್ಣಯಕ್ಕಾಗಿ ಚಿತ್ರಗಳನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡಿ',
      'Weather Forecast': 'ಹವಾಮಾನ ಮುನ್ಸೂಚನೆ',
      'Real-time updates for agriculture planning':
          'ಕೃಷಿ ಯೋಜನೆಗಾಗಿ ನೈಜ-ಸಮಯ ನವೀಕರಣಗಳು',
      'Soil Health': 'ಮಣ್ಣಿನ ಆರೋಗ್ಯ',
      'Soil analysis & organic fertilizer recommendations':
          'ಮಣ್ಣಿನ ವಿಶ್ಲೇಷಣೆ ಮತ್ತು ಸಾವಯವ ರಸಗೊಬ್ಬರ ಶಿಫಾರಸುಗಳು',
      'Farmer Forum': 'ರೈತ ವೇದಿಕೆ',
      'Connect with fellow farmers & share experiences':
          'ಸಹ ರೈತರೊಂದಿಗೆ ಸಂಪರ್ಕಿಸಿ ಮತ್ತು ಅನುಭವಗಳನ್ನು ಹಂಚಿಕೊಳ್ಳಿ',
      'Market Prices': 'ಮಾರುಕಟ್ಟೆ ಬೆಲೆಗಳು',
      'Live mandi prices & crop market trends':
          'ನೇರ ಮಂಡಿ ಬೆಲೆಗಳು ಮತ್ತು ಬೆಳೆ ಮಾರುಕಟ್ಟೆ ಪ್ರವೃತ್ತಿಗಳು',
      'AI Support': 'AI ಬೆಂಬಲ',
      'Assistance for students & researchers':
          'ವಿದ್ಯಾರ್ಥಿಗಳು ಮತ್ತು ಸಂಶೋಧಕರಿಗೆ ಸಹಾಯ',
      'Select Crops': 'ಬೆಳೆಗಳನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'Weather unavailable:': 'ಹವಾಮಾನ ಲಭ್ಯವಿಲ್ಲ:',
      'Comprehensive weather information for today':
          'ಇಂದಿನ ಸಮಗ್ರ ಹವಾಮಾನ ಮಾಹಿತಿ',
      'Weather Features': 'ಹವಾಮಾನ ವೈಶಿಷ್ಟ್ಯಗಳು',
      'UV Index': 'UV ಸೂಚ್ಯಂಕ',
      'Moderate exposure': 'ಮಧ್ಯಮ ಒಡ್ಡುವಿಕೆ',
      'Light rain expected': 'ಸಣ್ಣ ಮಳೆ ನಿರೀಕ್ಷಿತ',
      'No rain expected': 'ಮಳೆ ನಿರೀಕ್ಷಿತವಿಲ್ಲ',
      'Normal pressure': 'ಸಾಮಾನ್ಯ ಒತ್ತಡ',
      'Next 6 days': 'ಮುಂದಿನ 6 ದಿನಗಳು',
      'No weather data': 'ಯಾವುದೇ ಹವಾಮಾನ ಡೇಟಾ ಇಲ್ಲ',
      'No upcoming weather data': 'ಯಾವುದೇ ಮುಂಬರುವ ಹವಾಮಾನ ಡೇಟಾ ಇಲ್ಲ',
      'No weather data available': 'ಯಾವುದೇ ಹವಾಮಾನ ಡೇಟಾ ಲಭ್ಯವಿಲ್ಲ',
      'No forecast data available': 'ಯಾವುದೇ ಮುನ್ಸೂಚನೆ ಡೇಟಾ ಲಭ್ಯವಿಲ್ಲ',
      '• Optimal spraying conditions.': '• ಅತ್ಯುತ್ತಮ ಸಿಂಪಡಣೆ ಪರಿಸ್ಥಿತಿಗಳು।',
      'Delta T 0–2': 'ಡೆಲ್ಟಾ T 0–2',
      '2–8 (best)': '2–8 (ಅತ್ಯುತ್ತಮ)',
      '8–10': '8–10',
      '> 10': '> 10',
      'Dry weather prevents wash-off': 'ಶುಷ್ಕ ಹವಾಮಾನ ತೊಳೆಯುವುದನ್ನು ತಡೆಯುತ್ತದೆ',
      'Go to Profile': 'ಪ್ರೊಫೈಲ್‌ಗೆ ಹೋಗಿ',

      // Video Library Screen
      'Video Library': 'ವೀಡಿಯೊ ಲೈಬ್ರರಿ',
      ' English': ' English',
      ' हिंदी': ' हिंदी',
      ' తెలుగు': ' తెలుగు',
      ' தமிழ்': ' தமிழ்',
      ' ಕನ್ನಡ': ' ಕನ್ನಡ',
      'Search agricultural videos...': 'ಕೃಷಿ ವೀಡಿಯೊಗಳನ್ನು ಹುಡುಕಿ...',
      'All': 'ಎಲ್ಲಾ',
      'Techniques': 'ತಂತ್ರಗಳು',
      'Equipment': 'ಉಪಕರಣಗಳು',
      'Pest Control': 'ಕೀಟ ನಿಯಂತ್ರಣ',
      'Sustainability': 'ಸುಸ್ಥಿರತೆ',
      'Irrigation': 'ನೀರಾವರಿ',
      'General': 'ಸಾಮಾನ್ಯ',
      'Load videos': 'ವೀಡಿಯೊಗಳನ್ನು ಲೋಡ್ ಮಾಡಿ',

      // Voice Enabled Home Screen
      'Voice assistant initialization failed. Please check microphone permissions.':
          'ಧ್ವನಿ ಸಹಾಯಕ ಪ್ರಾರಂಭವಾಗಲಿಲ್ಲ। ದಯವಿಟ್ಟು ಮೈಕ್ರೋಫೋನ್ ಅನುಮತಿಗಳನ್ನು ಪರಿಶೀಲಿಸಿ।',
      'Voice conversation stopped.': 'ಧ್ವನಿ ಸಂಭಾಷಣೆ ನಿಲ್ಲಿಸಲಾಗಿದೆ।',

      'Failed to capture photo:': 'ಫೋಟೋ ಸೆರೆಹಿಡಿಯಲು ವಿಫಲವಾಗಿದೆ:',
      'Failed to pick photo:': 'ಫೋಟೋ ಆಯ್ಕೆ ಮಾಡಲು ವಿಫಲವಾಗಿದೆ:',
      'Please enter a plant name first':
          'ದಯವಿಟ್ಟು ಮೊದಲು ಸಸ್ಯದ ಹೆಸರನ್ನು ನಮೂದಿಸಿ',
      'Analysis failed:': 'ವಿಶ್ಲೇಷಣೆ ವಿಫಲವಾಗಿದೆ:',
      'AI': 'AI',
      'Analysis': 'ವಿಶ್ಲೇಷಣೆ',

      // Compact Voice Assistant Card
      'Hi, how can I help?': 'ನಮಸ್ಕಾರ, ನಾನು ಹೇಗೆ ಸಹಾಯ ಮಾಡಬಹುದು?',
      'Tap the mic to ask a question': 'ಪ್ರಶ್ನೆ ಕೇಳಲು ಮೈಕ್ ಅನ್ನು ಟ್ಯಾಪ್ ಮಾಡಿ',
      '☀️ Weather Today': '☀️ ಇಂದಿನ ಹವಾಮಾನ',
      'AI Capable': 'AI ಸಮರ್ಥ',

      // Voice Conversation Dialog
      'Unable to initialize voice services. Please check microphone permissions.':
          'ಧ್ವನಿ ಸೇವೆಗಳನ್ನು ಪ್ರಾರಂಭಿಸಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ. ದಯವಿಟ್ಟು ಮೈಕ್ರೋಫೋನ್ ಅನುಮತಿಗಳನ್ನು ಪರಿಶೀಲಿಸಿ.',
      'Hello! I\'m your Agro AI assistant. I can help you with all your farming needs. How can I assist you today?':
          'ನಮಸ್ಕಾರ! ನಾನು ನಿಮ್ಮ ಅಗ್ರೋ AI ಸಹಾಯಕ. ನಿಮ್ಮ ಎಲ್ಲಾ ಕೃಷಿ ಅಗತ್ಯಗಳಲ್ಲಿ ನಾನು ಸಹಾಯ ಮಾಡಬಲ್ಲೆ. ಇಂದು ನಾನು ನಿಮಗೆ ಹೇಗೆ ಸಹಾಯ ಮಾಡಬಹುದು?',
      'Great question!': 'ಅದ್ಭುತ ಪ್ರಶ್ನೆ!',
      'Would you like to know more?': 'ನೀವು ಇನ್ನಷ್ಟು ತಿಳಿದುಕೊಳ್ಳಲು ಬಯಸುವಿರಾ?',
      'Excellent questions! Anything else?':
          'ಅತ್ಯುತ್ತಮ ಪ್ರಶ್ನೆಗಳು! ಬೇರೆ ಏನಾದರೂ?',
      'Agro AI Assistant': 'ಅಗ್ರೋ AI ಸಹಾಯಕ',
      'Thinking...': 'ಯೋಚಿಸುತ್ತಿದೆ...',
      'Ready to help': 'ಸಹಾಯ ಮಾಡಲು ಸಿದ್ಧ',
      'Initializing...': 'ಪ್ರಾರಂಭಿಸಲಾಗುತ್ತಿದೆ...',
      'Stop': 'ನಿಲ್ಲಿಸಿ',
      'Speak': 'ಮಾತನಾಡಿ',

      // Google Maps Search Screen
      'Search Places': 'ಸ್ಥಳಗಳನ್ನು ಹುಡುಕಿ',
      'Location services are disabled': 'ಸ್ಥಳ ಸೇವೆಗಳು ನಿಷ್ಕ್ರಿಯಗೊಂಡಿವೆ',
      'Location permissions are denied': 'ಸ್ಥಳ ಅನುಮತಿಗಳನ್ನು ನಿರಾಕರಿಸಲಾಗಿದೆ',
      'Location permissions are permanently denied':
          'ಸ್ಥಳ ಅನುಮತಿಗಳನ್ನು ಶಾಶ್ವತವಾಗಿ ನಿರಾಕರಿಸಲಾಗಿದೆ',
      'Error getting location': 'ಸ್ಥಳ ಪಡೆಯುವಲ್ಲಿ ದೋಷ',
      'Error searching': 'ಹುಡುಕುವಲ್ಲಿ ದೋಷ',
      'Your Location': 'ನಿಮ್ಮ ಸ್ಥಳ',
      'Search nearby (e.g., "cow hospital", "ATM", "stores")':
          'ಹತ್ತಿರದಲ್ಲಿ ಹುಡುಕಿ (ಉದಾ., "ಹಸು ಆಸ್ಪತ್ರೆ", "ATM", "ಅಂಗಡಿಗಳು")',
      'Directions': 'ದಿಕ್ಕುಗಳು',
      'Call': 'ಕರೆ ಮಾಡಿ',
      'Opening Hours': 'ತೆರೆಯುವ ಸಮಯ',
      'Photos': 'ಫೋಟೋಗಳು',
      'Quick Search': 'ತ್ವರಿತ ಹುಡುಕಾಟ',
      'Cow Hospital': 'ಹಸು ಆಸ್ಪತ್ರೆ',
      'Veterinary': 'ಪಶುವೈದ್ಯಕೀಯ',
      'ATM': 'ATM',
      'Bank': 'ಬ್ಯಾಂಕ್',
      'Agricultural Store': 'ಕೃಷಿ ಅಂಗಡಿ',
      'Fertilizer Shop': 'ರಸಗೊಬ್ಬರ ಅಂಗಡಿ',
      'Tractor Repair': 'ಟ್ರ್ಯಾಕ್ಟರ್ ರಿಪೇರಿ',
      'Restaurant': 'ರೆಸ್ಟೋರೆಂಟ್',
      'Gas Station': 'ಪೆಟ್ರೋಲ್ ಬಂಕ್',
      'Pharmacy': 'ಔಷಧಿ ಅಂಗಡಿ',
      'Visit Website': 'ವೆಬ್‌ಸೈಟ್‌ಗೆ ಭೇಟಿ ನೀಡಿ',

      // Smart Notifications Screen
      'Smart Notifications': 'ಸ್ಮಾರ್ಟ್ ಅಧಿಸೂಚನೆಗಳು',
      'Refresh alerts': 'ಎಚ್ಚರಿಕೆಗಳನ್ನು ರಿಫ್ರೆಶ್ ಮಾಡಿ',
      'Unread': 'ಓದದಿರುವ',
      'Notifications On': 'ಅಧಿಸೂಚನೆಗಳು ಆನ್',
      'Notify': 'ಸೂಚಿಸು',
      'AI Grouping': 'AI ಗುಂಪು',
      'Group': 'ಗುಂಪು',
      'Critical Only': 'ಕೇವಲ ನಿರ್ಣಾಯಕ',
      'Alert Subscriptions': 'ಎಚ್ಚರಿಕೆ ಚಂದಾದಾರಿಕೆಗಳು',
      'Crop Health Alerts': 'ಬೆಳೆ ಆರೋಗ್ಯ ಎಚ್ಚರಿಕೆಗಳು',
      'Pests, diseases, nutrient issues': 'ಕೀಟಗಳು, ರೋಗಗಳು, ಪೋಷಕಾಂಶ ಸಮಸ್ಯೆಗಳು',
      'Weather Alerts': 'ಹವಾಮಾನ ಎಚ್ಚರಿಕೆಗಳು',
      'Rain, heatwave, frost, wind': 'ಮಳೆ, ತಾಪದ ಅಲೆ, ಹಿಮ, ಗಾಳಿ',
      'Market Price Alerts': 'ಮಾರುಕಟ್ಟೆ ಬೆಲೆ ಎಚ್ಚರಿಕೆಗಳು',
      'Price surges/dips and Mandi prices':
          'ಬೆಲೆ ಏರಿಕೆ/ಕುಸಿತ ಮತ್ತು ಮಂಡಿ ಬೆಲೆಗಳು',
      'Task Reminders': 'ಕಾರ್ಯ ಜ್ಞಾಪನೆಗಳು',
      'Sowing, irrigation, fertilization': 'ಬಿತ್ತನೆ, ನೀರಾವರಿ, ಗೊಬ್ಬರ ಹಾಕುವಿಕೆ',
      'Channels': 'ಚಾನೆಲ್‌ಗಳು',
      'Push': 'ಪುಶ್',
      'Location & Fields': 'ಸ್ಥಳ ಮತ್ತು ಹೊಲಗಳು',
      'Farm/Location': 'ಫಾರ್ಮ್/ಸ್ಥಳ',
      'All Farms': 'ಎಲ್ಲಾ ಫಾರ್ಮ್‌ಗಳು',
      'Farm A': 'ಫಾರ್ಮ್ A',
      'Farm B': 'ಫಾರ್ಮ್ B',
      'Field': 'ಹೊಲ',
      'All Fields': 'ಎಲ್ಲಾ ಹೊಲಗಳು',
      'Field 1': 'ಹೊಲ 1',
      'Field 2': 'ಹೊಲ 2',
      'Quiet Hours': 'ಶಾಂತ ಗಂಟೆಗಳು',
      'Mute non-critical': 'ನಿರ್ಣಾಯಕವಲ್ಲದ ಮ್ಯೂಟ್ ಮಾಡಿ',
      'Allow alarms': 'ಅಲಾರಂಗಳನ್ನು ಅನುಮತಿಸಿ',
      'Daily/Weekly Digest': 'ದೈನಂದಿನ/ಸಾಪ್ತಾಹಿಕ ಸಾರಾಂಶ',
      'Frequency': 'ಆವರ್ತನ',
      'Weekly': 'ಸಾಪ್ತಾಹಿಕ',
      'Delivery time': 'ವಿತರಣಾ ಸಮಯ',
      'Preview': 'ಪೂರ್ವವೀಕ್ಷಣೆ',
      'Today: 2 weather alerts, 1 crop health alert, 1 market price spike.':
          'ಇಂದು: 2 ಹವಾಮಾನ ಎಚ್ಚರಿಕೆಗಳು, 1 ಬೆಳೆ ಆರೋಗ್ಯ ಎಚ್ಚರಿಕೆ, 1 ಮಾರುಕಟ್ಟೆ ಬೆಲೆ ಸ್ಪೈಕ್.',
      'Recent Alerts': 'ಇತ್ತೀಚಿನ ಎಚ್ಚರಿಕೆಗಳು',
      'Reset filters': 'ಫಿಲ್ಟರ್‌ಗಳನ್ನು ಮರುಹೊಂದಿಸಿ',
      'Grouped alerts': 'ಗುಂಪು ಎಚ್ಚರಿಕೆಗಳು',
      '…and': '…ಮತ್ತು',
      'Mark all read': 'ಎಲ್ಲವನ್ನೂ ಓದಿದಂತೆ ಗುರುತಿಸಿ',
      'Snooze group': 'ಗುಂಪನ್ನು ಸ್ನೂಜ್ ಮಾಡಿ',
      'Mark read': 'ಓದಿದಂತೆ ಗುರುತಿಸಿ',
      'Snooze 1h': '1 ಗಂಟೆ ಸ್ನೂಜ್ ಮಾಡಿ',
      'Notifications are turned off. Turn them on to view and interact with alerts.':
          'ಅಧಿಸೂಚನೆಗಳು ಆಫ್ ಆಗಿವೆ. ಎಚ್ಚರಿಕೆಗಳನ್ನು ವೀಕ್ಷಿಸಲು ಮತ್ತು ಇಂಟರ್ಯಾಕ್ಟ್ ಮಾಡಲು ಅವುಗಳನ್ನು ಆನ್ ಮಾಡಿ.',
      'Turn on': 'ಆನ್ ಮಾಡಿ',
      'Hide feed when notifications are off':
          'ಅಧಿಸೂಚನೆಗಳು ಆಫ್ ಆಗಿರುವಾಗ ಫೀಡ್ ಮರೆಮಾಡಿ',
      'All Crops': 'ಎಲ್ಲಾ ಬೆಳೆಗಳು',
      'Tomato': 'ಟೊಮೇಟೊ',
      'Rice': 'ಅಕ್ಕಿ',
      'Cotton': 'ಹತ್ತಿ',
      'Price (₹)': 'ಬೆಲೆ (₹)',
      'Mandi Price': 'ಮಂಡಿ ಬೆಲೆ',
      'Weather based': 'ಹವಾಮಾನ ಆಧಾರಿತ',
      'Crop Health': 'ಬೆಳೆ ಆರೋಗ್ಯ',
      'Alert snoozed for': 'ಎಚ್ಚರಿಕೆ ಸ್ನೂಜ್ ಮಾಡಲಾಗಿದೆ',
      'Alert dismissed': 'ಎಚ್ಚರಿಕೆ ವಜಾಗೊಳಿಸಲಾಗಿದೆ',
      'Opened in': 'ತೆರೆಯಲಾಗಿದೆ',
      'Opening': 'ತೆರೆಯಲಾಗುತ್ತಿದೆ',

      // Agri Store Screen - Kannada
      'Agri Store': 'ಕೃಷಿ ಅಂಗಡಿ',
      'Wishlist': 'ಇಚ್ಛೆಪಟ್ಟಿ',
      'Order history': 'ಆದೇಶ ಇತಿಹಾಸ',
      'Pesticides': 'ಕೀಟನಾಶಕಗಳು',
      'Fertilizers': 'ಗೊಬ್ಬರಗಳು',
      'Seeds': 'ಬೀಜಗಳು',
      'Organic Protection': 'ಸಾವಯವ ರಕ್ಷಣೆ',
      'Organic Nutrition': 'ಸಾವಯವ ಪೋಷಣೆ',
      'Cattle Feed': 'ಜಾನುವಾರು ಆಹಾರ',
      'Tools & Machinery': 'ಸಾಧನಗಳು ಮತ್ತು ಯಂತ್ರೋಪಕರಣಗಳು',
      'Search products, brands, categories...':
          'ಉತ್ಪನ್ನಗಳು, ಬ್ರಾಂಡ್‌ಗಳು, ವರ್ಗಗಳನ್ನು ಹುಡುಕಿ...',
      'More': 'ಹೆಚ್ಚು',
      'Welcome to Agri Store': 'ಕೃಷಿ ಅಂಗಡಿಗೆ ಸುಸ್ವಾಗತ',
      'Quality products for modern farming':
          'ಆಧುನಿಕ ಕೃಷಿಗಾಗಿ ಗುಣಮಟ್ಟದ ಉತ್ಪನ್ನಗಳು',
      'Shop by Category': 'ವರ್ಗದ ಪ್ರಕಾರ ಖರೀದಿಸಿ',
      'products': 'ಉತ್ಪನ್ನಗಳು',
      'Filter': 'ಫಿಲ್ಟರ್',
      'Price: Low to High': 'ಬೆಲೆ: ಕಡಿಮೆಯಿಂದ ಹೆಚ್ಚು',
      'Price: High to Low': 'ಬೆಲೆ: ಹೆಚ್ಚುದಿಂದ ಕಡಿಮೆ',
      'No products found': 'ಯಾವುದೇ ಉತ್ಪನ್ನಗಳು ಕಂಡುಬಂದಿಲ್ಲ',
      'No products available': 'ಯಾವುದೇ ಉತ್ಪನ್ನಗಳು ಲಭ್ಯವಿಲ್ಲ',
      'Try adjusting your filters or search terms':
          'ನಿಮ್ಮ ಫಿಲ್ಟರ್‌ಗಳು ಅಥವಾ ಹುಡುಕಾಟ ಪದಗಳನ್ನು ಸರಿಹೊಂದಿಸಲು ಪ್ರಯತ್ನಿಸಿ',
      'Check back later for new products': 'ಹೊಸ ಉತ್ಪನ್ನಗಳಿಗಾಗಿ ನಂತರ ಪರಿಶೀಲಿಸಿ',
      'Added to wishlist': 'ಇಚ್ಛೆಪಟ್ಟಿಗೆ ಸೇರಿಸಲಾಗಿದೆ',
      'Removed from wishlist': 'ಇಚ್ಛೆಪಟ್ಟಿಯಿಂದ ತೆಗೆದುಹಾಕಲಾಗಿದೆ',
      'Wishlist feature coming soon': 'ಇಚ್ಛೆಪಟ್ಟಿ ವೈಶಿಷ್ಟ್ಯ ಶೀಘ್ರದಲ್ಲೇ ಬರಲಿದೆ',
      'Saved to order history. Opening':
          'ಆದೇಶ ಇತಿಹಾಸಕ್ಕೆ ಉಳಿಸಲಾಗಿದೆ. ತೆರೆಯಲಾಗುತ್ತಿದೆ',
      'View Orders': 'ಆದೇಶಗಳನ್ನು ವೀಕ್ಷಿಸಿ',
      'Buy on': 'ನಲ್ಲಿ ಖರೀದಿಸಿ',
      'Bestseller': 'ಬೆಸ್ಟ್‌ಸೆಲ್ಲರ್',
      'Organic': 'ಸಾವಯವ',
      'Add to cart': 'ಕಾರ್ಟ್‌ಗೆ ಸೇರಿಸಿ',
      'Sort by': 'ಇದರ ಪ್ರಕಾರ ವಿಂಗಡಿಸಿ',
      'Popularity': 'ಜನಪ್ರಿಯತೆ',
      'Price Low to High': 'ಬೆಲೆ ಕಡಿಮೆಯಿಂದ ಹೆಚ್ಚು',
      'Price High to Low': 'ಬೆಲೆ ಹೆಚ್ಚುದಿಂದ ಕಡಿಮೆ',
      'Price range': 'ಬೆಲೆ ಶ್ರೇಣಿ',
      'Apply Filters': 'ಫಿಲ್ಟರ್‌ಗಳನ್ನು ಅನ್ವಯಿಸಿ',
      'No orders yet': 'ಇನ್ನೂ ಯಾವುದೇ ಆದೇಶಗಳಿಲ್ಲ',
      'Order Details': 'ಆದೇಶ ವಿವರಗಳು',
      'Order ID': 'ಆದೇಶ ಐಡಿ',
      'Brand': 'ಬ್ರಾಂಡ್',
      'Pack': 'ಪ್ಯಾಕ್',
      'e-NAM': 'e-NAM',
      'Amazon': 'Amazon',
      'Flipkart': 'Flipkart',
      'AgriMarket': 'AgriMarket',
      'BigHaat': 'BigHaat',
      'DeHaat': 'DeHaat',
      // Market Map Screen
      'Welcome to Google Maps': 'ಗೂಗಲ್ ಮ್ಯಾಪ್ಸ್‌ಗೆ ಸ್ವಾಗತ',
      'Location required': 'ಸ್ಥಳ ಅಗತ್ಯವಿದೆ',
      'Turn on location services': 'ಸ್ಥಳ ಸೇವೆಗಳನ್ನು ಆನ್ ಮಾಡಿ',
      'Location permission denied': 'ಸ್ಥಳ ಅನುಮತಿ ನಿರಾಕರಿಸಲಾಗಿದೆ',
      'Location permission denied. Please grant permission to find nearby stores.':
          'ಸ್ಥಳ ಅನುಮತಿ ನಿರಾಕರಿಸಲಾಗಿದೆ. ಹತ್ತಿರದ ಅಂಗಡಿಗಳನ್ನು ಹುಡುಕಲು ದಯವಿಟ್ಟು ಅನುಮತಿ ನೀಡಿ.',
      'Grant permission': 'ಅನುಮತಿ ನೀಡಿ',
      'Permission Required': 'ಅನುಮತಿ ಅಗತ್ಯವಿದೆ',
      'Location permission is permanently denied. Please enable it in app settings to find nearby stores.':
          'ಸ್ಥಳ ಅನುಮತಿಯನ್ನು ಶಾಶ್ವತವಾಗಿ ನಿರಾಕರಿಸಲಾಗಿದೆ. ಹತ್ತಿರದ ಅಂಗಡಿಗಳನ್ನು ಹುಡುಕಲು ದಯವಿಟ್ಟು ಅಪ್ಲಿಕೇಶನ್ ಸೆಟ್ಟಿಂಗ್‌ಗಳಲ್ಲಿ ಅದನ್ನು ಸಕ್ರಿಯಗೊಳಿಸಿ.',
      'Location found': 'ಸ್ಥಳ ಪತ್ತೆಯಾಗಿದೆ',
      'Failed to get location': 'ಸ್ಥಳ ಪಡೆಯಲು ವಿಫಲವಾಗಿದೆ',
      'Centered on your location': 'ನಿಮ್ಮ ಸ್ಥಳದಲ್ಲಿ ಕೇಂದ್ರೀಕೃತವಾಗಿದೆ',
      'Error centering on location': 'ಸ್ಥಳದಲ್ಲಿ ಕೇಂದ್ರೀಕರಿಸುವಲ್ಲಿ ದೋಷ',
      'Loading stores': 'ಅಂಗಡಿಗಳನ್ನು ಲೋಡ್ ಮಾಡಲಾಗುತ್ತಿದೆ',
      'Searching for stores': 'ಅಂಗಡಿಗಳನ್ನು ಹುಡುಕಲಾಗುತ್ತಿದೆ',
      'No stores found': 'ಯಾವುದೇ ಅಂಗಡಿಗಳು ಕಂಡುಬಂದಿಲ್ಲ',
      'Try adjusting your search or location':
          'ನಿಮ್ಮ ಹುಡುಕಾಟ ಅಥವಾ ಸ್ಥಳವನ್ನು ಹೊಂದಿಸಲು ಪ್ರಯತ್ನಿಸಿ',
      'Search history cleared': 'ಹುಡುಕಾಟ ಇತಿಹಾಸ ತೆರವುಗೊಳಿಸಲಾಗಿದೆ',
      'Failed to clear search history':
          'ಹುಡುಕಾಟ ಇತಿಹಾಸ ತೆರವುಗೊಳಿಸಲು ವಿಫಲವಾಗಿದೆ',
      'from field': 'ಹೊಲದಿಂದ',
      'Closed': 'ಮುಚ್ಚಿದೆ',
      'Website': 'ವೆಬ್‌ಸೈಟ್',
      'Favorite': 'ಮೆಚ್ಚಿನ',
      'Remove from favorites': 'ಮೆಚ್ಚಿನವುಗಳಿಂದ ತೆಗೆದುಹಾಕಿ',
      'Reviews': 'ವಿಮರ್ಶೆಗಳು',
      'Distance': 'ದೂರ',
      'Phone': 'ಫೋನ್',
      'Address': 'ವಿಳಾಸ',
      'Route Options': 'ಮಾರ್ಗ ಆಯ್ಕೆಗಳು',
      'Select Route': 'ಮಾರ್ಗ ಆಯ್ಕೆ ಮಾಡಿ',
      'Start Navigation': 'ನ್ಯಾವಿಗೇಷನ್ ಪ್ರಾರಂಭಿಸಿ',
      'Bike': 'ಬೈಕ್',
      'Tractor': 'ಟ್ರ್ಯಾಕ್ಟರ್',
      'Truck': 'ಟ್ರಕ್',
      'Search stores': 'ಅಂಗಡಿಗಳನ್ನು ಹುಡುಕಿ',
      'Search for places': 'ಸ್ಥಳಗಳನ್ನು ಹುಡುಕಿ',
      'Recent Searches': 'ಇತ್ತೀಚಿನ ಹುಡುಕಾಟಗಳು',
      'No recent searches': 'ಇತ್ತೀಚಿನ ಹುಡುಕಾಟಗಳಿಲ್ಲ',
      'Favorites': 'ಮೆಚ್ಚಿನವುಗಳು',
      'No favorites yet': 'ಇನ್ನೂ ಮೆಚ್ಚಿನವುಗಳಿಲ್ಲ',
      'Categories': 'ವರ್ಗಗಳು',
      'Select a category': 'ವರ್ಗವನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'Open now': 'ಈಗ ತೆರೆದಿದೆ',
      'Top-rated': 'ಉನ್ನತ-ರೇಟೆಡ್',
      'Relevance': 'ಪ್ರಸ್ತುತತೆ',
      'More filters': 'ಹೆಚ್ಚಿನ ಫಿಲ್ಟರ್‌ಗಳು',
      'Stores sorted by rating - best rated first':
          'ರೇಟಿಂಗ್ ಮೂಲಕ ವಿಂಗಡಿಸಲಾದ ಅಂಗಡಿಗಳು - ಉತ್ತಮ ರೇಟೆಡ್ ಮೊದಲು',
      'Showing': 'ತೋರಿಸಲಾಗುತ್ತಿದೆ',
      'stores that are open now': 'ಈಗ ತೆರೆದಿರುವ ಅಂಗಡಿಗಳು',
      'Could not open website': 'ವೆಬ್‌ಸೈಟ್ ತೆರೆಯಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ',
      'Error opening website': 'ವೆಬ್‌ಸೈಟ್ ತೆರೆಯುವಲ್ಲಿ ದೋಷ',
      'Failed to load place': 'ಸ್ಥಳ ಲೋಡ್ ಮಾಡಲು ವಿಫಲವಾಗಿದೆ',
      'Search failed': 'ಹುಡುಕಾಟ ವಿಫಲವಾಗಿದೆ',
      'No results found': 'ಯಾವುದೇ ಫಲಿತಾಂಶಗಳು ಕಂಡುಬಂದಿಲ್ಲ',
      'Store Details': 'ಅಂಗಡಿ ವಿವರಗಳು',
      'Inventory': 'ದಾಸ್ತಾನು',
      'No inventory data available': 'ಯಾವುದೇ ದಾಸ್ತಾನು ಡೇಟಾ ಲಭ್ಯವಿಲ್ಲ',
      'Low Stock': 'ಕಡಿಮೆ ಸ್ಟಾಕ್',
      'Updated': 'ಅಪ್‌ಡೇಟ್ ಮಾಡಲಾಗಿದೆ',
      'Agricultural Stores': 'ಕೃಷಿ ಅಂಗಡಿಗಳು',
      'Fertilizer Shops': 'ರಸಗೊಬ್ಬರ ಅಂಗಡಿಗಳು',
      'Farm Machinery': 'ಕೃಷಿ ಯಂತ್ರೋಪಕರಣಗಳು',
      'Seed Suppliers': 'ಬೀಜ ಪೂರೈಕೆದಾರರು',
      'Mandis & Markets': 'ಮಂಡಿಗಳು ಮತ್ತು ಮಾರುಕಟ್ಟೆಗಳು',
      'Pesticide Dealers': 'ಕೀಟನಾಶಕ ವಿತರಕರು',
      'Veterinary Clinics': 'ಪಶು ವೈದ್ಯಕೀಯ ಚಿಕಿತ್ಸಾಲಯಗಳು',
      'Organic Farming': 'ಸಾವಯವ ಕೃಷಿ',
      'Irrigation Equipment': 'ನೀರಾವರಿ ಉಪಕರಣಗಳು',
      'Dairy Products': 'ಡೈರಿ ಉತ್ಪನ್ನಗಳು',
      'Poultry Supplies': 'ಕೋಳಿ ಸರಬರಾಜುಗಳು',
      'Greenhouse Supplies': 'ಹಸಿರುಮನೆ ಸರಬರಾಜುಗಳು',
      'Farm Tools': 'ಕೃಷಿ ಉಪಕರಣಗಳು',
      'Storage Solutions': 'ಸಂಗ್ರಹಣೆ ಪರಿಹಾರಗಳು',
      'Soil Testing Labs': 'ಮಣ್ಣಿನ ಪರೀಕ್ಷಾ ಪ್ರಯೋಗಾಲಯಗಳು',
      'Crop Insurance': 'ಬೆಳೆ ವಿಮೆ',
      'Equipment Repair': 'ಉಪಕರಣ ದುರಸ್ತಿ',
      'Search within category': 'ವರ್ಗದೊಳಗೆ ಹುಡುಕಿ',
      'No stores available': 'ಯಾವುದೇ ಅಂಗಡಿಗಳು ಲಭ್ಯವಿಲ್ಲ',
      'Away': 'ದೂರ',
      // Marketplace Screen
      'Market Price Tracker': 'ಮಾರುಕಟ್ಟೆ ಬೆಲೆ ಟ್ರ್ಯಾಕರ್',
      'Voice Help': 'ಧ್ವನಿ ಸಹಾಯ',
      'Live': 'ಲೈವ್',
      'Live Prices': 'ಲೈವ್ ಬೆಲೆಗಳು',
      'Quick Category Search': 'ತ್ವರಿತ ವರ್ಗ ಹುಡುಕಾಟ',
      'Select a category to find prices near your location':
          'ನಿಮ್ಮ ಸ್ಥಳದ ಹತ್ತಿರ ಬೆಲೆಗಳನ್ನು ಹುಡುಕಲು ವರ್ಗವನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'Searching for': 'ಹುಡುಕುತ್ತಿದೆ',
      'prices...': 'ಬೆಲೆಗಳು...',
      'Search crops or commodities...': 'ಬೆಳೆಗಳು ಅಥವಾ ಸರಕುಗಳನ್ನು ಹುಡುಕಿ...',
      'Sort by Price': 'ಬೆಲೆಯ ಮೂಲಕ ವಿಂಗಡಿಸಿ',
      'Daily Trade Volume': 'ದೈನಂದಿನ ವ್ಯಾಪಾರ ಪ್ರಮಾಣ',
      'Tonnes Traded': 'ವ್ಯಾಪಾರ ಮಾಡಿದ ಟನ್‌ಗಳು',
      'Active Traders': 'ಸಕ್ರಿಯ ವ್ಯಾಪಾರಿಗಳು',
      'Grade A': 'ಗ್ರೇಡ್ ಎ',
      'per kg': 'ಪ್ರತಿ ಕೆಜಿ',
      '7D Pred.': '7 ದಿನ ಪೂರ್ವ.',
      'Season High': 'ಋತು ಎತ್ತರ',
      'Season Low': 'ಋತು ಕಡಿಮೆ',
      'Available at Mandis:': 'ಮಂಡಿಗಳಲ್ಲಿ ಲಭ್ಯವಿದೆ:',
      'Market Comparison': 'ಮಾರುಕಟ್ಟೆ ಹೋಲಿಕೆ',
      'Local Price (Yeshwanthpur)': 'ಸ್ಥಳೀಯ ಬೆಲೆ (ಯಶವಂತಪುರ)',
      'International Price': 'ಅಂತರಾಷ್ಟ್ರೀಯ ಬೆಲೆ',
      'Unit Conversion': 'ಘಟಕ ಪರಿವರ್ತನೆ',
      'Show INR/kg': 'INR/kg ತೋರಿಸಿ',
      'Show Original Units': 'ಮೂಲ ಘಟಕಗಳನ್ನು ತೋರಿಸಿ',
      'Fetch': 'ಪಡೆಯಿರಿ',
      'Loading prices...': 'ಬೆಲೆಗಳನ್ನು ಲೋಡ್ ಮಾಡಲಾಗುತ್ತಿದೆ...',
      'Failed to load price comparison':
          'ಬೆಲೆ ಹೋಲಿಕೆಯನ್ನು ಲೋಡ್ ಮಾಡಲು ವಿಫಲವಾಗಿದೆ',
      'Modal Price': 'ಮಾಡಲ್ ಬೆಲೆ',
      'Min Price': 'ಕನಿಷ್ಠ ಬೆಲೆ',
      'Max Price': 'ಗರಿಷ್ಠ ಬೆಲೆ',
      'Reported On': 'ವರದಿ ಮಾಡಲಾಗಿದೆ',
      'Predictions': 'ಮುನ್ಸೂಚನೆಗಳು',
      'AI Price Predictions': 'ಎಐ ಬೆಲೆ ಮುನ್ಸೂಚನೆಗಳು',
      'Advanced machine learning models predict future crop prices based on historical data, weather patterns, and market trends':
          'ಸುಧಾರಿತ ಯಂತ್ರ ಕಲಿಕೆ ಮಾದರಿಗಳು ಐತಿಹಾಸಿಕ ಡೇಟಾ, ಹವಾಮಾನ ಮಾದರಿಗಳು ಮತ್ತು ಮಾರುಕಟ್ಟೆ ಪ್ರವೃತ್ತಿಗಳ ಆಧಾರದ ಮೇಲೆ ಭವಿಷ್ಯದ ಬೆಳೆ ಬೆಲೆಗಳನ್ನು ಮುನ್ಸೂಚಿಸುತ್ತವೆ',
      'Tomato Price Forecast': 'ಟೊಮಾಟೊ ಬೆಲೆ ಮುನ್ಸೂಚನೆ',
      'Onion Price Forecast': 'ಈರುಳ್ಳಿ ಬೆಲೆ ಮುನ್ಸೂಚನೆ',
      'Potato Price Forecast': 'ಆಲೂಗಡ್ಡೆ ಬೆಲೆ ಮುನ್ಸೂಚನೆ',
      'Rice Price Forecast': 'ಅಕ್ಕಿ ಬೆಲೆ ಮುನ್ಸೂಚನೆ',
      'Prices expected to rise due to increased demand and supply constraints.':
          'ಹೆಚ್ಚಿದ ಬೇಡಿಕೆ ಮತ್ತು ಪೂರೈಕೆ ನಿರ್ಬಂಧಗಳಿಂದಾಗಿ ಬೆಲೆಗಳು ಹೆಚ್ಚಾಗುವ ನಿರೀಕ್ಷೆಯಿದೆ.',
      'Prices may decline due to oversupply and reduced demand.':
          'ಅತಿಯಾದ ಪೂರೈಕೆ ಮತ್ತು ಕಡಿಮೆ ಬೇಡಿಕೆಯಿಂದಾಗಿ ಬೆಲೆಗಳು ಕುಸಿಯಬಹುದು.',
      'Prices expected to remain stable with minor fluctuations.':
          'ಸಣ್ಣ ಏರಿಳಿತಗಳೊಂದಿಗೆ ಬೆಲೆಗಳು ಸ್ಥಿರವಾಗಿ ಉಳಿಯುವ ನಿರೀಕ್ಷೆಯಿದೆ.',
      'Prices expected to rise due to demand and supply constraints.':
          'ಬೇಡಿಕೆ ಮತ್ತು ಪೂರೈಕೆ ನಿರ್ಬಂಧಗಳಿಂದಾಗಿ ಬೆಲೆಗಳು ಹೆಚ್ಚಾಗುವ ನಿರೀಕ್ಷೆಯಿದೆ.',
      '7 Days': '7 ದಿನಗಳು',
      '30 Days': '30 ದಿನಗಳು',
      '7-Day Confidence': '7-ದಿನದ ವಿಶ್ವಾಸ',
      'Price Alert': 'ಬೆಲೆ ಎಚ್ಚರಿಕೆ',
      'Detailed Chart': 'ವಿವರವಾದ ಚಾರ್ಟ್',
      'Market Insights & Analysis': 'ಮಾರುಕಟ್ಟೆ ಒಳನೋಟಗಳು ಮತ್ತು ವಿಶ್ಲೇಷಣೆ',
      'Tomato Price Surge': 'ಟೊಮಾಟೊ ಬೆಲೆ ಏರಿಕೆ',
      'Tomato prices up 27% due to reduced supply from Andhra Pradesh':
          'ಆಂಧ್ರಪ್ರದೇಶದಿಂದ ಕಡಿಮೆ ಪೂರೈಕೆಯಿಂದಾಗಿ ಟೊಮಾಟೊ ಬೆಲೆಗಳು 27% ಏರಿಕೆ',
      'Positive for Karnataka farmers': 'ಕರ್ನಾಟಕ ರೈತರಿಗೆ ಸಕಾರಾತ್ಮಕ',
      'High Priority': 'ಹೆಚ್ಚಿನ ಆದ್ಯತೆ',
      'Sell within next 3 days for maximum profit':
          'ಗರಿಷ್ಠ ಲಾಭಕ್ಕಾಗಿ ಮುಂದಿನ 3 ದಿನಗಳಲ್ಲಿ ಮಾರಾಟ ಮಾಡಿ',
      'Festive Demand Expected': 'ಹಬ್ಬದ ಬೇಡಿಕೆ ನಿರೀಕ್ಷಿತ',
      'Upcoming festivals will increase vegetable demand by 35%':
          'ಮುಂಬರುವ ಹಬ್ಬಗಳು ತರಕಾರಿ ಬೇಡಿಕೆಯನ್ನು 35% ಹೆಚ್ಚಿಸುತ್ತವೆ',
      'Price increase expected': 'ಬೆಲೆ ಹೆಚ್ಚಳ ನಿರೀಕ್ಷಿತ',
      'Medium Priority': 'ಮಧ್ಯಮ ಆದ್ಯತೆ',
      'Hold stock for better prices during festival season':
          'ಹಬ್ಬದ ಋತುವಿನಲ್ಲಿ ಉತ್ತಮ ಬೆಲೆಗಳಿಗಾಗಿ ಸ್ಟಾಕ್ ಹಿಡಿದುಕೊಳ್ಳಿ',
      'Impact:': 'ಪರಿಣಾಮ:',
      'Recommendation:': 'ಶಿಫಾರಸು:',
      'Future Crops': 'ಭವಿಷ್ಯದ ಬೆಳೆಗಳು',
      'Future Crop Recommendations': 'ಭವಿಷ್ಯದ ಬೆಳೆ ಶಿಫಾರಸುಗಳು',
      'AI-powered analysis of market trends, weather patterns, and demand forecasts to recommend the most profitable crops for future planting':
          'ಭವಿಷ್ಯದ ನೆಟ್ಟಗೆಗೆ ಅತ್ಯಂತ ಲಾಭದಾಯಕ ಬೆಳೆಗಳನ್ನು ಶಿಫಾರಸು ಮಾಡಲು ಮಾರುಕಟ್ಟೆ ಪ್ರವೃತ್ತಿಗಳು, ಹವಾಮಾನ ಮಾದರಿಗಳು ಮತ್ತು ಬೇಡಿಕೆ ಮುನ್ಸೂಚನೆಗಳ ಎಐ-ಚಾಲಿತ ವಿಶ್ಲೇಷಣೆ',
      'Bell Pepper': 'ಬೆಲ್ ಪೆಪ್ಪರ್',
      'Cherry Tomato': 'ಚೆರ್ರಿ ಟೊಮಾಟೊ',
      'Broccoli': 'ಬ್ರೊಕೊಲಿ',
      'Current Price': 'ಪ್ರಸ್ತುತ ಬೆಲೆ',
      'Predicted Price': 'ಅಂದಾಜು ಬೆಲೆ',
      'Planting Time': 'ನೆಟ್ಟಗೆ ಸಮಯ',
      'Harvest Time': 'ಕೊಯ್ಲು ಸಮಯ',
      'Investment/acre': 'ಹೂಡಿಕೆ/ಎಕರೆ',
      'Expected Revenue': 'ನಿರೀಕ್ಷಿತ ಆದಾಯ',
      'Profit Margin': 'ಲಾಭ ಅಂತರ',
      'Weather Suitability': 'ಹವಾಮಾನ ಸೂಕ್ತತೆ',
      'High export demand': 'ಹೆಚ್ಚಿನ ರಫ್ತು ಬೇಡಿಕೆ',
      'Urban market growth': 'ನಗರ ಮಾರುಕಟ್ಟೆ ಬೆಳವಣಿಗೆ',
      'Health consciousness trend': 'ಆರೋಗ್ಯ ಜಾಗೃತಿ ಪ್ರವೃತ್ತಿ',
      'Medium Risk': 'ಮಧ್ಯಮ ಅಪಾಯ',
      'Low Risk': 'ಕಡಿಮೆ ಅಪಾಯ',
      'Investment Calculator': 'ಹೂಡಿಕೆ ಕ್ಯಾಲ್ಕುಲೇಟರ್',
      'Mandis': 'ಮಂಡಿಗಳು',
      'Nearby Mandi Locations': 'ಹತ್ತಿರದ ಮಂಡಿ ಸ್ಥಳಗಳು',
      'Find the best markets near you with real-time pricing and trade volume information':
          'ನೈಜ-ಸಮಯ ಬೆಲೆ ನಿರ್ಧಾರಣೆ ಮತ್ತು ವ್ಯಾಪಾರ ಪ್ರಮಾಣ ಮಾಹಿತಿಯೊಂದಿಗೆ ನಿಮ್ಮ ಹತ್ತಿರ ಉತ್ತಮ ಮಾರುಕಟ್ಟೆಗಳನ್ನು ಹುಡುಕಿ',
      'from you': 'ನಿಮ್ಮಿಂದ',
      'Active today': 'ಇಂದು ಸಕ್ರಿಯ',
      'Daily volume': 'ದೈನಂದಿನ ಪ್ರಮಾಣ',
      'Kolar Market Yard': 'ಕೊಲಾರ್ ಮಾರ್ಕೆಟ್ ಯಾರ್ಡ್',
      'Mysore Wholesale Market': 'ಮೈಸೂರು ಸಗಟು ಮಾರುಕಟ್ಟೆ',
      'Hassan APMC': 'ಹಾಸನ ಎಪಿಎಂಸಿ',
      'View Prices': 'ಬೆಲೆಗಳನ್ನು ವೀಕ್ಷಿಸಿ',
      'Market Analytics & Insights': 'ಮಾರುಕಟ್ಟೆ ವಿಶ್ಲೇಷಣೆ ಮತ್ತು ಒಳನೋಟಗಳು',
      'Comprehensive market analysis with advanced charts and predictive insights':
          'ಸುಧಾರಿತ ಚಾರ್ಟ್‌ಗಳು ಮತ್ತು ಮುನ್ಸೂಚಕ ಒಳನೋಟಗಳೊಂದಿಗೆ ಸಮಗ್ರ ಮಾರುಕಟ್ಟೆ ವಿಶ್ಲೇಷಣೆ',
      'Active Price Alerts': 'ಸಕ್ರಿಯ ಬೆಲೆ ಎಚ್ಚರಿಕೆಗಳು',
      'Approaching': 'ಸಮೀಪಿಸುತ್ತಿದೆ',
      'Below Target': 'ಗುರಿಯ ಕೆಳಗೆ',
      'Above Target': 'ಗುರಿಯ ಮೇಲೆ',
      'Top Performers (24h)': 'ಉನ್ನತ ಪ್ರದರ್ಶಕರು (24ಗಂ)',
      'Declining Prices (24h)': 'ಕುಸಿಯುತ್ತಿರುವ ಬೆಲೆಗಳು (24ಗಂ)',
      'Crops Rising': 'ಬೆಳೆಗಳು ಏರುತ್ತಿವೆ',
      'Crops Falling': 'ಬೆಳೆಗಳು ಕುಸಿಯುತ್ತಿವೆ',
      'Stable Prices': 'ಸ್ಥಿರ ಬೆಲೆಗಳು',
      'Total Volume': 'ಒಟ್ಟು ಪ್ರಮಾಣ',
      // New Marketplace Screen
      'Marketplace & Prices': 'ಮಾರುಕಟ್ಟೆ ಮತ್ತು ಬೆಲೆಗಳು',
      'Crops': 'ಬೆಳೆಗಳು',
      'Kharif Season': 'ಖರೀಫ್ ಋತು',
      'Rabi Season': 'ರಬಿ ಋತು',
      'Zaid Season': 'ಜಾಯ್ದ್ ಋತು',
      'Monsoon crops (June-October)': 'ಮಾನ್ಸೂನ್ ಬೆಳೆಗಳು (ಜೂನ್-ಅಕ್ಟೋಬರ್)',
      'Winter crops (November-March)': 'ಚಳಿಗಾಲ ಬೆಳೆಗಳು (ನವೆಂಬರ್-ಮಾರ್ಚ್)',
      'Summer crops (April-May)': 'ಬೇಸಿಗೆ ಬೆಳೆಗಳು (ಏಪ್ರಿಲ್-ಮೇ)',
      'Season:': 'ಋತು:',
      'just now': 'ಇದೀಗ',
      'Select a crop to view prices': 'ಬೆಲೆಗಳನ್ನು ವೀಕ್ಷಿಸಲು ಬೆಳೆ ಆಯ್ಕೆಮಾಡಿ',
      'In Season': 'ಋತುವಿನಲ್ಲಿ',
      'Off Season': 'ಋತುವಿನ ಹೊರಗೆ',
      'Current Prices in': 'ಪ್ರಸ್ತುತ ಬೆಲೆಗಳು',
      'No prices available': 'ಯಾವುದೇ ಬೆಲೆಗಳು ಲಭ್ಯವಿಲ್ಲ',
      'Try selecting another crop or check back later':
          'ಮತ್ತೊಂದು ಬೆಳೆ ಆಯ್ಕೆಮಾಡಿ ಅಥವಾ ನಂತರ ಪರಿಶೀಲಿಸಿ',
      'Arrival Date': 'ಆಗಮನ ದಿನಾಂಕ',
      'AI Market Analysis': 'AI ಮಾರುಕಟ್ಟೆ ವಿಶ್ಲೇಷಣೆ',
      'Powered by Gemini 2.0': 'Gemini 2.0 ನಿಂದ ನಡೆಸಲಾಗುತ್ತದೆ',
      'Future Price Predictions': 'ಭವಿಷ್ಯದ ಬೆಲೆ ಮುನ್ನೋಟಗಳು',
      'AI-Powered Forecast': 'AI-ಚಾಲಿತ ಮುನ್ನೋಟ',
      'Weather Impact Analysis': 'ಹವಾಮಾನ ಪ್ರಭಾವ ವಿಶ್ಲೇಷಣೆ',
      'Climate & Market Correlation': 'ಹವಾಮಾನ ಮತ್ತು ಮಾರುಕಟ್ಟೆ ಸಂಬಂಧ',
      'Next Season Recommendations': 'ಮುಂದಿನ ಋತುವಿನ ಶಿಫಾರಸುಗಳು',
      'Plan Ahead': 'ಮುಂದೆ ಯೋಜಿಸಿ',
      'quintal': 'ಕ್ವಿಂಟಾಲ್',
      'Could not get location. Please enable GPS or update your profile with village/city information.':
          'ಸ್ಥಳ ಪಡೆಯಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ. ದಯವಿಟ್ಟು GPS ಸಕ್ರಿಯಗೊಳಿಸಿ ಅಥವಾ ಗ್ರಾಮ/ನಗರ ಮಾಹಿತಿಯೊಂದಿಗೆ ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ನವೀಕರಿಸಿ.',
      'Loading mandis...': 'ಮಾರುಕಟ್ಟೆಗಳನ್ನು ಲೋಡ್ ಮಾಡಲಾಗುತ್ತಿದೆ...',
      'Location not available': 'ಸ್ಥಳ ಲಭ್ಯವಿಲ್ಲ',
      'Enable GPS or update profile': 'GPS ಸಕ್ರಿಯಗೊಳಿಸಿ ಅಥವಾ ಪ್ರೊಫೈಲ್ ನವೀಕರಿಸಿ',
      'No mandis found nearby': 'ಹತ್ತಿರದಲ್ಲಿ ಯಾವುದೇ ಮಾರುಕಟ್ಟೆಗಳು ಕಂಡುಬಂದಿಲ್ಲ',
      'Try refreshing or check your location':
          'ರಿಫ್ರೆಶ್ ಮಾಡಿ ಅಥವಾ ನಿಮ್ಮ ಸ್ಥಳ ಪರಿಶೀಲಿಸಿ',
      'away': 'ದೂರದಲ್ಲಿ',
      'Timings': 'ಸಮಯಗಳು',
      'About': 'ಬಗ್ಗೆ',
      'Weighing Scale': 'ತೂಕದ ಮಾಪಕ',
      'Real-time data': 'ನೈಜ-ಸಮಯ ಡೇಟಾ',
      'Last updated': 'ಕೊನೆಯ ನವೀಕರಣ',
      'Live market data from': 'ನೇರ ಮಾರುಕಟ್ಟೆ ಡೇಟಾ',
      'mandis': 'ಮಾರುಕಟ್ಟೆಗಳಿಂದ',
      'Opening Google Maps for': 'Google Maps ತೆರೆಯಲಾಗುತ್ತಿದೆ',
      'Unable to open Google Maps': 'Google Maps ತೆರೆಯಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ',
      'Opening directions to': 'ದಿಕ್ಕುಗಳನ್ನು ತೆರೆಯಲಾಗುತ್ತಿದೆ',
      'Copy Link': 'ಲಿಂಕ್ ನಕಲಿಸಿ',
      'Calling': 'ಕರೆ ಮಾಡಲಾಗುತ್ತಿದೆ',
      'Government API Data': 'ಸರ್ಕಾರಿ API ಡೇಟಾ',
      'AI-Generated Estimates': 'AI-ರಚಿಸಿದ ಅಂದಾಜುಗಳು',
      'Data from official agricultural markets':
          'ಅಧಿಕೃತ ಕೃಷಿ ಮಾರುಕಟ್ಟೆಗಳಿಂದ ಡೇಟಾ',
      'Real-time AI predictions when government data unavailable':
          'ಸರ್ಕಾರಿ ಡೇಟಾ ಲಭ್ಯವಿಲ್ಲದಿದ್ದಾಗ ನೈಜ-ಸಮಯ AI ಮುನ್ನೋಟಗಳು',
      'Generating AI analysis...': 'AI ವಿಶ್ಲೇಷಣೆ ತಯಾರಿಸಲಾಗುತ್ತಿದೆ...',
      'Analyzing weather impact...': 'ಹವಾಮಾನ ಪ್ರಭಾವ ವಿಶ್ಲೇಷಿಸಲಾಗುತ್ತಿದೆ...',
      'Preparing predictions...': 'ಮುನ್ನೋಟಗಳನ್ನು ತಯಾರಿಸಲಾಗುತ್ತಿದೆ...',
      'Unable to generate prediction at this time. Please check your internet connection and try again.':
          'ಈ ಸಮಯದಲ್ಲಿ ಮುನ್ನೋಟ ರಚಿಸಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ. ದಯವಿಟ್ಟು ನಿಮ್ಮ ಇಂಟರ್ನೆಟ್ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.',
      'Unable to generate future price predictions.':
          'ಭವಿಷ್ಯದ ಬೆಲೆ ಮುನ್ನೋಟಗಳನ್ನು ರಚಿಸಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ.',
      'Unable to generate season recommendations.':
          'ಋತುವಿನ ಶಿಫಾರಸುಗಳನ್ನು ರಚಿಸಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ.',
      'Unable to generate weather impact analysis.':
          'ಹವಾಮಾನ ಪ್ರಭಾವ ವಿಶ್ಲೇಷಣೆ ರಚಿಸಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ.',
      'Select Season': 'ಋತು ಆಯ್ಕೆಮಾಡಿ',
      'Season crops': 'ಋತು ಬೆಳೆಗಳು',
      'Data Source': 'ಡೇಟಾ ಮೂಲ',
      'Official': 'ಅಧಿಕೃತ',
      'AI Estimate': 'AI ಅಂದಾಜು',
      'm': 'ಮೀ',
      'now': 'ಈಗ',
      'Closed now': 'ಈಗ ಮುಚ್ಚಿದೆ',
      'Details': 'ವಿವರಗಳು',
      'Contact': 'ಸಂಪರ್ಕ',
      // Offline Mode Screen
      'Sync Now': 'ಈಗ ಸಿಂಕ್ ಮಾಡಿ',
      'Sync now': 'ಈಗ ಸಿಂಕ್ ಮಾಡಿ',
      'Status:': 'ಸ್ಥಿತಿ:',
      'Check': 'ಪರಿಶೀಲಿಸಿ',
      'Last sync:': 'ಕೊನೆಯ ಸಿಂಕ್:',
      'Local cache:': 'ಸ್ಥಳೀಯ ಕ್ಯಾಶೆ:',
      'Retry failed': 'ವಿಫಲವನ್ನು ಮರುಪ್ರಯತ್ನಿಸಿ',
      'Add sample work': 'ಮಾದರಿ ಕೆಲಸ ಸೇರಿಸಿ',
      'Clear cache': 'ಕ್ಯಾಶೆ ತೆರವುಗೊಳಿಸಿ',
      'Settings': 'ಸೆಟ್ಟಿಂಗ್‌ಗಳು',
      'Auto-sync on Wi‑Fi': 'Wi‑Fi ನಲ್ಲಿ ಸ್ವಯಂ-ಸಿಂಕ್',
      'Sync queued items automatically when on Wi‑Fi':
          'Wi‑Fi ನಲ್ಲಿ ಸ್ವಯಂಚಾಲಿತವಾಗಿ ಸರತಿ ಐಟಂಗಳನ್ನು ಸಿಂಕ್ ಮಾಡಿ',
      'Allow cellular data': 'ಸೆಲ್ಯುಲಾರ್ ಡೇಟಾವನ್ನು ಅನುಮತಿಸಿ',
      'Permit sync over mobile networks':
          'ಮೊಬೈಲ್ ನೆಟ್‌ವರ್ಕ್‌ಗಳ ಮೂಲಕ ಸಿಂಕ್ ಅನುಮತಿಸಿ',
      'Background sync': 'ಹಿನ್ನೆಲೆ ಸಿಂಕ್',
      'Run periodic sync in background when permitted':
          'ಅನುಮತಿಸಿದಾಗ ಹಿನ್ನೆಲೆಯಲ್ಲಿ ಆವರ್ತಕ ಸಿಂಕ್ ರನ್ ಮಾಡಿ',
      'Online': 'ಆನ್‌ಲೈನ್',
      'Offline': 'ಆಫ್‌ಲೈನ್',
      'Checking…': 'ಪರಿಶೀಲಿಸಲಾಗುತ್ತಿದೆ…',
      'Never': 'ಎಂದಿಗೂ ಇಲ್ಲ',
      'Syncing…': 'ಸಿಂಕ್ ಆಗುತ್ತಿದೆ…',
      'Done': 'ಮುಗಿದಿದೆ',
      'Failed': 'ವಿಫಲವಾಗಿದೆ',
      'Queue': 'ಸರತಿ',
      'Failed Items': 'ವಿಫಲ ಐಟಂಗಳು',
      'Pending queue': 'ಬಾಕಿ ಉಳಿದ ಸರತಿ',
      'Failed items': 'ವಿಫಲ ಐಟಂಗಳು',
      'No pending items': 'ಯಾವುದೇ ಬಾಕಿ ಐಟಂಗಳಿಲ್ಲ',
      'No failed items': 'ಯಾವುದೇ ವಿಫಲ ಐಟಂಗಳಿಲ್ಲ',
      'You are offline. Connect to sync.':
          'ನೀವು ಆಫ್‌ಲೈನ್ ಆಗಿದ್ದೀರಿ. ಸಿಂಕ್ ಮಾಡಲು ಸಂಪರ್ಕಿಸಿ.',
      'Sync complete. All items': 'ಸಿಂಕ್ ಪೂರ್ಣಗೊಂಡಿದೆ. ಎಲ್ಲಾ ಐಟಂಗಳು',
      'pending': 'ಬಾಕಿ',
      'failed': 'ವಿಫಲ',
      'Moved failed items back to queue.':
          'ವಿಫಲ ಐಟಂಗಳನ್ನು ಸರತಿಗೆ ಹಿಂತಿರುಗಿಸಲಾಗಿದೆ.',
      'Local cache cleared.': 'ಸ್ಥಳೀಯ ಕ್ಯಾಶೆ ತೆರವುಗೊಳಿಸಲಾಗಿದೆ.',
      'Upload photo': 'ಫೋಟೋ ಅಪ್‌ಲೋಡ್ ಮಾಡಿ',
      'Save field note': 'ಫೀಲ್ಡ್ ನೋಟ್ ಉಳಿಸಿ',
      'Sync analytics': 'ಅನಾಲಿಟಿಕ್ಸ್ ಸಿಂಕ್ ಮಾಡಿ',
      'MB': 'MB',
      'min ago': 'ನಿಮಿಷಗಳ ಹಿಂದೆ',
      '…and more': '…ಮತ್ತು ಹೆಚ್ಚು',
      'Available Offline Features': 'ಲಭ್ಯವಿರುವ ಆಫ್‌ಲೈನ್ ವೈಶಿಷ್ಟ್ಯಗಳು',
      '✓ Full Offline Support': '✓ ಸಂಪೂರ್ಣ ಆಫ್‌ಲೈನ್ ಬೆಂಬಲ',
      '⚡ Requires Internet Connection': '⚡ ಇಂಟರ್ನೆಟ್ ಸಂಪರ್ಕ ಅಗತ್ಯ',
      'Crop Database': 'ಬೆಳೆ ಡೇಟಾಬೇಸ್',
      'Browse 94 crops with NPK calculator, growth stages, diseases & farming tips':
          'NPK ಕ್ಯಾಲ್ಕುಲೇಟರ್, ಬೆಳವಣಿಗೆ ಹಂತಗಳು, ರೋಗಗಳು ಮತ್ತು ಕೃಷಿ ಸಲಹೆಗಳೊಂದಿಗೆ 94 ಬೆಳೆಗಳನ್ನು ಬ್ರೌಸ್ ಮಾಡಿ',
      'Weather Cache': 'ಹವಾಮಾನ ಕ್ಯಾಶೆ',
      'View previously loaded weather data when offline':
          'ಆಫ್‌ಲೈನ್ ಆಗಿರುವಾಗ ಹಿಂದೆ ಲೋಡ್ ಮಾಡಿದ ಹವಾಮಾನ ಡೇಟಾವನ್ನು ವೀಕ್ಷಿಸಿ',
      'Local Data Storage': 'ಸ್ಥಳೀಯ ಡೇಟಾ ಸಂಗ್ರಹಣೆ',
      'Access SharedPreferences & locally cached information':
          'SharedPreferences ಮತ್ತು ಸ್ಥಳೀಯವಾಗಿ ಕ್ಯಾಶ್ ಮಾಡಿದ ಮಾಹಿತಿಯನ್ನು ಪ್ರವೇಶಿಸಿ',
      'NPK calculations for 94 crops, acre/gunta conversions - fully offline':
          '94 ಬೆಳೆಗಳಿಗೆ NPK ಲೆಕ್ಕಾಚಾರಗಳು, ಎಕರೆ/ಗುಂಟ ಪರಿವರ್ತನೆಗಳು - ಸಂಪೂರ್ಣವಾಗಿ ಆಫ್‌ಲೈನ್',
      'Browse schemes, facilities & machinery info completely offline':
          'ಯೋಜನೆಗಳು, ಸೌಲಭ್ಯಗಳು ಮತ್ತು ಯಂತ್ರೋಪಕರಣಗಳ ಮಾಹಿತಿ ಸಂಪೂರ್ಣವಾಗಿ ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿ ಬ್ರೌಸ್ ಮಾಡಿ',
      'Finance & Insurance Info': 'ಹಣಕಾಸು ಮತ್ತು ವಿಮಾ ಮಾಹಿತಿ',
      'Browse schemes, EMI calculator & insurance plans offline':
          'ಯೋಜನೆಗಳು, EMI ಕ್ಯಾಲ್ಕುಲೇಟರ್ ಮತ್ತು ವಿಮಾ ಯೋಜನೆಗಳನ್ನು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿ ಬ್ರೌಸ್ ಮಾಡಿ',
      'Pests & Diseases (AI)': 'ಕೀಟಗಳು ಮತ್ತು ರೋಗಗಳು (AI)',
      'Stage-wise disease info for 94 crops - uses Gemini AI, needs internet':
          '94 ಬೆಳೆಗಳಿಗೆ ಹಂತದ ರೋಗ ಮಾಹಿತಿ - Gemini AI ಬಳಸುತ್ತದೆ, ಇಂಟರ್ನೆಟ್ ಅಗತ್ಯ',
      'Pest Forecasting': 'ಕೀಟ ಮುನ್ಸೂಚನೆ',
      'AI pest predictions with weather data - uses Gemini & OpenWeather API':
          'ಹವಾಮಾನ ಡೇಟಾದೊಂದಿಗೆ AI ಕೀಟ ಮುನ್ಸೂಚನೆಗಳು - Gemini ಮತ್ತು OpenWeather API ಬಳಸುತ್ತದೆ',
      'AI soil analysis & recommendations - uses Gemini AI, save to Firestore':
          'AI ಮಣ್ಣು ವಿಶ್ಲೇಷಣೆ ಮತ್ತು ಶಿಫಾರಸುಗಳು - Gemini AI ಬಳಸುತ್ತದೆ, Firestore ಗೆ ಉಳಿಸಿ',
      'AI Chatbot': 'AI ಚಾಟ್‌ಬಾಟ್',
      'View chat history offline, new queries need Gemini AI':
          'ಚಾಟ್ ಇತಿಹಾಸ ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿ ವೀಕ್ಷಿಸಿ, ಹೊಸ ಪ್ರಶ್ನೆಗಳಿಗೆ Gemini AI ಅಗತ್ಯ',
      'Voice Assistant (Hey Agro AI)': 'ವಾಯ್ಸ್ ಅಸಿಸ್ಟೆಂಟ್ (Hey Agro AI)',
      'Speech recognition & Gemini AI responses - needs internet for Q&A':
          'ಸ್ಪೀಚ್ ರೆಕಗ್ನಿಷನ್ ಮತ್ತು Gemini AI ಪ್ರತಿಕ್ರಿಯೆಗಳು - Q&A ಗೆ ಇಂಟರ್ನೆಟ್ ಅಗತ್ಯ',
      'Camera works offline, but image analysis requires Gemini API':
          'ಕ್ಯಾಮೆರಾ ಆಫ್‌ಲೈನ್ ಕಾರ್ಯನಿರ್ವಹಿಸುತ್ತದೆ, ಆದರೆ ಚಿತ್ರ ವಿಶ್ಲೇಷಣೆಗೆ Gemini API ಅಗತ್ಯ',
      'AI Detection Analysis': 'AI ಪತ್ತೆ ವಿಶ್ಲೇಷಣೆ',
      'View past results offline, new detections require internet':
          'ಹಿಂದಿನ ಫಲಿತಾಂಶಗಳನ್ನು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿ ವೀಕ್ಷಿಸಿ, ಹೊಸ ಪತ್ತೆಗಳಿಗೆ ಇಂಟರ್ನೆಟ್ ಅಗತ್ಯ',
      'AI Crop Search': 'AI ಬೆಳೆ ಹುಡುಕಾಟ',
      'Database mode works offline (94 crops), AI generation needs internet':
          'ಡೇಟಾಬೇಸ್ ಮೋಡ್ ಆಫ್‌ಲೈನ್ ಕಾರ್ಯನಿರ್ವಹಿಸುತ್ತದೆ (94 ಬೆಳೆಗಳು), AI ಜನರೇಶನ್‌ಗೆ ಇಂಟರ್ನೆಟ್ ಅಗತ್ಯ',
      'Generate stage-wise plans with Gemini AI, save to Firestore - needs internet':
          'Gemini AI ಜೊತೆ ಹಂತದ ಯೋಜನೆಗಳನ್ನು ರಚಿಸಿ, Firestore ಗೆ ಉಳಿಸಿ - ಇಂಟರ್ನೆಟ್ ಅಗತ್ಯ',
      'Community Posts': 'ಸಮುದಾಯ ಪೋಸ್ಟ್‌ಗಳು',
      'Draft posts offline, view/publish requires Firestore':
          'ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿ ಡ್ರಾಫ್ಟ್ ಪೋಸ್ಟ್‌ಗಳು, ವೀಕ್ಷಿಸಲು/ಪ್ರಕಟಿಸಲು Firestore ಅಗತ್ಯ',
      'Weather Intelligence': 'ಹವಾಮಾನ ಬುದ್ಧಿವಂತಿಕೆ',
      'Real-time weather from OpenWeather API - needs connection':
          'OpenWeather API ನಿಂದ ನೈಜ-ಸಮಯ ಹವಾಮಾನ - ಸಂಪರ್ಕ ಅಗತ್ಯ',
      'Crop Management': 'ಬೆಳೆ ನಿರ್ವಹಣೆ',
      'View local fields offline, sync with Firebase needs internet':
          'ಸ್ಥಳೀಯ ಕ್ಷೇತ್ರಗಳನ್ನು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿ ವೀಕ್ಷಿಸಿ, Firebase ಜೊತೆ ಸಿಂಕ್ ಗೆ ಇಂಟರ್ನೆಟ್ ಅಗತ್ಯ',
      'Agri Store (Product Catalog)': 'ಆಗ್ರಿ ಸ್ಟೋರ್ (ಉತ್ಪನ್ನ ಕ್ಯಾಟಲಾಗ್)',
      'Browse 200+ products offline, place orders needs internet':
          '200+ ಉತ್ಪನ್ನಗಳನ್ನು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿ ಬ್ರೌಸ್ ಮಾಡಿ, ಆರ್ಡರ್ ಮಾಡಲು ಇಂಟರ್ನೆಟ್ ಅಗತ್ಯ',
      'Nearby Stores & Map': 'ಹತ್ತಿರದ ಅಂಗಡಿಗಳು ಮತ್ತು ನಕ್ಷೆ',
      'Google Maps & Places API for real-time store locations - needs internet':
          'ನೈಜ-ಸಮಯ ಅಂಗಡಿ ಸ್ಥಳಗಳಿಗಾಗಿ Google Maps ಮತ್ತು Places API - ಇಂಟರ್ನೆಟ್ ಅಗತ್ಯ',
      'Tip: All data entered offline will automatically sync when connection is restored':
          'ಸಲಹೆ: ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿ ನಮೂದಿಸಿದ ಎಲ್ಲಾ ಡೇಟಾ ಸಂಪರ್ಕ ಮರುಸ್ಥಾಪಿಸಿದಾಗ ಸ್ವಯಂಚಾಲಿತವಾಗಿ ಸಿಂಕ್ ಆಗುತ್ತದೆ',
      'Core features work fully offline. When internet is available, background sync will upload drafts and fetch recommendations.':
          'ಮುಖ್ಯ ವೈಶಿಷ್ಟ್ಯಗಳು ಸಂಪೂರ್ಣವಾಗಿ ಆಫ್‌ಲೈನ್ ಕಾರ್ಯನಿರ್ವಹಿಸುತ್ತವೆ. ಇಂಟರ್ನೆಟ್ ಲಭ್ಯವಿರುವಾಗ, ಹಿನ್ನೆಲೆ ಸಿಂಕ್ ಡ್ರಾಫ್ಟ್‌ಗಳನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡುತ್ತದೆ ಮತ್ತು ಶಿಫಾರಸುಗಳನ್ನು ತರುತ್ತದೆ.',

      // Pest Forecasting Screen
      'Smart Pest Management': 'ಸ್ಮಾರ್ಟ್ ಕೀಟ ನಿರ್ವಹಣೆ',
      'AI Detection': 'ಎಐ ಪತ್ತೆ',
      'Dashboard': 'ಡ್ಯಾಶ್‌ಬೋರ್ಡ್',
      'Detection History': 'ಪತ್ತೆ ಇತಿಹಾಸ',
      'View your past pest detections and treatments here.':
          'ನಿಮ್ಮ ಹಿಂದಿನ ಕೀಟ ಪತ್ತೆಗಳು ಮತ್ತು ಚಿಕಿತ್ಸೆಗಳನ್ನು ಇಲ್ಲಿ ವೀಕ್ಷಿಸಿ.',
      'How to Use': 'ಹೇಗೆ ಬಳಸಬೇಕು',
      '1. AI Detection': '1. ಎಐ ಪತ್ತೆ',
      'Take photos of affected plants for instant pest identification.':
          'ತ್ವರಿತ ಕೀಟ ಗುರುತಿಸುವಿಕೆಗಾಗಿ ಬಾಧಿತ ಸಸ್ಯಗಳ ಫೋಟೋಗಳನ್ನು ತೆಗೆದುಕೊಳ್ಳಿ.',
      '2. Dashboard': '2. ಡ್ಯಾಶ್‌ಬೋರ್ಡ್',
      'Monitor pest risk levels and get alerts.':
          'ಕೀಟ ಅಪಾಯ ಮಟ್ಟಗಳನ್ನು ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಿ ಮತ್ತು ಎಚ್ಚರಿಕೆಗಳನ್ನು ಪಡೆಯಿರಿ.',
      '3. Treatment Guide': '3. ಚಿಕಿತ್ಸೆ ಮಾರ್ಗದರ್ಶಿ',
      'Get treatment recommendations for common pests.':
          'ಸಾಮಾನ್ಯ ಕೀಟಗಳಿಗೆ ಚಿಕಿತ್ಸೆ ಶಿಫಾರಸುಗಳನ್ನು ಪಡೆಯಿರಿ.',
      '4. Prevention Calendar': '4. ತಡೆಗಟ್ಟುವಿಕೆ ಕ್ಯಾಲೆಂಡರ್',
      'Follow seasonal pest prevention schedule.':
          'ಋತುಮಾನದ ಕೀಟ ತಡೆಗಟ್ಟುವಿಕೆ ವೇಳಾಪಟ್ಟಿಯನ್ನು ಅನುಸರಿಸಿ.',
      '5. Organic Control': '5. ಸಾವಯವ ನಿಯಂತ್ರಣ',
      'Learn natural pest control methods.':
          'ನೈಸರ್ಗಿಕ ಕೀಟ ನಿಯಂತ್ರಣ ವಿಧಾನಗಳನ್ನು ಕಲಿಯಿರಿ.',
      'Loading...': 'ಲೋಡ್ ಆಗುತ್ತಿದೆ...',
      'Error taking photo:': 'ಫೋಟೋ ತೆಗೆಯುವಲ್ಲಿ ದೋಷ:',
      'Error picking image:': 'ಚಿತ್ರ ಆಯ್ಕೆ ಮಾಡುವಲ್ಲಿ ದೋಷ:',
      'AI-Powered Pest Detection': 'ಎಐ-ಚಾಲಿತ ಕೀಟ ಪತ್ತೆ',
      'Instant pest identification with treatment recommendations':
          'ಚಿಕಿತ್ಸೆ ಶಿಫಾರಸುಗಳೊಂದಿಗೆ ತ್ವರಿತ ಕೀಟ ಗುರುತಿಸುವಿಕೆ',
      '95% Accuracy': '95% ನಿಖರತೆ',
      'Instant Results': 'ತ್ವರಿತ ಫಲಿತಾಂಶಗಳು',
      'AI is identifying pests and diseases':
          'ಎಐ ಕೀಟಗಳು ಮತ್ತು ರೋಗಗಳನ್ನು ಗುರುತಿಸುತ್ತಿದೆ',
      'Analysis Results': 'ವಿಶ್ಲೇಷಣೆ ಫಲಿತಾಂಶಗಳು',
      'Failed to speak:': 'ಮಾತನಾಡಲು ವಿಫಲವಾಗಿದೆ:',
      'Capture Image': 'ಚಿತ್ರ ಸೆರೆಹಿಡಿಯಿರಿ',
      'Take a clear photo of the affected plant parts':
          'ಬಾಧಿತ ಸಸ್ಯದ ಭಾಗಗಳ ಸ್ಪಷ್ಟ ಫೋಟೋ ತೆಗೆದುಕೊಳ್ಳಿ',
      'AI Analysis': 'ಎಐ ವಿಶ್ಲೇಷಣೆ',
      'Our AI identifies pests, diseases, and damage severity':
          'ನಮ್ಮ ಎಐ ಕೀಟಗಳು, ರೋಗಗಳು ಮತ್ತು ಹಾನಿ ತೀವ್ರತೆಯನ್ನು ಗುರುತಿಸುತ್ತದೆ',
      'Get Treatment': 'ಚಿಕಿತ್ಸೆ ಪಡೆಯಿರಿ',
      'Receive instant treatment and prevention recommendations':
          'ತ್ವರಿತ ಚಿಕಿತ್ಸೆ ಮತ್ತು ತಡೆಗಟ್ಟುವಿಕೆ ಶಿಫಾರಸುಗಳನ್ನು ಸ್ವೀಕರಿಸಿ',
      'Current Pest Risk Level': 'ಪ್ರಸ್ತುತ ಕೀಟ ಅಪಾಯ ಮಟ್ಟ',
      'Based on current weather conditions':
          'ಪ್ರಸ್ತುತ ಹವಾಮಾನ ಪರಿಸ್ಥಿತಿಗಳ ಆಧಾರದ ಮೇಲೆ',
      'Detections': 'ಪತ್ತೆಗಳು',
      'Alerts': 'ಎಚ್ಚರಿಕೆಗಳು',
      'Treatments': 'ಚಿಕಿತ್ಸೆಗಳು',
      'This Week': 'ಈ ವಾರ',
      'Seasonal Pests in Your Area': 'ನಿಮ್ಮ ಪ್ರದೇಶದಲ್ಲಿ ಋತುಮಾನದ ಕೀಟಗಳು',
      'Fall Armyworm': 'ಫಾಲ್ ಆರ್ಮಿವರ್ಮ್',
      'Maize, Rice': 'ಮೆಕ್ಕೆಜೋಳ, ಅಕ್ಕಿ',
      'Leaf Folder': 'ಲೀಫ್ ಫೋಲ್ಡರ್',
      'Rice, Wheat': 'ಅಕ್ಕಿ, ಗೋಧಿ',
      'Stem Borer': 'ಕಾಂಡ ಕೊರೆಯುವ ಹುಳು',
      'Rice, Sugarcane': 'ಅಕ್ಕಿ, ಕಬ್ಬು',
      'Aphids': 'ಎಫಿಡ್ಸ್',
      'Tomato, Cotton': 'ಟೊಮೆಟೊ, ಹತ್ತಿ',
      'Whitefly': 'ಬಿಳಿ ನೊಣ',
      'Tomato, Chili': 'ಟೊಮೆಟೊ, ಮೆಣಸು',
      'Thrips': 'ಥ್ರಿಪ್ಸ್',
      'Onion, Cotton': 'ಈರುಳ್ಳಿ, ಹತ್ತಿ',
      'Wheat, Mustard': 'ಗೋಧಿ, ಸಾಸಿವೆ',
      'Pod Borer': 'ಪಾಡ್ ಬೋರರ್',
      'Chickpea, Pigeon pea': 'ಕಡಲೆ, ತೊಗರಿ',
      'Leaf Miner': 'ಲೀಫ್ ಮೈನರ್',
      'Tomato, Potato': 'ಟೊಮೆಟೊ, ಆಲೂಗಡ್ಡೆ',
      'Severity:': 'ತೀವ್ರತೆ:',
      'Affected:': 'ಬಾಧಿತ:',
      'Weather Impact': 'ಹವಾಮಾನ ಪರಿಣಾಮ',
      'Temperature:': 'ಉಷ್ಣತೆ:',
      'Humidity:': 'ತೇವ:',
      'Wind:': 'ಗಾಳಿ:',
      'Loading real-time data...': 'ನೈಜ-ಸಮಯ ಡೇಟಾ ಲೋಡ್ ಆಗುತ್ತಿದೆ...',
      'HIGH': 'ಹೆಚ್ಚು',
      'MEDIUM': 'ಮಧ್ಯಮ',
      'LOW': 'ಕಡಿಮೆ',
      'Loading weather data...': 'ಹವಾಮಾನ ಡೇಟಾ ಲೋಡ್ ಆಗುತ್ತಿದೆ...',
      'High humidity and warm temperature - Ideal for fungal diseases. Apply preventive fungicides.':
          'ಹೆಚ್ಚಿನ ತೇವ ಮತ್ತು ಬೆಚ್ಚಗಿನ ಉಷ್ಣತೆ - ಶಿಲೀಂಧ್ರ ರೋಗಗಳಿಗೆ ಆದರ್ಶ. ತಡೆಗಟ್ಟುವ ಶಿಲೀಂಧ್ರನಾಶಕಗಳನ್ನು ಅನ್ವಯಿಸಿ.',
      'Very high humidity increases pest and disease risk. Monitor crops closely.':
          'ಅತಿ ಹೆಚ್ಚು ತೇವ ಕೀಟ ಮತ್ತು ರೋಗ ಅಪಾಯವನ್ನು ಹೆಚ್ಚಿಸುತ್ತದೆ. ಬೆಳೆಗಳನ್ನು ನಿಕಟವಾಗಿ ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಿ.',
      'Recent heavy rain may increase pest activity. Inspect crops for damage.':
          'ಇತ್ತೀಚಿನ ಭಾರೀ ಮಳೆ ಕೀಟ ಚಟುವಟಿಕೆಯನ್ನು ಹೆಚ್ಚಿಸಬಹುದು. ಹಾನಿಗಾಗಿ ಬೆಳೆಗಳನ್ನು ತಪಾಸಿಸಿ.',
      'High winds detected. Delay pesticide application to avoid drift.':
          'ಹೆಚ್ಚಿನ ಗಾಳಿ ಪತ್ತೆಯಾಗಿದೆ. ಅಲೆದಾಡುವಿಕೆ ತಪ್ಪಿಸಲು ಕೀಟನಾಶಕ ಅನ್ವಯವನ್ನು ವಿಳಂಬಗೊಳಿಸಿ.',
      'Very high temperature may stress crops. Maintain adequate irrigation.':
          'ಅತಿ ಹೆಚ್ಚು ಉಷ್ಣತೆ ಬೆಳೆಗಳಿಗೆ ಒತ್ತಡ ಉಂಟುಮಾಡಬಹುದು. ಸಾಕಷ್ಟು ನೀರಾವರಿ ನಿರ್ವಹಿಸಿ.',
      'Dry conditions with low wind - Good time for pesticide application.':
          'ಕಡಿಮೆ ಗಾಳಿಯೊಂದಿಗೆ ಶುಷ್ಕ ಪರಿಸ್ಥಿತಿಗಳು - ಕೀಟನಾಶಕ ಅನ್ವಯಕ್ಕೆ ಉತ್ತಮ ಸಮಯ.',
      'Weather conditions are favorable. Continue regular crop monitoring.':
          'ಹವಾಮಾನ ಪರಿಸ್ಥಿತಿಗಳು ಅನುಕೂಲಕರವಾಗಿವೆ. ನಿಯಮಿತ ಬೆಳೆ ಮೇಲ್ವಿಚಾರಣೆ ಮುಂದುವರಿಸಿ.',
      'Common Pest Treatments': 'ಸಾಮಾನ್ಯ ಕೀಟ ಚಿಕಿತ್ಸೆಗಳು',
      'Curled leaves, sticky honeydew, stunted growth':
          'ಸುರುಳಿಯಾದ ಎಲೆಗಳು, ಅಂಟುವ ಜೇನುಹಣ್ಣು, ಕುಂಠಿತ ಬೆಳವಣಿಗೆ',
      'Imidacloprid 17.8% SL @ 0.3 ml/liter':
          'ಇಮಿಡಾಕ್ಲೋಪ್ರಿಡ್ 17.8% SL @ 0.3 ml/ಲೀಟರ್',
      'Neem oil spray @ 5 ml/liter': 'ಬೇವಿನ ಎಣ್ಣೆ ಸಿಂಪಡಣೆ @ 5 ml/ಲೀಟರ್',
      'Yellow sticky traps, remove affected parts':
          'ಹಳದಿ ಅಂಟುವ ಬಲೆಗಳು, ಬಾಧಿತ ಭಾಗಗಳನ್ನು ತೆಗೆದುಹಾಕಿ',
      'Yellow leaves, sooty mold, premature leaf drop':
          'ಹಳದಿ ಎಲೆಗಳು, ಮಸಿ ಶಿಲೀಂಧ್ರ, ಅಕಾಲಿಕ ಎಲೆ ಉದುರುವಿಕೆ',
      'Thiamethoxam 25% WG @ 0.2 gm/liter':
          'ಥಯಾಮೆಥಾಕ್ಸಮ್ 25% WG @ 0.2 gm/ಲೀಟರ್',
      'Garlic-chili spray, neem cake': 'ಬೆಳ್ಳುಳ್ಳಿ-ಮೆಣಸು ಸಿಂಪಡಣೆ, ಬೇವಿನ ಖಲಿ',
      'Use sticky traps, maintain field hygiene':
          'ಅಂಟುವ ಬಲೆಗಳನ್ನು ಬಳಸಿ, ಹೊಲದ ನೈರ್ಮಲ್ಯ ನಿರ್ವಹಿಸಿ',
      'Holes in leaves, frass presence, damaged fruits':
          'ಎಲೆಗಳಲ್ಲಿ ರಂಧ್ರಗಳು, ಮಲ ಉಪಸ್ಥಿತಿ, ಹಾನಿಗೊಳಗಾದ ಹಣ್ಣುಗಳು',
      'Chlorantraniliprole 18.5% SC @ 0.3 ml/liter':
          'ಕ್ಲೋರಾಂಟ್ರಾನಿಲಿಪ್ರೋಲ್ 18.5% SC @ 0.3 ml/ಲೀಟರ್',
      'Bt spray, bird perches, hand picking':
          'Bt ಸಿಂಪಡಣೆ, ಪಕ್ಷಿ ಕುಳಿತುಕೊಳ್ಳುವ ಸ್ಥಳ, ಕೈಯಿಂದ ಆರಿಸುವುದು',
      'Early sowing, pheromone traps': 'ಆರಂಭಿಕ ಬಿತ್ತನೆ, ಫೆರೋಮೋನ್ ಬಲೆಗಳು',
      'Late Blight': 'ಲೇಟ್ ಬ್ಲೈಟ್',
      'Water-soaked lesions, white mold, rapid spread':
          'ನೀರು ನೆನೆದ ಗಾಯಗಳು, ಬಿಳಿ ಶಿಲೀಂಧ್ರ, ವೇಗದ ಹರಡುವಿಕೆ',
      'Mancozeb 75% WP @ 2.5 gm/liter': 'ಮ್ಯಾಂಕೋಜೆಬ್ 75% WP @ 2.5 gm/ಲೀಟರ್',
      'Bordeaux mixture, proper drainage': 'ಬೋರ್ಡೊ ಮಿಶ್ರಣ, ಸೂಕ್ತ ಒಳಚರಂಡಿ',
      'Remove infected plants, avoid overhead irrigation':
          'ಸೋಂಕಿತ ಸಸ್ಯಗಳನ್ನು ತೆಗೆದುಹಾಕಿ, ಮೇಲುಗಡೆ ನೀರಾವರಿ ತಪ್ಪಿಸಿ',
      '💊 Chemical Treatment': '💊 ರಾಸಾಯನಿಕ ಚಿಕಿತ್ಸೆ',
      '🌱 Organic Treatment': '🌱 ಸಾವಯವ ಚಿಕಿತ್ಸೆ',
      '🛡️ Preventive Measures': '🛡️ ತಡೆಗಟ್ಟುವ ಕ್ರಮಗಳು',
      'Seasonal Pest Prevention Schedule': 'ಋತುಮಾನದ ಕೀಟ ತಡೆಗಟ್ಟುವಿಕೆ ವೇಳಾಪಟ್ಟಿ',
      'January - March (Rabi Season)': 'ಜನವರಿ - ಮಾರ್ಚ್ (ರಬಿ ಋತು)',
      'Install yellow sticky traps for whitefly monitoring':
          'ಬಿಳಿ ನೊಣ ಮೇಲ್ವಿಚಾರಣೆಗಾಗಿ ಹಳದಿ ಅಂಟುವ ಬಲೆಗಳನ್ನು ಸ್ಥಾಪಿಸಿ',
      'Apply neem cake @ 200 kg/ha before sowing':
          'ಬಿತ್ತನೆಗೆ ಮುನ್ನ ಬೇವಿನ ಖಲಿ @ 200 kg/ha ಹಾಕಿ',
      'Deep plowing to expose hibernating pests':
          'ಚಳಿಗಾಲದ ನಿದ್ರೆಯಲ್ಲಿರುವ ಕೀಟಗಳನ್ನು ಬಹಿರಂಗಪಡಿಸಲು ಆಳವಾದ ಉಳುಮೆ',
      'Remove crop residues to reduce pest breeding':
          'ಕೀಟ ಸಂತಾನೋತ್ಪತ್ತಿ ಕಡಿಮೆ ಮಾಡಲು ಬೆಳೆ ಅವಶೇಷಗಳನ್ನು ತೆಗೆದುಹಾಕಿ',
      'April - June (Summer)': 'ಏಪ್ರಿಲ್ - ಜೂನ್ (ಬೇಸಿಗೆ)',
      'Deep summer plowing to kill soil pests':
          'ಮಣ್ಣಿನ ಕೀಟಗಳನ್ನು ಕೊಲ್ಲಲು ಆಳವಾದ ಬೇಸಿಗೆ ಉಳುಮೆ',
      'Clean field borders and remove weeds':
          'ಹೊಲದ ಗಡಿಗಳನ್ನು ಸ್ವಚ್ಛಗೊಳಿಸಿ ಮತ್ತು ಕಳೆಗಳನ್ನು ತೆಗೆದುಹಾಕಿ',
      'Store seeds with neem leaves': 'ಬೇವಿನ ಎಲೆಗಳೊಂದಿಗೆ ಬೀಜಗಳನ್ನು ಸಂಗ್ರಹಿಸಿ',
      'Set up light traps for moth monitoring':
          'ಪತಂಗ ಮೇಲ್ವಿಚಾರಣೆಗಾಗಿ ಬೆಳಕು ಬಲೆಗಳನ್ನು ಸ್ಥಾಪಿಸಿ',
      'July - September (Kharif/Monsoon)': 'ಜುಲೈ - ಸೆಪ್ಟೆಂಬರ್ (ಖರೀಫ್/ಮಾನ್ಸೂನ್)',
      'Install pheromone traps @ 12/ha': 'ಫೆರೋಮೋನ್ ಬಲೆಗಳು @ 12/ha ಸ್ಥಾಪಿಸಿ',
      'Weekly scouting for pest eggs and larvae':
          'ಕೀಟ ಮೊಟ್ಟೆಗಳು ಮತ್ತು ಲಾರ್ವಾಗಳಿಗೆ ಸಾಪ್ತಾಹಿಕ ಶೋಧನೆ',
      'Apply Bt spray for caterpillar control':
          'ಮರಿಹುಳು ನಿಯಂತ್ರಣಕ್ಕೆ Bt ಸಿಂಪಡಣೆ ಹಾಕಿ',
      'Maintain proper drainage to reduce diseases':
          'ರೋಗಗಳನ್ನು ಕಡಿಮೆ ಮಾಡಲು ಸೂಕ್ತ ಒಳಚರಂಡಿ ನಿರ್ವಹಿಸಿ',
      'October - December (Post-Monsoon)':
          'ಅಕ್ಟೋಬರ್ - ಡಿಸೆಂಬರ್ (ಮಾನ್ಸೂನ್ ನಂತರ)',
      'Harvest crop residues immediately': 'ಬೆಳೆ ಅವಶೇಷಗಳನ್ನು ತಕ್ಷಣ ಕೊಯ್ಯಿರಿ',
      'Spray Bordeaux mixture for disease prevention':
          'ರೋಗ ತಡೆಗಟ್ಟುವಿಕೆಗಾಗಿ ಬೋರ್ಡೊ ಮಿಶ್ರಣವನ್ನು ಸಿಂಪಡಿಸಿ',
      'Set up bird perches @ 25/ha':
          'ಪಕ್ಷಿ ಕುಳಿತುಕೊಳ್ಳುವ ಸ್ಥಳ @ 25/ha ಸ್ಥಾಪಿಸಿ',
      'Apply organic mulch to suppress weeds':
          'ಕಳೆಗಳನ್ನು ನಿಗ್ರಹಿಸಲು ಸಾವಯವ ಮಲ್ಚ್ ಹಾಕಿ',
      'Natural Pest Control Methods': 'ನೈಸರ್ಗಿಕ ಕೀಟ ನಿಯಂತ್ರಣ ವಿಧಾನಗಳು',
      'Neem-Based Solutions': 'ಬೇವು-ಆಧಾರಿತ ಪರಿಹಾರಗಳು',
      'Neem oil spray': 'ಬೇವಿನ ಎಣ್ಣೆ ಸಿಂಪಡಣೆ',
      '• Mix 5 ml neem oil + 1 ml liquid soap per liter\n• Shake well before use':
          '• 5 ml ಬೇವಿನ ಎಣ್ಣೆ + 1 ml ದ್ರವ ಸೋಪ್ ಪ್ರತಿ ಲೀಟರ್ ಮಿಶ್ರಮಾಡಿ\n• ಬಳಸುವ ಮೊದಲು ಚೆನ್ನಾಗಿ ಅಲ್ಲಾಡಿಸಿ',
      'Spray early morning or evening on both sides of leaves':
          'ಬೆಳಗಿನ ಜಾವ ಅಥವಾ ಸಂಜೆ ಎಲೆಗಳ ಎರಡೂ ಬದಿಗಳಲ್ಲಿ ಸಿಂಪಡಿಸಿ',
      'Effective against aphids, whitefly, mites':
          'ಎಫಿಡ್ಸ್, ಬಿಳಿ ನೊಣ, ಹುಳಗಳ ವಿರುದ್ಧ ಪರಿಣಾಮಕಾರಿ',
      'Apply every 7-10 days': 'ಪ್ರತಿ 7-10 ದಿನಗಳಿಗೊಮ್ಮೆ ಅನ್ವಯಿಸಿ',
      'Botanical Extracts': 'ಸಸ್ಯಶಾಸ್ತ್ರೀಯ ಸಾರಗಳು',
      'Garlic-Chili spray': 'ಬೆಳ್ಳುಳ್ಳಿ-ಮೆಣಸು ಸಿಂಪಡಣೆ',
      '• Crush 100g garlic + 100g green chili\n• Soak in 1 liter water overnight\n• Strain and dilute 1:10':
          '• 100g ಬೆಳ್ಳುಳ್ಳಿ + 100g ಹಸಿರು ಮೆಣಸು ಪುಡಿಮಾಡಿ\n• 1 ಲೀಟರ್ ನೀರಿನಲ್ಲಿ ರಾತ್ರಿ ನೆನೆಸಿ\n• ಶೋಧಿಸಿ ಮತ್ತು 1:10 ದುರ್ಬಲಗೊಳಿಸಿ',
      'Spray directly on pests': 'ಕೀಟಗಳ ಮೇಲೆ ನೇರವಾಗಿ ಸಿಂಪಡಿಸಿ',
      'Repels aphids, caterpillars, beetles':
          'ಎಫಿಡ್ಸ್, ಮರಿಹುಳುಗಳು, ಜೀರುಂಡೆಗಳನ್ನು ಓಡಿಸುತ್ತದೆ',
      'Weekly application': 'ಸಾಪ್ತಾಹಿಕ ಅನ್ವಯ',
      'Biological Control': 'ಜೈವಿಕ ನಿಯಂತ್ರಣ',
      'Beneficial insects': 'ಪ್ರಯೋಜನಕಾರಿ ಕೀಟಗಳು',
      '• Introduce ladybugs for aphid control\n• Use Trichogramma wasps for egg parasitism\n• Attract lacewings with flowering plants':
          '• ಎಫಿಡ್ ನಿಯಂತ್ರಣಕ್ಕಾಗಿ ಲೇಡಿಬಗ್‌ಗಳನ್ನು ಪರಿಚಯಿಸಿ\n• ಮೊಟ್ಟೆ ಪರಾವಲಂಬನಕ್ಕಾಗಿ ಟ್ರೈಕೋಗ್ರಾಮಾ ಕಣಜಗಳನ್ನು ಬಳಸಿ\n• ಹೂವಿನ ಸಸ್ಯಗಳೊಂದಿಗೆ ಲೇಸ್‌ವಿಂಗ್‌ಗಳನ್ನು ಆಕರ್ಷಿಸಿ',
      'Release during early morning': 'ಬೆಳಗಿನ ಜಾವದಲ್ಲಿ ಬಿಡುಗಡೆ ಮಾಡಿ',
      'Long-term pest suppression': 'ದೀರ್ಘಾವಧಿ ಕೀಟ ದಮನ',
      'Release at pest onset': 'ಕೀಟ ಪ್ರಾರಂಭದಲ್ಲಿ ಬಿಡುಗಡೆ ಮಾಡಿ',
      'Cultural Practices': 'ಸಾಂಸ್ಕೃತಿಕ ಅಭ್ಯಾಸಗಳು',
      'Trap cropping & intercropping': 'ಬಲೆ ಬೆಳೆ ಮತ್ತು ಅಂತರ ಬೆಳೆ',
      '• Plant marigold borders\n• Intercrop with coriander, fennel\n• Use mustard as trap crop':
          '• ಗೆಂಡೆಹೂವಿನ ಗಡಿಗಳನ್ನು ನೆಡಿ\n• ಕೊತ್ತಂಬರಿ, ಸೋಂಪುಗಳೊಂದಿಗೆ ಅಂತರ ಬೆಳೆ\n• ಸಾಸಿವೆಯನ್ನು ಬಲೆ ಬೆಳೆಯಾಗಿ ಬಳಸಿ',
      'Plant at field borders': 'ಹೊಲದ ಗಡಿಗಳಲ್ಲಿ ನೆಡಿ',
      'Diverts pests from main crop': 'ಮುಖ್ಯ ಬೆಳೆಯಿಂದ ಕೀಟಗಳನ್ನು ತಿರುಗಿಸುತ್ತದೆ',
      'Every season': 'ಪ್ರತಿ ಋತು',
      'Physical Controls': 'ಭೌತಿಕ ನಿಯಂತ್ರಣಗಳು',
      'Traps and barriers': 'ಬಲೆಗಳು ಮತ್ತು ತಡೆಗಳು',
      '• Yellow sticky traps @ 12/ha\n• Light traps for night-flying moths\n• Bird perches @ 25/ha':
          '• ಹಳದಿ ಅಂಟುವ ಬಲೆಗಳು @ 12/ha\n• ರಾತ್ರಿ ಹಾರುವ ಪತಂಗಗಳಿಗೆ ಬೆಳಕು ಬಲೆಗಳು\n• ಪಕ್ಷಿ ಕುಳಿತುಕೊಳ್ಳುವ ಸ್ಥಳ @ 25/ha',
      'Install before pest emergence': 'ಕೀಟ ಹೊರಹೊಮ್ಮುವ ಮೊದಲು ಸ್ಥಾಪಿಸಿ',
      'Reduces pest population': 'ಕೀಟ ಜನಸಂಖ್ಯೆ ಕಡಿಮೆ ಮಾಡುತ್ತದೆ',
      'Replace weekly': 'ಸಾಪ್ತಾಹಿಕ ಬದಲಾಯಿಸಿ',
      '🔬 Preparation': '🔬 ತಯಾರಿಕೆ',
      '🎯 Application': '🎯 ಅನ್ವಯ',
      '✅ Effectiveness': '✅ ಪರಿಣಾಮಕಾರಿತ್ವ',
      '📅 Frequency': '📅 ಆವರ್ತನ',

      // Disease Detail Screen
      'Get AI-Powered Diagnosis': 'AI-ಚಾಲಿತ ರೋಗನಿರ್ಣಯ ಪಡೆಯಿರಿ',
      'Take a photo of your crop for instant disease identification':
          'ತ್ವರಿತ ರೋಗ ಗುರುತಿಸುವಿಕೆಗಾಗಿ ನಿಮ್ಮ ಬೆಳೆಯ ಫೋಟೋ ತೆಗೆದುಕೊಳ್ಳಿ',

      // Pests and Diseases Screen
      'Pests & diseases': 'ಕೀಟಗಳು ಮತ್ತು ರೋಗಗಳು',
      'Diseases By Stage': 'ಹಂತದ ಅನುಸಾರ ರೋಗಗಳು',
      'All pests and diseases that might appear in your crop at different stages.':
          'ವಿವಿಧ ಹಂತಗಳಲ್ಲಿ ನಿಮ್ಮ ಬೆಳೆಯಲ್ಲಿ ಕಾಣಿಸುವ ಎಲ್ಲಾ ಕೀಟಗಳು ಮತ್ತು ರೋಗಗಳು.',
      'Seedling Stage': 'ಬೀಜ ಹಂತ',
      'Vegetative Stage': 'ಸಸ್ಯ ಹಂತ',
      'Flowering Stage': 'ಹೂವು ಹಂತ',
      'Fruiting Stage': 'ಫಲ ಹಂತ',
      'Harvesting Stage': 'ಕೊಯ್ಲು ಹಂತ',
      'Loading disease information...': 'ರೋಗ ಮಾಹಿತಿ ಲೋಡ್ ಆಗುತ್ತಿದೆ...',
      'Failed to load diseases': 'ರೋಗಗಳನ್ನು ಲೋಡ್ ಮಾಡಲು ವಿಫಲವಾಯಿತು',
      'No disease data available': 'ಯಾವುದೇ ರೋಗ ಡೇಟಾ ಲಭ್ಯವಿಲ್ಲ',
      'Tap for details': 'ವಿವರಗಳಿಗಾಗಿ ಟ್ಯಾಪ್ ಮಾಡಿ',
      'Crop diagnosis': 'ಬೆಳೆ ರೋಗನಿರ್ಣಯ',
      'Identify your crop\'s issue in a few seconds':
          'ಕೆಲವು ಸೆಕೆಂಡುಗಳಲ್ಲಿ ನಿಮ್ಮ ಬೆಳೆಯ ಸಮಸ್ಯೆಯನ್ನು ಗುರುತಿಸಿ',
      'Quickly identify the exact problem with your crop.':
          'ನಿಮ್ಮ ಬೆಳೆಯ ಸರಿಯಾದ ಸಮಸ್ಯೆಯನ್ನು ತ್ವರಿತವಾಗಿ ಗುರುತಿಸಿ.',
      'Start Diagnosis': 'ರೋಗನಿರ್ಣಯ ಪ್ರಾರಂಭಿಸಿ',
      'Start Crop Diagnosis': 'ಬೆಳೆ ರೋಗನಿರ್ಣಯ ಪ್ರಾರಂಭಿಸಿ',
      'This will open the camera to capture images of your crop for AI-powered disease identification.':
          'AI-ಚಾಲಿತ ರೋಗ ಗುರುತಿಸುವಿಕೆಗಾಗಿ ನಿಮ್ಮ ಬೆಳೆಯ ಚಿತ್ರಗಳನ್ನು ಸೆರೆಹಿಡಿಯಲು ಇದು ಕ್ಯಾಮೆರಾವನ್ನು ತೆರೆಯುತ್ತದೆ.',

      // Pests Diseases Alerts Screen - Kannada
      'Pest & Disease Management': 'ಕೀಟ ಮತ್ತು ರೋಗ ನಿರ್ವಹಣೆ',
      'Active Alerts': 'ಸಕ್ರಿಯ ಎಚ್ಚರಿಕೆಗಳು',
      'Current Risk Level': 'ಪ್ರಸ್ತುತ ಅಪಾಯ ಮಟ್ಟ',
      'No active weather alerts. Conditions are favorable.':
          'ಯಾವುದೇ ಸಕ್ರಿಯ ಹವಾಮಾನ ಎಚ್ಚರಿಕೆಗಳಿಲ್ಲ. ಪರಿಸ್ಥಿತಿಗಳು ಅನುಕೂಲಕರವಾಗಿವೆ.',
      'Weather-Based Alerts': 'ಹವಾಮಾನ-ಆಧಾರಿತ ಎಚ್ಚರಿಕೆಗಳು',
      'Seasonal Alerts': 'ಋತುವಿನ ಎಚ್ಚರಿಕೆಗಳು',
      'Select Your Crop': 'ನಿಮ್ಮ ಬೆಳೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'Common Pests & Diseases in ': 'ಸಾಮಾನ್ಯ ಕೀಟಗಳು ಮತ್ತು ರೋಗಗಳು ',
      'Pest Identification Tips': 'ಕೀಟ ಗುರುತಿಸುವ ಸಲಹೆಗಳು',
      'Check the underside of leaves for eggs and larvae':
          'ಮೊಟ್ಟೆಗಳು ಮತ್ತು ಲಾರ್ವಾಗಳಿಗಾಗಿ ಎಲೆಗಳ ಕೆಳಭಾಗವನ್ನು ಪರಿಶೀಲಿಸಿ',
      'Look for feeding damage patterns on leaves and stems':
          'ಎಲೆಗಳು ಮತ್ತು ಕಾಂಡಗಳ ಮೇಲೆ ಆಹಾರ ಹಾನಿ ಮಾದರಿಗಳನ್ನು ನೋಡಿ',
      'Observe plant wilting or discoloration':
          'ಸಸ್ಯ ಬಾಡುವುದು ಅಥವಾ ಬಣ್ಣ ಬದಲಾವಣೆಯನ್ನು ಗಮನಿಸಿ',
      'Take photos for comparison with pest guides':
          'ಕೀಟ ಮಾರ್ಗದರ್ಶಿಗಳೊಂದಿಗೆ ಹೋಲಿಕೆಗಾಗಿ ಫೋಟೋಗಳನ್ನು ತೆಗೆದುಕೊಳ್ಳಿ',
      'Monitor at different times (morning, evening)':
          'ವಿವಿಧ ಸಮಯಗಳಲ್ಲಿ ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಿ (ಬೆಳಿಗ್ಗೆ, ಸಂಜೆ)',
      'Use sticky traps for small flying insects':
          'ಸಣ್ಣ ಹಾರುವ ಕೀಟಗಳಿಗಾಗಿ ಅಂಟಿಕೊಳ್ಳುವ ಬಲೆಗಳನ್ನು ಬಳಸಿ',
      'Scout twice per week': 'ವಾರಕ್ಕೆ ಎರಡು ಬಾರಿ ಪರಿಶೀಲಿಸಿ',
      'Scout 2-3 times per week': 'ವಾರಕ್ಕೆ 2-3 ಬಾರಿ ಪರಿಶೀಲಿಸಿ',
      'Scout daily (critical period)': 'ದೈನಂದಿನ ಪರಿಶೀಲಿಸಿ (ನಿರ್ಣಾಯಕ ಅವಧಿ)',
      'Grain Filling': 'ಧಾನ್ಯ ತುಂಬುವುದು',
      'Scout 3 times per week': 'ವಾರಕ್ಕೆ 3 ಬಾರಿ ಪರಿಶೀಲಿಸಿ',
      'Best time: Early morning (6-9 AM) or late evening (4-6 PM)':
          'ಅತ್ಯುತ್ತಮ ಸಮಯ: ಮುಂಜಾನೆ (6-9 AM) ಅಥವಾ ಸಂಜೆ (4-6 PM)',
      'Showing treatments for: ': 'ಚಿಕಿತ್ಸೆಗಳನ್ನು ತೋರಿಸುತ್ತಿದೆ: ',
      'Treatment Methods': 'ಚಿಕಿತ್ಸಾ ವಿಧಾನಗಳು',
      'Choose the right treatment based on severity and preferences':
          'ತೀವ್ರತೆ ಮತ್ತು ಆದ್ಯತೆಗಳ ಆಧಾರದ ಮೇಲೆ ಸರಿಯಾದ ಚಿಕಿತ್ಸೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'Cultural Control': 'ಸಾಂಸ್ಕೃತಿಕ ನಿಯಂತ್ರಣ',
      'Crop rotation to break pest life cycles':
          'ಕೀಟ ಜೀವನ ಚಕ್ರಗಳನ್ನು ಮುರಿಯಲು ಬೆಳೆ ಸರದಿ',
      'Proper field sanitation and weed removal':
          'ಸರಿಯಾದ ಹೊಲ ನೈರ್ಮಲ್ಯ ಮತ್ತು ಕಳೆ ತೆಗೆಯುವುದು',
      'Maintain optimal plant spacing for air circulation':
          'ಗಾಳಿ ಪರಿಚಲನೆಗಾಗಿ ಸೂಕ್ತ ಸಸ್ಯ ಅಂತರವನ್ನು ನಿರ್ವಹಿಸಿ',
      'Remove and destroy infected plants':
          'ಸೋಂಕಿತ ಸಸ್ಯಗಳನ್ನು ತೆಗೆದುಹಾಕಿ ಮತ್ತು ನಾಶಮಾಡಿ',
      'Use certified disease-free seeds': 'ಪ್ರಮಾಣಿತ ರೋಗ-ಮುಕ್ತ ಬೀಜಗಳನ್ನು ಬಳಸಿ',
      'Adjust planting time to avoid peak pest periods':
          'ಗರಿಷ್ಠ ಕೀಟ ಅವಧಿಗಳನ್ನು ತಪ್ಪಿಸಲು ನೆಡುವ ಸಮಯವನ್ನು ಸರಿಹೊಂದಿಸಿ',
      'Best for: Prevention and long-term management':
          'ಉತ್ತಮ: ತಡೆಗಟ್ಟುವಿಕೆ ಮತ್ತು ದೀರ್ಘಾವಧಿ ನಿರ್ವಹಣೆ',
      'Release natural predators (ladybugs, parasitic wasps)':
          'ನೈಸರ್ಗಿಕ ಪರಭಕ್ಷಕಗಳನ್ನು ಬಿಡುಗಡೆ ಮಾಡಿ (ಲೇಡಿಬಗ್‌ಗಳು, ಪರಾವಲಂಬಿ ಕಣಜಗಳು)',
      'Use Bacillus thuringiensis (Bt) for caterpillars':
          'ಕ್ಯಾಟರ್‌ಪಿಲ್ಲರ್‌ಗಳಿಗೆ ಬ್ಯಾಸಿಲಸ್ ತುರಿಂಗಿಯೆನ್ಸಿಸ್ (Bt) ಬಳಸಿ',
      'Apply Trichoderma for soil-borne diseases':
          'ಮಣ್ಣಿನಿಂದ ಹರಡುವ ರೋಗಗಳಿಗೆ ಟ್ರೈಕೋಡರ್ಮಾವನ್ನು ಅನ್ವಯಿಸಿ',
      'Introduce beneficial nematodes': 'ಲಾಭದಾಯಕ ನೆಮಟೋಡ್‌ಗಳನ್ನು ಪರಿಚಯಿಸಿ',
      'Use neem-based products': 'ಬೇವಿನ-ಆಧಾರಿತ ಉತ್ಪನ್ನಗಳನ್ನು ಬಳಸಿ',
      'Apply bio-pesticides from agricultural stores':
          'ಕೃಷಿ ಅಂಗಡಿಗಳಿಂದ ಜೈವಿಕ ಕೀಟನಾಶಕಗಳನ್ನು ಅನ್ವಯಿಸಿ',
      'Best for: Organic farming and early-stage infestations':
          'ಉತ್ತಮ: ಸಾವಯವ ಕೃಷಿ ಮತ್ತು ಆರಂಭಿಕ ಹಂತದ ಸೋಂಕುಗಳು',
      'Chemical Control': 'ರಾಸಾಯನಿಕ ನಿಯಂತ್ರಣ',
      'Use only when pest population exceeds economic threshold':
          'ಕೀಟ ಜನಸಂಖ್ಯೆಯು ಆರ್ಥಿಕ ಮಿತಿಯನ್ನು ಮೀರಿದಾಗ ಮಾತ್ರ ಬಳಸಿ',
      'Follow recommended dosage strictly':
          'ಶಿಫಾರಸು ಮಾಡಿದ ಮಾತ್ರೆಯನ್ನು ಕಟ್ಟುನಿಟ್ಟಾಗಿ ಅನುಸರಿಸಿ',
      'Rotate different chemical groups to avoid resistance':
          'ಪ್ರತಿರೋಧವನ್ನು ತಪ್ಪಿಸಲು ವಿವಿಧ ರಾಸಾಯನಿಕ ಗುಂಪುಗಳನ್ನು ತಿರುಗಿಸಿ',
      'Observe Pre-Harvest Interval (PHI) period':
          'ಪೂರ್ವ-ಕೊಯ್ಲು ಮಧ್ಯಂತರ (PHI) ಅವಧಿಯನ್ನು ಗಮನಿಸಿ',
      'Wear protective equipment during application':
          'ಅನ್ವಯಿಸುವ ಸಮಯದಲ್ಲಿ ರಕ್ಷಣಾತ್ಮಕ ಸಾಧನಗಳನ್ನು ಧರಿಸಿ',
      'Best for: Severe infestations requiring quick action':
          'ಉತ್ತಮ: ತ್ವರಿತ ಕ್ರಮದ ಅಗತ್ಯವಿರುವ ತೀವ್ರ ಸೋಂಕುಗಳು',
      'Always consult agricultural expert before chemical use':
          'ರಾಸಾಯನಿಕ ಬಳಕೆಯ ಮೊದಲು ಯಾವಾಗಲೂ ಕೃಷಿ ತಜ್ಞರನ್ನು ಸಂಪರ್ಕಿಸಿ',
      'Recommended Sequence:': 'ಶಿಫಾರಸು ಮಾಡಿದ ಅನುಕ್ರಮ:',
      'Start with cultural control methods':
          'ಸಾಂಸ್ಕೃತಿಕ ನಿಯಂತ್ರಣ ವಿಧಾನಗಳೊಂದಿಗೆ ಪ್ರಾರಂಭಿಸಿ',
      'Add biological control if needed':
          'ಅಗತ್ಯವಿದ್ದರೆ ಜೈವಿಕ ನಿಯಂತ್ರಣವನ್ನು ಸೇರಿಸಿ',
      'Use chemicals only as last resort':
          'ಕೊನೆಯ ಉಪಾಯವಾಗಿ ಮಾತ್ರ ರಾಸಾಯನಿಕಗಳನ್ನು ಬಳಸಿ',
      'Monitor effectiveness and adjust':
          'ಪರಿಣಾಮಕಾರಿತ್ವವನ್ನು ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಿ ಮತ್ತು ಸರಿಹೊಂದಿಸಿ',
      '💡 Tip: Combining methods is more effective than relying on one approach':
          '💡 ಸಲಹೆ: ಒಂದು ವಿಧಾನವನ್ನು ಅವಲಂಬಿಸುವುದಕ್ಕಿಂತ ವಿಧಾನಗಳನ್ನು ಸಂಯೋಜಿಸುವುದು ಹೆಚ್ಚು ಪರಿಣಾಮಕಾರಿ',
      'Wear protective gear (mask, gloves, long sleeves)':
          'ರಕ್ಷಣಾತ್ಮಕ ಗೇರ್ ಧರಿಸಿ (ಮುಖವಾಡ, ಕೈಗವಸುಗಳು, ಉದ್ದನೆಯ ತೋಳುಗಳು)',
      'Never eat, drink, or smoke during application':
          'ಅನ್ವಯಿಸುವ ಸಮಯದಲ್ಲಿ ಎಂದಿಗೂ ತಿನ್ನಬೇಡಿ, ಕುಡಿಯಬೇಡಿ ಅಥವಾ ಧೂಮಪಾನ ಮಾಡಬೇಡಿ',
      'Store pesticides safely away from children and animals':
          'ಮಕ್ಕಳು ಮತ್ತು ಪ್ರಾಣಿಗಳಿಂದ ದೂರವಿಡಲು ಕೀಟನಾಶಕಗಳನ್ನು ಸುರಕ್ಷಿತವಾಗಿ ಸಂಗ್ರಹಿಸಿ',
      'Dispose of empty containers properly':
          'ಖಾಲಿ ಕಂಟೇನರ್‌ಗಳನ್ನು ಸರಿಯಾಗಿ ವಿಲೇವಾರಿ ಮಾಡಿ',
      'Follow label instructions exactly':
          'ಲೇಬಲ್ ಸೂಚನೆಗಳನ್ನು ನಿಖರವಾಗಿ ಅನುಸರಿಸಿ',
      'Observe re-entry intervals after spraying':
          'ಸಿಂಪಡಿಸಿದ ನಂತರ ಮರು-ಪ್ರವೇಶ ಮಧ್ಯಂತರಗಳನ್ನು ಗಮನಿಸಿ',
      'Wash hands and clothes thoroughly after use':
          'ಬಳಕೆಯ ನಂತರ ಕೈಗಳು ಮತ್ತು ಬಟ್ಟೆಗಳನ್ನು ಚೆನ್ನಾಗಿ ತೊಳೆಯಿರಿ',
      'Prevention & Best Practices': 'ತಡೆಗಟ್ಟುವಿಕೆ ಮತ್ತು ಉತ್ತಮ ಅಭ್ಯಾಸಗಳು',
      'Proactive measures to keep your crops healthy':
          'ನಿಮ್ಮ ಬೆಳೆಗಳನ್ನು ಆರೋಗ್ಯವಾಗಿಡಲು ಪೂರ್ವಭಾವಿ ಕ್ರಮಗಳು',
      'Monitor crops regularly for early pest detection':
          'ಆರಂಭಿಕ ಕೀಟ ಪತ್ತೆಗಾಗಿ ಬೆಳೆಗಳನ್ನು ನಿಯಮಿತವಾಗಿ ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಿ',
      'Use biological control methods when possible':
          'ಸಾಧ್ಯವಾದಾಗ ಜೈವಿಕ ನಿಯಂತ್ರಣ ವಿಧಾನಗಳನ್ನು ಬಳಸಿ',
      'Rotate crops to break pest cycles':
          'ಕೀಟ ಚಕ್ರಗಳನ್ನು ಮುರಿಯಲು ಬೆಳೆಗಳನ್ನು ತಿರುಗಿಸಿ',
      'Maintain field hygiene and remove crop residues':
          'ಹೊಲದ ನೈರ್ಮಲ್ಯವನ್ನು ನಿರ್ವಹಿಸಿ ಮತ್ತು ಬೆಳೆ ಉಳಿಕೆಗಳನ್ನು ತೆಗೆದುಹಾಕಿ',
      'Use resistant crop varieties': 'ಪ್ರತಿರೋಧಕ ಬೆಳೆ ಪ್ರಭೇದಗಳನ್ನು ಬಳಸಿ',
      'Weather-Based Precautions': 'ಹವಾಮಾನ-ಆಧಾರಿತ ಮುನ್ನೆಚ್ಚರಿಕೆಗಳು',
      'High humidity increases fungal disease risk':
          'ಹೆಚ್ಚಿನ ತೇವಾಂಶವು ಶಿಲೀಂಧ್ರ ರೋಗ ಅಪಾಯವನ್ನು ಹೆಚ್ಚಿಸುತ್ತದೆ',
      'Warm temperatures favor pest reproduction':
          'ಬೆಚ್ಚಗಿನ ತಾಪಮಾನವು ಕೀಟ ಸಂತಾನೋತ್ಪತ್ತಿಗೆ ಅನುಕೂಲಕರ',
      'Avoid irrigation before rain to reduce moisture':
          'ತೇವಾಂಶವನ್ನು ಕಡಿಮೆ ಮಾಡಲು ಮಳೆಯ ಮೊದಲು ನೀರಾವರಿ ತಪ್ಪಿಸಿ',
      'Check weather forecasts before spraying':
          'ಸಿಂಪಡಿಸುವ ಮೊದಲು ಹವಾಮಾನ ಮುನ್ಸೂಚನೆಗಳನ್ನು ಪರಿಶೀಲಿಸಿ',
      'Increase vigilance during favorable pest conditions':
          'ಅನುಕೂಲಕರ ಕೀಟ ಪರಿಸ್ಥಿತಿಗಳ ಸಮಯದಲ್ಲಿ ಜಾಗರೂಕತೆಯನ್ನು ಹೆಚ್ಚಿಸಿ',
      'Scout fields at least twice per week':
          'ವಾರಕ್ಕೆ ಕನಿಷ್ಠ ಎರಡು ಬಾರಿ ಹೊಲಗಳನ್ನು ಪರಿಶೀಲಿಸಿ',
      'Check different areas, not just field edges':
          'ಕೇವಲ ಹೊಲದ ಅಂಚುಗಳು ಅಲ್ಲ, ವಿವಿಧ ಪ್ರದೇಶಗಳನ್ನು ಪರಿಶೀಲಿಸಿ',
      'Look for early symptoms and pest egg masses':
          'ಆರಂಭಿಕ ಲಕ್ಷಣಗಳು ಮತ್ತು ಕೀಟ ಮೊಟ್ಟೆ ಸಮೂಹಗಳನ್ನು ನೋಡಿ',
      'Use pheromone traps for monitoring':
          'ಮೇಲ್ವಿಚಾರಣೆಗಾಗಿ ಫೆರೋಮೋನ್ ಬಲೆಗಳನ್ನು ಬಳಸಿ',
      'Keep detailed records with photos':
          'ಫೋಟೋಗಳೊಂದಿಗೆ ವಿವರವಾದ ದಾಖಲೆಗಳನ್ನು ಇರಿಸಿ',
      'Identify the pest/disease accurately before treatment':
          'ಚಿಕಿತ್ಸೆಯ ಮೊದಲು ಕೀಟ/ರೋಗವನ್ನು ನಿಖರವಾಗಿ ಗುರುತಿಸಿ',
      'Use recommended pesticide doses only':
          'ಶಿಫಾರಸು ಮಾಡಿದ ಕೀಟನಾಶಕ ಪ್ರಮಾಣಗಳನ್ನು ಮಾತ್ರ ಬಳಸಿ',
      'Follow safety precautions and PHI periods':
          'ಸುರಕ್ಷತಾ ಮುನ್ನೆಚ್ಚರಿಕೆಗಳು ಮತ್ತು PHI ಅವಧಿಗಳನ್ನು ಅನುಸರಿಸಿ',
      'Prefer organic options when infestation is low':
          'ಸೋಂಕು ಕಡಿಮೆಯಿರುವಾಗ ಸಾವಯವ ಆಯ್ಕೆಗಳಿಗೆ ಆದ್ಯತೆ ನೀಡಿ',
      'Monitor treatment effectiveness':
          'ಚಿಕಿತ್ಸಾ ಪರಿಣಾಮಕಾರಿತ್ವವನ್ನು ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಿ',
      'Seasonal Pest Calendar': 'ಋತುವಿನ ಕೀಟ ಕ್ಯಾಲೆಂಡರ್',
      'Monsoon (Jun-Sep)': 'ಮಾನ್ಸೂನ್ (ಜೂನ್-ಸೆಪ್ಟೆಂಬರ್)',
      'High risk Fungal diseases, stem borers, leaf folders':
          'ಹೆಚ್ಚಿನ ಅಪಾಯ ಶಿಲೀಂಧ್ರ ರೋಗಗಳು, ಕಾಂಡ ಕೊರೆಯುವವು, ಎಲೆ ಮಡಿಸುವವು',
      'Winter (Oct-Feb)': 'ಚಳಿಗಾಲ (ಅಕ್ಟೋಬರ್-ಫೆಬ್ರವರಿ)',
      'Monitor Aphids, mites, bacterial diseases':
          'ಎಫಿಡ್‌ಗಳು, ಹುಳಗಳು, ಬ್ಯಾಕ್ಟೀರಿಯಾದ ರೋಗಗಳನ್ನು ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಿ',
      'Summer (Mar-May)': 'ಬೇಸಿಗೆ (ಮಾರ್ಚ್-ಮೇ)',
      'Watch for Thrips, whiteflies, viral diseases':
          'ಥ್ರಿಪ್ಸ್, ಬಿಳಿ ನೊಣಗಳು, ವೈರಲ್ ರೋಗಗಳಿಗಾಗಿ ವೀಕ್ಷಿಸಿ',
      'Visual inspection required for accurate identification.':
          'ನಿಖರ ಗುರುತಿಸುವಿಕೆಗೆ ದೃಶ್ಯ ತಪಾಸಣೆ ಅಗತ್ಯವಿದೆ.',
      'Monitor for abnormal plant behavior.':
          'ಅಸಾಮಾನ್ಯ ಸಸ್ಯ ನಡವಳಿಕೆಯನ್ನು ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಿ.',
      'Monitor throughout growing season.':
          'ಬೆಳೆಯುತ್ತಿರುವ ಋತುವಿನ ಉದ್ದಕ್ಕೂ ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಿ.',
      'Consult local agricultural expert for threshold levels.':
          'ಮಿತಿ ಮಟ್ಟಗಳಿಗಾಗಿ ಸ್ಥಳೀಯ ಕೃಷಿ ತಜ್ಞರನ್ನು ಸಂಪರ್ಕಿಸಿ.',
      'High risk conditions detected. Immediate monitoring recommended.':
          'ಹೆಚ್ಚಿನ ಅಪಾಯದ ಪರಿಸ್ಥಿತಿಗಳು ಪತ್ತೆಯಾಗಿವೆ. ತಕ್ಷಣದ ಮೇಲ್ವಿಚಾರಣೆಯನ್ನು ಶಿಫಾರಸು ಮಾಡಲಾಗಿದೆ.',
      'Moderate risk. Regular field scouting advised.':
          'ಮಧ್ಯಮ ಅಪಾಯ. ನಿಯಮಿತ ಹೊಲ ಪರಿಶೀಲನೆ ಸೂಚಿಸಲಾಗಿದೆ.',
      'Low risk. Continue routine monitoring.':
          'ಕಡಿಮೆ ಅಪಾಯ. ನಿಯಮಿತ ಮೇಲ್ವಿಚಾರಣೆಯನ್ನು ಮುಂದುವರಿಸಿ.',
      'Weather Data Loading': 'ಹವಾಮಾನ ಡೇಟಾ ಲೋಡ್ ಆಗುತ್ತಿದೆ',
      'Fetching weather information for your location...':
          'ನಿಮ್ಮ ಸ್ಥಳಕ್ಕಾಗಿ ಹವಾಮಾನ ಮಾಹಿತಿಯನ್ನು ಪಡೆಯುತ್ತಿದೆ...',
      'High Humidity Alert': 'ಹೆಚ್ಚಿನ ತೇವಾಂಶ ಎಚ್ಚರಿಕೆ',
      'Humidity above 85%. Increased risk of fungal diseases like blast and sheath blight.':
          '85% ಕ್ಕಿಂತ ಹೆಚ್ಚಿನ ತೇವಾಂಶ. ಬ್ಲಾಸ್ಟ್ ಮತ್ತು ಶೀಥ್ ಬ್ಲೈಟ್‌ನಂತಹ ಶಿಲೀಂಧ್ರ ರೋಗಗಳ ಹೆಚ್ಚಿನ ಅಪಾಯ.',
      'Heavy Rain Expected': 'ಭಾರಿ ಮಳೆಯ ನಿರೀಕ್ಷೆ',
      'Significant rainfall expected in next 24 hours. Delay pesticide application.':
          'ಮುಂದಿನ 24 ಗಂಟೆಗಳಲ್ಲಿ ಗಮನಾರ್ಹ ಮಳೆಯ ನಿರೀಕ್ಷೆ. ಕೀಟನಾಶಕ ಅನ್ವಯವನ್ನು ವಿಳಂಬಗೊಳಿಸಿ.',
      'High Temperature': 'ಹೆಚ್ಚಿನ ತಾಪಮಾನ',
      'Temperature above 35°C. Thrips and mites activity may increase.':
          '35°C ಗಿಂತ ಹೆಚ್ಚಿನ ತಾಪಮಾನ. ಥ್ರಿಪ್ಸ್ ಮತ್ತು ಹುಳಗಳ ಚಟುವಟಿಕೆ ಹೆಚ್ಚಾಗಬಹುದು.',
      'Windy Conditions': 'ಗಾಳಿಯ ಪರಿಸ್ಥಿತಿಗಳು',
      'High wind speed. Not ideal for pesticide spraying.':
          'ಹೆಚ್ಚಿನ ಗಾಳಿಯ ವೇಗ. ಕೀಟನಾಶಕ ಸಿಂಪಡಿಸಲು ಸೂಕ್ತವಲ್ಲ.',
      'Favorable Conditions': 'ಅನುಕೂಲಕರ ಪರಿಸ್ಥಿತಿಗಳು',
      'Weather conditions are currently favorable for crop health.':
          'ಹವಾಮಾನ ಪರಿಸ್ಥಿತಿಗಳು ಪ್ರಸ್ತುತ ಬೆಳೆ ಆರೋಗ್ಯಕ್ಕೆ ಅನುಕೂಲಕರವಾಗಿವೆ.',
      'Identification': 'ಗುರುತಿಸುವಿಕೆ',
      'Symptoms & Damage': 'ಲಕ್ಷಣಗಳು ಮತ್ತು ಹಾನಿ',
      'Peak Season': 'ಗರಿಷ್ಠ ಋತು',
      'Economic Threshold': 'ಆರ್ಥಿಕ ಮಿತಿ',

      // AgroAI Info Screen
      'About AgroAI': 'AgroAI ಬಗ್ಗೆ',
      'Voice Settings': 'ಧ್ವನಿ ಸೆಟ್ಟಿಂಗ್‌ಗಳು',
      'AgroAI Pro helps you make better farming decisions with these powerful features:':
          'AgroAI Pro ಈ ಶಕ್ತಿಶಾಲಿ ವೈಶಿಷ್ಟ್ಯಗಳೊಂದಿಗೆ ಉತ್ತಮ ಕೃಷಿ ನಿರ್ಧಾರಗಳನ್ನು ತೆಗೆದುಕೊಳ್ಳಲು ನಿಮಗೆ ಸಹಾಯ ಮಾಡುತ್ತದೆ:',
      'Skip Introduction': 'ಪರಿಚಯ ಬಿಟ್ಟುಬಿಡಿ',
      'Powered by Google Gemini AI': 'Google Gemini AI ಮೂಲಕ ನಿರ್ವಹಿಸಲ್ಪಡುತ್ತದೆ',
      'Advanced AI technology to support farmers':
          'ರೈತರನ್ನು ಬೆಂಬಲಿಸಲು ಸುಧಾರಿತ AI ತಂತ್ರಜ್ಞಾನ',
      'Smart Crop Advisory': 'ಸ್ಮಾರ್ಟ್ ಬೆಳೆ ಸಲಹೆ',
      'Disease Detection': 'ರೋಗ ಪತ್ತೆ',
      'Finance & Insurance': 'ಹಣಕಾಸು ಮತ್ತು ವಿಮೆ',
      'Agricultural Marketplace': 'ಕೃಷಿ ಮಾರುಕಟ್ಟೆ',
      'AI-powered recommendations for your crops':
          'ನಿಮ್ಮ ಬೆಳೆಗಳಿಗಾಗಿ AI-ಚಾಲಿತ ಶಿಫಾರಸುಗಳು',
      'Ask questions and get instant answers':
          'ಪ್ರಶ್ನೆಗಳನ್ನು ಕೇಳಿ ಮತ್ತು ತ್ವರಿತ ಉತ್ತರಗಳನ್ನು ಪಡೆಯಿರಿ',
      'Identify crop diseases from photos': 'ಫೋಟೋಗಳಿಂದ ಬೆಳೆ ರೋಗಗಳನ್ನು ಗುರುತಿಸಿ',
      'Real-time weather forecasts': 'ನೈಜ-ಸಮಯದ ಹವಾಮಾನ ಮುನ್ಸೂಚನೆಗಳು',
      'Live agricultural market rates': 'ನೇರ ಕೃಷಿ ಮಾರುಕಟ್ಟೆ ದರಗಳು',
      'Loan and insurance information': 'ಸಾಲ ಮತ್ತು ವಿಮಾ ಮಾಹಿತಿ',
      'Access to farmer welfare programs': 'ರೈತ ಕಲ್ಯಾಣ ಕಾರ್ಯಕ್ರಮಗಳಿಗೆ ಪ್ರವೇಶ',
      'Buy seeds, fertilizers, and equipment':
          'ಬೀಜಗಳು, ರಸಗೊಬ್ಬರಗಳು ಮತ್ತು ಉಪಕರಣಗಳನ್ನು ಖರೀದಿಸಿ',
      'Choose Your Voice Assistant': 'ನಿಮ್ಮ ಧ್ವನಿ ಸಹಾಯಕವನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'Select a voice for your AI assistant:':
          'ನಿಮ್ಮ AI ಸಹಾಯಕಕ್ಕಾಗಿ ಧ್ವನಿಯನ್ನು ಆಯ್ಕೆಮಾಡಿ:',
      'Female Voices': 'ಮಹಿಳಾ ಧ್ವನಿಗಳು',
      'Male Voices': 'ಪುರುಷ ಧ್ವನಿಗಳು',
      'Debug Voices': 'ಡಿಬಗ್ ಧ್ವನಿಗಳು',
      'Available Voices on Device': 'ಸಾಧನದಲ್ಲಿ ಲಭ್ಯವಿರುವ ಧ್ವನಿಗಳು',
      'No voices found on this device': 'ಈ ಸಾಧನದಲ್ಲಿ ಯಾವುದೇ ಧ್ವನಿಗಳು ಸಿಗಲಿಲ್ಲ',
      'Sophia': 'ಸೋಫಿಯಾ',
      'Elegant and natural voice ⭐ (Recommended)':
          'ಸುಂದರ ಮತ್ತು ನೈಸರ್ಗಿಕ ಧ್ವನಿ ⭐ (ಶಿಫಾರಸುಮಾಡಲಾಗಿದೆ)',
      'Sarah': 'ಸಾರಾ',
      'Warm and friendly voice': 'ಬೆಚ್ಚಗಿನ ಮತ್ತು ಸ್ನೇಹಪರ ಧ್ವನಿ',
      'Alexander': 'ಅಲೆಕ್ಸಾಂಡರ್',
      'Natural and mature male ⭐ (Recommended)':
          'ನೈಸರ್ಗಿಕ ಮತ್ತು ಪ್ರೌಢ ಪುರುಷ ⭐ (ಶಿಫಾರಸುಮಾಡಲಾಗಿದೆ)',
      'David': 'ಡೇವಿಡ್',
      'Deep bass and authoritative 🎙️': 'ಆಳವಾದ ಬಾಸ್ ಮತ್ತು ಅಧಿಕೃತ 🎙️',
      'Voice changed to': 'ಧ್ವನಿ ಬದಲಾಯಿಸಲಾಗಿದೆ',
      '(Neural2 Premium)': '(ನ್ಯೂರಲ್2 ಪ್ರೀಮಿಯಂ)',
      '- Listen to the full test': '- ಸಂಪೂರ್ಣ ಪರೀಕ್ಷೆಯನ್ನು ಕೇಳಿ',
      'Error changing voice:': 'ಧ್ವನಿ ಬದಲಾಯಿಸುವಲ್ಲಿ ದೋಷ:',
      'Error loading voices:': 'ಧ್ವನಿಗಳನ್ನು ಲೋಡ್ ಮಾಡುವಲ್ಲಿ ದೋಷ:',
      'Hello farmer! I am': 'ನಮಸ್ಕಾರ ರೈತ! ನಾನು',
      ', your AgroAI Pro assistant with a deep and clear male voice. I am here to help you with all your farming needs, from crop advisory to weather forecasting, disease detection to market prices. My voice is designed to be natural and easy to understand. You can ask me any question about farming, and I will provide detailed answers. Let me know if you need any assistance with your agricultural activities.':
          ', ನಿಮ್ಮ AgroAI Pro ಸಹಾಯಕ ಆಳವಾದ ಮತ್ತು ಸ್ಪಷ್ಟವಾದ ಪುರುಷ ಧ್ವನಿಯೊಂದಿಗೆ. ನಾನು ನಿಮ್ಮ ಎಲ್ಲಾ ಕೃಷಿ ಅಗತ್ಯಗಳಲ್ಲಿ ನಿಮಗೆ ಸಹಾಯ ಮಾಡಲು ಇಲ್ಲಿದ್ದೇನೆ, ಬೆಳೆ ಸಲಹೆಯಿಂದ ಹವಾಮಾನ ಮುನ್ಸೂಚನೆ, ರೋಗ ಪತ್ತೆಯಿಂದ ಮಾರುಕಟ್ಟೆ ಬೆಲೆಗಳವರೆಗೆ. ನನ್ನ ಧ್ವನಿ ನೈಸರ್ಗಿಕ ಮತ್ತು ಅರ್ಥಮಾಡಿಕೊಳ್ಳಲು ಸುಲಭವಾಗಿ ವಿನ್ಯಾಸಗೊಳಿಸಲಾಗಿದೆ. ನೀವು ಕೃಷಿಯ ಬಗ್ಗೆ ಯಾವುದೇ ಪ್ರಶ್ನೆಯನ್ನು ನನ್ನನ್ನು ಕೇಳಬಹುದು, ಮತ್ತು ನಾನು ವಿವರವಾದ ಉತ್ತರಗಳನ್ನು ನೀಡುತ್ತೇನೆ. ನಿಮ್ಮ ಕೃಷಿ ಚಟುವಟಿಕೆಗಳಲ್ಲಿ ನಿಮಗೆ ಯಾವುದೇ ಸಹಾಯ ಬೇಕಾದರೆ ನನಗೆ ತಿಳಿಸಿ.',
      'Hello! I am': 'ನಮಸ್ಕಾರ! ನಾನು',
      ', your friendly AgroAI Pro assistant. I have a warm and natural voice to help you with all your farming needs. Whether you need crop advice, weather updates, disease detection, or market information, I am here to assist you. My voice is clear and easy to understand, making it perfect for getting quick farming information. Feel free to ask me anything about agriculture!':
          ', ನಿಮ್ಮ ಸ್ನೇಹಪರ AgroAI Pro ಸಹಾಯಕ. ನಿಮ್ಮ ಎಲ್ಲಾ ಕೃಷಿ ಅಗತ್ಯಗಳಲ್ಲಿ ನಿಮಗೆ ಸಹಾಯ ಮಾಡಲು ನನ್ನ ಬಳಿ ಬೆಚ್ಚಗಿನ ಮತ್ತು ನೈಸರ್ಗಿಕ ಧ್ವನಿ ಇದೆ. ನಿಮಗೆ ಬೆಳೆ ಸಲಹೆ, ಹವಾಮಾನ ನವೀಕರಣಗಳು, ರೋಗ ಪತ್ತೆ ಅಥವಾ ಮಾರುಕಟ್ಟೆ ಮಾಹಿತಿ ಬೇಕಾದರೂ, ನಾನು ನಿಮಗೆ ಸಹಾಯ ಮಾಡಲು ಇಲ್ಲಿದ್ದೇನೆ. ನನ್ನ ಧ್ವನಿ ಸ್ಪಷ್ಟ ಮತ್ತು ಅರ್ಥಮಾಡಿಕೊಳ್ಳಲು ಸುಲಭ, ಇದು ತ್ವರಿತ ಕೃಷಿ ಮಾಹಿತಿ ಪಡೆಯಲು ಪರಿಪೂರ್ಣವಾಗಿದೆ. ಕೃಷಿಯ ಬಗ್ಗೆ ನನ್ನನ್ನು ಏನು ಬೇಕಾದರೂ ಕೇಳಲು ಮುಕ್ತವಾಗಿರಿ!',

      // Field Profit Estimator Screen - Additional
      '1. Select your crop and enter field area\n\n2. Enter expected yield and selling price\n\n3. Review pre-filled average costs or customize them\n\n4. View profit analysis and recommendations\n\n💡 All costs are per acre. Total costs are calculated automatically.':
          '1. ನಿಮ್ಮ ಬೆಳೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ ಮತ್ತು ಹೊಲದ ವಿಸ್ತೀರ್ಣವನ್ನು ನಮೂದಿಸಿ\n\n2. ನಿರೀಕ್ಷಿತ ಇಳುವರಿ ಮತ್ತು ಮಾರಾಟ ಬೆಲೆಯನ್ನು ನಮೂದಿಸಿ\n\n3. ಪೂರ್ವ-ತುಂಬಿದ ಸರಾಸರಿ ವೆಚ್ಚಗಳನ್ನು ಪರಿಶೀಲಿಸಿ ಅಥವಾ ಅವುಗಳನ್ನು ಅನುಕೂಲಿಸಿ\n\n4. ಲಾಭದ ವಿಶ್ಲೇಷಣೆ ಮತ್ತು ಶಿಫಾರಸುಗಳನ್ನು ವೀಕ್ಷಿಸಿ\n\n💡 ಎಲ್ಲಾ ವೆಚ್ಚಗಳು ಪ್ರತಿ ಎಕರೆಗೆ ಇರುತ್ತವೆ. ಒಟ್ಟು ವೆಚ್ಚಗಳನ್ನು ಸ್ವಯಂಚಾಲಿತವಾಗಿ ಲೆಕ್ಕಹಾಕಲಾಗುತ್ತದೆ.',
      '⚠️ Your estimated costs exceed revenue. Consider reducing costs or improving yield.':
          '⚠️ ನಿಮ್ಮ ಅಂದಾಜು ವೆಚ್ಚಗಳು ಆದಾಯವನ್ನು ಮೀರುತ್ತವೆ. ವೆಚ್ಚವನ್ನು ಕಡಿಮೆ ಮಾಡುವುದು ಅಥವಾ ಇಳುವರಿಯನ್ನು ಸುಧಾರಿಸುವುದನ್ನು ಪರಿಗಣಿಸಿ.',
      'Year-round': 'ವರ್ಷ ಪೂರ್ತಿ',
      'Melon': 'ಖರಬೂಜ',
      'Muskmelon': 'ಖರಬೂಜ',
      'Dragon Fruit': 'ಡ್ರಾಗನ್ ಫ್ರೂಟ್',
      'Currant': 'ಕರಂಟ್',
      'Cherry': 'ಚೆರ್ರಿ',
      'Apricot': 'ಅಪ್ರಿಕಾಟ್',
      'Sapota': 'ಸಪೋಟ',
      'Custard Apple': 'ಸೀತಾಫಲ',
      'Jackfruit': 'ಹಲಸು',
      'Litchi': 'ಲಿಚಿ',
      'Bottle Gourd': 'ಸೋರೆಕಾಯಿ',
      'Bitter Gourd': 'ಹಾಗಲಕಾಯಿ',
      'Ridge Gourd': 'ಹೀರೆಕಾಯಿ',
      'Zucchini': 'ತೋರೆಕಾಯಿ',
      'Green Chilli': 'ಹಸಿ ಮೆಣಸಿನಕಾಯಿ',
      'Capsicum': 'ಬೆಲ್ ಪೆಪ್ಪರ್',
      'Sugar Beet': 'ಸಕ್ಕರೆ ಬೀಟ್',
      'Ratoon Sugarcane': 'ಪೇಡಿ ಕಬ್ಬು',
      'Peanut (Groundnut)': 'ಕಡಲೆಕಾಯಿ',
      'Pistachio': 'ಪಿಸ್ತಾ',
      'Olive': 'ಆಲಿವ್',
      'Dry Chilli': 'ಒಣ ಮೆಣಸಿನಕಾಯಿ',
      'Paddy': 'ಧಾನ್ಯ',
      'Sorghum': 'ಜೋಳ',
      'Sweet Potato': 'ಸಿಹಿ ಆಲೂಗಡ್ಡೆ',
      'Pea': 'ಬಟಾಣಿ',
      'Green Pea': 'ಹಸಿರು ಬಟಾಣಿ',
      'Red Gram': 'ಕೆಂಪು ತೊಗರಿ',
      'Bengal Gram': 'ಬೆಂಗಾಳ ಕಡಲೆ',
      'Chickpea & Gram': 'ಕಡಲೆ ಮತ್ತು ದಾಲ್',
      'Beans': 'ಅವರೆಕಾಳು',
      'Peas': 'ಬಟಾಣಿ',
      'Beetroot': 'ಬೀಟ್ರೂಟ್',
      'Jute': 'ಸೆಣಬು',
      'Rubber': 'ರಬ್ಬರ್',
      'Arecanut': 'ಅಡಿಕೆ',
      'Black Pepper': 'ಕರಿಮೆಣಸು',
      'Cardamom': 'ಏಲಕ್ಕಿ',
      'Coriander Seed': 'ಕೊತ್ತಂಬರಿ ಬೀಜ',
      'Fennel': 'ಸೋಂಪು',
      'Fenugreek Seed': 'ಮೆಂತ್ಯ ಬೀಜ',
      'Ajwain': 'ಓಮ',
      'Safflower': 'ಕುಸುಬೆ',
      'Linseed': 'ಅಗಸೆ',
      'Niger': 'ಉಚಲು',
      'Oat': 'ಓಟ್ಸ್',
      'Black Gram': 'ಉದ್ದು',
      'Green Gram': 'ಹಸಿರು ಹುರುಳಿ',
      'Lentil': 'ಮಸೂರ',
      'Napier Hybrid': 'ನೇಪಿಯರ್ ಹೈಬ್ರಿಡ್',
      'Chrysanthemum': 'ಸೇವಂತಿಗೆ',
      'Rose': 'ಗುಲಾಬಿ',
      'Marigold': 'ಚೆಂಡುಹೂ',

      // Reminders Screen
      'Reminders': 'ಜ್ಞಾಪನೆಗಳು',
      'No reminders scheduled': 'ಯಾವುದೇ ಜ್ಞಾಪನೆಗಳನ್ನು ನಿಗದಿಪಡಿಸಲಾಗಿಲ್ಲ',
      'No metadata': 'ಮೆಟಾಡೇಟಾ ಇಲ್ಲ',
      'No occurrences': 'ಯಾವುದೇ ಘಟನೆಗಳಿಲ್ಲ',
      'Reminders updated': 'ಜ್ಞಾಪನೆಗಳನ್ನು ನವೀಕರಿಸಲಾಗಿದೆ',
      'Start:': 'ಪ್ರಾರಂಭ:',
      'Pick': 'ಆಯ್ಕೆಮಾಡಿ',
      'Repeat:': 'ಪುನರಾವರ್ತಿಸಿ:',
      'Mon': 'ಸೋಮ',
      'Tue': 'ಮಂಗಳ',
      'Wed': 'ಬುಧ',
      'Thu': 'ಗುರು',
      'Fri': 'ಶುಕ್ರ',
      'Sat': 'ಶನಿ',
      'Sun': 'ರವಿ',
      'Recurrence:': 'ಪುನರಾವರ್ತನೆ:',
      'Count:': 'ಎಣಿಕೆ:',
      'Scheduled reminder': 'ನಿಗದಿತ ಜ್ಞಾಪನೆ',
      'daily': 'ದೈನಂದಿನ',
      'every2': 'ಪ್ರತಿ 2 ದಿನಗಳು',
      'weekdays': 'ವಾರದ ದಿನಗಳು',

      // Settings Screen
      'Notifications': 'ಅಧಿಸೂಚನೆಗಳು',
      'AI & Integrations': 'AI ಮತ್ತು ಏಕೀಕರಣಗಳು',
      'Application': 'ಅಪ್ಲಿಕೇಶನ್',
      'Voice assistant': 'ವಾಯ್ಸ್ ಅಸಿಸ್ಟೆಂಟ್',
      'Spoken guidance across the app':
          'ಅಪ್ಲಿಕೇಶನ್‌ನಾದ್ಯಂತ ಮಾತನಾಡುವ ಮಾರ್ಗದರ್ಶನ',
      'voice_enabled': 'ವಾಯ್ಸ್ ಅಸಿಸ್ಟೆಂಟ್ ಸಕ್ರಿಯಗೊಳಿಸಲಾಗಿದೆ',
      'voice_disabled': 'ವಾಯ್ಸ್ ಅಸಿಸ್ಟೆಂಟ್ ನಿಷ್ಕ್ರಿಯಗೊಳಿಸಲಾಗಿದೆ',
      'Select your language': 'ನಿಮ್ಮ ಭಾಷೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'App country': 'ಅಪ್ಲಿಕೇಶನ್ ದೇಶ',
      'India': 'ಭಾರತ',
      'Information about my crops': 'ನನ್ನ ಬೆಳೆಗಳ ಬಗ್ಗೆ ಮಾಹಿತಿ',
      'Popular Posts': 'ಜನಪ್ರಿಯ ಪೋಸ್ಟ್‌ಗಳು',
      'Answer to your post': 'ನಿಮ್ಮ ಪೋಸ್ಟ್‌ಗೆ ಉತ್ತರ',
      'Upvote to your post': 'ನಿಮ್ಮ ಪೋಸ್ಟ್‌ಗೆ ಅಪ್‌ವೋಟ್',
      'New Follower!': 'ಹೊಸ ಅನುಯಾಯಿ!',
      'Post from someone you follow': 'ನೀವು ಅನುಸರಿಸುವವರ ಪೋಸ್ಟ್',
      'Comment from someone you follow': 'ನೀವು ಅನುಸರಿಸುವವರ ಕಾಮೆಂಟ್',
      'Use Plant.id for photo identification':
          'ಫೋಟೋ ಗುರುತಿಸುವಿಕೆಗಾಗಿ Plant.id ಬಳಸಿ',
      'Enable iNaturalist CV upload': 'iNaturalist CV ಅಪ್‌ಲೋಡ್ ಸಕ್ರಿಯಗೊಳಿಸಿ',
      'iNaturalist OAuth Token': 'iNaturalist OAuth ಟೋಕನ್',
      'Optional. Stored locally to authorize CV uploads.':
          'ಐಚ್ಛಿಕ. CV ಅಪ್‌ಲೋಡ್‌ಗಳನ್ನು ಅಧಿಕೃತಗೊಳಿಸಲು ಸ್ಥಳೀಯವಾಗಿ ಸಂಗ್ರಹಿಸಲಾಗಿದೆ.',
      'Weather temperature units': 'ಹವಾಮಾನ ತಾಪಮಾನ ಘಟಕಗಳು',
      'Choose your preferred weather temperature unit. Current is':
          'ನಿಮ್ಮ ಆದ್ಯತೆಯ ಹವಾಮಾನ ತಾಪಮಾನ ಘಟಕವನ್ನು ಆಯ್ಕೆಮಾಡಿ. ಪ್ರಸ್ತುತ',
      'Fahrenheit': 'ಫ್ಯಾರನ್‌ಹೀಟ್',
      'No Google Analytics': 'Google Analytics ಇಲ್ಲ',
      'No Crash Reporting': 'ಕ್ರ್ಯಾಶ್ ರಿಪೋರ್ಟಿಂಗ್ ಇಲ್ಲ',

      // Quickstart Screen
      'Quickstart': 'ತ್ವರಿತ ಪ್ರಾರಂಭ',
      'Welcome to AgroAI Pro!': 'AgroAI Pro ಗೆ ಸುಸ್ವಾಗತ!',
      '• Capture crop photos to get instant AI analysis.':
          '• ತ್ವರಿತ AI ವಿಶ್ಲೇಷಣೆಯನ್ನು ಪಡೆಯಲು ಬೆಳೆ ಫೋಟೋಗಳನ್ನು ತೆಗೆಯಿರಿ.',
      '• Use Pest Forecasting to plan protection in advance.':
          '• ಮುಂಚಿತವಾಗಿ ರಕ್ಷಣೆಯನ್ನು ಯೋಜಿಸಲು ಕೀಟ ಮುನ್ಸೂಚನೆಯನ್ನು ಬಳಸಿ.',
      '• Sync when online from the Offline screen to save data.':
          '• ಡೇಟಾವನ್ನು ಉಳಿಸಲು ಆಫ್‌ಲೈನ್ ಪರದೆಯಿಂದ ಆನ್‌ಲೈನ್ ಆಗಿರುವಾಗ ಸಿಂಕ್ ಮಾಡಿ.',
      'Explore the tabs to discover more features.':
          'ಹೆಚ್ಚಿನ ವೈಶಿಷ್ಟ್ಯಗಳನ್ನು ಕಂಡುಹಿಡಿಯಲು ಟ್ಯಾಬ್‌ಗಳನ್ನು ಅನ್ವೇಷಿಸಿ.',
    },
    'te': {
      'Home': 'హోమ్',
      'Assistant': 'సహాయకుడు',
      'Market': 'మార్కెట్',
      'Analytics': 'విశ్లేషణలు',
      'Community': 'సంఘం',
      'AI Assistant': 'AI సహాయకుడు',
      'Marketplace': 'మార్కెట్',
      'Profile': 'ప్రొఫైల్',
      'Sign out': 'సైన్ అవుట్',
      'Sign out?': 'సైన్ అవుట్ చేయాలా?',
      'You will be returned to the sign-in screen.':
          'మీరు సైన్-ఇన్ స్క్రీన్‌కు తిరిగి వెళతారు.',
      'Cancel': 'రద్దు చేయండి',
      'Offline Mode': 'ఆఫ్‌లైన్ మోడ్',
      'AI Chatbot\n(Assistant)': 'AI చాట్‌బాట్\n(సహాయకుడు)',
      'AI Disease\nDetection': 'AI వ్యాధి\nగుర్తింపు',
      'Marketplace\n& Supply': 'మార్కెట్ మరియు\nసరఫరా',
      'Agri Store\n(Products)': 'వ్యవసాయ స్టోర్\n(ఉత్పత్తులు)',
      'Finance\n& Insurance': 'ఫైనాన్స్ మరియు\nఇన్సూరెన్స్',
      'Govt Schemes\n& Subsidies': 'ప్రభుత్వ పథకాలు\nమరియు సబ్సిడీలు',
      'Nearby Stores\n& Map': 'సమీప స్టోర్లు\nమరియు మ్యాప్',
      'Growth\nDashboard': 'వృద్ధి\nడాష్‌బోర్డ్',
      'Soil\nHealth & Fertility': 'నేల\nఆరోగ్యం',
      'Pest & Disease\nForecasting': 'తెగులు మరియు వ్యాధి\nఅంచనా',
      'Community\n& Q&A': 'సంఘం మరియు\nప్రశ్నోత్తరాలు',
      'Smart\nNotifications': 'స్మార్ట్\nనోటిఫికేషన్లు',
      'User Profiles\n& Farm Mgmt': 'ప్రొఫైల్ మరియు\nవ్యవసాయ నిర్వహణ',
      'Offline\nMode': 'ఆఫ్‌లైన్\nమోడ్',
      'Voice\nAssistant': 'వాయిస్\nసహాయకుడు',
      'AgroAI\nInfo': 'AgroAI\nసమాచారం',
      // Crop Advisory - Telugu
      'Crop Advisory': 'పంట సలహా',
      'Database Crops': 'డేటాబేస్ పంటలు',
      'AI Search': 'AI శోధన',
      'All Seasons': 'అన్ని కాలాలు',
      'Kharif (Monsoon Season)': 'ఖరీఫ్ (వర్షాకాలం)',
      'Rabi (Winter Season)': 'రబీ (శీతాకాలం)',
      'Zaid (Summer Season)': 'జైద్ (వేసవి కాలం)',
      'Summer': 'వేసవి',
      'Winter': 'శీతాకాలం',
      'Monsoon': 'వర్షాకాలం',
      'Search crops… (e.g., Rice, Wheat)':
          'పంటలను వెతకండి... (ఉదా., వరి, గోధుమ)',
      'Natural Farming Techniques': 'సహజ వ్యవసాయ పద్ధతులు',
      'Duration': 'వ్యవధి',
      'Water Need': 'నీటి అవసరం',
      'Difficulty': 'కష్టం',
      'View Details': 'వివరాలు చూడండి',
      'Search any crop (e.g., Sunflower, Cabbage)':
          'ఏదైనా పంటను వెతకండి (ఉదా., సూర్యకాంతి, క్యాబేజీ)',
      'Hide Crop Selector': 'పంట ఎంపికను దాచు',
      'Clear': 'క్లియర్',
      'AI Generated Crops': 'AI జనరేట్ చేసిన పంటలు',
      'Generating AI information...': 'AI సమాచారం జనరేట్ అవుతోంది...',
      'Please wait...': 'దయచేసి వేచి ఉండండి...',
      'Processing': 'ప్రాసెస్ అవుతోంది',
      'crops': 'పంటలు',
      'No crops generated yet': 'ఇంకా పంటలు జనరేట్ కాలేదు',
      'Select crops from list or search to generate AI info':
          'AI సమాచారం జనరేట్ చేయడానికి జాబితా నుండి పంటలను ఎంచుకోండి లేదా వెతకండి',
      'Tip: AI will generate comprehensive farming info':
          'చిట్కా: AI సమగ్ర వ్యవసాయ సమాచారాన్ని జనరేట్ చేస్తుంది',
      'Very High': 'చాలా ఎక్కువ',
      'High': 'ఎక్కువ',
      'Medium': 'మధ్యస్థం',
      'Low': 'తక్కువ',
      'Easy': 'సులభం',
      'Hard': 'కష్టం',
      'Fruits': 'పండ్లు',
      'Vegetables': 'కూరగాయలు',
      'Cereals': 'ధాన్యాలు',
      'Pulses': 'పప్పులు',
      'Cash Crops': 'నగదు పంటలు',
      'Spices': 'మసాలాలు',
      'Oil Seeds': 'నూనె గింజలు',
      'Plantation Crops': 'తోట పంటలు',
      'Fodder': 'మేత',
      'Flowers': 'పువ్వులు',
      'Select up to 10 crops you are interested in.':
          'మీకు ఆసక్తి ఉన్న 10 పంటలను ఎంచుకోండి.',
      // Post Crop Onboarding Screen
      'Skip': 'దాటవేయండి',
      'Next': 'తరువాత',
      'Finish': 'ముగించండి',
      'Instant Disease Detection': 'తక్షణ వ్యాధి గుర్తింపు',
      'Snap a photo to get instant AI diagnosis and advice.':
          'తక్షణ AI నిర్ధారణ మరియు సలహా కోసం ఫోటో తీయండి.',
      'Great Product Deals': 'గొప్ప ఉత్పత్తి ఒప్పందాలు',
      'Find quality inputs at the best prices near you.':
          'మీ దగ్గర ఉత్తమ ధరలలో నాణ్యమైన ఉత్పత్తులను కనుగొనండి.',
      'Supportive Farming Community': 'సహాయక వ్యవసాయ సంఘం',
      'Ask questions and learn from fellow farmers.':
          'ప్రశ్నలు అడగండి మరియు తోటి రైతుల నుండి నేర్చుకోండి.',
      'Helpful Growing Tips': 'ఉపయోగకరమైన పెంపకం చిట్కాలు',
      'Timely insights to improve yield and reduce losses.':
          'దిగుబడి మెరుగుపరచడానికి మరియు నష్టాలను తగ్గించడానికి సకాలంలో సలహాలు.',
      'Access to device location': 'పరికరం స్థానం యాక్సెస్',
      "To provide you with localized content, AgroAI Pro needs access to your device's location.":
          "మీకు స్థానిక కంటెంట్ అందించడానికి, AgroAI Pro కి మీ పరికరం స్థానం యాక్సెస్ అవసరం.",
      "To provide you with localized content, we may need your device's location.":
          "మీకు స్థానిక కంటెంట్ అందించడానికి, మాకు మీ పరికరం స్థానం అవసరం కావచ్చు.",
      'View Full Details': 'పూర్తి వివరాలు చూడండి',
      'Season': 'కాలం',
      'Generate': 'జనరేట్ చేయి',
      'Enter Crop Name': 'పంట పేరు నమోదు చేయండి',
      'e.g., Sunflower, Cabbage, Cucumber...':
          'ఉదా., సూర్యకాంతి, క్యాబేజీ, దోసకాయ...',
      'Generating crop information...': 'పంట సమాచారం జనరేట్ అవుతోంది...',
      'AI will generate comprehensive farming information including NPK requirements, growth stages, diseases, and tips.':
          'AI NPK అవసరాలు, వృద్ధి దశలు, వ్యాధులు మరియు చిట్కాలతో సహా సమగ్ర వ్యవసాయ సమాచారాన్ని జనరేట్ చేస్తుంది.',
      // Crop Detail Screen - Telugu
      'Back': 'వెనుకకు',
      'Back to Crops': 'పంటలకు తిరిగి వెళ్ళండి',
      'Expected Yield': 'అంచనా దిగుబడి',
      'Natural Farming Guide for': 'కోసం సహజ వ్యవసాయ మార్గదర్శిని',
      'Quick Actions': 'త్వరిత చర్యలు',
      'Set Planting Reminder': 'నాటే రిమైండర్ సెట్ చేయండి',
      'View scheduled reminders': 'షెడ్యూల్ చేసిన రిమైండర్‌లను వీక్షించండి',
      'Set irrigation reminders': 'నీటిపారుదల రిమైండర్‌లను సెట్ చేయండి',
      'Cancel irrigation reminders': 'నీటిపారుదల రిమైండర్‌లను రద్దు చేయండి',
      'NPK Calculator': 'NPK కాలిక్యులేటర్',
      'Connect with Farmers': 'రైతులతో కలవండి',
      'Download Guide PDF': 'గైడ్ PDF ను డౌన్‌లోడ్ చేయండి',
      'Current Season': 'ప్రస్తుత సీజన్',
      'Optimal planting time': 'అత్యుత్తమ నాటే సమయం',
      'Regional Experts': 'ప్రాంతీయ నిపుణులు',
      'Contact Expert': 'నిపుణుడిని సంప్రదించండి',
      'Coming soon': 'త్వరలో వస్తోంది',
      'Coming Soon': 'త్వరలో వస్తోంది',
      // Soil Health Screen
      'Smart Soil Analysis': 'స్మార్ట్ నేల విశ్లేషణ',
      'Soil Test History': 'నేల పరీక్ష చరిత్ర',
      'AI-Powered Soil Analysis': 'AI ఆధారిత నేల విశ్లేషణ',
      'Take a photo of your soil and get instant AI analysis':
          'మీ నేల ఫోటో తీయండి మరియు తక్షణ AI విశ్లేషణ పొందండి',
      'Soil Health Score': 'నేల ఆరోగ్య స్కోర్',
      '✅ Excellent Soil Health': '✅ అద్భుతమైన నేల ఆరోగ్యం',
      '⚠️ Needs Improvement': '⚠️ మెరుగుదల అవసరం',
      '❌ Critical Attention Required': '❌ తక్షణ శ్రద్ధ అవసరం',
      'Nitrogen (N) kg/ha': 'నైట్రోజన్ (N) కేజీ/హెక్టార్',
      'Phosphorus (P) kg/ha': 'ఫాస్ఫరస్ (P) కేజీ/హెక్టార్',
      'Potassium (K) kg/ha': 'పొటాషియం (K) కేజీ/హెక్టార్',
      'Organic Carbon %': 'సేంద్రీయ కార్బన్ %',
      'Save Lab Test Results': 'ల్యాబ్ టెస్ట్ ఫలితాలను సేవ్ చేయండి',
      'AI-Powered Fertilizer Recommendations': 'AI ఆధారిత ఎరువు సిఫారసులు',
      'Organic Fertilizers': 'సేంద్రీయ ఎరువులు',
      'Vermicompost': 'వర్మీకంపోస్ట్',
      'Neem Cake': 'వేప పిండి',
      'Farm Yard Manure': 'పొలం ఎరువు',
      'Chemical Fertilizers': 'రసాయన ఎరువులు',
      'Urea': 'యూరియా',
      'DAP': 'DAP',
      'This feature is under development': 'ఈ ఫీచర్ అభివృద్ధిలో ఉంది',
      'Stay tuned for updates': 'అప్‌డేట్‌ల కోసం వేచి ఉండండి',
      'No scheduled reminders found': 'షెడ్యూల్ చేసిన రిమైండర్‌లు కనుగొనబడలేదు',
      'Scheduled reminders': 'షెడ్యూల్ చేసిన రిమైండర్‌లు',
      'Close': 'మూసివేయండి',
      'Cancel reminders': 'రిమైండర్‌లను రద్దు చేయండి',
      'Cancelled scheduled reminders':
          'షెడ్యూల్ చేసిన రిమైండర్‌లు రద్దు చేయబడ్డాయి',
      'Failed to cancel reminders': 'రిమైండర్‌లను రద్దు చేయడం విఫలమైంది',
      'Start time': 'ప్రారంభ సమయం',
      'Pick time': 'సమయం ఎంచుకోండి',
      'Recurrence': 'పునరావృతం',
      'Daily': 'రోజువారీ',
      'Every 2 days': 'ప్రతి 2 రోజులు',
      'Weekdays': 'వారపు రోజులు',
      'Pick end date': 'ముగింపు తేదీని ఎంచుకోండి',
      'Repeat count:': 'పునరావృత సంఖ్య:',
      'Pick weekdays to include:': 'చేర్చడానికి వారపు రోజులను ఎంచుకోండి:',
      'Schedule': 'షెడ్యూల్ చేయండి',
      'Irrigation reminders scheduled':
          'నీటిపారుదల రిమైండర్‌లు షెడ్యూల్ చేయబడ్డాయి',
      'Irrigation reminders cancelled':
          'నీటిపారుదల రిమైండర్‌లు రద్దు చేయబడ్డాయి',
      'Current N (kg/ha)': 'ప్రస్తుత N (కిలో/హెక్టారు)',
      'Current P (kg/ha)': 'ప్రస్తుత P (కిలో/హెక్టారు)',
      'Current K (kg/ha)': 'ప్రస్తుత K (కిలో/హెక్టారు)',
      'Area': 'ప్రాంతం',
      'Calculate': 'లెక్కించండి',
      'Recommended additions': 'సిఫార్సు చేయబడిన జోడింపులు',
      'No NPK targets available for': 'కోసం NPK లక్ష్యాలు అందుబాటులో లేవు',
      // Crop Detail Screen (crop_detail_screen.dart) - Telugu
      'Download PDF': 'PDF డౌన్‌లోడ్ చేయండి',
      'Share': 'షేర్ చేయండి',
      'Overview': 'అవలోకనం',
      'Growth': 'పెరుగుదల',
      'Diseases': 'వ్యాధులు',
      'Tips': 'చిట్కాలు',
      'Category': 'వర్గం',
      'Water Requirement': 'నీటి అవసరం',
      'Difficulty Level': 'కష్టం స్థాయి',
      'Plant Spacing': 'మొక్క దూరం',
      'Growth Stages': 'పెరుగుదల దశలు',
      'Stage': 'దశ',
      'Timeline': 'కాలక్రమం',
      'Activities': 'కార్యకలాపాలు',
      'days': 'రోజులు',
      'NPK Fertilizer Calculator': 'NPK ఎరువుల కాలిక్యులేటర్',
      'Calculate fertilizer requirements based on your field area':
          'మీ పొలం విస్తీర్ణం ఆధారంగా ఎరువుల అవసరాలను లెక్కించండి',
      'Enter your field area to calculate precise NPK requirements':
          'ఖచ్చితమైన NPK అవసరాలను లెక్కించడానికి మీ పొలం విస్తీర్ణాన్ని నమోదు చేయండి',
      'Field Area (acres)': 'పొలం విస్తీర్ణం (ఎకరాలు)',
      'Enter area in acres': 'ఎకరాలలో విస్తీర్ణాన్ని నమోదు చేయండి',
      'acres': 'ఎకరాలు',
      'Recommended NPK Dosage': 'సిఫార్సు చేయబడిన NPK మోతాదు',
      'Nitrogen (N)': 'నత్రజని (N)',
      'Phosphorus (P)': 'భాస్వరం (P)',
      'Potassium (K)': 'పొటాషియం (K)',
      'Per acre:': 'ఎకరాకు:',
      'For your field:': 'మీ పొలం కోసం:',
      'Application Timing': 'అప్లికేషన్ సమయం',
      'Basal (at planting)': 'బేసల్ (నాటేటప్పుడు)',
      'Top dressing': 'టాప్ డ్రెస్సింగ్',
      'Organic Alternatives': 'సేంద్రీయ ప్రత్యామ్నాయాలు',
      'Common Diseases': 'సాధారణ వ్యాధులు',
      'Disease': 'వ్యాధి',
      'Symptoms': 'లక్షణాలు',
      'Treatment': 'చికిత్స',
      'Cultivation Tips': 'వ్యవసాయ చిట్కాలు',
      'PDF Generated Successfully!': 'PDF విజయవంతంగా రూపొందించబడింది!',
      'PDF saved:': 'PDF సేవ్ చేయబడింది:',
      'Open PDF': 'PDF తెరవండి',
      'SHARE': 'షేర్ చేయండి',
      'Failed to generate PDF:': 'PDF రూపొందించడంలో విఫలమైంది:',
      'Share feature coming soon!': 'షేర్ ఫీచర్ త్వరలో వస్తోంది!',
      'Generated by AgroAI Pro - Smart Farming Assistant':
          'AgroAI Pro ద్వారా రూపొందించబడింది - స్మార్ట్ ఫార్మింగ్ అసిస్టెంట్',
      'Date:': 'తేదీ:',
      // AI Disease Detection Screen - Telugu
      'AI Disease Detection': 'AI వ్యాధి గుర్తింపు',
      'AI Plant Disease Detection': 'AI మొక్క వ్యాధి గుర్తింపు',
      'Clear history': 'చరిత్రను క్లియర్ చేయండి',
      'Clear history?': 'చరిత్రను క్లియర్ చేయాలా?',
      'This will remove all recent detections on this device.':
          'ఇది ఈ పరికరంలో అన్ని ఇటీవలి గుర్తింపులను తొలగిస్తుంది.',
      'Upload Plant Image for Analysis':
          'విశ్లేషణ కోసం మొక్క చిత్రాన్ని అప్‌లోడ్ చేయండి',
      'Our AI can detect 50+ common pests and diseases with 90%+ accuracy':
          'మా AI 90%+ ఖచ్చితత్వంతో 50+ సాధారణ తెగుళ్ళు మరియు వ్యాధులను గుర్తించగలదు',
      'Take Photo': 'ఫోటో తీయండి',
      'Capture image directly with your camera for instant analysis':
          'తక్షణ విశ్లేషణ కోసం మీ కెమెరాతో నేరుగా చిత్రాన్ని క్యాప్చర్ చేయండి',
      'Upload Image': 'చిత్రాన్ని అప్‌లోడ్ చేయండి',
      'Select image from your device gallery or files':
          'మీ పరికర గ్యాలరీ లేదా ఫైల్‌ల నుండి చిత్రాన్ని ఎంచుకోండి',
      'Analyze Image': 'చిత్రాన్ని విశ్లేషించండి',
      'Try Another': 'మరొకటి ప్రయత్నించండి',
      'Try with iNaturalist': 'iNaturalist తో ప్రయత్నించండి',
      'Nearby Species (iNaturalist) — Explore recent local observations of pests and beneficial insects.':
          'సమీప జాతులు (iNaturalist) — తెగుళ్ళు మరియు ప్రయోజనకరమైన కీటకాల ఇటీవలి స్థానిక పరిశీలనలను అన్వేషించండి.',
      'Open': 'తెరవండి',
      'Recent Detections': 'ఇటీవలి గుర్తింపులు',
      'No detections yet. Analyze an image to get started.':
          'ఇంకా గుర్తింపులు లేవు. ప్రారంభించడానికి చిత్రాన్ని విశ్లేషించండి.',
      'Advanced Detection': 'అధునాతన గుర్తింపు',
      'AI identifies 50+ pests and diseases with 90%+ accuracy using deep learning':
          'AI డీప్ లెర్నింగ్ ఉపయోగించి 90%+ ఖచ్చితత్వంతో 50+ తెగుళ్ళు మరియు వ్యాధులను గుర్తిస్తుంది',
      'Organic Solutions': 'సేంద్రీయ పరిష్కారాలు',
      'Get natural, organic treatment recommendations for sustainable farming':
          'స్థిరమైన వ్యవసాయం కోసం సహజ, సేంద్రీయ చికిత్స సిఫార్సులను పొందండి',
      'Track Progress': 'పురోగతిని ట్రాక్ చేయండి',
      'Monitor treatment effectiveness and get follow-up recommendations':
          'చికిత్స ప్రభావాన్ని పర్యవేక్షించండి మరియు ఫాలో-అప్ సిఫార్సులను పొందండి',
      'Treated': 'చికిత్స పొందింది',
      'Under Treatment': 'చికిత్సలో ఉంది',
      'Detected': 'గుర్తించబడింది',
      'iNaturalist suggestions': 'iNaturalist సూచనలు',
      'No suggestions returned.': 'సూచనలు తిరిగి రాలేదు.',
      'iNaturalist CV failed:': 'iNaturalist CV విఫలమైంది:',
      'Diagnose Tips': 'నిర్ధారణ చిట్కాలు',
      'Got it': 'అర్థమైంది',
      // AI Disease Result Screen
      'Diagnosis': 'నిర్ధారణ',
      'Date': 'తేదీ',
      'Saved to your diagnoses': 'మీ నిర్ధారణలకు సేవ్ చేయబడింది',
      'Contact Support': 'మద్దతును సంప్రదించండి',
      'Save to your diagnoses': 'మీ నిర్ధారణలకు సేవ్ చేయండి',
      'Recommended by AgroAI': 'AgroAI సిఫార్సు చేసింది',
      'View All': 'అన్నీ చూడండి',
      'Based on active ingredient and availability':
          'సక్రియ పదార్ధం మరియు లభ్యత ఆధారంగా',
      'See product information on': 'ఉత్పత్తి సమాచారాన్ని చూడండి',
      'Select and apply ONLY ONE of the products to your crops.':
          'మీ పంటలకు కేవలం ఒక ఉత్పత్తిని ఎంచుకొని వర్తింపజేయండి.',
      'Product recommendations are based on the following active ingredients:':
          'ఉత్పత్తి సిఫార్సులు ఈ క్రింది సక్రియ పదార్ధాలపై ఆధారపడి ఉన్నాయి:',
      'Application instructions': 'అప్లికేషన్ సూచనలు',
      'Find out how to use your plant medicine':
          'మీ మొక్క ఔషధాన్ని ఎలా ఉపయోగించాలో తెలుసుకోండి',
      'Dosage calculator': 'డోసేజ్ కాలిక్యులేటర్',
      'Which product do you have?': 'మీ వద్ద ఏ ఉత్పత్తి ఉంది?',
      'Search product or active ingredient':
          'ఉత్పత్తి లేదా సక్రియ పదార్ధాన్ని వెతకండి',
      'Area (acres)': 'ప్రాంతం (ఎకరాలు)',
      'Application rate (ml per acre)':
          'అప్లికేషన్ రేటు (మి.లీ. ప్రతి ఎకరానికి)',
      'Dilution (ml per liter of water)':
          'పలుచబడటం (మి.లీ. ప్రతి లీటరు నీటికి)',
      'Calculate dosage': 'డోసేజ్ లెక్కించండి',
      'Get the exact dosage, dilution, application frequency, and pre-harvest interval for your plot.':
          'మీ ప్లాట్ కోసం ఖచ్చితమైన డోసేజ్, పలుచబడటం, అప్లికేషన్ ఫ్రీక్వెన్సీ మరియు పూర్వ-కోత విరామం పొందండి.',
      'Dosage for': 'కోసం డోసేజ్',
      'Recommended rate': 'సిఫార్సు రేటు',
      'ml/acre': 'మి.లీ./ఎకరా',
      'ml per liter of water': 'మి.లీ. ప్రతి లీటరు నీటికి',
      'Total product': 'మొత్తం ఉత్పత్తి',
      'Water required': 'అవసరమైన నీరు',
      'Foliar spray, every 7-10 days': 'ఆకుల స్ప్రే, ప్రతి 7-10 రోజులు',
      'PHI': 'PHI',
      'Survey': 'సర్వే',
      'Answering the following questions will help us build a better service for you. Thank you!':
          'ఈ క్రింది ప్రశ్నలకు సమాధానం ఇవ్వడం మేము మీ కోసం మెరుగైన సేవను నిర్మించడంలో సహాయపడుతుంది. ధన్యవాదాలు!',
      'How much of your crop looks damaged or has symptoms right now?':
          'మీ పంటలో ఎంత భాగం దెబ్బతిన్నట్లు కనిపిస్తోంది లేదా ఇప్పుడు లక్షణాలు ఉన్నాయి?',
      'The field looks completely healthy - no visible symptoms.':
          'పొలం పూర్తిగా ఆరోగ్యంగా కనిపిస్తోంది - కనిపించే లక్షణాలు లేవు.',
      'Only a few individual plants are affected here and there.':
          'కేవలం కొన్ని వ్యక్తిగత మొక్కలు ఇక్కడ మరియు అక్కడ ప్రభావితమయ్యాయి.',
      'Some areas of the field show symptoms (less than 50% of the field).':
          'పొలంలోని కొన్ని ప్రాంతాలు లక్షణాలను చూపిస్తాయి (పొలంలో 50% కన్నా తక్కువ).',
      'Half of the field shows symptoms - every second crop is affected.':
          'పొలంలో సగం లక్షణాలను చూపిస్తుంది - ప్రతి రెండవ పంట ప్రభావితమవుతుంది.',
      'Most of the field is affected (more than 50% of the crops)':
          'చాలా పొలం ప్రభావితమైంది (50% కంటే ఎక్కువ పంటలు)',
      'Whole field is affected (every crop has symptoms)':
          'మొత్తం పొలం ప్రభావితమైంది (ప్రతి పంటకు లక్షణాలు ఉన్నాయి)',
      'How useful did you find this diagnosis?':
          'ఈ నిర్ధారణను మీరు ఎంత ఉపయోగకరంగా కనుగొన్నారు?',
      'AI Recommendations': 'AI సిఫార్సులు',
      'Powered by Gemini AI': 'Gemini AI ద్వారా శక్తినిస్తోంది',
      'Listen to recommendations': 'సిఫార్సులను వినండి',
      'Stop reading': 'చదవడం ఆపండి',
      'Severity': 'తీవ్రత',
      'Recovery': 'పునరుద్ధరణ',
      'Estimated Harvest': 'అంచనా కోత',
      'Listen to this section': 'ఈ విభాగాన్ని వినండి',
      'Action': 'చర్య',
      'Maintain': 'నిర్వహించండి',
      'Treat': 'చికిత్స చేయండి',
      'AI-generated recommendations. Always consult local agricultural experts for critical decisions.':
          'AI-ఉత్పత్తి చేసిన సిఫార్సులు. క్లిష్టమైన నిర్ణయాల కోసం ఎల్లప్పుడూ స్థానిక వ్యవసాయ నిపుణులను సంప్రదించండి.',
      'Support Team Notified': 'మద్దతు బృందానికి తెలియజేయబడింది',
      'Our agricultural experts will review your image and contact you within 24 hours.':
          'మా వ్యవసాయ నిపుణులు మీ చిత్రాన్ని సమీక్షిస్తారు మరియు 24 గంటల్లో మిమ్మల్ని సంప్రదిస్తారు.',
      'AI Analysis Results': 'AI విశ్లేషణ ఫలితాలు',
      'Powered by': 'ద్వారా శక్తినిస్తోంది',
      'Plant': 'మొక్క',
      'Expected Recovery': 'ఆశించిన పునరుద్ధరణ',
      'Symptoms Observed': 'గమనించిన లక్షణాలు',
      'Treatment Recommendations': 'చికిత్స సిఫార్సులు',
      'Prevention Measures': 'నివారణ చర్యలు',
      'View Complete Analysis': 'పూర్తి విశ్లేషణను చూడండి',
      'AI-powered analysis. Consult agricultural experts for critical decisions.':
          'AI-శక్తితో విశ్లేషణ. క్లిష్టమైన నిర్ణయాల కోసం వ్యవసాయ నిపుణులను సంప్రదించండి.',
      'Listen': 'వినండి',
      'Mild': 'తేలికపాటి',
      'Moderate': 'మితమైన',
      'Severe': 'తీవ్రమైన',
      'by': 'ద్వారా',
      // Camera Capture Screen
      'AgroAi Pro works best with crops 😎':
          'AgroAi Pro పంటలతో ఉత్తమంగా పనిచేస్తుంది 😎',
      'Fit the crop damage\nwithin the frame':
          'ఫ్రేమ్‌లో\nపంట నష్టాన్ని అమర్చండి',
      '1. Get close to the crop and make sure to fit the crop damage within the frame.':
          '1. పంటకు దగ్గరగా వెళ్లండి మరియు ఫ్రేమ్‌లో పంట నష్టాన్ని అమర్చాలని నిర్ధారించుకోండి.',
      '2. Make sure the camera is properly focused on the crop damage.':
          '2. కెమెరా పంట నష్టంపై సరిగ్గా ఫోకస్ చేయబడిందని నిర్ధారించుకోండి.',
      "3. Make sure the crop is clearly visible and it's not too dark or bright.":
          '3. పంట స్పష్టంగా కనిపిస్తుందని మరియు అది చాలా చీకటిగా లేదా ప్రకాశవంతంగా లేదని నిర్ధారించుకోండి.',
      // Diagnosis History Screen
      'Your diagnoses': 'మీ నిర్ధారణలు',
      'Clear all': 'అన్నీ క్లియర్ చేయండి',
      'No diagnoses yet': 'ఇంకా నిర్ధారణలు లేవు',
      'Capture a crop damage photo to get started':
          'ప్రారంభించడానికి పంట నష్టం ఫోటోను తీయండి',
      // iNaturalist Map Screen
      'Map: iNaturalist Observations': 'మ్యాప్: iNaturalist పరిశీలనలు',
      'Markers are clustered by proximity. Zoom in to see individual observations.':
          'మార్కర్‌లు సమీపత్వం ఆధారంగా సమూహీకరించబడ్డాయి. వ్యక్తిగత పరిశీలనలను చూడడానికి జూమ్ ఇన్ చేయండి.',
      'observations': 'పరిశీలనలు',
      'Observation': 'పరిశీలన',
      // iNaturalist Nearby Screen
      'Nearby Species (iNaturalist)': 'సమీప జాతులు (iNaturalist)',
      'Pests only': 'కేవలం తెగుళ్ళు',
      'Radius': 'వ్యాసార్ధం',
      'Show on Map': 'మ్యాప్‌లో చూపించండి',
      'View on iNaturalist': 'iNaturalist లో చూడండి',
      'Research Grade': 'పరిశోధన గ్రేడ్',
      'Needs ID': 'ID అవసరం',
      'Casual': 'ఆకస్మిక',
      'Error': 'లోపం',
      'Map view': 'మ్యాప్ దృశ్యం',
      'Open on iNaturalist': 'iNaturalist లో తెరవండి',
      'Unknown': 'తెలియనిది',
      'Observed': 'గమనించినది',
      'km': 'కి.మీ.',
      // AI Chatbot Screen
      'AgroAI': 'AgroAI',
      'Chat History': 'చాట్ చరిత్ర',
      'Clear Chat History': 'చాట్ చరిత్రను క్లియర్ చేయండి',
      'Are you sure you want to delete all your chat history? This action cannot be undone.':
          'మీ మొత్తం చాట్ చరిత్రను తొలగించాలనుకుంటున్నారా? ఈ చర్యను రద్దు చేయలేరు.',
      'Delete All': 'అన్నీ తొలగించండి',
      'Chat history cleared': 'చాట్ చరిత్ర క్లియర్ చేయబడింది',
      'No response to read': 'చదవడానికి స్పందన లేదు',
      'Failed to read response': 'స్పందన చదవడంలో విఫలమైంది',
      'Unable to initialize voice input. Please check microphone permissions.':
          'వాయిస్ ఇన్‌పుట్ ప్రారంభించలేకపోయింది. దయచేసి మైక్రోఫోన్ అనుమతులను తనిఖీ చేయండి.',
      'Select Image Source': 'చిత్ర మూలాన్ని ఎంచుకోండి',
      'Camera': 'కెమెరా',
      'Gallery': 'గ్యాలరీ',
      'Failed to get response. Please try again.':
          'స్పందన పొందడంలో విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.',
      'Failed to analyze image. Please try again.':
          'చిత్రం విశ్లేషణ విఫలమైంది. దయచేసి మళ్లీ ప్రయత్నించండి.',
      'Get instant answers powered by Gemini AI':
          'Gemini AI ద్వారా శక్తివంతం చేయబడిన తక్షణ సమాధానాలను పొందండి',
      'AgroAI is thinking...': 'AgroAI ఆలోచిస్తోంది...',
      'Try Again': 'మళ్లీ ప్రయత్నించండి',
      'No chat history yet': 'ఇంకా చాట్ చరిత్ర లేదు',
      'Menu': 'మెను',
      'New Chat': 'కొత్త చాట్',
      'AgroAI Search': 'AgroAI శోధన',
      'Type your question...': 'మీ ప్రశ్నను టైప్ చేయండి...',
      'Send': 'పంపండి',
      'Voice Input': 'వాయిస్ ఇన్‌పుట్',
      'Stop Recording': 'రికార్డింగ్ ఆపండి',
      'Welcome to AgroAI': 'AgroAI కి స్వాగతం',
      'Your AI farming assistant': 'మీ AI వ్యవసాయ సహాయకుడు',
      'Smart Answers': 'స్మార్ట్ సమాధానాలు',
      'Get expert farming advice instantly':
          'తక్షణమే నిపుణుల వ్యవసాయ సలహా పొందండి',
      'Voice Assistant': 'వాయిస్ అసిస్టెంట్',
      'Speak naturally, get answers': 'సహజంగా మాట్లాడండి, సమాధానాలు పొందండి',
      'Image Analysis': 'చిత్ర విశ్లేషణ',
      'Upload photos for AI diagnosis':
          'AI నిర్ధారణ కోసం ఫోటోలను అప్‌లోడ్ చేయండి',
      'Real-Time Data': 'రియల్-టైమ్ డేటా',
      'Live weather, prices, and market info':
          'లైవ్ వాతావరణం, ధరలు మరియు మార్కెట్ సమాచారం',
      'Sign Out': 'సైన్ అవుట్',
      'Suggested Prompts': 'సూచించబడిన ప్రాంప్ట్‌లు',
      'What crop should I plant this season?':
          'ఈ సీజన్‌లో నేను ఏ పంటను నాటాలి?',
      '🌾 Best fertilizers for rice?': '🌾 వరికి ఉత్తమ ఎరువులు?',
      '☀️ How to protect crops from heat?':
          '☀️ వేడి నుండి పంటలను ఎలా రక్షించాలి?',
      '🐛 Common pests in my area?': '🐛 నా ప్రాంతంలో సాధారణ తెగుళ్లు?',
      '💰 Current market prices?': '💰 ప్రస్తుత మార్కెట్ ధరలు?',
      '🚜 Modern farming techniques?': '🚜 ఆధునిక వ్యవసాయ పద్ధతులు?',
      'Read Aloud': 'గట్టిగా చదవండి',
      'Stop Reading': 'చదవడం ఆపండి',
      'Copy': 'కాపీ చేయండి',
      'Copied to clipboard': 'క్లిప్‌బోర్డ్‌కు కాపీ చేయబడింది',
      'Product Details': 'ఉత్పత్తి వివరాలు',
      'Loading product information...': 'ఉత్పత్తి సమాచారం లోడ్ అవుతోంది...',
      'View More': 'మరింత చూడండి',
      'Search Google': 'Google శోధించండి',
      'Could not fetch product details': 'ఉత్పత్తి వివరాలను పొందలేకపోయింది',
      'Conversation ended. Voice mode stopped.':
          'సంభాషణ ముగిసింది. వాయిస్ మోడ్ ఆగిపోయింది.',
      'Analyzing image...': 'చిత్రం విశ్లేషించబడుతోంది...',
      '📸 Image Analysis': '📸 చిత్ర విశ్లేషణ',
      // Voice Assistant Screen
      'Retry': 'మళ్లీ ప్రయత్నించండి',
      'Initializing voice services...': 'వాయిస్ సేవలను ప్రారంభిస్తోంది...',
      'Failed to initialize voice services':
          'వాయిస్ సేవలను ప్రారంభించడం విఫలమైంది',
      '🌾 Crop Advisory': '🌾 పంట సలహా',
      '🛒 Agricultural Stores': '🛒 వ్యవసాయ భండారాలు',
      '☀️ Weather Intelligence': '☀️ వాతావరణ సమాచారం',
      '📊 Market Prices': '📊 మార్కెట్ ధరలు',
      '💰 Finance & Insurance': '💰 ఫైనాన్స్ మరియు బీమా',
      '🎓 Govt Schemes': '🎓 ప్రభుత్వ పథకాలు',
      // AI Response Widgets
      'Current Location': 'ప్రస్తుత స్థానం',
      'Clear Sky': 'స్పష్టమైన ఆకాశం',
      'Humidity': 'తేమ',
      'Wind': 'గాలి',
      'Rain': 'వర్షం',
      'Crop Information': 'పంట సమాచారం',
      'Best Season': 'ఉత్తమ సీజన్',
      'Soil Type': 'మణ్ణు రకం',
      'Growth Duration': 'వృద్ధి వ్యవధి',
      'Pest/Disease Alert': 'కీటులు/రోగ అలర్ట్',
      'Plant Disease': 'పాదప రోగం',
      'Pest Attack': 'కీటు ఆక్రమణ',
      'Prevention': 'నివారణ',
      'Action Steps': 'క్రియా దశలు',
      'Cost Information': 'ఖర్చు సమాచారం',
      'Item': 'వస్తువు',
      'Available products & prices': 'అందుబాటులో ఉన్న ఉత్పత్తులు మరియు ధరలు',
      'Product': 'ఉత్పత్తి',
      'Contact for price': 'ధర కోసం సంప్రదించండి',
      'Price on request': 'అభ్యర్థనపై ధర',
      'Tap products for more details':
          'మరింత వివరాల కోసం ఉత్పత్తులను ట్యాప్ చేయండి',
      'Nearby': 'సమీపం',
      'Finding locations near you...': 'మీ సమీపంలో స్థానాలను వెతకుతున్నాము...',
      'Popular locations': 'ప్రసిద్ధ స్థానాలు',
      'View Map': 'మ్యాప్ చూడండి',
      'Get Directions': 'దిక్కులు పొందండి',
      'Using your location to find nearest':
          'సమీపంలోని వెతకడానికి మీ స్థానాన్ని ఉపయోగిస్తున్నాము',
      'AI Response': 'AI స్పందన',
      'more products available': 'ఇంకా ఉత్పత్తులు అందుబాటులో ఉన్నాయి',
      'In Stock': 'స్టాక్‌లో ఉంది',
      'Out of Stock': 'స్టాక్‌లో లేదు',
      // Interactive Chat Panel
      'AgroAI Assistant': 'AgroAI సహాయకుడు',
      'English': 'ఇంగ్లీషు',
      // User Profiles Screen
      'My profile': 'నా ప్రొఫైల్',
      'Give Feedback': 'ఫీడ్‌బ్యాక్ ఇవ్వండి',
      'Recommend AgroAI Pro': 'AgroAI Pro సిఫార్సు చేయండి',
      'Contact & Social': 'సంప్రదింపు & సామాజిక',
      'Thanks': 'ధన్యవాదాలు',
      'Thanks to our community and contributors!':
          'మా కమ్యూనిటీ మరియు సహకారులకు ధన్యవాదాలు!',
      'Legal Notices': 'చట్టపరమైన నోటీసులు',
      'Address.': 'చిరునామా',
      'Edit profile': 'ప్రొఫైల్ సవరించండి',
      'Enter your name': 'మీ పేరును నమోదు చేయండి',
      'Describe yourself to others': 'ఇతరులకు మీ గురించి వివరించండి',
      'Language & Country': 'భాష & దేశం',
      'Select app language': 'యాప్ భాషను ఎంచుకోండి',
      'Where are you located?': 'మీరు ఎక్కడ ఉన్నారు?',
      'Use my location': 'నా స్థానాన్ని ఉపయోగించండి',
      'Detect again': 'మళ్లీ గుర్తించండి',
      'Taluka (optional)': 'తాలూకా (ఐచ్ఛికం)',
      'Enter a valid 6-digit PIN code':
          'చెల్లుబాటు అయ్యే 6-అంకెల పిన్ కోడ్ నమోదు చేయండి',
      'Your Community languages': 'మీ కమ్యూనిటీ భాషలు',
      'Error saving to cloud:': 'క్లౌడ్‌కు సేవ్ చేయడంలో లోపం:',
      'Unable to fetch location:': 'స్థానాన్ని పొందలేకపోయాము:',
      '📍 Location detected via': '📍 స్థానం గుర్తించబడింది',
      'GPS:': 'GPS:',
      'Primary location for weather & nearby stores':
          'వాతావరణం & సమీపంలోని దుకాణాల కోసం ప్రాథమిక స్థానం',
      // Detailed Weather Screen
      'Detailed Weather': 'వివరణాత్మక వాతావరణం',
      'Detailed Weather Screen': 'వివరణాత్మక వాతావరణ స్క్రీన్',
      'This screen will show comprehensive weather information including forecasts, spraying conditions, and detailed analytics.':
          'ఈ స్క్రీన్ సూచనలు, స్ప్రే చేసే పరిస్థితులు మరియు వివరణాత్మక విశ్లేషణలతో సహా సమగ్ర వాతావరణ సమాచారాన్ని చూపుతుంది.',
      'Temperature: 27°C': 'ఉష్ణోగ్రత: 27°C',
      'Humidity: 65%': 'తేమ: 65%',
      'Wind: 12 km/h': 'గాలి: 12 కి.మీ/గం',
      'Condition: Partly Cloudy': 'స్థితి: పాక్షికంగా మేఘావృతం',
      // Weather Demo App
      'AgroAI Pro - Weather Demo': 'AgroAI Pro - వాతావరణ డెమో',
      'Weather & Spraying Conditions': 'వాతావరణం & స్ప్రే చేసే పరిస్థితులు',
      'Enhanced feature following Plantix app patterns':
          'Plantix యాప్ నమూనాలను అనుసరించి మెరుగైన ఫీచర్',
      'Open Weather Details': 'వాతావరణ వివరాలను తెరవండి',
      'View Feature Demo': 'ఫీచర్ డెమోను వీక్షించండి',
      // Weather Feature Demo
      'Weather Features Demo': 'వాతావరణ ఫీచర్ల డెమో',
      'Real-time temp + min/max': 'నిజ-సమయ ఉష్ణోగ్రత + కనిష్ఠ/గరిష్ఠ',
      'Levels': 'స్థాయిలు',
      'Optimal humidity tracking': 'ఉత్తమ తేమ ట్రాకింగ్',
      'Speed & Dir': 'వేగం & దిశ',
      'For spraying & irrigation': 'స్ప్రే & నీటిపారుదల కోసం',
      'Sun exposure levels': 'సూర్య బహిర్గత స్థాయిలు',
      'AI-based recommendations': 'AI-ఆధారిత సిఫార్సులు',
      '7-Day': '7-రోజుల',
      'Extended weekly outlook': 'విస్తరించిన వారపు దృక్పథం',
      'feature coming soon!': 'ఫీచర్ త్వరలో వస్తోంది!',
      // Weather Intelligence Screen - Telugu translations
      'Pressure': 'పీడనం',
      'Cloud Cover': 'మేఘాలు',
      'Air Quality': 'గాలి నాణ్యత',
      'AQI': 'AQI',
      "Today's Hourly": "నేటి గంటవారీ",
      'Set Alert': 'హెచ్చరిక సెట్ చేయండి',
      'Soil & Crop Live Insights': 'నేల మరియు పంట ప్రత్యక్ష అంతర్దృష్టులు',
      'Location unavailable:': 'స్థానం అందుబాటులో లేదు:',
      'unknown error': 'తెలియని లోపం',
      'Today': 'ఈరోజు',
      'Tomorrow': 'రేపు',
      '0% rain': '0% వర్షం',
      '10% rain': '10% వర్షం',
      '85% rain': '85% వర్షం',
      '45% rain': '45% వర్షం',
      '20% rain': '20% వర్షం',
      '5% rain': '5% వర్షం',
      'Perfect for irrigation and field work':
          'నీటిపారుదల మరియు పొలం పని కోసం సరైనది',
      'Good day for planting activities': 'నాటడం కార్యకలాపాలకు మంచి రోజు',
      'Avoid outdoor farming activities':
          'బయట వ్యవసాయ కార్యకలాపాలను నివారించండి',
      'Light work possible, monitor soil drainage':
          'తేలికపాటి పని సాధ్యం, నేల నీరు ప్రవాహాన్ని పర్యవేక్షించండి',
      'Resume normal farming activities':
          'సాధారణ వ్యవసాయ కార్యకలాపాలను తిరిగి ప్రారంభించండి',
      'Excellent for harvesting and spraying': 'కోత మరియు పిచికారీకి అద్భుతం',
      'Perfect weather for all farm activities':
          'అన్ని వ్యవసాయ కార్యకలాపాలకు సరైన వాతావరణం',
      'Farm Advisory': 'వ్యవసాయ సలహా',
      'Irrigation Recommendation': 'నీటిపారుదల సిఫార్సు',
      'high': 'అధిక',
      'medium': 'మధ్యస్థ',
      'urgent': 'అత్యవసర',
      'High evaporation expected. Increase irrigation frequency by 20% for the next 3 days.':
          'అధిక ఆవిరి అవకాశం. తదుపరి 3 రోజులకు నీటిపారుదల తరచుదనాన్ని 20% పెంచండి.',
      'Early morning (5-7 AM) and evening (6-8 PM)':
          'ప్రొద్దుట (5-7 AM) మరియు సాయంత్రం (6-8 PM)',
      'Pesticide Spraying Alert': 'పురుగుమందుల పిచికారీ హెచ్చరిక',
      'Low wind conditions ideal for spraying tomorrow morning. Wind speed: 6 km/h':
          'రేపు ఉదయం పిచికారీకి తక్కువ గాలి పరిస్థితులు అనుకూలం. గాలి వేగం: 6 km/h',
      'Tomorrow 6-9 AM': 'రేపు ఉదయం 6-9',
      'Optimal Planting Window': 'సరైన నాటడం సమయం',
      'Soil moisture and temperature perfect for sowing kharif crops in next 2 days.':
          'తదుపరి 2 రోజులలో ఖరీఫ్ పంటలను విత్తడానికి నేల తేమ మరియు ఉష్ణోగ్రత సరైనవి.',
      'Next 48 hours': 'తదుపరి 48 గంటలు',
      'Heavy Rain Warning': 'భారీ వర్షం హెచ్చరిక',
      'Heavy rainfall (85mm) expected Wednesday. Ensure proper drainage and protect crops.':
          'బుధవారం భారీ వర్షం (85mm) అవకాశం. సరైన నీటి ప్రవాహాన్ని నిర్ధారించండి మరియు పంటలను రక్షించండి.',
      'Wednesday 12-6 PM': 'బుధవారం 12-6 PM',
      'Sugarcane': 'చెరుకు',
      'Transplanting': 'నాటడం',
      'Flowering': 'పూవులు వస్తున్నాయి',
      'Grand Growth': 'గొప్ప పెరుగుదల',
      'Fruiting': 'ఫలాలు వస్తున్నాయి',
      'Favorable': 'అనుకూలం',
      'Caution': 'హెచ్చరిక',
      'Excellent': 'అద్భుతం',
      'Warning': 'హెచ్చరిక',
      'Maintain 2-3 cm water level. Current weather ideal for transplanting.':
          '2-3 cm నీటి మట్టాన్ని నిర్వహించండి. ప్రస్తుత వాతావరణం నాటడానికి అనుకూలం.',
      'Continue transplanting over next 3 days':
          'తదుపరి 3 రోజులలో నాటడం కొనసాగించండి',
      'Reduce irrigation frequency due to high humidity. Monitor for bollworm.':
          'అధిక తేమ కారణంగా నీటిపారుదల తరచుదనాన్ని తగ్గించండి. గులాబీ పురుగును పర్యవేక్షించండి.',
      'Apply organic pest control if needed':
          'అవసరమైతే సేంద్రీయ పురుగు నియంత్రణను వర్తింపజేయండి',
      'Increase irrigation due to high temperature. Perfect growing conditions.':
          'అధిక ఉష్ణోగ్రత కారణంగా నీటిపారుదల పెంచండి. సరైన పెరుగుదల పరిస్థితులు.',
      'Apply fertilizer after irrigation': 'నీటిపారుదల తర్వాత ఎరువు వేయండి',
      'Protect from rain on Wednesday. Ensure staking is secure.':
          'బుధవారం వర్షం నుండి రక్షించండి. మద్దతు సురక్షితంగా ఉందని నిర్ధారించండి.',
      'Cover plants before rain': 'వర్షానికి ముందు మొక్కలను కప్పండి',
      'Growth Stage:': 'పెరుగుదల దశ:',
      'Weather Guidance': 'వాతావరణ మార్గదర్శకత్వం',
      'Recommended Action': 'సిఫార్సు చేయబడిన చర్య',
      'Confidence:': 'విశ్వాసం:',
      'Pre-Monsoon': 'పూర్వ-వర్షాకాలం',
      'Upcoming Season: Monsoon (Kharif)': 'రాబోయే సీజన్: వర్షాకాలం (ఖరీఫ్)',
      'Millet': 'సజ్జ',
      'Highly Recommended Plants': 'అత్యంత సిఫార్సు చేయబడిన మొక్కలు',
      'Vegetable': 'కూరగాయ',
      'Legume': 'పప్పు',
      'Perfect temperature (25-30°C) and moderate humidity for growth':
          'పెరుగుదలకు సరైన ఉష్ణోగ్రత (25-30°C) మరియు మితమైన తేమ',
      'Immediate planting recommended': 'తక్షణ నాటడం సిఫార్సు',
      '90-120 days': '90-120 రోజులు',
      '300-500 quintals/hectare': '300-500 క్వింటాల్స్/హెక్టార్',
      '₹15-25/kg': '₹15-25/kg',
      'Plant in well-drained soil': 'బాగా నీరు ప్రవహించే నేలలో నాటండి',
      'Provide support for climbing': 'ఎక్కడానికి మద్దతు అందించండి',
      'Regular watering in morning': 'ఉదయం క్రమం తప్పకుండా నీరు పోయండి',
      'Protect from heavy rain': 'భారీ వర్షం నుండి రక్షించండి',
      'Start Growing': 'పెంచడం ప్రారంభించండి',
      'Current humidity (72%) and temperature ideal for capsicum cultivation':
          'ప్రస్తుత తేమ (72%) మరియు ఉష్ణోగ్రత క్యాప్సికమ్ సాగుకు అనుకూలం',
      'Next 2 weeks optimal': 'తదుపరి 2 వారాలు సరైనవి',
      '100-130 days': '100-130 రోజులు',
      'Medium-High': 'మధ్యస్థ-అధిక',
      '200-400 quintals/hectare': '200-400 క్వింటాల్స్/హెక్టార్',
      '₹30-50/kg': '₹30-50/kg',
      'Requires consistent moisture': 'స్థిరమైన తేమ అవసరం',
      'Shade during extreme heat': 'అధిక వేడిలో నీడ',
      'Good for greenhouse cultivation': 'గ్రీన్‌హౌస్ సాగుకు మంచిది',
      'Regular fertilization needed': 'క్రమం తప్పకుండా ఎరువు అవసరం',
      'Excellent growing conditions with upcoming rain forecast':
          'రాబోయే వర్షం అంచనాతో అద్భుతమైన పెరుగుదల పరిస్థితులు',
      'Plant before heavy rain (2 day)': 'భారీ వర్షానికి ముందు నాటండి (2 రోజు)',
      '60-80 days': '60-80 రోజులు',
      'Low-Medium': 'తక్కువ-మధ్యస్థ',
      '80-120 quintals/hectare': '80-120 క్వింటాల్స్/హెక్టార్',
      '₹20-35/kg': '₹20-35/kg',
      'Fast growing crop': 'వేగంగా పెరిగే పంట',
      'Nitrogen-fixing benefits soil': 'నైట్రోజన్-ఫిక్సింగ్ నేలకు ప్రయోజనం',
      'Good companion crop': 'మంచి సహ పంట',
      'Harvest before full maturity': 'పూర్తి పరిపక్వతకు ముందు కోయండి',
      'Suitable Plants': 'అనుకూల మొక్కలు',
      'Cucumber': 'దోసకాయ',
      'Good conditions but monitor for high humidity diseases':
          'మంచి పరిస్థితులు కానీ అధిక తేమ వ్యాధుల కోసం పర్యవేక్షించండి',
      'Suitable with precautions': 'జాగ్రత్తతో అనుకూలం',
      '50-70 days': '50-70 రోజులు',
      '150-300 quintals/hectare': '150-300 క్వింటాల్స్/హెక్టార్',
      '₹10-20/kg': '₹10-20/kg',
      'Ensure good drainage': 'మంచి నీటి ప్రవాహాన్ని నిర్ధారించండి',
      'Mulching recommended': 'మల్చింగ్ సిఫార్సు',
      'Monitor for mildew': 'శిలీంద్రం కోసం పర్యవేక్షించండి',
      'Harvest regularly for continuous production':
          'నిరంతర ఉత్పత్తికి క్రమం తప్పకుండా కోయండి',
      'Consider Growing': 'పెంచడం పరిగణించండి',
      'Okra': 'బెండకాయ',
      'Heat tolerant, suitable for current conditions':
          'వేడి సహించగల, ప్రస్తుత పరిస్థితులకు అనుకూలం',
      'Good time to plant': 'నాటడానికి మంచి సమయం',
      '50-60 days': '50-60 రోజులు',
      '100-150 quintals/hectare': '100-150 క్వింటాల్స్/హెక్టార్',
      '₹15-30/kg': '₹15-30/kg',
      'Drought tolerant crop': 'కరువు సహించగల పంట',
      'Regular harvesting extends season':
          'క్రమం తప్పకుండా కోత సీజన్‌ను పొడిగిస్తుంది',
      'Choose warm climate variety': 'వెచ్చని వాతావరణ రకాన్ని ఎంచుకోండి',
      'Minimal pest problems': 'కనిష్ట పురుగు సమస్యలు',
      'Spinach': 'పాలకూర',
      'Leafy Green': 'ఆకు కూరగాయ',
      'Cool weather preferred, current conditions acceptable':
          'చల్లని వాతావరణం ఇష్టం, ప్రస్తుత పరిస్థితులు ఆమోదయోగ్యం',
      'Plant in shaded areas': 'నీడ ప్రాంతాలలో నాటండి',
      '30-45 days': '30-45 రోజులు',
      '50-80 quintals/hectare': '50-80 క్వింటాల్స్/హెక్టార్',
      '₹12-25/kg': '₹12-25/kg',
      'Prefers partial shade': 'పాక్షిక నీడను ఇష్టపడుతుంది',
      'Protect from afternoon heat': 'మధ్యాహ్నం వేడి నుండి రక్షించండి',
      'Regular soil moisture': 'క్రమం తప్పకుండా నేల తేమ',
      'Cool season crop': 'చల్లని సీజన్ పంట',
      'Not Recommended Now': 'ఇప్పుడు సిఫార్సు చేయబడలేదు',
      'Cauliflower': 'కాలిఫ్లవర్',
      'Too warm for optimal growth, wait for cooler weather':
          'సరైన పెరుగుదలకు చాలా వెచ్చగా ఉంది, చల్లని వాతావరణం కోసం వేచి ఉండండి',
      'Wait 2-3 months': '2-3 నెలలు వేచి ఉండండి',
      'Plan after monsoon': 'వర్షాకాలం తర్వాత ప్లాన్ చేయండి',
      'Consider greenhouse': 'గ్రీన్‌హౌస్ పరిగణించండి',
      'Wait for Better Weather': 'మంచి వాతావరణం కోసం వేచి ఉండండి',
      'Cabbage': 'క్యాబేజీ',
      'Prefers cooler temperatures, current weather too warm':
          'చల్లని ఉష్ణోగ్రతలను ఇష్టపడుతుంది, ప్రస్తుత వాతావరణం చాలా వెచ్చగా ఉంది',
      'October-November better': 'అక్టోబర్-నవంబర్ మంచిది',
      'Wait for winter season': 'చలికాలం కోసం వేచి ఉండండి',
      'Try heat-tolerant varieties': 'వేడి-సహించగల రకాలను ప్రయత్నించండి',
      'Carrot': 'క్యారెట్',
      'Root Vegetable': 'వేరు కూరగాయ',
      'High soil temperature affects root development':
          'అధిక నేల ఉష్ణోగ్రత వేరు అభివృద్ధిని ప్రభావితం చేస్తుంది',
      'Post-monsoon recommended': 'వర్షాకాలం తర్వాత సిఫార్సు',
      'Plant in raised beds': 'ఎత్తైన పడకలలో నాటండి',
      'Avoid extreme heat': 'అధిక వేడిని నివారించండి',
      'Wait for cooler weather': 'చల్లని వాతావరణం కోసం వేచి ఉండండి',
      'Why Now?': 'ఇప్పుడు ఎందుకు?',
      'Harvest': 'కోత',
      'Profit': 'లాభం',
      'Market Price': 'మార్కెట్ ధర',
      'Growing Tips:': 'పెంపకం చిట్కాలు:',
      'Refresh Weather': 'వాతావరణాన్ని రిఫ్రెష్ చేయండి',
      'Farm Guide': 'వ్యవసాయ గైడ్',
      'Error:': 'లోపం:',
      'Weather Details': 'వాతావరణ వివరాలు',
      "Today's Hourly Forecast": 'నేటి గంట వారీ అంచనా',
      'Now': 'ఇప్పుడు',
      'Farm Guidance': 'వ్యవసాయ మార్గదర్శకత్వం',
      'Location Info': 'స్థాన సమాచారం',
      'Using Real-Time GPS': 'రియల్-టైమ్ GPS ఉపయోగిస్తోంది',
      'Using Saved Location': 'సేవ్ చేసిన స్థానాన్ని ఉపయోగిస్తోంది',
      'Location': 'స్థానం',
      'Latitude': 'అక్షాంశం',
      'Longitude': 'రేఖాంశం',
      'Enable GPS for accurate weather at your current location':
          'మీ ప్రస్తుత స్థానంలో ఖచ్చితమైన వాతావరణం కోసం GPS ని ప్రారంభించండి',
      'Use GPS': 'GPS ఉపయోగించండి',
      'Updated:': 'నవీకరించబడింది:',
      'Thundery outbreaks': 'ఉరుములతో కూడిన వర్షం',
      'Thunderstorm': 'ఉరుములతో కూడిన వానలు',
      'Patchy rain': 'అస్థిరమైన వర్షం',
      'Light rain': 'తేలికపాటి వర్షం',
      'Moderate rain': 'మోస్తరు వర్షం',
      'Heavy rain': 'భారీ వర్షం',
      'Freezing rain': 'గడ్డకట్టే వర్షం',
      'Rain showers': 'వర్షపు ఝరులు',
      'Drizzle': 'చినుకులు',
      'Snow': 'మంచు',
      'Snow showers': 'మంచు కురవడం',
      'Sleet': 'మంచు వర్షం',
      'Mist': 'పొగమంచు',
      'Fog': 'దట్టమైన పొగమంచు',
      'Partly cloudy': 'పాక్షికంగా మేఘావృతం',
      'Cloudy': 'మేఘావృతం',
      'Overcast': 'మేఘావృత ఆకాశం',
      'Sunny': 'ఎండ',
      'Heavy Rain': 'భారీ వర్షం',
      'Moderate Rain': 'మోస్తరు వర్షం',
      'Light Rain': 'తేలికపాటి వర్షం',
      'Clear Night': 'స్పష్టమైన రాత్రి',
      'Welcome to': 'స్వాగతం',
      'Profile setup': 'ప్రొఫైల్ సెటప్',
      'Your name': 'మీ పేరు',
      'App language': 'యాప్ భాష',
      'Country': 'దేశం',
      'Village / Taluka': 'గ్రామం / తాలూకా',
      'Enter your village or taluka name':
          'మీ గ్రామం లేదా తాలూకా పేరు నమోదు చేయండి',
      'Community languages': 'సమాజ భాషలు',
      'Required': 'అవసరం',
      'Location filled from GPS': 'GPS నుండి స్థానం నింపబడింది',
      'Unable to fetch location': 'స్థానాన్ని పొందడం సాధ్యం కాలేదు',
      'New conversation': 'కొత్త సంభాషణ',
      'Image selected for analysis': 'విశ్లేషణ కోసం చిత్రం ఎంచుకున్నారు',
      'Take photo': 'ಫోటో తీసుకోండి',
      'Choose from gallery': 'గ్యాలరీ నుండి ఎంచుకోండి',
      'Add a question about the image...': 'చిత్రం గురించి ప్రశ్న చేర్చండి...',
      'Ask about crops, diseases, weather...':
          'పంటలు, రోగాలు, వాతావరణం గురించి అడగండి...',
      'Voice input': 'వాయిస్ ఇన్‌పుట్',
      'Image attached': 'చిత్రం అనుబంధించబడింది',
      'Voice service not available': 'వాయిస్ సేవ అందుబాటులో లేదు',
      'Error picking image': 'చిత్రం ఎంచుకోవడంలో లోపం',
      'Image analysis request': 'చిత్ర విశ్లేషణ అభ్యర్థన',

      // Voice Assistant Overlay
      'Agro AI': 'వ్యవసాయ AI',
      'Listening...': 'వింటోంది...',
      'Processing...': 'ప్రాసెస్ చేస్తోంది...',
      '🌾 Ask me anything about farming':
          '🌾 వ్యవసాయం గురించి నన్ను ఏదైనా అడగండి',
      '💧 "How much water for rice crops?"': '💧 "వరి పంటలకు ఎంత నీరు?"',
      '🐛 "How to control pests naturally?"':
          '🐛 "చీడపురుగులను సహజంగా ఎలా నియంత్రించాలి?"',
      '🌱 "Best fertilizer for wheat?"': '🌱 "గోధుమలకు ఉత్తమ ఎరువు?"',
      '☀️ "When to plant monsoon crops?"':
          '☀️ "వర్షాకాల పంటలను ఎప్పుడు నాటాలి?"',

      // Ask Community Screen
      'Ask Community': 'సమాజాన్ని అడగండి',
      'Post to Community': 'సమాజంలో పోస్ట్ చేయండి',
      'Select Community Group': 'సమాజ గుంపును ఎంచుకోండి',
      'Agricultural Advice 🌱': 'వ్యవసాయ సలహా 🌱',
      'Pest Control 🐛': 'చీడపురుగుల నియంత్రణ 🐛',
      'Weather Updates 🌦️': 'వాతావరణ నవీకరణలు 🌦️',
      'Market Prices 💰': 'మార్కెట్ ధరలు 💰',
      'Your Question': 'మీ ప్రశ్న',
      'Describe your farming problem or question...\n\nExample:\n• My tomato plants have yellow leaves, what should I do?\n• Which fertilizer is best for rice cultivation?\n• How to control pests naturally?':
          'మీ వ్యవసాయ సమస్య లేదా ప్రశ్నను వివరించండి...\n\nఉదాహరణ:\n• నా టమోటా మొక్కలకు పసుపు ఆకులు ఉన్నాయి, నేను ఏమి చేయాలి?\n• వరి సాగుకు ఏ ఎరువు ఉత్తమం?\n• చీడపురుగులను సహజంగా ఎలా నియంత్రించాలి?',
      'Add Photo (Optional)': 'ఫోటో జోడించండి (ఐచ్ఛికం)',
      'Add Photo of Your Crop/Problem': 'మీ పంట/సమస్య ఫోటో జోడించండి',
      'Change Photo': 'ఫోటో మార్చండి',
      'Posting...': 'పోస్ట్ చేస్తోంది...',
      '💡 Tip: Add a clear photo for better responses':
          '💡 చిట్కా: మెరుగైన ప్రతిస్పందనల కోసం స్పష్టమైన ఫోటో జోడించండి',
      'Ask your farming questions here. The community and AgroAI will help you!':
          'ఇక్కడ మీ వ్యవసాయ ప్రశ్నలు అడగండి. సమాజం మరియు AgroAI మీకు సహాయం చేస్తాయి!',
      'Please write a question or select an image':
          'దయచేసి ప్రశ్న వ్రాయండి లేదా చిత్రం ఎంచుకోండి',
      '✅ Question posted successfully!\n💡 AgroAI will respond in 5 min if no one replies':
          '✅ ప్రశ్న విజయవంతంగా పోస్ట్ చేయబడింది!\n💡 ఎవరూ ప్రత్యుత్తరం ఇవ్వకపోతే AgroAI 5 నిమిషాల్లో స్పందిస్తుంది',
      'View': 'చూడండి',
      'Sorry, I encountered an error. Please try asking again or wait for community members to respond.':
          'క్షమించండి, నాకు లోపం ఎదురైంది. దయచేసి మళ్లీ అడగడానికి ప్రయత్నించండి లేదా సమాజ సభ్యులు స్పందించే వరకు వేచి ఉండండి.',

      // Community Groups Screen - Telugu
      'Community Groups': 'సమాజ సమూహాలు',
      'Ask the Community': 'సమాజాన్ని అడగండి',
      'Tap to start chatting': 'చాట్ ప్రారంభించడానికి ట్యాప్ చేయండి',
      'No messages yet': 'ఇంకా సందేశాలు లేవు',
      'Yesterday': 'నిన్న',
      'm ago': 'నిమిషాల క్రితం',
      'h ago': 'గంటల క్రితం',
      'd ago': 'రోజుల క్రితం',
      'members': 'సభ్యులు',
      'Pest Control Experts 🐛': 'కీటక నియంత్రణ నిపుణులు 🐛',
      'How it Works': 'ఇది ఎలా పనిచేస్తుంది',
      'Type a message': 'సందేశం టైప్ చేయండి',
      'Photo attached': 'ఫోటో జోడించబడింది',
      'Be the first to start the conversation!':
          'సంభాషణను ప్రారంభించిన మొదటి వ్యక్తి అవండి!',
      'Uploading image...': 'చిత్రం అప్‌లోడ్ అవుతోంది...',
      '✓ Image uploaded successfully!':
          '✓ చిత్రం విజయవంతంగా అప్‌లోడ్ అయ్యింది!',
      '🤖 AI is thinking...': '🤖 AI ఆలోచిస్తోంది...',
      'Type a question first, then tap AI button':
          'మొదట ప్రశ్న టైప్ చేయండి, తర్వాత AI బటన్ ట్యాప్ చేయండి',
      'Ask AI for help': 'సహాయం కోసం AIని అడగండి',
      'AI Auto-Response: ON': 'AI స్వయంచాలక-ప్రతిస్పందన: ఆన్',
      'AI Auto-Response: OFF': 'AI స్వయంచాలక-ప్రతిస్పందన: ఆఫ్',
      '🤖 AI will respond if no one replies within 5 minutes':
          '🤖 5 నిమిషాల్లో ఎవరూ ప్రత్యుత్తరం ఇవ్వకపోతే AI స్పందిస్తుంది',
      '❌ AI auto-responses disabled':
          '❌ AI స్వయంచాలక ప్రతిస్పందనలు నిలిపివేయబడ్డాయి',
      'AI auto-responses are disabled':
          'AI స్వయంచాలక ప్రతిస్పందనలు నిలిపివేయబడ్డాయి',
      '✓ Message sent!': '✓ సందేశం పంపబడింది!',
      'AgroAI Assistant ✨': 'AgroAI సహాయకుడు ✨',
      'How Community Chat Works': 'కమ్యూనిటీ చాట్ ఎలా పనిచేస్తుంది',
      'Got it!': 'అర్థమైంది!',
      '💬 Real-time Messaging': '💬 రియల్-టైమ్ మెసేజింగ్',
      'All messages are synced in real-time with other farmers. You can share text, images, and get instant responses from the community.':
          'అన్ని సందేశాలు ఇతర రైతులతో రియల్-టైమ్‌లో సింక్ చేయబడతాయి. మీరు వచనం, చిత్రాలను భాగస్వామ్యం చేయవచ్చు మరియు సమాజం నుండి తక్షణ ప్రతిస్పందనలను పొందవచ్చు.',
      '🤖 AI Assistant': '🤖 AI సహాయకుడు',
      'AgroAI automatically responds if no one replies within 30 seconds. You can also manually ask AI by tapping the 🧠 button.':
          '30 సెకన్లలో ఎవరూ ప్రత్యుత్తరం ఇవ్వకపోతే AgroAI స్వయంచాలకంగా స్పందిస్తుంది. మీరు 🧠 బటన్‌ను ట్యాప్ చేయడం ద్వారా మాన్యువల్‌గా AIని అడగవచ్చు.',
      '🌍 Language Support': '🌍 భాషా మద్దతు',
      'AI responds in your selected language':
          'AI మీ ఎంచుకున్న భాషలో స్పందిస్తుంది',
      'Set your language in Profile > Language Preferences.':
          'ప్రొఫైల్ > భాషా ప్రాధాన్యతలలో మీ భాషను సెట్ చేయండి.',
      '🔔 AI Auto-Response Toggle': '🔔 AI స్వయంచాలక-ప్రతిస్పందన టోగుల్',
      'Use the robot icon (🤖) in the top bar to enable/disable automatic AI responses. When disabled, AI only responds when you tap the 🧠 button.':
          'స్వయంచాలక AI ప్రతిస్పందనలను ప్రారంభించడానికి/నిలిపివేయడానికి టాప్ బార్‌లో ఉన్న రోబోట్ చిహ్నం (🤖) ఉపయోగించండి. నిలిపివేసినప్పుడు, మీరు 🧠 బటన్ ట్యాప్ చేసినప్పుడు మాత్రమే AI స్పందిస్తుంది.',
      '📷 Image Sharing': '📷 చిత్ర భాగస్వామ్యం',
      'Tap the image icon to share photos of crops, pests, or diseases. AI can analyze images and provide advice.':
          'పంటలు, తెగుళ్లు లేదా వ్యాధుల ఫోటోలను భాగస్వామ్యం చేయడానికి చిత్ర చిహ్నాన్ని ట్యాప్ చేయండి. AI చిత్రాలను విశ్లేషించగలదు మరియు సలహా అందించగలదు.',
      '🗑️ Chat History': '🗑️ చాట్ చరిత్ర',
      'Messages older than 7 days are automatically deleted to keep chats relevant and storage-efficient.':
          'చాట్‌లను సంబంధితంగా మరియు నిల్వ-సమర్థంగా ఉంచడానికి 7 రోజుల కంటే పాత సందేశాలు స్వయంచాలకంగా తొలగించబడతాయి.',
      'Clear Chat History?': 'చాట్ చరిత్రను తుడిచివేయాలా?',
      'This will permanently delete all messages in this group. This action cannot be undone.\n\nNote: This only clears messages, not the group itself.':
          'ఇది ఈ సమూహంలోని అన్ని సందేశాలను శాశ్వతంగా తొలగిస్తుంది. ఈ చర్యను రద్దు చేయలేరు.\n\nగమనిక: ఇది సందేశాలను మాత్రమే క్లియర్ చేస్తుంది, సమూహాన్ని కాదు.',
      'Clear History': 'చరిత్రను తుడిచివేయండి',
      'Clearing chat history...': 'చాట్ చరిత్ర క్లియర్ చేయబడుతోంది...',
      '✓ Cleared': '✓ క్లియర్ చేయబడింది',
      'Error clearing history': 'చరిత్రను క్లియర్ చేయడంలో లోపం',
      'Crop Health (NDVI/LAI/Chl)': 'పంట ఆరోగ్యం (NDVI/LAI/Chl)',
      'No data': 'డేటా లేదు',
      'Loading crop health data...': 'పంట ఆరోగ్య డేటా లోడ్ చేయబడుతోంది...',
      'NDVI': 'NDVI',
      'LAI (proxy)': 'LAI (ప్రాక్సీ)',
      'Chlorophyll idx (proxy)': 'క్లోరోఫిల్ idx (ప్రాక్సీ)',
      'Vegetation Index': 'వృక్షసంపద సూచిక',
      'Leaf Area Index': 'ఆకు వైశాల్య సూచిక',
      'Chlorophyll Content': 'క్లోరోఫిల్ కంటెంట్',
      'See relevant information on': 'సంబంధిత సమాచారాన్ని చూడండి',
      'Sowing Date': 'విత్తన తేదీ',
      'By Task': 'పని ద్వారా',
      'By Stage': 'దశ ద్వారా',
      'Plant Selection': 'మొక్క ఎంపిక',
      'Planting': 'నాటడం',
      'Plant Training': 'మొక్క శిక్షణ',
      'Monitoring': 'పర్యవేక్షణ',
      'Site Selection': 'ప్రదేశ ఎంపిక',
      'Field Preparation': 'పొలం తయారీ',
      'Weeding': 'కలుపు తీయడం',
      'Fertilization Organic': 'సేంద్రీయ ఎరువులు',
      'Fertilization Chemical': 'రసాయన ఎరువులు',
      'Preventive Measure': 'నివారణ చర్య',
      'Plant Protection Chemical': 'రసాయన మొక్క రక్షణ',
      'Plant Protection Organic': 'సేంద్రీయ మొక్క రక్షణ',
      'Harvesting': 'కోత',
      'Post Harvest': 'కోత తర్వాత',
      '🤖 AI is creating your cultivation plan...':
          '🤖 AI మీ వ్యవసాయ ప్రణాళికను సృష్టిస్తోంది...',
      'Generating stage-by-stage tasks for':
          'కోసం దశలవారీ పనులను సృష్టిస్తోంది',
      'Cultivation Plan': 'వ్యవసాయ ప్రణాళిక',
      'Regenerate Plan': 'ప్రణాళికను పునరుత్పత్తి చేయండి',
      'Overall Progress': 'మొత్తం పురోగతి',
      'Complete': 'పూర్తి',
      'Completed on': 'న పూర్తి చేయబడింది',
      'Tasks:': 'పనులు:',
      'Generate Your Cultivation Plan': 'మీ వ్యవసాయ ప్రణాళికను సృష్టించండి',
      'AI will create a personalized stage-by-stage checklist for':
          'AI మీ కోసం వ్యక్తిగతీకరించిన దశలవారీ చెక్‌లిస్ట్‌ను సృష్టిస్తుంది',
      'cultivation based on your sowing date.':
          'మీ విత్తన తేదీ ఆధారంగా వ్యవసాయం.',
      'Choose the date your sowing was done or\\nplanned.':
          'మీ విత్తనం చేసిన లేదా\\nప్రణాళిక చేసిన తేదీని ఎంచుకోండి.',
      'Add sowing date to start': 'ప్రారంభించడానికి విత్తన తేదీని జోడించండి',
      '✓ Stage marked as complete!': '✓ దశ పూర్తయినట్లు గుర్తించబడింది!',
      'Stage marked as incomplete': 'దశ అసంపూర్ణంగా గుర్తించబడింది',
      'For': 'కోసం',
      'Cultivation': 'వ్యవసాయం',
      'Read aloud': 'బిగ్గరగా చదవండి',
      '🤖 AI is generating detailed information...':
          '🤖 AI వివరణాత్మక సమాచారాన్ని ఉత్పత్తి చేస్తోంది...',
      'This may take 10-15 seconds': 'ఇది 10-15 సెకన్లు పట్టవచ్చు',
      'AI-Generated Expert Advice': 'AI-ఉత్పత్తి చేసిన నిపుణుల సలహా',
      'This information is AI-generated. Always consult with local agricultural experts for best results.':
          'ఈ సమాచారం AI-ఉత్పత్తి. ఉత్తమ ఫలితాల కోసం ఎల్లప్పుడూ స్థానిక వ్యవసాయ నిపుణులను సంప్రదించండి.',
      // Fertilizer Calculator - Telugu
      'Fertilizer Calculator': 'ఎరువుల కాలిక్యులేటర్',
      'Nutrient quantities': 'పోషక పదార్థాల పరిమాణాలు',
      'Reset': 'రీసెట్',
      'Save': 'సేవ్',
      'Edit': 'సవరించు',
      'Based on your field size and crop, we\'ve selected a nutrient ratio for you':
          'మీ పొలం పరిమాణం మరియు పంట ఆధారంగా, మేము మీ కోసం పోషక నిష్పత్తిని ఎంపిక చేసాము',
      'Unit': 'యూనిట్',
      'Plot size': 'ప్లాట్ పరిమాణం',
      'Sizes smaller than one unit are expressed as 0. Example: half acre = 0.5':
          'ఒక యూనిట్ కంటే చిన్న పరిమాణాలను 0గా వ్యక్తీకరించబడతాయి. ఉదాహరణ: సగం ఎకరం = 0.5',
      'The amount of nutrients is based on your field size and assumes no existing nutrients. If you\'ve tested your field and found nutrient levels, please adjust the recommended amount accordingly':
          'పోషక పదార్థాల పరిమాణం మీ పొలం పరిమాణంపై ఆధారపడి ఉంటుంది మరియు ఏ ఇప్పటికే ఉన్న పోషక పదార్థాలు లేవని భావిస్తుంది. మీరు మీ పొలాన్ని పరీక్షించి పోషక స్థాయిలను కనుగొంటే, దయచేసి సిఫార్సు చేసిన పరిమాణాన్ని తదనుగుణంగా సర్దుబాటు చేయండి',
      'Choose your crop': 'మీ పంటను ఎంచుకోండి',
      'Search crops': 'పంటలను శోధించండి',
      'Your crops': 'మీ పంటలు',
      'Select your crop': 'మీ పంటను ఎంపిక చేయండి',
      'Search': 'శోధించు',
      'Other crops': 'ఇతర పంటలు',
      'Choose your preferred fertilizer combination (recommended amount for one season):':
          'మీ ఇష్టమైన ఎరువుల కలయికను ఎంచుకోండి (ఒక సీజన్ కోసం సిఫార్సు చేసిన పరిమాణం):',
      'Opening products soon': 'త్వరలో ఉత్పత్తులు తెరవబడతాయి',
      'Find Products': 'ఉత్పత్తులను కనుగొనండి',
      'Benefits of': 'ప్రయోజనాలు',
      'fertilizer': 'ఎరువు',
      'Acre': 'ఎకరం',
      'Hectare': 'హెక్టార్',
      'Gunta': 'గుంట',
      'Bags': 'సంచులు',
      'Plan your fertilizer needs for your crops here. First, enter your field size and crop, then tap Calculate.':
          'మీ పంటల కోసం ఎరువుల అవసరాలను ఇక్కడ ప్లాన్ చేయండి. మొదట, మీ పొలం పరిమాణం మరియు పంటను నమోదు చేయండి, ఆపై కాలిక్యులేట్ ట్యాప్ చేయండి.',
      // Add Field Screen - Telugu
      'Draw your field': 'మీ పొలాన్ని గీయండి',
      'Point': 'పాయింట్',
      'added': 'జోడించబడింది',
      'Point inserted between points': 'పాయింట్ల మధ్య పాయింట్ చొప్పించబడింది',
      'and': 'మరియు',
      'Point removed.': 'పాయింట్ తీసివేయబడింది.',
      'points remaining.': 'పాయింట్లు మిగిలి ఉన్నాయి.',
      'Clear All Points': 'అన్ని పాయింట్లను క్లియర్ చేయండి',
      'Are you sure you want to remove all':
          'మీరు నిజంగా అన్నింటినీ తీసివేయాలనుకుంటున్నారా',
      'points?': 'పాయింట్లు?',
      'All points cleared': 'అన్ని పాయింట్లు క్లియర్ చేయబడ్డాయి',
      'Field too large. Please draw a smaller area.':
          'పొలం చాలా పెద్దదిగా ఉంది. దయచేసి చిన్న ప్రాంతాన్ని గీయండి.',
      'Polygon self-intersects. Undo last points.':
          'బహుభుజి స్వయం-ఖండన చేస్తుంది. చివరి పాయింట్లను రద్దు చేయండి.',
      'Congratulations 🎉': 'అభినందనలు 🎉',
      'You created another field': 'మీరు మరొక పొలాన్ని సృష్టించారు',
      'Now you can start managing your field and get a tailored fertilization scheme':
          'ఇప్పుడు మీరు మీ పొలాన్ని నిర్వహించడం ప్రారంభించవచ్చు మరియు అనుకూలీకరించిన ఎరువుల పథకాన్ని పొందవచ్చు',
      'Go to your field': 'మీ పొలానికి వెళ్ళండి',
      'Tap on the corners of your field to draw the shape':
          'ఆకారాన్ని గీయడానికి మీ పొలం మూలల్లో ట్యాప్ చేయండి',
      'points added': 'పాయింట్లు జోడించబడ్డాయి',
      'Tap blue edges to insert points • Drag points to adjust • Area:':
          'పాయింట్లను చొప్పించడానికి నీలం అంచులపై ట్యాప్ చేయండి • సర్దుబాటు చేయడానికి పాయింట్లను లాగండి • ప్రాంతం:',
      'Undo': 'రద్దు చేయండి',
      'Create field': 'పొలాన్ని సృష్టించండి',
      'Map failed to load': 'మ్యాప్ లోడ్ విఫలమైంది',
      'Unknown error. Open browser console for details.':
          'తెలియని లోపం. వివరాల కోసం బ్రౌజర్ కన్సోల్ తెరవండి.',
      'Troubleshooting steps:': 'సమస్య పరిష్కార దశలు:',
      'Getting your location...': 'మీ స్థానాన్ని పొందుతోంది...',
      '📍 Moved to your current location':
          '📍 మీ ప్రస్తుత స్థానానికి తరలించబడింది',
      'Location Error:': 'స్థానం లోపం:',
      'gunta': 'గుంట',
      'hectares': 'హెక్టార్లు',
      'Drag to move • Tap to adjust':
          'తరలించడానికి లాగండి • సర్దుబాటు చేయడానికి ట్యాప్ చేయండి',
      '📍 Your Location': '📍 మీ స్థానం',
      'GPS tracked position': 'GPS ట్రాక్ చేసిన స్థానం',
      'Ensure a valid Google Maps JavaScript API key with billing enabled.':
          'బిల్లింగ్ ప్రారంభించబడిన చెల్లుబాటు అయ్యే Google మ్యాప్స్ JavaScript API కీని నిర్ధారించండి.',
      'Enable required APIs: Maps JavaScript API, Geocoding API (if reverse geocode), Geolocation API.':
          'అవసరమైన APIలను ప్రారంభించండి: మ్యాప్స్ JavaScript API, జియోకోడింగ్ API (రివర్స్ జియోకోడ్ అయితే), జియోలొకేషన్ API.',
      'Check network console for quota or referrer errors.':
          'కోటా లేదా రిఫరర్ లోపాల కోసం నెట్‌వర్క్ కన్సోల్‌ని తనిఖీ చేయండి.',
      'If using key via --dart-define=GOOGLE_MAPS_API_KEY, confirm build command included it.':
          '--dart-define=GOOGLE_MAPS_API_KEY ద్వారా కీని ఉపయోగిస్తున్నట్లయితే, బిల్డ్ కమాండ్ దానిని చేర్చినట్లు నిర్ధారించండి.',
      'Clear browser cache / hard reload if key recently added.':
          'కీ ఇటీవల జోడించబడితే బ్రౌజర్ కాష్‌ను క్లియర్ చేయండి / హార్డ్ రీలోడ్ చేయండి.',
      // Field Detail Screen - Telugu
      'My field': 'నా పొలం',
      'Edit field name': 'పొలం పేరు సవరించు',
      'Enter a name that helps you identify this field':
          'ఈ పొలాన్ని గుర్తించడానికి సహాయపడే పేరు ఎంటర్ చేయండి',
      'Field renamed to': 'పొలం పేరు మార్చబడింది',
      'Delete field': 'పొలాన్ని తొలగించు',
      'Are you sure you want to delete':
          'మీరు ఖచ్చితంగా తొలగించాలనుకుంటున్నారా',
      'this field': 'ఈ పొలం',
      'This action cannot be undone. All field data will be permanently deleted.':
          'ఈ చర్యను రద్దు చేయలేరు. అన్ని పొలం డేటా శాశ్వతంగా తొలగించబడుతుంది.',
      'Field deleted successfully': 'పొలం విజయవంతంగా తొలగించబడింది',
      'Failed to delete field': 'పొలాన్ని తొలగించడం విఫలమైంది',
      'Could not open Google Maps': 'గూగుల్ మ్యాప్స్ తెరవడం సాధ్యం కాలేదు',
      'View on Maps': 'మ్యాప్స్‌లో చూడండి',
      'Spray Advisory': 'స్ప్రే సలహా',
      'Fertilizer Calc': 'ఎరువుల గణన',
      'Add Notes': 'గమనికలు జోడించు',
      'Share Field': 'పొలాన్ని షేర్ చేయి',
      'Field Statistics': 'పొలం గణాంకాలు',
      'Days Active': 'క్రియాశీల దినాలు',
      'Crop Status': 'పంట స్థితి',
      'No crop': 'పంట లేదు',
      'Total Nutrients': 'మొత్తం పోషకాలు',
      'kg required': 'కిలోలు అవసరం',
      'Spray Status': 'స్ప్రే స్థితి',
      'Last:': 'చివరిది:',
      'Add a crop to your field': 'మీ పొలానికి పంట జోడించండి',
      'Unlock personalized insights tailored to your crop and field':
          'మీ పంట మరియు పొలానికి అనుగుణమైన వ్యక్తిగత అంతర్దృష్టులను అన్‌లాక్ చేయండి',
      'Add crop': 'పంట జోడించు',
      'TAP': 'టాప్ చేయండి',
      'Recent Activity': 'ఇటీవలి కార్యకలాపాలు',
      'activities': 'కార్యకలాపాలు',
      'Field Created': 'పొలం సృష్టించబడింది',
      'was created': 'సృష్టించబడింది',
      'Crop Selected': 'పంట ఎంచుకోబడింది',
      'was selected for this field': 'ఈ పొలం కోసం ఎంచుకోబడింది',
      'Nutrients Calculated': 'పోషకాలు గణించబడ్డాయి',
      'NPK requirements calculated and fertilizer plan generated':
          'NPK అవసరాలు గణించబడ్డాయి మరియు ఎరువుల ప్రణాళిక రూపొందించబడింది',
      'Spray Advisory Updated': 'స్ప్రే సలహా నవీకరించబడింది',
      'Weather-based spray recommendations updated':
          'వాతావరణ ఆధారిత స్ప్రే సిఫార్సులు నవీకరించబడ్డాయి',
      'Just now': 'ఇప్పుడే',
      'Notes saved successfully!': 'గమనికలు విజయవంతంగా సేవ్ చేయబడ్డాయి!',
      'Location updated successfully!': 'స్థానం విజయవంతంగా నవీకరించబడింది!',
      'Field data ready to share!': 'పొలం డేటా షేర్ చేయడానికి సిద్ధంగా ఉంది!',
      'Copied to clipboard!': 'క్లిప్‌బోర్డ్‌కు కాపీ చేయబడింది!',
      'Optimal': 'అనుకూలమైనది',
      'Unfavourable': 'అననుకూలమైనది',
      'Poor': 'పేలవమైనది',
      'Perfect conditions for spraying. Go ahead!':
          'స్ప్రే చేయడానికి పరిపూర్ణ పరిస్థితులు. కొనసాగండి!',
      'Proceed with caution. Monitor conditions closely.':
          'జాగ్రత్తగా కొనసాగండి. పరిస్థితులను దగ్గరగా పర్యవేక్షించండి.',
      'Not recommended to spray right now.':
          'ఇప్పుడు స్ప్రే చేయడం సిఫార్సు చేయబడలేదు.',
      'Current Weather Conditions': 'ప్రస్తుత వాతావరణ పరిస్థితులు',
      'Wind Speed': 'గాలి వేగం',
      'Delta T': 'డెల్టా T',
      'Action Required': 'చర్య అవసరం',
      '24-Hour Forecast': '24-గంటల సూచన',
      'Plan your spraying schedule based on weather predictions':
          'వాతావరణ అంచనాల ఆధారంగా మీ స్ప్రే షెడ్యూల్‌ను ప్లాన్ చేయండి',
      'Best Times to Spray': 'స్ప్రే చేయడానికి ఉత్తమ సమయాలు',
      'Spraying Guidelines': 'స్ప్రేయింగ్ మార్గదర్శకాలు',
      'Safety Guidelines': 'భద్రతా మార్గదర్శకాలు',
      'Equipment Recommendations': 'పరికరాల సిఫార్సులు',
      'Best Practices': 'ఉత్తమ పద్ధతులు',
      'Cool': 'చల్లగా',
      'Check wind direction before spraying':
          'స్ప్రే చేయడానికి ముందు గాలి దిశను తనిఖీ చేయండి',
      'Ensure proper PPE is worn': 'సరైన PPE ధరించినట్లు నిర్ధారించుకోండి',
      'Follow label instructions carefully':
          'లేబుల్ సూచనలను జాగ్రత్తగా అనుసరించండి',
      'Keep bystanders away from spray area':
          'స్ప్రే ప్రాంతం నుండి చూపరులను దూరంగా ఉంచండి',
      'Calibrate your sprayer before use':
          'ఉపయోగించే ముందు మీ స్ప్రేయర్‌ను కాలిబ్రేట్ చేయండి',
      'Use appropriate nozzle types': 'తగిన నాజిల్ రకాలను ఉపయోగించండి',
      'Maintain proper spray pressure': 'సరైన స్ప్రే ప్రెజర్‌ను నిర్వహించండి',
      'Clean equipment after use': 'ఉపయోగించిన తర్వాత పరికరాలను శుభ్రం చేయండి',
      'Spray during early morning or late evening':
          'తెల్లవారుజామున లేదా సాయంత్రం సమయంలో స్ప్రే చేయండి',
      'Avoid spraying during high temperatures':
          'అధిక ఉష్ణోగ్రతల సమయంలో స్ప్రే చేయడం మానుకోండి',
      'Check weather forecast before spraying':
          'స్ప్రే చేయడానికి ముందు వాతావరణ సూచనను తనిఖీ చేయండి',
      'Maintain proper spray overlap': 'సరైన స్ప్రే అతివ్యాప్తిని నిర్వహించండి',
      'Specific Advice for': 'నిర్దిష్ట సలహా',
      'Save Field Information': 'పొలం సమాచారాన్ని సేవ్ చేయి',
      'Saving field information...': 'పొలం సమాచారాన్ని సేవ్ చేస్తోంది...',
      'Field information saved successfully!':
          'పొలం సమాచారం విజయవంతంగా సేవ్ చేయబడింది!',
      'Failed to save field information':
          'పొలం సమాచారాన్ని సేవ్ చేయడం విఫలమైంది',
      'Spraying Conditions': 'స్ప్రేయింగ్ పరిస్థితులు',
      'Current Status': 'ప్రస్తుత స్థితి',
      'What\'s This?': 'ఇది ఏమిటి?',
      'Delta T measures the evaporation potential':
          'డెల్టా T బాష్పీభవన సామర్థ్యాన్ని కొలుస్తుంది',
      'How It Works': 'ఇది ఎలా పనిచేస్తుంది',
      'Our spray advisory system analyzes multiple weather factors':
          'మా స్ప్రే సలహా వ్యవస్థ అనేక వాతావరణ కారకాలను విశ్లేషిస్తుంది',
      'Temperature & Humidity': 'ఉష్ణోగ్రత & తేమ',
      'Delta T combines temperature and relative humidity':
          'డెల్టా T ఉష్ణోగ్రత మరియు సాపేక్ష తేమను మిళితం చేస్తుంది',
      'The difference between temperature and humidity gives us the Delta T value':
          'ఉష్ణోగ్రత మరియు తేమ మధ్య వ్యత్యాసం మాకు డెల్టా T విలువను ఇస్తుంది',
      'Delta T Range': 'డెల్టా T పరిధి',
      'No rain expected. Perfect for spraying.':
          'వర్షం ఊహించబడలేదు. స్ప్రే చేయడానికి పరిపూర్ణం.',
      'Light winds help with spray distribution without causing drift.':
          'తేలికపాటి గాలులు డ్రిఫ్ట్ కలిగించకుండా స్ప్రే పంపిణీకి సహాయపడతాయి.',
      'Can I Trust This?': 'నేను దీన్ని నమ్మవచ్చా?',
      'Our recommendations are based on proven agricultural science':
          'మా సిఫార్సులు నిరూపితమైన వ్యవసాయ విజ్ఞానం ఆధారంగా ఉన్నాయి',
      'Start spraying operations now':
          'ఇప్పుడు స్ప్రేయింగ్ కార్యకలాపాలను ప్రారంభించండి',
      'Use recommended spray pressure and nozzles':
          'సిఫార్సు చేయబడిన స్ప్రే ప్రెజర్ మరియు నాజిల్స్‌ను ఉపయోగించండి',
      'Monitor wind direction continuously':
          'గాలి దిశను నిరంతరం పర్యవేక్షించండి',
      'Complete spraying before conditions change':
          'పరిస్థితులు మారకముందే స్ప్రేయింగ్ పూర్తి చేయండి',
      'Consider postponing if possible':
          'సాధ్యమైతే వాయిదా వేయడాన్ని పరిగణించండి',
      'If spraying, reduce drift potential':
          'స్ప్రే చేస్తుంటే, డ్రిఫ్ట్ సంభావ్యతను తగ్గించండి',
      'Use larger droplet sizes': 'పెద్ద బిందు పరిమాణాలను ఉపయోగించండి',
      'Monitor weather conditions closely':
          'వాతావరణ పరిస్థితులను దగ్గరగా పర్యవేక్షించండి',
      'Be ready to stop if conditions worsen':
          'పరిస్థితులు మరింత దిగజారితే ఆపడానికి సిద్ధంగా ఉండండి',
      'Wait for better conditions': 'మెరుగైన పరిస్థితుల కోసం వేచి ఉండండి',
      'Check forecast for optimal windows':
          'అనుకూల కిటికీల కోసం సూచనను తనిఖీ చేయండి',
      'Prepare equipment for when conditions improve':
          'పరిస్థితులు మెరుగుపడినప్పుడు పరికరాలను సిద్ధం చేయండి',
      'Consider alternative pest management if urgent':
          'అత్యవసరం అయితే ప్రత్యామ్నాయ తెగులు నిర్వహణను పరిగణించండి',
      "What's this?": 'ఇది ఏమిటి?',
      'This is our recommendation for the best time to spray your crops considering the current weather conditions.':
          'ప్రస్తుత వాతావరణ పరిస్థితులను పరిగణనలోకి తీసుకుని మీ పంటలకు స్ప్రే చేయడానికి ఉత్తమ సమయం కోసం ఇది మా సిఫార్సు.',
      'Optimal spraying conditions.': 'సరైన స్ప్రేయింగ్ పరిస్థితులు.',
      'Moderate spraying conditions: Mixed environmental parameters require careful consideration before spraying.':
          'మితమైన స్ప్రేయింగ్ పరిస్థితులు: మిశ్రమ పర్యావరణ పరామితులకు స్ప్రే చేయడానికి ముందు జాగ్రత్తగా పరిశీలన అవసరం.',
      'Unfavourable spraying conditions: Spraying your crops at this time is not recommended. Avoid spraying if possible.':
          'ప్రతికూల స్ప్రేయింగ్ పరిస్థితులు: ఈ సమయంలో మీ పంటలకు స్ప్రే చేయడం సిఫార్సు చేయబడదు. వీలైతే స్ప్రే చేయకుండా ఉండండి.',
      'How does it work?': 'ఇది ఎలా పనిచేస్తుంది?',
      'Spraying time depends on precipitation, wind speed, air humidity, and temperature.':
          'స్ప్రేయింగ్ సమయం వర్షపాతం, గాలి వేగం, గాలి తేమ మరియు ఉష్ణోగ్రతపై ఆధారపడి ఉంటుంది.',
      'Temperature and humidity': 'ఉష్ణోగ్రత మరియు తేమ',
      'Optimal spraying conditions depend on the evaporation rate and how long a droplet lasts. These factors are affected by air temperature and humidity.':
          'సరైన స్ప్రేయింగ్ పరిస్థితులు ఆవిరైపోయే రేటు మరియు బిందువు ఎంతకాలం ఉండుతుందో దానిపై ఆధారపడి ఉంటాయి. ఈ కారకాలు గాలి ఉష్ణోగ్రత మరియు తేమ ద్వారా ప్రభావితమవుతాయి.',
      'Check the graph below for the best conditions, where current humidity and temperature meet in the green area.':
          'ఉత్తమ పరిస్థితుల కోసం క్రింది గ్రాఫ్‌ను తనిఖీ చేయండి, ఇక్కడ ప్రస్తుత తేమ మరియు ఉష్ణోగ్రత ఆకుపచ్చ ప్రాంతంలో కలుస్తాయి.',
      'Can I trust this?': 'నేను దీన్ని విశ్వసించవచ్చా?',
      'Trust but verify. While we are confident in our recommendations, actual field conditions may not always align with ideals. So rely on your practical experience first.':
          'విశ్వసించండి కానీ ధృవీకరించండి. మేము మా సిఫార్సులపై నమ్మకంగా ఉన్నప్పటికీ, వాస్తవ క్షేత్ర పరిస్థితులు ఎల్లప్పుడూ ఆదర్శాలతో సరిపోలకపోవచ్చు. కాబట్టి మొదట మీ ఆచరణాత్మక అనుభవంపై ఆధారపడండి.',
      'Select only the crop you are growing this season':
          'ఈ సీజన్‌లో మీరు పండిస్తున్న పంట మాత్రమే ఎంచుకోండి',
      '24-Hour Spray Forecast': '24-గంటల స్ప్రే అంచనా',
      'Plan your spraying activities with weather predictions':
          'వాతావరణ అంచనాలతో మీ స్ప్రేయింగ్ కార్యకలాపాలను ప్లాన్ చేయండి',
      'Safety First': 'భద్రత మొదట',
      'Equipment Setup': 'పరికరాల సెటప్',
      'Spraying time': 'స్ప్రేయింగ్ సమయం',
      // Field Measurement Service translations
      'sq m': 'చ మీ',
      'of': 'యొక్క',
      'seeds needed': 'విత్తనాలు అవసరం',
      'Rate': 'రేటు',
      'hectare': 'హెక్టారు',
      'ML': 'ఎమ్ఎల్',
      'cubic meters': 'ఘన మీటర్లు',
      'mm/day': 'మిమీ/రోజు',
      'A field must have at least 3 points':
          'ఒక పొలం కనీసం 3 పాయింట్లను కలిగి ఉండాలి',
      'Field boundary cannot intersect itself':
          'పొలం సరిహద్దు తనను తాను ఖండించలేదు',
      'Field area is too small (< 100 sq m)':
          'పొలం విస్తీర్ణం చాలా చిన్నది (< 100 చ మీ)',
      'Field area is too large (> 1000 hectares)':
          'పొలం విస్తీర్ణం చాలా పెద్దది (> 1000 హెక్టార్లు)',
      // Fertilizer plan names
      'Straight sources': 'ప్రత్యక్ష మూలాలు',
      'DAP based': 'DAP ఆధారిత',
      '10-26-26 based': '10-26-26 ఆధారిత',
      '19-19-19 based': '19-19-19 ఆధారిత',
      'Smart Finance': 'స్మార్ట్ ఫైనాన్స్',
      'EMI Calculator': 'EMI కాలిక్యులేటర్',
      'Schemes Eligibility': 'పథకాల అర్హత',
      'Government Agricultural Insurance Schemes':
          'ప్రభుత్వ వ్యవసాయ బీమా పథకాలు',
      'Finance Updates & Benefits': 'ఆర్థిక నవీకరణలు & ప్రయోజనాలు',
      'Pradhan Mantri Fasal Bima Yojana (PMFBY)':
          'ప్రధాన మంత్రి ఫసల్ బీమా యోజన (PMFBY)',
      'Weather-Based Crop Insurance Scheme (WBCIS)':
          'వాతావరణ ఆధారిత పంట బీమా పథకం (WBCIS)',
      'Livestock Insurance Scheme': 'పశువుల బీమా పథకం',
      'Kisan Credit Card (KCC)': 'కిసాన్ క్రెడిట్ కార్డ్ (KCC)',
      'Comprehensive Crop Insurance Scheme': 'సమగ్ర పంట బీమా పథకం',
      'Unified Package Insurance Scheme': 'ఏకీకృత ప్యాకేజ్ బీమా పథకం',
      'Comprehensive crop insurance with premium subsidy of 50-90% for farmers':
          'రైతులకు 50-90% ప్రీమియం సబ్సిడీతో సమగ్ర పంట బీమా',
      'Coverage against weather conditions like rainfall, temperature, humidity':
          'వర్షపాతం, ఉష్ణోగ్రత, తేమ వంటి వాతావరణ పరిస్థితుల నుండి రక్షణ',
      'Protecting livestock against death due to disease, accidents, natural calamities':
          'వ్యాధి, ప్రమాదాలు, ప్రకృతి విపత్తుల వల్ల మరణం నుండి పశువుల రక్షణ',
      'Easy farm credit access with flexible repayment, low interest rates':
          'అనువైన తిరిగి చెల్లింపు, తక్కువ వడ్డీ రేట్లతో సులభమైన వ్యవసాయ రుణ అందుబాటు',
      'Covers multiple perils including prevented sowing and post-harvest losses':
          'నిరోధించబడిన విత్తనం మరియు పంట తర్వాత నష్టాలతో సహా అనేక ప్రమాదాలను కవర్ చేస్తుంది',
      'Combines life, accident and property insurance for comprehensive protection':
          'సమగ్ర రక్షణ కోసం జీవితం, ప్రమాదం మరియు ఆస్తి బీమాను కలుపుతుంది',
      '₹X/Year': '₹X/సంవత్సరం',
      'Loan amount (₹)': 'రుణ మొత్తం (₹)',
      'Interest rate (% p.a.)': 'వడ్డీ రేటు (% సంవత్సరానికి)',
      'Tenure (months)': 'కాలపరిమితి (నెలలు)',
      'Calculate EMI': 'EMI లెక్కించండి',
      'Monthly EMI': 'నెలవారీ EMI',
      'Total Interest': 'మొత్తం వడ్డీ',
      'Total Payment': 'మొత్తం చెల్లింపు',
      'State': 'రాష్ట్రం',
      'Crop': 'పంట',
      'Area (e.g., acres)': 'వైశాల్యం (ఉదా., ఎకరాలు)',
      'Check Eligibility': 'అర్హతను తనిఖీ చేయండి',
      'Enter all required fields': 'అవసరమైన అన్ని ఫీల్డ్‌లను నమోదు చేయండి',
      'View Scheme Details': 'పథక వివరాలను వీక్షించండి',
      'You are eligible for the following schemes:':
          'మీరు క్రింది పథకాలకు అర్హులు:',
      'Select State': 'రాష్ట్రాన్ని ఎంచుకోండి',
      'Select Crop': 'పంటను ఎంచుకోండి',
      'Andhra Pradesh': 'ఆంధ్ర ప్రదేశ్',
      'Arunachal Pradesh': 'అరుణాచల్ ప్రదేశ్',
      'Assam': 'అస్సాం',
      'Bihar': 'బీహార్',
      'Chhattisgarh': 'ఛత్తీస్‌గఢ్',
      'Goa': 'గోవా',
      'Gujarat': 'గుజరాత్',
      'Haryana': 'హర్యానా',
      'Himachal Pradesh': 'హిమాచల్ ప్రదేశ్',
      'Jharkhand': 'జార్ఖండ్',
      'Karnataka': 'కర్ణాటక',
      'Kerala': 'కేరళ',
      'Madhya Pradesh': 'మధ్య ప్రదేశ్',
      'Maharashtra': 'మహారాష్ట్ర',
      'Manipur': 'మణిపూర్',
      'Meghalaya': 'మేఘాలయ',
      'Mizoram': 'మిజోరం',
      'Nagaland': 'నాగాలాండ్',
      'Odisha': 'ఒడిశా',
      'Punjab': 'పంజాబ్',
      'Rajasthan': 'రాజస్థాన్',
      'Sikkim': 'సిక్కిం',
      'Tamil Nadu': 'తమిళ నాడు',
      'Telangana': 'తెలంగాణ',
      'Tripura': 'త్రిపుర',
      'Uttar Pradesh': 'ఉత్తర ప్రదేశ్',
      'Uttarakhand': 'ఉత్తరాఖండ్',
      'West Bengal': 'పశ్చిమ బెంగాల్',
      'More Info': 'మరింత సమాచారం',
      'State-Specific Resources': 'రాష్ట్ర-నిర్దిష్ట వనరులు',
      'Government Resources': 'ప్రభుత్వ వనరులు',
      'Failed to load PDF. Please try again.':
          'PDF లోడ్ చేయడంలో విఫలమైంది. దయచేసి మళ్ళీ ప్రయత్నించండి.',
      'PDF downloaded successfully': 'PDF విజయవంతంగా డౌన్‌లోడ్ చేయబడింది',
      'Failed to download PDF': 'PDF డౌన్‌లోడ్ చేయడంలో విఫలమైంది',
      // Government Schemes Screen translations
      'Schemes': 'పథకాలు',
      'Facilities': 'సౌకర్యాలు',
      'Machinery': 'యంత్రాలు',
      'Tech': 'సాంకేతికత',
      'Links': 'లింక్‌లు',
      'Search schemes...': 'పథకాలను వెతకండి...',
      'Search facilities...': 'సౌకర్యాలను వెతకండి...',
      'Search machinery...': 'యంత్రాలను వెతకండి...',
      'Search technologies...': 'సాంకేతికతలను వెతకండి...',
      'Search links...': 'లింక్‌లను వెతకండి...',
      'No schemes found': 'పథకాలు కనుగొనబడలేదు',
      'Try adjusting your search or filters':
          'మీ శోధన లేదా ఫిల్టర్‌లను సర్దుబాటు చేయడానికి ప్రయత్నించండి',
      'No schemes available': 'పథకాలు అందుబాటులో లేవు',
      'Government Facilities & Resources': 'ప్రభుత్వ సౌకర్యాలు & వనరులు',
      'State Resources (quick find)': 'రాష్ట్ర వనరులు (త్వరిత శోధన)',
      'Search State Agri Dept': 'రాష్ట్ర వ్యవసాయ విభాగాన్ని వెతకండి',
      'Schemes in': 'పథకాలు',
      'Tip: Use the buttons above to quickly find official portals and state-specific schemes.':
          'చిట్కా: అధికారిక పోర్టల్‌లు మరియు రాష్ట్ర-నిర్దిష్ట పథకాలను త్వరగా కనుగొనడానికి పైన ఉన్న బటన్‌లను ఉపయోగించండి.',
      'Popular State Portals': 'ప్రసిద్ధ రాష్ట్ర పోర్టల్‌లు',
      'Central Government Portals': 'కేంద్ర ప్రభుత్వ పోర్టల్‌లు',
      'Quick Searches': 'త్వరిత శోధనలు',
      'Remove favorite': 'ఇష్టమైనదాన్ని తొలగించండి',
      'Add to favorites': 'ఇష్టమైనవాటికి జోడించండి',
      'Open Portal': 'పోర్టల్ తెరవండి',
      'Government Schemes': 'ప్రభుత్వ పథకాలు',
      'Total': 'మొత్తం',
      'Saved': 'సేవ్ చేయబడింది',
      'Cannot open link': 'లింక్ తెరవలేరు',
      'irrigation': 'నీటిపారుదల',
      'postharvest': 'పంట తర్వాత',
      'power': 'శక్తి',
      'drones': 'డ్రోన్‌లు',
      'sensors': 'సెన్సార్లు',
      'remote-sensing': 'రిమోట్ సెన్సింగ్',
      'weather': 'వాతావరణం',
      'protected': 'రక్షిత',
      'Andaman and Nicobar Islands': 'అండమాన్ మరియు నికోబార్ దీవులు',
      'Chandigarh': 'చండీగఢ్',
      'Dadra and Nagar Haveli and Daman and Diu':
          'దాద్రా మరియు నగర్ హవేలీ మరియు దమన్ మరియు దయు',
      'Delhi': 'ఢిల్లీ',
      'Jammu and Kashmir': 'జమ్మూ మరియు కాశ్మీర్',
      'Ladakh': 'లడఖ్',
      'Lakshadweep': 'లక్షద్వీప్',
      'Puducherry': 'పుదుచ్చేరి',
      // AI Growth Dashboard Screen translations
      'Capture': 'క్యాప్చర్',
      'History': 'చరిత్ర',
      'Insights': 'అంతర్దృష్టులు',
      '📸 Take Plant Photo': '📸 మొక్క ఫోటో తీయండి',
      'Capture or upload a photo to track growth, get AI analysis, and predictions.':
          'పెరుగుదలను ట్రాక్ చేయడానికి, AI విశ్లేషణ మరియు అంచనాలను పొందడానికి ఫోటోను క్యాప్చర్ చేయండి లేదా అప్‌లోడ్ చేయండి.',
      'Plant Name': 'మొక్క పేరు',
      'e.g., Tomato Plant #1, Rose Bush': 'ఉదా., టొమాటో మొక్క #1, గులాబీ పొద',
      'Analysis Complete!': 'విశ్లేషణ పూర్తయింది!',
      'Read analysis aloud': 'విశ్లేషణను బిగ్గరగా చదవండి',
      'How it works': 'ఇది ఎలా పనిచేస్తుంది',
      'No records yet': 'ఇంకా రికార్డులు లేవు',
      'Start by capturing your first plant photo!':
          'మీ మొదటి మొక్క ఫోటోను క్యాప్చర్ చేయడం ద్వారా ప్రారంభించండి!',
      'days ago': 'రోజుల క్రితం',
      'No data yet. Start tracking your plants!':
          'ఇంకా డేటా లేదు. మీ మొక్కలను ట్రాక్ చేయడం ప్రారంభించండి!',
      'Plants Tracked': 'ట్రాక్ చేసిన మొక్కలు',
      'Total Photos': 'మొత్తం ఫోటోలు',
      'Avg Health': 'సగటు ఆరోగ్యం',
      'plant needs attention': 'మొక్కకు శ్రద్ధ అవసరం',
      'plants need attention': 'మొక్కలకు శ్రద్ధ అవసరం',
      'Need at least 2 photos to compare': 'పోల్చడానికి కనీసం 2 ఫోటోలు అవసరం',
      'Growth Progress': 'పెరుగుదల పురోగతి',
      'days between photos': 'ఫోటోల మధ్య రోజులు',
      'Plant is improving!': 'మొక్క మెరుగుపడుతోంది!',
      'points': 'పాయింట్లు',
      'Plant health is stable': 'మొక్క ఆరోగ్యం స్థిరంగా ఉంది',
      'Plant needs attention': 'మొక్కకు శ్రద్ధ అవసరం',
      'Comparing photos taken': 'తీసిన ఫోటోలను పోల్చడం',
      'days apart': 'రోజుల తేడా',

      // AI Voice Assistant Screen
      'AgroAI Voice Assistant': 'AgroAI వాయిస్ అసిస్టెంట్',
      'Stop Conversation': 'సంభాషణ ఆపండి',
      'Unable to initialize voice. Please check permissions.':
          'వాయిస్ ప్రారంభించడం సాధ్యం కాలేదు. దయచేసి అనుమతులను తనిఖీ చేయండి।',
      'Failed to start listening:': 'వినడం ప్రారంభించడంలో విఫలమైంది:',
      'Voice conversation stopped. Tap mic to start again.':
          'వాయిస్ సంభాషణ ఆగిపోయింది. మళ్లీ ప్రారంభించడానికి మైక్ ట్యాప్ చేయండి।',
      'Voice conversation ended. Tap mic to start new conversation.':
          'వాయిస్ సంభాషణ ముగిసింది. కొత్త సంభాషణ ప్రారంభించడానికి మైక్ ట్యాప్ చేయండి।',
      '⚙️ Processing your request...': '⚙️ మీ అభ్యర్థనను ప్రాసెస్ చేస్తోంది...',
      '🎤 I\'m listening...\nSpeak now':
          '🎤 నేను వింటున్నాను...\nఇప్పుడు మాట్లాడండి',
      '🔊 Speaking...': '🔊 మాట్లాడుతోంది...',
      'Initializing Voice Assistant...': 'వాయిస్ అసిస్టెంట్ ప్రారంభిస్తోంది...',
      '✓ Ready\nTap the microphone to speak':
          '✓ సిద్ధంగా ఉంది\nమాట్లాడటానికి మైక్రోఫోన్ ట్యాప్ చేయండి',
      'You': 'మీరు',
      '🔊 AI is speaking...': '🔊 AI మాట్లాడుతోంది...',
      '🎤 Listening... (speak now)': '🎤 వింటోంది... (ఇప్పుడు మాట్లాడండి)',
      '⚙️ Processing...': '⚙️ ప్రాసెస్ చేస్తోంది...',
      '✓ Ready - Tap mic to speak':
          '✓ సిద్ధంగా ఉంది - మాట్లాడటానికి మైక్ ట్యాప్ చేయండి',
      'Voice Active': 'వాయిస్ యాక్టివ్',
      'Sorry': 'క్షమించండి',
      'I encountered an error. Please tap mic to try again.':
          'నాకు లోపం ఎదురైంది. దయచేసి మళ్లీ ప్రయత్నించడానికి మైక్ ట్యాప్ చేయండి।',

      // Home Dashboard Screen
      'Farmer features are hidden for your current role.':
          'మీ ప్రస్తుత పాత్ర కోసం రైతు లక్షణాలు దాచబడ్డాయి।',
      'Change role': 'పాత్రను మార్చండి',
      'Heal your crop': 'మీ పంటను స్వస్థపరచండి',
      'Manage your fields': 'మీ పొలాలను నిర్వహించండి',
      'Start precision farming': 'ఖచ్చిత వ్యవసాయం ప్రారంభించండి',
      'Fertilizer\ncalculator': 'ఎరువుల\nకాలిక్యులేటర్',
      'Pests &\ndiseases': 'తెగుళ్లు మరియు\nవ్యాధులు',
      'Pests and\nDisease Alert': 'తెగుళ్లు మరియు\nవ్యాధి హెచ్చరిక',
      'Add field': 'పొలాన్ని జోడించండి',
      'Field Profit Estimator': 'పొలం లాభం అంచనాదారు',
      'Refreshing videos...': 'వీడియోలను రిఫ్రెష్ చేస్తోంది...',
      'Agricultural Videos 📹': 'వ్యవసాయ వీడియోలు 📹',
      'Most Relevant': 'అత్యంత సంబంధితమైనది',
      'Most Recent': 'ఇటీవలి',
      'Most Popular': 'అత్యంత ప్రజాదరణ',
      'Search videos...': 'వీడియోలను శోధించండి...',
      'Loading videos for': 'వీడియోలు లోడ్ అవుతున్నాయి',
      'No videos found': 'వీడియోలు కనుగొనబడలేదు',
      'This video is not available yet. Coming soon!':
          'ఈ వీడియో ఇంకా అందుబాటులో లేదు। త్వరలో వస్తోంది!',
      'No diagnoses yet. Take a picture to get started.':
          'ఇంకా నిర్ధారణలు లేవు। ప్రారంభించడానికి చిత్రం తీయండి।',
      'Failed to open camera:': 'కెమెరాను తెరవడంలో విఫలమైంది:',
      'Voice input error:': 'వాయిస్ ఇన్‌పుట్ లోపం:',
      'Thanks for feedback!': 'అభిప్రాయానికి ధన్యవాదాలు!',
      'Natural & organic techniques for Indian crops':
          'భారతీయ పంటల కోసం సహజ మరియు సేంద్రీయ పద్ధతులు',
      'AI Pest Detection': 'AI తెగులు గుర్తింపు',
      'Upload images for instant pest & disease diagnosis':
          'తక్షణ తెగులు మరియు వ్యాధి నిర్ధారణ కోసం చిత్రాలను అప్‌లోడ్ చేయండి',
      'Weather Forecast': 'వాతావరణ సూచన',
      'Real-time updates for agriculture planning':
          'వ్యవసాయ ప్రణాళిక కోసం నిజ-సమయ నవీకరణలు',
      'Soil Health': 'మట్టి ఆరోగ్యం',
      'Soil analysis & organic fertilizer recommendations':
          'మట్టి విశ్లేషణ మరియు సేంద్రీయ ఎరువుల సిఫార్సులు',
      'Farmer Forum': 'రైతు వేదిక',
      'Connect with fellow farmers & share experiences':
          'తోటి రైతులతో కనెక్ట్ అవ్వండి మరియు అనుభవాలను పంచుకోండి',
      'Market Prices': 'మార్కెట్ ధరలు',
      'Live mandi prices & crop market trends':
          'లైవ్ మండి ధరలు మరియు పంట మార్కెట్ పోకడలు',
      'AI Support': 'AI మద్దతు',
      'Assistance for students & researchers':
          'విద్యార్థులు మరియు పరిశోధకులకు సహాయం',
      'Select Crops': 'పంటలను ఎంచుకోండి',
      'Weather unavailable:': 'వాతావరణం అందుబాటులో లేదు:',
      'Comprehensive weather information for today':
          'నేటి సమగ్ర వాతావరణ సమాచారం',
      'Weather Features': 'వాతావరణ లక్షణాలు',
      'UV Index': 'UV సూచిక',
      'Moderate exposure': 'మధ్యస్థ బహిర్గతం',
      'Light rain expected': 'తేలికపాటి వర్షం ఊహించబడింది',
      'No rain expected': 'వర్షం ఊహించబడలేదు',
      'Normal pressure': 'సాధారణ ఒత్తిడి',
      'Next 6 days': 'తదుపరి 6 రోజులు',
      'No weather data': 'వాతావరణ డేటా లేదు',
      'No upcoming weather data': 'రాబోయే వాతావరణ డేటా లేదు',
      'No weather data available': 'వాతావరణ డేటా అందుబాటులో లేదు',
      'No forecast data available': 'సూచన డేటా అందుబాటులో లేదు',
      '• Optimal spraying conditions.': '• సరైన స్ప్రేయింగ్ పరిస్థితులు।',
      'Delta T 0–2': 'డెల్టా T 0–2',
      '2–8 (best)': '2–8 (ఉత్తమమైనది)',
      '8–10': '8–10',
      '> 10': '> 10',
      'Dry weather prevents wash-off': 'పొడి వాతావరణం కడుగుటను నిరోధిస్తుంది',
      'Go to Profile': 'ప్రొఫైల్‌కు వెళ్ళండి',

      // Video Library Screen
      'Video Library': 'వీడియో లైబ్రరీ',
      ' English': ' English',
      ' हिंदी': ' हिंदी',
      ' తెలుగు': ' తెలుగు',
      ' தமிழ்': ' தமிழ்',
      ' ಕನ್ನಡ': ' ಕನ್ನಡ',
      'Search agricultural videos...': 'వ్యవసాయ వీడియోలను శోధించండి...',
      'All': 'అన్నీ',
      'Techniques': 'పద్ధతులు',
      'Equipment': 'పరికరాలు',
      'Pest Control': 'తెగులు నియంత్రణ',
      'Sustainability': 'స్థిరత్వం',
      'Irrigation': 'నీటిపారుదల',
      'General': 'సాధారణ',
      'Load videos': 'వీడియోలను లోడ్ చేయండి',

      // Voice Enabled Home Screen
      'Voice assistant initialization failed. Please check microphone permissions.':
          'వాయిస్ అసిస్టెంట్ ప్రారంభం విఫలమైంది। దయచేసి మైక్రోఫోన్ అనుమతులను తనిఖీ చేయండి।',
      'Voice conversation stopped.': 'వాయిస్ సంభాషణ ఆగిపోయింది।',

      'Failed to capture photo:': 'ఫోటో క్యాప్చర్ చేయడంలో విఫలమైంది:',
      'Failed to pick photo:': 'ఫోటోను ఎంచుకోవడంలో విఫలమైంది:',
      'Please enter a plant name first':
          'దయచేసి ముందుగా మొక్క పేరును నమోదు చేయండి',
      'Analysis failed:': 'విశ్లేషణ విఫలమైంది:',
      'AI': 'AI',
      'Analysis': 'విశ్లేషణ',

      // Compact Voice Assistant Card
      'Hi, how can I help?': 'హలో, నేను ఎలా సహాయం చేయగలను?',
      'Tap the mic to ask a question': 'ప్రశ్న అడగడానికి మైక్‌ని ట్యాప్ చేయండి',
      '☀️ Weather Today': '☀️ నేటి వాతావరణం',
      'AI Capable': 'AI సామర్థ్యం',

      // Voice Conversation Dialog
      'Unable to initialize voice services. Please check microphone permissions.':
          'వాయిస్ సేవలను ప్రారంభించడం సాధ్యం కాలేదు. దయచేసి మైక్రోఫోన్ అనుమతులను తనిఖీ చేయండి.',
      'Hello! I\'m your Agro AI assistant. I can help you with all your farming needs. How can I assist you today?':
          'హలో! నేను మీ అగ్రో AI సహాయకుడిని. మీ అన్ని వ్యవసాయ అవసరాలలో నేను సహాయం చేయగలను. ఈరోజు నేను మీకు ఎలా సహాయం చేయగలను?',
      'Great question!': 'గొప్ప ప్రశ్న!',
      'Would you like to know more?': 'మీరు మరింత తెలుసుకోవాలనుకుంటున్నారా?',
      'Excellent questions! Anything else?': 'అద్భుతమైన ప్రశ్నలు! ఇంకా ఏదైనా?',
      'Agro AI Assistant': 'అగ్రో AI సహాయకుడు',
      'Thinking...': 'ఆలోచిస్తోంది...',
      'Ready to help': 'సహాయం చేయడానికి సిద్ధంగా ఉంది',
      'Initializing...': 'ప్రారంభమవుతోంది...',
      'Stop': 'ఆపండి',
      'Speak': 'మాట్లాడండి',

      // Google Maps Search Screen
      'Search Places': 'స్థలాలను శోధించండి',
      'Location services are disabled': 'లొకేషన్ సేవలు నిలిపివేయబడ్డాయి',
      'Location permissions are denied': 'లొకేషన్ అనుమతులు తిరస్కరించబడ్డాయి',
      'Location permissions are permanently denied':
          'లొకేషన్ అనుమతులు శాశ్వతంగా తిరస్కరించబడ్డాయి',
      'Error getting location': 'స్థానం పొందడంలో లోపం',
      'Error searching': 'శోధించడంలో లోపం',
      'Your Location': 'మీ స్థానం',
      'Search nearby (e.g., "cow hospital", "ATM", "stores")':
          'సమీపంలో శోధించండి (ఉదా., "ఆవు ఆసుపత్రి", "ATM", "దుకాణాలు")',
      'Directions': 'దిశలు',
      'Call': 'కాల్ చేయండి',
      'Opening Hours': 'తెరిచే సమయం',
      'Photos': 'ఫోటోలు',
      'Quick Search': 'త్వరిత శోధన',
      'Cow Hospital': 'ఆవు ఆసుపత్రి',
      'Veterinary': 'పశువైద్యం',
      'ATM': 'ATM',
      'Bank': 'బ్యాంకు',
      'Agricultural Store': 'వ్యవసాయ దుకాణం',
      'Fertilizer Shop': 'ఎరువుల దుకాణం',
      'Tractor Repair': 'ట్రాక్టర్ రిపేర్',
      'Restaurant': 'రెస్టారెంట్',
      'Gas Station': 'పెట్రోల్ బంక్',
      'Pharmacy': 'మందుల దుకాణం',
      'Visit Website': 'వెబ్‌సైట్‌ను సందర్శించండి',

      // Smart Notifications Screen
      'Smart Notifications': 'స్మార్ట్ నోటిఫికేషన్లు',
      'Refresh alerts': 'అలర్ట్‌లను రిఫ్రెష్ చేయండి',
      'Unread': 'చదవనిది',
      'Notifications On': 'నోటిఫికేషన్లు ఆన్',
      'Notify': 'తెలియజేయండి',
      'AI Grouping': 'AI గ్రూపింగ్',
      'Group': 'గ్రూప్',
      'Critical Only': 'కేవలం క్రిటికల్',
      'Alert Subscriptions': 'అలర్ట్ సబ్‌స్క్రిప్షన్లు',
      'Crop Health Alerts': 'పంట ఆరోగ్య అలర్ట్‌లు',
      'Pests, diseases, nutrient issues':
          'తెగుళ్లు, వ్యాధులు, పోషకాహార సమస్యలు',
      'Weather Alerts': 'వాతావరణ అలర్ట్‌లు',
      'Rain, heatwave, frost, wind': 'వర్షం, వేడి తరంగం, మంచు, గాలి',
      'Market Price Alerts': 'మార్కెట్ ధర అలర్ట్‌లు',
      'Price surges/dips and Mandi prices':
          'ధర పెరుగుదల/తగ్గుదల మరియు మండి ధరలు',
      'Task Reminders': 'టాస్క్ రిమైండర్‌లు',
      'Sowing, irrigation, fertilization': 'విత్తనం, నీటిపారుదల, ఎరువు వేయడం',
      'Channels': 'ఛానెల్‌లు',
      'Push': 'పుష్',
      'Location & Fields': 'లొకేషన్ & ఫీల్డ్స్',
      'Farm/Location': 'ఫార్మ్/లొకేషన్',
      'All Farms': 'అన్ని ఫార్మ్‌లు',
      'Farm A': 'ఫార్మ్ A',
      'Farm B': 'ఫార్మ్ B',
      'Field': 'ఫీల్డ్',
      'All Fields': 'అన్ని ఫీల్డ్‌లు',
      'Field 1': 'ఫీల్డ్ 1',
      'Field 2': 'ఫీల్డ్ 2',
      'Quiet Hours': 'నిశ్శబ్ద గంటలు',
      'Mute non-critical': 'క్రిటికల్ కాని వాటిని మ్యూట్ చేయండి',
      'Allow alarms': 'అలారాలను అనుమతించండి',
      'Daily/Weekly Digest': 'దైనిక/వారపు సారాంశం',
      'Frequency': 'ఫ్రీక్వెన్సీ',
      'Weekly': 'వారపు',
      'Delivery time': 'డెలివరీ సమయం',
      'Preview': 'ప్రివ్యూ',
      'Today: 2 weather alerts, 1 crop health alert, 1 market price spike.':
          'ఈరోజు: 2 వాతావరణ అలర్ట్‌లు, 1 పంట ఆరోగ్య అలర్ట్, 1 మార్కెట్ ధర స్పైక్.',
      'Recent Alerts': 'ఇటీవలి అలర్ట్‌లు',
      'Reset filters': 'ఫిల్టర్‌లను రీసెట్ చేయండి',
      'Grouped alerts': 'గ్రూప్ అలర్ట్‌లు',
      '…and': '…మరియు',
      'Mark all read': 'అన్నింటినీ చదివినట్లు గుర్తించండి',
      'Snooze group': 'గ్రూప్‌ను స్నూజ్ చేయండి',
      'Mark read': 'చదివినట్లు గుర్తించండి',
      'Snooze 1h': '1 గంట స్నూజ్ చేయండి',
      'Notifications are turned off. Turn them on to view and interact with alerts.':
          'నోటిఫికేషన్లు ఆఫ్ చేయబడ్డాయి. అలర్ట్‌లను చూడటానికి మరియు పరస్పర చర్య చేయడానికి వాటిని ఆన్ చేయండి.',
      'Turn on': 'ఆన్ చేయండి',
      'Hide feed when notifications are off':
          'నోటిఫికేషన్లు ఆఫ్ అయినప్పుడు ఫీడ్‌ను దాచండి',
      'All Crops': 'అన్ని పంటలు',
      'Tomato': 'టొమాటో',
      'Rice': 'వరి',
      'Cotton': 'పత్తి',
      'Price (₹)': 'ధర (₹)',
      'Mandi Price': 'మండి ధర',
      'Weather based': 'వాతావరణ ఆధారిత',
      'Crop Health': 'పంట ఆరోగ్యం',
      'Alert snoozed for': 'అలర్ట్ స్నూజ్ చేయబడింది',
      'Alert dismissed': 'అలర్ట్ తీసివేయబడింది',
      'Opened in': 'తెరవబడింది',
      'Opening': 'తెరుస్తోంది',

      // Agri Store Screen - Telugu
      'Agri Store': 'వ్యవసాయ స్టోర్',
      'Wishlist': 'కోరికల జాబితా',
      'Order history': 'ఆర్డర్ చరిత్ర',
      'Pesticides': 'పురుగుమందులు',
      'Fertilizers': 'ఎరువులు',
      'Seeds': 'విత్తనాలు',
      'Organic Protection': 'సేంద్రీయ రక్షణ',
      'Organic Nutrition': 'సేంద్రీయ పోషణ',
      'Cattle Feed': 'పశువుల ఆహారం',
      'Tools & Machinery': 'పరికరాలు మరియు యంత్రాలు',
      'Search products, brands, categories...':
          'ఉత్పత్తులు, బ్రాండ్లు, వర్గాలను శోధించండి...',
      'More': 'మరిన్ని',
      'Welcome to Agri Store': 'వ్యవసాయ స్టోర్‌కు స్వాగతం',
      'Quality products for modern farming':
          'ఆధునిక వ్యవసాయానికి నాణ్యమైన ఉత్పత్తులు',
      'Shop by Category': 'వర్గాన్ని బట్టి కొనుగోలు చేయండి',
      'products': 'ఉత్పత్తులు',
      'Filter': 'ఫిల్టర్',
      'Price: Low to High': 'ధర: తక్కువ నుండి ఎక్కువ',
      'Price: High to Low': 'ధర: ఎక్కువ నుండి తక్కువ',
      'No products found': 'ఉత్పత్తులు కనుగొనబడలేదు',
      'No products available': 'ఉత్పత్తులు అందుబాటులో లేవు',
      'Try adjusting your filters or search terms':
          'మీ ఫిల్టర్‌లను లేదా శోధన పదాలను సర్దుబాటు చేయడానికి ప్రయత్నించండి',
      'Check back later for new products':
          'కొత్త ఉత్పత్తుల కోసం తర్వాత తనిఖీ చేయండి',
      'Added to wishlist': 'కోరికల జాబితాకు జోడించబడింది',
      'Removed from wishlist': 'కోరికల జాబితా నుండి తొలగించబడింది',
      'Wishlist feature coming soon': 'కోరికల జాబితా ఫీచర్ త్వరలో వస్తోంది',
      'Saved to order history. Opening':
          'ఆర్డర్ చరిత్రకు సేవ్ చేయబడింది. తెరుస్తోంది',
      'View Orders': 'ఆర్డర్‌లను చూడండి',
      'Buy on': 'లో కొనుగోలు చేయండి',
      'Bestseller': 'బెస్ట్ సెల్లర్',
      'Organic': 'సేంద్రీయ',
      'Add to cart': 'కార్ట్‌కు జోడించండి',
      'Sort by': 'దీని ద్వారా క్రమబద్ధీకరించండి',
      'Popularity': 'జనాదరణ',
      'Price Low to High': 'ధర తక్కువ నుండి ఎక్కువ',
      'Price High to Low': 'ధర ఎక్కువ నుండి తక్కువ',
      'Price range': 'ధర పరిధి',
      'Apply Filters': 'ఫిల్టర్‌లను వర్తింపజేయండి',
      'No orders yet': 'ఇంకా ఆర్డర్‌లు లేవు',
      'Order Details': 'ఆర్డర్ వివరాలు',
      'Order ID': 'ఆర్డర్ ID',
      'Brand': 'బ్రాండ్',
      'Pack': 'ప్యాక్',
      'e-NAM': 'e-NAM',
      'Amazon': 'Amazon',
      'Flipkart': 'Flipkart',
      'AgriMarket': 'AgriMarket',
      'BigHaat': 'BigHaat',
      'DeHaat': 'DeHaat',
      // Market Map Screen
      'Welcome to Google Maps': 'గూగుల్ మ్యాప్స్‌కు స్వాగతం',
      'Location required': 'స్థానం అవసరం',
      'Turn on location services': 'స్థాన సేవలను ఆన్ చేయండి',
      'Location permission denied': 'స్థాన అనుమతి తిరస్కరించబడింది',
      'Location permission denied. Please grant permission to find nearby stores.':
          'స్థాన అనుమతి తిరస్కరించబడింది. దయచేసి సమీపంలోని దుకాణాలను కనుగొనడానికి అనుమతి ఇవ్వండి.',
      'Grant permission': 'అనుమతి ఇవ్వండి',
      'Permission Required': 'అనుమతి అవసరం',
      'Location permission is permanently denied. Please enable it in app settings to find nearby stores.':
          'స్థాన అనుమతి శాశ్వతంగా తిరస్కరించబడింది. దయచేసి సమీపంలోని దుకాణాలను కనుగొనడానికి యాప్ సెట్టింగ్‌లలో దీన్ని ప్రారంభించండి.',
      'Location found': 'స్థానం కనుగొనబడింది',
      'Failed to get location': 'స్థానం పొందడంలో విఫలమైంది',
      'Centered on your location': 'మీ స్థానంలో కేంద్రీకృతం చేయబడింది',
      'Error centering on location': 'స్థానంలో కేంద్రీకరించడంలో లోపం',
      'Loading stores': 'దుకాణాలు లోడ్ అవుతున్నాయి',
      'Searching for stores': 'దుకాణాల కోసం వెతుకుతోంది',
      'No stores found': 'దుకాణాలు కనుగొనబడలేదు',
      'Try adjusting your search or location':
          'మీ శోధన లేదా స్థానాన్ని సర్దుబాటు చేయడానికి ప్రయత్నించండి',
      'Search history cleared': 'శోధన చరిత్ర క్లియర్ చేయబడింది',
      'Failed to clear search history':
          'శోధన చరిత్రను క్లియర్ చేయడంలో విఫలమైంది',
      'from field': 'పొలం నుండి',
      'Closed': 'మూసివేయబడింది',
      'Website': 'వెబ్‌సైట్',
      'Favorite': 'ఇష్టమైనది',
      'Remove from favorites': 'ఇష్టమైనవి నుండి తొలగించండి',
      'Reviews': 'సమీక్షలు',
      'Distance': 'దూరం',
      'Phone': 'ఫోన్',
      'Address': 'చిరునామా',
      'Route Options': 'మార్గం ఎంపికలు',
      'Select Route': 'మార్గాన్ని ఎంచుకోండి',
      'Start Navigation': 'నావిగేషన్ ప్రారంభించండి',
      'Bike': 'బైక్',
      'Tractor': 'ట్రాక్టర్',
      'Truck': 'ట్రక్',
      'Search stores': 'దుకాణాలను వెతకండి',
      'Search for places': 'స్థలాలను వెతకండి',
      'Recent Searches': 'ఇటీవలి శోధనలు',
      'No recent searches': 'ఇటీవలి శోధనలు లేవు',
      'Favorites': 'ఇష్టమైనవి',
      'No favorites yet': 'ఇంకా ఇష్టమైనవి లేవు',
      'Categories': 'వర్గాలు',
      'Select a category': 'వర్గాన్ని ఎంచుకోండి',
      'Open now': 'ఇప్పుడు తెరిచి ఉంది',
      'Top-rated': 'అగ్రశ్రేణి-రేటెడ్',
      'Relevance': 'ప్రాసంగికత',
      'More filters': 'మరిన్ని ఫిల్టర్‌లు',
      'Stores sorted by rating - best rated first':
          'రేటింగ్ ద్వారా క్రమబద్ధీకరించబడిన దుకాణాలు - ఉత్తమ రేటెడ్ మొదట',
      'Showing': 'చూపిస్తోంది',
      'stores that are open now': 'ఇప్పుడు తెరిచి ఉన్న దుకాణాలు',
      'Could not open website': 'వెబ్‌సైట్ తెరవడం సాధ్యం కాలేదు',
      'Error opening website': 'వెబ్‌సైట్ తెరవడంలో లోపం',
      'Failed to load place': 'స్థలం లోడ్ చేయడంలో విఫలమైంది',
      'Search failed': 'శోధన విఫలమైంది',
      'No results found': 'ఫలితాలు కనుగొనబడలేదు',
      'Store Details': 'దుకాణం వివరాలు',
      'Inventory': 'జాబితా',
      'No inventory data available': 'జాబితా డేటా అందుబాటులో లేదు',
      'Low Stock': 'తక్కువ స్టాక్',
      'Updated': 'నవీకరించబడింది',
      'Agricultural Stores': 'వ్యవసాయ దుకాణాలు',
      'Fertilizer Shops': 'ఎరువుల దుకాణాలు',
      'Farm Machinery': 'వ్యవసాయ యంత్రాలు',
      'Seed Suppliers': 'విత్తన సరఫరాదారులు',
      'Mandis & Markets': 'మండీలు మరియు మార్కెట్లు',
      'Pesticide Dealers': 'పురుగుమందుల వ్యాపారులు',
      'Veterinary Clinics': 'పశువైద్య క్లినిక్‌లు',
      'Organic Farming': 'సేంద్రీయ వ్యవసాయం',
      'Irrigation Equipment': 'నీటిపారుదల పరికరాలు',
      'Dairy Products': 'పాల ఉత్పత్తులు',
      'Poultry Supplies': 'పౌల్ట్రీ సరఫరాలు',
      'Greenhouse Supplies': 'గ్రీన్‌హౌస్ సరఫరాలు',
      'Farm Tools': 'వ్యవసాయ పనిముట్లు',
      'Storage Solutions': 'నిల్వ పరిష్కారాలు',
      'Soil Testing Labs': 'నేల పరీక్ష ప్రయోగశాలలు',
      'Crop Insurance': 'పంట భీమా',
      'Equipment Repair': 'పరికరాల మరమ్మత్తు',
      'Search within category': 'వర్గంలో వెతకండి',
      'No stores available': 'దుకాణాలు అందుబాటులో లేవు',
      'Away': 'దూరంలో',
      // Marketplace Screen
      'Market Price Tracker': 'మార్కెట్ ధర ట్రాకర్',
      'Voice Help': 'వాయిస్ సహాయం',
      'Live': 'లైవ్',
      'Live Prices': 'లైవ్ ధరలు',
      'Quick Category Search': 'శీఘ్ర వర్గం శోధన',
      'Select a category to find prices near your location':
          'మీ స్థానం దగ్గర ధరలను కనుగొనడానికి ఒక వర్గాన్ని ఎంచుకోండి',
      'Searching for': 'వెతుకుతోంది',
      'prices...': 'ధరలు...',
      'Search crops or commodities...': 'పంటలు లేదా వస్తువులను వెతకండి...',
      'Sort by Price': 'ధర ద్వారా క్రమబద్ధీకరించండి',
      'Daily Trade Volume': 'రోజువారీ వాణిజ్య పరిమాణం',
      'Tonnes Traded': 'వర్తకం చేసిన టన్నులు',
      'Active Traders': 'క్రియాశీల వ్యాపారులు',
      'Grade A': 'గ్రేడ్ ఎ',
      'per kg': 'కిలోకు',
      '7D Pred.': '7 రోజుల పూర్వ.',
      'Season High': 'సీజన్ ఎక్కువ',
      'Season Low': 'సీజన్ తక్కువ',
      'Available at Mandis:': 'మండీలలో అందుబాటులో:',
      'Market Comparison': 'మార్కెట్ పోలిక',
      'Local Price (Yeshwanthpur)': 'స్థానిక ధర (యశవంతపూర్)',
      'International Price': 'అంతర్జాతీయ ధర',
      'Unit Conversion': 'యూనిట్ మార్పిడి',
      'Show INR/kg': 'INR/kg చూపించు',
      'Show Original Units': 'అసలు యూనిట్లను చూపించు',
      'Fetch': 'పొందండి',
      'Loading prices...': 'ధరలను లోడ్ చేస్తోంది...',
      'Failed to load price comparison': 'ధర పోలికను లోడ్ చేయడంలో విఫలమైంది',
      'Modal Price': 'మోడల్ ధర',
      'Min Price': 'కనిష్ట ధర',
      'Max Price': 'గరిష్ట ధర',
      'Reported On': 'నివేదించబడింది',
      'Predictions': 'అంచనాలు',
      'AI Price Predictions': 'ఎఐ ధర అంచనాలు',
      'Advanced machine learning models predict future crop prices based on historical data, weather patterns, and market trends':
          'అధునాతన మెషిన్ లెర్నింగ్ మోడల్స్ చారిత్రక డేటా, వాతావరణ నమూనాలు మరియు మార్కెట్ ట్రెండ్స్ ఆధారంగా భవిష్యత్ పంట ధరలను అంచనా వేస్తాయి',
      'Tomato Price Forecast': 'టమాటా ధర అంచనా',
      'Onion Price Forecast': 'ఉల్లిపాయ ధర అంచనా',
      'Potato Price Forecast': 'బంగాళదుంప ధర అంచనా',
      'Rice Price Forecast': 'బియ్యం ధర అంచనా',
      'Prices expected to rise due to increased demand and supply constraints.':
          'పెరిగిన డిమాండ్ మరియు సరఫరా పరిమితుల కారణంగా ధరలు పెరుగుతాయని అంచనా.',
      'Prices may decline due to oversupply and reduced demand.':
          'అధిక సరఫరా మరియు తగ్గిన డిమాండ్ కారణంగా ధరలు తగ్గవచ్చు.',
      'Prices expected to remain stable with minor fluctuations.':
          'చిన్న హెచ్చుతగ్గులతో ధరలు స్థిరంగా ఉంటాయని అంచనా.',
      'Prices expected to rise due to demand and supply constraints.':
          'డిమాండ్ మరియు సరఫరా పరిమితుల కారణంగా ధరలు పెరుగుతాయని అంచనా.',
      '7 Days': '7 రోజులు',
      '30 Days': '30 రోజులు',
      '7-Day Confidence': '7-రోజుల విశ్వాసం',
      'Price Alert': 'ధర హెచ్చరిక',
      'Detailed Chart': 'వివరణాత్మక చార్ట్',
      'Market Insights & Analysis': 'మార్కెట్ అంతర్దృష్టులు మరియు విశ్లేషణ',
      'Tomato Price Surge': 'టమాటా ధర పెరుగుదల',
      'Tomato prices up 27% due to reduced supply from Andhra Pradesh':
          'ఆంధ్రప్రదేశ్ నుండి తగ్గిన సరఫరా కారణంగా టమాటా ధరలు 27% పెరిగాయి',
      'Positive for Karnataka farmers': 'కర్ణాటక రైతులకు సానుకూలం',
      'High Priority': 'అధిక ప్రాధాన్యత',
      'Sell within next 3 days for maximum profit':
          'గరిష్ట లాభం కోసం తదుపరి 3 రోజుల్లో అమ్మండి',
      'Festive Demand Expected': 'పండుగ డిమాండ్ ఆశించబడుతోంది',
      'Upcoming festivals will increase vegetable demand by 35%':
          'రాబోయే పండుగలు కూరగాయల డిమాండ్‌ను 35% పెంచుతాయి',
      'Price increase expected': 'ధర పెరుగుదల ఆశించబడుతోంది',
      'Medium Priority': 'మధ్యస్థ ప్రాధాన్యత',
      'Hold stock for better prices during festival season':
          'పండుగ సీజన్‌లో మెరుగైన ధరల కోసం స్టాక్‌ను ఉంచండి',
      'Impact:': 'ప్రభావం:',
      'Recommendation:': 'సిఫార్సు:',
      'Future Crops': 'భవిష్యత్ పంటలు',
      'Future Crop Recommendations': 'భవిష్యత్ పంట సిఫార్సులు',
      'AI-powered analysis of market trends, weather patterns, and demand forecasts to recommend the most profitable crops for future planting':
          'భవిష్యత్ నాటడం కోసం అత్యంత లాభదాయకమైన పంటలను సిఫార్సు చేయడానికి మార్కెట్ ట్రెండ్స్, వాతావరణ నమూనాలు మరియు డిమాండ్ అంచనాల ఎఐ-శక్తితో కూడిన విశ్లేషణ',
      'Bell Pepper': 'బెల్ పెప్పర్',
      'Cherry Tomato': 'చెర్రీ టమాటా',
      'Broccoli': 'బ్రోకలీ',
      'Current Price': 'ప్రస్తుత ధర',
      'Predicted Price': 'అంచనా ధర',
      'Planting Time': 'నాటే సమయం',
      'Harvest Time': 'కోత సమయం',
      'Investment/acre': 'పెట్టుబడి/ఎకరా',
      'Expected Revenue': 'ఆశించిన ఆదాయం',
      'Profit Margin': 'లాభ మార్జిన్',
      'Weather Suitability': 'వాతావరణ అనుకూలత',
      'High export demand': 'అధిక ఎగుమతి డిమాండ్',
      'Urban market growth': 'పట్టణ మార్కెట్ వృద్ధి',
      'Health consciousness trend': 'ఆరోగ్య అవగాహన ట్రెండ్',
      'Medium Risk': 'మధ్యస్థ ప్రమాదం',
      'Low Risk': 'తక్కువ ప్రమాదం',
      'Investment Calculator': 'పెట్టుబడి కాలిక్యులేటర్',
      'Mandis': 'మండీలు',
      'Nearby Mandi Locations': 'సమీపంలోని మండీ స్థానాలు',
      'Find the best markets near you with real-time pricing and trade volume information':
          'నిజ-సమయ ధర నిర్ణయం మరియు వాణిజ్య పరిమాణ సమాచారంతో మీ దగ్గర ఉన్న ఉత్తమ మార్కెట్లను కనుగొనండి',
      'from you': 'మీ నుండి',
      'Active today': 'ఈరోజు క్రియాశీలం',
      'Daily volume': 'రోజువారీ పరిమాణం',
      'Kolar Market Yard': 'కోలార్ మార్కెట్ యార్డ్',
      'Mysore Wholesale Market': 'మైసూరు హోల్‌సేల్ మార్కెట్',
      'Hassan APMC': 'హాసన్ ఎపిఎంసి',
      'View Prices': 'ధరలను చూడండి',
      'Market Analytics & Insights': 'మార్కెట్ అనలిటిక్స్ మరియు అంతర్దృష్టులు',
      'Comprehensive market analysis with advanced charts and predictive insights':
          'అధునాతన చార్ట్లు మరియు అంచనా అంతర్దృష్టులతో సమగ్ర మార్కెట్ విశ్లేషణ',
      'Active Price Alerts': 'క్రియాశీల ధర హెచ్చరికలు',
      'Approaching': 'సమీపిస్తోంది',
      'Below Target': 'లక్ష్యం కంటే తక్కువ',
      'Above Target': 'లక్ష్యం కంటే ఎక్కువ',
      'Top Performers (24h)': 'అగ్ర ప్రదర్శనకారులు (24గం)',
      'Declining Prices (24h)': 'తగ్గుతున్న ధరలు (24గం)',
      'Crops Rising': 'పంటలు పెరుగుతున్నాయి',
      'Crops Falling': 'పంటలు తగ్గుతున్నాయి',
      'Stable Prices': 'స్థిరమైన ధరలు',
      'Total Volume': 'మొత్తం పరిమాణం',
      // New Marketplace Screen
      'Marketplace & Prices': 'మార్కెట్‌ప్లేస్ & ధరలు',
      'Crops': 'పంటలు',
      'Kharif Season': 'ఖరీఫ్ సీజన్',
      'Rabi Season': 'రబీ సీజన్',
      'Zaid Season': 'జాయిద్ సీజన్',
      'Monsoon crops (June-October)': 'వర్షాకాల పంటలు (జూన్-అక్టోబర్)',
      'Winter crops (November-March)': 'శీతాకాల పంటలు (నవంబర్-మార్చి)',
      'Summer crops (April-May)': 'వేసవి పంటలు (ఏప్రిల్-మే)',
      'Season:': 'సీజన్:',
      'just now': 'ఇప్పుడే',
      'Select a crop to view prices': 'ధరలను చూడటానికి పంట ఎంచుకోండి',
      'In Season': 'సీజన్‌లో',
      'Off Season': 'సీజన్ వెలుపల',
      'Current Prices in': 'ప్రస్తుత ధరలు',
      'No prices available': 'ధరలు అందుబాటులో లేవు',
      'Try selecting another crop or check back later':
          'మరొక పంటను ఎంచుకోండి లేదా తర్వాత తనిఖీ చేయండి',
      'Arrival Date': 'రాక తేదీ',
      'AI Market Analysis': 'AI మార్కెట్ విశ్లేషణ',
      'Powered by Gemini 2.0': 'Gemini 2.0 ద్వారా శక్తివంతం',
      'Future Price Predictions': 'భవిష్యత్ ధర అంచనాలు',
      'AI-Powered Forecast': 'AI-ఆధారిత అంచనా',
      'Weather Impact Analysis': 'వాతావరణ ప్రభావ విశ్లేషణ',
      'Climate & Market Correlation': 'వాతావరణం & మార్కెట్ సంబంధం',
      'Next Season Recommendations': 'తదుపరి సీజన్ సిఫార్సులు',
      'Plan Ahead': 'ముందుగా ప్లాన్ చేయండి',
      'quintal': 'క్వింటాల్',
      'Could not get location. Please enable GPS or update your profile with village/city information.':
          'స్థానం పొందలేకపోయింది. దయచేసి GPS ప్రారంభించండి లేదా గ్రామం/నగర సమాచారంతో మీ ప్రొఫైల్ నవీకరించండి.',
      'Loading mandis...': 'మార్కెట్లు లోడ్ అవుతున్నాయి...',
      'Location not available': 'స్థానం అందుబాటులో లేదు',
      'Enable GPS or update profile':
          'GPS ప్రారంభించండి లేదా ప్రొఫైల్ నవీకరించండి',
      'No mandis found nearby': 'సమీపంలో మార్కెట్లు కనుగొనబడలేదు',
      'Try refreshing or check your location':
          'రిఫ్రెష్ చేయండి లేదా మీ స్థానాన్ని తనిఖీ చేయండి',
      'away': 'దూరంలో',
      'Timings': 'సమయాలు',
      'About': 'గురించి',
      'Weighing Scale': 'తూనిక పరికరం',
      'Real-time data': 'నిజ-సమయ డేటా',
      'Last updated': 'చివరి నవీకరణ',
      'Live market data from': 'లైవ్ మార్కెట్ డేటా',
      'mandis': 'మార్కెట్ల నుండి',
      'Opening Google Maps for': 'Google Maps తెరుస్తున్నాం',
      'Unable to open Google Maps': 'Google Maps తెరవలేకపోయాం',
      'Opening directions to': 'దిశలను తెరుస్తున్నాం',
      'Copy Link': 'లింక్ కాపీ చేయండి',
      'Calling': 'కాల్ చేస్తున్నాం',
      'Government API Data': 'ప్రభుత్వ API డేటా',
      'AI-Generated Estimates': 'AI-రూపొందించిన అంచనాలు',
      'Data from official agricultural markets':
          'అధికారిక వ్యవసాయ మార్కెట్ల నుండి డేటా',
      'Real-time AI predictions when government data unavailable':
          'ప్రభుత్వ డేటా అందుబాటులో లేనప్పుడు నిజ-సమయ AI అంచనాలు',
      'Generating AI analysis...': 'AI విశ్లేషణ సిద్ధం చేస్తున్నాం...',
      'Analyzing weather impact...': 'వాతావరణ ప్రభావం విశ్లేషిస్తున్నాం...',
      'Preparing predictions...': 'అంచనాలు సిద్ధం చేస్తున్నాం...',
      'Unable to generate prediction at this time. Please check your internet connection and try again.':
          'ఈ సమయంలో అంచనాను రూపొందించలేకపోయాం. దయచేసి మీ ఇంటర్నెట్ కనెక్షన్ తనిఖీ చేసి మళ్లీ ప్రయత్నించండి.',
      'Unable to generate future price predictions.':
          'భవిష్యత్ ధర అంచనాలను రూపొందించలేకపోయాం.',
      'Unable to generate season recommendations.':
          'సీజన్ సిఫార్సులను రూపొందించలేకపోయాం.',
      'Unable to generate weather impact analysis.':
          'వాతావరణ ప్రభావ విశ్లేషణ రూపొందించలేకపోయాం.',
      'Select Season': 'సీజన్ ఎంచుకోండి',
      'Season crops': 'సీజన్ పంటలు',
      'Data Source': 'డేటా మూలం',
      'Official': 'అధికారిక',
      'AI Estimate': 'AI అంచనా',
      'm': 'మీ',
      'now': 'ఇప్పుడు',
      'Closed now': 'ఇప్పుడు మూసివేయబడింది',
      'Details': 'వివరాలు',
      'Contact': 'సంప్రదించండి',
      // Offline Mode Screen
      'Sync Now': 'ఇప్పుడు సింక్ చేయండి',
      'Sync now': 'ఇప్పుడు సింక్ చేయండి',
      'Status:': 'స్థితి:',
      'Check': 'తనిఖీ చేయండి',
      'Last sync:': 'చివరి సింక్:',
      'Local cache:': 'స్థానిక క్యాష్:',
      'Retry failed': 'విఫలమైనది మళ్లీ ప్రయత్నించండి',
      'Add sample work': 'నమూనా పనిని జోడించండి',
      'Clear cache': 'క్యాష్ క్లియర్ చేయండి',
      'Settings': 'సెట్టింగ్‌లు',
      'Auto-sync on Wi‑Fi': 'Wi‑Fi లో ఆటో-సింక్',
      'Sync queued items automatically when on Wi‑Fi':
          'Wi‑Fi లో ఉన్నప్పుడు క్యూలో ఉన్న ఐటెంలను స్వయంచాలకంగా సింక్ చేయండి',
      'Allow cellular data': 'సెల్యులార్ డేటాను అనుమతించండి',
      'Permit sync over mobile networks':
          'మొబైల్ నెట్‌వర్క్‌ల ద్వారా సింక్‌ను అనుమతించండి',
      'Background sync': 'బ్యాక్‌గ్రౌండ్ సింక్',
      'Run periodic sync in background when permitted':
          'అనుమతించినప్పుడు బ్యాక్‌గ్రౌండ్‌లో ఆవర్తన సింక్‌ను రన్ చేయండి',
      'Online': 'ఆన్‌లైన్',
      'Offline': 'ఆఫ్‌లైన్',
      'Checking…': 'తనిఖీ చేస్తోంది…',
      'Never': 'ఎప్పుడూ లేదు',
      'Syncing…': 'సింక్ అవుతోంది…',
      'Done': 'పూర్తయింది',
      'Failed': 'విఫలమైంది',
      'Queue': 'క్యూ',
      'Failed Items': 'విఫలమైన ఐటెంలు',
      'Pending queue': 'పెండింగ్ క్యూ',
      'Failed items': 'విఫలమైన ఐటెంలు',
      'No pending items': 'పెండింగ్ ఐటెంలు లేవు',
      'No failed items': 'విఫలమైన ఐటెంలు లేవు',
      'You are offline. Connect to sync.':
          'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. సింక్ చేయడానికి కనెక్ట్ చేయండి.',
      'Sync complete. All items': 'సింక్ పూర్తయింది. అన్ని ఐటెంలు',
      'pending': 'పెండింగ్',
      'failed': 'విఫలమైంది',
      'Moved failed items back to queue.':
          'విఫలమైన ఐటెంలను క్యూకు తిరిగి తరలించారు.',
      'Local cache cleared.': 'స్థానిక క్యాష్ క్లియర్ చేయబడింది.',
      'Upload photo': 'ఫోటో అప్‌లోడ్ చేయండి',
      'Save field note': 'ఫీల్డ్ నోట్ సేవ్ చేయండి',
      'Sync analytics': 'అనలిటిక్స్ సింక్ చేయండి',
      'MB': 'MB',
      'min ago': 'నిమిషాల క్రితం',
      '…and more': '…మరియు మరిన్ని',
      'Available Offline Features': 'అందుబాటులో ఉన్న ఆఫ్‌లైన్ ఫీచర్లు',
      '✓ Full Offline Support': '✓ పూర్తి ఆఫ్‌లైన్ మద్దతు',
      '⚡ Requires Internet Connection': '⚡ ఇంటర్నెట్ కనెక్షన్ అవసరం',
      'Crop Database': 'పంట డేటాబేస్',
      'Browse 94 crops with NPK calculator, growth stages, diseases & farming tips':
          'NPK కాలిక్యులేటర్, పెరుగుదల దశలు, వ్యాధులు మరియు వ్యవసాయ చిట్కాలతో 94 పంటలను బ్రౌజ్ చేయండి',
      'Weather Cache': 'వాతావరణ క్యాష్',
      'View previously loaded weather data when offline':
          'ఆఫ్‌లైన్‌లో ఉన్నప్పుడు గతంలో లోడ్ చేసిన వాతావరణ డేటాను వీక్షించండి',
      'Local Data Storage': 'స్థానిక డేటా నిల్వ',
      'Access SharedPreferences & locally cached information':
          'SharedPreferences మరియు స్థానికంగా క్యాష్ చేసిన సమాచారాన్ని యాక్సెస్ చేయండి',
      'NPK calculations for 94 crops, acre/gunta conversions - fully offline':
          '94 పంటల కోసం NPK లెక్కలు, ఎకరం/గుంట మార్పులు - పూర్తిగా ఆఫ్‌లైన్',
      'Browse schemes, facilities & machinery info completely offline':
          'పథకాలు, సౌకర్యాలు మరియు యంత్రాల సమాచారాన్ని పూర్తిగా ఆఫ్‌లైన్‌లో బ్రౌజ్ చేయండి',
      'Finance & Insurance Info': 'ఫైనాన్స్ మరియు భీమా సమాచారం',
      'Browse schemes, EMI calculator & insurance plans offline':
          'పథకాలు, EMI కాలిక్యులేటర్ మరియు భీమా ప్రణాళికలను ఆఫ్‌లైన్‌లో బ్రౌజ్ చేయండి',
      'Pests & Diseases (AI)': 'తెగుళ్లు మరియు వ్యాధులు (AI)',
      'Stage-wise disease info for 94 crops - uses Gemini AI, needs internet':
          '94 పంటల కోసం దశవారీ వ్యాధి సమాచారం - Gemini AI ఉపయోగిస్తుంది, ఇంటర్నెట్ అవసరం',
      'Pest Forecasting': 'తెగులు సూచన',
      'AI pest predictions with weather data - uses Gemini & OpenWeather API':
          'వాతావరణ డేటాతో AI తెగులు అంచనాలు - Gemini మరియు OpenWeather API ఉపయోగిస్తుంది',
      'AI soil analysis & recommendations - uses Gemini AI, save to Firestore':
          'AI నేల విశ్లేషణ మరియు సిఫారసులు - Gemini AI ఉపయోగిస్తుంది, Firestore కు సేవ్ చేయండి',
      'AI Chatbot': 'AI చాట్‌బాట్',
      'View chat history offline, new queries need Gemini AI':
          'చాట్ చరిత్రను ఆఫ్‌లైన్‌లో వీక్షించండి, కొత్త ప్రశ్నలకు Gemini AI అవసరం',
      'Voice Assistant (Hey Agro AI)': 'వాయిస్ అసిస్టెంట్ (Hey Agro AI)',
      'Speech recognition & Gemini AI responses - needs internet for Q&A':
          'స్పీచ్ రికగ్నిషన్ మరియు Gemini AI ప్రతిస్పందనలు - Q&A కొరకు ఇంటర్నెట్ అవసరం',
      'Camera works offline, but image analysis requires Gemini API':
          'కెమెరా ఆఫ్‌లైన్‌లో పనిచేస్తుంది, కానీ చిత్ర విశ్లేషణకు Gemini API అవసరం',
      'AI Detection Analysis': 'AI డిటెక్షన్ విశ్లేషణ',
      'View past results offline, new detections require internet':
          'గత ఫలితాలను ఆఫ్‌లైన్‌లో వీక్షించండి, కొత్త డిటెక్షన్‌లకు ఇంటర్నెట్ అవసరం',
      'AI Crop Search': 'AI పంట శోధన',
      'Database mode works offline (94 crops), AI generation needs internet':
          'డేటాబేస్ మోడ్ ఆఫ్‌లైన్‌లో పనిచేస్తుంది (94 పంటలు), AI జనరేషన్‌కు ఇంటర్నెట్ అవసరం',
      'Generate stage-wise plans with Gemini AI, save to Firestore - needs internet':
          'Gemini AI తో దశవారీ ప్రణాళికలను రూపొందించండి, Firestore కు సేవ్ చేయండి - ఇంటర్నెట్ అవసరం',
      'Community Posts': 'కమ్యూనిటీ పోస్ట్‌లు',
      'Draft posts offline, view/publish requires Firestore':
          'ఆఫ్‌లైన్‌లో డ్రాఫ్ట్ పోస్ట్‌లు, వీక్షించడం/ప్రచురించడం Firestore అవసరం',
      'Weather Intelligence': 'వాతావరణ తెలివితేటలు',
      'Real-time weather from OpenWeather API - needs connection':
          'OpenWeather API నుండి నిజ-సమయ వాతావరణం - కనెక్షన్ అవసరం',
      'Crop Management': 'పంట నిర్వహణ',
      'View local fields offline, sync with Firebase needs internet':
          'స్థానిక పొలాలను ఆఫ్‌లైన్‌లో వీక్షించండి, Firebase తో సింక్ చేయడానికి ఇంటర్నెట్ అవసరం',
      'Agri Store (Product Catalog)': 'ఆగ్రి స్టోర్ (ఉత్పత్తి కేటలాగ్)',
      'Browse 200+ products offline, place orders needs internet':
          '200+ ఉత్పత్తులను ఆఫ్‌లైన్‌లో బ్రౌజ్ చేయండి, ఆర్డర్లు ఇవ్వడానికి ఇంటర్నెట్ అవసరం',
      'Nearby Stores & Map': 'సమీపంలోని దుకాణాలు మరియు మ్యాప్',
      'Google Maps & Places API for real-time store locations - needs internet':
          'నిజ-సమయ స్టోర్ స్థానాల కోసం Google Maps మరియు Places API - ఇంటర్నెట్ అవసరం',
      'Tip: All data entered offline will automatically sync when connection is restored':
          'చిట్కా: ఆఫ్‌లైన్‌లో నమోదు చేసిన మొత్తం డేటా కనెక్షన్ పునరుద్ధరించినప్పుడు స్వయంచాలకంగా సింక్ అవుతుంది',
      'Core features work fully offline. When internet is available, background sync will upload drafts and fetch recommendations.':
          'ప్రధాన ఫీచర్లు పూర్తిగా ఆఫ్‌లైన్‌లో పనిచేస్తాయి. ఇంటర్నెట్ అందుబాటులో ఉన్నప్పుడు, బ్యాక్‌గ్రౌండ్ సింక్ డ్రాఫ్ట్‌లను అప్‌లోడ్ చేస్తుంది మరియు సిఫారసులను తెస్తుంది.',

      // Pest Forecasting Screen
      'Smart Pest Management': 'స్మార్ట్ చీడపురుగుల నిర్వహణ',
      'AI Detection': 'AI గుర్తింపు',
      'Dashboard': 'డాష్‌బోర్డ్',
      'Detection History': 'గుర్తింపు చరిత్ర',
      'View your past pest detections and treatments here.':
          'మీ గత చీడపురుగుల గుర్తింపులు మరియు చికిత్సలను ఇక్కడ చూడండి.',
      'How to Use': 'ఎలా ఉపయోగించాలి',
      '1. AI Detection': '1. AI గుర్తింపు',
      'Take photos of affected plants for instant pest identification.':
          'తక్షణ చీడపురుగుల గుర్తింపు కోసం ప్రభావిత మొక్కల ఫోటోలు తీయండి.',
      '2. Dashboard': '2. డాష్‌బోర్డ్',
      'Monitor pest risk levels and get alerts.':
          'చీడపురుగుల ప్రమాద స్థాయిలను పర్యవేక్షించండి మరియు హెచ్చరికలను పొందండి.',
      '3. Treatment Guide': '3. చికిత్స మార్గదర్శి',
      'Get treatment recommendations for common pests.':
          'సాధారణ చీడపురుగులకు చికిత్స సిఫారసులను పొందండి.',
      '4. Prevention Calendar': '4. నివారణ క్యాలెండర్',
      'Follow seasonal pest prevention schedule.':
          'కాలానుగుణ చీడపురుగుల నివారణ షెడ్యూల్‌ను అనుసరించండి.',
      '5. Organic Control': '5. సేంద్రీయ నియంత్రణ',
      'Learn natural pest control methods.':
          'సహజ చీడపురుగుల నియంత్రణ పద్ధతులను నేర్చుకోండి.',
      'Loading...': 'లోడ్ అవుతోంది...',
      'Error taking photo:': 'ఫోటో తీయడంలో లోపం:',
      'Error picking image:': 'చిత్రం ఎంచుకోవడంలో లోపం:',
      'AI-Powered Pest Detection': 'AI-ఆధారిత చీడపురుగుల గుర్తింపు',
      'Instant pest identification with treatment recommendations':
          'చికిత్స సిఫారసులతో తక్షణ చీడపురుగుల గుర్తింపు',
      '95% Accuracy': '95% ఖచ్చితత్వం',
      'Instant Results': 'తక్షణ ఫలితాలు',
      'AI is identifying pests and diseases':
          'AI చీడపురుగులు మరియు వ్యాధులను గుర్తిస్తోంది',
      'Analysis Results': 'విశ్లేషణ ఫలితాలు',
      'Failed to speak:': 'మాట్లాడటం విఫలమైంది:',
      'Capture Image': 'చిత్రాన్ని క్యాప్చర్ చేయండి',
      'Take a clear photo of the affected plant parts':
          'ప్రభావిత మొక్క భాగాల స్పష్టమైన ఫోటో తీయండి',
      'AI Analysis': 'AI విశ్లేషణ',
      'Our AI identifies pests, diseases, and damage severity':
          'మా AI చీడపురుగులు, వ్యాధులు మరియు నష్టం తీవ్రతను గుర్తిస్తుంది',
      'Get Treatment': 'చికిత్స పొందండి',
      'Receive instant treatment and prevention recommendations':
          'తక్షణ చికిత్స మరియు నివారణ సిఫారసులను స్వీకరించండి',
      'Current Pest Risk Level': 'ప్రస్తుత చీడపురుగుల ప్రమాద స్థాయి',
      'Based on current weather conditions':
          'ప్రస్తుత వాతావరణ పరిస్థితుల ఆధారంగా',
      'Detections': 'గుర్తింపులు',
      'Alerts': 'హెచ్చరికలు',
      'Treatments': 'చికిత్సలు',
      'This Week': 'ఈ వారం',
      'Seasonal Pests in Your Area': 'మీ ప్రాంతంలో కాలానుగుణ చీడపురుగులు',
      'Fall Armyworm': 'ఫాల్ ఆర్మీవార్మ్',
      'Maize, Rice': 'మొక్కజొన్న, వరి',
      'Leaf Folder': 'లీఫ్ ఫోల్డర్',
      'Rice, Wheat': 'వరి, గోధుమ',
      'Stem Borer': 'కాండం తొలుచు పురుగు',
      'Rice, Sugarcane': 'వరి, చెరకు',
      'Aphids': 'అఫిడ్స్',
      'Tomato, Cotton': 'టమోటా, పత్తి',
      'Whitefly': 'తెల్ల ఈగ',
      'Tomato, Chili': 'టమోటా, మిరపకాయ',
      'Thrips': 'థ్రిప్స్',
      'Onion, Cotton': 'ఉల్లిపాయ, పత్తి',
      'Wheat, Mustard': 'గోధుమ, ఆవాలు',
      'Pod Borer': 'పాడ్ బోరర్',
      'Chickpea, Pigeon pea': 'శనగ, కందిపప్పు',
      'Leaf Miner': 'లీఫ్ మైనర్',
      'Tomato, Potato': 'టమోటా, బంగాళదుంప',
      'Severity:': 'తీవ్రత:',
      'Affected:': 'ప్రభావితం:',
      'Weather Impact': 'వాతావరణ ప్రభావం',
      'Temperature:': 'ఉష్ణోగ్రత:',
      'Humidity:': 'తేమ:',
      'Wind:': 'గాలి:',
      'Loading real-time data...': 'నిజ-సమయ డేటా లోడ్ అవుతోంది...',
      'HIGH': 'ఎక్కువ',
      'MEDIUM': 'మధ్యస్థం',
      'LOW': 'తక్కువ',
      'Loading weather data...': 'వాతావరణ డేటా లోడ్ అవుతోంది...',
      'High humidity and warm temperature - Ideal for fungal diseases. Apply preventive fungicides.':
          'అధిక తేమ మరియు వెచ్చని ఉష్ణోగ్రత - శిలీంధ్ర వ్యాధులకు అనువైనది. నివారణ శిలీంధ్ర నాశిని వర్తించండి.',
      'Very high humidity increases pest and disease risk. Monitor crops closely.':
          'చాలా ఎక్కువ తేమ చీడపురుగుల మరియు వ్యాధి ప్రమాదాన్ని పెరుగుతుంది. పంటలను నిశితంగా పర్యవేక్షించండి.',
      'Recent heavy rain may increase pest activity. Inspect crops for damage.':
          'ఇటీవలి భారీ వర్షం చీడపురుగుల కార్యాచరణను పెంచవచ్చు. నష్టం కోసం పంటలను తనిఖీ చేయండి.',
      'High winds detected. Delay pesticide application to avoid drift.':
          'అధిక గాలులు గుర్తించబడ్డాయి. కొట్టుకుపోవడం నివారించడానికి పురుగుమందు అనువర్తనాన్ని ఆలస్యం చేయండి.',
      'Very high temperature may stress crops. Maintain adequate irrigation.':
          'చాలా ఎక్కువ ఉష్ణోగ్రత పంటలకు ఒత్తిడి కలిగిస్తుంది. తగిన నీటిపారుదల నిర్వహించండి.',
      'Dry conditions with low wind - Good time for pesticide application.':
          'తక్కువ గాలితో పొడి పరిస్థితులు - పురుగుమందు అనువర్తనకు మంచి సమయం.',
      'Weather conditions are favorable. Continue regular crop monitoring.':
          'వాతావరణ పరిస్థితులు అనుకూలంగా ఉన్నాయి. నియమిత పంట పర్యవేక్షణ కొనసాగించండి.',
      'Common Pest Treatments': 'సాధారణ చీడపురుగుల చికిత్సలు',
      'Curled leaves, sticky honeydew, stunted growth':
          'ముడుచుకున్న ఆకులు, జిగురు తేనెటీగ, బాధపడిన పెరుగుదల',
      'Imidacloprid 17.8% SL @ 0.3 ml/liter':
          'ఇమిడాక్లోప్రిడ్ 17.8% SL @ 0.3 ml/లీటర్',
      'Neem oil spray @ 5 ml/liter': 'వేప నూనె స్ప్రే @ 5 ml/లీటర్',
      'Yellow sticky traps, remove affected parts':
          'పసుపు అంటుకునే ఉచ్చులు, ప్రభావిత భాగాలను తొలగించండి',
      'Yellow leaves, sooty mold, premature leaf drop':
          'పసుపు ఆకులు, మసి శిలీంధ్రం, అకాల ఆకు రాలడం',
      'Thiamethoxam 25% WG @ 0.2 gm/liter': 'థయామెథాక్సం 25% WG @ 0.2 gm/లీటర్',
      'Garlic-chili spray, neem cake': 'వెల్లుల్లి-మిరపకాయ స్ప్రే, వేప కేక్',
      'Use sticky traps, maintain field hygiene':
          'అంటుకునే ఉచ్చులు ఉపయోగించండి, పొలం పరిశుభ్రత నిర్వహించండి',
      'Holes in leaves, frass presence, damaged fruits':
          'ఆకులలో రంధ్రాలు, మలం ఉనికి, దెబ్బతిన్న పండ్లు',
      'Chlorantraniliprole 18.5% SC @ 0.3 ml/liter':
          'క్లోరాంట్రానిలిప్రోల్ 18.5% SC @ 0.3 ml/లీటర్',
      'Bt spray, bird perches, hand picking':
          'Bt స్ప్రే, పక్షి కూర్చునే స్థలం, చేతితో ఎంచుకోవడం',
      'Early sowing, pheromone traps': 'ప్రారంభ విత్తనం, ఫెరోమోన్ ఉచ్చులు',
      'Late Blight': 'లేట్ బ్లైట్',
      'Water-soaked lesions, white mold, rapid spread':
          'నీరు నానిన గాయాలు, తెల్ల శిలీంధ్రం, వేగవంతమైన వ్యాప్తి',
      'Mancozeb 75% WP @ 2.5 gm/liter': 'మాంకోజెబ్ 75% WP @ 2.5 gm/లీటర్',
      'Bordeaux mixture, proper drainage': 'బోర్డో మిశ్రమం, సరైన నీటి నిర్వహణ',
      'Remove infected plants, avoid overhead irrigation':
          'సోకిన మొక్కలను తొలగించండి, పైన నుండి నీటిపారుదల నివారించండి',
      '💊 Chemical Treatment': '💊 రసాయన చికిత్స',
      '🌱 Organic Treatment': '🌱 సేంద్రీయ చికిత్స',
      '🛡️ Preventive Measures': '🛡️ నివారణ చర్యలు',
      'Seasonal Pest Prevention Schedule':
          'కాలానుగుణ చీడపురుగుల నివారణ షెడ్యూల్',
      'January - March (Rabi Season)': 'జనవరి - మార్చి (రబీ సీజన్)',
      'Install yellow sticky traps for whitefly monitoring':
          'తెల్ల ఈగ పర్యవేక్షణ కోసం పసుపు అంటుకునే ఉచ్చులు ఏర్పాటు చేయండి',
      'Apply neem cake @ 200 kg/ha before sowing':
          'విత్తడానికి ముందు వేప కేక్ @ 200 kg/ha వర్తింపజేయండి',
      'Deep plowing to expose hibernating pests':
          'శీతనిద్రలో ఉన్న చీడపురుగులను బహిర్గతం చేయడానికి లోతైన దున్నుట',
      'Remove crop residues to reduce pest breeding':
          'చీడపురుగుల సంతానోత్పత్తి తగ్గించడానికి పంట అవశేషాలను తొలగించండి',
      'April - June (Summer)': 'ఏప్రిల్ - జూన్ (వేసవి)',
      'Deep summer plowing to kill soil pests':
          'మట్టి చీడపురుగులను చంపడానికి లోతైన వేసవి దున్నుట',
      'Clean field borders and remove weeds':
          'పొలం సరిహద్దులు శుభ్రం చేయండి మరియు కలుపు మొక్కలను తొలగించండి',
      'Store seeds with neem leaves': 'వేప ఆకులతో విత్తనాలను నిల్వ చేయండి',
      'Set up light traps for moth monitoring':
          'చిమ్మట పర్యవేక్షణ కోసం కాంతి ఉచ్చులు ఏర్పాటు చేయండి',
      'July - September (Kharif/Monsoon)':
          'జులై - సెప్టెంబర్ (ఖరీఫ్/వర్షాకాలం)',
      'Install pheromone traps @ 12/ha':
          'ఫెరోమోన్ ఉచ్చులు @ 12/ha ఏర్పాటు చేయండి',
      'Weekly scouting for pest eggs and larvae':
          'చీడపురుగుల గుడ్లు మరియు లార్వాల కోసం వారపు శోధన',
      'Apply Bt spray for caterpillar control':
          'గొంగళి పురుగుల నియంత్రణ కోసం Bt స్ప్రే వర్తింపజేయండి',
      'Maintain proper drainage to reduce diseases':
          'వ్యాధులను తగ్గించడానికి సరైన నీటి నిర్వహణ నిర్వహించండి',
      'October - December (Post-Monsoon)': 'అక్టోబర్ - డిసెంబర్ (వర్షానంతర)',
      'Harvest crop residues immediately': 'పంట అవశేషాలను వెంటనే కోయండి',
      'Spray Bordeaux mixture for disease prevention':
          'వ్యాధి నివారణ కోసం బోర్డో మిశ్రమాన్ని స్ప్రే చేయండి',
      'Set up bird perches @ 25/ha':
          'పక్షి కూర్చునే స్థలం @ 25/ha ఏర్పాటు చేయండి',
      'Apply organic mulch to suppress weeds':
          'కలుపు మొక్కలను అణిచివేయడానికి సేంద్రీయ మల్చ్ వర్తింపజేయండి',
      'Natural Pest Control Methods': 'సహజ చీడపురుగుల నియంత్రణ పద్ధతులు',
      'Neem-Based Solutions': 'వేప-ఆధారిత పరిష్కారాలు',
      'Neem oil spray': 'వేప నూనె స్ప్రే',
      '• Mix 5 ml neem oil + 1 ml liquid soap per liter\n• Shake well before use':
          '• 5 ml వేప నూనె + 1 ml ద్రవ సబ్బు ప్రతి లీటర్‌కు కలపండి\n• ఉపయోగించే ముందు బాగా కదిలించండి',
      'Spray early morning or evening on both sides of leaves':
          'ఉదయం లేదా సాయంత్రం ఆకుల రెండు వైపులా స్ప్రే చేయండి',
      'Effective against aphids, whitefly, mites':
          'అఫిడ్స్, తెల్ల ఈగ, పురుగులకు వ్యతిరేకంగా ప్రభావవంతం',
      'Apply every 7-10 days': 'ప్రతి 7-10 రోజులకు వర్తింపజేయండి',
      'Botanical Extracts': 'వృక్షశాస్త్ర సారాంశాలు',
      'Garlic-Chili spray': 'వెల్లుల్లి-మిరపకాయ స్ప్రే',
      '• Crush 100g garlic + 100g green chili\n• Soak in 1 liter water overnight\n• Strain and dilute 1:10':
          '• 100g వెల్లుల్లి + 100g పచ్చి మిరపకాయ నలగగొట్టండి\n• 1 లీటర్ నీటిలో రాత్రిపూట నానబెట్టండి\n• వడకండి మరియు 1:10 పలుచగా చేయండి',
      'Spray directly on pests': 'చీడపురుగులపై నేరుగా స్ప్రే చేయండి',
      'Repels aphids, caterpillars, beetles':
          'అఫిడ్స్, గొంగళి పురుగులు, బీటిల్స్‌ను తరిమివేస్తుంది',
      'Weekly application': 'వారపు అనువర్తన',
      'Biological Control': 'జీవసంబంధ నియంత్రణ',
      'Beneficial insects': 'ప్రయోజనకరమైన కీటకాలు',
      '• Introduce ladybugs for aphid control\n• Use Trichogramma wasps for egg parasitism\n• Attract lacewings with flowering plants':
          '• అఫిడ్ నియంత్రణ కోసం లేడీబగ్స్‌ను పరిచయం చేయండి\n• గుడ్డు పరాన్నజీవి కోసం ట్రైకోగ్రామ్మా కందిరీగలను ఉపయోగించండి\n• పువ్వుల మొక్కలతో లేస్‌వింగ్స్‌ను ఆకర్షించండి',
      'Release during early morning': 'తెల్లవారుజామున విడుదల చేయండి',
      'Long-term pest suppression': 'దీర్ఘకాలిక చీడపురుగుల అణిచివేత',
      'Release at pest onset': 'చీడపురుగుల ప్రారంభంలో విడుదల చేయండి',
      'Cultural Practices': 'సాంస్కృతిక అభ్యాసాలు',
      'Trap cropping & intercropping': 'ట్రాప్ క్రాపింగ్ మరియు ఇంటర్‌క్రాపింగ్',
      '• Plant marigold borders\n• Intercrop with coriander, fennel\n• Use mustard as trap crop':
          '• మార్గోల్డ్ సరిహద్దులు నాటండి\n• కొత్తిమీర, సోంపులతో అంతర పంట\n• ఆవాలును ట్రాప్ పంటగా ఉపయోగించండి',
      'Plant at field borders': 'పొలం సరిహద్దుల వద్ద నాటండి',
      'Diverts pests from main crop':
          'ప్రధాన పంట నుండి చీడపురుగులను మళ్లిస్తుంది',
      'Every season': 'ప్రతి సీజన్',
      'Physical Controls': 'భౌతిక నియంత్రణలు',
      'Traps and barriers': 'ఉచ్చులు మరియు అడ్డంకులు',
      '• Yellow sticky traps @ 12/ha\n• Light traps for night-flying moths\n• Bird perches @ 25/ha':
          '• పసుపు అంటుకునే ఉచ్చులు @ 12/ha\n• రాత్రి ఎగిరే చిమ్మటల కోసం కాంతి ఉచ్చులు\n• పక్షి కూర్చునే స్థలం @ 25/ha',
      'Install before pest emergence':
          'చీడపురుగుల ఆవిర్భావానికి ముందు ఏర్పాటు చేయండి',
      'Reduces pest population': 'చీడపురుగుల జనాభాను తగ్గిస్తుంది',
      'Replace weekly': 'వారానికోసారి మార్చండి',
      '🔬 Preparation': '🔬 తయారీ',
      '🎯 Application': '🎯 అనువర్తన',
      '✅ Effectiveness': '✅ ప్రభావం',
      '📅 Frequency': '📅 ఫ్రీక్వెన్సీ',

      // Disease Detail Screen
      'Get AI-Powered Diagnosis': 'AI-ఆధారిత రోగ నిర్ధారణ పొందండి',
      'Take a photo of your crop for instant disease identification':
          'తక్షణ వ్యాధి గుర్తింపు కోసం మీ పంట ఫోటో తీయండి',

      // Pests and Diseases Screen
      'Pests & diseases': 'చీడపురుగులు మరియు రోగాలు',
      'Diseases By Stage': 'దశ ప్రకారం రోగాలు',
      'All pests and diseases that might appear in your crop at different stages.':
          'వివిధ దశలల్లో మీ పంటలో కనిపించే అన్ని చీడపురుగులు మరియు రోగాలు.',
      'Seedling Stage': 'బీజ దశ',
      'Vegetative Stage': 'సస్య దశ',
      'Flowering Stage': 'పూవులు దశ',
      'Fruiting Stage': 'ఫల దశ',
      'Harvesting Stage': 'కోత దశ',
      'Loading disease information...': 'రోగ సమాచారం లోడ్ అవుతోంది...',
      'Failed to load diseases': 'రోగాలను లోడ్ చేయడం విఫలమైంది',
      'No disease data available': 'రోగ డేటా అందుబాటులో లేదు',
      'Tap for details': 'వివరాల కోసం ట్యాప్ చేయండి',
      'Crop diagnosis': 'పంట రోగ నిర్ధారణ',
      'Identify your crop\'s issue in a few seconds':
          'కొన్ని సెకన్లలో మీ పంట సమస్యను గుర్తించండి',
      'Quickly identify the exact problem with your crop.':
          'మీ పంటతో ఉన్న సరియైన సమస్యను వేగంగా గుర్తించండి.',
      'Start Diagnosis': 'రోగనిర్ధారణ ప్రారంభించండి',
      'Start Crop Diagnosis': 'పంట రోగనిర్ధారణ ప్రారంభించండి',
      'This will open the camera to capture images of your crop for AI-powered disease identification.':
          'AI-ఆధారిత రోగ గుర్తింపు కోసం మీ పంట చిత్రాలను క్యాప్చర్ చేయడానికి ఇది కెమెరాను తెరుస్తుంది.',

      // Pests Diseases Alerts Screen - Telugu
      'Pest & Disease Management': 'చీడపురుగులు మరియు రోగ నిర్వహణ',
      'Active Alerts': 'చురుకుగా హెచ్చరికలు',
      'Current Risk Level': 'ప్రస్తుత ప్రమాద స్థాయి',
      'No active weather alerts. Conditions are favorable.':
          'క్రియాశీల వాతావరణ హెచ్చరికలు లేవు. పరిస్థితులు అనుకూలంగా ఉన్నాయి.',
      'Weather-Based Alerts': 'వాతావరణ-ఆధారిత హెచ్చరికలు',
      'Seasonal Alerts': 'కాలానుగుణ హెచ్చరికలు',
      'Select Your Crop': 'మీ పంటను ఎంచుకోండి',
      'Common Pests & Diseases in ': 'సాధారణ చీడపురుగులు మరియు రోగాలు ',
      'Pest Identification Tips': 'చీడపురుగు గుర్తింపు చిట్కాలు',
      'Check the underside of leaves for eggs and larvae':
          'గుడ్లు మరియు లార్వా కోసం ఆకుల దిగువ భాగాన్ని తనిఖీ చేయండి',
      'Look for feeding damage patterns on leaves and stems':
          'ఆకులు మరియు కాండాల మీద ఆహార నష్టం నమూనాలను చూడండి',
      'Observe plant wilting or discoloration':
          'మొక్క వాడిపోవడం లేదా రంగు మార్పును గమనించండి',
      'Take photos for comparison with pest guides':
          'చీడపురుగు గైడ్‌లతో పోలిక కోసం ఫోటోలు తీయండి',
      'Monitor at different times (morning, evening)':
          'వివిధ సమయాలలో పర్యవేక్షించండి (ఉదయం, సాయంత్రం)',
      'Use sticky traps for small flying insects':
          'చిన్న ఎగిరే కీటకాల కోసం అంటుకునే ఉచ్చులను ఉపయోగించండి',
      'Scout twice per week': 'వారానికి రెండుసార్లు పరిశీలించండి',
      'Scout 2-3 times per week': 'వారానికి 2-3 సార్లు పరిశీలించండి',
      'Scout daily (critical period)':
          'రోజువారీ పరిశీలించండి (క్లిష్టమైన కాలం)',
      'Grain Filling': 'ధాన్యం నింపడం',
      'Scout 3 times per week': 'వారానికి 3 సార్లు పరిశీలించండి',
      'Best time: Early morning (6-9 AM) or late evening (4-6 PM)':
          'ఉత్తమ సమయం: తెల్లవారుజామున (6-9 AM) లేదా సాయంత్రం (4-6 PM)',
      'Showing treatments for: ': 'చికిత్సలు చూపుతోంది: ',
      'Treatment Methods': 'చికిత్సా పద్ధతులు',
      'Choose the right treatment based on severity and preferences':
          'తీవ్రత మరియు ప్రాధాన్యతల ఆధారంగా సరైన చికిత్సను ఎంచుకోండి',
      'Cultural Control': 'సాంస్కృతిక నియంత్రణ',
      'Crop rotation to break pest life cycles':
          'చీడపురుగు జీవన చక్రాలను విచ్ఛిన్నం చేయడానికి పంట మార్పిడి',
      'Proper field sanitation and weed removal':
          'సరైన పొలం పరిశుభ్రత మరియు కలుపు తొలగింపు',
      'Maintain optimal plant spacing for air circulation':
          'గాలి ప్రసరణ కోసం సరైన మొక్క అంతరాన్ని నిర్వహించండి',
      'Remove and destroy infected plants':
          'సోకిన మొక్కలను తొలగించండి మరియు నాశనం చేయండి',
      'Use certified disease-free seeds':
          'ధృవీకరించబడిన రోగ-రహిత విత్తనాలను ఉపయోగించండి',
      'Adjust planting time to avoid peak pest periods':
          'గరిష్ట చీడపురుగు కాలాలను నివారించడానికి నాటడం సమయాన్ని సర్దుబాటు చేయండి',
      'Best for: Prevention and long-term management':
          'ఉత్తమం: నివారణ మరియు దీర్ఘకాలిక నిర్వహణ',
      'Release natural predators (ladybugs, parasitic wasps)':
          'సహజ వేటాడే జంతువులను విడుదల చేయండి (లేడీబగ్‌లు, పరాన్నజీవి కందిరీగలు)',
      'Use Bacillus thuringiensis (Bt) for caterpillars':
          'గొంగళి పురుగుల కోసం బాసిలస్ థురింజెన్సిస్ (Bt) ఉపయోగించండి',
      'Apply Trichoderma for soil-borne diseases':
          'మట్టి ద్వారా వ్యాపించే రోగాల కోసం ట్రైకోడెర్మా వర్తించండి',
      'Introduce beneficial nematodes':
          'ప్రయోజనకరమైన నెమటోడ్‌లను పరిచయం చేయండి',
      'Use neem-based products': 'వేప-ఆధారిత ఉత్పత్తులను ఉపయోగించండి',
      'Apply bio-pesticides from agricultural stores':
          'వ్యవసాయ స్టోర్ల నుండి జీవ-పురుగుమందులను వర్తించండి',
      'Best for: Organic farming and early-stage infestations':
          'ఉత్తమం: సేంద్రీయ వ్యవసాయం మరియు ప్రారంభ దశ సోకడం',
      'Chemical Control': 'రసాయన నియంత్రణ',
      'Use only when pest population exceeds economic threshold':
          'చీడపురుగు జనాభా ఆర్థిక పరిమితిని మించినప్పుడు మాత్రమే ఉపయోగించండి',
      'Follow recommended dosage strictly':
          'సిఫార్సు చేయబడిన మోతాదును కఠినంగా అనుసరించండి',
      'Rotate different chemical groups to avoid resistance':
          'నిరోధకతను నివారించడానికి వివిధ రసాయన సమూహాలను తిప్పండి',
      'Observe Pre-Harvest Interval (PHI) period':
          'పూర్వ-పంట మధ్యంతర (PHI) కాలాన్ని పాటించండి',
      'Wear protective equipment during application':
          'అన్వయించే సమయంలో రక్షణ పరికరాలను ధరించండి',
      'Best for: Severe infestations requiring quick action':
          'ఉత్తమం: త్వరిత చర్య అవసరమయ్యే తీవ్రమైన సోకడం',
      'Always consult agricultural expert before chemical use':
          'రసాయన ఉపయోగం ముందు ఎల్లప్పుడూ వ్యవసాయ నిపుణులను సంప్రదించండి',
      'Recommended Sequence:': 'సిఫార్సు చేయబడిన క్రమం:',
      'Start with cultural control methods':
          'సాంస్కృతిక నియంత్రణ పద్ధతులతో ప్రారంభించండి',
      'Add biological control if needed':
          'అవసరమైతే జీవసంబంధ నియంత్రణను జోడించండి',
      'Use chemicals only as last resort':
          'చివరి ప్రత్యామన్నంగా మాత్రమే రసాయనాలను ఉపయోగించండి',
      'Monitor effectiveness and adjust':
          'ప్రభావాన్ని పర్యవేక్షించండి మరియు సర్దుబాటు చేయండి',
      '💡 Tip: Combining methods is more effective than relying on one approach':
          '💡 చిట్కా: ఒక విధానంపై ఆధారపడటం కంటే పద్ధతులను కలపడం మరింత ప్రభావవంతంగా ఉంటుంది',
      'Wear protective gear (mask, gloves, long sleeves)':
          'రక్షణ గేర్ ధరించండి (ముసుగు, చేతి తొడుగులు, పొడవాటి చేతులు)',
      'Never eat, drink, or smoke during application':
          'అన్వయించే సమయంలో ఎప్పుడూ తినవద్దు, త్రాగవద్దు లేదా పొగ త్రాగవద్దు',
      'Store pesticides safely away from children and animals':
          'పురుగుమందులను పిల్లలు మరియు జంతువుల నుండి దూరంగా సురక్షితంగా నిల్వ చేయండి',
      'Dispose of empty containers properly':
          'ఖాళీ కంటైనర్లను సరిగ్గా పారవేయండి',
      'Follow label instructions exactly':
          'లేబుల్ సూచనలను ఖచ్చితంగా అనుసరించండి',
      'Observe re-entry intervals after spraying':
          'పిచికారీ తర్వాత తిరిగి ప్రవేశ మధ్యంతరాలను పాటించండి',
      'Wash hands and clothes thoroughly after use':
          'ఉపయోగం తర్వాత చేతులు మరియు బట్టలను పూర్తిగా కడగండి',
      'Prevention & Best Practices': 'నివారణ మరియు ఉత్తమ పద్ధతులు',
      'Proactive measures to keep your crops healthy':
          'మీ పంటలను ఆరోగ్యంగా ఉంచడానికి క్రియాశీల చర్యలు',
      'Monitor crops regularly for early pest detection':
          'ప్రారంభ చీడపురుగు గుర్తింపు కోసం పంటలను క్రమం తప్పకుండా పర్యవేక్షించండి',
      'Use biological control methods when possible':
          'సాధ్యమైనప్పుడు జీవసంబంధ నియంత్రణ పద్ధతులను ఉపయోగించండి',
      'Rotate crops to break pest cycles':
          'చీడపురుగు చక్రాలను విచ్ఛిన్నం చేయడానికి పంటలను తిప్పండి',
      'Maintain field hygiene and remove crop residues':
          'పొలం పరిశుభ్రతను నిర్వహించండి మరియు పంట అవశేషాలను తొలగించండి',
      'Use resistant crop varieties': 'నిరోధక పంట రకాలను ఉపయోగించండి',
      'Weather-Based Precautions': 'వాతావరణ-ఆధారిత జాగ్రత్తలు',
      'High humidity increases fungal disease risk':
          'అధిక తేమ శిలీంధ్ర రోగ ప్రమాదాన్ని పెంచుతుంది',
      'Warm temperatures favor pest reproduction':
          'వెచ్చని ఉష్ణోగ్రతలు చీడపురుగు పునరుత్పత్తికి అనుకూలం',
      'Avoid irrigation before rain to reduce moisture':
          'తేమను తగ్గించడానికి వర్షానికి ముందు నీటిపారుదల నివారించండి',
      'Check weather forecasts before spraying':
          'పిచికారీ ముందు వాతావరణ అంచనాలను తనిఖీ చేయండి',
      'Increase vigilance during favorable pest conditions':
          'అనుకూల చీడపురుగు పరిస్థితుల సమయంలో అప్రమత్తతను పెంచండి',
      'Scout fields at least twice per week':
          'వారానికి కనీసం రెండుసార్లు పొలాలను పరిశీలించండి',
      'Check different areas, not just field edges':
          'కేవలం పొలం అంచులు మాత్రమే కాకుండా, వివిధ ప్రాంతాలను తనిఖీ చేయండి',
      'Look for early symptoms and pest egg masses':
          'ప్రారంభ లక్షణాలు మరియు చీడపురుగు గుడ్డు సమూహాలను చూడండి',
      'Use pheromone traps for monitoring':
          'పర్యవేక్షణ కోసం ఫెరోమోన్ ఉచ్చులను ఉపయోగించండి',
      'Keep detailed records with photos':
          'ఫోటోలతో వివరణాత్మక రికార్డులను ఉంచండి',
      'Identify the pest/disease accurately before treatment':
          'చికిత్స ముందు చీడపురుగు/రోగాన్ని ఖచ్చితంగా గుర్తించండి',
      'Use recommended pesticide doses only':
          'సిఫార్సు చేయబడిన పురుగుమందు మోతాదులను మాత్రమే ఉపయోగించండి',
      'Follow safety precautions and PHI periods':
          'భద్రతా జాగ్రత్తలు మరియు PHI కాలాలను అనుసరించండి',
      'Prefer organic options when infestation is low':
          'సోకడం తక్కువగా ఉన్నప్పుడు సేంద్రీయ ఎంపికలకు ప్రాధాన్యత ఇవ్వండి',
      'Monitor treatment effectiveness': 'చికిత్సా ప్రభావాన్ని పర్యవేక్షించండి',
      'Seasonal Pest Calendar': 'కాలానుగుణ చీడపురుగు క్యాలెండర్',
      'Monsoon (Jun-Sep)': 'వర్షాకాలం (జూన్-సెప్టెంబర్)',
      'High risk Fungal diseases, stem borers, leaf folders':
          'అధిక ప్రమాద శిలీంధ్ర రోగాలు, కాండం తొలుచు చీడలు, ఆకు మడత చీడలు',
      'Winter (Oct-Feb)': 'శీతాకాలం (అక్టోబర్-ఫిబ్రవరి)',
      'Monitor Aphids, mites, bacterial diseases':
          'ఆఫిడ్లు, పురుగులు, బ్యాక్టీరియా రోగాలను పర్యవేక్షించండి',
      'Summer (Mar-May)': 'వేసవి (మార్చి-మే)',
      'Watch for Thrips, whiteflies, viral diseases':
          'థ్రిప్స్, తెల్ల ఈగలు, వైరల్ రోగాల కోసం చూడండి',
      'Visual inspection required for accurate identification.':
          'ఖచ్చితమైన గుర్తింపు కోసం దృశ్య తనిఖీ అవసరం.',
      'Monitor for abnormal plant behavior.':
          'అసాధారణ మొక్క ప్రవర్తనను పర్యవేక్షించండి.',
      'Monitor throughout growing season.':
          'పెరుగుతున్న కాలం అంతటా పర్యవేక్షించండి.',
      'Consult local agricultural expert for threshold levels.':
          'పరిమితి స్థాయిల కోసం స్థానిక వ్యవసాయ నిపుణులను సంప్రదించండి.',
      'High risk conditions detected. Immediate monitoring recommended.':
          'అధిక ప్రమాద పరిస్థితులు గుర్తించబడ్డాయి. తక్షణ పర్యవేక్షణ సిఫార్సు చేయబడింది.',
      'Moderate risk. Regular field scouting advised.':
          'మధ్యస్థ ప్రమాదం. నిత్య పొలం పరిశీలన సలహా ఇవ్వబడింది.',
      'Low risk. Continue routine monitoring.':
          'తక్కువ ప్రమాదం. సాధారణ పర్యవేక్షణను కొనసాగించండి.',
      'Weather Data Loading': 'వాతావరణ డేటా లోడ్ అవుతోంది',
      'Fetching weather information for your location...':
          'మీ స్థానం కోసం వాతావరణ సమాచారం పొందుతోంది...',
      'High Humidity Alert': 'అధిక తేమ హెచ్చరిక',
      'Humidity above 85%. Increased risk of fungal diseases like blast and sheath blight.':
          '85% కంటే ఎక్కువ తేమ. బ్లాస్ట్ మరియు షీత్ బ్లైట్ వంటి శిలీంధ్ర రోగాల పెరిగిన ప్రమాదం.',
      'Heavy Rain Expected': 'భారీ వర్షం అంచనా',
      'Significant rainfall expected in next 24 hours. Delay pesticide application.':
          'తదుపరి 24 గంటల్లో గణనీయమైన వర్షపాతం అంచనా. పురుగుమందు అన్వయాన్ని ఆలస్యం చేయండి.',
      'High Temperature': 'అధిక ఉష్ణోగ్రత',
      'Temperature above 35°C. Thrips and mites activity may increase.':
          '35°C కంటే ఎక్కువ ఉష్ణోగ్రత. థ్రిప్స్ మరియు పురుగుల కార్యకలాపాలు పెరగవచ్చు.',
      'Windy Conditions': 'గాలి పరిస్థితులు',
      'High wind speed. Not ideal for pesticide spraying.':
          'అధిక గాలి వేగం. పురుగుమందు పిచికారీకి అనువైనది కాదు.',
      'Favorable Conditions': 'అనుకూల పరిస్థితులు',
      'Weather conditions are currently favorable for crop health.':
          'వాతావరణ పరిస్థితులు ప్రస్తుతం పంట ఆరోగ్యానికి అనుకూలంగా ఉన్నాయి.',
      'Identification': 'గుర్తింపు',
      'Symptoms & Damage': 'లక్షణాలు మరియు నష్టం',
      'Peak Season': 'గరిష్ట కాలం',
      'Economic Threshold': 'ఆర్థిక పరిమితి',

      // AgroAI Info Screen
      'About AgroAI': 'AgroAI గురించి',
      'Voice Settings': 'వాయిస్ సెట్టింగ్‌లు',
      'AgroAI Pro helps you make better farming decisions with these powerful features:':
          'AgroAI Pro ఈ శక్తివంతమైన ఫీచర్‌లతో మెరుగైన వ్యవసాయ నిర్ణయాలు తీసుకోవడంలో మీకు సహాయపడుతుంది:',
      'Skip Introduction': 'పరిచయాన్ని దాటవేయండి',
      'Powered by Google Gemini AI': 'Google Gemini AI ద్వారా నడపబడుతోంది',
      'Advanced AI technology to support farmers':
          'రైతులకు మద్దతు ఇవ్వడానికి అధునాతన AI సాంకేతికత',
      'Smart Crop Advisory': 'స్మార్ట్ పంట సలహా',
      'Disease Detection': 'వ్యాధి గుర్తింపు',
      'Finance & Insurance': 'ఆర్థిక & భీమా',
      'Agricultural Marketplace': 'వ్యవసాయ మార్కెట్‌ప్లేస్',
      'AI-powered recommendations for your crops':
          'మీ పంటల కోసం AI-ఆధారిత సిఫార్సులు',
      'Ask questions and get instant answers':
          'ప్రశ్నలు అడగండి మరియు తక్షణ సమాధానాలు పొందండి',
      'Identify crop diseases from photos':
          'ఫోటోల నుండి పంట వ్యాధులను గుర్తించండి',
      'Real-time weather forecasts': 'రియల్-టైమ్ వాతావరణ అంచనాలు',
      'Live agricultural market rates': 'ప్రత్యక్ష వ్యవసాయ మార్కెట్ రేట్లు',
      'Loan and insurance information': 'రుణం మరియు భీమా సమాచారం',
      'Access to farmer welfare programs':
          'రైతు సంక్షేమ కార్యక్రమాలకు ప్రాప్యత',
      'Buy seeds, fertilizers, and equipment':
          'విత్తనాలు, ఎరువులు మరియు పరికరాలను కొనండి',
      'Choose Your Voice Assistant': 'మీ వాయిస్ అసిస్టెంట్‌ను ఎంచుకోండి',
      'Select a voice for your AI assistant:':
          'మీ AI అసిస్టెంట్ కోసం వాయిస్‌ను ఎంచుకోండి:',
      'Female Voices': 'మహిళా వాయిస్‌లు',
      'Male Voices': 'పురుష వాయిస్‌లు',
      'Debug Voices': 'డీబగ్ వాయిస్‌లు',
      'Available Voices on Device': 'పరికరంలో అందుబాటులో ఉన్న వాయిస్‌లు',
      'No voices found on this device': 'ఈ పరికరంలో వాయిస్‌లు కనుగొనబడలేదు',
      'Sophia': 'సోఫియా',
      'Elegant and natural voice ⭐ (Recommended)':
          'సొగసైన మరియు సహజ వాయిస్ ⭐ (సిఫార్సు చేయబడింది)',
      'Sarah': 'సారా',
      'Warm and friendly voice': 'వెచ్చని మరియు స్నేహపూర్వక వాయిస్',
      'Alexander': 'అలెగ్జాండర్',
      'Natural and mature male ⭐ (Recommended)':
          'సహజ మరియు పరిపక్వ పురుష ⭐ (సిఫార్సు చేయబడింది)',
      'David': 'డేవిడ్',
      'Deep bass and authoritative 🎙️': 'లోతైన బాస్ మరియు అధికారిక 🎙️',
      'Voice changed to': 'వాయిస్ మార్చబడింది',
      '(Neural2 Premium)': '(న్యూరల్2 ప్రీమియం)',
      '- Listen to the full test': '- పూర్తి పరీక్షను వినండి',
      'Error changing voice:': 'వాయిస్ మార్చడంలో లోపం:',
      'Error loading voices:': 'వాయిస్‌లను లోడ్ చేయడంలో లోపం:',
      'Hello farmer! I am': 'నమస్కారం రైతు! నేను',
      ', your AgroAI Pro assistant with a deep and clear male voice. I am here to help you with all your farming needs, from crop advisory to weather forecasting, disease detection to market prices. My voice is designed to be natural and easy to understand. You can ask me any question about farming, and I will provide detailed answers. Let me know if you need any assistance with your agricultural activities.':
          ', లోతైన మరియు స్పష్టమైన పురుష వాయిస్‌తో మీ AgroAI Pro అసిస్టెంట్. పంట సలహా నుండి వాతావరణ అంచనా, వ్యాధి గుర్తింపు నుండి మార్కెట్ ధరల వరకు మీ అన్ని వ్యవసాయ అవసరాలలో మీకు సహాయం చేయడానికి నేను ఇక్కడ ఉన్నాను. నా వాయిస్ సహజంగా మరియు అర్థం చేసుకోవడానికి సులభంగా రూపొందించబడింది. మీరు వ్యవసాయం గురించి నన్ను ఏదైనా ప్రశ్న అడగవచ్చు, మరియు నేను వివరమైన సమాధానాలను అందిస్తాను. మీ వ్యవసాయ కార్యకలాపాలలో మీకు ఏదైనా సహాయం అవసరమైతే నాకు తెలియజేయండి.',
      'Hello! I am': 'నమస్కారం! నేను',
      ', your friendly AgroAI Pro assistant. I have a warm and natural voice to help you with all your farming needs. Whether you need crop advice, weather updates, disease detection, or market information, I am here to assist you. My voice is clear and easy to understand, making it perfect for getting quick farming information. Feel free to ask me anything about agriculture!':
          ', మీ స్నేహపూర్వక AgroAI Pro అసిస్టెంట్. మీ అన్ని వ్యవసాయ అవసరాలలో మీకు సహాయం చేయడానికి నా వద్ద వెచ్చని మరియు సహజ వాయిస్ ఉంది. మీకు పంట సలహా, వాతావరణ నవీకరణలు, వ్యాధి గుర్తింపు లేదా మార్కెట్ సమాచారం అవసరం అయినా, నేను మీకు సహాయం చేయడానికి ఇక్కడ ఉన్నాను. నా వాయిస్ స్పష్టంగా మరియు అర్థం చేసుకోవడానికి సులభంగా ఉంది, ఇది త్వరగా వ్యవసాయ సమాచారం పొందడానికి పరిపూర్ణంగా ఉంటుంది. వ్యవసాయం గురించి నన్ను ఏదైనా అడగడానికి సంకోచించకండి!',

      // Field Profit Estimator Screen - Additional
      '1. Select your crop and enter field area\n\n2. Enter expected yield and selling price\n\n3. Review pre-filled average costs or customize them\n\n4. View profit analysis and recommendations\n\n💡 All costs are per acre. Total costs are calculated automatically.':
          '1. మీ పంటను ఎంచుకుని పొలం వైశాల్యాన్ని నమోదు చేయండి\n\n2. అంచనా దిగుబడి మరియు అమ్మకపు ధరను నమోదు చేయండి\n\n3. ముందే నింపబడిన సగటు ఖర్చులను సమీక్షించండి లేదా వాటిని అనుకూలీకరించండి\n\n4. లాభ విశ్లేషణ మరియు సిఫార్సులను వీక్షించండి\n\n💡 అన్ని ఖర్చులు ఎకరాకు. మొత్తం ఖర్చులు స్వయంచాలకంగా లెక్కించబడతాయి.',
      '⚠️ Your estimated costs exceed revenue. Consider reducing costs or improving yield.':
          '⚠️ మీ అంచనా ఖర్చులు ఆదాయాన్ని మించిపోయాయి. ఖర్చులను తగ్గించడం లేదా దిగుబడిని మెరుగుపరచడం పరిగణించండి.',
      'Year-round': 'ఏడాది పొడవునా',
      'Melon': 'ఖర్బూజా',
      'Muskmelon': 'ఖర్బూజా',
      'Dragon Fruit': 'డ్రాగన్ ఫ్రూట్',
      'Currant': 'కర్రెంట్',
      'Cherry': 'చెర్రీ',
      'Apricot': 'అప్రికాట్',
      'Sapota': 'సపోటా',
      'Custard Apple': 'సీతాఫలం',
      'Jackfruit': 'పనస',
      'Litchi': 'లీచీ',
      'Bottle Gourd': 'సొరకాయ',
      'Bitter Gourd': 'కాకరకాయ',
      'Ridge Gourd': 'బీరకాయ',
      'Zucchini': 'జుకిని',
      'Green Chilli': 'పచ్చి మిర్చి',
      'Capsicum': 'క్యాప్సికం',
      'Sugar Beet': 'చక్కెర బీట్',
      'Ratoon Sugarcane': 'పేడి చెరుకు',
      'Peanut (Groundnut)': 'వేరుశెనగ',
      'Pistachio': 'పిస్తా',
      'Olive': 'ఆలివ్',
      'Dry Chilli': 'ఎండు మిర్చి',
      'Paddy': 'వరి',
      'Sorghum': 'జొన్న',
      'Sweet Potato': 'చిలగడ దుంప',
      'Pea': 'బఠానీలు',
      'Green Pea': 'పచ్చ బఠానీలు',
      'Red Gram': 'ఎర్ర కందులు',
      'Bengal Gram': 'బెంగాల్ శెనగలు',
      'Chickpea & Gram': 'శెనగలు మరియు పప్పు',
      'Beans': 'బీన్స్',
      'Peas': 'బఠానీలు',
      'Beetroot': 'బీట్‌రూట్',
      'Jute': 'జనుము',
      'Rubber': 'రబ్బరు',
      'Arecanut': 'వక్కలు',
      'Black Pepper': 'నల్ల మిరియాలు',
      'Cardamom': 'ఏలకులు',
      'Coriander Seed': 'ధనియాల గింజలు',
      'Fennel': 'సోంపు',
      'Fenugreek Seed': 'మెంతులు',
      'Ajwain': 'వాము',
      'Safflower': 'కుసుమ',
      'Linseed': 'అవిసెగింజలు',
      'Niger': 'వేరిగింజలు',
      'Oat': 'ఓట్స్',
      'Black Gram': 'మినుములు',
      'Green Gram': 'పెసలు',
      'Lentil': 'మసూర్',
      'Napier Hybrid': 'నేపియర్ హైబ్రిడ్',
      'Chrysanthemum': 'సమంత',
      'Rose': 'గులాబీ',
      'Marigold': 'బంటీ',

      // Reminders Screen
      'Reminders': 'రిమైండర్లు',
      'No reminders scheduled': 'రిమైండర్లు షెడ్యూల్ చేయబడలేదు',
      'No metadata': 'మెటాడేటా లేదు',
      'No occurrences': 'సంఘటనలు లేవు',
      'Reminders updated': 'రిమైండర్లు నవీకరించబడ్డాయి',
      'Start:': 'ప్రారంభం:',
      'Pick': 'ఎంచుకోండి',
      'Repeat:': 'పునరావృతం:',
      'Mon': 'సోమ',
      'Tue': 'మంగళ',
      'Wed': 'బుధ',
      'Thu': 'గురు',
      'Fri': 'శుక్ర',
      'Sat': 'శని',
      'Sun': 'ఆది',
      'Recurrence:': 'పునరావృతం:',
      'Count:': 'సంఖ్య:',
      'Scheduled reminder': 'షెడ్యూల్ చేసిన రిమైండర్',
      'daily': 'ప్రతిరోజు',
      'every2': 'ప్రతి 2 రోజులు',
      'weekdays': 'వారపు రోజులు',

      // Settings Screen
      'Notifications': 'నోటిఫికేషన్‌లు',
      'AI & Integrations': 'AI మరియు ఏకీకరణలు',
      'Application': 'అప్లికేషన్',
      'Voice assistant': 'వాయిస్ అసిస్టెంట్',
      'Spoken guidance across the app': 'యాప్ అంతటా మాట్లాడే మార్గదర్శకత్వం',
      'voice_enabled': 'వాయిస్ అసిస్టెంట్ ప్రారంభించబడింది',
      'voice_disabled': 'వాయిస్ అసిస్టెంట్ నిలిపివేయబడింది',
      'Select your language': 'మీ భాషను ఎంచుకోండి',
      'App country': 'యాప్ దేశం',
      'India': 'భారతదేశం',
      'Information about my crops': 'నా పంటల గురించి సమాచారం',
      'Popular Posts': 'ప్రసిద్ధ పోస్ట్‌లు',
      'Answer to your post': 'మీ పోస్ట్‌కు సమాధానం',
      'Upvote to your post': 'మీ పోస్ట్‌కు అప్‌వోట్',
      'New Follower!': 'కొత్త అనుచరుడు!',
      'Post from someone you follow': 'మీరు అనుసరించే వారి పోస్ట్',
      'Comment from someone you follow': 'మీరు అనుసరించే వారి కామెంట్',
      'Use Plant.id for photo identification':
          'ఫోటో గుర్తింపు కోసం Plant.id ఉపయోగించండి',
      'Enable iNaturalist CV upload': 'iNaturalist CV అప్‌లోడ్ ప్రారంభించండి',
      'iNaturalist OAuth Token': 'iNaturalist OAuth టోకెన్',
      'Optional. Stored locally to authorize CV uploads.':
          'ఐచ్ఛికం. CV అప్‌లోడ్‌లను అధికారం చేయడానికి స్థానికంగా నిల్వ చేయబడింది.',
      'Weather temperature units': 'వాతావరణ ఉష్ణోగ్రత యూనిట్లు',
      'Choose your preferred weather temperature unit. Current is':
          'మీ ఇష్టమైన వాతావరణ ఉష్ణోగ్రత యూనిట్‌ను ఎంచుకోండి. ప్రస్తుతం',
      'Fahrenheit': 'ఫారెన్‌హీట్',
      'No Google Analytics': 'Google Analytics లేదు',
      'No Crash Reporting': 'క్రాష్ రిపోర్టింగ్ లేదు',

      // Quickstart Screen
      'Quickstart': 'శీఘ్ర ప్రారంభం',
      'Welcome to AgroAI Pro!': 'AgroAI Pro కి స్వాగతం!',
      '• Capture crop photos to get instant AI analysis.':
          '• తక్షణ AI విశ్లేషణ పొందడానికి పంట ఫోటోలు తీయండి.',
      '• Use Pest Forecasting to plan protection in advance.':
          '• ముందుగా రక్షణను ప్లాన్ చేయడానికి పెస్ట్ సూచనను ఉపయోగించండి.',
      '• Sync when online from the Offline screen to save data.':
          '• డేటాను సేవ్ చేయడానికి ఆఫ్‌లైన్ స్క్రీన్ నుండి ఆన్‌లైన్‌లో ఉన్నప్పుడు సింక్ చేయండి.',
      'Explore the tabs to discover more features.':
          'మరిన్ని ఫీచర్లను కనుగొనడానికి ట్యాబ్‌లను అన్వేషించండి.',
    },
    'ta': {
      'Home': 'முகப்பு',
      'Assistant': 'உதவியாளர்',
      'Market': 'சந்தை',
      'Analytics': 'பகுப்பாய்வு',
      'Community': 'சமூகம்',
      'AI Assistant': 'AI உதவியாளர்',
      'Marketplace': 'சந்தை',
      'Profile': 'சுயவிவரம்',
      'Sign out': 'வெளியேறு',
      'Sign out?': 'வெளியேறவா?',
      'You will be returned to the sign-in screen.':
          'நீங்கள் உள்நுழைவுத் திரைக்கு திரும்புவீர்கள்.',
      'Cancel': 'ரத்துசெய்',
      'Offline Mode': 'ஆஃப்லைன் பயன்முறை',
      'AI Chatbot\n(Assistant)': 'AI சாட்பாட்\n(உதவியாளர்)',
      'AI Disease\nDetection': 'AI நோய்\nகண்டறிதல்',
      'Marketplace\n& Supply': 'சந்தை மற்றும்\nவழங்கல்',
      'Agri Store\n(Products)': 'விவசாய கடை\n(தயாரிப்புகள்)',
      'Finance\n& Insurance': 'நிதி மற்றும்\nகாப்பீடு',
      'Govt Schemes\n& Subsidies': 'அரசு திட்டங்கள்\nமற்றும் மானியங்கள்',
      'Nearby Stores\n& Map': 'அருகிலுள்ள கடைகள்\nமற்றும் வரைபடம்',
      'Growth\nDashboard': 'வளர்ச்சி\nதகவல் பலகை',
      'Soil\nHealth & Fertility': 'மண்\nஆரோக்கியம்',
      'Pest & Disease\nForecasting': 'பூச்சி மற்றும் நோய்\nமுன்னறிவிப்பு',
      'Community\n& Q&A': 'சமூகம் மற்றும்\nகேள்வி-பதில்',
      'Smart\nNotifications': 'ஸ்மார்ட்\nஅறிவிப்புகள்',
      'User Profiles\n& Farm Mgmt': 'சுயவிவரம் மற்றும்\nபண்ணை நிர்வாகம்',
      'Offline\nMode': 'ஆஃப்லைன்\nபயன்முறை',
      'Voice\nAssistant': 'குரல்\nஉதவியாளர்',
      'AgroAI\nInfo': 'AgroAI\nதகவல்',
      // Crop Advisory - Tamil
      'Crop Advisory': 'பயிர் ஆலோசனை',
      'Database Crops': 'தரவுத்தள பயிர்கள்',
      'AI Search': 'AI தேடல்',
      'All Seasons': 'அனைத்து காலங்கள்',
      'Kharif (Monsoon Season)': 'கரீப் (பருவமழை காலம்)',
      'Rabi (Winter Season)': 'ரபி (குளிர்கால காலம்)',
      'Zaid (Summer Season)': 'சாயித் (கோடை காலம்)',
      'Summer': 'கோடை',
      'Winter': 'குளிர்காலம்',
      'Monsoon': 'பருவமழை',
      'Search crops… (e.g., Rice, Wheat)':
          'பயிர்களைத் தேடுங்கள்... (எ.கா., அரிசி, கோதுமை)',
      'Natural Farming Techniques': 'இயற்கை விவசாய நுட்பங்கள்',
      'Duration': 'காலம்',
      'Water Need': 'தண்ணீர் தேவை',
      'Difficulty': 'சிரமம்',
      'View Details': 'விவரங்களை காண்க',
      'Search any crop (e.g., Sunflower, Cabbage)':
          'எந்த பயிரையும் தேடுங்கள் (எ.கா., சூரியகாந்தி, முட்டைகோஸ்)',
      'Hide Crop Selector': 'பயிர் தேர்வாளரை மறைக்கவும்',
      'Clear': 'அழி',
      'AI Generated Crops': 'AI உருவாக்கிய பயிர்கள்',
      'Generating AI information...': 'AI தகவல் உருவாக்கப்படுகிறது...',
      'Please wait...': 'காத்திருங்கள்...',
      'Processing': 'செயலாக்கம்',
      'crops': 'பயிர்கள்',
      'No crops generated yet': 'இதுவரை பயிர்கள் உருவாக்கப்படவில்லை',
      'Select crops from list or search to generate AI info':
          'AI தகவலை உருவாக்க பட்டியலில் இருந்து பயிர்களைத் தேர்ந்தெடுக்கவும் அல்லது தேடவும்',
      'Tip: AI will generate comprehensive farming info':
          'குறிப்பு: AI விரிவான விவசாய தகவல் உருவாக்கும்',
      'Very High': 'மிக அதிகம்',
      'High': 'அதிகம்',
      'Medium': 'நடுத்தரம்',
      'Low': 'குறைவு',
      'Easy': 'எளிதானது',
      'Hard': 'கடினம்',
      'Fruits': 'பழங்கள்',
      'Vegetables': 'காய்கறிகள்',
      'Cereals': 'தானியங்கள்',
      'Pulses': 'பருப்பு வகைகள்',
      'Cash Crops': 'பணப் பயிர்கள்',
      'Spices': 'மசாலா பொருட்கள்',
      'Oil Seeds': 'எண்ணெய் விதைகள்',
      'Plantation Crops': 'தோட்டப் பயிர்கள்',
      'Fodder': 'தீவனம்',
      'Flowers': 'மலர்கள்',
      'Select up to 10 crops you are interested in.':
          'நீங்கள் ஆர்வமுள்ள 10 பயிர்களைத் தேர்ந்தெடுக்கவும்.',
      // Post Crop Onboarding Screen
      'Skip': 'தவிர்க்கவும்',
      'Next': 'அடுத்து',
      'Finish': 'முடி',
      'Instant Disease Detection': 'உடனடி நோய் கண்டறிதல்',
      'Snap a photo to get instant AI diagnosis and advice.':
          'உடனடி AI நோயறிதல் மற்றும் ஆலோசனைக்காக புகைப்படம் எடுக்கவும்.',
      'Great Product Deals': 'சிறந்த தயாரிப்பு ஒப்பந்தங்கள்',
      'Find quality inputs at the best prices near you.':
          'உங்களுக்கு அருகில் சிறந்த விலையில் தரமான பொருட்களைக் கண்டறியவும்.',
      'Supportive Farming Community': 'ஆதரவான விவசாய சமூகம்',
      'Ask questions and learn from fellow farmers.':
          'கேள்விகளைக் கேட்கவும் மற்றும் சக விவசாயிகளிடம் இருந்து கற்றுக்கொள்ளவும்.',
      'Helpful Growing Tips': 'பயனுள்ள வளர்ப்பு குறிப்புகள்',
      'Timely insights to improve yield and reduce losses.':
          'விளைச்சலை மேம்படுத்தவும் இழப்புகளைக் குறைக்கவும் சரியான நேர ஆலோசனைகள்.',
      'Access to device location': 'சாதன இருப்பிட அணுகல்',
      "To provide you with localized content, AgroAI Pro needs access to your device's location.":
          "உங்களுக்கு உள்ளூர் உள்ளடக்கத்தை வழங்க, AgroAI Pro க்கு உங்கள் சாதனத்தின் இருப்பிட அணுகல் தேவை.",
      "To provide you with localized content, we may need your device's location.":
          "உங்களுக்கு உள்ளூர் உள்ளடக்கத்தை வழங்க, எங்களுக்கு உங்கள் சாதனத்தின் இருப்பிடம் தேவைப்படலாம்.",
      'View Full Details': 'முழு விவரங்களை காண்க',
      'Season': 'காலம்',
      'Generate': 'உருவாக்கு',
      'Enter Crop Name': 'பயிர் பெயரை உள்ளிடுக',
      'e.g., Sunflower, Cabbage, Cucumber...':
          'எ.கா., சூரியகாந்தி, முட்டைகோஸ், வெள்ளரி...',
      'Generating crop information...': 'பயிர் தகவல் உருவாக்கப்படுகிறது...',
      'AI will generate comprehensive farming information including NPK requirements, growth stages, diseases, and tips.':
          'AI NPK தேவைகள், வளர்ச்சி நிலைகள், நோய்கள் மற்றும் குறிப்புகள் உள்ளிட்ட விரிவான விவசாய தகவலை உருவாக்கும்.',
      // Crop Detail Screen - Tamil
      'Back': 'பின்',
      'Back to Crops': 'பயிர்களுக்கு திரும்பவும்',
      'Expected Yield': 'எதிர்பார்க்கப்படும் விளைச்சல்',
      'Natural Farming Guide for': 'க்கான இயற்கை விவசாய வழிகாட்டி',
      'Quick Actions': 'விரைவு செயல்கள்',
      'Set Planting Reminder': 'நடவு நினைவூட்டலை அமைக்கவும்',
      'View scheduled reminders': 'திட்டமிட்ட நினைவூட்டல்களைக் காண்க',
      'Set irrigation reminders': 'நீர்ப்பாசன நினைவூட்டல்களை அமைக்கவும்',
      'Cancel irrigation reminders':
          'நீர்ப்பாசன நினைவூட்டல்களை ரத்து செய்யவும்',
      'NPK Calculator': 'NPK கணிப்பான்',
      'Connect with Farmers': 'விவசாயிகளுடன் இணையுங்கள்',
      'Download Guide PDF': 'வழிகாட்டி PDF ஐ பதிவிறக்கவும்',
      'Current Season': 'தற்போதைய காலம்',
      'Optimal planting time': 'சிறந்த நடவு நேரம்',
      'Regional Experts': 'பிராந்திய நிபுணர்கள்',
      'Contact Expert': 'நிபுணரை தொடர்பு கொள்ளவும்',
      'Coming soon': 'விரைவில் வருகிறது',
      'Coming Soon': 'விரைவில் வரும்',
      // Soil Health Screen
      'Smart Soil Analysis': 'ஸ்மார்ட் மண் பகுப்பாய்வு',
      'Soil Test History': 'மண் பரிசோதனை வரலாறு',
      'AI-Powered Soil Analysis': 'AI இயக்கும் மண் பகுப்பாய்வு',
      'Take a photo of your soil and get instant AI analysis':
          'உங்கள் மண்ணின் புகைப்படம் எடுத்து உடனடி AI பகுப்பாய்வு பெறுங்கள்',
      'Soil Health Score': 'மண் ஆரோக்கிய மதிப்பெண்',
      '✅ Excellent Soil Health': '✅ சிறந்த மண் ஆரோக்கியம்',
      '⚠️ Needs Improvement': '⚠️ மேம்பாடு தேவை',
      '❌ Critical Attention Required': '❌ உடனடி கவனம் தேவை',
      'Nitrogen (N) kg/ha': 'நைட்ரஜன் (N) கிலோ/ஹெக்டேர்',
      'Phosphorus (P) kg/ha': 'பாஸ்பரஸ் (P) கிலோ/ஹெக்டேர்',
      'Potassium (K) kg/ha': 'பொட்டாசியம் (K) கிலோ/ஹெக்டேர்',
      'Organic Carbon %': 'கரிம கார்பன் %',
      'Save Lab Test Results': 'ஆய்வக சோதனை முடிவுகளை சேமி',
      'AI-Powered Fertilizer Recommendations': 'AI இயக்கும் உர பரிந்துரைகள்',
      'Organic Fertilizers': 'இயற்கை உரங்கள்',
      'Vermicompost': 'மண்புழு உரம்',
      'Neem Cake': 'வேப்பம் பிண்ணாக்கு',
      'Farm Yard Manure': 'மாட்டு எரு',
      'Chemical Fertilizers': 'இரசாயன உரங்கள்',
      'Urea': 'யூரியா',
      'DAP': 'DAP',
      'This feature is under development': 'இந்த அம்சம் உருவாக்கத்தில் உள்ளது',
      'Stay tuned for updates': 'புதுப்பிப்புகளுக்காக காத்திருங்கள்',
      'No scheduled reminders found': 'திட்டமிட்ட நினைவூட்டல்கள் இல்லை',
      'Scheduled reminders': 'திட்டமிட்ட நினைவூட்டல்கள்',
      'Close': 'மூடுக',
      'Cancel reminders': 'நினைவூட்டல்களை ரத்து செய்யவும்',
      'Cancelled scheduled reminders':
          'திட்டமிட்ட நினைவூட்டல்கள் ரத்து செய்யப்பட்டன',
      'Failed to cancel reminders': 'நினைவூட்டல்களை ரத்து செய்ய முடியவில்லை',
      'Start time': 'தொடக்க நேரம்',
      'Pick time': 'நேரத்தைத் தேர்ந்தெடுக்கவும்',
      'Recurrence': 'மீண்டும் நிகழ்வு',
      'Daily': 'தினசரி',
      'Every 2 days': 'ஒவ்வொரு 2 நாட்களும்',
      'Weekdays': 'வார நாட்கள்',
      'Pick end date': 'முடிவு தேதியைத் தேர்ந்தெடுக்கவும்',
      'Repeat count:': 'மீண்டும் எண்ணிக்கை:',
      'Pick weekdays to include:': 'சேர்க்க வார நாட்களைத் தேர்ந்தெடுக்கவும்:',
      'Schedule': 'திட்டமிடுக',
      'Irrigation reminders scheduled':
          'நீர்ப்பாசன நினைவூட்டல்கள் திட்டமிடப்பட்டன',
      'Irrigation reminders cancelled':
          'நீர்ப்பாசன நினைவூட்டல்கள் ரத்து செய்யப்பட்டன',
      'Current N (kg/ha)': 'தற்போதைய N (கிலோ/ஹெக்டர்)',
      'Current P (kg/ha)': 'தற்போதைய P (கிலோ/ஹெக்டர்)',
      'Current K (kg/ha)': 'தற்போதைய K (கிலோ/ஹெக்டர்)',
      'Area': 'பரப்பளவு',
      'Calculate': 'கணக்கிடுக',
      'Recommended additions': 'பரிந்துரைக்கப்பட்ட சேர்த்தல்கள்',
      'No NPK targets available for': 'க்கு NPK இலக்குகள் கிடைக்கவில்லை',
      // Crop Detail Screen (crop_detail_screen.dart) - Tamil
      'Download PDF': 'PDF பதிவிறக்கவும்',
      'Share': 'பகிரவும்',
      'Overview': 'கண்ணோட்டம்',
      'Growth': 'வளர்ச்சி',
      'Diseases': 'நோய்கள்',
      'Tips': 'குறிப்புகள்',
      'Category': 'வகை',
      'Water Requirement': 'தண்ணீர் தேவை',
      'Difficulty Level': 'சிரம நிலை',
      'Plant Spacing': 'செடி இடைவெளி',
      'Growth Stages': 'வளர்ச்சி நிலைகள்',
      'Stage': 'நிலை',
      'Timeline': 'கால அட்டவணை',
      'Activities': 'செயல்பாடுகள்',
      'days': 'நாட்கள்',
      'NPK Fertilizer Calculator': 'NPK உர கணிப்பான்',
      'Calculate fertilizer requirements based on your field area':
          'உங்கள் வயல் பரப்பளவின் அடிப்படையில் உர தேவைகளைக் கணக்கிடுங்கள்',
      'Enter your field area to calculate precise NPK requirements':
          'துல்லியமான NPK தேவைகளைக் கணக்கிட உங்கள் வயல் பரப்பளவை உள்ளிடவும்',
      'Field Area (acres)': 'வயல் பரப்பளவு (ஏக்கர்)',
      'Enter area in acres': 'ஏக்கரில் பரப்பளவை உள்ளிடவும்',
      'acres': 'ஏக்கர்',
      'Recommended NPK Dosage': 'பரிந்துரைக்கப்பட்ட NPK அளவு',
      'Nitrogen (N)': 'நைட்ரஜன் (N)',
      'Phosphorus (P)': 'பாஸ்பரஸ் (P)',
      'Potassium (K)': 'பொட்டாசியம் (K)',
      'Per acre:': 'ஏக்கருக்கு:',
      'For your field:': 'உங்கள் வயலுக்கு:',
      'Application Timing': 'பயன்படுத்தும் நேரம்',
      'Basal (at planting)': 'அடி உரம் (நடவு செய்யும் போது)',
      'Top dressing': 'மேல் உரம்',
      'Organic Alternatives': 'இயற்கை மாற்றுகள்',
      'Common Diseases': 'பொதுவான நோய்கள்',
      'Disease': 'நோய்',
      'Symptoms': 'அறிகுறிகள்',
      'Treatment': 'சிகிச்சை',
      'Cultivation Tips': 'சாகுபடி குறிப்புகள்',
      'PDF Generated Successfully!': 'PDF வெற்றிகரமாக உருவாக்கப்பட்டது!',
      'PDF saved:': 'PDF சேமிக்கப்பட்டது:',
      'Open PDF': 'PDF ஐ திறக்கவும்',
      'SHARE': 'பகிரவும்',
      'Failed to generate PDF:': 'PDF உருவாக்க முடியவில்லை:',
      'Share feature coming soon!': 'பகிர்வு அம்சம் விரைவில் வருகிறது!',
      'Generated by AgroAI Pro - Smart Farming Assistant':
          'AgroAI Pro ஆல் உருவாக்கப்பட்டது - ஸ்மார்ட் ஃபார்மிங் உதவியாளர்',
      'Date:': 'தேதி:',
      // AI Disease Detection Screen - Tamil
      'AI Disease Detection': 'AI நோய் கண்டறிதல்',
      'AI Plant Disease Detection': 'AI தாவர நோய் கண்டறிதல்',
      'Clear history': 'வரலாற்றை அழி',
      'Clear history?': 'வரலாற்றை அழிக்கவா?',
      'This will remove all recent detections on this device.':
          'இது இந்த சாதனத்தில் அனைத்து சமீபத்திய கண்டறிதல்களையும் அகற்றும்.',
      'Upload Plant Image for Analysis':
          'பகுப்பாய்வுக்காக தாவர படத்தைப் பதிவேற்றவும்',
      'Our AI can detect 50+ common pests and diseases with 90%+ accuracy':
          'எங்கள் AI 90%+ துல்லியத்துடன் 50+ பொதுவான பூச்சிகள் மற்றும் நோய்களைக் கண்டறிய முடியும்',
      'Take Photo': 'புகைப்படம் எடுக்கவும்',
      'Capture image directly with your camera for instant analysis':
          'உடனடி பகுப்பாய்வுக்காக உங்கள் கேமராவுடன் நேரடியாக படத்தைப் பிடிக்கவும்',
      'Upload Image': 'படத்தைப் பதிவேற்றவும்',
      'Select image from your device gallery or files':
          'உங்கள் சாதன கேலரி அல்லது கோப்புகளிலிருந்து படத்தைத் தேர்ந்தெடுக்கவும்',
      'Analyze Image': 'படத்தைப் பகுப்பாய்வு செய்யவும்',
      'Try Another': 'மற்றொன்றை முயற்சிக்கவும்',
      'Try with iNaturalist': 'iNaturalist உடன் முயற்சிக்கவும்',
      'Nearby Species (iNaturalist) — Explore recent local observations of pests and beneficial insects.':
          'அருகிலுள்ள இனங்கள் (iNaturalist) — பூச்சிகள் மற்றும் பயனுள்ள பூச்சிகளின் சமீபத்திய உள்ளூர் கண்காணிப்புகளை ஆராயுங்கள்.',
      'Open': 'திறக்கவும்',
      'Recent Detections': 'சமீபத்திய கண்டறிதல்கள்',
      'No detections yet. Analyze an image to get started.':
          'இன்னும் கண்டறிதல்கள் இல்லை. தொடங்க ஒரு படத்தைப் பகுப்பாய்வு செய்யவும்.',
      'Advanced Detection': 'மேம்பட்ட கண்டறிதல்',
      'AI identifies 50+ pests and diseases with 90%+ accuracy using deep learning':
          'AI டீப் லேர்னிங் பயன்படுத்தி 90%+ துல்லியத்துடன் 50+ பூச்சிகள் மற்றும் நோய்களை அடையாளம் காட்டுகிறது',
      'Organic Solutions': 'இயற்கை தீர்வுகள்',
      'Get natural, organic treatment recommendations for sustainable farming':
          'நிலையான விவசாயத்திற்கான இயற்கை, கரிம சிகிச்சை பரிந்துரைகளைப் பெறவும்',
      'Track Progress': 'முன்னேற்றத்தைக் கண்காணிக்கவும்',
      'Monitor treatment effectiveness and get follow-up recommendations':
          'சிகிச்சை செயல்திறனைக் கண்காணித்து பின்தொடர் பரிந்துரைகளைப் பெறவும்',
      'Treated': 'சிகிச்சையளிக்கப்பட்டது',
      'Under Treatment': 'சிகிச்சையில்',
      'Detected': 'கண்டறியப்பட்டது',
      'iNaturalist suggestions': 'iNaturalist பரிந்துரைகள்',
      'No suggestions returned.': 'பரிந்துரைகள் எதுவும் திரும்பவில்லை.',
      'iNaturalist CV failed:': 'iNaturalist CV தோல்வியடைந்தது:',
      'Diagnose Tips': 'நோயறிதல் உதவிக்குறிப்புகள்',
      'Got it': 'புரிந்தது',
      // AI Disease Result Screen
      'Diagnosis': 'நோயறிதல்',
      'Date': 'தேதி',
      'Saved to your diagnoses': 'உங்கள் நோயறிதல்களில் சேமிக்கப்பட்டது',
      'Contact Support': 'ஆதரவைத் தொடர்பு கொள்ளுங்கள்',
      'Save to your diagnoses': 'உங்கள் நோயறிதல்களில் சேமிக்கவும்',
      'Recommended by AgroAI': 'AgroAI பரிந்துரைத்தது',
      'View All': 'அனைத்தையும் காண்க',
      'Based on active ingredient and availability':
          'செயலில் உள்ள பொருள் மற்றும் கிடைக்கும் தன்மையின் அடிப்படையில்',
      'See product information on': 'தயாரிப்பு தகவலைக் காண்க',
      'Select and apply ONLY ONE of the products to your crops.':
          'உங்கள் பயிர்களுக்கு ஒரு தயாரிப்பை மட்டும் தேர்ந்தெடுத்து பயன்படுத்துங்கள்.',
      'Product recommendations are based on the following active ingredients:':
          'தயாரிப்பு பரிந்துரைகள் பின்வரும் செயலில் உள்ள பொருட்களை அடிப்படையாகக் கொண்டவை:',
      'Application instructions': 'பயன்பாட்டு வழிமுறைகள்',
      'Find out how to use your plant medicine':
          'உங்கள் தாவர மருந்தை எவ்வாறு பயன்படுத்துவது என்பதைக் கண்டறியவும்',
      'Dosage calculator': 'அளவு கணக்கிடுபவர்',
      'Which product do you have?': 'உங்களிடம் எந்த தயாரிப்பு உள்ளது?',
      'Search product or active ingredient':
          'தயாரிப்பு அல்லது செயலில் உள்ள பொருளைத் தேடுங்கள்',
      'Area (acres)': 'பகுதி (ஏக்கர்)',
      'Application rate (ml per acre)':
          'பயன்பாட்டு விகிதம் (மி.லீ. ஒரு ஏக்கருக்கு)',
      'Dilution (ml per liter of water)':
          'நீர்த்துப்போதல் (மி.லீ. ஒரு லிட்டர் தண்ணீருக்கு)',
      'Calculate dosage': 'அளவைக் கணக்கிடுங்கள்',
      'Get the exact dosage, dilution, application frequency, and pre-harvest interval for your plot.':
          'உங்கள் நிலத்திற்கான சரியான அளவு, நீர்த்துப்போதல், பயன்பாட்டு அதிர்வெண் மற்றும் அறுவடைக்கு முந்தைய இடைவெளியைப் பெறுங்கள்.',
      'Dosage for': 'க்கான அளவு',
      'Recommended rate': 'பரிந்துரைக்கப்பட்ட விகிதம்',
      'ml/acre': 'மி.லீ./ஏக்கர்',
      'ml per liter of water': 'மி.லீ. ஒரு லிட்டர் தண்ணீருக்கு',
      'Total product': 'மொத்த தயாரிப்பு',
      'Water required': 'தேவையான நீர்',
      'Foliar spray, every 7-10 days': 'இலை தெளிப்பு, ஒவ்வொரு 7-10 நாட்களுக்கு',
      'PHI': 'PHI',
      'Survey': 'கருத்துக்கணிப்பு',
      'Answering the following questions will help us build a better service for you. Thank you!':
          'பின்வரும் கேள்விகளுக்கு பதிலளிப்பது உங்களுக்காக சிறந்த சேவையை உருவாக்க எங்களுக்கு உதவும். நன்றி!',
      'How much of your crop looks damaged or has symptoms right now?':
          'உங்கள் பயிரின் எவ்வளவு பகுதி சேதமடைந்ததாக தெரிகிறது அல்லது இப்போது அறிகுறிகள் உள்ளன?',
      'The field looks completely healthy - no visible symptoms.':
          'வயல் முழுவதும் ஆரோக்கியமாக தெரிகிறது - கண்ணுக்கு தெரியும் அறிகுறிகள் இல்லை.',
      'Only a few individual plants are affected here and there.':
          'இங்கும் அங்கும் சில தனித்தனி செடிகள் மட்டுமே பாதிக்கப்பட்டுள்ளன.',
      'Some areas of the field show symptoms (less than 50% of the field).':
          'வயலின் சில பகுதிகள் அறிகுறிகளைக் காட்டுகின்றன (வயலின் 50% க்கும் குறைவாக).',
      'Half of the field shows symptoms - every second crop is affected.':
          'வயலின் பாதி அறிகுறிகளைக் காட்டுகிறது - ஒவ்வொரு இரண்டாவது பயிரும் பாதிக்கப்படுகிறது.',
      'Most of the field is affected (more than 50% of the crops)':
          'வயலின் பெரும்பகுதி பாதிக்கப்பட்டுள்ளது (50% க்கும் அதிகமான பயிர்கள்)',
      'Whole field is affected (every crop has symptoms)':
          'முழு வயலும் பாதிக்கப்பட்டுள்ளது (ஒவ்வொரு பயிருக்கும் அறிகுறிகள் உள்ளன)',
      'How useful did you find this diagnosis?':
          'இந்த நோயறிதலை நீங்கள் எவ்வளவு பயனுள்ளதாகக் கண்டீர்கள்?',
      'AI Recommendations': 'AI பரிந்துரைகள்',
      'Powered by Gemini AI': 'Gemini AI மூலம் இயக்கப்படுகிறது',
      'Listen to recommendations': 'பரிந்துரைகளைக் கேளுங்கள்',
      'Stop reading': 'படிப்பதை நிறுத்துங்கள்',
      'Severity': 'தீவிரத்தன்மை',
      'Recovery': 'மீட்பு',
      'Estimated Harvest': 'மதிப்பிடப்பட்ட அறுவடை',
      'Listen to this section': 'இந்த பிரிவைக் கேளுங்கள்',
      'Action': 'செயல்',
      'Maintain': 'பராமரிக்கவும்',
      'Treat': 'சிகிச்சை அளிக்கவும்',
      'AI-generated recommendations. Always consult local agricultural experts for critical decisions.':
          'AI-உருவாக்கிய பரிந்துரைகள். முக்கியமான முடிவுகளுக்கு எப்போதும் உள்ளூர் விவசாய நிபுணர்களை அணுகவும்.',
      'Support Team Notified': 'ஆதரவு குழுவுக்கு அறிவிக்கப்பட்டது',
      'Our agricultural experts will review your image and contact you within 24 hours.':
          'எங்கள் விவசாய நிபுணர்கள் உங்கள் படத்தை ஆய்வு செய்து 24 மணி நேரத்திற்குள் உங்களைத் தொடர்பு கொள்வார்கள்.',
      'AI Analysis Results': 'AI பகுப்பாய்வு முடிவுகள்',
      'Powered by': 'மூலம் இயக்கப்படுகிறது',
      'Plant': 'செடி',
      'Expected Recovery': 'எதிர்பார்க்கப்படும் மீட்பு',
      'Symptoms Observed': 'கவனிக்கப்பட்ட அறிகுறிகள்',
      'Treatment Recommendations': 'சிகிச்சை பரிந்துரைகள்',
      'Prevention Measures': 'தடுப்பு நடவடிக்கைகள்',
      'View Complete Analysis': 'முழு பகுப்பாய்வைக் காண்க',
      'AI-powered analysis. Consult agricultural experts for critical decisions.':
          'AI-இயக்கப்படும் பகுப்பாய்வு. முக்கியமான முடிவுகளுக்கு விவசாய நிபுணர்களை அணுகவும்.',
      'Listen': 'கேளுங்கள்',
      'Mild': 'லேசான',
      'Moderate': 'மிதமான',
      'Severe': 'கடுமையான',
      'by': 'மூலம்',
      // Camera Capture Screen
      'AgroAi Pro works best with crops 😎':
          'AgroAi Pro பயிர்களுடன் சிறப்பாக செயல்படுகிறது 😎',
      'Fit the crop damage\nwithin the frame':
          'சட்டகத்திற்குள்\nபயிர் சேதத்தை பொருத்தவும்',
      '1. Get close to the crop and make sure to fit the crop damage within the frame.':
          '1. பயிருக்கு அருகில் செல்லுங்கள் மற்றும் சட்டகத்திற்குள் பயிர் சேதத்தைப் பொருத்துவதை உறுதிசெய்யவும்.',
      '2. Make sure the camera is properly focused on the crop damage.':
          '2. கேமரா பயிர் சேதத்தில் சரியாக கவனம் செலுத்தப்பட்டுள்ளதா என்பதை உறுதிப்படுத்தவும்.',
      "3. Make sure the crop is clearly visible and it's not too dark or bright.":
          '3. பயிர் தெளிவாகத் தெரிகிறது மற்றும் அது மிகவும் இருட்டாகவோ அல்லது பிரகாசமாகவோ இல்லை என்பதை உறுதிப்படுத்தவும்.',
      // Diagnosis History Screen
      'Your diagnoses': 'உங்கள் நோயறிதல்கள்',
      'Clear all': 'அனைத்தையும் அழி',
      'No diagnoses yet': 'இன்னும் நோயறிதல்கள் இல்லை',
      'Capture a crop damage photo to get started':
          'தொடங்க பயிர் சேத புகைப்படத்தை எடுக்கவும்',
      // iNaturalist Map Screen
      'Map: iNaturalist Observations': 'வரைபடம்: iNaturalist காண்புகள்',
      'Markers are clustered by proximity. Zoom in to see individual observations.':
          'குறிப்பாளர்கள் அருகிலுள்ள தன்மையின் அடிப்படையில் குழுமமாக்கப்பட்டுள்ளன. தனியார் காண்புகளைக் காண பெரிதாக்கவும்.',
      'observations': 'காண்புகள்',
      'Observation': 'காண்பு',
      // iNaturalist Nearby Screen
      'Nearby Species (iNaturalist)': 'அருகிலுள்ள இனங்கள் (iNaturalist)',
      'Pests only': 'கீடப்புச்சிகள் மட்டும்',
      'Radius': 'அருகே',
      'Show on Map': 'வரைபடத்தில் காட்டு',
      'View on iNaturalist': 'iNaturalist இல் பார்க்கவும்',
      'Research Grade': 'ஆராய்ச்சி தரம்',
      'Needs ID': 'ID தேவை',
      'Casual': 'தறுவாய்',
      'Error': 'பிழை',
      'Map view': 'வரைபட காட்சி',
      'Open on iNaturalist': 'iNaturalist இல் திறக்கவும்',
      'Unknown': 'தெரியாதது',
      'Observed': 'காணப்பட்டது',
      'km': 'கி.மீ.',
      // AI Chatbot Screen
      'AgroAI': 'AgroAI',
      'Chat History': 'அரட்டை வரலாறு',
      'Clear Chat History': 'அரட்டை வரலாற்றை அழி',
      'Are you sure you want to delete all your chat history? This action cannot be undone.':
          'உங்கள் அனைத்து அரட்டை வரலாற்றையும் நீக்க விரும்புகிறீர்களா? இந்த செயலை செயல்தவிர்க்க முடியாது.',
      'Delete All': 'அனைத்தையும் அழி',
      'Chat history cleared': 'அரட்டை வரலாறு அழிக்கப்பட்டது',
      'No response to read': 'படிக்க பதில் இல்லை',
      'Failed to read response': 'பதிலைப் படிக்க தோல்வி',
      'Unable to initialize voice input. Please check microphone permissions.':
          'குரல் உள்ளீட்டைத் தொடங்க முடியவில்லை. மைக்ரோஃபோன் அனுமதிகளைச் சரிபார்க்கவும்.',
      'Select Image Source': 'படத்தின் மூலத்தைத் தேர்ந்தெடுக்கவும்',
      'Camera': 'கேமரா',
      'Gallery': 'கேலரி',
      'Failed to get response. Please try again.':
          'பதில் பெற தோல்வி. மீண்டும் முயற்சிக்கவும்.',
      'Failed to analyze image. Please try again.':
          'படப் பகுப்பாய்வு தோல்வி. மீண்டும் முயற்சிக்கவும்.',
      'Get instant answers powered by Gemini AI':
          'Gemini AI மூலம் இயக்கப்படும் உடனடி பதில்களைப் பெறுங்கள்',
      'AgroAI is thinking...': 'AgroAI யோசிக்கிறது...',
      'Try Again': 'மீண்டும் முயற்சிக்கவும்',
      'No chat history yet': 'இன்னும் அரட்டை வரலாறு இல்லை',
      'Menu': 'மெனு',
      'New Chat': 'புதிய அரட்டை',
      'AgroAI Search': 'AgroAI தேடல்',
      'Type your question...': 'உங்கள் கேள்வியை தட்டச்சு செய்யவும்...',
      'Send': 'அனுப்பு',
      'Voice Input': 'குரல் உள்ளீடு',
      'Stop Recording': 'பதிவை நிறுத்து',
      'Welcome to AgroAI': 'AgroAI க்கு வரவேற்கிறோம்',
      'Your AI farming assistant': 'உங்கள் AI விவசாய உதவியாளர்',
      'Smart Answers': 'ஸ்மார்ட் பதில்கள்',
      'Get expert farming advice instantly':
          'உடனடியாக நிபுணர் விவசாய ஆலோசனையைப் பெறுங்கள்',
      'Voice Assistant': 'குரல் உதவியாளர்',
      'Speak naturally, get answers':
          'இயல்பாகப் பேசுங்கள், பதில்களைப் பெறுங்கள்',
      'Image Analysis': 'படப் பகுப்பாய்வு',
      'Upload photos for AI diagnosis':
          'AI நோய் கண்டறிதலுக்கு புகைப்படங்களைப் பதிவேற்றவும்',
      'Real-Time Data': 'நேரடி தரவு',
      'Live weather, prices, and market info':
          'நேரடி வானிலை, விலைகள் மற்றும் சந்தை தகவல்',
      'Sign Out': 'வெளியேறு',
      'Suggested Prompts': 'பரிந்துரைக்கப்பட்ட குறிப்புகள்',
      'What crop should I plant this season?':
          'இந்த பருவத்தில் நான் எந்த பயிரை நடவேண்டும்?',
      '🌾 Best fertilizers for rice?': '🌾 அரிசிக்கு சிறந்த உரங்கள்?',
      '☀️ How to protect crops from heat?':
          '☀️ வெப்பத்திலிருந்து பயிர்களைப் பாதுகாப்பது எப்படி?',
      '🐛 Common pests in my area?': '🐛 எனது பகுதியில் பொதுவான பூச்சிகள்?',
      '💰 Current market prices?': '💰 தற்போதைய சந்தை விலைகள்?',
      '🚜 Modern farming techniques?': '🚜 நவீன விவசாய நுட்பங்கள்?',
      'Read Aloud': 'சத்தமாக படி',
      'Stop Reading': 'படிப்பதை நிறுத்து',
      'Copy': 'நகலெடு',
      'Copied to clipboard': 'கிளிப்போர்டுக்கு நகலெடுக்கப்பட்டது',
      'Product Details': 'தயாரிப்பு விவரங்கள்',
      'Loading product information...': 'தயாரிப்பு தகவல் ஏற்றப்படுகிறது...',
      'View More': 'மேலும் காண்க',
      'Search Google': 'Google தேடல்',
      'Could not fetch product details':
          'தயாரிப்பு விவரங்களைப் பெற முடியவில்லை',
      'Conversation ended. Voice mode stopped.':
          'உரையாடல் முடிந்தது. குரல் பயன்முறை நிறுத்தப்பட்டது.',
      'Analyzing image...': 'படம் பகுப்பாய்வு செய்யப்படுகிறது...',
      '📸 Image Analysis': '📸 படப் பகுப்பாய்வு',
      // Voice Assistant Screen
      'Retry': 'மீண்டும் முயற்சிக்கவும்',
      'Initializing voice services...': 'குரல் சேவைகளை தொடங்குகிறது...',
      'Failed to initialize voice services': 'குரல் சேவைகளை தொடங்க முடியவில்லை',
      '🌾 Crop Advisory': '🌾 பயிர் ஆலோசனை',
      '🛒 Agricultural Stores': '🛒 விவசாய கடைகள்',
      '☀️ Weather Intelligence': '☀️ வானிலை தகவல்',
      '📊 Market Prices': '📊 சந்தை விலைகள்',
      '💰 Finance & Insurance': '💰 நிதி மற்றும் காப்பீடு',
      '🎓 Govt Schemes': '🎓 அரசு திட்டங்கள்',
      // AI Response Widgets
      'Current Location': 'தற்போதைய இடம்',
      'Clear Sky': 'தெளிவான வானம்',
      'Humidity': 'ஈரப்பதம்',
      'Wind': 'காற்று',
      'Rain': 'மழை',
      'Crop Information': 'பயிர் தகவல்',
      'Best Season': 'சிறந்த பருவம்',
      'Soil Type': 'மண் வகை',
      'Growth Duration': 'வளர்ச்சி காலம்',
      'Pest/Disease Alert': 'கீடப்புச்சி/நோய் எச்சரிக்கை',
      'Plant Disease': 'தாவர நோய்',
      'Pest Attack': 'கீடப்புச்சி தாக்குதல்',
      'Prevention': 'தடுப்பு',
      'Action Steps': 'செயல் படிநிலைகள்',
      'Cost Information': 'செலவு தகவல்',
      'Item': 'பொருள்',
      'Available products & prices': 'கிடைக்கும் தயாரிப்புகள் மற்றும் விலைகள்',
      'Product': 'தயாரிப்பு',
      'Contact for price': 'விலைக்கு தொடர்பு கொள்ளவும்',
      'Price on request': 'கேள்விப்படியான விலை',
      'Tap products for more details':
          'மேலும் விவரங்களுக்கு தயாரிப்புகளை தட்டவும்',
      'Nearby': 'அருகிலுள்ள',
      'Finding locations near you...':
          'உங்களுக்கு அருகிலுள்ள இடங்களைக் கண்டறிகிறது...',
      'Popular locations': 'பொபுலர் இடங்கள்',
      'View Map': 'வரைபடம் பார்',
      'Get Directions': 'வழிகாட்டுதல்களைப் பெறுக',
      'Using your location to find nearest':
          'உங்கள் இடத்தைப் பயன்படுத்தி அருகிலுள்ளதை கண்டறிகிறது',
      'AI Response': 'AI பதில்',
      'more products available': 'மேலும் தயாரிப்புகள் கிடைக்கும்',
      'In Stock': 'ஸ்டாக்கில் உள்ளது',
      'Out of Stock': 'ஸ்டாக்கில் இல்லை',
      // Interactive Chat Panel
      'AgroAI Assistant': 'AgroAI உதவியாளர்',
      'English': 'ஆங்கிலம்',
      // User Profiles Screen
      'My profile': 'எனது சுயவிவரம்',
      'Give Feedback': 'கருத்து தெரிவிக்கவும்',
      'Recommend AgroAI Pro': 'AgroAI Pro பரிந்துரைக்கவும்',
      'Contact & Social': 'தொடர்பு & சமூக',
      'Thanks': 'நன்றி',
      'Thanks to our community and contributors!':
          'எங்கள் சமூகம் மற்றும் பங்களிப்பாளர்களுக்கு நன்றி!',
      'Legal Notices': 'சட்ட அறிவிப்புகள்',
      'Address.': 'முகவரி',
      'Edit profile': 'சுயவிவரத்தைத் திருத்து',
      'Enter your name': 'உங்கள் பெயரை உள்ளிடவும்',
      'Describe yourself to others': 'மற்றவர்களுக்கு உங்களை விவரிக்கவும்',
      'Language & Country': 'மொழி & நாடு',
      'Select app language': 'பயன்பாட்டு மொழியைத் தேர்ந்தெடுக்கவும்',
      'Where are you located?': 'நீங்கள் எங்கு அமைந்துள்ளீர்கள்?',
      'Use my location': 'எனது இடத்தைப் பயன்படுத்து',
      'Detect again': 'மீண்டும் கண்டறி',
      'Taluka (optional)': 'தாலுகா (விரும்பினால்)',
      'Enter a valid 6-digit PIN code':
          'சரியான 6-இலக்க பின் குறியீட்டை உள்ளிடவும்',
      'Your Community languages': 'உங்கள் சமூக மொழிகள்',
      'Error saving to cloud:': 'கிளவுடில் சேமிப்பதில் பிழை:',
      'Unable to fetch location:': 'இடத்தைப் பெற முடியவில்லை:',
      '📍 Location detected via': '📍 இடம் கண்டறியப்பட்டது',
      'GPS:': 'GPS:',
      'Primary location for weather & nearby stores':
          'வானிலை & அருகிலுள்ள கடைகளுக்கான முதன்மை இடம்',
      // Detailed Weather Screen
      'Detailed Weather': 'விரிவான வானிலை',
      'Detailed Weather Screen': 'விரிவான வானிலை திரை',
      'This screen will show comprehensive weather information including forecasts, spraying conditions, and detailed analytics.':
          'இந்த திரை முன்னறிவிப்புகள், தெளிக்கும் நிலைமைகள் மற்றும் விரிவான பகுப்பாய்வுகள் உள்ளிட்ட விரிவான வானிலை தகவலைக் காட்டும்.',
      'Temperature: 27°C': 'வெப்பநிலை: 27°C',
      'Humidity: 65%': 'ஈரப்பதம்: 65%',
      'Wind: 12 km/h': 'காற்று: 12 கி.மீ/மணி',
      'Condition: Partly Cloudy': 'நிலை: பகுதி மேகமூட்டம்',
      // Weather Demo App
      'AgroAI Pro - Weather Demo': 'AgroAI Pro - வானிலை டெமோ',
      'Weather & Spraying Conditions': 'வானிலை & தெளிக்கும் நிலைமைகள்',
      'Enhanced feature following Plantix app patterns':
          'Plantix பயன்பாட்டு வடிவங்களைப் பின்பற்றும் மேம்படுத்தப்பட்ட அம்சம்',
      'Open Weather Details': 'வானிலை விவரங்களைத் திறக்கவும்',
      'View Feature Demo': 'அம்ச டெமோவைக் காண்க',
      // Weather Feature Demo
      'Weather Features Demo': 'வானிலை அம்சங்கள் டெமோ',
      'Real-time temp + min/max': 'நேரடி வெப்பநிலை + குறைந்தபட்சம்/அதிகபட்சம்',
      'Levels': 'நிலைகள்',
      'Optimal humidity tracking': 'உகந்த ஈரப்பதம் கண்காணிப்பு',
      'Speed & Dir': 'வேகம் & திசை',
      'For spraying & irrigation': 'தெளித்தல் & நீர்ப்பாசனத்திற்கு',
      'Sun exposure levels': 'சூரிய வெளிப்பாடு நிலைகள்',
      'AI-based recommendations': 'AI-அடிப்படையிலான பரிந்துரைகள்',
      '7-Day': '7-நாள்',
      'Extended weekly outlook': 'நீட்டிக்கப்பட்ட வார கண்ணோட்டம்',
      'feature coming soon!': 'அம்சம் விரைவில் வருகிறது!',
      // Weather Intelligence Screen - Tamil translations
      'Pressure': 'அழுத்தம்',
      'Cloud Cover': 'மேக மூட்டம்',
      'Air Quality': 'காற்று தரம்',
      'AQI': 'AQI',
      "Today's Hourly": "இன்றைய மணிநேர",
      'Set Alert': 'எச்சரிக்கை அமை',
      'Soil & Crop Live Insights': 'மண் மற்றும் பயிர் நேரடி நுண்ணறிவு',
      'Location unavailable:': 'இடம் கிடைக்கவில்லை:',
      'unknown error': 'தெரியாத பிழை',
      'Today': 'இன்று',
      'Tomorrow': 'நாளை',
      '0% rain': '0% மழை',
      '10% rain': '10% மழை',
      '85% rain': '85% மழை',
      '45% rain': '45% மழை',
      '20% rain': '20% மழை',
      '5% rain': '5% மழை',
      'Perfect for irrigation and field work':
          'நீர்ப்பாசனம் மற்றும் வயல் வேலைக்கு ஏற்றது',
      'Good day for planting activities': 'நடவு செயல்களுக்கு நல்ல நாள்',
      'Avoid outdoor farming activities':
          'வெளிப்புற விவசாய செயல்களை தவிர்க்கவும்',
      'Light work possible, monitor soil drainage':
          'லேசான வேலை சாத்தியம், மண் வடிகால் கண்காணிக்கவும்',
      'Resume normal farming activities':
          'சாதாரண விவசாய செயல்களை மீண்டும் தொடங்கவும்',
      'Excellent for harvesting and spraying':
          'அறுவடை மற்றும் தெளிப்புக்கு சிறந்தது',
      'Perfect weather for all farm activities':
          'அனைத்து பண்ணை செயல்களுக்கும் சரியான வானிலை',
      'Farm Advisory': 'பண்ணை ஆலோசனை',
      'Irrigation Recommendation': 'நீர்ப்பாசன பரிந்துரை',
      'high': 'அதிக',
      'medium': 'மிதமான',
      'urgent': 'அவசர',
      'High evaporation expected. Increase irrigation frequency by 20% for the next 3 days.':
          'அதிக ஆவியாதல் எதிர்பார்க்கப்படுகிறது. அடுத்த 3 நாட்களுக்கு நீர்ப்பாசன அடிக்கடியை 20% அதிகரிக்கவும்.',
      'Early morning (5-7 AM) and evening (6-8 PM)':
          'அதிகாலை (5-7 AM) மற்றும் மாலை (6-8 PM)',
      'Pesticide Spraying Alert': 'பூச்சிக்கொல்லி தெளிப்பு எச்சரிக்கை',
      'Low wind conditions ideal for spraying tomorrow morning. Wind speed: 6 km/h':
          'நாளை காலை தெளிப்புக்கு குறைந்த காற்று நிலைகள் சிறந்தது. காற்று வேகம்: 6 km/h',
      'Tomorrow 6-9 AM': 'நாளை காலை 6-9',
      'Optimal Planting Window': 'சிறந்த நடவு நேரம்',
      'Soil moisture and temperature perfect for sowing kharif crops in next 2 days.':
          'அடுத்த 2 நாட்களில் கரிப் பயிர்களை விதைக்க மண் ஈரப்பதம் மற்றும் வெப்பநிலை சரியானது.',
      'Next 48 hours': 'அடுத்த 48 மணிநேரம்',
      'Heavy Rain Warning': 'கனமழை எச்சரிக்கை',
      'Heavy rainfall (85mm) expected Wednesday. Ensure proper drainage and protect crops.':
          'புதன்கிழமை கனமழை (85mm) எதிர்பார்க்கப்படுகிறது. சரியான வடிகால் உறுதிப்படுத்தி பயிர்களை பாதுகாக்கவும்.',
      'Wednesday 12-6 PM': 'புதன்கிழமை 12-6 PM',
      'Sugarcane': 'கரும்பு',
      'Transplanting': 'நடவு செய்தல்',
      'Flowering': 'பூக்கும்',
      'Grand Growth': 'பெரிய வளர்ச்சி',
      'Fruiting': 'கனி தருதல்',
      'Favorable': 'சாதகமான',
      'Caution': 'எச்சரிக்கை',
      'Excellent': 'சிறந்த',
      'Warning': 'எச்சரிக்கை',
      'Maintain 2-3 cm water level. Current weather ideal for transplanting.':
          '2-3 cm நீர் நிலை பராமரிக்கவும். தற்போதைய வானிலை நடவுக்கு ஏற்றது.',
      'Continue transplanting over next 3 days':
          'அடுத்த 3 நாட்களில் நடவு தொடரவும்',
      'Reduce irrigation frequency due to high humidity. Monitor for bollworm.':
          'அதிக ஈரப்பதம் காரணமாக நீர்ப்பாசன அடிக்கடியை குறைக்கவும். பட்டுப்புழுவை கண்காணிக்கவும்.',
      'Apply organic pest control if needed':
          'தேவைப்பட்டால் இயற்கை பூச்சி கட்டுப்பாட்டை பயன்படுத்தவும்',
      'Increase irrigation due to high temperature. Perfect growing conditions.':
          'அதிக வெப்பநிலை காரணமாக நீர்ப்பாசனத்தை அதிகரிக்கவும். சிறந்த வளரும் நிலைகள்.',
      'Apply fertilizer after irrigation':
          'நீர்ப்பாசனத்திற்கு பிறகு உரம் இடவும்',
      'Protect from rain on Wednesday. Ensure staking is secure.':
          'புதன்கிழமை மழையில் இருந்து பாதுகாக்கவும். ஆதரவு பாதுகாப்பாக உள்ளது என்பதை உறுதிப்படுத்தவும்.',
      'Cover plants before rain': 'மழைக்கு முன் செடிகளை மூடவும்',
      'Growth Stage:': 'வளர்ச்சி நிலை:',
      'Weather Guidance': 'வானிலை வழிகாட்டுதல்',
      'Recommended Action': 'பரிந்துரைக்கப்பட்ட நடவடிக்கை',
      'Confidence:': 'நம்பிக்கை:',
      'Pre-Monsoon': 'மழைக்கு முன்',
      'Upcoming Season: Monsoon (Kharif)':
          'வரவிருக்கும் பருவம்: மழைக்காலம் (கரீப்)',
      'Millet': 'தினை',
      'Highly Recommended Plants': 'மிகவும் பரிந்துரைக்கப்பட்ட தாவரங்கள்',
      'Vegetable': 'காய்கறி',
      'Legume': 'பருப்பு',
      'Perfect temperature (25-30°C) and moderate humidity for growth':
          'வளர்ச்சிக்கு சரியான வெப்பநிலை (25-30°C) மற்றும் மிதமான ஈரப்பதம்',
      'Immediate planting recommended': 'உடனடி நடவு பரிந்துரை',
      '90-120 days': '90-120 நாட்கள்',
      '300-500 quintals/hectare': '300-500 குவிண்டால்/ஹெக்டேர்',
      '₹15-25/kg': '₹15-25/kg',
      'Plant in well-drained soil': 'நன்கு வடிகால் செய்யப்பட்ட மண்ணில் நடவும்',
      'Provide support for climbing': 'ஏறுவதற்கு ஆதரவு அளிக்கவும்',
      'Regular watering in morning': 'காலையில் வழக்கமான நீர்ப்பாசனம்',
      'Protect from heavy rain': 'கனமழையில் இருந்து பாதுகாக்கவும்',
      'Start Growing': 'வளர்க்க தொடங்கவும்',
      'Current humidity (72%) and temperature ideal for capsicum cultivation':
          'தற்போதைய ஈரப்பதம் (72%) மற்றும் வெப்பநிலை குடமிளகாய் சாகுபடிக்கு ஏற்றது',
      'Next 2 weeks optimal': 'அடுத்த 2 வாரங்கள் சிறந்தது',
      '100-130 days': '100-130 நாட்கள்',
      'Medium-High': 'மிதமான-அதிக',
      '200-400 quintals/hectare': '200-400 குவிண்டால்/ஹெக்டேர்',
      '₹30-50/kg': '₹30-50/kg',
      'Requires consistent moisture': 'நிலையான ஈரப்பதம் தேவை',
      'Shade during extreme heat': 'தீவிர வெப்பத்தின் போது நிழல்',
      'Good for greenhouse cultivation': 'பசுமைக்குடில் சாகுபடிக்கு நல்லது',
      'Regular fertilization needed': 'வழக்கமான உரம் தேவை',
      'Excellent growing conditions with upcoming rain forecast':
          'வரவிருக்கும் மழை முன்னறிவிப்புடன் சிறந்த வளரும் நிலைகள்',
      'Plant before heavy rain (2 day)': 'கனமழைக்கு முன் நடவும் (2 நாள்)',
      '60-80 days': '60-80 நாட்கள்',
      'Low-Medium': 'குறைந்த-மிதமான',
      '80-120 quintals/hectare': '80-120 குவிண்டால்/ஹெக்டேர்',
      '₹20-35/kg': '₹20-35/kg',
      'Fast growing crop': 'வேகமாக வளரும் பயிர்',
      'Nitrogen-fixing benefits soil': 'நைட்ரஜன்-பிக்சிங் மண்ணுக்கு பயன்',
      'Good companion crop': 'நல்ல துணை பயிர்',
      'Harvest before full maturity':
          'முழு முதிர்ச்சிக்கு முன் அறுவடை செய்யவும்',
      'Suitable Plants': 'பொருத்தமான தாவரங்கள்',
      'Cucumber': 'வெள்ளரிக்காய்',
      'Good conditions but monitor for high humidity diseases':
          'நல்ல நிலைகள் ஆனால் அதிக ஈரப்பதம் நோய்களை கண்காணிக்கவும்',
      'Suitable with precautions': 'முன்னெச்சரிக்கைகளுடன் பொருத்தமானது',
      '50-70 days': '50-70 நாட்கள்',
      '150-300 quintals/hectare': '150-300 குவிண்டால்/ஹெக்டேர்',
      '₹10-20/kg': '₹10-20/kg',
      'Ensure good drainage': 'நல்ல வடிகால் உறுதிப்படுத்தவும்',
      'Mulching recommended': 'மல்ச்சிங் பரிந்துரை',
      'Monitor for mildew': 'பூஞ்சை காளான் கண்காணிக்கவும்',
      'Harvest regularly for continuous production':
          'தொடர்ச்சியான உற்பத்திக்கு வழக்கமாக அறுவடை செய்யவும்',
      'Consider Growing': 'வளர்க்க பரிசீலிக்கவும்',
      'Okra': 'வெண்டைக்காய்',
      'Heat tolerant, suitable for current conditions':
          'வெப்பம் தாங்கும், தற்போதைய நிலைகளுக்கு பொருத்தமானது',
      'Good time to plant': 'நடவு செய்ய நல்ல நேரம்',
      '50-60 days': '50-60 நாட்கள்',
      '100-150 quintals/hectare': '100-150 குவிண்டால்/ஹெக்டேர்',
      '₹15-30/kg': '₹15-30/kg',
      'Drought tolerant crop': 'வறட்சி தாங்கும் பயிர்',
      'Regular harvesting extends season':
          'வழக்கமான அறுவடை பருவத்தை நீட்டிக்கிறது',
      'Choose warm climate variety': 'வெப்பமான காலநிலை வகையை தேர்ந்தெடுக்கவும்',
      'Minimal pest problems': 'குறைந்த பூச்சி பிரச்சினைகள்',
      'Spinach': 'கீரை',
      'Leafy Green': 'இலை பசுமை',
      'Cool weather preferred, current conditions acceptable':
          'குளிர்ந்த வானிலை விரும்பப்படுகிறது, தற்போதைய நிலைகள் ஏற்றுக்கொள்ளத்தக்கது',
      'Plant in shaded areas': 'நிழல் பகுதிகளில் நடவும்',
      '30-45 days': '30-45 நாட்கள்',
      '50-80 quintals/hectare': '50-80 குவிண்டால்/ஹெக்டேர்',
      '₹12-25/kg': '₹12-25/kg',
      'Prefers partial shade': 'பகுதி நிழலை விரும்புகிறது',
      'Protect from afternoon heat': 'பிற்பகல் வெப்பத்திலிருந்து பாதுகாக்கவும்',
      'Regular soil moisture': 'வழக்கமான மண் ஈரப்பதம்',
      'Cool season crop': 'குளிர்காலப் பயிர்',
      'Not Recommended Now': 'இப்போது பரிந்துரைக்கப்படவில்லை',
      'Cauliflower': 'காலிபிளவர்',
      'Too warm for optimal growth, wait for cooler weather':
          'சிறந்த வளர்ச்சிக்கு மிகவும் வெப்பம், குளிர்ந்த வானிலைக்காக காத்திருக்கவும்',
      'Wait 2-3 months': '2-3 மாதங்கள் காத்திருக்கவும்',
      'Plan after monsoon': 'மழைக்காலத்திற்கு பிறகு திட்டமிடவும்',
      'Consider greenhouse': 'பசுமைக்குடில் பரிசீலிக்கவும்',
      'Wait for Better Weather': 'சிறந்த வானிலைக்காக காத்திருக்கவும்',
      'Cabbage': 'முட்டைகோஸ்',
      'Prefers cooler temperatures, current weather too warm':
          'குளிர்ந்த வெப்பநிலையை விரும்புகிறது, தற்போதைய வானிலை மிகவும் வெப்பம்',
      'October-November better': 'அக்டோபர்-நவம்பர் சிறந்தது',
      'Wait for winter season': 'குளிர்காலத்திற்காக காத்திருக்கவும்',
      'Try heat-tolerant varieties': 'வெப்பம் தாங்கும் வகைகளை முயற்சிக்கவும்',
      'Carrot': 'கேரட்',
      'Root Vegetable': 'வேர் காய்கறி',
      'High soil temperature affects root development':
          'அதிக மண் வெப்பநிலை வேர் வளர்ச்சியை பாதிக்கிறது',
      'Post-monsoon recommended': 'மழைக்காலத்திற்கு பிறகு பரிந்துரை',
      'Plant in raised beds': 'உயர்த்தப்பட்ட படுக்கைகளில் நடவும்',
      'Avoid extreme heat': 'தீவிர வெப்பத்தை தவிர்க்கவும்',
      'Wait for cooler weather': 'குளிர்ந்த வானிலைக்காக காத்திருக்கவும்',
      'Why Now?': 'ஏன் இப்போது?',
      'Harvest': 'அறுவடை',
      'Profit': 'லாபம்',
      'Market Price': 'சந்தை விலை',
      'Growing Tips:': 'வளரும் குறிப்புகள்:',
      'Refresh Weather': 'வானிலையை புதுப்பிக்கவும்',
      'Farm Guide': 'பண்ணை வழிகாட்டி',
      'Error:': 'பிழை:',
      'Weather Details': 'வானிலை விவரங்கள்',
      "Today's Hourly Forecast": 'இன்றைய மணிநேர முன்னறிவிப்பு',
      'Now': 'இப்போது',
      'Farm Guidance': 'விவசாய வழிகாட்டுதல்',
      'Location Info': 'இருப்பிட தகவல்',
      'Using Real-Time GPS': 'நேரலை GPS பயன்படுத்துகிறது',
      'Using Saved Location': 'சேமித்த இருப்பிடம் பயன்படுத்துகிறது',
      'Location': 'இருப்பிடம்',
      'Latitude': 'அட்சரேகை',
      'Longitude': 'தீர்க்கரேகை',
      'Enable GPS for accurate weather at your current location':
          'உங்கள் தற்போதைய இடத்தில் துல்லியமான வானிலைக்கு GPS ஐ இயக்கவும்',
      'Use GPS': 'GPS பயன்படுத்து',
      'Updated:': 'புதுப்பிக்கப்பட்டது:',
      'Thundery outbreaks': 'இடியுடன் கூடிய மழை',
      'Thunderstorm': 'இடிமின்னல்',
      'Patchy rain': 'சீரற்ற மழை',
      'Light rain': 'இலேசான மழை',
      'Moderate rain': 'மிதமான மழை',
      'Heavy rain': 'கனமழை',
      'Freezing rain': 'உறைபனி மழை',
      'Rain showers': 'மழை தூறல்',
      'Drizzle': 'பொடி மழை',
      'Snow': 'பனி',
      'Snow showers': 'பனிப்பொழிவு',
      'Sleet': 'பனிமழை',
      'Mist': 'மூடுபனி',
      'Fog': 'அடர்ந்த மூடுபனி',
      'Partly cloudy': 'பகுதியளவு மேகமூட்டம்',
      'Cloudy': 'மேகமூட்டம்',
      'Overcast': 'அடர்ந்த மேகங்கள்',
      'Sunny': 'வெயில்',
      'Heavy Rain': 'கனமழை',
      'Moderate Rain': 'மிதமான மழை',
      'Light Rain': 'இலேசான மழை',
      'Clear Night': 'தெளிவான இரவு',
      'Welcome to': 'வரவேற்கிறோம்',
      'Profile setup': 'சுயவிவர அமைப்பு',
      'Your name': 'உங்கள் பெயர்',
      'App language': 'பயன்பாட்டு மொழி',
      'Country': 'நாடு',
      'Village / Taluka': 'கிராமம் / தாலுகா',
      'Enter your village or taluka name':
          'உங்கள் கிராமம் அல்லது தாலுகா பெயரை உள்ளிடவும்',
      'Community languages': 'சமூக மொழிகள்',
      'Required': 'தேவை',
      'Location filled from GPS': 'GPS இலிருந்து இருப்பிடம் நிரப்பப்பட்டது',
      'Unable to fetch location': 'இருப்பிடத்தைப் பெற முடியவில்லை',
      'New conversation': 'புதிய உரையாடல்',
      'Image selected for analysis':
          'பகுப்பாய்வுக்கு படம் தேர்ந்தெடுக்கப்பட்டது',
      'Take photo': 'புகைப்படம் எடு',
      'Choose from gallery': 'கேலரியிலிருந்து தேர்ந்தெடு',
      'Add a question about the image...': 'படத்தை பற்றி கேள்வி சேர்...',
      'Ask about crops, diseases, weather...':
          'பயிர்கள், நோய்கள், வானிலை பற்றி கேளுங்கள்...',
      'Voice input': 'குரல் உள்ளீடு',
      'Image attached': 'படம் இணைக்கப்பட்டது',
      'Voice service not available': 'குரல் சேவை கிடைக்கவில்லை',
      'Error picking image': 'படத்தைத் தேர்வதில் பிழை',
      'Image analysis request': 'படப் பகுப்பாய்வு கோரிக்கை',

      // Voice Assistant Overlay
      'Agro AI': 'வேளாண் AI',
      'Listening...': 'கேட்கிறது...',
      'Processing...': 'செயலாக்குகிறது...',
      '🌾 Ask me anything about farming':
          '🌾 விவசாயம் பற்றி எனிடம் எதையும் கேளுங்கள்',
      '💧 "How much water for rice crops?"':
          '💧 "நெல் பயிர்களுக்கு எவ்வளவு தண்ணீர்?"',
      '🐛 "How to control pests naturally?"':
          '🐛 "பூச்சிகளை இயற்கையாக எப்படி கட்டுப்படுத்துவது?"',
      '🌱 "Best fertilizer for wheat?"': '🌱 "கோதுமைக்கு சிறந்த உரம்?"',
      '☀️ "When to plant monsoon crops?"':
          '☀️ "பருவமழை பயிர்களை எப்போது நடவு செய்வது?"',

      // Ask Community Screen
      'Ask Community': 'சமூகத்தை கேளுங்கள்',
      'Post to Community': 'சமூகத்தில் இடுகையிடுங்கள்',
      'Select Community Group': 'சமூக குழுவைத் தேர்ந்தெடுங்கள்',
      'Agricultural Advice 🌱': 'விவசாய ஆலோசனை 🌱',
      'Pest Control 🐛': 'பூச்சி கட்டுப்பாடு 🐛',
      'Weather Updates 🌦️': 'வானிலை புதுப்பிப்புகள் 🌦️',
      'Market Prices 💰': 'சந்தை விலைகள் 💰',
      'Your Question': 'உங்கள் கேள்வி',
      'Describe your farming problem or question...\n\nExample:\n• My tomato plants have yellow leaves, what should I do?\n• Which fertilizer is best for rice cultivation?\n• How to control pests naturally?':
          'உங்கள் விவசாய பிரச்சனை அல்லது கேள்வியை விவரிக்கவும்...\n\nஉதாரணம்:\n• என் தக்காளி செடிகளுக்கு மஞ்சள் இலைகள் உள்ளன, நான் என்ன செய்ய வேண்டும்?\n• நெல் சாகுபடிக்கு எந்த உரம் சிறந்தது?\n• பூச்சிகளை இயற்கையாக எப்படி கட்டுப்படுத்துவது?',
      'Add Photo (Optional)': 'புகைப்படம் சேர்க்கவும் (விருப்பம்)',
      'Add Photo of Your Crop/Problem':
          'உங்கள் பயிர்/பிரச்சனை புகைப்படத்தைச் சேர்க்கவும்',
      'Change Photo': 'புகைப்படத்தை மாற்றவும்',
      'Posting...': 'இடுகையிடுகிறது...',
      '💡 Tip: Add a clear photo for better responses':
          '💡 உதவிக்குறிப்பு: சிறந்த பதில்களுக்கு தெளிவான புகைப்படத்தைச் சேர்க்கவும்',
      'Ask your farming questions here. The community and AgroAI will help you!':
          'இங்கே உங்கள் விவசாய கேள்விகளைக் கேளுங்கள். சமூகம் மற்றும் AgroAI உங்களுக்கு உதவும்!',
      'Please write a question or select an image':
          'தயவுசெய்து கேள்வி எழுதுங்கள் அல்லது படத்தைத் தேர்ந்தெடுக்கவும்',
      '✅ Question posted successfully!\n💡 AgroAI will respond in 5 min if no one replies':
          '✅ கேள்வி வெற்றிகரமாக இடுகையிடப்பட்டது!\n💡 யாரும் பதிலளிக்கவில்லை என்றால் AgroAI 5 நிமிடங்களில் பதிலளிக்கும்',
      'View': 'பார்க்கவும்',
      'Sorry, I encountered an error. Please try asking again or wait for community members to respond.':
          'மன்னிக்கவும், எனக்கு பிழை ஏற்பட்டது. தயவுசெய்து மீண்டும் கேட்க முயற்சிக்கவும் அல்லது சமூக உறுப்பினர்கள் பதிலளிக்கும் வரை காத்திருக்கவும்.',

      // Community Groups Screen - Tamil
      'Community Groups': 'சமூக குழுக்கள்',
      'Ask the Community': 'சமூகத்தைக் கேளுங்கள்',
      'Tap to start chatting': 'அரட்டை தொடங்க தட்டவும்',
      'No messages yet': 'இன்னும் செய்திகள் இல்லை',
      'Yesterday': 'நேற்று',
      'm ago': 'நிமிடங்களுக்கு முன்',
      'h ago': 'மணிநேரங்களுக்கு முன்',
      'd ago': 'நாட்களுக்கு முன்',
      'members': 'உறுப்பினர்கள்',
      'Pest Control Experts 🐛': 'பூச்சி கட்டுப்பாடு நிபுணர்கள் 🐛',
      'How it Works': 'இது எப்படி வேலை செய்கிறது',
      'Type a message': 'செய்தியை தட்டச்சு செய்யவும்',
      'Photo attached': 'புகைப்படம் இணைக்கப்பட்டது',
      'Be the first to start the conversation!':
          'உரையாடலைத் தொடங்கும் முதல் நபராக இருங்கள்!',
      'Uploading image...': 'படம் பதிவேற்றப்படுகிறது...',
      '✓ Image uploaded successfully!': '✓ படம் வெற்றிகரமாக பதிவேற்றப்பட்டது!',
      '🤖 AI is thinking...': '🤖 AI யோசிக்கிறது...',
      'Type a question first, then tap AI button':
          'முதலில் கேள்வியைத் தட்டச்சு செய்யவும், பின்னர் AI பொத்தானைத் தட்டவும்',
      'Ask AI for help': 'உதவிக்காக AIயைக் கேளுங்கள்',
      'AI Auto-Response: ON': 'AI தானியங்கி-பதில்: ஆன்',
      'AI Auto-Response: OFF': 'AI தானியங்கி-பதில்: ஆஃப்',
      '🤖 AI will respond if no one replies within 5 minutes':
          '🤖 5 நிமிடங்களுக்குள் யாரும் பதிலளிக்கவில்லை என்றால் AI பதிலளிக்கும்',
      '❌ AI auto-responses disabled': '❌ AI தானியங்கி பதில்கள் முடக்கப்பட்டன',
      'AI auto-responses are disabled':
          'AI தானியங்கி பதில்கள் முடக்கப்பட்டுள்ளன',
      '✓ Message sent!': '✓ செய்தி அனுப்பப்பட்டது!',
      'AgroAI Assistant ✨': 'AgroAI உதவியாளர் ✨',
      'How Community Chat Works': 'சமூக அரட்டை எப்படி வேலை செய்கிறது',
      'Got it!': 'புரிந்துகொண்டேன்!',
      '💬 Real-time Messaging': '💬 நேரடி செய்தி',
      'All messages are synced in real-time with other farmers. You can share text, images, and get instant responses from the community.':
          'அனைத்து செய்திகளும் மற்ற விவசாயிகளுடன் நேரடியாக ஒத்திசைக்கப்படுகின்றன. நீங்கள் உரை, படங்களைப் பகிரலாம் மற்றும் சமூகத்திலிருந்து உடனடி பதில்களைப் பெறலாம்.',
      '🤖 AI Assistant': '🤖 AI உதவியாளர்',
      'AgroAI automatically responds if no one replies within 30 seconds. You can also manually ask AI by tapping the 🧠 button.':
          '30 வினாடிகளுக்குள் யாரும் பதிலளிக்கவில்லை என்றால் AgroAI தானாகவே பதிலளிக்கும். நீங்கள் 🧠 பொத்தானைத் தட்டுவதன் மூலம் கைமுறையாக AIயைக் கேட்கலாம்.',
      '🌍 Language Support': '🌍 மொழி ஆதரவு',
      'AI responds in your selected language':
          'AI உங்கள் தேர்ந்தெடுக்கப்பட்ட மொழியில் பதிலளிக்கிறது',
      'Set your language in Profile > Language Preferences.':
          'சுயவிவரம் > மொழி விருப்பத்தேர்வுகளில் உங்கள் மொழியை அமைக்கவும்.',
      '🔔 AI Auto-Response Toggle': '🔔 AI தானியங்கி-பதில் மாற்றி',
      'Use the robot icon (🤖) in the top bar to enable/disable automatic AI responses. When disabled, AI only responds when you tap the 🧠 button.':
          'தானியங்கி AI பதில்களை இயக்க/முடக்க மேல் பட்டியில் உள்ள ரோபோ ஐகானை (🤖) பயன்படுத்தவும். முடக்கப்பட்டால், நீங்கள் 🧠 பொத்தானைத் தட்டும்போது மட்டுமே AI பதிலளிக்கும்.',
      '📷 Image Sharing': '📷 படப் பகிர்வு',
      'Tap the image icon to share photos of crops, pests, or diseases. AI can analyze images and provide advice.':
          'பயிர்கள், பூச்சிகள் அல்லது நோய்களின் புகைப்படங்களைப் பகிர படத்தின் ஐகானைத் தட்டவும். AI படங்களை பகுப்பாய்வு செய்து ஆலோசனை வழங்க முடியும்.',
      '🗑️ Chat History': '🗑️ அரட்டை வரலாறு',
      'Messages older than 7 days are automatically deleted to keep chats relevant and storage-efficient.':
          'அரட்டைகளைப் பொருத்தமானதாகவும் சேமிப்பு-திறனுள்ளதாகவும் வைத்திருக்க 7 நாட்களுக்கு மேற்பட்ட செய்திகள் தானாகவே நீக்கப்படும்.',
      'Clear Chat History?': 'அரட்டை வரலாற்றை அழிக்கவா?',
      'This will permanently delete all messages in this group. This action cannot be undone.\n\nNote: This only clears messages, not the group itself.':
          'இது இந்த குழுவில் உள்ள அனைத்து செய்திகளையும் நிரந்தரமாக நீக்கும். இந்த செயலை செயல்தவிர்க்க முடியாது.\n\nகுறிப்பு: இது செய்திகளை மட்டுமே அழிக்கிறது, குழுவை அல்ல.',
      'Clear History': 'வரலாற்றை அழி',
      'Clearing chat history...': 'அரட்டை வரலாறு அழிக்கப்படுகிறது...',
      '✓ Cleared': '✓ அழிக்கப்பட்டது',
      'Error clearing history': 'வரலாற்றை அழிப்பதில் பிழை',
      'Crop Health (NDVI/LAI/Chl)': 'பயிர் ஆரோக்கியம் (NDVI/LAI/Chl)',
      'No data': 'தரவு இல்லை',
      'Loading crop health data...': 'பயிர் ஆரோக்கிய தரவு ஏற்றப்படுகிறது...',
      'NDVI': 'NDVI',
      'LAI (proxy)': 'LAI (பிராக்ஸி)',
      'Chlorophyll idx (proxy)': 'குளோரோபில் idx (பிராக்ஸி)',
      'Vegetation Index': 'தாவர குறியீடு',
      'Leaf Area Index': 'இலை பகுதி குறியீடு',
      'Chlorophyll Content': 'குளோரோபில் உள்ளடக்கம்',
      'See relevant information on': 'தொடர்புடைய தகவலைக் காண்க',
      'Sowing Date': 'விதைப்பு தேதி',
      'By Task': 'பணியின் படி',
      'By Stage': 'நிலையின் படி',
      'Plant Selection': 'தாவர தேர்வு',
      'Planting': 'நடவு',
      'Plant Training': 'தாவர பயிற்சி',
      'Monitoring': 'கண்காணிப்பு',
      'Site Selection': 'இடம் தேர்வு',
      'Field Preparation': 'வயல் தயாரிப்பு',
      'Weeding': 'களை நீக்கம்',
      'Fertilization Organic': 'இயற்கை உரம்',
      'Fertilization Chemical': 'இரசாயன உரம்',
      'Preventive Measure': 'தடுப்பு நடவடிக்கை',
      'Plant Protection Chemical': 'இரசாயன தாவர பாதுகாப்பு',
      'Plant Protection Organic': 'இயற்கை தாவர பாதுகாப்பு',
      'Harvesting': 'அறுவடை',
      'Post Harvest': 'அறுவடைக்கு பின்',
      '🤖 AI is creating your cultivation plan...':
          '🤖 AI உங்கள் சாகுபடி திட்டத்தை உருவாக்குகிறது...',
      'Generating stage-by-stage tasks for':
          'க்கு நிலை வாரியான பணிகளை உருவாக்குகிறது',
      'Cultivation Plan': 'சாகுபடி திட்டம்',
      'Regenerate Plan': 'திட்டத்தை மீண்டும் உருவாக்கு',
      'Overall Progress': 'ஒட்டுமொத்த முன்னேற்றம்',
      'Complete': 'முழுமை',
      'Completed on': 'அன்று முடிந்தது',
      'Tasks:': 'பணிகள்:',
      'Generate Your Cultivation Plan':
          'உங்கள் சாகுபடி திட்டத்தை உருவாக்குங்கள்',
      'AI will create a personalized stage-by-stage checklist for':
          'AI உங்களுக்காக தனிப்பயனாக்கப்பட்ட நிலை வாரியான சரிபார்ப்பு பட்டியலை உருவாக்கும்',
      'cultivation based on your sowing date.':
          'உங்கள் விதைப்பு தேதியின் அடிப்படையில் சாகுபடி.',
      'Choose the date your sowing was done or\\nplanned.':
          'உங்கள் விதைப்பு செய்த அல்லது\\nதிட்டமிட்ட தேதியைத் தேர்வு செய்யவும்.',
      'Add sowing date to start': 'தொடங்க விதைப்பு தேதியைச் சேர்க்கவும்',
      '✓ Stage marked as complete!': '✓ நிலை நிறைவானதாக குறிக்கப்பட்டது!',
      'Stage marked as incomplete': 'நிலை முழுமையடையாததாக குறிக்கப்பட்டது',
      'For': 'க்காக',
      'Cultivation': 'சாகுபடி',
      'Read aloud': 'சத்தமாக படிக்கவும்',
      '🤖 AI is generating detailed information...':
          '🤖 AI விரிவான தகவலை உருவாக்குகிறது...',
      'This may take 10-15 seconds': 'இது 10-15 விநாடிகள் ஆகலாம்',
      'AI-Generated Expert Advice': 'AI-உருவாக்கப்பட்ட நிபுணர் ஆலோசனை',
      'This information is AI-generated. Always consult with local agricultural experts for best results.':
          'இந்த தகவல் AI-உருவாக்கப்பட்டது. சிறந்த முடிவுகளுக்கு எப்போதும் உள்ளூர் விவசாய நிபுணர்களை அணுகவும்.',
      // Fertilizer Calculator - Tamil
      'Fertilizer Calculator': 'உர கணக்கீட்டாளர்',
      'Nutrient quantities': 'ஊட்டச்சத்து அளவுகள்',
      'Reset': 'மீட்டமை',
      'Save': 'சேமி',
      'Edit': 'திருத்து',
      'Based on your field size and crop, we\'ve selected a nutrient ratio for you':
          'உங்கள் வயலின் அளவு மற்றும் பயிரின் அடிப்படையில், நாங்கள் உங்களுக்காக ஒரு ஊட்டச்சத்து விகிதத்தைத் தேர்ந்தெடுத்துள்ளோம்',
      'Unit': 'அலகு',
      'Plot size': 'நிலத்தின் அளவு',
      'Sizes smaller than one unit are expressed as 0. Example: half acre = 0.5':
          'ஒரு அலகை விட சிறிய அளவுகள் 0 ஆக வெளிப்படுத்தப்படுகின்றன. உதாரணம்: அரை ஏக்கர் = 0.5',
      'The amount of nutrients is based on your field size and assumes no existing nutrients. If you\'ve tested your field and found nutrient levels, please adjust the recommended amount accordingly':
          'ஊட்டச்சத்துக்களின் அளவு உங்கள் வயலின் அளவை அடிப்படையாகக் கொண்டது மற்றும் தற்போதுள்ள ஊட்டச்சத்துக்கள் இல்லை என்று கருதுகிறது. நீங்கள் உங்கள் வயலை சோதித்து ஊட்டச்சத்து அளவுகளைக் கண்டறிந்திருந்தால், பரிந்துரைக்கப்பட்ட அளவை அதற்கேற்ப சரிசெய்யவும்',
      'Choose your crop': 'உங்கள் பயிரைத் தேர்ந்தெடுக்கவும்',
      'Search crops': 'பயிர்களைத் தேடுங்கள்',
      'Your crops': 'உங்கள் பயிர்கள்',
      'Select your crop': 'உங்கள் பயிரைத் தேர்ந்தெடுக்கவும்',
      'Search': 'தேடு',
      'Other crops': 'பிற பயிர்கள்',
      'Choose your preferred fertilizer combination (recommended amount for one season):':
          'உங்கள் விருப்பமான உர கலவையைத் தேர்ந்தெடுக்கவும் (ஒரு பருவத்திற்கு பரிந்துரைக்கப்பட்ட அளவு):',
      'Opening products soon': 'விரைவில் தயாரிப்புகள் திறக்கப்படும்',
      'Find Products': 'தயாரிப்புகளைக் கண்டறியவும்',
      'Benefits of': 'நன்மைகள்',
      'fertilizer': 'உரம்',
      'Acre': 'ஏக்கர்',
      'Hectare': 'ஹெக்டேர்',
      'Gunta': 'குந்தா',
      'Bags': 'பைகள்',
      'Plan your fertilizer needs for your crops here. First, enter your field size and crop, then tap Calculate.':
          'உங்கள் பயிர்களுக்கான உர தேவைகளை இங்கே திட்டமிடுங்கள். முதலில், உங்கள் வயலின் அளவு மற்றும் பயிரை உள்ளிடவும், பின்னர் கணக்கிடு என்பதைத் தட்டவும்.',
      // Add Field Screen - Tamil
      'Draw your field': 'உங்கள் வயலை வரையவும்',
      'Point': 'புள்ளி',
      'added': 'சேர்க்கப்பட்டது',
      'Point inserted between points':
          'புள்ளிகளுக்கு இடையில் புள்ளி சேர்க்கப்பட்டது',
      'and': 'மற்றும்',
      'Point removed.': 'புள்ளி அகற்றப்பட்டது.',
      'points remaining.': 'புள்ளிகள் மீதமுள்ளன.',
      'Clear All Points': 'அனைத்து புள்ளிகளையும் அழி',
      'Are you sure you want to remove all':
          'நீங்கள் நிச்சயமாக அனைத்தையும் அகற்ற விரும்புகிறீர்களா',
      'points?': 'புள்ளிகள்?',
      'All points cleared': 'அனைத்து புள்ளிகளும் அழிக்கப்பட்டன',
      'Field too large. Please draw a smaller area.':
          'வயல் மிக பெரியது. தயவுசெய்து சிறிய பகுதியை வரையவும்.',
      'Polygon self-intersects. Undo last points.':
          'பலகோணம் சுய-குறுக்கிடுகிறது. கடைசி புள்ளிகளை செயல்தவிர்க்கவும்.',
      'Congratulations 🎉': 'வாழ்த்துகள் 🎉',
      'You created another field': 'நீங்கள் மற்றொரு வயலை உருவாக்கினீர்கள்',
      'Now you can start managing your field and get a tailored fertilization scheme':
          'இப்போது நீங்கள் உங்கள் வயலை நிர்வகிக்கத் தொடங்கலாம் மற்றும் தனிப்பயனாக்கப்பட்ட உர திட்டத்தைப் பெறலாம்',
      'Go to your field': 'உங்கள் வயலுக்குச் செல்லவும்',
      'Tap on the corners of your field to draw the shape':
          'வடிவத்தை வரைய உங்கள் வயலின் மூலைகளில் தட்டவும்',
      'points added': 'புள்ளிகள் சேர்க்கப்பட்டன',
      'Tap blue edges to insert points • Drag points to adjust • Area:':
          'புள்ளிகளை சேர்க்க நீல விளிம்புகளில் தட்டவும் • சரிசெய்ய புள்ளிகளை இழுக்கவும் • பரப்பளவு:',
      'Undo': 'செயல்தவிர்',
      'Create field': 'வயலை உருவாக்கு',
      'Map failed to load': 'வரைபடம் ஏற்ற தோல்வியடைந்தது',
      'Unknown error. Open browser console for details.':
          'தெரியாத பிழை. விவரங்களுக்கு உலாவி கன்சோலைத் திறக்கவும்.',
      'Troubleshooting steps:': 'பிரச்சனை தீர்க்கும் படிகள்:',
      'Getting your location...': 'உங்கள் இடம் பெறப்படுகிறது...',
      '📍 Moved to your current location':
          '📍 உங்கள் தற்போதைய இடத்திற்கு நகர்த்தப்பட்டது',
      'Location Error:': 'இட பிழை:',
      'gunta': 'குந்தா',
      'hectares': 'ஹெக்டேர்கள்',
      'Drag to move • Tap to adjust': 'நகர்த்த இழுக்கவும் • சரிசெய்ய தட்டவும்',
      '📍 Your Location': '📍 உங்கள் இடம்',
      'GPS tracked position': 'GPS கண்காணிக்கப்பட்ட இடம்',
      'Ensure a valid Google Maps JavaScript API key with billing enabled.':
          'பில்லிங் இயக்கப்பட்ட செல்லுபடியாகும் Google வரைபடங்கள் JavaScript API விசையை உறுதிசெய்யவும்.',
      'Enable required APIs: Maps JavaScript API, Geocoding API (if reverse geocode), Geolocation API.':
          'தேவையான APIகளை இயக்கவும்: வரைபடங்கள் JavaScript API, ஜியோகோடிங் API (தலைகீழ் ஜியோகோட் என்றால்), ஜியோலொகேஷன் API.',
      'Check network console for quota or referrer errors.':
          'ஒதுக்கீடு அல்லது பரிந்துரைப்பாளர் பிழைகளுக்கு நெட்வொர்க் கன்சோலைச் சரிபார்க்கவும்.',
      'If using key via --dart-define=GOOGLE_MAPS_API_KEY, confirm build command included it.':
          '--dart-define=GOOGLE_MAPS_API_KEY வழியாக விசையைப் பயன்படுத்தினால், பில்ட் கட்டளை அதை உள்ளடக்கியதை உறுதிப்படுத்தவும்.',
      'Clear browser cache / hard reload if key recently added.':
          'விசை சமீபத்தில் சேர்க்கப்பட்டால் உலாவி தற்காலிகச் சேமிப்பை அழிக்கவும் / கடினமாக மீண்டும் ஏற்றவும்.',
      // Field Detail Screen - Tamil
      'My field': 'எனது வயல்',
      'Edit field name': 'வயல் பெயரை திருத்து',
      'Enter a name that helps you identify this field':
          'இந்த வயலை அடையாளம் காண உதவும் பெயரை உள்ளிடவும்',
      'Field renamed to': 'வயல் பெயர் மாற்றப்பட்டது',
      'Delete field': 'வயலை நீக்கு',
      'Are you sure you want to delete':
          'நீங்கள் நிச்சயமாக நீக்க விரும்புகிறீர்களா',
      'this field': 'இந்த வயல்',
      'This action cannot be undone. All field data will be permanently deleted.':
          'இந்த செயலை மீண்டும் செய்ய முடியாது. அனைத்து வயல் தரவுகளும் நிரந்தரமாக நீக்கப்படும்.',
      'Field deleted successfully': 'வயல் வெற்றிகரமாக நீக்கப்பட்டது',
      'Failed to delete field': 'வயலை நீக்குவதில் தோல்வி',
      'Could not open Google Maps': 'கூகுள் மேப்ஸை திறக்க முடியவில்லை',
      'View on Maps': 'மேப்ஸில் பார்க்க',
      'Spray Advisory': 'தெளிப்பு ஆலோசனை',
      'Fertilizer Calc': 'உர கணக்கீடு',
      'Add Notes': 'குறிப்புகளை சேர்',
      'Share Field': 'வயலை பகிர்',
      'Field Statistics': 'வயல் புள்ளிவிவரங்கள்',
      'Days Active': 'செயலில் உள்ள நாட்கள்',
      'Crop Status': 'பயிர் நிலை',
      'No crop': 'பயிர் இல்லை',
      'Total Nutrients': 'மொத்த ஊட்டச்சத்துக்கள்',
      'kg required': 'கிலோ தேவை',
      'Spray Status': 'தெளிப்பு நிலை',
      'Last:': 'கடைசி:',
      'Add a crop to your field': 'உங்கள் வயலுக்கு ஒரு பயிரை சேர்க்கவும்',
      'Unlock personalized insights tailored to your crop and field':
          'உங்கள் பயிர் மற்றும் வயலுக்கு ஏற்ற தனிப்பயன் நுண்ணறிவுகளை திறக்கவும்',
      'Add crop': 'பயிர் சேர்',
      'TAP': 'தட்டவும்',
      'Recent Activity': 'சமீபத்திய செயல்பாடு',
      'activities': 'செயல்பாடுகள்',
      'Field Created': 'வயல் உருவாக்கப்பட்டது',
      'was created': 'உருவாக்கப்பட்டது',
      'Crop Selected': 'பயிர் தேர்ந்தெடுக்கப்பட்டது',
      'was selected for this field': 'இந்த வயலுக்காக தேர்ந்தெடுக்கப்பட்டது',
      'Nutrients Calculated': 'ஊட்டச்சத்துக்கள் கணக்கிடப்பட்டது',
      'NPK requirements calculated and fertilizer plan generated':
          'NPK தேவைகள் கணக்கிடப்பட்டு உர திட்டம் உருவாக்கப்பட்டது',
      'Spray Advisory Updated': 'தெளிப்பு ஆலோசனை புதுப்பிக்கப்பட்டது',
      'Weather-based spray recommendations updated':
          'வானிலை அடிப்படையிலான தெளிப்பு பரிந்துரைகள் புதுப்பிக்கப்பட்டன',
      'Just now': 'இப்போதுதான்',
      'Notes saved successfully!': 'குறிப்புகள் வெற்றிகரமாக சேமிக்கப்பட்டன!',
      'Location updated successfully!': 'இடம் வெற்றிகரமாக புதுப்பிக்கப்பட்டது!',
      'Field data ready to share!': 'வயல் தரவு பகிர தயாராக உள்ளது!',
      'Copied to clipboard!': 'கிளிப்போர்டுக்கு நகலெடுக்கப்பட்டது!',
      'Optimal': 'உகந்தது',
      'Unfavourable': 'சாதகமற்றது',
      'Poor': 'மோசமானது',
      'Perfect conditions for spraying. Go ahead!':
          'தெளிப்பதற்கான சரியான சூழ்நிலைகள். தொடரவும்!',
      'Proceed with caution. Monitor conditions closely.':
          'எச்சரிக்கையுடன் தொடரவும். நிலைமைகளை நெருக்கமாக கண்காணிக்கவும்.',
      'Not recommended to spray right now.':
          'இப்போது தெளிக்க பரிந்துரைக்கப்படவில்லை.',
      'Current Weather Conditions': 'தற்போதைய வானிலை நிலைமைகள்',
      'Wind Speed': 'காற்றின் வேகம்',
      'Delta T': 'டெல்டா T',
      'Action Required': 'நடவடிக்கை தேவை',
      '24-Hour Forecast': '24-மணி நேர முன்னறிவிப்பு',
      'Plan your spraying schedule based on weather predictions':
          'வானிலை கணிப்புகளின் அடிப்படையில் உங்கள் தெளிப்பு அட்டவணையை திட்டமிடவும்',
      'Best Times to Spray': 'தெளிக்க சிறந்த நேரங்கள்',
      'Spraying Guidelines': 'தெளித்தல் வழிகாட்டுதல்கள்',
      'Safety Guidelines': 'பாதுகாப்பு வழிகாட்டுதல்கள்',
      'Equipment Recommendations': 'உபகரண பரிந்துரைகள்',
      'Best Practices': 'சிறந்த நடைமுறைகள்',
      'Cool': 'குளிர்ச்சியானது',
      'Check wind direction before spraying':
          'தெளிப்பதற்கு முன் காற்றின் திசையை சரிபார்க்கவும்',
      'Ensure proper PPE is worn': 'சரியான PPE அணிந்துள்ளதை உறுதிசெய்யவும்',
      'Follow label instructions carefully':
          'லேபிள் வழிமுறைகளை கவனமாக பின்பற்றவும்',
      'Keep bystanders away from spray area':
          'தெளிப்பு பகுதியிலிருந்து பார்வையாளர்களை விலக்கி வைக்கவும்',
      'Calibrate your sprayer before use':
          'பயன்படுத்தும் முன் உங்கள் தெளிப்பானை அளவீடு செய்யவும்',
      'Use appropriate nozzle types': 'பொருத்தமான முனை வகைகளை பயன்படுத்தவும்',
      'Maintain proper spray pressure':
          'சரியான தெளிப்பு அழுத்தத்தை பராமரிக்கவும்',
      'Clean equipment after use':
          'பயன்படுத்திய பின் உபகரணங்களை சுத்தம் செய்யவும்',
      'Spray during early morning or late evening':
          'அதிகாலை அல்லது மாலை நேரத்தில் தெளிக்கவும்',
      'Avoid spraying during high temperatures':
          'அதிக வெப்பநிலையின் போது தெளிப்பதை தவிர்க்கவும்',
      'Check weather forecast before spraying':
          'தெளிப்பதற்கு முன் வானிலை முன்னறிவிப்பை சரிபார்க்கவும்',
      'Maintain proper spray overlap':
          'சரியான தெளிப்பு மேலோட்டத்தை பராமரிக்கவும்',
      'Specific Advice for': 'குறிப்பிட்ட ஆலோசனை',
      'Save Field Information': 'வயல் தகவலை சேமி',
      'Saving field information...': 'வயல் தகவலை சேமிக்கிறது...',
      'Field information saved successfully!':
          'வயல் தகவல் வெற்றிகரமாக சேமிக்கப்பட்டது!',
      'Failed to save field information': 'வயல் தகவலை சேமிக்க தோல்வி',
      'Spraying Conditions': 'தெளித்தல் நிலைமைகள்',
      'Current Status': 'தற்போதைய நிலை',
      'What\'s This?': 'இது என்ன?',
      'Delta T measures the evaporation potential':
          'டெல்டா T ஆவியாதல் திறனை அளவிடுகிறது',
      'How It Works': 'இது எப்படி வேலை செய்கிறது',
      'Our spray advisory system analyzes multiple weather factors':
          'எங்கள் தெளிப்பு ஆலோசனை அமைப்பு பல வானிலை காரணிகளை பகுப்பாய்வு செய்கிறது',
      'Temperature & Humidity': 'வெப்பநிலை & ஈரப்பதம்',
      'Delta T combines temperature and relative humidity':
          'டெல்டா T வெப்பநிலை மற்றும் ஒப்பீட்டு ஈரப்பதத்தை ஒருங்கிணைக்கிறது',
      'The difference between temperature and humidity gives us the Delta T value':
          'வெப்பநிலை மற்றும் ஈரப்பதம் இடையேயான வேறுபாடு நமக்கு டெல்டா T மதிப்பை தருகிறது',
      'Delta T Range': 'டெல்டா T வரம்பு',
      'No rain expected. Perfect for spraying.':
          'மழை எதிர்பார்க்கப்படவில்லை. தெளிப்பதற்கு சரியானது.',
      'Light winds help with spray distribution without causing drift.':
          'இலேசான காற்று சறுக்கலை ஏற்படுத்தாமல் தெளிப்பு விநியோகத்திற்கு உதவுகிறது.',
      'Can I Trust This?': 'நான் இதை நம்பலாமா?',
      'Our recommendations are based on proven agricultural science':
          'எங்கள் பரிந்துரைகள் நிரூபிக்கப்பட்ட வேளாண் அறிவியலை அடிப்படையாகக் கொண்டவை',
      'Start spraying operations now':
          'இப்போது தெளித்தல் செயல்பாடுகளை தொடங்கவும்',
      'Use recommended spray pressure and nozzles':
          'பரிந்துரைக்கப்பட்ட தெளிப்பு அழுத்தம் மற்றும் முனைகளை பயன்படுத்தவும்',
      'Monitor wind direction continuously':
          'காற்றின் திசையை தொடர்ந்து கண்காணிக்கவும்',
      'Complete spraying before conditions change':
          'நிலைமைகள் மாறுவதற்கு முன் தெளித்தலை முடிக்கவும்',
      'Consider postponing if possible':
          'முடிந்தால் ஒத்திவைப்பதை கருத்தில் கொள்ளவும்',
      'If spraying, reduce drift potential':
          'தெளிக்கும் போது, சறுக்கல் சாத்தியத்தை குறைக்கவும்',
      'Use larger droplet sizes': 'பெரிய துளி அளவுகளை பயன்படுத்தவும்',
      'Monitor weather conditions closely':
          'வானிலை நிலைமைகளை நெருக்கமாக கண்காணிக்கவும்',
      'Be ready to stop if conditions worsen':
          'நிலைமைகள் மோசமடைந்தால் நிறுத்த தயாராக இருக்கவும்',
      'Wait for better conditions': 'சிறந்த நிலைமைகளுக்காக காத்திருக்கவும்',
      'Check forecast for optimal windows':
          'உகந்த சாளரங்களுக்கான முன்னறிவிப்பை சரிபார்க்கவும்',
      'Prepare equipment for when conditions improve':
          'நிலைமைகள் மேம்படும்போது உபகரணங்களை தயார் செய்யவும்',
      'Consider alternative pest management if urgent':
          'அவசரமானால் மாற்று பூச்சி மேலாண்மையை பரிசீலிக்கவும்',
      "What's this?": 'இது என்ன?',
      'This is our recommendation for the best time to spray your crops considering the current weather conditions.':
          'தற்போதைய வானிலை நிலைமைகளை கருத்தில் கொண்டு உங்கள் பயிர்களுக்கு தெளிப்பதற்கான சிறந்த நேரத்திற்கான எங்கள் பரிந்துரை இது.',
      'Optimal spraying conditions.': 'உகந்த தெளிப்பு நிலைமைகள்.',
      'Moderate spraying conditions: Mixed environmental parameters require careful consideration before spraying.':
          'மிதமான தெளிப்பு நிலைமைகள்: கலப்பு சுற்றுச்சூழல் அளவுருக்கள் தெளிப்பதற்கு முன் கவனமாக பரிசீலனை தேவைப்படுகின்றன.',
      'Unfavourable spraying conditions: Spraying your crops at this time is not recommended. Avoid spraying if possible.':
          'பாதகமான தெளிப்பு நிலைமைகள்: இந்த நேரத்தில் உங்கள் பயிர்களுக்கு தெளிப்பது பரிந்துரைக்கப்படவில்லை. முடிந்தால் தெளிப்பதை தவிர்க்கவும்.',
      'How does it work?': 'இது எவ்வாறு செயல்படுகிறது?',
      'Spraying time depends on precipitation, wind speed, air humidity, and temperature.':
          'தெளிப்பு நேரம் மழைப்பொழிவு, காற்று வேகம், காற்று ஈரப்பதம் மற்றும் வெப்பநிலையை சார்ந்துள்ளது.',
      'Temperature and humidity': 'வெப்பநிலை மற்றும் ஈரப்பதம்',
      'Optimal spraying conditions depend on the evaporation rate and how long a droplet lasts. These factors are affected by air temperature and humidity.':
          'உகந்த தெளிப்பு நிலைமைகள் ஆவியாதல் விகிதம் மற்றும் ஒரு துளி எவ்வளவு காலம் நீடிக்கும் என்பதைப் பொறுத்தது. இந்த காரணிகள் காற்று வெப்பநிலை மற்றும் ஈரப்பதத்தால் பாதிக்கப்படுகின்றன.',
      'Check the graph below for the best conditions, where current humidity and temperature meet in the green area.':
          'சிறந்த நிலைமைகளுக்கு கீழே உள்ள வரைபடத்தை சரிபார்க்கவும், அங்கு தற்போதைய ஈரப்பதம் மற்றும் வெப்பநிலை பச்சை பகுதியில் சந்திக்கின்றன.',
      'Can I trust this?': 'நான் இதை நம்பலாமா?',
      'Trust but verify. While we are confident in our recommendations, actual field conditions may not always align with ideals. So rely on your practical experience first.':
          'நம்புங்கள் ஆனால் சரிபார்க்கவும். எங்கள் பரிந்துரைகளில் நாங்கள் நம்பிக்கையுடன் இருந்தாலும், உண்மையான வயல் நிலைமைகள் எப்போதும் இலட்சியங்களுடன் பொருந்தாது. எனவே முதலில் உங்கள் நடைமுறை அனுபவத்தை நம்பவும்.',
      'Select only the crop you are growing this season':
          'இந்த பருவத்தில் நீங்கள் வளர்க்கும் பயிரை மட்டும் தேர்ந்தெடுக்கவும்',
      '24-Hour Spray Forecast': '24-மணிநேர தெளிப்பு முன்னறிவிப்பு',
      'Plan your spraying activities with weather predictions':
          'வானிலை கணிப்புகளுடன் உங்கள் தெளிப்பு நடவடிக்கைகளை திட்டமிடுங்கள்',
      'Safety First': 'பாதுகாப்பு முதலில்',
      'Equipment Setup': 'உபகரணங்களை அமைத்தல்',
      'Spraying time': 'தெளிக்கும் நேரம்',
      // Field Measurement Service translations
      'sq m': 'சதுர மீ',
      'of': 'இன்',
      'seeds needed': 'விதைகள் தேவை',
      'Rate': 'விகிதம்',
      'hectare': 'ஹெக்டேர்',
      'ML': 'எம்எல்',
      'cubic meters': 'கன மீட்டர்கள்',
      'mm/day': 'மிமீ/நாள்',
      'A field must have at least 3 points':
          'ஒரு வயல் குறைந்தபட்சம் 3 புள்ளிகளைக் கொண்டிருக்க வேண்டும்',
      'Field boundary cannot intersect itself':
          'வயல் எல்லை தன்னைத் தானே குறுக்கிட முடியாது',
      'Field area is too small (< 100 sq m)':
          'வயல் பரப்பளவு மிகவும் சிறியது (< 100 சதுர மீ)',
      'Field area is too large (> 1000 hectares)':
          'வயல் பரப்பளவு மிகவும் பெரியது (> 1000 ஹெக்டேர்கள்)',
      // Fertilizer plan names
      'Straight sources': 'நேரடி மூலங்கள்',
      'DAP based': 'DAP அடிப்படையிலான',
      '10-26-26 based': '10-26-26 அடிப்படையிலான',
      '19-19-19 based': '19-19-19 அடிப்படையிலான',
      'Smart Finance': 'ஸ்மார்ட் ஃபைனான்ஸ்',
      'EMI Calculator': 'EMI கால்குலேட்டர்',
      'Schemes Eligibility': 'திட்ட தகுதி',
      'Government Agricultural Insurance Schemes':
          'அரசு விவசாய காப்பீட்டுத் திட்டங்கள்',
      'Finance Updates & Benefits': 'நிதி புதுப்பிப்புகள் & பலன்கள்',
      'Pradhan Mantri Fasal Bima Yojana (PMFBY)':
          'பிரதான் மந்திரி பஸல் பீமா யோஜனா (PMFBY)',
      'Weather-Based Crop Insurance Scheme (WBCIS)':
          'வானிலை அடிப்படையிலான பயிர் காப்பீட்டுத் திட்டம் (WBCIS)',
      'Livestock Insurance Scheme': 'கால்நடை காப்பீட்டுத் திட்டம்',
      'Kisan Credit Card (KCC)': 'கிசான் கிரெடிட் கார்டு (KCC)',
      'Comprehensive Crop Insurance Scheme':
          'விரிவான பயிர் காப்பீட்டுத் திட்டம்',
      'Unified Package Insurance Scheme':
          'ஒருங்கிணைந்த தொகுப்பு காப்பீட்டுத் திட்டம்',
      'Comprehensive crop insurance with premium subsidy of 50-90% for farmers':
          'விவசாயிகளுக்கு 50-90% பிரீமியம் மானியத்துடன் விரிவான பயிர் காப்பீடு',
      'Coverage against weather conditions like rainfall, temperature, humidity':
          'மழை, வெப்பநிலை, ஈரப்பதம் போன்ற வானிலை நிலைமைகளுக்கு எதிரான பாதுகாப்பு',
      'Protecting livestock against death due to disease, accidents, natural calamities':
          'நோய், விபத்துக்கள், இயற்கை பேரிடர்கள் காரணமாக இறப்பிலிருந்து கால்நடைகளைப் பாதுகாத்தல்',
      'Easy farm credit access with flexible repayment, low interest rates':
          'நெகிழ்வான திருப்பிச் செலுத்துதல், குறைந்த வட்டி விகிதங்களுடன் எளிய விவசாய கடன் அணுகல்',
      'Covers multiple perils including prevented sowing and post-harvest losses':
          'தடுக்கப்பட்ட விதைப்பு மற்றும் அறுவடைக்கு பிந்தைய இழப்புகள் உள்ளிட்ட பல அபாயங்களை உள்ளடக்கியது',
      'Combines life, accident and property insurance for comprehensive protection':
          'விரிவான பாதுகாப்பிற்காக ஆயுள், விபத்து மற்றும் சொத்து காப்பீட்டை ஒருங்கிணைக்கிறது',
      '₹X/Year': '₹X/ஆண்டு',
      'Loan amount (₹)': 'கடன் தொகை (₹)',
      'Interest rate (% p.a.)': 'வட்டி விகிதம் (% ஆண்டுக்கு)',
      'Tenure (months)': 'காலம் (மாதங்கள்)',
      'Calculate EMI': 'EMI கணக்கிடவும்',
      'Monthly EMI': 'மாதாந்திர EMI',
      'Total Interest': 'மொத்த வட்டி',
      'Total Payment': 'மொத்த செலுத்துதல்',
      'State': 'மாநிலம்',
      'Crop': 'பயிர்',
      'Area (e.g., acres)': 'பரப்பளவு (எ.கா., ஏக்கர்)',
      'Check Eligibility': 'தகுதியை சரிபார்க்கவும்',
      'Enter all required fields': 'அனைத்து தேவையான புலங்களையும் உள்ளிடவும்',
      'View Scheme Details': 'திட்ட விவரங்களைக் காண்க',
      'You are eligible for the following schemes:':
          'நீங்கள் பின்வரும் திட்டங்களுக்கு தகுதியுடையவர்:',
      'Select State': 'மாநிலத்தைத் தேர்ந்தெடுக்கவும்',
      'Select Crop': 'பயிரைத் தேர்ந்தெடுக்கவும்',
      'Andhra Pradesh': 'ஆந்திரப் பிரதேசம்',
      'Arunachal Pradesh': 'அருணாச்சலப் பிரதேசம்',
      'Assam': 'அஸ்ஸாம்',
      'Bihar': 'பீகார்',
      'Chhattisgarh': 'சத்தீஸ்கர்',
      'Goa': 'கோவா',
      'Gujarat': 'குஜராத்',
      'Haryana': 'ஹரியானா',
      'Himachal Pradesh': 'இமாச்சலப் பிரதேசம்',
      'Jharkhand': 'ஜார்கண்ட்',
      'Karnataka': 'கர்நாடகா',
      'Kerala': 'கேரளா',
      'Madhya Pradesh': 'மத்தியப் பிரதேசம்',
      'Maharashtra': 'மகாராஷ்டிரா',
      'Manipur': 'மணிப்பூர்',
      'Meghalaya': 'மேகாலயா',
      'Mizoram': 'மிசோரம்',
      'Nagaland': 'நாகாலாந்து',
      'Odisha': 'ஒடிசா',
      'Punjab': 'பஞ்சாப்',
      'Rajasthan': 'ராஜஸ்தான்',
      'Sikkim': 'சிக்கிம்',
      'Tamil Nadu': 'தமிழ் நாடு',
      'Telangana': 'தெலங்கானா',
      'Tripura': 'திரிபுரா',
      'Uttar Pradesh': 'உத்தரப் பிரதேசம்',
      'Uttarakhand': 'உத்தரகண்ட்',
      'West Bengal': 'மேற்கு வங்காளம்',
      'More Info': 'மேலும் தகவல்',
      'State-Specific Resources': 'மாநில-குறிப்பிட்ட வளங்கள்',
      'Government Resources': 'அரசு வளங்கள்',
      'Failed to load PDF. Please try again.':
          'PDF ஐ ஏற்ற முடியவில்லை. தயவுசெய்து மீண்டும் முயற்சிக்கவும்.',
      'PDF downloaded successfully': 'PDF வெற்றிகரமாக பதிவிறக்கப்பட்டது',
      'Failed to download PDF': 'PDF ஐ பதிவிறக்க முடியவில்லை',
      // Government Schemes Screen translations
      'Schemes': 'திட்டங்கள்',
      'Facilities': 'வசதிகள்',
      'Machinery': 'இயந்திரங்கள்',
      'Tech': 'தொழில்நுட்பம்',
      'Links': 'இணைப்புகள்',
      'Search schemes...': 'திட்டங்களைத் தேடவும்...',
      'Search facilities...': 'வசதிகளைத் தேடவும்...',
      'Search machinery...': 'இயந்திரங்களைத் தேடவும்...',
      'Search technologies...': 'தொழில்நுட்பங்களைத் தேடவும்...',
      'Search links...': 'இணைப்புகளைத் தேடவும்...',
      'No schemes found': 'திட்டங்கள் எதுவும் காணப்படவில்லை',
      'Try adjusting your search or filters':
          'உங்கள் தேடல் அல்லது வடிப்பான்களை சரிசெய்ய முயற்சிக்கவும்',
      'No schemes available': 'திட்டங்கள் எதுவும் கிடைக்கவில்லை',
      'Government Facilities & Resources': 'அரசு வசதிகள் & வளங்கள்',
      'State Resources (quick find)': 'மாநில வளங்கள் (விரைவு தேடல்)',
      'Search State Agri Dept': 'மாநில வேளாண் துறையைத் தேடவும்',
      'Schemes in': 'திட்டங்கள்',
      'Tip: Use the buttons above to quickly find official portals and state-specific schemes.':
          'குறிப்பு: அதிகாரப்பூர்வ இணையதளங்கள் மற்றும் மாநில-குறிப்பிட்ட திட்டங்களை விரைவாகக் கண்டறிய மேலே உள்ள பொத்தான்களைப் பயன்படுத்தவும்.',
      'Popular State Portals': 'பிரபலமான மாநில இணையதளங்கள்',
      'Central Government Portals': 'மத்திய அரசு இணையதளங்கள்',
      'Quick Searches': 'விரைவு தேடல்கள்',
      'Remove favorite': 'பிடித்ததை அகற்று',
      'Add to favorites': 'பிடித்தவைகளில் சேர்',
      'Open Portal': 'இணையதளத்தைத் திற',
      'Government Schemes': 'அரசு திட்டங்கள்',
      'Total': 'மொத்தம்',
      'Saved': 'சேமிக்கப்பட்டது',
      'Cannot open link': 'இணைப்பைத் திறக்க முடியவில்லை',
      'irrigation': 'நீர்ப்பாசனம்',
      'postharvest': 'அறுவடைக்கு பின்',
      'power': 'சக்தி',
      'drones': 'ட்ரோன்கள்',
      'sensors': 'உணர்விகள்',
      'remote-sensing': 'தொலைநிலை உணர்தல்',
      'weather': 'வானிலை',
      'protected': 'பாதுகாக்கப்பட்ட',
      'Andaman and Nicobar Islands': 'அந்தமான் மற்றும் நிக்கோபார் தீவுகள்',
      'Chandigarh': 'சண்டிகர்',
      'Dadra and Nagar Haveli and Daman and Diu':
          'தாத்ரா மற்றும் நகர் ஹவேலி மற்றும் தமன் மற்றும் தியூ',
      'Delhi': 'டெல்லி',
      'Jammu and Kashmir': 'ஜம்மு மற்றும் காஷ்மீர்',
      'Ladakh': 'லடாக்',
      'Lakshadweep': 'லட்சத்தீவு',
      'Puducherry': 'புதுச்சேரி',
      // AI Growth Dashboard Screen translations
      'Capture': 'பிடி',
      'History': 'வரலாறு',
      'Insights': 'நுண்ணறிவுகள்',
      '📸 Take Plant Photo': '📸 செடி புகைப்படம் எடுக்கவும்',
      'Capture or upload a photo to track growth, get AI analysis, and predictions.':
          'வளர்ச்சியைக் கண்காணிக்க, AI பகுப்பாய்வு மற்றும் கணிப்புகளைப் பெற புகைப்படத்தைப் பிடிக்கவும் அல்லது பதிவேற்றவும்.',
      'Plant Name': 'செடியின் பெயர்',
      'e.g., Tomato Plant #1, Rose Bush': 'எ.கா., தக்காளி செடி #1, ரோஜா புதர்',
      'Analysis Complete!': 'பகுப்பாய்வு முடிந்தது!',
      'Read analysis aloud': 'பகுப்பாய்வை உரக்கப் படிக்கவும்',
      'How it works': 'இது எவ்வாறு செயல்படுகிறது',
      'No records yet': 'இன்னும் பதிவுகள் இல்லை',
      'Start by capturing your first plant photo!':
          'உங்கள் முதல் செடி புகைப்படத்தைப் பிடிப்பதன் மூலம் தொடங்கவும்!',
      'days ago': 'நாட்களுக்கு முன்பு',
      'No data yet. Start tracking your plants!':
          'இன்னும் தரவு இல்லை. உங்கள் செடிகளைக் கண்காணிக்கத் தொடங்குங்கள்!',
      'Plants Tracked': 'கண்காணிக்கப்பட்ட செடிகள்',
      'Total Photos': 'மொத்த புகைப்படங்கள்',
      'Avg Health': 'சராசரி ஆரோக்கியம்',
      'plant needs attention': 'செடிக்கு கவனம் தேவை',
      'plants need attention': 'செடிகளுக்கு கவனம் தேவை',
      'Need at least 2 photos to compare':
          'ஒப்பிட குறைந்தது 2 புகைப்படங்கள் தேவை',
      'Growth Progress': 'வளர்ச்சி முன்னேற்றம்',
      'days between photos': 'புகைப்படங்களுக்கு இடையில் நாட்கள்',
      'Plant is improving!': 'செடி மேம்படுகிறது!',
      'points': 'புள்ளிகள்',
      'Plant health is stable': 'செடி ஆரோக்கியம் நிலையானது',
      'Plant needs attention': 'செடிக்கு கவனம் தேவை',
      'Comparing photos taken': 'எடுக்கப்பட்ட புகைப்படங்களை ஒப்பிடுதல்',
      'days apart': 'நாட்கள் இடைவெளி',

      // AI Voice Assistant Screen
      'AgroAI Voice Assistant': 'AgroAI குரல் உதவியாளர்',
      'Stop Conversation': 'உரையாடலை நிறுத்து',
      'Unable to initialize voice. Please check permissions.':
          'குரலை தொடங்க முடியவில்லை. அனுமதிகளைச் சரிபார்க்கவும்.',
      'Failed to start listening:': 'கேட்பதைத் தொடங்க முடியவில்லை:',
      'Voice conversation stopped. Tap mic to start again.':
          'குரல் உரையாடல் நிறுத்தப்பட்டது. மீண்டும் தொடங்க மைக்கைத் தட்டவும்.',
      'Voice conversation ended. Tap mic to start new conversation.':
          'குரல் உரையாடல் முடிந்தது. புதிய உரையாடலைத் தொடங்க மைக்கைத் தட்டவும்.',
      '⚙️ Processing your request...':
          '⚙️ உங்கள் கோரிக்கையைச் செயலாக்குகிறது...',
      '🎤 I\'m listening...\nSpeak now':
          '🎤 நான் கேட்கிறேன்...\nஇப்போது பேசுங்கள்',
      '🔊 Speaking...': '🔊 பேசுகிறது...',
      'Initializing Voice Assistant...': 'குரல் உதவியாளரைத் தொடங்குகிறது...',
      '✓ Ready\nTap the microphone to speak':
          '✓ தயார்\nபேச மைக்ரோஃபோனைத் தட்டவும்',
      'You': 'நீங்கள்',
      '🔊 AI is speaking...': '🔊 AI பேசுகிறது...',
      '🎤 Listening... (speak now)': '🎤 கேட்கிறது... (இப்போது பேசுங்கள்)',
      '⚙️ Processing...': '⚙️ செயலாக்குகிறது...',
      '✓ Ready - Tap mic to speak': '✓ தயார் - பேச மைக்கைத் தட்டவும்',
      'Voice Active': 'குரல் செயலில்',
      'Sorry': 'மன்னிக்கவும்',
      'I encountered an error. Please tap mic to try again.':
          'எனக்கு பிழை ஏற்பட்டது. மீண்டும் முயற்சிக்க மைக்கைத் தட்டவும்.',

      // Home Dashboard Screen
      'Farmer features are hidden for your current role.':
          'உங்கள் தற்போதைய பங்குக்கான விவசாயி அம்சங்கள் மறைக்கப்பட்டுள்ளன।',
      'Change role': 'பங்கை மாற்றவும்',
      'Heal your crop': 'உங்கள் பயிரைக் குணப்படுத்துங்கள்',
      'Manage your fields': 'உங்கள் வயல்களை நிர்வகிக்கவும்',
      'Start precision farming': 'துல்லிய விவசாயத்தைத் தொடங்கவும்',
      'Fertilizer\ncalculator': 'உரம்\nகணிப்பான்',
      'Pests &\ndiseases': 'பூச்சிகள் மற்றும்\nநோய்கள்',
      'Pests and\nDisease Alert': 'பூச்சிகள் மற்றும்\nநோய் எச்சரிக்கை',
      'Add field': 'வயலைச் சேர்க்கவும்',
      'Field Profit Estimator': 'வயல் லாப மதிப்பீட்டாளர்',
      'Refreshing videos...': 'வீடியோக்கள் புதுப்பிக்கப்படுகின்றன...',
      'Agricultural Videos 📹': 'வேளாண் வீடியோக்கள் 📹',
      'Most Relevant': 'மிகவும் பொருத்தமானது',
      'Most Recent': 'மிக சமீபத்தியது',
      'Most Popular': 'மிகவும் பிரபலமானது',
      'Search videos...': 'வீடியோக்களைத் தேடுங்கள்...',
      'Loading videos for': 'வீடியோக்கள் ஏற்றப்படுகின்றன',
      'No videos found': 'வீடியோக்கள் எதுவும் கிடைக்கவில்லை',
      'This video is not available yet. Coming soon!':
          'இந்த வீடியோ இன்னும் கிடைக்கவில்லை. விரைவில் வருகிறது!',
      'No diagnoses yet. Take a picture to get started.':
          'இன்னும் கண்டறிதல்கள் இல்லை। தொடங்க படம் எடுக்கவும்.',
      'Failed to open camera:': 'கேமராவைத் திறக்க முடியவில்லை:',
      'Voice input error:': 'குரல் உள்ளீட்டு பிழை:',
      'Thanks for feedback!': 'கருத்துக்கு நன்றி!',
      'Natural & organic techniques for Indian crops':
          'இந்திய பயிர்களுக்கான இயற்கை மற்றும் இயற்கை நுட்பங்கள்',
      'AI Pest Detection': 'AI பூச்சி கண்டறிதல்',
      'Upload images for instant pest & disease diagnosis':
          'உடனடி பூச்சி மற்றும் நோய் கண்டறிதலுக்காக படங்களை பதிவேற்றவும்',
      'Weather Forecast': 'வானிலை முன்னறிவிப்பு',
      'Real-time updates for agriculture planning':
          'விவசாய திட்டமிடலுக்கான நிகழ்நேர புதுப்பிப்புகள்',
      'Soil Health': 'மண் ஆரோக்கியம்',
      'Soil analysis & organic fertilizer recommendations':
          'மண் பகுப்பாய்வு மற்றும் இயற்கை உர பரிந்துரைகள்',
      'Farmer Forum': 'விவசாயி மன்றம்',
      'Connect with fellow farmers & share experiences':
          'சக விவசாயிகளுடன் இணையுங்கள் மற்றும் அனுபவங்களைப் பகிர்ந்து கொள்ளுங்கள்',
      'Market Prices': 'சந்தை விலைகள்',
      'Live mandi prices & crop market trends':
          'நேரடி மண்டி விலைகள் மற்றும் பயிர் சந்தை போக்குகள்',
      'AI Support': 'AI ஆதரவு',
      'Assistance for students & researchers':
          'மாணவர்கள் மற்றும் ஆராய்ச்சியாளர்களுக்கான உதவி',
      'Select Crops': 'பயிர்களைத் தேர்ந்தெடுக்கவும்',
      'Weather unavailable:': 'வானிலை கிடைக்கவில்லை:',
      'Comprehensive weather information for today':
          'இன்றைய விரிவான வானிலை தகவல்',
      'Weather Features': 'வானிலை அம்சங்கள்',
      'UV Index': 'UV குறியீடு',
      'Moderate exposure': 'மிதமான வெளிப்பாடு',
      'Light rain expected': 'லேசான மழை எதிர்பார்க்கப்படுகிறது',
      'No rain expected': 'மழை எதிர்பார்க்கப்படவில்லை',
      'Normal pressure': 'சாதாரண அழுத்தம்',
      'Next 6 days': 'அடுத்த 6 நாட்கள்',
      'No weather data': 'வானிலை தரவு இல்லை',
      'No upcoming weather data': 'வரவிருக்கும் வானிலை தரவு இல்லை',
      'No weather data available': 'வானிலை தரவு கிடைக்கவில்லை',
      'No forecast data available': 'முன்னறிவிப்பு தரவு கிடைக்கவில்லை',
      '• Optimal spraying conditions.': '• உகந்த தெளிப்பு நிலைமைகள்.',
      'Delta T 0–2': 'டெல்டா T 0–2',
      '2–8 (best)': '2–8 (சிறந்தது)',
      '8–10': '8–10',
      '> 10': '> 10',
      'Dry weather prevents wash-off': 'வறண்ட வானிலை கழுவுவதைத் தடுக்கிறது',
      'Go to Profile': 'சுயவிவரத்திற்குச் செல்லவும்',

      // Video Library Screen
      'Video Library': 'வீடியோ நூலகம்',
      ' English': ' English',
      ' हिंदी': ' हिंदी',
      ' తెలుగు': ' తెలుగు',
      ' தமிழ்': ' தமிழ்',
      ' ಕನ್ನಡ': ' ಕನ್ನಡ',
      'Search agricultural videos...': 'வேளாண் வீடியோக்களைத் தேடுங்கள்...',
      'All': 'அனைத்தும்',
      'Techniques': 'நுட்பங்கள்',
      'Equipment': 'கருவிகள்',
      'Pest Control': 'பூச்சி கட்டுப்பாடு',
      'Sustainability': 'நிலைத்தன்மை',
      'Irrigation': 'நீர்ப்பாசனம்',
      'General': 'பொதுவானது',
      'Load videos': 'வீடியோக்களை ஏற்றவும்',

      // Voice Enabled Home Screen
      'Voice assistant initialization failed. Please check microphone permissions.':
          'குரல் உதவியாளர் தொடக்கம் தோல்வியடைந்தது। மைக்ரோஃபோன் அனுமதிகளைச் சரிபார்க்கவும்.',
      'Voice conversation stopped.': 'குரல் உரையாடல் நிறுத்தப்பட்டது.',

      'Failed to capture photo:': 'புகைப்படத்தைப் பிடிக்க முடியவில்லை:',
      'Failed to pick photo:': 'புகைப்படத்தைத் தேர்ந்தெடுக்க முடியவில்லை:',
      'Please enter a plant name first': 'முதலில் செடியின் பெயரை உள்ளிடவும்',
      'Analysis failed:': 'பகுப்பாய்வு தோல்வியடைந்தது:',
      'AI': 'AI',
      'Analysis': 'பகுப்பாய்வு',

      // Compact Voice Assistant Card
      'Hi, how can I help?': 'வணக்கம், நான் எப்படி உதவ முடியும்?',
      'Tap the mic to ask a question': 'கேள்வி கேட்க மைக்கை தட்டவும்',
      '☀️ Weather Today': '☀️ இன்றைய வானிலை',
      'AI Capable': 'AI திறன்',

      // Voice Conversation Dialog
      'Unable to initialize voice services. Please check microphone permissions.':
          'குரல் சேவைகளைத் தொடங்க முடியவில்லை. மைக்ரோஃபோன் அனுமதிகளைச் சரிபார்க்கவும்.',
      'Hello! I\'m your Agro AI assistant. I can help you with all your farming needs. How can I assist you today?':
          'வணக்கம்! நான் உங்கள் அக்ரோ AI உதவியாளர். உங்கள் அனைத்து விவசாய தேவைகளுக்கும் நான் உதவ முடியும். இன்று நான் உங்களுக்கு எவ்வாறு உதவ முடியும்?',
      'Great question!': 'சிறந்த கேள்வி!',
      'Would you like to know more?':
          'நீங்கள் மேலும் தெரிந்துகொள்ள விரும்புகிறீர்களா?',
      'Excellent questions! Anything else?': 'சிறப்பான கேள்விகள்! வேறு ஏதாவது?',
      'Agro AI Assistant': 'அக்ரோ AI உதவியாளர்',
      'Thinking...': 'சிந்திக்கிறது...',
      'Ready to help': 'உதவ தயாராக உள்ளது',
      'Initializing...': 'துவக்குகிறது...',
      'Stop': 'நிறுத்து',
      'Speak': 'பேசு',

      // Google Maps Search Screen
      'Search Places': 'இடங்களைத் தேடுங்கள்',
      'Location services are disabled': 'இருப்பிட சேவைகள் முடக்கப்பட்டுள்ளன',
      'Location permissions are denied': 'இருப்பிட அனுமதிகள் மறுக்கப்பட்டன',
      'Location permissions are permanently denied':
          'இருப்பிட அனுமதிகள் நிரந்தரமாக மறுக்கப்பட்டன',
      'Error getting location': 'இருப்பிடத்தைப் பெறுவதில் பிழை',
      'Error searching': 'தேடுவதில் பிழை',
      'Your Location': 'உங்கள் இருப்பிடம்',
      'Search nearby (e.g., "cow hospital", "ATM", "stores")':
          'அருகில் தேடுங்கள் (எ.கா., "மாடு மருத்துவமனை", "ATM", "கடைகள்")',
      'Directions': 'வழிகள்',
      'Call': 'அழைக்கவும்',
      'Opening Hours': 'திறக்கும் நேரம்',
      'Photos': 'புகைப்படங்கள்',
      'Quick Search': 'விரைவு தேடல்',
      'Cow Hospital': 'மாடு மருத்துவமனை',
      'Veterinary': 'கால்நடை மருத்துவம்',
      'ATM': 'ATM',
      'Bank': 'வங்கி',
      'Agricultural Store': 'விவசாய கடை',
      'Fertilizer Shop': 'உரக் கடை',
      'Tractor Repair': 'டிராக்டர் பழுது',
      'Restaurant': 'உணவகம்',
      'Gas Station': 'எரிபொருள் நிலையம்',
      'Pharmacy': 'மருந்தகம்',
      'Visit Website': 'வலைத்தளத்தைப் பார்வையிடவும்',

      // Smart Notifications Screen
      'Smart Notifications': 'ஸ்மார்ட் அறிவிப்புகள்',
      'Refresh alerts': 'எச்சரிக்கைகளை புதுப்பிக்கவும்',
      'Unread': 'படிக்காதது',
      'Notifications On': 'அறிவிப்புகள் ஆன்',
      'Notify': 'அறிவிக்கவும்',
      'AI Grouping': 'AI குழுவாக்கம்',
      'Group': 'குழு',
      'Critical Only': 'முக்கியமானவை மட்டும்',
      'Alert Subscriptions': 'எச்சரிக்கை சந்தாக்கள்',
      'Crop Health Alerts': 'பயிர் ஆரோக்கிய எச்சரிக்கைகள்',
      'Pests, diseases, nutrient issues':
          'பூச்சிகள், நோய்கள், ஊட்டச்சத்து பிரச்சனைகள்',
      'Weather Alerts': 'வானிலை எச்சரிக்கைகள்',
      'Rain, heatwave, frost, wind': 'மழை, வெப்ப அலை, உறைபனி, காற்று',
      'Market Price Alerts': 'சந்தை விலை எச்சரிக்கைகள்',
      'Price surges/dips and Mandi prices':
          'விலை ஏற்றம்/இறக்கம் மற்றும் மண்டி விலைகள்',
      'Task Reminders': 'பணி நினைவூட்டல்கள்',
      'Sowing, irrigation, fertilization': 'விதைத்தல், நீர்ப்பாசனம், உரமிடுதல்',
      'Channels': 'சேனல்கள்',
      'Push': 'புஷ்',
      'Location & Fields': 'இருப்பிடம் & வயல்கள்',
      'Farm/Location': 'பண்ணை/இருப்பிடம்',
      'All Farms': 'அனைத்து பண்ணைகள்',
      'Farm A': 'பண்ணை A',
      'Farm B': 'பண்ணை B',
      'Field': 'வயல்',
      'All Fields': 'அனைத்து வயல்கள்',
      'Field 1': 'வயல் 1',
      'Field 2': 'வயல் 2',
      'Quiet Hours': 'அமைதியான நேரங்கள்',
      'Mute non-critical': 'முக்கியமற்றவற்றை மௌனமாக்கு',
      'Allow alarms': 'அலாரங்களை அனுமதிக்கவும்',
      'Daily/Weekly Digest': 'தினசரி/வாராந்திர சுருக்கம்',
      'Frequency': 'அதிர்வெண்',
      'Weekly': 'வாராந்திரம்',
      'Delivery time': 'விநியோக நேரம்',
      'Preview': 'முன்னோட்டம்',
      'Today: 2 weather alerts, 1 crop health alert, 1 market price spike.':
          'இன்று: 2 வானிலை எச்சரிக்கைகள், 1 பயிர் ஆரோக்கிய எச்சரிக்கை, 1 சந்தை விலை உயர்வு.',
      'Recent Alerts': 'சமீபத்திய எச்சரிக்கைகள்',
      'Reset filters': 'வடிப்பான்களை மீட்டமைக்கவும்',
      'Grouped alerts': 'குழு எச்சரிக்கைகள்',
      '…and': '…மற்றும்',
      'Mark all read': 'அனைத்தையும் படித்ததாகக் குறிக்கவும்',
      'Snooze group': 'குழுவை ஸ்னூஸ் செய்யவும்',
      'Mark read': 'படித்ததாகக் குறிக்கவும்',
      'Snooze 1h': '1 மணிநேரம் ஸ்னூஸ் செய்யவும்',
      'Notifications are turned off. Turn them on to view and interact with alerts.':
          'அறிவிப்புகள் அணைக்கப்பட்டுள்ளன. எச்சரிக்கைகளைக் காணவும் தொடர்புகொள்ளவும் அவற்றை இயக்கவும்.',
      'Turn on': 'இயக்கவும்',
      'Hide feed when notifications are off':
          'அறிவிப்புகள் அணைக்கப்பட்டிருக்கும்போது ஊட்டத்தை மறைக்கவும்',
      'All Crops': 'அனைத்து பயிர்கள்',
      'Tomato': 'தக்காளி',
      'Rice': 'அரிசி',
      'Cotton': 'பருத்தி',
      'Price (₹)': 'விலை (₹)',
      'Mandi Price': 'மண்டி விலை',
      'Weather based': 'வானிலை அடிப்படையிலான',
      'Crop Health': 'பயிர் ஆரோக்கியம்',
      'Alert snoozed for': 'எச்சரிக்கை ஸ்னூஸ் செய்யப்பட்டது',
      'Alert dismissed': 'எச்சரிக்கை நிராகரிக்கப்பட்டது',
      'Opened in': 'திறக்கப்பட்டது',
      'Opening': 'திறக்கிறது',

      // Agri Store Screen - Tamil
      'Agri Store': 'விவசாய கடை',
      'Wishlist': 'விருப்பப்பட்டியல்',
      'Order history': 'ஆர்டர் வரலாறு',
      'Pesticides': 'பூச்சிக்கொல்லிகள்',
      'Fertilizers': 'உரங்கள்',
      'Seeds': 'விதைகள்',
      'Organic Protection': 'இயற்கை பாதுகாப்பு',
      'Organic Nutrition': 'இயற்கை ஊட்டச்சத்து',
      'Cattle Feed': 'கால்நடை தீவனம்',
      'Tools & Machinery': 'கருவிகள் மற்றும் இயந்திரங்கள்',
      'Search products, brands, categories...':
          'தயாரிப்புகள், பிராண்டுகள், பிரிவுகளைத் தேடுங்கள்...',
      'More': 'மேலும்',
      'Welcome to Agri Store': 'விவசாய கடைக்கு வரவேற்கிறோம்',
      'Quality products for modern farming':
          'நவீன விவசாயத்திற்கான தரமான தயாரிப்புகள்',
      'Shop by Category': 'பிரிவு அடிப்படையில் வாங்குங்கள்',
      'products': 'தயாரிப்புகள்',
      'Filter': 'வடிகட்டி',
      'Price: Low to High': 'விலை: குறைவு முதல் அதிகம்',
      'Price: High to Low': 'விலை: அதிகம் முதல் குறைவு',
      'No products found': 'தயாரிப்புகள் எதுவும் கிடைக்கவில்லை',
      'No products available': 'தயாரிப்புகள் எதுவும் இல்லை',
      'Try adjusting your filters or search terms':
          'உங்கள் வடிகட்டிகள் அல்லது தேடல் சொற்களை சரிசெய்ய முயற்சிக்கவும்',
      'Check back later for new products':
          'புதிய தயாரிப்புகளுக்கு பின்னர் சரிபார்க்கவும்',
      'Added to wishlist': 'விருப்பப்பட்டியலில் சேர்க்கப்பட்டது',
      'Removed from wishlist': 'விருப்பப்பட்டியலில் இருந்து நீக்கப்பட்டது',
      'Wishlist feature coming soon':
          'விருப்பப்பட்டியல் அம்சம் விரைவில் வருகிறது',
      'Saved to order history. Opening':
          'ஆர்டர் வரலாற்றில் சேமிக்கப்பட்டது. திறக்கிறது',
      'View Orders': 'ஆர்டர்களைப் பார்க்கவும்',
      'Buy on': 'இல் வாங்குங்கள்',
      'Bestseller': 'பெஸ்ட்செல்லர்',
      'Organic': 'இயற்கை',
      'Add to cart': 'கார்ட்டில் சேர்க்கவும்',
      'Sort by': 'இதன் அடிப்படையில் வரிசைப்படுத்து',
      'Popularity': 'புகழ்',
      'Price Low to High': 'விலை குறைவு முதல் அதிகம்',
      'Price High to Low': 'விலை அதிகம் முதல் குறைவு',
      'Price range': 'விலை வரம்பு',
      'Apply Filters': 'வடிகட்டிகளைப் பயன்படுத்துங்கள்',
      'No orders yet': 'இன்னும் ஆர்டர்கள் இல்லை',
      'Order Details': 'ஆர்டர் விவரங்கள்',
      'Order ID': 'ஆர்டர் ID',
      'Brand': 'பிராண்ட்',
      'Pack': 'பேக்',
      'e-NAM': 'e-NAM',
      'Amazon': 'Amazon',
      'Flipkart': 'Flipkart',
      'AgriMarket': 'AgriMarket',
      'BigHaat': 'BigHaat',
      'DeHaat': 'DeHaat',
      // Market Map Screen
      'Welcome to Google Maps': 'கூகுள் மேப்ஸ்‌க்கு வரவேற்கிறோம்',
      'Location required': 'இருப்பிடம் தேவை',
      'Turn on location services': 'இருப்பிட சேவைகளை இயக்கவும்',
      'Location permission denied': 'இருப்பிட அனுமதி மறுக்கப்பட்டது',
      'Location permission denied. Please grant permission to find nearby stores.':
          'இருப்பிட அனுமதி மறுக்கப்பட்டது. அருகிலுள்ள கடைகளைக் கண்டறிய அனுமதி வழங்கவும்.',
      'Grant permission': 'அனுமதி வழங்கவும்',
      'Permission Required': 'அனுமதி தேவை',
      'Location permission is permanently denied. Please enable it in app settings to find nearby stores.':
          'இருப்பிட அனுமதி நிரந்தரமாக மறுக்கப்பட்டது. அருகிலுள்ள கடைகளைக் கண்டறிய ஆப் அமைப்புகளில் இதை இயக்கவும்.',
      'Location found': 'இருப்பிடம் கண்டறியப்பட்டது',
      'Failed to get location': 'இருப்பிடத்தைப் பெறுவதில் தோல்வி',
      'Centered on your location': 'உங்கள் இருப்பிடத்தில் மையப்படுத்தப்பட்டது',
      'Error centering on location': 'இருப்பிடத்தில் மையப்படுத்துவதில் பிழை',
      'Loading stores': 'கடைகள் ஏற்றப்படுகின்றன',
      'Searching for stores': 'கடைகளைத் தேடுகிறது',
      'No stores found': 'கடைகள் எதுவும் கிடைக்கவில்லை',
      'Try adjusting your search or location':
          'உங்கள் தேடல் அல்லது இருப்பிடத்தை சரிசெய்ய முயற்சிக்கவும்',
      'Search history cleared': 'தேடல் வரலாறு அழிக்கப்பட்டது',
      'Failed to clear search history': 'தேடல் வரலாற்றை அழிப்பதில் தோல்வி',
      'from field': 'வயலில் இருந்து',
      'Closed': 'மூடப்பட்டது',
      'Website': 'வலைத்தளம்',
      'Favorite': 'பிடித்தது',
      'Remove from favorites': 'பிடித்தவைகளிலிருந்து அகற்று',
      'Reviews': 'மதிப்புரைகள்',
      'Distance': 'தூரம்',
      'Phone': 'தொலைபேசி',
      'Address': 'முகவரி',
      'Route Options': 'வழி விருப்பங்கள்',
      'Select Route': 'வழியைத் தேர்ந்தெடுக்கவும்',
      'Start Navigation': 'வழிசெலுத்தலைத் தொடங்கவும்',
      'Bike': 'பைக்',
      'Tractor': 'டிராக்டர்',
      'Truck': 'டிரக்',
      'Search stores': 'கடைகளைத் தேடவும்',
      'Search for places': 'இடங்களைத் தேடவும்',
      'Recent Searches': 'சமீபத்திய தேடல்கள்',
      'No recent searches': 'சமீபத்திய தேடல்கள் இல்லை',
      'Favorites': 'பிடித்தவைகள்',
      'No favorites yet': 'இன்னும் பிடித்தவைகள் இல்லை',
      'Categories': 'வகைகள்',
      'Select a category': 'ஒரு வகையைத் தேர்ந்தெடுக்கவும்',
      'Open now': 'இப்போது திறந்திருக்கிறது',
      'Top-rated': 'சிறந்த-மதிப்பிடப்பட்ட',
      'Relevance': 'தொடர்பு',
      'More filters': 'மேலும் வடிகட்டிகள்',
      'Stores sorted by rating - best rated first':
          'மதிப்பீட்டின் அடிப்படையில் வரிசைப்படுத்தப்பட்ட கடைகள் - சிறந்த மதிப்பிடப்பட்டது முதலில்',
      'Showing': 'காட்டுகிறது',
      'stores that are open now': 'இப்போது திறந்திருக்கும் கடைகள்',
      'Could not open website': 'வலைத்தளத்தைத் திறக்க முடியவில்லை',
      'Error opening website': 'வலைத்தளத்தைத் திறப்பதில் பிழை',
      'Failed to load place': 'இடத்தை ஏற்றுவதில் தோல்வி',
      'Search failed': 'தேடல் தோல்வியடைந்தது',
      'No results found': 'முடிவுகள் எதுவும் கிடைக்கவில்லை',
      'Store Details': 'கடை விவரங்கள்',
      'Inventory': 'சரக்கு',
      'No inventory data available': 'சரக்கு தரவு கிடைக்கவில்லை',
      'Low Stock': 'குறைந்த சரக்கு',
      'Updated': 'புதுப்பிக்கப்பட்டது',
      'Agricultural Stores': 'விவசாய கடைகள்',
      'Fertilizer Shops': 'உரக் கடைகள்',
      'Farm Machinery': 'விவசாய இயந்திரங்கள்',
      'Seed Suppliers': 'விதை சப்ளையர்கள்',
      'Mandis & Markets': 'மண்டிகள் மற்றும் சந்தைகள்',
      'Pesticide Dealers': 'பூச்சிக்கொல்லி விற்பனையாளர்கள்',
      'Veterinary Clinics': 'கால்நடை மருத்துவமனைகள்',
      'Organic Farming': 'இயற்கை விவசாயம்',
      'Irrigation Equipment': 'நீர்ப்பாசன உபகரணங்கள்',
      'Dairy Products': 'பால் பொருட்கள்',
      'Poultry Supplies': 'கோழிப்பண்ணை பொருட்கள்',
      'Greenhouse Supplies': 'பசுமைக்குடில் பொருட்கள்',
      'Farm Tools': 'விவசாய கருவிகள்',
      'Storage Solutions': 'சேமிப்பு தீர்வுகள்',
      'Soil Testing Labs': 'மண் சோதனை ஆய்வகங்கள்',
      'Crop Insurance': 'பயிர் காப்பீடு',
      'Equipment Repair': 'உபகரண பழுது',
      'Search within category': 'வகைக்குள் தேடவும்',
      'No stores available': 'கடைகள் இல்லை',
      'Away': 'தொலைவில்',
      // Marketplace Screen
      'Market Price Tracker': 'சந்தை விலை டிராக்கர்',
      'Voice Help': 'குரல் உதவி',
      'Live': 'லைவ்',
      'Live Prices': 'நேரடி விலைகள்',
      'Quick Category Search': 'விரைவு வகை தேடல்',
      'Select a category to find prices near your location':
          'உங்கள் இருப்பிடத்திற்கு அருகில் விலைகளைக் கண்டறிய ஒரு வகையைத் தேர்ந்தெடுக்கவும்',
      'Searching for': 'தேடுகிறது',
      'prices...': 'விலைகள்...',
      'Search crops or commodities...':
          'பயிர்கள் அல்லது பண்டங்களைத் தேடவும்...',
      'Sort by Price': 'விலைப்படி வரிசைப்படுத்து',
      'Daily Trade Volume': 'தினசரி வர்த்தக அளவு',
      'Tonnes Traded': 'வர்த்தகம் செய்யப்பட்ட டன்கள்',
      'Active Traders': 'செயலில் உள்ள வர்த்தகர்கள்',
      'Grade A': 'தரம் ஏ',
      'per kg': 'கிலோவுக்கு',
      '7D Pred.': '7 நாள் மு.',
      'Season High': 'பருவ உயர்வு',
      'Season Low': 'பருவ தாழ்வு',
      'Available at Mandis:': 'மண்டிகளில் கிடைக்கிறது:',
      'Market Comparison': 'சந்தை ஒப்பீடு',
      'Local Price (Yeshwanthpur)': 'உள்ளூர் விலை (யெஷவந்தபூர்)',
      'International Price': 'சர்வதேச விலை',
      'Unit Conversion': 'அலகு மாற்றம்',
      'Show INR/kg': 'INR/kg காட்டு',
      'Show Original Units': 'அசல் அலகுகளைக் காட்டு',
      'Fetch': 'பெறு',
      'Loading prices...': 'விலைகளை ஏற்றுகிறது...',
      'Failed to load price comparison': 'விலை ஒப்பீட்டை ஏற்றுவதில் தோல்வி',
      'Modal Price': 'மாதிரி விலை',
      'Min Price': 'குறைந்தபட்ச விலை',
      'Max Price': 'அதிகபட்ச விலை',
      'Reported On': 'அறிவிக்கப்பட்டது',
      'Predictions': 'முன்னறிவிப்புகள்',
      'AI Price Predictions': 'ஏஐ விலை முன்னறிவிப்புகள்',
      'Advanced machine learning models predict future crop prices based on historical data, weather patterns, and market trends':
          'மேம்பட்ட இயந்திர கற்றல் மாதிரிகள் வரலாற்று தரவு, வானிலை வடிவங்கள் மற்றும் சந்தை போக்குகளின் அடிப்படையில் எதிர்கால பயிர் விலைகளை முன்னறிவிக்கின்றன',
      'Tomato Price Forecast': 'தக்காளி விலை முன்னறிவிப்பு',
      'Onion Price Forecast': 'வெங்காயம் விலை முன்னறிவிப்பு',
      'Potato Price Forecast': 'உருளைக்கிழங்கு விலை முன்னறிவிப்பு',
      'Rice Price Forecast': 'அரிசி விலை முன்னறிவிப்பு',
      'Prices expected to rise due to increased demand and supply constraints.':
          'அதிகரித்த தேவை மற்றும் விநியோக கட்டுப்பாடுகள் காரணமாக விலைகள் உயரும் என எதிர்பார்க்கப்படுகிறது.',
      'Prices may decline due to oversupply and reduced demand.':
          'அதிக விநியோகம் மற்றும் குறைந்த தேவை காரணமாக விலைகள் குறையலாம்.',
      'Prices expected to remain stable with minor fluctuations.':
          'சிறிய ஏற்ற இறக்கங்களுடன் விலைகள் நிலையாக இருக்கும் என எதிர்பார்க்கப்படுகிறது.',
      'Prices expected to rise due to demand and supply constraints.':
          'தேவை மற்றும் விநியோக கட்டுப்பாடுகள் காரணமாக விலைகள் உயரும் என எதிர்பார்க்கப்படுகிறது.',
      '7 Days': '7 நாட்கள்',
      '30 Days': '30 நாட்கள்',
      '7-Day Confidence': '7-நாள் நம்பிக்கை',
      'Price Alert': 'விலை எச்சரிக்கை',
      'Detailed Chart': 'விரிவான விளக்கப்படம்',
      'Market Insights & Analysis': 'சந்தை நுண்ணறிவுகள் மற்றும் பகுப்பாய்வு',
      'Tomato Price Surge': 'தக்காளி விலை உயர்வு',
      'Tomato prices up 27% due to reduced supply from Andhra Pradesh':
          'ஆந்திரப் பிரதேசத்திலிருந்து குறைந்த விநியோகம் காரணமாக தக்காளி விலைகள் 27% உயர்ந்துள்ளன',
      'Positive for Karnataka farmers': 'கர்நாடக விவசாயிகளுக்கு சாதகமானது',
      'High Priority': 'அதிக முன்னுரிமை',
      'Sell within next 3 days for maximum profit':
          'அதிகபட்ச லாபத்திற்காக அடுத்த 3 நாட்களுக்குள் விற்கவும்',
      'Festive Demand Expected': 'திருவிழா தேவை எதிர்பார்க்கப்படுகிறது',
      'Upcoming festivals will increase vegetable demand by 35%':
          'வரவிருக்கும் திருவிழாக்கள் காய்கறி தேவையை 35% அதிகரிக்கும்',
      'Price increase expected': 'விலை உயர்வு எதிர்பார்க்கப்படுகிறது',
      'Medium Priority': 'நடுத்தர முன்னுரிமை',
      'Hold stock for better prices during festival season':
          'திருவிழா காலத்தில் சிறந்த விலைகளுக்காக பங்குகளை வைத்திருக்கவும்',
      'Impact:': 'தாக்கம்:',
      'Recommendation:': 'பரிந்துரை:',
      'Future Crops': 'எதிர்கால பயிர்கள்',
      'Future Crop Recommendations': 'எதிர்கால பயிர் பரிந்துரைகள்',
      'AI-powered analysis of market trends, weather patterns, and demand forecasts to recommend the most profitable crops for future planting':
          'எதிர்கால நடவுக்கு மிகவும் லாபகரமான பயிர்களை பரிந்துரைக்க சந்தை போக்குகள், வானிலை வடிவங்கள் மற்றும் தேவை முன்னறிவிப்புகளின் ஏஐ-இயங்கும் பகுப்பாய்வு',
      'Bell Pepper': 'மிளகாய்',
      'Cherry Tomato': 'செர்ரி தக்காளி',
      'Broccoli': 'ப்ரோக்கோலி',
      'Current Price': 'தற்போதைய விலை',
      'Predicted Price': 'எதிர்பார்க்கப்படும் விலை',
      'Planting Time': 'நடும் நேரம்',
      'Harvest Time': 'அறுவடை நேரம்',
      'Investment/acre': 'முதலீடு/ஏக்கர்',
      'Expected Revenue': 'எதிர்பார்க்கப்படும் வருவாய்',
      'Profit Margin': 'லாப வரம்பு',
      'Weather Suitability': 'வானிலை பொருத்தம்',
      'High export demand': 'அதிக ஏற்றுமதி தேவை',
      'Urban market growth': 'நகர்ப்புற சந்தை வளர்ச்சி',
      'Health consciousness trend': 'சுகாதார விழிப்புணர்வு போக்கு',
      'Medium Risk': 'நடுத்தர ஆபத்து',
      'Low Risk': 'குறைந்த ஆபத்து',
      'Investment Calculator': 'முதலீடு கணிப்பான்',
      'Mandis': 'மண்டிகள்',
      'Nearby Mandi Locations': 'அருகிலுள்ள மண்டி இடங்கள்',
      'Find the best markets near you with real-time pricing and trade volume information':
          'நிகழ்நேர விலை நிர்ணயம் மற்றும் வர்த்தக அளவு தகவலுடன் உங்களுக்கு அருகில் சிறந்த சந்தைகளைக் கண்டறியவும்',
      'from you': 'உங்களிடமிருந்து',
      'Active today': 'இன்று செயலில்',
      'Daily volume': 'தினசரி அளவு',
      'Kolar Market Yard': 'கோலார் மார்க்கெட் யார்டு',
      'Mysore Wholesale Market': 'மைசூர் மொத்த விற்பனை சந்தை',
      'Hassan APMC': 'ஹாசன் ஏபிஎம்சி',
      'View Prices': 'விலைகளைப் பார்',
      'Market Analytics & Insights': 'சந்தை பகுப்பாய்வு மற்றும் நுண்ணறிவுகள்',
      'Comprehensive market analysis with advanced charts and predictive insights':
          'மேம்பட்ட விளக்கப்படங்கள் மற்றும் முன்னறிவிப்பு நுண்ணறிவுகளுடன் விரிவான சந்தை பகுப்பாய்வு',
      'Active Price Alerts': 'செயலில் உள்ள விலை எச்சரிக்கைகள்',
      'Approaching': 'நெருங்குகிறது',
      'Below Target': 'இலக்கிற்கு கீழே',
      'Above Target': 'இலக்கிற்கு மேல்',
      'Top Performers (24h)': 'சிறந்த செயல்திறன் (24மணி)',
      'Declining Prices (24h)': 'குறைந்து வரும் விலைகள் (24மணி)',
      'Crops Rising': 'பயிர்கள் உயர்கின்றன',
      'Crops Falling': 'பயிர்கள் குறைகின்றன',
      'Stable Prices': 'நிலையான விலைகள்',
      'Total Volume': 'மொத்த அளவு',
      // New Marketplace Screen
      'Marketplace & Prices': 'சந்தை & விலைகள்',
      'Crops': 'பயிர்கள்',
      'Kharif Season': 'கரிஃப் பருவம்',
      'Rabi Season': 'ரபி பருவம்',
      'Zaid Season': 'ஜாயித் பருவம்',
      'Monsoon crops (June-October)': 'பருவமழை பயிர்கள் (ஜூன்-அக்டோபர்)',
      'Winter crops (November-March)': 'குளிர்கால பயிர்கள் (நவம்பர்-மார்ச்)',
      'Summer crops (April-May)': 'கோடைகால பயிர்கள் (ஏப்ரல்-மே)',
      'Season:': 'பருவம்:',
      'just now': 'இப்போதுதான்',
      'Select a crop to view prices': 'விலைகளைக் காண பயிரைத் தேர்ந்தெடுக்கவும்',
      'In Season': 'பருவத்தில்',
      'Off Season': 'பருவத்திற்கு வெளியே',
      'Current Prices in': 'தற்போதைய விலைகள்',
      'No prices available': 'விலைகள் கிடைக்கவில்லை',
      'Try selecting another crop or check back later':
          'வேறு பயிரைத் தேர்ந்தெடுக்கவும் அல்லது பின்னர் சரிபார்க்கவும்',
      'Arrival Date': 'வரவு தேதி',
      'AI Market Analysis': 'AI சந்தை பகுப்பாய்வு',
      'Powered by Gemini 2.0': 'Gemini 2.0 மூலம் இயக்கப்படுகிறது',
      'Future Price Predictions': 'எதிர்கால விலை கணிப்புகள்',
      'AI-Powered Forecast': 'AI-இயக்கப்படும் முன்னறிவிப்பு',
      'Weather Impact Analysis': 'வானிலை தாக்க பகுப்பாய்வு',
      'Climate & Market Correlation': 'காலநிலை & சந்தை தொடர்பு',
      'Next Season Recommendations': 'அடுத்த பருவ பரிந்துரைகள்',
      'Plan Ahead': 'முன்கூட்டியே திட்டமிடுங்கள்',
      'quintal': 'குவிண்டால்',
      'Could not get location. Please enable GPS or update your profile with village/city information.':
          'இருப்பிடம் கிடைக்கவில்லை. தயவுசெய்து GPS ஐ இயக்கவும் அல்லது கிராமம்/நகர தகவலுடன் உங்கள் சுயவிவரத்தை புதுப்பிக்கவும்.',
      'Loading mandis...': 'சந்தைகள் ஏற்றப்படுகின்றன...',
      'Location not available': 'இருப்பிடம் கிடைக்கவில்லை',
      'Enable GPS or update profile':
          'GPS ஐ இயக்கவும் அல்லது சுயவிவரத்தை புதுப்பிக்கவும்',
      'No mandis found nearby': 'அருகில் சந்தைகள் எதுவும் கிடைக்கவில்லை',
      'Try refreshing or check your location':
          'புதுப்பிக்கவும் அல்லது உங்கள் இருப்பிடத்தைச் சரிபார்க்கவும்',
      'away': 'தொலைவில்',
      'Timings': 'நேரங்கள்',
      'About': 'பற்றி',
      'Weighing Scale': 'எடை இயந்திரம்',
      'Real-time data': 'நிகழ்நேர தரவு',
      'Last updated': 'கடைசி புதுப்பிப்பு',
      'Live market data from': 'நேரடி சந்தை தரவு',
      'mandis': 'சந்தைகளிலிருந்து',
      'Opening Google Maps for': 'Google Maps திறக்கப்படுகிறது',
      'Unable to open Google Maps': 'Google Maps திற இயலவில்லை',
      'Opening directions to': 'திசைகள் திறக்கப்படுகின்றன',
      'Copy Link': 'இணைப்பை நகலெடுக்கவும்',
      'Calling': 'அழைக்கிறது',
      'Government API Data': 'அரசு API தரவு',
      'AI-Generated Estimates': 'AI-உருவாக்கிய மதிப்பீடுகள்',
      'Data from official agricultural markets':
          'அதிகாரப்பூர்வ வேளாண் சந்தைகளிலிருந்து தரவு',
      'Real-time AI predictions when government data unavailable':
          'அரசு தரவு கிடைக்காதபோது நிகழ்நேர AI கணிப்புகள்',
      'Generating AI analysis...': 'AI பகுப்பாய்வு தயாரிக்கப்படுகிறது...',
      'Analyzing weather impact...':
          'வானிலை தாக்கம் பகுப்பாய்வு செய்யப்படுகிறது...',
      'Preparing predictions...': 'கணிப்புகள் தயாரிக்கப்படுகின்றன...',
      'Unable to generate prediction at this time. Please check your internet connection and try again.':
          'இந்த நேரத்தில் கணிப்பை உருவாக்க முடியவில்லை. உங்கள் இணைய இணைப்பைச் சரிபார்த்து மீண்டும் முயற்சிக்கவும்.',
      'Unable to generate future price predictions.':
          'எதிர்கால விலை கணிப்புகளை உருவாக்க முடியவில்லை.',
      'Unable to generate season recommendations.':
          'பருவ பரிந்துரைகளை உருவாக்க முடியவில்லை.',
      'Unable to generate weather impact analysis.':
          'வானிலை தாக்க பகுப்பாய்வை உருவாக்க முடியவில்லை.',
      'Select Season': 'பருவத்தைத் தேர்ந்தெடுக்கவும்',
      'Season crops': 'பருவ பயிர்கள்',
      'Data Source': 'தரவு மூலம்',
      'Official': 'அதிகாரப்பூர்வ',
      'AI Estimate': 'AI மதிப்பீடு',
      'm': 'மீ',
      'now': 'இப்போது',
      'Closed now': 'இப்போது மூடப்பட்டுள்ளது',
      'Details': 'விவரங்கள்',
      'Contact': 'தொடர்பு',
      // Offline Mode Screen
      'Sync Now': 'இப்போது ஒத்திசைக்கவும்',
      'Sync now': 'இப்போது ஒத்திசைக்கவும்',
      'Status:': 'நிலை:',
      'Check': 'சரிபார்க்கவும்',
      'Last sync:': 'கடைசி ஒத்திசைவு:',
      'Local cache:': 'உள்ளூர் கேச்:',
      'Retry failed': 'தோல்வியை மீண்டும் முயற்சிக்கவும்',
      'Add sample work': 'மாதிரி வேலையைச் சேர்க்கவும்',
      'Clear cache': 'கேச் அழிக்கவும்',
      'Settings': 'அமைப்புகள்',
      'Auto-sync on Wi‑Fi': 'Wi‑Fi இல் தானியங்கி-ஒத்திசைவு',
      'Sync queued items automatically when on Wi‑Fi':
          'Wi‑Fi இல் இருக்கும்போது வரிசையில் உள்ள பொருட்களை தானாக ஒத்திசைக்கவும்',
      'Allow cellular data': 'செல்லுலார் தரவை அனுமதிக்கவும்',
      'Permit sync over mobile networks':
          'மொபைல் நெட்வொர்க்குகள் வழியாக ஒத்திசைவை அனுமதிக்கவும்',
      'Background sync': 'பின்னணி ஒத்திசைவு',
      'Run periodic sync in background when permitted':
          'அனுமதிக்கப்படும்போது பின்னணியில் குறிப்பிட்ட கால ஒத்திசைவை இயக்கவும்',
      'Online': 'ஆன்லைன்',
      'Offline': 'ஆஃப்லைன்',
      'Checking…': 'சரிபார்க்கப்படுகிறது…',
      'Never': 'ஒருபோதும் இல்லை',
      'Syncing…': 'ஒத்திசைக்கப்படுகிறது…',
      'Done': 'முடிந்தது',
      'Failed': 'தோல்வியுற்றது',
      'Queue': 'வரிசை',
      'Failed Items': 'தோல்வியுற்ற பொருட்கள்',
      'Pending queue': 'நிலுவையில் உள்ள வரிசை',
      'Failed items': 'தோல்வியுற்ற பொருட்கள்',
      'No pending items': 'நிலுவையில் உள்ள பொருட்கள் இல்லை',
      'No failed items': 'தோல்வியுற்ற பொருட்கள் இல்லை',
      'You are offline. Connect to sync.':
          'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். ஒத்திசைக்க இணைக்கவும்.',
      'Sync complete. All items': 'ஒத்திசைவு முடிந்தது. அனைத்து பொருட்களும்',
      'pending': 'நிலுவையில்',
      'failed': 'தோல்வி',
      'Moved failed items back to queue.':
          'தோல்வியுற்ற பொருட்களை வரிசைக்கு மீண்டும் நகர்த்தப்பட்டது.',
      'Local cache cleared.': 'உள்ளூர் கேச் அழிக்கப்பட்டது.',
      'Upload photo': 'புகைப்படத்தை பதிவேற்றவும்',
      'Save field note': 'வயல் குறிப்பைச் சேமிக்கவும்',
      'Sync analytics': 'பகுப்பாய்வை ஒத்திசைக்கவும்',
      'MB': 'MB',
      'min ago': 'நிமிடங்களுக்கு முன்',
      '…and more': '…மற்றும் மேலும்',
      'Available Offline Features': 'கிடைக்கக்கூடிய ஆஃப்லைன் அம்சங்கள்',
      '✓ Full Offline Support': '✓ முழு ஆஃப்லைன் ஆதரவு',
      '⚡ Requires Internet Connection': '⚡ இணைய இணைப்பு தேவை',
      'Crop Database': 'பயிர் தரவுத்தளம்',
      'Browse 94 crops with NPK calculator, growth stages, diseases & farming tips':
          'NPK கணிப்பான், வளர்ச்சி நிலைகள், நோய்கள் மற்றும் விவசாய குறிப்புகளுடன் 94 பயிர்களை உலாவவும்',
      'Weather Cache': 'வானிலை கேச்',
      'View previously loaded weather data when offline':
          'ஆஃப்லைனில் இருக்கும்போது முன்பு ஏற்றப்பட்ட வானிலை தரவைக் காணவும்',
      'Local Data Storage': 'உள்ளூர் தரவு சேமிப்பு',
      'Access SharedPreferences & locally cached information':
          'SharedPreferences மற்றும் உள்ளூர் கேச் செய்யப்பட்ட தகவலை அணுகவும்',
      'NPK calculations for 94 crops, acre/gunta conversions - fully offline':
          '94 பயிர்களுக்கான NPK கணக்கீடுகள், ஏக்கர்/குண்டா மாற்றங்கள் - முழுவதும் ஆஃப்லைன்',
      'Browse schemes, facilities & machinery info completely offline':
          'திட்டங்கள், வசதிகள் மற்றும் இயந்திரங்கள் தகவலை முழுவதும் ஆஃப்லைனில் உலாவவும்',
      'Finance & Insurance Info': 'நிதி மற்றும் காப்பீடு தகவல்',
      'Browse schemes, EMI calculator & insurance plans offline':
          'திட்டங்கள், EMI கணிப்பான் மற்றும் காப்பீட்டு திட்டங்களை ஆஃப்லைனில் உலாவவும்',
      'Pests & Diseases (AI)': 'பூச்சிகள் மற்றும் நோய்கள் (AI)',
      'Stage-wise disease info for 94 crops - uses Gemini AI, needs internet':
          '94 பயிர்களுக்கான நிலை வாரியான நோய் தகவல் - Gemini AI பயன்படுத்துகிறது, இணையம் தேவை',
      'Pest Forecasting': 'பூச்சி முன்னறிவிப்பு',
      'AI pest predictions with weather data - uses Gemini & OpenWeather API':
          'வானிலை தரவுடன் AI பூச்சி முன்னறிவிப்புகள் - Gemini மற்றும் OpenWeather API பயன்படுத்துகிறது',
      'AI soil analysis & recommendations - uses Gemini AI, save to Firestore':
          'AI மண் பகுப்பாய்வு மற்றும் பரிந்துரைகள் - Gemini AI பயன்படுத்துகிறது, Firestore இல் சேமிக்கவும்',
      'AI Chatbot': 'AI சாட்பாட்',
      'View chat history offline, new queries need Gemini AI':
          'அரட்டை வரலாற்றை ஆஃப்லைனில் காணவும், புதிய வினவல்களுக்கு Gemini AI தேவை',
      'Voice Assistant (Hey Agro AI)': 'குரல் உதவியாளர் (Hey Agro AI)',
      'Speech recognition & Gemini AI responses - needs internet for Q&A':
          'பேச்சு அடையாளம் மற்றும் Gemini AI பதில்கள் - Q&A க்கு இணையம் தேவை',
      'Camera works offline, but image analysis requires Gemini API':
          'கேமரா ஆஃப்லைனில் வேலை செய்கிறது, ஆனால் படப் பகுப்பாய்வுக்கு Gemini API தேவை',
      'AI Detection Analysis': 'AI கண்டறிதல் பகுப்பாய்வு',
      'View past results offline, new detections require internet':
          'கடந்த முடிவுகளை ஆஃப்லைனில் காணவும், புதிய கண்டறிதல்களுக்கு இணையம் தேவை',
      'AI Crop Search': 'AI பயிர் தேடல்',
      'Database mode works offline (94 crops), AI generation needs internet':
          'தரவுத்தள பயன்முறை ஆஃப்லைனில் வேலை செய்கிறது (94 பயிர்கள்), AI உருவாக்கத்திற்கு இணையம் தேவை',
      'Generate stage-wise plans with Gemini AI, save to Firestore - needs internet':
          'Gemini AI மூலம் நிலை வாரியான திட்டங்களை உருவாக்கவும், Firestore இல் சேமிக்கவும் - இணையம் தேவை',
      'Community Posts': 'சமூக இடுகைகள்',
      'Draft posts offline, view/publish requires Firestore':
          'ஆஃப்லைனில் வரைவு இடுகைகள், காண்பிக்க/வெளியிட Firestore தேவை',
      'Weather Intelligence': 'வானிலை நுண்ணறிவு',
      'Real-time weather from OpenWeather API - needs connection':
          'OpenWeather API இலிருந்து நிகழ்நேர வானிலை - இணைப்பு தேவை',
      'Crop Management': 'பயிர் மேலாண்மை',
      'View local fields offline, sync with Firebase needs internet':
          'உள்ளூர் வயல்களை ஆஃப்லைனில் காணவும், Firebase உடன் ஒத்திசைக்க இணையம் தேவை',
      'Agri Store (Product Catalog)': 'அக்ரி ஸ்டோர் (தயாரிப்பு பட்டியல்)',
      'Browse 200+ products offline, place orders needs internet':
          '200+ தயாரிப்புகளை ஆஃப்லைனில் உலாவவும், ஆர்டர் செய்ய இணையம் தேவை',
      'Nearby Stores & Map': 'அருகிலுள்ள கடைகள் மற்றும் வரைபடம்',
      'Google Maps & Places API for real-time store locations - needs internet':
          'நிகழ்நேர கடை இடங்களுக்கு Google Maps மற்றும் Places API - இணையம் தேவை',
      'Tip: All data entered offline will automatically sync when connection is restored':
          'குறிப்பு: ஆஃப்லைனில் உள்ளிடப்பட்ட அனைத்து தரவும் இணைப்பு மீட்டமைக்கப்படும்போது தானாக ஒத்திசைக்கப்படும்',
      'Core features work fully offline. When internet is available, background sync will upload drafts and fetch recommendations.':
          'முக்கிய அம்சங்கள் முழுவதும் ஆஃப்லைனில் வேலை செய்கின்றன. இணையம் கிடைக்கும்போது, பின்னணி ஒத்திசைவு வரைவுகளை பதிவேற்றும் மற்றும் பரிந்துரைகளை எடுக்கும்.',

      // Pest Forecasting Screen
      'Smart Pest Management': 'ஸ்மார்ட் பூச்சி மேலாண்மை',
      'AI Detection': 'AI கண்டறிதல்',
      'Dashboard': 'டாஷ்போர்டு',
      'Detection History': 'கண்டறிதல் வரலாறு',
      'View your past pest detections and treatments here.':
          'உங்கள் கடந்தகால பூச்சி கண்டறிதல்கள் மற்றும் சிகிச்சைகளை இங்கே பார்க்கவும்.',
      'How to Use': 'எவ்வாறு பயன்படுத்துவது',
      '1. AI Detection': '1. AI கண்டறிதல்',
      'Take photos of affected plants for instant pest identification.':
          'உடனடி பூச்சி அடையாளம் காண பாதிக்கப்பட்ட தாவரங்களின் புகைப்படங்களை எடுக்கவும்.',
      '2. Dashboard': '2. டாஷ்போர்டு',
      'Monitor pest risk levels and get alerts.':
          'பூச்சி ஆபத்து நிலைகளை கண்காணிக்கவும் மற்றும் விழிப்பூட்டல்களைப் பெறவும்.',
      '3. Treatment Guide': '3. சிகிச்சை வழிகாட்டி',
      'Get treatment recommendations for common pests.':
          'பொதுவான பூச்சிகளுக்கான சிகிச்சை பரிந்துரைகளைப் பெறுங்கள்.',
      '4. Prevention Calendar': '4. தடுப்பு நாட்காட்டி',
      'Follow seasonal pest prevention schedule.':
          'பருவகால பூச்சி தடுப்பு அட்டவணையைப் பின்பற்றவும்.',
      '5. Organic Control': '5. இயற்கை கட்டுப்பாடு',
      'Learn natural pest control methods.':
          'இயற்கை பூச்சி கட்டுப்பாடு முறைகளை கற்றுக்கொள்ளுங்கள்.',
      'Loading...': 'ஏற்றுகிறது...',
      'Error taking photo:': 'புகைப்படம் எடுப்பதில் பிழை:',
      'Error picking image:': 'படத்தைத் தேர்ந்தெடுப்பதில் பிழை:',
      'AI-Powered Pest Detection': 'AI-இயக்கப்படும் பூச்சி கண்டறிதல்',
      'Instant pest identification with treatment recommendations':
          'சிகிச்சை பரிந்துரைகளுடன் உடனடி பூச்சி அடையாளம்',
      '95% Accuracy': '95% துல்லியம்',
      'Instant Results': 'உடனடி முடிவுகள்',
      'AI is identifying pests and diseases':
          'AI பூச்சிகள் மற்றும் நோய்களை அடையாளம் காணுகிறது',
      'Analysis Results': 'பகுப்பாய்வு முடிவுகள்',
      'Failed to speak:': 'பேசுவதில் தோல்வி:',
      'Capture Image': 'படத்தை எடுக்கவும்',
      'Take a clear photo of the affected plant parts':
          'பாதிக்கப்பட்ட தாவர பகுதிகளின் தெளிவான புகைப்படத்தை எடுக்கவும்',
      'AI Analysis': 'AI பகுப்பாய்வு',
      'Our AI identifies pests, diseases, and damage severity':
          'எங்கள் AI பூச்சிகள், நோய்கள் மற்றும் சேத தீவிரத்தை அடையாளம் காணுகிறது',
      'Get Treatment': 'சிகிச்சை பெறுங்கள்',
      'Receive instant treatment and prevention recommendations':
          'உடனடி சிகிச்சை மற்றும் தடுப்பு பரிந்துரைகளைப் பெறுங்கள்',
      'Current Pest Risk Level': 'தற்போதைய பூச்சி ஆபத்து நிலை',
      'Based on current weather conditions':
          'தற்போதைய வானிலை நிலைமைகளின் அடிப்படையில்',
      'Detections': 'கண்டறிதல்கள்',
      'Alerts': 'விழிப்பூட்டல்கள்',
      'Treatments': 'சிகிச்சைகள்',
      'This Week': 'இந்த வாரம்',
      'Seasonal Pests in Your Area': 'உங்கள் பகுதியில் பருவகால பூச்சிகள்',
      'Fall Armyworm': 'ஃபால் ஆர்மிவார்ம்',
      'Maize, Rice': 'சோளம், நெல்',
      'Leaf Folder': 'இலை மடிப்பான்',
      'Rice, Wheat': 'நெல், கோதுமை',
      'Stem Borer': 'தண்டு துளைப்பான்',
      'Rice, Sugarcane': 'நெல், கரும்பு',
      'Aphids': 'அஃபிட்ஸ்',
      'Tomato, Cotton': 'தக்காளி, பருத்தி',
      'Whitefly': 'வெள்ளை ஈ',
      'Tomato, Chili': 'தக்காளி, மிளகாய்',
      'Thrips': 'த்ரிப்ஸ்',
      'Onion, Cotton': 'வெங்காயம், பருத்தி',
      'Wheat, Mustard': 'கோதுமை, கடுகு',
      'Pod Borer': 'பாட் போரர்',
      'Chickpea, Pigeon pea': 'கொண்டைக்கடலை, துவரை',
      'Leaf Miner': 'இலை சுரங்கப்பான்',
      'Tomato, Potato': 'தக்காளி, உருளைக்கிழங்கு',
      'Severity:': 'தீவிரத்தன்மை:',
      'Affected:': 'பாதிக்கப்பட்டது:',
      'Weather Impact': 'வானிலை தாக்கம்',
      'Temperature:': 'வெப்பநிலை:',
      'Humidity:': 'ஈரப்பதம்:',
      'Wind:': 'காற்று:',
      'Loading real-time data...': 'நிகழ்நேர தரவை ஏற்றுகிறது...',
      'HIGH': 'உயர்',
      'MEDIUM': 'நடுத்தர',
      'LOW': 'குறைவு',
      'Loading weather data...': 'வானிலை தரவை ஏற்றுகிறது...',
      'High humidity and warm temperature - Ideal for fungal diseases. Apply preventive fungicides.':
          'அதிக ஈரப்பதம் மற்றும் சூடான வெப்பநிலை - பூஞ்சை நோய்களுக்கு சிறந்தது. தடுப்பு பூஞ்சைக்கொல்லிகளை பயன்படுத்தவும்.',
      'Very high humidity increases pest and disease risk. Monitor crops closely.':
          'மிக அதிக ஈரப்பதம் பூச்சி மற்றும் நோய் ஆபத்தை அதிகரிக்கிறது. பயிர்களை நெருக்கமாக கண்காணிக்கவும்.',
      'Recent heavy rain may increase pest activity. Inspect crops for damage.':
          'சமீபத்திய அதிக மழை பூச்சி செயல்பாட்டை அதிகரிக்கலாம். சேதத்திற்காக பயிர்களை பரிசோதிக்கவும்.',
      'High winds detected. Delay pesticide application to avoid drift.':
          'அதிக காற்று கண்டறியப்பட்டது. சறுக்குதலை தவிர்க்க பூச்சிக்கொல்லி பயன்பாட்டை தாமதப்படுத்தவும்.',
      'Very high temperature may stress crops. Maintain adequate irrigation.':
          'மிக அதிக வெப்பநிலை பயிர்களுக்கு அழுத்தம் கொடுக்கலாம். போதுமான நீர்ப்பாசனத்தை பராமரிக்கவும்.',
      'Dry conditions with low wind - Good time for pesticide application.':
          'குறைந்த காற்றுடன் வறண்ட நிலைமைகள் - பூச்சிக்கொல்லி பயன்பாட்டிற்கு நல்ல நேரம்.',
      'Weather conditions are favorable. Continue regular crop monitoring.':
          'வானிலை நிலைமைகள் சாதகமானவை. வழக்கமான பயிர் கண்காணிப்பை தொடரவும்.',
      'Common Pest Treatments': 'பொதுவான பூச்சி சிகிச்சைகள்',
      'Curled leaves, sticky honeydew, stunted growth':
          'சுருண்ட இலைகள், ஒட்டும் தேன்பனி, தடைபட்ட வளர்ச்சி',
      'Imidacloprid 17.8% SL @ 0.3 ml/liter':
          'இமிடாக்ளோபிரிட் 17.8% SL @ 0.3 ml/லிட்டர்',
      'Neem oil spray @ 5 ml/liter': 'வேப்ப எண்ணெய் தெளிப்பு @ 5 ml/லிட்டர்',
      'Yellow sticky traps, remove affected parts':
          'மஞ்சள் ஒட்டும் பொறிகள், பாதிக்கப்பட்ட பாகங்களை அகற்றவும்',
      'Yellow leaves, sooty mold, premature leaf drop':
          'மஞ்சள் இலைகள், கரி பூஞ்சை, முன்கூட்டியே இலை உதிர்தல்',
      'Thiamethoxam 25% WG @ 0.2 gm/liter':
          'தியாமெத்தோக்சம் 25% WG @ 0.2 gm/லிட்டர்',
      'Garlic-chili spray, neem cake':
          'பூண்டு-மிளகாய் தெளிப்பு, வேப்பம் பிண்ணாக்கு',
      'Use sticky traps, maintain field hygiene':
          'ஒட்டும் பொறிகளை பயன்படுத்தவும், வயல் சுகாதாரத்தை பராமரிக்கவும்',
      'Holes in leaves, frass presence, damaged fruits':
          'இலைகளில் துளைகள், மலம் இருப்பு, சேதமடைந்த பழங்கள்',
      'Chlorantraniliprole 18.5% SC @ 0.3 ml/liter':
          'குளோரான்ட்ரானிலிபிரோல் 18.5% SC @ 0.3 ml/லிட்டர்',
      'Bt spray, bird perches, hand picking':
          'Bt தெளிப்பு, பறவை அமரிடங்கள், கையால் பறித்தல்',
      'Early sowing, pheromone traps': 'ஆரம்ப விதைப்பு, ஃபெரமோன் பொறிகள்',
      'Late Blight': 'லேட் பிளைட்',
      'Water-soaked lesions, white mold, rapid spread':
          'நீர் ஊறிய காயங்கள், வெள்ளை பூஞ்சை, விரைவான பரவல்',
      'Mancozeb 75% WP @ 2.5 gm/liter': 'மான்கோசெப் 75% WP @ 2.5 gm/லிட்டர்',
      'Bordeaux mixture, proper drainage': 'போர்டியோ கலவை, சரியான வடிகால்',
      'Remove infected plants, avoid overhead irrigation':
          'பாதிக்கப்பட்ட தாவரங்களை அகற்றவும், மேல்நீர்ப்பாசனத்தை தவிர்க்கவும்',
      '💊 Chemical Treatment': '💊 இரசாயன சிகிச்சை',
      '🌱 Organic Treatment': '🌱 இயற்கை சிகிச்சை',
      '🛡️ Preventive Measures': '🛡️ தடுப்பு நடவடிக்கைகள்',
      'Seasonal Pest Prevention Schedule': 'பருவகால பூச்சி தடுப்பு அட்டவணை',
      'January - March (Rabi Season)': 'ஜனவரி - மார்ச் (ரபி பருவம்)',
      'Install yellow sticky traps for whitefly monitoring':
          'வெள்ளை ஈ கண்காணிப்புக்காக மஞ்சள் ஒட்டும் பொறிகளை நிறுவவும்',
      'Apply neem cake @ 200 kg/ha before sowing':
          'விதைக்கும் முன் வேப்பம் பிண்ணாக்கு @ 200 kg/ha பயன்படுத்தவும்',
      'Deep plowing to expose hibernating pests':
          'குளிர்காலத் தூக்கத்தில் உள்ள பூச்சிகளை வெளிப்படுத்த ஆழமான உழவு',
      'Remove crop residues to reduce pest breeding':
          'பூச்சி இனப்பெருக்கத்தை குறைக்க பயிர் எச்சங்களை அகற்றவும்',
      'April - June (Summer)': 'ஏப்ரல் - ஜூன் (கோடை)',
      'Deep summer plowing to kill soil pests':
          'மண் பூச்சிகளை அழிக்க ஆழமான கோடை உழவு',
      'Clean field borders and remove weeds':
          'வயல் எல்லைகளை சுத்தம் செய்து களைகளை அகற்றவும்',
      'Store seeds with neem leaves': 'வேப்ப இலைகளுடன் விதைகளை சேமிக்கவும்',
      'Set up light traps for moth monitoring':
          'அந்துப்பூச்சி கண்காணிப்புக்கு ஒளி பொறிகளை அமைக்கவும்',
      'July - September (Kharif/Monsoon)': 'ஜூலை - செப்டம்பர் (கரீஃப்/பருவமழை)',
      'Install pheromone traps @ 12/ha': 'ஃபெரமோன் பொறிகள் @ 12/ha நிறுவவும்',
      'Weekly scouting for pest eggs and larvae':
          'பூச்சி முட்டைகள் மற்றும் புழுக்களுக்கான வாராந்திர தேடல்',
      'Apply Bt spray for caterpillar control':
          'கம்பளிப்பூச்சி கட்டுப்பாட்டுக்கு Bt தெளிப்பு பயன்படுத்தவும்',
      'Maintain proper drainage to reduce diseases':
          'நோய்களை குறைக்க சரியான வடிகால் பராமரிக்கவும்',
      'October - December (Post-Monsoon)':
          'அக்டோபர் - டிசம்பர் (பருவமழைக்கு பின்)',
      'Harvest crop residues immediately':
          'பயிர் எச்சங்களை உடனடியாக அறுவடை செய்யவும்',
      'Spray Bordeaux mixture for disease prevention':
          'நோய் தடுப்புக்காக போர்டியோ கலவையை தெளிக்கவும்',
      'Set up bird perches @ 25/ha': 'பறவை அமரிடங்கள் @ 25/ha அமைக்கவும்',
      'Apply organic mulch to suppress weeds':
          'களைகளை அடக்க இயற்கை மல்ச் பயன்படுத்தவும்',
      'Natural Pest Control Methods': 'இயற்கை பூச்சி கட்டுப்பாடு முறைகள்',
      'Neem-Based Solutions': 'வேப்ப அடிப்படையிலான தீர்வுகள்',
      'Neem oil spray': 'வேப்ப எண்ணெய் தெளிப்பு',
      '• Mix 5 ml neem oil + 1 ml liquid soap per liter\n• Shake well before use':
          '• 5 ml வேப்ப எண்ணெய் + 1 ml திரவ சோப்பு ஒரு லிட்டருக்கு கலக்கவும்\n• பயன்படுத்துவதற்கு முன் நன்கு குலுக்கவும்',
      'Spray early morning or evening on both sides of leaves':
          'காலை அல்லது மாலை இலைகளின் இரு பக்கங்களிலும் தெளிக்கவும்',
      'Effective against aphids, whitefly, mites':
          'அஃபிட்ஸ், வெள்ளை ஈ, பூச்சிகளுக்கு எதிராக பயனுள்ளதாக இருக்கும்',
      'Apply every 7-10 days': 'ஒவ்வொரு 7-10 நாட்களுக்கும் பயன்படுத்தவும்',
      'Botanical Extracts': 'தாவரவியல் சாறுகள்',
      'Garlic-Chili spray': 'பூண்டு-மிளகாய் தெளிப்பு',
      '• Crush 100g garlic + 100g green chili\n• Soak in 1 liter water overnight\n• Strain and dilute 1:10':
          '• 100g பூண்டு + 100g பச்சை மிளகாயை நசுக்கவும்\n• 1 லிட்டர் தண்ணீரில் ஒரு இரவு ஊறவைக்கவும்\n• வடிகட்டி 1:10 நீர்க்கவும்',
      'Spray directly on pests': 'பூச்சிகளின் மீது நேரடியாக தெளிக்கவும்',
      'Repels aphids, caterpillars, beetles':
          'அஃபிட்ஸ், கம்பளிப்பூச்சிகள், வண்டுகளை விரட்டுகிறது',
      'Weekly application': 'வாராந்திர பயன்பாடு',
      'Biological Control': 'உயிரியல் கட்டுப்பாடு',
      'Beneficial insects': 'பயனுள்ள பூச்சிகள்',
      '• Introduce ladybugs for aphid control\n• Use Trichogramma wasps for egg parasitism\n• Attract lacewings with flowering plants':
          '• அஃபிட் கட்டுப்பாட்டுக்கு லேடிபக்ஸ்களை அறிமுகப்படுத்தவும்\n• முட்டை ஒட்டுண்ணித்தனத்துக்கு ட்ரைக்கோகிராமா குளவிகளை பயன்படுத்தவும்\n• பூக்கும் தாவரங்களால் லேஸ்விங்ஸ்களை ஈர்க்கவும்',
      'Release during early morning': 'அதிகாலையில் வெளியிடவும்',
      'Long-term pest suppression': 'நீண்ட கால பூச்சி ஒடுக்கம்',
      'Release at pest onset': 'பூச்சி தொடக்கத்தில் வெளியிடவும்',
      'Cultural Practices': 'கலாச்சார நடைமுறைகள்',
      'Trap cropping & intercropping':
          'பொறி பயிரிடுதல் மற்றும் இடைப்பயிரிடுதல்',
      '• Plant marigold borders\n• Intercrop with coriander, fennel\n• Use mustard as trap crop':
          '• மேரிகோல்ட் எல்லைகளை நடவும்\n• கொத்தமல்லி, சோம்புடன் இடைப்பயிர்\n• கடுகை பொறி பயிராக பயன்படுத்தவும்',
      'Plant at field borders': 'வயல் எல்லைகளில் நடவும்',
      'Diverts pests from main crop':
          'முக்கிய பயிரிலிருந்து பூச்சிகளை திசைதிருப்புகிறது',
      'Every season': 'ஒவ்வொரு பருவமும்',
      'Physical Controls': 'உடல்ரீதியான கட்டுப்பாடுகள்',
      'Traps and barriers': 'பொறிகள் மற்றும் தடைகள்',
      '• Yellow sticky traps @ 12/ha\n• Light traps for night-flying moths\n• Bird perches @ 25/ha':
          '• மஞ்சள் ஒட்டும் பொறிகள் @ 12/ha\n• இரவு பறக்கும் அந்துப்பூச்சிகளுக்கு ஒளி பொறிகள்\n• பறவை அமரிடங்கள் @ 25/ha',
      'Install before pest emergence': 'பூச்சி வெளிப்படுவதற்கு முன் நிறுவவும்',
      'Reduces pest population': 'பூச்சி மக்கள்தொகையை குறைக்கிறது',
      'Replace weekly': 'வாரந்தோறும் மாற்றவும்',
      '🔬 Preparation': '🔬 தயாரிப்பு',
      '🎯 Application': '🎯 பயன்பாடு',
      '✅ Effectiveness': '✅ செயல்திறன்',
      '📅 Frequency': '📅 அதிர்வெண்',

      // Disease Detail Screen
      'Get AI-Powered Diagnosis': 'AI-இயக்கப்படும் நோய்க்குறி பெறுங்கள்',
      'Take a photo of your crop for instant disease identification':
          'உடனடி நோய் அடையாளம் காண உங்கள் பயிரின் புகைப்படத்தை எடுக்கவும்',

      // Pests and Diseases Screen
      'Pests & diseases': 'பூச்சிகள் மற்றும் நோய்கள்',
      'Diseases By Stage': 'நிலை மூலம் நோய்கள்',
      'All pests and diseases that might appear in your crop at different stages.':
          'வேறுபட்ட நிலைகளில் உங்கள் பயிரில் தோன்றக்கூடிய எல்லா பூச்சிகள் மற்றும் நோய்கள்.',
      'Seedling Stage': 'முளை நிலை',
      'Vegetative Stage': 'தாவர நிலை',
      'Flowering Stage': 'பூ நிலை',
      'Fruiting Stage': 'கனி நிலை',
      'Harvesting Stage': 'அறுவடை நிலை',
      'Loading disease information...': 'நோய் தகவல் ஏற்றுகிறது...',
      'Failed to load diseases': 'நோய்களை ஏற்ற தோல்வி',
      'No disease data available': 'நோய் தரவு கிடைக்கவில்லை',
      'Tap for details': 'விவரங்களுக்கு தட்டவும்',
      'Crop diagnosis': 'பயிர் நோய்க்குறி',
      'Identify your crop\'s issue in a few seconds':
          'உங்கள் பயிரின் சமஸ்யையை சில விநாடிகளில் அடையாளம் காணவும்',
      'Quickly identify the exact problem with your crop.':
          'உங்கள் பயிரின் சரியான சமஸ்யையை வேகமாக அடையாளம் காணவும்.',
      'Start Diagnosis': 'நோய்க்குறியை தொடங்கவும்',
      'Start Crop Diagnosis': 'பயிர் நோய்க்குறியை தொடங்கவும்',
      'This will open the camera to capture images of your crop for AI-powered disease identification.':
          'AI-இயக்கப்படும் நோய் அடையாளத்திற்காக உங்கள் பயிரின் படங்களை எடுக்க இது கேமராவை திறக்கும்.',

      // Pests Diseases Alerts Screen - Tamil
      'Pest & Disease Management': 'பூச்சி மற்றும் நோய் மேலாண்மை',
      'Active Alerts': 'செயலில் எச்சரிக்கைகள்',
      'Current Risk Level': 'தற்போதைய ஆபத்து நிலை',
      'No active weather alerts. Conditions are favorable.':
          'செயலில் வானிலை எச்சரிக்கைகள் இல்லை. நிலைமைகள் சாதகமாக உள்ளன.',
      'Weather-Based Alerts': 'வானிலை-அடிப்படையிலான எச்சரிக்கைகள்',
      'Seasonal Alerts': 'பருவகால எச்சரிக்கைகள்',
      'Select Your Crop': 'உங்கள் பயிரைத் தேர்ந்தெடுக்கவும்',
      'Common Pests & Diseases in ': 'பொதுவான பூச்சிகள் மற்றும் நோய்கள் ',
      'Pest Identification Tips': 'பூச்சி அடையாள குறிப்புகள்',
      'Check the underside of leaves for eggs and larvae':
          'முட்டைகள் மற்றும் லார்வாக்களுக்காக இலைகளின் கீழ் பக்கத்தை சரிபார்க்கவும்',
      'Look for feeding damage patterns on leaves and stems':
          'இலைகள் மற்றும் தண்டுகளில் உணவு சேத அமைப்புகளைப் பார்க்கவும்',
      'Observe plant wilting or discoloration':
          'செடி வாடுதல் அல்லது நிறம் மாறுதலைக் கவனிக்கவும்',
      'Take photos for comparison with pest guides':
          'பூச்சி வழிகாட்டிகளுடன் ஒப்பிட புகைப்படங்களை எடுக்கவும்',
      'Monitor at different times (morning, evening)':
          'வெவ்வேறு நேரங்களில் கண்காணிக்கவும் (காலை, மாலை)',
      'Use sticky traps for small flying insects':
          'சிறிய பறக்கும் பூச்சிகளுக்கு ஒட்டும் பொறிகளைப் பயன்படுத்தவும்',
      'Scout twice per week': 'வாரத்திற்கு இரண்டு முறை சரிபார்க்கவும்',
      'Scout 2-3 times per week': 'வாரத்திற்கு 2-3 முறை சரிபார்க்கவும்',
      'Scout daily (critical period)':
          'தினசரி சரிபார்க்கவும் (முக்கியமான காலம்)',
      'Grain Filling': 'தானியம் நிரப்புதல்',
      'Scout 3 times per week': 'வாரத்திற்கு 3 முறை சரிபார்க்கவும்',
      'Best time: Early morning (6-9 AM) or late evening (4-6 PM)':
          'சிறந்த நேரம்: அதிகாலை (6-9 AM) அல்லது மாலை (4-6 PM)',
      'Showing treatments for: ': 'சிகிச்சைகளைக் காட்டுகிறது: ',
      'Treatment Methods': 'சிகிச்சை முறைகள்',
      'Choose the right treatment based on severity and preferences':
          'தீவிரம் மற்றும் விருப்பங்களின் அடிப்படையில் சரியான சிகிச்சையைத் தேர்ந்தெடுக்கவும்',
      'Cultural Control': 'பண்பாட்டு கட்டுப்பாடு',
      'Crop rotation to break pest life cycles':
          'பூச்சி வாழ்க்கை சுழற்சிகளை உடைக்க பயிர் சுழற்சி',
      'Proper field sanitation and weed removal':
          'சரியான வயல் சுகாதாரம் மற்றும் களை அகற்றுதல்',
      'Maintain optimal plant spacing for air circulation':
          'காற்று சுழற்சிக்கான உகந்த தாவர இடைவெளியை பராமரிக்கவும்',
      'Remove and destroy infected plants':
          'பாதிக்கப்பட்ட தாவரங்களை அகற்றி அழிக்கவும்',
      'Use certified disease-free seeds':
          'சான்றளிக்கப்பட்ட நோய் இல்லாத விதைகளை பயன்படுத்தவும்',
      'Adjust planting time to avoid peak pest periods':
          'உச்ச பூச்சி காலங்களை தவிர்க்க நடவு நேரத்தை சரிசெய்யவும்',
      'Best for: Prevention and long-term management':
          'சிறந்தது: தடுப்பு மற்றும் நீண்ட கால மேலாண்மை',
      'Release natural predators (ladybugs, parasitic wasps)':
          'இயற்கை வேட்டையாடிகளை வெளியிடவும் (லேடிபக்ஸ், ஒட்டுண்ணி குளவிகள்)',
      'Use Bacillus thuringiensis (Bt) for caterpillars':
          'புழுக்களுக்கு பாசிலஸ் துரிஞ்சென்சிஸ் (Bt) பயன்படுத்தவும்',
      'Apply Trichoderma for soil-borne diseases':
          'மண் வழியாக பரவும் நோய்களுக்கு ட்ரைக்கோடெர்மா பயன்படுத்தவும்',
      'Introduce beneficial nematodes':
          'நன்மை தரும் நெமடோட்களை அறிமுகப்படுத்தவும்',
      'Use neem-based products':
          'வேப்பம் அடிப்படையிலான பொருட்களை பயன்படுத்தவும்',
      'Apply bio-pesticides from agricultural stores':
          'வேளாண்மை கடைகளிலிருந்து உயிர் பூச்சிக்கொல்லிகளை பயன்படுத்தவும்',
      'Best for: Organic farming and early-stage infestations':
          'சிறந்தது: இயற்கை விவசாயம் மற்றும் ஆரம்ப நிலை தொற்றுகள்',
      'Chemical Control': 'இரசாயன கட்டுப்பாடு',
      'Use only when pest population exceeds economic threshold':
          'பூச்சி மக்கள்தொகை பொருளாதார வரம்பை மீறும்போது மட்டும் பயன்படுத்தவும்',
      'Follow recommended dosage strictly':
          'பரிந்துரைக்கப்பட்ட அளவை கண்டிப்பாக பின்பற்றவும்',
      'Rotate different chemical groups to avoid resistance':
          'எதிர்ப்பைத் தவிர்க்க வெவ்வேறு இரசாயன குழுக்களை சுழற்றவும்',
      'Observe Pre-Harvest Interval (PHI) period':
          'அறுவடைக்கு முந்தைய இடைவெளி (PHI) காலத்தை கடைபிடிக்கவும்',
      'Wear protective equipment during application':
          'பயன்படுத்தும் போது பாதுகாப்பு உபகரணங்களை அணியவும்',
      'Best for: Severe infestations requiring quick action':
          'சிறந்தது: விரைவான நடவடிக்கை தேவைப்படும் கடுமையான தொற்றுகள்',
      'Always consult agricultural expert before chemical use':
          'இரசாயன பயன்பாட்டிற்கு முன் எப்போதும் வேளாண் நிபுணரை ஆலோசிக்கவும்',
      'Recommended Sequence:': 'பரிந்துரைக்கப்பட்ட வரிசை:',
      'Start with cultural control methods':
          'பண்பாட்டு கட்டுப்பாடு முறைகளுடன் தொடங்கவும்',
      'Add biological control if needed':
          'தேவைப்பட்டால் உயிரியல் கட்டுப்பாட்டைச் சேர்க்கவும்',
      'Use chemicals only as last resort':
          'இறுதி முயற்சியாக மட்டுமே இரசாயனங்களைப் பயன்படுத்தவும்',
      'Monitor effectiveness and adjust':
          'செயல்திறனைக் கண்காணித்து சரிசெய்யவும்',
      '💡 Tip: Combining methods is more effective than relying on one approach':
          '💡 குறிப்பு: ஒரு அணுகுமுறையை நம்புவதை விட முறைகளை இணைப்பது மிகவும் பயனுள்ளதாக இருக்கும்',
      'Wear protective gear (mask, gloves, long sleeves)':
          'பாதுகாப்பு உபகரணங்களை அணியவும் (முகமூடி, கையுறைகள், நீண்ட கைகள்)',
      'Never eat, drink, or smoke during application':
          'பயன்படுத்தும் போது ஒருபோதும் சாப்பிடவோ, குடிக்கவோ அல்லது புகைக்கவோ வேண்டாம்',
      'Store pesticides safely away from children and animals':
          'பூச்சிக்கொல்லிகளை குழந்தைகள் மற்றும் விலங்குகளிடமிருந்து பாதுகாப்பாக சேமிக்கவும்',
      'Dispose of empty containers properly':
          'காலி கொள்கலன்களை சரியாக அப்புறப்படுத்தவும்',
      'Follow label instructions exactly':
          'லேபிள் வழிமுறைகளை சரியாக பின்பற்றவும்',
      'Observe re-entry intervals after spraying':
          'தெளித்த பிறகு மறு-நுழைவு இடைவெளிகளை கவனிக்கவும்',
      'Wash hands and clothes thoroughly after use':
          'பயன்பாட்டிற்குப் பிறகு கைகளையும் ஆடைகளையும் நன்கு கழுவவும்',
      'Prevention & Best Practices': 'தடுப்பு மற்றும் சிறந்த நடைமுறைகள்',
      'Proactive measures to keep your crops healthy':
          'உங்கள் பயிர்களை ஆரோக்கியமாக வைத்திருக்க முன்கூட்டிய நடவடிக்கைகள்',
      'Monitor crops regularly for early pest detection':
          'ஆரம்ப பூச்சி கண்டறிதலுக்காக பயிர்களை வழக்கமாக கண்காணிக்கவும்',
      'Use biological control methods when possible':
          'முடிந்தவரை உயிரியல் கட்டுப்பாடு முறைகளைப் பயன்படுத்தவும்',
      'Rotate crops to break pest cycles':
          'பூச்சி சுழற்சிகளை உடைக்க பயிர்களை சுழற்றவும்',
      'Maintain field hygiene and remove crop residues':
          'வயல் சுகாதாரத்தை பராமரித்து பயிர் எச்சங்களை அகற்றவும்',
      'Use resistant crop varieties': 'எதிர்ப்பு பயிர் வகைகளைப் பயன்படுத்தவும்',
      'Weather-Based Precautions': 'வானிலை-அடிப்படையிலான முன்னெச்சரிக்கைகள்',
      'High humidity increases fungal disease risk':
          'அதிக ஈரப்பதம் பூஞ்சை நோய் அபாயத்தை அதிகரிக்கிறது',
      'Warm temperatures favor pest reproduction':
          'சூடான வெப்பநிலை பூச்சி இனப்பெருக்கத்திற்கு சாதகம்',
      'Avoid irrigation before rain to reduce moisture':
          'ஈரப்பதத்தை குறைக்க மழைக்கு முன் நீர்ப்பாசனத்தை தவிர்க்கவும்',
      'Check weather forecasts before spraying':
          'தெளிப்பதற்கு முன் வானிலை முன்னறிவிப்புகளை சரிபார்க்கவும்',
      'Increase vigilance during favorable pest conditions':
          'சாதகமான பூச்சி நிலைமைகளின் போது விழிப்புணர்வை அதிகரிக்கவும்',
      'Scout fields at least twice per week':
          'வாரத்திற்கு குறைந்தது இரண்டு முறை வயல்களை சரிபார்க்கவும்',
      'Check different areas, not just field edges':
          'வயல் விளிம்புகள் மட்டுமல்ல, வெவ்வேறு பகுதிகளை சரிபார்க்கவும்',
      'Look for early symptoms and pest egg masses':
          'ஆரம்ப அறிகுறிகள் மற்றும் பூச்சி முட்டை குவியல்களைத் தேடவும்',
      'Use pheromone traps for monitoring':
          'கண்காணிப்புக்காக ஃபெரோமோன் பொறிகளைப் பயன்படுத்தவும்',
      'Keep detailed records with photos':
          'புகைப்படங்களுடன் விரிவான பதிவுகளை வைத்திருங்கள்',
      'Identify the pest/disease accurately before treatment':
          'சிகிச்சைக்கு முன் பூச்சி/நோயை துல்லியமாக அடையாளம் காணவும்',
      'Use recommended pesticide doses only':
          'பரிந்துரைக்கப்பட்ட பூச்சிக்கொல்லி அளவுகளை மட்டுமே பயன்படுத்தவும்',
      'Follow safety precautions and PHI periods':
          'பாதுகாப்பு முன்னெச்சரிக்கைகள் மற்றும் PHI காலங்களை பின்பற்றவும்',
      'Prefer organic options when infestation is low':
          'தொற்று குறைவாக இருக்கும் போது இயற்கை விருப்பங்களுக்கு முன்னுரிமை அளிக்கவும்',
      'Monitor treatment effectiveness': 'சிகிச்சை செயல்திறனை கண்காணிக்கவும்',
      'Seasonal Pest Calendar': 'பருவகால பூச்சி நாட்காட்டி',
      'Monsoon (Jun-Sep)': 'பருவமழை (ஜூன்-செப்டம்பர்)',
      'High risk Fungal diseases, stem borers, leaf folders':
          'அதிக அபாயம் பூஞ்சை நோய்கள், தண்டு துளைப்பான்கள், இலை மடிப்பான்கள்',
      'Winter (Oct-Feb)': 'குளிர்காலம் (அக்டோபர்-பிப்ரவரி)',
      'Monitor Aphids, mites, bacterial diseases':
          'அஃபிட்ஸ், பூச்சிகள், பாக்டீரியா நோய்களை கண்காணிக்கவும்',
      'Summer (Mar-May)': 'கோடை (மார்ச்-மே)',
      'Watch for Thrips, whiteflies, viral diseases':
          'த்ரிப்ஸ், வெள்ளை ஈக்கள், வைரஸ் நோய்களுக்கு கவனிக்கவும்',
      'Visual inspection required for accurate identification.':
          'துல்லியமான அடையாளத்திற்கு காட்சி ஆய்வு தேவை.',
      'Monitor for abnormal plant behavior.':
          'அசாதாரண தாவர நடத்தையை கண்காணிக்கவும்.',
      'Monitor throughout growing season.':
          'வளரும் பருவம் முழுவதும் கண்காணிக்கவும்.',
      'Consult local agricultural expert for threshold levels.':
          'வரம்பு நிலைகளுக்கு உள்ளூர் வேளாண் நிபுணரை அணுகவும்.',
      'High risk conditions detected. Immediate monitoring recommended.':
          'அதிக ஆபத்து நிலைமைகள் கண்டறியப்பட்டன. உடனடி கண்காணிப்பு பரிந்துரைக்கப்படுகிறது.',
      'Moderate risk. Regular field scouting advised.':
          'மிதமான ஆபத்து. வழக்கமான வயல் சோதனை அறிவுறுத்தப்படுகிறது.',
      'Low risk. Continue routine monitoring.':
          'குறைந்த ஆபத்து. வழக்கமான கண்காணிப்பைத் தொடரவும்.',
      'Weather Data Loading': 'வானிலை தரவு ஏற்றுகிறது',
      'Fetching weather information for your location...':
          'உங்கள் இடத்திற்கான வானிலை தகவலைப் பெறுகிறது...',
      'High Humidity Alert': 'அதிக ஈரப்பதம் எச்சரிக்கை',
      'Humidity above 85%. Increased risk of fungal diseases like blast and sheath blight.':
          '85% க்கு மேல் ஈரப்பதம். பிளாஸ்ட் மற்றும் உறை எரிச்சல் போன்ற பூஞ்சை நோய்களின் அபாயம் அதிகரித்துள்ளது.',
      'Heavy Rain Expected': 'கனமழை எதிர்பார்க்கப்படுகிறது',
      'Significant rainfall expected in next 24 hours. Delay pesticide application.':
          'அடுத்த 24 மணி நேரத்தில் கணிசமான மழை எதிர்பார்க்கப்படுகிறது. பூச்சிக்கொல்லி பயன்பாட்டை தாமதப்படுத்தவும்.',
      'High Temperature': 'அதிக வெப்பநிலை',
      'Temperature above 35°C. Thrips and mites activity may increase.':
          '35°C க்கு மேல் வெப்பநிலை. த்ரிப்ஸ் மற்றும் பூச்சிகள் செயல்பாடு அதிகரிக்கலாம்.',
      'Windy Conditions': 'காற்று நிலைமைகள்',
      'High wind speed. Not ideal for pesticide spraying.':
          'அதிக காற்று வேகம். பூச்சிக்கொல்லி தெளிப்புக்கு ஏற்றதல்ல.',
      'Favorable Conditions': 'சாதகமான நிலைமைகள்',
      'Weather conditions are currently favorable for crop health.':
          'வானிலை நிலைமைகள் தற்போது பயிர் ஆரோக்கியத்திற்கு சாதகமாக உள்ளன.',
      'Identification': 'அடையாளம்',
      'Symptoms & Damage': 'அறிகுறிகள் மற்றும் சேதம்',
      'Peak Season': 'உச்ச பருவம்',
      'Economic Threshold': 'பொருளாதார வரம்பு',

      // AgroAI Info Screen
      'About AgroAI': 'AgroAI பற்றி',
      'Voice Settings': 'குரல் அமைப்புகள்',
      'AgroAI Pro helps you make better farming decisions with these powerful features:':
          'AgroAI Pro இந்த சக்திவாய்ந்த அம்சங்களுடன் சிறந்த விவசாய முடிவுகள் எடுக்க உங்களுக்கு உதவுகிறது:',
      'Skip Introduction': 'அறிமுகத்தைத் தவிர்க்கவும்',
      'Powered by Google Gemini AI': 'Google Gemini AI மூலம் இயக்கப்படுகிறது',
      'Advanced AI technology to support farmers':
          'விவசாயிகளுக்கு ஆதரவளிக்க மேம்பட்ட AI தொழில்நுட்பம்',
      'Smart Crop Advisory': 'ஸ்மார்ட் பயிர் ஆலோசனை',
      'Disease Detection': 'நோய் கண்டறிதல்',
      'Finance & Insurance': 'நிதி & காப்பீடு',
      'Agricultural Marketplace': 'விவசாய சந்தை',
      'AI-powered recommendations for your crops':
          'உங்கள் பயிர்களுக்கான AI-இயக்கப்படும் பரிந்துரைகள்',
      'Ask questions and get instant answers':
          'கேள்விகள் கேட்டு உடனடி பதில்களைப் பெறுங்கள்',
      'Identify crop diseases from photos':
          'புகைப்படங்களிலிருந்து பயிர் நோய்களை அடையாளம் காணுங்கள்',
      'Real-time weather forecasts': 'நேரடி வானிலை முன்னறிவிப்புகள்',
      'Live agricultural market rates': 'நேரடி விவசாய சந்தை விலைகள்',
      'Loan and insurance information': 'கடன் மற்றும் காப்பீட்டு தகவல்',
      'Access to farmer welfare programs': 'விவசாயி நல திட்டங்களுக்கான அணுகல்',
      'Buy seeds, fertilizers, and equipment':
          'விதைகள், உரங்கள் மற்றும் உபகரணங்களை வாங்குங்கள்',
      'Choose Your Voice Assistant':
          'உங்கள் குரல் உதவியாளரைத் தேர்ந்தெடுக்கவும்',
      'Select a voice for your AI assistant:':
          'உங்கள் AI உதவியாளருக்கான குரலைத் தேர்ந்தெடுக்கவும்:',
      'Female Voices': 'பெண் குரல்கள்',
      'Male Voices': 'ஆண் குரல்கள்',
      'Debug Voices': 'டீபக் குரல்கள்',
      'Available Voices on Device': 'சாதனத்தில் கிடைக்கும் குரல்கள்',
      'No voices found on this device':
          'இந்த சாதனத்தில் குரல்கள் எதுவும் காணப்படவில்லை',
      'Sophia': 'சோபியா',
      'Elegant and natural voice ⭐ (Recommended)':
          'நேர்த்தியான மற்றும் இயற்கையான குரல் ⭐ (பரிந்துரைக்கப்பட்டது)',
      'Sarah': 'சாரா',
      'Warm and friendly voice': 'அன்பான மற்றும் நட்பான குரல்',
      'Alexander': 'அலெக்சாண்டர்',
      'Natural and mature male ⭐ (Recommended)':
          'இயற்கையான மற்றும் முதிர்ந்த ஆண் ⭐ (பரிந்துரைக்கப்பட்டது)',
      'David': 'டேவிட்',
      'Deep bass and authoritative 🎙️': 'ஆழமான பாஸ் மற்றும் அதிகாரமான 🎙️',
      'Voice changed to': 'குரல் மாற்றப்பட்டது',
      '(Neural2 Premium)': '(நியூரல்2 பிரீமியம்)',
      '- Listen to the full test': '- முழு சோதனையையும் கேளுங்கள்',
      'Error changing voice:': 'குரலை மாற்றுவதில் பிழை:',
      'Error loading voices:': 'குரல்களை ஏற்றுவதில் பிழை:',
      'Hello farmer! I am': 'வணக்கம் விவசாயி! நான்',
      ', your AgroAI Pro assistant with a deep and clear male voice. I am here to help you with all your farming needs, from crop advisory to weather forecasting, disease detection to market prices. My voice is designed to be natural and easy to understand. You can ask me any question about farming, and I will provide detailed answers. Let me know if you need any assistance with your agricultural activities.':
          ', ஆழமான மற்றும் தெளிவான ஆண் குரலுடன் உங்கள் AgroAI Pro உதவியாளர். பயிர் ஆலோசனை முதல் வானிலை முன்னறிவிப்பு, நோய் கண்டறிதல் முதல் சந்தை விலைகள் வரை உங்கள் அனைத்து விவசாய தேவைகளிலும் உங்களுக்கு உதவ நான் இங்கு இருக்கிறேன். என் குரல் இயற்கையானதாகவும் புரிந்துகொள்ள எளிதாகவும் வடிவமைக்கப்பட்டுள்ளது. விவசாயம் பற்றி நீங்கள் என்னிடம் எந்த கேள்வியும் கேட்கலாம், நான் விரிவான பதில்களை வழங்குவேன். உங்கள் விவசாய செயல்பாடுகளில் ஏதேனும் உதவி தேவைப்பட்டால் எனக்குத் தெரிவிக்கவும்.',
      'Hello! I am': 'வணக்கம்! நான்',
      ', your friendly AgroAI Pro assistant. I have a warm and natural voice to help you with all your farming needs. Whether you need crop advice, weather updates, disease detection, or market information, I am here to assist you. My voice is clear and easy to understand, making it perfect for getting quick farming information. Feel free to ask me anything about agriculture!':
          ', உங்கள் நட்பு AgroAI Pro உதவியாளர். உங்கள் அனைத்து விவசாய தேவைகளிலும் உங்களுக்கு உதவ என்னிடம் அன்பான மற்றும் இயற்கையான குரல் உள்ளது. உங்களுக்கு பயிர் ஆலோசனை, வானிலை புதுப்பிப்புகள், நோய் கண்டறிதல் அல்லது சந்தை தகவல் தேவைப்பட்டாலும், உங்களுக்கு உதவ நான் இங்கு இருக்கிறேன். என் குரல் தெளிவானதாகவும் புரிந்துகொள்ள எளிதாகவும் உள்ளது, இது விரைவான விவசாய தகவல்களைப் பெற சரியானதாக அமைகிறது. விவசாயம் பற்றி என்னிடம் எதையும் கேட்க தயங்க வேண்டாம்!',

      // Field Profit Estimator Screen - Additional
      '1. Select your crop and enter field area\n\n2. Enter expected yield and selling price\n\n3. Review pre-filled average costs or customize them\n\n4. View profit analysis and recommendations\n\n💡 All costs are per acre. Total costs are calculated automatically.':
          '1. உங்கள் பயிரைத் தேர்ந்தெடுத்து வயல் பரப்பை உள்ளிடவும்\n\n2. எதிர்பார்க்கப்படும் விளைச்சல் மற்றும் விற்பனை விலையை உள்ளிடவும்\n\n3. முன் நிரப்பப்பட்ட சராசரி செலவுகளை மதிப்பாய்வு செய்யவும் அல்லது அவற்றைத் தனிப்பயனாக்கவும்\n\n4. லாப பகுப்பாய்வு மற்றும் பரிந்துரைகளைக் காணவும்\n\n💡 அனைத்து செலவுகளும் ஏக்கருக்கு. மொத்த செலவுகள் தானாகவே கணக்கிடப்படும்.',
      '⚠️ Your estimated costs exceed revenue. Consider reducing costs or improving yield.':
          '⚠️ உங்கள் மதிப்பிடப்பட்ட செலவுகள் வருமானத்தை விட அதிகம். செலவுகளைக் குறைப்பதை அல்லது விளைச்சலை மேம்படுத்துவதைக் கருத்தில் கொள்ளுங்கள்.',
      'Year-round': 'ஆண்டு முழுவதும்',
      'Melon': 'முலாம்பழம்',
      'Muskmelon': 'முலாம்பழம்',
      'Dragon Fruit': 'டிராகன் பழம்',
      'Currant': 'திராட்சைவகை',
      'Cherry': 'செர்ரி',
      'Apricot': 'அப்ரிகாட்',
      'Sapota': 'சப்போட்டா',
      'Custard Apple': 'சீதாப்பழம்',
      'Jackfruit': 'பலா',
      'Litchi': 'லிச்சி',
      'Bottle Gourd': 'சுரைக்காய்',
      'Bitter Gourd': 'பாகற்காய்',
      'Ridge Gourd': 'பீர்க்கங்காய்',
      'Zucchini': 'சுக்கினி',
      'Green Chilli': 'பச்சை மிளகாய்',
      'Capsicum': 'குடைமிளகாய்',
      'Sugar Beet': 'சர்க்கரை பீட்',
      'Ratoon Sugarcane': 'படுகு கரும்பு',
      'Peanut (Groundnut)': 'நிலக்கடலை',
      'Pistachio': 'பிஸ்தா',
      'Olive': 'ஆலிவ்',
      'Dry Chilli': 'காய்ந்த மிளகாய்',
      'Paddy': 'நெல்',
      'Sorghum': 'சோளம்',
      'Sweet Potato': 'கிழங்கு வகை',
      'Pea': 'பட்டாணி',
      'Green Pea': 'பச்சை பட்டாணி',
      'Red Gram': 'சிவப்பு துவரை',
      'Bengal Gram': 'வெங்காய கடலை',
      'Chickpea & Gram': 'கடலை மற்றும் பருப்பு',
      'Beans': 'பீன்ஸ்',
      'Peas': 'பட்டாணி',
      'Beetroot': 'பீட்ரூட்',
      'Jute': 'சணல்',
      'Rubber': 'ரப்பர்',
      'Arecanut': 'பாக்கு',
      'Black Pepper': 'கருப்பு மிளகு',
      'Cardamom': 'ஏலக்காய்',
      'Coriander Seed': 'கொத்தமல்லி விதை',
      'Fennel': 'பெருஞ்சீரகம்',
      'Fenugreek Seed': 'வெந்தயம்',
      'Ajwain': 'ஓமம்',
      'Safflower': 'குசும்',
      'Linseed': 'ஆளி விதை',
      'Niger': 'நைஜர்',
      'Oat': 'ஓட்ஸ்',
      'Black Gram': 'உளுந்து',
      'Green Gram': 'பயறு',
      'Lentil': 'மசூர்',
      'Napier Hybrid': 'நேபியர் கலப்பின',
      'Chrysanthemum': 'சாமந்தி',
      'Rose': 'ரோஜா',
      'Marigold': 'செண்டுமல்லி',

      // Reminders Screen
      'Reminders': 'நினைவூட்டல்கள்',
      'No reminders scheduled': 'நினைவூட்டல்கள் எதுவும் திட்டமிடப்படவில்லை',
      'No metadata': 'மெட்டாடேட்டா இல்லை',
      'No occurrences': 'நிகழ்வுகள் இல்லை',
      'Reminders updated': 'நினைவூட்டல்கள் புதுப்பிக்கப்பட்டன',
      'Start:': 'தொடக்கம்:',
      'Pick': 'தேர்வு செய்',
      'Repeat:': 'திரும்ப:',
      'Mon': 'திங்',
      'Tue': 'செவ்',
      'Wed': 'புத',
      'Thu': 'வியா',
      'Fri': 'வெள்',
      'Sat': 'சனி',
      'Sun': 'ஞாயி',
      'Recurrence:': 'மீண்டும் நிகழ்வு:',
      'Count:': 'எண்ணிக்கை:',
      'Scheduled reminder': 'திட்டமிடப்பட்ட நினைவூட்டல்',
      'daily': 'தினசரி',
      'every2': 'ஒவ்வொரு 2 நாட்கள்',
      'weekdays': 'வாரநாட்கள்',

      // Settings Screen
      'Notifications': 'அறிவிப்புகள்',
      'AI & Integrations': 'AI மற்றும் ஒருங்கிணைப்புகள்',
      'Application': 'பயன்பாடு',
      'Voice assistant': 'குரல் உதவியாளர்',
      'Spoken guidance across the app':
          'பயன்பாடு முழுவதும் பேசும் வழிகாட்டுதல்',
      'voice_enabled': 'குரல் உதவியாளர் இயக்கப்பட்டது',
      'voice_disabled': 'குரல் உதவியாளர் முடக்கப்பட்டது',
      'Select your language': 'உங்கள் மொழியைத் தேர்ந்தெடுக்கவும்',
      'App country': 'பயன்பாடு நாடு',
      'India': 'இந்தியா',
      'Information about my crops': 'எனது பயிர்கள் பற்றிய தகவல்',
      'Popular Posts': 'பிரபலமான இடுகைகள்',
      'Answer to your post': 'உங்கள் இடுகைக்கு பதில்',
      'Upvote to your post': 'உங்கள் இடுகைக்கு ஆதரவு',
      'New Follower!': 'புதிய பின்தொடர்பவர்!',
      'Post from someone you follow': 'நீங்கள் பின்தொடர்பவரின் இடுகை',
      'Comment from someone you follow': 'நீங்கள் பின்தொடர்பவரின் கருத்து',
      'Use Plant.id for photo identification':
          'புகைப்பட அடையாளத்திற்கு Plant.id பயன்படுத்தவும்',
      'Enable iNaturalist CV upload': 'iNaturalist CV பதிவேற்றத்தை இயக்கவும்',
      'iNaturalist OAuth Token': 'iNaturalist OAuth டோக்கன்',
      'Optional. Stored locally to authorize CV uploads.':
          'விருப்பமானது. CV பதிவேற்றங்களை அங்கீகரிக்க உள்ளூரில் சேமிக்கப்பட்டது.',
      'Weather temperature units': 'வானிலை வெப்பநிலை அலகுகள்',
      'Choose your preferred weather temperature unit. Current is':
          'உங்களுக்கு விருப்பமான வானிலை வெப்பநிலை அலகைத் தேர்ந்தெடுக்கவும். தற்போது',
      'Fahrenheit': 'பாரன்ஹீட்',
      'No Google Analytics': 'Google Analytics இல்லை',
      'No Crash Reporting': 'செயலிழப்பு அறிக்கை இல்லை',

      // Quickstart Screen
      'Quickstart': 'விரைவு தொடக்கம்',
      'Welcome to AgroAI Pro!': 'AgroAI Pro க்கு வரவேற்கிறோம்!',
      '• Capture crop photos to get instant AI analysis.':
          '• உடனடி AI பகுப்பாய்வு பெற பயிர் புகைப்படங்களை எடுக்கவும்.',
      '• Use Pest Forecasting to plan protection in advance.':
          '• முன்கூட்டியே பாதுகாப்பை திட்டமிட பூச்சி முன்னறிவிப்பைப் பயன்படுத்தவும்.',
      '• Sync when online from the Offline screen to save data.':
          '• தரவைச் சேமிக்க ஆஃப்லைன் திரையிலிருந்து ஆன்லைனில் இருக்கும்போது ஒத்திசைக்கவும்.',
      'Explore the tabs to discover more features.':
          'மேலும் அம்சங்களைக் கண்டறிய தாவல்களை ஆராயுங்கள்.',
    },
  };

  String _translate(String text) {
    // Priority 1: Try Google translation from cache (via TranslationMixin)
    final googleTranslation = tr(text);
    // If Google translation returns the same text (not translated), use fallback
    if (googleTranslation != text) {
      return googleTranslation;
    }
    // Priority 2: Use fallback translations based on app locale
    final locale = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    return fallbackTranslations[locale]?[text] ?? text;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final compact = width < 380;
    final ultraCompact = width < 340;
    // Scale nav icon sizes smoothly across widths to handle 240–640 dpi devices
    final double navIconSize = width < 320
        ? 24
        : (width < 340 ? 26 : (width < 420 ? 28 : 30));
    return Scaffold(
      body: _tabs[_index],
      bottomNavigationBar: MediaQuery.withClampedTextScaling(
        maxScaleFactor: ultraCompact ? 1.05 : 1.2,
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) async {
            HapticFeedback.selectionClick();
            // Announce bottom tab change
            final code = Localizations.localeOf(context).languageCode;
            await VoiceAssistant.instance.stop();
            switch (i) {
              case 0:
                VoiceAssistant.instance.speakKey('nav_home', locale: code);
                break;
              case 1:
                VoiceAssistant.instance.speakKey('nav_assistant', locale: code);
                break;
              case 2:
                VoiceAssistant.instance.speakKey('nav_market', locale: code);
                break;
              case 3:
                VoiceAssistant.instance.speakKey('nav_analytics', locale: code);
                break;
              case 4:
                VoiceAssistant.instance.speakKey('nav_community', locale: code);
                break;
            }
            setState(() => _index = i);
          },
          height: ultraCompact ? 56 : (compact ? 62 : 72),
          labelBehavior: ultraCompact
              ? NavigationDestinationLabelBehavior.alwaysHide
              : NavigationDestinationLabelBehavior.onlyShowSelected,
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.home_outlined, size: navIconSize),
              selectedIcon: Icon(Icons.home, size: navIconSize),
              label: _translate('Home'),
            ),
            NavigationDestination(
              icon: Icon(Icons.smart_toy_outlined, size: navIconSize),
              selectedIcon: Icon(Icons.smart_toy, size: navIconSize),
              label: _translate('Assistant'),
            ),
            NavigationDestination(
              icon: Icon(Icons.storefront_outlined, size: navIconSize),
              selectedIcon: Icon(Icons.storefront, size: navIconSize),
              label: _translate('Market'),
            ),
            NavigationDestination(
              icon: Icon(Icons.analytics_outlined, size: navIconSize),
              selectedIcon: Icon(Icons.analytics, size: navIconSize),
              label: _translate('Analytics'),
            ),
            NavigationDestination(
              icon: Icon(Icons.forum_outlined, size: navIconSize),
              selectedIcon: Icon(Icons.forum, size: navIconSize),
              label: _translate('Community'),
            ),
            // Profile removed from bottom navigation; access it from top-right AppBar
          ],
        ),
      ),
    );
  }
}

class _HomeTab extends StatefulWidget {
  const _HomeTab();

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Announce Home entry
    VoiceAssistant.instance.init(
      locale: Localizations.localeOf(context).languageCode,
    );
    VoiceAssistant.instance.speakKey(
      'home_intro',
      locale: Localizations.localeOf(context).languageCode,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AgroAI Pro'),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            tooltip: 'Menu',
            onPressed: () {
              VoiceAssistant.instance.speakKey(
                'opening_menu',
                locale: Localizations.localeOf(context).languageCode,
              );
              Scaffold.of(context).openDrawer();
            },
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Explore AgroAI Pro',
            icon: const Icon(Icons.explore_outlined),
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.demo),
          ),
          ProfileButton(
            onPressed: () => Navigator.of(context).pushNamed('/profile-hub'),
            showName: false,
          ),
        ],
      ),
      drawer: const _MainMenuDrawer(),
      body: const VoiceEnabledHome(child: HomeDashboard()),
    );
  }
}

class _AssistantTab extends StatelessWidget {
  const _AssistantTab();
  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, String)>[
      (
        Icons.smart_toy_outlined,
        'AI Chatbot\n(Assistant)',
        AppRoutes.aiChatbot,
      ),
      (
        Icons.healing_outlined,
        'AI Disease\nDetection',
        AppRoutes.aiDiseaseDetection,
      ),
      // Smart Notifications moved to Community tab
    ];

    final width = MediaQuery.of(context).size.width;
    final columns = width < 380 ? 2 : (width < 600 ? 3 : (width < 900 ? 4 : 6));

    return CustomScrollView(
      slivers: [
        const SliverAppBar(
          floating: true,
          snap: true,
          title: Text('AI Assistant'),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              final (icon, label, route) = items[index];
              return _HomeGridTile(
                icon: icon,
                label: label,
                onTap: () => Navigator.of(context).pushNamed(route),
              );
            }, childCount: items.length),
          ),
        ),
      ],
    );
  }
}

class _MarketplaceTab extends StatelessWidget {
  const _MarketplaceTab();
  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, String)>[
      (
        Icons.storefront_outlined,
        'Marketplace\n& Supply',
        AppRoutes.marketplace,
      ),
      (
        Icons.shopping_bag_outlined,
        'Agri Store\n(Products)',
        AppRoutes.agriStore,
      ),
      (
        Icons.account_balance_outlined,
        'Finance\n& Insurance',
        AppRoutes.financeInsurance,
      ),
      (
        Icons.account_balance_wallet_outlined,
        'Govt Schemes\n& Subsidies',
        AppRoutes.govtSchemes,
      ),
      (Icons.location_on_outlined, 'Nearby Stores\n& Map', '/market-map'),
    ];

    final width = MediaQuery.of(context).size.width;
    final columns = width < 380 ? 2 : (width < 600 ? 3 : (width < 900 ? 4 : 6));

    return CustomScrollView(
      slivers: [
        const SliverAppBar(
          floating: true,
          snap: true,
          title: Text('Marketplace'),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              final (icon, label, route) = items[index];
              return _HomeGridTile(
                icon: icon,
                label: label,
                onTap: () => Navigator.of(context).pushNamed(route),
              );
            }, childCount: items.length),
          ),
        ),
      ],
    );
  }
}

class _AnalyticsTab extends StatelessWidget {
  const _AnalyticsTab();
  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, String)>[
      (
        Icons.monitor_heart_outlined,
        'Growth\nDashboard',
        AppRoutes.aiGrowthDashboard,
      ),
      (
        Icons.compost_outlined,
        'Soil\nHealth & Fertility',
        AppRoutes.soilHealth,
      ),
      (
        Icons.bug_report_outlined,
        'Pest & Disease\nForecasting',
        AppRoutes.pestForecasting,
      ),
      (
        Icons.auto_awesome_outlined,
        'AI Crop\nRecommendations',
        AppRoutes.cropRecommendations,
      ),
      (
        Icons.biotech_outlined,
        'AI Fertilizer\nRecommendations',
        AppRoutes.fertilizerRecommendations,
      ),
    ];

    final width = MediaQuery.of(context).size.width;
    final columns = width < 380 ? 2 : (width < 600 ? 3 : (width < 900 ? 4 : 6));

    return CustomScrollView(
      slivers: [
        const SliverAppBar(
          floating: true,
          snap: true,
          title: Text('Analytics'),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              final (icon, label, route) = items[index];
              return _HomeGridTile(
                icon: icon,
                label: label,
                onTap: () => Navigator.of(context).pushNamed(route),
              );
            }, childCount: items.length),
          ),
        ),
      ],
    );
  }
}

class _CommunityTab extends StatelessWidget {
  const _CommunityTab();
  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, String)>[
      (Icons.forum_outlined, 'Community\n& Q&A', AppRoutes.community),
      (
        Icons.notifications_active_outlined,
        'Smart\nNotifications',
        AppRoutes.smartNotifications,
      ),
    ];

    final width = MediaQuery.of(context).size.width;
    final columns = width < 380 ? 2 : (width < 600 ? 3 : (width < 900 ? 4 : 6));

    // Wrap content in a Scaffold to allow a floating action button
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const SliverAppBar(
            floating: true,
            snap: true,
            title: Text('Community'),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1,
              ),
              delegate: SliverChildBuilderDelegate((context, index) {
                final (icon, label, route) = items[index];
                return _HomeGridTile(
                  icon: icon,
                  label: label,
                  onTap: () => Navigator.of(context).pushNamed(route),
                );
              }, childCount: items.length),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).pushNamed('/ask-community');
        },
        icon: const Icon(Icons.message),
        label: const Text('Ask'),
        tooltip: 'Ask the Community',
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}

// _KnowledgeTab removed; knowledge is now accessible from the Profile tab.

class _ProfileTab extends StatefulWidget {
  const _ProfileTab();
  @override
  State<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab> {
  bool _voiceEnabled = false;
  bool _spoken = false;
  String _role = 'farmer';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initVoice();
    });
  }

  Future<void> _initVoice() async {
    await VoiceAssistant.instance.init(
      locale: Localizations.localeOf(context).languageCode,
    );
    if (!mounted) return;
    final role = await LocalStore.getUserRole();
    final isFarmer = role == null || role == 'farmer';
    if (!isFarmer && VoiceAssistant.instance.isEnabled) {
      await VoiceAssistant.instance.setEnabled(false);
    }
    if (!mounted) return;
    setState(() {
      _role = role ?? 'farmer';
      _voiceEnabled = VoiceAssistant.instance.isEnabled;
    });
  }

  Future<void> _toggleVoice(bool v) async {
    await VoiceAssistant.instance.setEnabled(v);
    setState(() => _voiceEnabled = v);
    if (v) {
      VoiceAssistant.instance.speakKey('voice_enabled');
    } else {
      VoiceAssistant.instance.speakKey('voice_disabled');
    }
  }

  void _maybeSpeakIntro() {
    if (_spoken) return;
    if (VoiceAssistant.instance.isEnabled) {
      VoiceAssistant.instance.speakKey('profile_tab_intro');
      _spoken = true;
    }
  }

  // Navigate to AgroAI Info Screen
  void _openAgroAIInfo(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => const AgroAIInfoScreen()));
  }

  @override
  Widget build(BuildContext context) {
    _maybeSpeakIntro();
    final isFarmer = _role == 'farmer';
    final items = <(IconData, String, String?)>[
      (Icons.agriculture, 'User Profiles\n& Farm Mgmt', AppRoutes.userProfiles),
      (Icons.offline_bolt_outlined, 'Offline\nMode', AppRoutes.offlineMode),
      if (isFarmer)
        (
          Icons.record_voice_over_outlined,
          'Voice\nAssistant',
          AppRoutes.voiceAssistantIntro,
        ),
      // AgroAI Info card (no route, will show dialog)
      (Icons.auto_awesome, 'AgroAI\nInfo', null),
      // Settings & Privacy
      (Icons.settings_outlined, 'Settings', AppRoutes.settings),
      (Icons.shield_outlined, 'Privacy\nCenter', AppRoutes.privacyCenter),
      (Icons.info_outline, 'About\nAgroAI', AppRoutes.about),
    ];

    final width = MediaQuery.of(context).size.width;
    final columns = width < 380 ? 2 : (width < 600 ? 3 : (width < 900 ? 4 : 6));

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          floating: true,
          snap: true,
          title: Row(
            children: [
              // Title and role chip on the left
              Expanded(
                child: Row(
                  children: [
                    Text(
                      AppLocalizations.of(
                                context,
                              ).profileRoleLabel.split(' ').first ==
                              'User'
                          ? 'Profile'
                          : AppLocalizations.of(context).profileRoleLabel
                                .replaceAll(' भूमिका', '')
                                .replaceAll(' పాత్ర', '')
                                .replaceAll(' பாத்திரம்', '')
                                .replaceAll(' ಪಾತ್ರ', ''),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _role == 'farmer'
                            ? AppLocalizations.of(context).roleChipFarmer
                            : 'Student',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(
                            context,
                          ).colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Actions on the right: voice switch and circular profile button
          actions: isFarmer
              ? [
                  Row(
                    children: [
                      Switch(
                        value: _voiceEnabled,
                        onChanged: (v) => _toggleVoice(v),
                      ),
                      IconButton(
                        tooltip: 'Voice Assistant',
                        icon: const Icon(Icons.record_voice_over_outlined),
                        onPressed: () => Navigator.of(
                          context,
                        ).pushNamed(AppRoutes.voiceAssistant),
                      ),
                      // Circular profile button
                      Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: CircleAvatar(
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.primaryContainer,
                          child: IconButton(
                            tooltip: 'Profile Setup',
                            icon: const Icon(Icons.person, size: 18),
                            onPressed: () => Navigator.of(
                              context,
                            ).pushNamed(AppRoutes.profileSetup),
                          ),
                        ),
                      ),
                    ],
                  ),
                ]
              : [],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              final (icon, label, route) = items[index];
              return _HomeGridTile(
                icon: icon,
                label: label,
                onTap: () {
                  if (route != null) {
                    Navigator.of(context).pushNamed(route);
                  } else if (label.contains('AgroAI')) {
                    _openAgroAIInfo(context);
                  }
                },
              );
            }, childCount: items.length),
          ),
        ),
      ],
    );
  }
}

// --- Shared simple scaffolds ---
// (Old list-based scaffolds removed after switching all tabs to icon grids.)

class _HomeGridTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _HomeGridTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  // Get color scheme for each card based on label
  (Color, Color, Color) _getColorScheme(String label) {
    // Marketplace Tab Colors
    if (label.contains('Marketplace')) {
      return (
        const Color(0xFF1565C0),
        const Color(0xFFBBDEFB),
        const Color(0xFFF5F9FF),
      );
    } else if (label.contains('Agri Store')) {
      return (
        const Color(0xFF2E7D32),
        const Color(0xFFC8E6C9),
        const Color(0xFFF1F8F4),
      );
    } else if (label.contains('Finance')) {
      return (
        const Color(0xFF6A1B9A),
        const Color(0xFFE1BEE7),
        const Color(0xFFF9F5FB),
      );
    } else if (label.contains('Govt')) {
      return (
        const Color(0xFFE65100),
        const Color(0xFFFFCCBC),
        const Color(0xFFFFF8F5),
      );
    } else if (label.contains('Nearby')) {
      return (
        const Color(0xFF00796B),
        const Color(0xFFB2DFDB),
        const Color(0xFFF0F9F8),
      );
    }
    // Analytics Tab Colors
    else if (label.contains('Yield')) {
      return (
        const Color(0xFF0277BD), // Deep Sky Blue
        const Color(0xFFB3E5FC),
        const Color(0xFFF1F9FE),
      );
    } else if (label.contains('Growth')) {
      return (
        const Color(0xFF388E3C), // Forest Green
        const Color(0xFFC8E6C9),
        const Color(0xFFF1F8F4),
      );
    } else if (label.contains('Soil')) {
      return (
        const Color(0xFF5D4037), // Earth Brown
        const Color(0xFFD7CCC8),
        const Color(0xFFFBF8F7),
      );
    } else if (label.contains('Pest')) {
      return (
        const Color(0xFFD32F2F), // Alert Red
        const Color(0xFFFFCDD2),
        const Color(0xFFFFF5F5),
      );
    }
    // Assistant Tab Colors
    else if (label.contains('Chatbot') || label.contains('Assistant')) {
      return (
        const Color(0xFF7B1FA2), // Deep Purple
        const Color(0xFFE1BEE7),
        const Color(0xFFF9F5FB),
      );
    } else if (label.contains('Disease')) {
      return (
        const Color(0xFFC62828), // Medical Red
        const Color(0xFFFFCDD2),
        const Color(0xFFFFF5F5),
      );
    }
    // Community Tab Colors
    else if (label.contains('Community')) {
      return (
        const Color(0xFF0288D1), // Community Blue
        const Color(0xFFB3E5FC),
        const Color(0xFFF1F9FE),
      );
    } else if (label.contains('Notifications')) {
      return (
        const Color(0xFFF57C00), // Notification Orange
        const Color(0xFFFFE0B2),
        const Color(0xFFFFF8F0),
      );
    }
    // Profile Tab Colors
    else if (label.contains('Profiles') || label.contains('Farm')) {
      return (
        const Color(0xFF689F38), // Farm Green
        const Color(0xFFDCEDC8),
        const Color(0xFFF7FBF4),
      );
    } else if (label.contains('Offline')) {
      return (
        const Color(0xFF455A64), // Offline Gray
        const Color(0xFFCFD8DC),
        const Color(0xFFF5F7F8),
      );
    } else if (label.contains('Voice')) {
      return (
        const Color(0xFF1976D2), // Voice Blue
        const Color(0xFFBBDEFB),
        const Color(0xFFF5F9FF),
      );
    } else if (label.contains('AgroAI')) {
      return (
        const Color(0xFF4285F4), // AgroAI Blue (Gemini)
        const Color(0xFFE8F4FD),
        const Color(0xFFF5FAFF),
      );
    }
    // Default
    return (
      const Color(0xFF1565C0),
      const Color(0xFFBBDEFB),
      const Color(0xFFF5F9FF),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textStyle = Theme.of(context).textTheme.labelMedium;
    final colors = _getColorScheme(label);
    final primaryColor = colors.$1;
    final backgroundColor = colors.$3;

    return LayoutBuilder(
      builder: (context, constraints) {
        final shortest = constraints.biggest.shortestSide;
        final double iconSize = (shortest.clamp(80.0, 160.0) * 0.24).clamp(
          24.0,
          40.0,
        );

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE0E0E0), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(13),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                VoiceAssistant.instance.speak('Opening $label');
                onTap();
              },
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Professional icon container with gradient support for AgroAI
                    Container(
                      padding: EdgeInsets.all(shortest * 0.12),
                      decoration: BoxDecoration(
                        // Use gradient for AgroAI, solid color for others
                        gradient: label.contains('AgroAI')
                            ? const LinearGradient(
                                colors: [Color(0xFF0F9D58), Color(0xFF4285F4)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              )
                            : null,
                        color: label.contains('AgroAI')
                            ? null
                            : backgroundColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        icon,
                        size: iconSize,
                        color: label.contains('AgroAI')
                            ? Colors.white
                            : primaryColor,
                      ),
                    ),
                    SizedBox(height: shortest * 0.08),
                    // Label text with translation
                    TranslatedText(
                      label,
                      style: textStyle?.copyWith(
                        color: const Color(0xFF37474F),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MainMenuDrawer extends StatelessWidget {
  const _MainMenuDrawer();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            ValueListenableBuilder<Map<String, dynamic>?>(
              valueListenable: LocalStore.profileNotifier,
              builder: (context, profile, _) {
                if (profile == null) {
                  return DrawerHeader(
                    decoration: BoxDecoration(color: cs.primaryContainer),
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: Text(
                        'AgroAI Pro',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: cs.onPrimaryContainer,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                  );
                }
                final name = (profile['name'] as String?) ?? 'User';
                final contact =
                    (profile['phone'] as String?) ??
                    (profile['email'] as String?) ??
                    '';
                final photo = profile['photo'] as String?;
                return DrawerHeader(
                  decoration: BoxDecoration(color: cs.primaryContainer),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: cs.onPrimaryContainer,
                        // Ensure photo is a String before calling String methods
                        backgroundImage: (photo is String && photo.isNotEmpty)
                            ? ((photo).startsWith('http')
                                  ? NetworkImage(photo)
                                  : FileImage(File(photo)) as ImageProvider)
                            : null,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        name,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: cs.onPrimaryContainer),
                      ),
                      if (contact.isNotEmpty)
                        Text(
                          contact,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: cs.onPrimaryContainer.withAlpha(200),
                              ),
                        ),
                    ],
                  ),
                );
              },
            ),
            _DrawerListTile(
              icon: Icons.home_outlined,
              title: 'Home',
              onTap: () {
                VoiceAssistant.instance.speak('Home');
                Navigator.of(context).pushReplacementNamed(AppRoutes.home);
              },
            ),
            const Divider(),
            _DrawerListTile(
              icon: Icons.smart_toy_outlined,
              title: 'AI Assistant',
              onTap: () {
                VoiceAssistant.instance.speak('AI Assistant');
                Navigator.of(context).pushNamed(AppRoutes.aiChatbot);
              },
            ),
            _DrawerListTile(
              icon: Icons.analytics_outlined,
              title: 'Analytics',
              onTap: () {
                VoiceAssistant.instance.speak('Analytics');
                Navigator.of(context).pushNamed(AppRoutes.farmAnalytics);
              },
            ),
            _DrawerListTile(
              icon: Icons.storefront_outlined,
              title: 'Marketplace',
              onTap: () {
                VoiceAssistant.instance.speak('Marketplace');
                Navigator.of(context).pushNamed(AppRoutes.marketplace);
              },
            ),
            const Divider(),
            _DrawerListTile(
              icon: Icons.person_outline,
              title: 'Profile',
              onTap: () {
                VoiceAssistant.instance.speak('Profile');
                Navigator.of(context).pushNamed(AppRoutes.userProfiles);
              },
            ),
            _DrawerListTile(
              icon: Icons.logout_outlined,
              title: 'Sign out',
              onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => _SignOutDialog(),
                );
                // Guard immediately after await
                if (!context.mounted) return;
                if (ok == true) {
                  await AuthService.signOut(context);
                }
              },
            ),
            _DrawerListTile(
              icon: Icons.offline_bolt_outlined,
              title: 'Offline Mode',
              onTap: () {
                VoiceAssistant.instance.speak('Offline Mode');
                Navigator.of(context).pushNamed(AppRoutes.offlineMode);
              },
            ),
          ],
        ),
      ),
    );
  }
}

// Drawer list tile with translation support
class _DrawerListTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _DrawerListTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  String _translate(BuildContext context, String text) {
    final locale = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    return _RootScaffoldState.fallbackTranslations[locale]?[text] ?? text;
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(_translate(context, title)),
      onTap: onTap,
    );
  }
}

// Sign out dialog with translations
class _SignOutDialog extends StatelessWidget {
  const _SignOutDialog();

  String _translate(BuildContext context, String text) {
    final locale = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    return _RootScaffoldState.fallbackTranslations[locale]?[text] ?? text;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_translate(context, 'Sign out?')),
      content: Text(
        _translate(context, 'You will be returned to the sign-in screen.'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(_translate(context, 'Cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(_translate(context, 'Sign out')),
        ),
      ],
    );
  }
}
