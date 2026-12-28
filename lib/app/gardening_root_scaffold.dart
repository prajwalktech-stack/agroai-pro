// Gardening Root Scaffold with Three-Tier Translation System
// Uses UnifiedTranslationService: Google → Azure → Offline Fallback
// Supports: English, Hindi, Kannada, Telugu, Tamil (195+ phrases each)

import 'package:flutter/material.dart';
import 'app_routes.dart';
import 'auth_service.dart';
import '../features/home_gardening/home/home_gardening_dashboard.dart';
import '../features/home_gardening/my_garden/my_garden_screen_enhanced.dart';
import '../features/home_gardening/plant_doctor/plant_doctor_screen_enhanced.dart';
import '../features/home_gardening/community/garden_community_screen_enhanced.dart';
import '../services/translation/translation_mixin.dart';

// Global key for accessing drawer from child screens
final GlobalKey<ScaffoldState> gardeningScaffoldKey =
    GlobalKey<ScaffoldState>();

class GardeningRootScaffold extends StatefulWidget {
  const GardeningRootScaffold({super.key});

  @override
  State<GardeningRootScaffold> createState() => _GardeningRootScaffoldState();
}

class _GardeningRootScaffoldState extends State<GardeningRootScaffold>
    with TranslationMixin {
  int _index = 0;

  // Fallback translations for gardening scaffold
  static const Map<String, Map<String, String>> _fallbackTranslations = {
    'en': {
      'Home': 'Home',
      'My Garden': 'My Garden',
      'Plant Doctor': 'Plant Doctor',
      'Community': 'Community',
      'Exit Home Gardening?': 'Exit Home Gardening?',
      'Do you want to go back to the main menu?':
          'Do you want to go back to the main menu?',
      'Cancel': 'Cancel',
      'Exit': 'Exit',
      'Home Gardening': 'Home Gardening',
      'Grow Your Own Food': 'Grow Your Own Food',
      'All Features': 'All Features',
      'Profile': 'Profile',
      'Settings': 'Settings',
      'Privacy Center': 'Privacy Center',
      'About': 'About',
      'Sign out': 'Sign out',
      'Sign out?': 'Sign out?',
      'You will be returned to the sign-in screen.':
          'You will be returned to the sign-in screen.',
      'AgroAI Pro': 'AgroAI Pro',
      'Your personal home gardening assistant with AI-powered plant care guidance.':
          'Your personal home gardening assistant with AI-powered plant care guidance.',
    },
    'hi': {
      'Home': 'होम',
      'My Garden': 'मेरा बगीचा',
      'Plant Doctor': 'पौधों का डॉक्टर',
      'Community': 'समुदाय',
      'Exit Home Gardening?': 'होम गार्डनिंग से बाहर निकलें?',
      'Do you want to go back to the main menu?':
          'क्या आप मुख्य मेनू पर वापस जाना चाहते हैं?',
      'Cancel': 'रद्द करें',
      'Exit': 'बाहर निकलें',
      'Home Gardening': 'घरेलू बागवानी',
      'Grow Your Own Food': 'अपना खुद का भोजन उगाएं',
      'All Features': 'सभी सुविधाएं',
      'Profile': 'प्रोफाइल',
      'Settings': 'सेटिंग्स',
      'Privacy Center': 'गोपनीयता केंद्र',
      'About': 'के बारे में',
      'Sign out': 'साइन आउट',
      'Sign out?': 'साइन आउट करें?',
      'You will be returned to the sign-in screen.':
          'आपको साइन-इन स्क्रीन पर वापस भेज दिया जाएगा।',
      'AgroAI Pro': 'AgroAI Pro',
      'Your personal home gardening assistant with AI-powered plant care guidance.':
          'एआई-संचालित पौधों की देखभाल मार्गदर्शन के साथ आपका व्यक्तिगत घरेलू बागवानी सहायक।',
    },
    'kn': {
      'Home': 'ಹೋಮ್',
      'My Garden': 'ನನ್ನ ತೋಟ',
      'Plant Doctor': 'ಪ್ಲಾಂಟ್ ಡಾಕ್ಟರ್',
      'Community': 'ಸಮುದಾಯ',
      'Exit Home Gardening?': 'ಹೋಮ್ ಗಾರ್ಡನಿಂಗ್ ಬಿಟ್ಟು ಬಿಡುವುದು?',
      'Do you want to go back to the main menu?':
          'ನೀವು ಮುಖ್ಯ ಮೆನುಗೆ ಹಿಂದೆ ಹೋಗಲು ಇಚ್ಛಿಸುತ್ತೀರಾ?',
      'Cancel': 'ರದ್ದುಮಾಡಿ',
      'Exit': 'ಬಿಟ್ಟುಬಿಡಿ',
      'Home Gardening': 'ಮನೆ ತೋಟಗಾರಿಕೆ',
      'Grow Your Own Food': 'ನಿಮ್ಮ ಸ್ವಂತ ಆಹಾರವನ್ನು ಬೆಳೆಯಿರಿ',
      'All Features': 'ಎಲ್ಲಾ ವೈಶಿಷ್ಟ್ಯಗಳು',
      'Profile': 'ಪ್ರೋಫೈಲ್',
      'Settings': 'ಸೆಟ್ಟಿಂಗ್‌ಗಳು',
      'Privacy Center': 'ಗೌಪ್ಯತೆ ಕೇಂದ್ರ',
      'About': 'ಬಗ್ಗೆ',
      'Sign out': 'ಸೈನ್ ಔಟ್',
      'Sign out?': 'ಸೈನ್ ಔಟ್ ಮಾಡಬೇಕೆ?',
      'You will be returned to the sign-in screen.':
          'ನಿಮ್ಮನ್ನು ಸೈನ್-ಇನ್ ಪರದೆಗೆ ಹಿಂತಿರುಗಿಸಲಾಗುತ್ತದೆ.',
      'AgroAI Pro': 'AgroAI Pro',
      'Your personal home gardening assistant with AI-powered plant care guidance.':
          'ಎಆಯಿ-ಶಕ್ತಿಯುತ ಸ್ಪ್ಲಾಂಟ್ ಕೇರ್ ಮಾರ್ಗದರ್ಶನದೊಂದಿಗೆ ನಿಮ್ಮ ವ್ಯಕ್ತಿಗತ ಮನೆ ತೋಟಗಾರಿಕೆ ಸಹಾಯಕ.',
    },
    'te': {
      'Home': 'హోమ్',
      'My Garden': 'నా గార్డెన్',
      'Plant Doctor': 'ప్లాంట్ డాక్టర్',
      'Community': 'కమ్యూనిటీ',
      'Exit Home Gardening?': 'హోమ్ గార్డనింగ్ నుంచి నిష్క్రమించాలా?',
      'Do you want to go back to the main menu?':
          'మీరు మెయిన్ మెనుకు తిరిగి వెళ్ళాలనుకుంటున్నారా?',
      'Cancel': 'రద్దు చేయండి',
      'Exit': 'నిష్క్రమించండి',
      'Home Gardening': 'ఇంటి తోటపని',
      'Grow Your Own Food': 'మీ స్వంత ఆహారం పెంచండి',
      'All Features': 'అన్ని వైశిష్ట్యాలు',
      'Profile': 'ప్రొఫైల్',
      'Settings': 'సెట్టింగ్స్',
      'Privacy Center': 'గోప్యత కేంద్రం',
      'About': 'గురించి',
      'Sign out': 'సైన్ అవుట్',
      'Sign out?': 'సైన్ అవుట్ చేయాలా?',
      'You will be returned to the sign-in screen.':
          'మీరు సైన్-ఇన్ స్క్రీన్‌కు తిరిగి వెళ్తారు.',
      'AgroAI Pro': 'AgroAI Pro',
      'Your personal home gardening assistant with AI-powered plant care guidance.':
          'ఏఆఈ-శక్తి ప్లాంట్ కేర్ మార్గదర్శకంతో మీ వ్యక్తిగత ఇంటి తోటపని సహాయకుడు.',
    },
    'ta': {
      'Home': 'ஹோம்',
      'My Garden': 'என் தோட்டம்',
      'Plant Doctor': 'இலை மருத்துவர்',
      'Community': 'சமுதாயம்',
      'Exit Home Gardening?': 'வீட்டு தோட்டக்கலையிலிருந்து வெளியேறவா?',
      'Do you want to go back to the main menu?':
          'நீங்கள் முக்கிய பட்டியலுக்கு திரும்ப செல்ல விரும்புகிறீர்களா?',
      'Cancel': 'ரத்து செய்யவும்',
      'Exit': 'வெளியேறுக',
      'Home Gardening': 'வீட்டு தோட்டக்கலை',
      'Grow Your Own Food': 'உங்கள் சொந்த உணவை வளர்க்கவும்',
      'All Features': 'அனைத்து அம்சங்களும்',
      'Profile': 'சுயவிவரம்',
      'Settings': 'அமைப்புகள்',
      'Privacy Center': 'தனியுரிமை மையம்',
      'About': 'பற்றி',
      'Sign out': 'வெளியேறு',
      'Sign out?': 'வெளியேறவா?',
      'You will be returned to the sign-in screen.':
          'நீங்கள் உள்நுழைவு திரைக்குத் திருப்பி அனுப்பப்படுவீர்கள்.',
      'AgroAI Pro': 'AgroAI Pro',
      'Your personal home gardening assistant with AI-powered plant care guidance.':
          'எயை-சக்தி இலை பராமரிப்பு வழிகாட்டுதல் உடன் உங்கள் தனிப்பட்ட வீட்டு தோட்டக்கலை உதவியாளர்.',
    },
  };

  String _translate(String text) {
    // Use local fallback translations for instant UI display
    // The three-tier translation system (Google → Azure → Fallback) is used
    // via TranslationMixin for dynamic content throughout the app
    final locale = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    return _fallbackTranslations[locale]?[text] ?? text;
  }

  @override
  void initState() {
    super.initState();
    // Preload translations after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _preloadTranslations();
    });
  }

  Future<void> _preloadTranslations() async {
    // Three-Tier Translation System Preloading
    // All gardening scaffold translations are loaded through the priority chain:
    // 1️⃣ Google Cloud Translation (Primary - Premium quality)
    // 2️⃣ Azure Translator (Secondary - Free tier 2M chars/month)
    // 3️⃣ Static Offline Fallback (Tertiary - 195+ phrases per language)
    //
    // TranslationMixin automatically uses UnifiedTranslationService
    await preloadTranslations([
      // Navigation labels
      'Home',
      'My Garden',
      'Plant Doctor',
      'Community',

      // Exit confirmation
      'Exit Home Gardening?',
      'Do you want to go back to the main menu?',
      'Cancel',
      'Exit',

      // Drawer header
      'Home Gardening',
      'Grow Your Own Food',

      // Drawer menu items
      'All Features',
      'Profile',
      'Settings',
      'Settings coming soon!',
      'About',
      'Sign out',
      'Sign out?',
      'You will be returned to the sign-in screen.',

      // About dialog
      'AgroAI Pro',
      'Your personal home gardening assistant with AI-powered plant care guidance.',

      // Additional common phrases for gardening
      'Garden',
      'Plants',
      'Care',
      'Guide',
      'Tips',
      'Help',
      'Support',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const HomeGardeningDashboard(),
      const MyGardenScreenEnhanced(),
      const PlantDoctorScreenEnhanced(),
      const GardenCommunityScreenEnhanced(),
    ];

    return PopScope(
      canPop: false, // Prevent default back button behavior
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        // If not on home tab, navigate to home tab
        if (_index != 0) {
          setState(() => _index = 0);
        } else {
          // If already on home tab, show exit confirmation
          _showExitConfirmation(context);
        }
      },
      child: Scaffold(
        key: gardeningScaffoldKey,
        drawer: _buildDrawer(context),
        body: IndexedStack(index: _index, children: pages),
        bottomNavigationBar: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: _index,
          onTap: (i) => setState(() => _index = i),
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.home),
              label: _translate('Home'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.grass),
              label: _translate('My Garden'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.camera_alt_outlined),
              label: _translate('Plant Doctor'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.forum_outlined),
              label: _translate('Community'),
            ),
          ],
        ),
      ),
    );
  }

  void _showExitConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_translate('Exit Home Gardening?')),
        content: Text(_translate('Do you want to go back to the main menu?')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_translate('Cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back to previous screen
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
            ),
            child: Text(_translate('Exit')),
          ),
        ],
      ),
    );
  }

  Future<void> _showSignOutConfirmation(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_translate('Sign out?')),
        content: Text(
          _translate('You will be returned to the sign-in screen.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_translate('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_translate('Sign out')),
          ),
        ],
      ),
    );

    if (!context.mounted || confirmed != true) return;
    await AuthService.signOut(context);
  }

  Widget _buildDrawer(BuildContext context) {
    final theme = Theme.of(context);

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [const Color(0xFF2E7D32), const Color(0xFF66BB6A)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Icon(Icons.eco, size: 48, color: Colors.white),
                const SizedBox(height: 8),
                Text(
                  _translate('Home Gardening'),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _translate('Grow Your Own Food'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_outlined),
            title: Text(_translate('Home')),
            onTap: () {
              Navigator.pop(context);
              setState(() => _index = 0);
            },
          ),
          ListTile(
            leading: const Icon(Icons.grass),
            title: Text(_translate('My Garden')),
            onTap: () {
              Navigator.pop(context);
              setState(() => _index = 1);
            },
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: Text(_translate('Plant Doctor')),
            onTap: () {
              Navigator.pop(context);
              setState(() => _index = 2);
            },
          ),
          ListTile(
            leading: const Icon(Icons.forum_outlined),
            title: Text(_translate('Community')),
            onTap: () {
              Navigator.pop(context);
              setState(() => _index = 3);
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.apps),
            title: Text(_translate('All Features')),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/gardening-features-hub');
            },
          ),
          ListTile(
            leading: const Icon(Icons.person_outlined),
            title: Text(_translate('Profile')),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, AppRoutes.gardeningProfile);
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: Text(_translate('Settings')),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, AppRoutes.settings);
            },
          ),
          ListTile(
            leading: const Icon(Icons.shield_outlined),
            title: Text(_translate('Privacy Center')),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, AppRoutes.privacyCenter);
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outlined),
            title: Text(_translate('About')),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, AppRoutes.about);
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout_outlined),
            title: Text(_translate('Sign out')),
            onTap: () {
              Navigator.pop(context);
              _showSignOutConfirmation(context);
            },
          ),
        ],
      ),
    );
  }
}
