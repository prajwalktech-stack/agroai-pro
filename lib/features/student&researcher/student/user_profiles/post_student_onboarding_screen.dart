// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/app/app_routes.dart';
import '/services/translation/translation_mixin.dart';

class PostStudentOnboardingScreen extends StatefulWidget {
  const PostStudentOnboardingScreen({super.key});

  @override
  State<PostStudentOnboardingScreen> createState() =>
      _PostStudentOnboardingScreenState();
}

class _PostStudentOnboardingScreenState
    extends State<PostStudentOnboardingScreen>
    with TranslationMixin {
  final _controller = PageController();
  int _index = 0;
  bool _translationsPreloaded = false;

  @override
  void initState() {
    super.initState();
    // Note: Don't call _preloadPostStudentOnboardingTranslations() here
    // because it accesses Localizations.maybeLocaleOf(context) which
    // requires inherited widgets to be available (not ready in initState)
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Preload translations here where context is fully available
    if (!_translationsPreloaded) {
      _translationsPreloaded = true;
      _preloadPostStudentOnboardingTranslations();
    }
  }

  /// Preload all translations for post student onboarding screen
  /// Three-tier system: Google Translation API → Azure Translation API → Offline Static Translations
  void _preloadPostStudentOnboardingTranslations() {
    // Navigation buttons
    tr('Skip');
    tr('Next');
    tr('Finish');
    tr('Continue');
    tr('Done');
    tr('Back');
    tr('Close');

    // Slide 1: AI Learning Assistant
    tr('AI Learning Assistant');
    tr(
      'Get personalized study help and instant answers to agriculture questions.',
    );
    tr('Personalized study help');
    tr('Instant answers');
    tr('Agriculture questions');
    tr('AI-powered learning');
    tr('Smart assistance');

    // Slide 2: Plant Encyclopedia
    tr('Plant Encyclopedia');
    tr(
      'Explore comprehensive plant knowledge database and scientific information.',
    );
    tr('Comprehensive database');
    tr('Plant knowledge');
    tr('Scientific information');
    tr('Botanical data');
    tr('Plant information');

    // Slide 3: Expert Q&A Platform
    tr('Expert Q&A Platform');
    tr('Connect with agricultural experts and get professional guidance.');
    tr('Agricultural experts');
    tr('Professional guidance');
    tr('Expert advice');
    tr('Community support');
    tr('Connect with experts');

    // Slide 4: Research Tools & Resources
    tr('Research Tools & Resources');
    tr('Access research papers, case studies, and agricultural datasets.');
    tr('Research papers');
    tr('Case studies');
    tr('Agricultural datasets');
    tr('Research resources');
    tr('Academic papers');
    tr('Data analysis');

    // Slide 5: Interactive Quizzes
    tr('Interactive Quizzes');
    tr(
      'Test your knowledge with AI-generated quizzes and track your progress.',
    );
    tr('Test your knowledge');
    tr('AI-generated quizzes');
    tr('Track your progress');
    tr('Knowledge assessment');
    tr('Learning progress');

    // Slide 6: Location Access
    tr('Access to device location');
    tr(
      "To provide you with localized content, AgroAI Pro needs access to your device's location.",
    );
    tr(
      "To provide you with localized content, we may need your device's location.",
    );
    tr('Location permission');
    tr('Localized content');
    tr('Enable location');
    tr('Location services');
    tr('GPS access');

    // General onboarding terms
    tr('Welcome');
    tr('Get Started');
    tr('Learn More');
    tr('Features');
    tr('Benefits');
    tr('Student Portal');
    tr('Researcher Portal');
    tr('Academic Resources');

    // Feature descriptions
    tr('AI Assistant');
    tr('Encyclopedia');
    tr('Expert Platform');
    tr('Research Tools');
    tr('Quiz System');
    tr('Location');

    // Additional context
    tr('Slide');
    tr('of');
    tr('Step');
    tr('Page');
    tr('Screen');

    // Permission messages
    tr('Permission required');
    tr('Location access needed');
    tr('Enable location services');
    tr('Location disabled');
    tr('Please enable location');
    tr('Open settings');
    tr('Grant permission');
    tr('Allow access');

    // Student-specific terms
    tr('Student');
    tr('Researcher');
    tr('Learning');
    tr('Education');
    tr('Study');
    tr('Knowledge');
    tr('Progress');
    tr('Achievement');
    tr('Course');
    tr('Tutorial');

    // Features and benefits
    tr('Personalized');
    tr('Instant');
    tr('Comprehensive');
    tr('Professional');
    tr('Interactive');
    tr('AI-powered');
    tr('Smart');
    tr('Advanced');
    tr('Expert');
    tr('Scientific');

    // Action phrases
    tr('Explore');
    tr('Connect');
    tr('Access');
    tr('Test');
    tr('Track');
    tr('Learn');
    tr('Discover');
    tr('Start');
    tr('Begin');
    tr('Try');

    // Content types
    tr('Questions');
    tr('Answers');
    tr('Information');
    tr('Database');
    tr('Guidance');
    tr('Papers');
    tr('Studies');
    tr('Datasets');
    tr('Quizzes');
    tr('Content');

    // Navigation and progress
    tr('Previous');
    tr('Skip this');
    tr('Skip all');
    tr('Complete');
    tr('Finish setup');
    tr('Start using');
    tr('Go to home');
    tr('Enter app');

    // Status messages
    tr('Loading...');
    tr('Please wait');
    tr('Processing');
    tr('Setting up');
    tr('Initializing');
    tr('Ready');
    tr('Complete');

    // Error messages
    tr('Error');
    tr('Failed');
    tr('Try again');
    tr('Retry');
    tr('Cancel');
    tr('Dismiss');

    // Success messages
    tr('Success');
    tr('Done!');
    tr('Setup complete');
    tr('Ready to start');
    tr('All set');
    tr('Welcome!');

    debugPrint('✅ Post Student Onboarding Screen: All translations preloaded');
  }

  // Fallback translations for post student onboarding screen
  static final Map<String, Map<String, String>> _fallbackTranslations = {
    'en': {
      'Skip': 'Skip',
      'Next': 'Next',
      'Finish': 'Finish',
      'AI Learning Assistant': 'AI Learning Assistant',
      'Get personalized study help and instant answers to agriculture questions.':
          'Get personalized study help and instant answers to agriculture questions.',
      'Plant Encyclopedia': 'Plant Encyclopedia',
      'Explore comprehensive plant knowledge database and scientific information.':
          'Explore comprehensive plant knowledge database and scientific information.',
      'Expert Q&A Platform': 'Expert Q&A Platform',
      'Connect with agricultural experts and get professional guidance.':
          'Connect with agricultural experts and get professional guidance.',
      'Research Tools & Resources': 'Research Tools & Resources',
      'Access research papers, case studies, and agricultural datasets.':
          'Access research papers, case studies, and agricultural datasets.',
      'Interactive Quizzes': 'Interactive Quizzes',
      'Test your knowledge with AI-generated quizzes and track your progress.':
          'Test your knowledge with AI-generated quizzes and track your progress.',
      'Access to device location': 'Access to device location',
      "To provide you with localized content, AgroAI Pro needs access to your device's location.":
          "To provide you with localized content, AgroAI Pro needs access to your device's location.",
      "To provide you with localized content, we may need your device's location.":
          "To provide you with localized content, we may need your device's location.",
    },
    'hi': {
      'Skip': 'छोड़ें',
      'Next': 'अगला',
      'Finish': 'समाप्त',
      'AI Learning Assistant': 'AI शिक्षण सहायक',
      'Get personalized study help and instant answers to agriculture questions.':
          'कृषि प्रश्नों के लिए व्यक्तिगत अध्ययन सहायता और तत्काल उत्तर प्राप्त करें।',
      'Plant Encyclopedia': 'पौधों का विश्वकोश',
      'Explore comprehensive plant knowledge database and scientific information.':
          'व्यापक पादप ज्ञान डेटाबेस और वैज्ञानिक जानकारी देखें।',
      'Expert Q&A Platform': 'विशेषज्ञ प्रश्नोत्तर मंच',
      'Connect with agricultural experts and get professional guidance.':
          'कृषि विशेषज्ञों से जुड़ें और पेशेवर मार्गदर्शन प्राप्त करें।',
      'Research Tools & Resources': 'अनुसंधान उपकरण और संसाधन',
      'Access research papers, case studies, and agricultural datasets.':
          'अनुसंधान पत्र, केस स्टडी और कृषि डेटासेट तक पहुंचें।',
      'Interactive Quizzes': 'इंटरैक्टिव क्विज़',
      'Test your knowledge with AI-generated quizzes and track your progress.':
          'AI-जनित क्विज़ के साथ अपने ज्ञान का परीक्षण करें और अपनी प्रगति ट्रैक करें।',
      'Access to device location': 'डिवाइस स्थान एक्सेस',
      "To provide you with localized content, AgroAI Pro needs access to your device's location.":
          "आपको स्थानीय सामग्री प्रदान करने के लिए, AgroAI Pro को आपके डिवाइस के स्थान की आवश्यकता है।",
      "To provide you with localized content, we may need your device's location.":
          "आपको स्थानीय सामग्री प्रदान करने के लिए, हमें आपके डिवाइस के स्थान की आवश्यकता हो सकती है।",
    },
    'kn': {
      'Skip': 'ಬಿಟ್ಟುಬಿಡಿ',
      'Next': 'ಮುಂದೆ',
      'Finish': 'ಮುಗಿಸಿ',
      'AI Learning Assistant': 'AI ಕಲಿಕಾ ಸಹಾಯಕ',
      'Get personalized study help and instant answers to agriculture questions.':
          'ಕೃಷಿ ಪ್ರಶ್ನೆಗಳಿಗೆ ವೈಯಕ್ತಿಕ ಅಧ್ಯಯನ ಸಹಾಯ ಮತ್ತು ತ್ವರಿತ ಉತ್ತರಗಳನ್ನು ಪಡೆಯಿರಿ.',
      'Plant Encyclopedia': 'ಸಸ್ಯ ವಿಶ್ವಕೋಶ',
      'Explore comprehensive plant knowledge database and scientific information.':
          'ಸಮಗ್ರ ಸಸ್ಯ ಜ್ಞಾನ ಡೇಟಾಬೇಸ್ ಮತ್ತು ವೈಜ್ಞಾನಿಕ ಮಾಹಿತಿಯನ್ನು ಅನ್ವೇಷಿಸಿ.',
      'Expert Q&A Platform': 'ತಜ್ಞರ ಪ್ರಶ್ನೋತ್ತರ ವೇದಿಕೆ',
      'Connect with agricultural experts and get professional guidance.':
          'ಕೃಷಿ ತಜ್ಞರೊಂದಿಗೆ ಸಂಪರ್ಕ ಸಾಧಿಸಿ ಮತ್ತು ವೃತ್ತಿಪರ ಮಾರ್ಗದರ್ಶನ ಪಡೆಯಿರಿ.',
      'Research Tools & Resources': 'ಸಂಶೋಧನಾ ಸಾಧನಗಳು ಮತ್ತು ಸಂಪನ್ಮೂಲಗಳು',
      'Access research papers, case studies, and agricultural datasets.':
          'ಸಂಶೋಧನಾ ಪತ್ರಿಕೆಗಳು, ಕೇಸ್ ಸ್ಟಡಿಗಳು ಮತ್ತು ಕೃಷಿ ಡೇಟಾಸೆಟ್‌ಗಳನ್ನು ಪ್ರವೇಶಿಸಿ.',
      'Interactive Quizzes': 'ಸಂವಾದಾತ್ಮಕ ಪ್ರಶ್ನೋತ್ತರಿಗಳು',
      'Test your knowledge with AI-generated quizzes and track your progress.':
          'AI-ರಚಿತ ಕ್ವಿಜ್‌ಗಳೊಂದಿಗೆ ನಿಮ್ಮ ಜ್ಞಾನವನ್ನು ಪರೀಕ್ಷಿಸಿ ಮತ್ತು ನಿಮ್ಮ ಪ್ರಗತಿಯನ್ನು ಟ್ರ್ಯಾಕ್ ಮಾಡಿ.',
      'Access to device location': 'ಸಾಧನ ಸ್ಥಳ ಪ್ರವೇಶ',
      "To provide you with localized content, AgroAI Pro needs access to your device's location.":
          "ನಿಮಗೆ ಸ್ಥಳೀಯ ವಿಷಯವನ್ನು ಒದಗಿಸಲು, AgroAI Pro ಗೆ ನಿಮ್ಮ ಸಾಧನದ ಸ್ಥಳ ಪ್ರವೇಶ ಅಗತ್ಯವಿದೆ.",
      "To provide you with localized content, we may need your device's location.":
          "ನಿಮಗೆ ಸ್ಥಳೀಯ ವಿಷಯವನ್ನು ಒದಗಿಸಲು, ನಮಗೆ ನಿಮ್ಮ ಸಾಧನದ ಸ್ಥಳ ಅಗತ್ಯವಿರಬಹುದು.",
    },
    'te': {
      'Skip': 'దాటవేయండి',
      'Next': 'తర్వాత',
      'Finish': 'ముగించు',
      'AI Learning Assistant': 'AI అభ్యాస సహాయకుడు',
      'Get personalized study help and instant answers to agriculture questions.':
          'వ్యవసాయ ప్రశ్నలకు వ్యక్తిగత అధ్యయన సహాయం మరియు తక్షణ సమాధానాలు పొందండి.',
      'Plant Encyclopedia': 'మొక్కల విజ్ఞాన సర్వస్వం',
      'Explore comprehensive plant knowledge database and scientific information.':
          'సమగ్ర మొక్కల జ్ఞాన డేటాబేస్ మరియు శాస్త్రీయ సమాచారాన్ని అన్వేషించండి.',
      'Expert Q&A Platform': 'నిపుణుల ప్రశ్నోత్తర వేదిక',
      'Connect with agricultural experts and get professional guidance.':
          'వ్యవసాయ నిపుణులతో కనెక్ట్ అవ్వండి మరియు వృత్తిపరమైన మార్గదర్శకత్వం పొందండి.',
      'Research Tools & Resources': 'పరిశోధన సాధనాలు & వనరులు',
      'Access research papers, case studies, and agricultural datasets.':
          'పరిశోధన పత్రాలు, కేస్ స్టడీస్ మరియు వ్యవసాయ డేటాసెట్లను యాక్సెస్ చేయండి.',
      'Interactive Quizzes': 'ఇంటరాక్టివ్ క్విజ్‌లు',
      'Test your knowledge with AI-generated quizzes and track your progress.':
          'AI-రూపొందించిన క్విజ్‌లతో మీ జ్ఞానాన్ని పరీక్షించండి మరియు మీ పురోగతిని ట్రాక్ చేయండి.',
      'Access to device location': 'పరికర స్థానం యాక్సెస్',
      "To provide you with localized content, AgroAI Pro needs access to your device's location.":
          "మీకు స్థానిక కంటెంట్ అందించడానికి, AgroAI Pro కు మీ పరికరం స్థానం యాక్సెస్ అవసరం.",
      "To provide you with localized content, we may need your device's location.":
          "మీకు స్థానిక కంటెంట్ అందించడానికి, మాకు మీ పరికరం స్థానం అవసరం కావచ్చు.",
    },
    'ta': {
      'Skip': 'தவிர்',
      'Next': 'அடுத்து',
      'Finish': 'முடி',
      'AI Learning Assistant': 'AI கற்றல் உதவியாளர்',
      'Get personalized study help and instant answers to agriculture questions.':
          'விவசாய கேள்விகளுக்கு தனிப்பயனாக்கப்பட்ட கற்றல் உதவி மற்றும் உடனடி பதில்களைப் பெறுங்கள்.',
      'Plant Encyclopedia': 'தாவர கலைக்களஞ்சியம்',
      'Explore comprehensive plant knowledge database and scientific information.':
          'விரிவான தாவர அறிவு தரவுத்தளம் மற்றும் அறிவியல் தகவல்களை ஆராயுங்கள்.',
      'Expert Q&A Platform': 'நிபுணர் கேள்வி-பதில் தளம்',
      'Connect with agricultural experts and get professional guidance.':
          'விவசாய நிபுணர்களுடன் இணைந்து தொழில்முறை வழிகாட்டுதலைப் பெறுங்கள்.',
      'Research Tools & Resources': 'ஆராய்ச்சி கருவிகள் & வளங்கள்',
      'Access research papers, case studies, and agricultural datasets.':
          'ஆராய்ச்சி ஆவணங்கள், வழக்கு ஆய்வுகள் மற்றும் விவசாய தரவுத்தொகுப்புகளை அணுகவும்.',
      'Interactive Quizzes': 'ஊடாடும் வினாடி வினாக்கள்',
      'Test your knowledge with AI-generated quizzes and track your progress.':
          'AI உருவாக்கிய வினாடி வினாக்களுடன் உங்கள் அறிவை சோதித்து உங்கள் முன்னேற்றத்தை கண்காணிக்கவும்.',
      'Access to device location': 'சாதன இருப்பிட அணுகல்',
      "To provide you with localized content, AgroAI Pro needs access to your device's location.":
          "உங்களுக்கு உள்ளூர் உள்ளடக்கத்தை வழங்க, AgroAI Pro க்கு உங்கள் சாதனத்தின் இருப்பிட அணுகல் தேவை.",
      "To provide you with localized content, we may need your device's location.":
          "உங்களுக்கு உள்ளூர் உள்ளடக்கத்தை வழங்க, எங்களுக்கு உங்கள் சாதனத்தின் இருப்பிடம் தேவைப்படலாம்.",
    },
  };

  @override
  String tr(String text) {
    final locale = Localizations.maybeLocaleOf(context);
    final lang = locale?.languageCode ?? 'en';
    final fallback = _fallbackTranslations[lang]?[text];
    final apiTranslation = super.tr(text);
    if (apiTranslation != text) return apiTranslation;
    return fallback ?? text;
  }

  late final List<_Slide> _slides = [
    const _Slide(
      title: 'AI Learning Assistant',
      subtitle:
          'Get personalized study help and instant answers to agriculture questions.',
      assetPath: 'assets/images/onboarding_student_ai.png',
      icon: Icons.psychology_outlined,
    ),
    const _Slide(
      title: 'Plant Encyclopedia',
      subtitle:
          'Explore comprehensive plant knowledge database and scientific information.',
      assetPath: 'assets/images/onboarding_student_encyclopedia.png',
      icon: Icons.menu_book_outlined,
    ),
    const _Slide(
      title: 'Expert Q&A Platform',
      subtitle:
          'Connect with agricultural experts and get professional guidance.',
      assetPath: 'assets/images/onboarding_student_experts.png',
      icon: Icons.question_answer_outlined,
    ),
    const _Slide(
      title: 'Research Tools & Resources',
      subtitle:
          'Access research papers, case studies, and agricultural datasets.',
      assetPath: 'assets/images/onboarding_student_research.png',
      icon: Icons.science_outlined,
    ),
    const _Slide(
      title: 'Interactive Quizzes',
      subtitle:
          'Test your knowledge with AI-generated quizzes and track your progress.',
      assetPath: 'assets/images/onboarding_student_quiz.png',
      icon: Icons.quiz_outlined,
    ),
    const _Slide.location(
      subtitle:
          "To provide you with localized content, AgroAI Pro needs access to your device's location.",
      assetPath: 'assets/images/onboarding_location.png',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleNext() async {
    if (_index < _slides.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    } else {
      await _requestLocation();
      await _markSeen();
      _goHome();
    }
  }

  void _skip() {
    // Skip onboarding and go to home directly
    _markSeen().whenComplete(_goHome);
  }

  void _goHome() {
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRoutes.studentHome, (r) => false);
  }

  Future<void> _requestLocation() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        await Geolocator.openLocationSettings();
      }
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      // If deniedForever, we won't block navigation; users can enable later
    } catch (_) {
      // Best-effort; ignore errors
    }
  }

  Future<void> _markSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(PostStudentOnboardingPrefs.seenKey, true);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (i) => setState(() => _index = i),
                itemCount: _slides.length,
                itemBuilder: (context, i) => _OnboardSlide(slide: _slides[i]),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < _slides.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 10,
                    ),
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _index ? cs.primary : cs.outlineVariant,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  TextButton(onPressed: _skip, child: Text(tr('Skip'))),
                  const Spacer(),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: _handleNext,
                      child: Text(
                        _index == _slides.length - 1
                            ? tr('Finish')
                            : tr('Next'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Slide {
  final String title;
  final String? subtitle;
  final String? assetPath;
  final IconData? icon;
  final bool isLocation;

  const _Slide({
    required this.title,
    this.subtitle,
    this.assetPath,
    required this.icon,
  }) : isLocation = false;
  const _Slide.location({this.subtitle, this.assetPath})
    : title = 'Access to device location',
      icon = Icons.location_on_outlined,
      isLocation = true;
}

class _OnboardSlide extends StatefulWidget {
  final _Slide slide;
  const _OnboardSlide({required this.slide});

  @override
  State<_OnboardSlide> createState() => _OnboardSlideState();
}

class _OnboardSlideState extends State<_OnboardSlide> with TranslationMixin {
  @override
  String tr(String text) {
    final locale = Localizations.maybeLocaleOf(context);
    final lang = locale?.languageCode ?? 'en';
    final fallback =
        _PostStudentOnboardingScreenState._fallbackTranslations[lang]?[text];
    final apiTranslation = super.tr(text);
    if (apiTranslation != text) return apiTranslation;
    return fallback ?? text;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),
          _AssetOrIcon(
            assetPath: widget.slide.assetPath,
            fallbackIcon: widget.slide.icon ?? Icons.image_outlined,
          ),
          const SizedBox(height: 24),
          Text(
            tr(widget.slide.title),
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          if (widget.slide.subtitle != null &&
              widget.slide.subtitle!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Text(
                tr(widget.slide.subtitle!),
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ),
          ],
          if (widget.slide.isLocation &&
              (widget.slide.subtitle == null ||
                  widget.slide.subtitle!.isEmpty)) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Text(
                tr(
                  "To provide you with localized content, we may need your device's location.",
                ),
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ),
          ],
          const Spacer(flex: 2),
        ],
      ),
    );
  }
}

class _AssetOrIcon extends StatelessWidget {
  final String? assetPath;
  final IconData fallbackIcon;
  const _AssetOrIcon({required this.assetPath, required this.fallbackIcon});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget circle(Widget child) {
      return Container(
        width: 220,
        height: 220,
        decoration: BoxDecoration(
          color: cs.primaryContainer,
          shape: BoxShape.circle,
        ),
        child: Center(child: child),
      );
    }

    final path = assetPath;
    if (path == null || path.isEmpty) {
      return circle(
        Icon(fallbackIcon, size: 120, color: cs.onPrimaryContainer),
      );
    }

    return circle(
      Image.asset(
        path,
        width: 180,
        height: 180,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) =>
            Icon(fallbackIcon, size: 120, color: cs.onPrimaryContainer),
      ),
    );
  }
}

class PostStudentOnboardingPrefs {
  static const seenKey = 'onboarding.postStudent.seen';
}
