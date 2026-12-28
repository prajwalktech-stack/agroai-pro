import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/app/app_routes.dart';
import '/services/translation/translation_mixin.dart';

class PostGardeningOnboardingScreen extends StatefulWidget {
  const PostGardeningOnboardingScreen({super.key});

  @override
  State<PostGardeningOnboardingScreen> createState() =>
      _PostGardeningOnboardingScreenState();
}

class _PostGardeningOnboardingScreenState
    extends State<PostGardeningOnboardingScreen>
    with TranslationMixin {
  final _controller = PageController();
  int _index = 0;

  // Fallback translations for post gardening onboarding screen
  static final Map<String, Map<String, String>> _fallbackTranslations = {
    'en': {
      'Skip': 'Skip',
      'Next': 'Next',
      'Finish': 'Finish',
      'Plant Doctor AI': 'Plant Doctor AI',
      'Diagnose plant diseases with photo analysis and get treatment advice.':
          'Diagnose plant diseases with photo analysis and get treatment advice.',
      'Smart Garden Planner': 'Smart Garden Planner',
      'Plan your garden layout, track planting schedules, and set reminders.':
          'Plan your garden layout, track planting schedules, and set reminders.',
      'Growing Guides': 'Growing Guides',
      'Step-by-step guides for growing vegetables, herbs, and flowers.':
          'Step-by-step guides for growing vegetables, herbs, and flowers.',
      'Watering Calculator': 'Watering Calculator',
      'Get personalized watering schedules based on your plants and weather.':
          'Get personalized watering schedules based on your plants and weather.',
      'Garden-to-Kitchen Recipes': 'Garden-to-Kitchen Recipes',
      'Discover delicious recipes using your home-grown produce.':
          'Discover delicious recipes using your home-grown produce.',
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
      'Plant Doctor AI': 'प्लांट डॉक्टर AI',
      'Diagnose plant diseases with photo analysis and get treatment advice.':
          'फोटो विश्लेषण से पौधों की बीमारियों का निदान करें और उपचार सलाह प्राप्त करें।',
      'Smart Garden Planner': 'स्मार्ट गार्डन प्लानर',
      'Plan your garden layout, track planting schedules, and set reminders.':
          'अपने बगीचे का लेआउट प्लान करें, रोपण कार्यक्रम ट्रैक करें और रिमाइंडर सेट करें।',
      'Growing Guides': 'बढ़ती गाइड',
      'Step-by-step guides for growing vegetables, herbs, and flowers.':
          'सब्जियां, जड़ी-बूटियां और फूल उगाने के लिए चरण-दर-चरण गाइड।',
      'Watering Calculator': 'पानी कैलकुलेटर',
      'Get personalized watering schedules based on your plants and weather.':
          'अपने पौधों और मौसम के आधार पर व्यक्तिगत पानी देने का कार्यक्रम प्राप्त करें।',
      'Garden-to-Kitchen Recipes': 'बगीचे से रसोई रेसिपी',
      'Discover delicious recipes using your home-grown produce.':
          'अपने घर में उगाए गए उत्पादों का उपयोग करके स्वादिष्ट व्यंजन खोजें।',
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
      'Plant Doctor AI': 'ಪ್ಲಾಂಟ್ ಡಾಕ್ಟರ್ AI',
      'Diagnose plant diseases with photo analysis and get treatment advice.':
          'ಫೋಟೋ ವಿಶ್ಲೇಷಣೆಯೊಂದಿಗೆ ಸಸ್ಯ ರೋಗಗಳನ್ನು ನಿರ್ಣಯಿಸಿ ಮತ್ತು ಚಿಕಿತ್ಸೆ ಸಲಹೆ ಪಡೆಯಿರಿ.',
      'Smart Garden Planner': 'ಸ್ಮಾರ್ಟ್ ಗಾರ್ಡನ್ ಪ್ಲಾನರ್',
      'Plan your garden layout, track planting schedules, and set reminders.':
          'ನಿಮ್ಮ ತೋಟದ ವಿನ್ಯಾಸವನ್ನು ಯೋಜಿಸಿ, ನೆಡುವ ವೇಳಾಪಟ್ಟಿಯನ್ನು ಟ್ರ್ಯಾಕ್ ಮಾಡಿ ಮತ್ತು ಜ್ಞಾಪನೆಗಳನ್ನು ಹೊಂದಿಸಿ.',
      'Growing Guides': 'ಬೆಳೆಯುವ ಮಾರ್ಗದರ್ಶಿಗಳು',
      'Step-by-step guides for growing vegetables, herbs, and flowers.':
          'ತರಕಾರಿಗಳು, ಗಿಡಮೂಲಿಕೆಗಳು ಮತ್ತು ಹೂವುಗಳನ್ನು ಬೆಳೆಸಲು ಹಂತ-ಹಂತದ ಮಾರ್ಗದರ್ಶಿಗಳು.',
      'Watering Calculator': 'ನೀರಾವರಿ ಕ್ಯಾಲ್ಕುಲೇಟರ್',
      'Get personalized watering schedules based on your plants and weather.':
          'ನಿಮ್ಮ ಸಸ್ಯಗಳು ಮತ್ತು ಹವಾಮಾನದ ಆಧಾರದ ಮೇಲೆ ವೈಯಕ್ತಿಕ ನೀರಾವರಿ ವೇಳಾಪಟ್ಟಿಗಳನ್ನು ಪಡೆಯಿರಿ.',
      'Garden-to-Kitchen Recipes': 'ತೋಟದಿಂದ ಅಡುಗೆಮನೆ ಪಾಕವಿಧಾನಗಳು',
      'Discover delicious recipes using your home-grown produce.':
          'ನಿಮ್ಮ ಮನೆಯಲ್ಲಿ ಬೆಳೆದ ಉತ್ಪನ್ನಗಳನ್ನು ಬಳಸಿ ರುಚಿಕರವಾದ ಪಾಕವಿಧಾನಗಳನ್ನು ಕಂಡುಹಿಡಿಯಿರಿ.',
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
      'Plant Doctor AI': 'ప్లాంట్ డాక్టర్ AI',
      'Diagnose plant diseases with photo analysis and get treatment advice.':
          'ఫోటో విశ్లేషణతో మొక్కల వ్యాధులను నిర్ధారించి చికిత్స సలహా పొందండి.',
      'Smart Garden Planner': 'స్మార్ట్ గార్డెన్ ప్లానర్',
      'Plan your garden layout, track planting schedules, and set reminders.':
          'మీ తోట లేఅవుట్‌ను ప్లాన్ చేయండి, నాటడం షెడ్యూల్‌లను ట్రాక్ చేయండి మరియు రిమైండర్‌లు సెట్ చేయండి.',
      'Growing Guides': 'పెంపకం గైడ్లు',
      'Step-by-step guides for growing vegetables, herbs, and flowers.':
          'కూరగాయలు, మూలికలు మరియు పువ్వులు పెంచడానికి దశల వారీ మార్గదర్శకాలు.',
      'Watering Calculator': 'నీటిపారుదల కాలిక్యులేటర్',
      'Get personalized watering schedules based on your plants and weather.':
          'మీ మొక్కలు మరియు వాతావరణం ఆధారంగా వ్యక్తిగత నీటిపారుదల షెడ్యూల్‌లను పొందండి.',
      'Garden-to-Kitchen Recipes': 'తోట నుండి వంటగది వంటకాలు',
      'Discover delicious recipes using your home-grown produce.':
          'మీ ఇంట్లో పండించిన ఉత్పత్తులను ఉపయోగించి రుచికరమైన వంటకాలను కనుగొనండి.',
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
      'Plant Doctor AI': 'தாவர மருத்துவர் AI',
      'Diagnose plant diseases with photo analysis and get treatment advice.':
          'புகைப்பட பகுப்பாய்வு மூலம் தாவர நோய்களைக் கண்டறிந்து சிகிச்சை ஆலோசனையைப் பெறுங்கள்.',
      'Smart Garden Planner': 'ஸ்மார்ட் தோட்ட திட்டமிடுபவர்',
      'Plan your garden layout, track planting schedules, and set reminders.':
          'உங்கள் தோட்ட அமைப்பைத் திட்டமிடுங்கள், நடவு அட்டவணைகளைக் கண்காணிக்கவும் நினைவூட்டல்களை அமைக்கவும்.',
      'Growing Guides': 'வளர்ப்பு வழிகாட்டிகள்',
      'Step-by-step guides for growing vegetables, herbs, and flowers.':
          'காய்கறிகள், மூலிகைகள் மற்றும் மலர்கள் வளர்ப்பதற்கான படிப்படியான வழிகாட்டிகள்.',
      'Watering Calculator': 'நீர்ப்பாசன கணிப்பான்',
      'Get personalized watering schedules based on your plants and weather.':
          'உங்கள் தாவரங்கள் மற்றும் வானிலை அடிப்படையில் தனிப்பயனாக்கப்பட்ட நீர்ப்பாசன அட்டவணைகளைப் பெறுங்கள்.',
      'Garden-to-Kitchen Recipes':
          'தோட்டத்திலிருந்து சமையலறை சமையல் குறிப்புகள்',
      'Discover delicious recipes using your home-grown produce.':
          'உங்கள் வீட்டில் வளர்க்கப்பட்ட பொருட்களைப் பயன்படுத்தி சுவையான சமையல் குறிப்புகளைக் கண்டறியவும்.',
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
      title: 'Plant Doctor AI',
      subtitle:
          'Diagnose plant diseases with photo analysis and get treatment advice.',
      assetPath: 'assets/images/onboarding_gardening_doctor.png',
      icon: Icons.local_hospital_outlined,
    ),
    const _Slide(
      title: 'Smart Garden Planner',
      subtitle:
          'Plan your garden layout, track planting schedules, and set reminders.',
      assetPath: 'assets/images/onboarding_gardening_planner.png',
      icon: Icons.calendar_month_outlined,
    ),
    const _Slide(
      title: 'Growing Guides',
      subtitle:
          'Step-by-step guides for growing vegetables, herbs, and flowers.',
      assetPath: 'assets/images/onboarding_gardening_guides.png',
      icon: Icons.menu_book_outlined,
    ),
    const _Slide(
      title: 'Watering Calculator',
      subtitle:
          'Get personalized watering schedules based on your plants and weather.',
      assetPath: 'assets/images/onboarding_gardening_watering.png',
      icon: Icons.water_drop_outlined,
    ),
    const _Slide(
      title: 'Garden-to-Kitchen Recipes',
      subtitle: 'Discover delicious recipes using your home-grown produce.',
      assetPath: 'assets/images/onboarding_gardening_recipes.png',
      icon: Icons.restaurant_outlined,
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
    ).pushNamedAndRemoveUntil(AppRoutes.gardeningHome, (r) => false);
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
      await prefs.setBool(PostGardeningOnboardingPrefs.seenKey, true);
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
        _PostGardeningOnboardingScreenState._fallbackTranslations[lang]?[text];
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

class PostGardeningOnboardingPrefs {
  static const seenKey = 'onboarding.postGardening.seen';
}
