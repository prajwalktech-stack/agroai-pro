/// Post Crop Onboarding Screen with Three-Tier Translation System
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
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/app/app_routes.dart';
import '/services/translation/translation_mixin.dart';

class PostCropOnboardingScreen extends StatefulWidget {
  const PostCropOnboardingScreen({super.key});

  @override
  State<PostCropOnboardingScreen> createState() =>
      _PostCropOnboardingScreenState();
}

class _PostCropOnboardingScreenState extends State<PostCropOnboardingScreen>
    with TranslationMixin {
  final _controller = PageController();
  int _index = 0;

  late final List<_Slide> _slides = [
    const _Slide(
      title: 'Instant Disease Detection',
      subtitle: 'Snap a photo to get instant AI diagnosis and advice.',
      assetPath: 'assets/images/onboarding_disease.png',
      icon: Icons.medical_services_outlined,
    ),
    const _Slide(
      title: 'Great Product Deals',
      subtitle: 'Find quality inputs at the best prices near you.',
      assetPath: 'assets/images/onboarding_deals.png',
      icon: Icons.local_offer_outlined,
    ),
    const _Slide(
      title: 'Supportive Farming Community',
      subtitle: 'Ask questions and learn from fellow farmers.',
      assetPath: 'assets/images/onboarding_community.png',
      icon: Icons.groups_outlined,
    ),
    const _Slide(
      title: 'Helpful Growing Tips',
      subtitle: 'Timely insights to improve yield and reduce losses.',
      assetPath: 'assets/images/onboarding_tips.png',
      icon: Icons.menu_book_outlined,
    ),
    const _Slide.location(
      subtitle:
          "To provide you with localized content, AgroAI Pro needs access to your device's location.",
      assetPath: 'assets/images/onboarding_location.png',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _preloadTranslations();
  }

  Future<void> _preloadTranslations() async {
    await preloadTranslations([
      // Navigation buttons
      'Skip', 'Next', 'Finish',

      // Slide content
      'Instant Disease Detection',
      'Snap a photo to get instant AI diagnosis and advice.',
      'Great Product Deals',
      'Find quality inputs at the best prices near you.',
      'Supportive Farming Community',
      'Ask questions and learn from fellow farmers.',
      'Helpful Growing Tips',
      'Timely insights to improve yield and reduce losses.',
      'Access to device location',
      "To provide you with localized content, AgroAI Pro needs access to your device's location.",
      "To provide you with localized content, we may need your device's location.",
    ]);
  }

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
    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (r) => false);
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
      await prefs.setBool(PostCropOnboardingPrefs.seenKey, true);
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

class PostCropOnboardingPrefs {
  static const seenKey = 'onboarding.postCrop.seen';
}
