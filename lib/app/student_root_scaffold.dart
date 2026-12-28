/// Student Root Scaffold with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This screen uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Local fallback translations provide instant UI
/// rendering while dynamic translations are fetched in the background.
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import '../app/local_store.dart';
import '../app/auth_service.dart';
import '../app/app_routes.dart';
import '../services/translation/translation_mixin.dart';
import '../services/translation/unified_translation_service.dart';
import '../features/student&researcher/student/home/student_home_dashboard.dart';
import '../features/student&researcher/student/chatbot/student_ai_chatbot_screen.dart';
import '../features/student&researcher/student/knowledge/enhanced_knowledge_hub_screen.dart';
import '../features/student&researcher/student/community/student_community_screen.dart';

class StudentRootScaffold extends StatefulWidget {
  const StudentRootScaffold({super.key});

  @override
  State<StudentRootScaffold> createState() => _StudentRootScaffoldState();
}

// Global key so child pages (like StudentHomeDashboard) can open the root drawer
final GlobalKey<ScaffoldState> studentScaffoldKey = GlobalKey<ScaffoldState>();

class _StudentRootScaffoldState extends State<StudentRootScaffold>
    with TranslationMixin {
  int _index = 0;
  String _name = 'Student';
  String _emailOrPhone = 'agroai@example.com';
  String? _photo;
  bool _isResearchToolsEnabled = false;

  // Fallback translations for bottom navigation tabs and drawer items
  static const Map<String, Map<String, String>> _fallbackTranslations = {
    'en': {
      'Home': 'Home',
      'AI Assistant': 'AI Assistant',
      'Knowledge': 'Knowledge',
      'Community': 'Community',
      'Profile': 'Profile',
      'Settings': 'Settings',
      'Privacy Center': 'Privacy Center',
      'About': 'About',
      'Help & Feedback': 'Help & Feedback',
      'Sign out': 'Sign out',
      'Sign out?': 'Sign out?',
      'You will be returned to the sign-in screen.':
          'You will be returned to the sign-in screen.',
      'Cancel': 'Cancel',
      'Help & Feedback coming soon': 'Help & Feedback coming soon',
    },
    'hi': {
      'Home': 'होम',
      'AI Assistant': 'एआई सहायक',
      'Knowledge': 'ज्ञान',
      'Community': 'समुदाय',
      'Profile': 'प्रोफ़ाइल',
      'Settings': 'सेटिंग्स',
      'Privacy Center': 'गोपनीयता केंद्र',
      'About': 'के बारे में',
      'Help & Feedback': 'सहायता और फ़ीडबैक',
      'Sign out': 'साइन आउट',
      'Sign out?': 'साइन आउट करें?',
      'You will be returned to the sign-in screen.':
          'आप साइन-इन स्क्रीन पर वापस आ जाएंगे।',
      'Cancel': 'रद्द करें',
      'Help & Feedback coming soon': 'सहायता और फ़ीडबैक जल्द आ रही हैं',
    },
    'kn': {
      'Home': 'ಮುಖಪುಟ',
      'AI Assistant': 'ಎಐ ಸಹಾಯಕ',
      'Knowledge': 'ಜ್ಞಾನ',
      'Community': 'ಸಮುದಾಯ',
      'Profile': 'ಪ್ರೊಫೈಲ್',
      'Settings': 'ಸೆಟ್ಟಿಂಗ್ಗಳು',
      'Privacy Center': 'ಗೋಪ್ಯತೆ ಕೇಂದ್ರ',
      'About': 'ಬಗ್ಗೆ',
      'Help & Feedback': 'ಸಹಾಯ ಮತ್ತು ಪ್ರತಿಕ್ರಿಯೆ',
      'Sign out': 'ಸೈನ್ ಔಟ್',
      'Sign out?': 'ಸೈನ್ ಔಟ್ ಮಾಡುವುದೇ?',
      'You will be returned to the sign-in screen.':
          'ನೀವು ಸೈನ್-ಇನ್ ಪರದೆಗೆ ಹಿಂತಿರುಗುತ್ತೀರಿ.',
      'Cancel': 'ರದ್ದುಮಾಡಿ',
      'Help & Feedback coming soon': 'ಸಹಾಯ ಮತ್ತು ಪ್ರತಿಕ್ರಿಯೆ ಶೀಘ್ರದಲ್ಲಿ',
    },
    'te': {
      'Home': 'హోమ్',
      'AI Assistant': 'AI సహాయకుడు',
      'Knowledge': 'జ్ఞానం',
      'Community': 'సంఘం',
      'Profile': 'ప్రొఫైల్',
      'Settings': 'సెట్టింగ్‌లు',
      'Privacy Center': 'గోప్యతా కేంద్రం',
      'About': 'గురించి',
      'Help & Feedback': 'సహాయం & ఫీడ్‌బ్యాక్',
      'Sign out': 'సైన్ అవుట్',
      'Sign out?': 'సైన్ అవుట్ చేయాలా?',
      'You will be returned to the sign-in screen.':
          'మీరు సైన్-ఇన్ స్క్రీన్‌కు తిరిగి వెళతారు.',
      'Cancel': 'రద్దు చేయండి',
      'Help & Feedback coming soon': 'సహాయం & ఫీడ్‌బ్యాక్ త్వరలో వస్తుంది',
    },
    'ta': {
      'Home': 'முகப்பு',
      'AI Assistant': 'AI உதவியாளர்',
      'Knowledge': 'அறிவு',
      'Community': 'சமூகம்',
      'Profile': 'சுயவிவரம்',
      'Settings': 'அமைப்புகள்',
      'Privacy Center': 'தனியுரிமை மையம்',
      'About': 'பற்றி',
      'Help & Feedback': 'உதவி & கருத்து',
      'Sign out': 'வெளியேறு',
      'Sign out?': 'வெளியேறவா?',
      'You will be returned to the sign-in screen.':
          'நீங்கள் உள்நுழைவுத் திரைக்கு திரும்புவீர்கள்.',
      'Cancel': 'ரத்துசெய்',
      'Help & Feedback coming soon': 'உதவி & கருத்து விரைவில்',
    },
  };

  /// Translates text using local fallback translations for instant UI rendering.
  ///
  /// The TranslationMixin's tr() method automatically uses UnifiedTranslationService
  /// which implements the three-tier translation system:
  /// 1. Google Cloud Translation (cached)
  /// 2. Azure Translator (if Google fails)
  /// 3. Offline static translations (if both APIs fail)
  ///
  /// This method provides immediate UI rendering using local fallbacks while
  /// dynamic translations are fetched and cached in the background.
  String _translate(String text) {
    final locale = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    // Use local fallback directly for instant UI rendering
    // TranslationMixin will handle dynamic translation updates via three-tier system
    return _fallbackTranslations[locale]?[text] ?? text;
  }

  @override
  void initState() {
    super.initState();
    _loadHeader();
    _preloadTranslations();
    // Listen for reactive profile changes
    LocalStore.profileNotifier.addListener(_onProfileChanged);
  }

  /// Preloads all translations for this screen using the three-tier system.
  ///
  /// This method initializes UnifiedTranslationService and preloads all UI strings
  /// that will be displayed in this screen. The service automatically:
  /// 1. Attempts Google Cloud Translation API first
  /// 2. Falls back to Azure Translator API if Google fails
  /// 3. Uses offline static translations if both APIs fail
  ///
  /// Preloading ensures smooth UI rendering and reduces translation latency.
  Future<void> _preloadTranslations() async {
    try {
      final locale = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
      if (locale == 'en') return; // Skip for English

      // Get the singleton instance and initialize the three-tier translation service
      final translationService = UnifiedTranslationService();
      await translationService.initialize();

      // Preload all student/researcher screen translations organized by category
      final phrasesToPreload = [
        // Bottom Navigation
        'Home',
        'AI Assistant',
        'Knowledge',
        'Community',

        // Drawer Items
        'Profile',
        'Settings',
        'Help & Feedback',
        'Sign out',

        // Dialogs
        'Sign out?',
        'You will be returned to the sign-in screen.',
        'Cancel',

        // Status Messages
        'Settings coming soon',
        'Help & Feedback coming soon',

        // Research Mode
        '🔬 Research Mode',

        // Additional student/researcher specific phrases
        'Student',
        'Researcher',
        'Dashboard',
        'Learning',
        'Research Tools',
        'My Profile',
        'My Progress',
        'Achievements',
        'Notifications',
        'About',
        'Privacy Policy',
        'Terms of Service',
      ];

      // Batch translate using three-tier system
      await translationService.translateBatch(
        phrasesToPreload,
        targetLang: locale,
      );

      debugPrint('✅ Student scaffold translations preloaded for $locale');
    } catch (e) {
      debugPrint('⚠️ Student scaffold translation preload error: $e');
      // Graceful degradation: local fallbacks will be used
    }
  }

  void _onProfileChanged() {
    final profile = LocalStore.profileNotifier.value;
    if (profile == null) {
      setState(() {
        _name = 'Student';
        _emailOrPhone = 'agroai@example.com';
        _photo = null;
      });
      return;
    }
    setState(() {
      _name = (profile['name'] as String?)?.trim() ?? _name;
      _emailOrPhone =
          (profile['phone'] as String?) ??
          (profile['email'] as String?) ??
          _emailOrPhone;
      _photo = profile['photo'] as String? ?? _photo;
      _isResearchToolsEnabled = false;
    });
  }

  Future<void> _loadHeader() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final profile = await LocalStore.loadProfile() ?? <String, dynamic>{};
      // Prefer profile.v1 name (set during auth/profile save). Fall back to
      // known student prefs keys. Note: student profile saves to
      // 'student_profile_name' in the profile screen, so include it here.
      final profileName = (profile['name'] as String?)?.trim();
      final String name = profileName?.isNotEmpty == true
          ? profileName!
          : (prefs.getString('student_profile_name') ??
                prefs.getString('_student_name') ??
                prefs.getString('student_name') ??
                '');
      final String emailOrPhone =
          (profile['phone'] as String?) ??
          (profile['email'] as String?) ??
          prefs.getString('_student_email') ??
          prefs.getString('student_email') ??
          '';
      final String? photo =
          (profile['photo'] as String?) ??
          prefs.getString('_student_photo') ??
          prefs.getString('student_photo');
      if (!mounted) return;
      final safeName = name.trim();
      final safeContact = emailOrPhone.trim();
      setState(() {
        _name = safeName.isEmpty ? 'Student' : safeName;
        _emailOrPhone = safeContact.isEmpty
            ? 'agroai@example.com'
            : safeContact;
        _photo = photo;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    LocalStore.profileNotifier.removeListener(_onProfileChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final homeDashboard = const StudentHomeDashboard();
    final aiChatbot = const StudentAiChatbotScreen();

    final pages = <Widget>[
      homeDashboard,
      aiChatbot,
      const EnhancedKnowledgeHubScreen(),
      const StudentCommunityScreen(),
    ];

    return Scaffold(
      key: studentScaffoldKey,
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DrawerHeader(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Theme.of(context).colorScheme.onPrimary,
                      backgroundImage: _photo != null && _photo!.isNotEmpty
                          ? (_photo!.startsWith('http')
                                ? NetworkImage(_photo!)
                                : FileImage(File(_photo!)) as ImageProvider)
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _emailOrPhone,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onPrimary.withAlpha(200),
                      ),
                    ),
                    if (_isResearchToolsEnabled) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.onPrimary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '🔬 Research Mode',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.home_outlined),
                title: const Text('Home'),
                onTap: () {
                  Navigator.of(context).pop(); // Close drawer
                  setState(() => _index = 0);
                },
              ),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(_translate('Profile')),
                onTap: () async {
                  await Navigator.of(context).pushNamed('/student-profile');
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: Text(_translate('Settings')),
                onTap: () {
                  Navigator.of(context).pop(); // Close drawer
                  Navigator.of(context).pushNamed(AppRoutes.settings);
                },
              ),
              ListTile(
                leading: const Icon(Icons.shield_outlined),
                title: Text(_translate('Privacy Center')),
                onTap: () {
                  Navigator.of(context).pop(); // Close drawer
                  Navigator.of(context).pushNamed(AppRoutes.privacyCenter);
                },
              ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(_translate('About')),
                onTap: () {
                  Navigator.of(context).pop(); // Close drawer
                  Navigator.of(context).pushNamed(AppRoutes.about);
                },
              ),
              ListTile(
                leading: const Icon(Icons.help_outline),
                title: Text(_translate('Help & Feedback')),
                onTap: () {
                  Navigator.of(context).pop(); // Close drawer
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_translate('Help & Feedback coming soon')),
                    ),
                  );
                },
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: FilledButton.icon(
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(_translate('Sign out?')),
                        content: Text(
                          _translate(
                            'You will be returned to the sign-in screen.',
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text(_translate('Cancel')),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(_translate('Sign out')),
                          ),
                        ],
                      ),
                    );
                    // Immediately guard after awaiting the dialog
                    if (!context.mounted) return;
                    if (ok == true) {
                      await AuthService.signOut(context);
                    }
                  },
                  icon: const Icon(Icons.logout_outlined),
                  label: Text(_translate('Sign out')),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Stack(
        children: [
          IndexedStack(index: _index, children: pages),
          // ...existing code...
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        showSelectedLabels: true,
        showUnselectedLabels: false,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home),
            label: _translate('Home'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.smart_toy_outlined),
            label: _translate('AI Assistant'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.menu_book_outlined),
            label: _translate('Knowledge'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.group),
            label: _translate('Community'),
          ),
        ],
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}
