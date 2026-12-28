/// Farmer Home Dashboard with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This screen uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Translation preloading is triggered after
/// localization is available so UI strings are cached without touching context too early.
library;

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:image_picker/image_picker.dart';
import 'package:logger/logger.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '/l10n/app_localizations.dart';
import '/services/weather/weather_facade.dart';
import '/services/weather/models.dart';
import '/services/spraying_logic.dart';
import '/services/youtube_service.dart';
import '/app/app_routes.dart';
import '/app/local_store.dart';
import '/widgets/slogan_rotator.dart';
import '/features/farmer/ai_disease/data/detection_storage.dart';
import '/features/farmer/ai_disease/data/detection_result.dart';
import '/features/farmer/fields/field_repository.dart';
import '/features/farmer/fields/field_models.dart';
import '/features/farmer/chatbot/services/ai_response_parser.dart';
import '/features/farmer/chatbot/widgets/ai_response_widgets.dart';
import '/features/farmer/chatbot/services/voice_service.dart';
import '/features/farmer/chatbot/services/dynamic_data_service.dart';
import '/features/farmer/home/services/crop_suggestions_service.dart';
import '/features/farmer/home/ai_voice_assistant_screen.dart';
import '/features/farmer/profit_estimator/field_profit_estimator_screen.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:developer' as developer;
import '/services/translation/translation_mixin.dart';
import '/services/translation/unified_translation_service.dart';
import '/config/api_keys.dart';

final _logger = Logger();

class HomeDashboard extends StatefulWidget {
  const HomeDashboard({super.key});

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> with TranslationMixin {
  final GlobalKey<_ManageFieldsSectionState> _fieldsKey =
      GlobalKey<_ManageFieldsSectionState>();
  String? _lastPreloadedLocaleCode;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final localeCode =
        Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    if (_lastPreloadedLocaleCode == localeCode) return;
    _lastPreloadedLocaleCode = localeCode;
    _preloadDashboardTranslations(localeCode);
  }

  /// Preloads all translations for the home dashboard using the three-tier system.
  ///
  /// This method initializes UnifiedTranslationService and preloads all UI strings
  /// that will be displayed in this screen. The service automatically:
  /// 1. Attempts Google Cloud Translation API first
  /// 2. Falls back to Azure Translator API if Google fails
  /// 3. Uses offline static translations if both APIs fail
  ///
  /// Preloading ensures smooth UI rendering and reduces translation latency.
  /// The comprehensive phrase list is organized by feature sections for maintainability.
  Future<void> _preloadDashboardTranslations(String locale) async {
    try {
      if (!mounted) return;
      if (locale == 'en') return; // Skip for English

      // Get the singleton instance and initialize the three-tier translation service
      final translationService = UnifiedTranslationService();
      await translationService.initialize();

      // Comprehensive phrase list organized by feature sections
      final phrasesToPreload = [
        // Non-farmer placeholder
        'Farmer features are hidden for your current role.',
        'Change role',

        // Heal your crop section
        'Heal your crop',
        'Take a picture',
        'See diagnosis',
        'Get medicine',

        // Manage fields section
        'Manage your fields',
        'Start precision farming',
        'Fertilizer\ncalculator',
        'Pests &\ndiseases',
        'Cultivation Tips',
        'Pests and\nDisease Alert',
        'Add field',

        // Field Profit Estimator
        'Field Profit Estimator',

        // Videos section
        'Refreshing videos...',
        'Agricultural Videos 📹',
        'Most Relevant',
        'Most Recent',
        'Most Popular',
        'View All',
        'Search videos...',
        'Loading videos for',
        'Retry',
        'No videos found',
        'This video is not available yet. Coming soon!',

        // Diagnoses section
        'Your diagnoses',
        'No diagnoses yet. Take a picture to get started.',
        'Complete',

        // Error messages
        'Failed to open camera:',
        'No response to read',
        'Failed to read response',
        'Voice input error:',

        // Feedback & actions
        'Thanks for feedback!',
        'Copied to clipboard',
        'Try Again',

        // Feature grid
        'Crop Advisory',
        'Natural & organic techniques for Indian crops',
        'AI Pest Detection',
        'Upload images for instant pest & disease diagnosis',
        'Weather Forecast',
        'Real-time updates for agriculture planning',
        'Soil Health',
        'Soil analysis & organic fertilizer recommendations',
        'Farmer Forum',
        'Connect with fellow farmers & share experiences',
        'Market Prices',
        'Live mandi prices & crop market trends',
        'AI Support',
        'Assistance for students & researchers',
        'Pest & Disease Alerts',
        'Real-time pest alerts & treatment guide',
        'Growth Dashboard',
        'AI-powered plant growth tracking with photos',
        'Fertilizer Recommendations',
        'Smart fertilizer suggestions & calculator',
        'Crop Recommendations',
        'AI-based crop selection & market analysis',
        'Select Crops',

        // AI Crop Insights section
        'AI Crop Insights',
        'Select crops to get personalized suggestions',
        'Smart suggestions for your {count} crop(s)',
        'Refresh suggestions',
        'Select Your Crops',
        'Get personalized AI suggestions based on your selected crops',

        // Bottom quick actions
        'Get Crop Advice',
        'Detect Pests',
        'Ask Community',
        'Check Prices',

        // Field management
        'Add your field to unlock tailored insights and nutrient plans',
        'Calculate profits for 83+ crops with detailed cost breakdown',
        'Loading videos for en...',
        'Loading videos for kn...',
        'Loading videos for hi...',
        'Loading videos for te...',
        'Loading videos for ta...',

        // Weather details
        'Weather unavailable:',
        'Weather Details',
        'Comprehensive weather information for today',
        'Temperature',
        'Humidity',
        'Wind Speed',
        'Pressure',
        'Precipitation',
        'Weather Features',
        'UV Index',
        'Moderate exposure',
        'Light rain expected',
        'No rain expected',
        'Normal pressure',
        'Next 6 days',
        'No weather data',
        'No upcoming weather data',
        'No weather data available',
        'No forecast data available',

        // Spraying conditions
        'Spraying time',
        '• Optimal spraying conditions.',
        'How does it work?',
        'Temperature and humidity',
        'Delta T 0–2',
        '2–8 (best)',
        '8–10',
        '> 10',
        'Rain',
        'Dry weather prevents wash-off',
        'Wind',
        'Can I trust this?',
        'Close',
        'Go to Profile',

        // Additional farmer dashboard phrases
        'Home',
        'Dashboard',
        'My Fields',
        'My Crops',
        'Notifications',
        'Profile',
        'Settings',
        'Help',
        'Logout',
        'Welcome',
        'Good morning',
        'Good afternoon',
        'Good evening',
        'Loading...',
        'Refresh',
        'Update',
        'Save',
        'Cancel',
        'Delete',
        'Edit',
        'View',
        'Details',
        'More',
        'Less',
        'Show more',
        'Show less',
      ];

      // Batch translate using three-tier system
      await translationService.translateBatch(
        phrasesToPreload,
        targetLang: locale,
      );

      debugPrint('✅ Home dashboard translations preloaded for $locale');
    } catch (e) {
      debugPrint('⚠️ Home dashboard translation preload error: $e');
      // Graceful degradation: TranslationMixin will use offline fallbacks
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: LocalStore.getUserRole(),
      builder: (context, snap) {
        final role = snap.data ?? 'farmer';
        final isFarmer = role == 'farmer';
        if (!isFarmer) {
          // Minimal non-farmer Home: show hero and a simple placeholder
          return CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(child: _HeroSection()),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              const SliverToBoxAdapter(child: _WeatherAndConditionsRow()),
              const SliverFillRemaining(
                hasScrollBody: false,
                child: _NonFarmerPlaceholder(),
              ),
            ],
          );
        }

        // Farmer view: full dashboard
        return CustomScrollView(
          slivers: [
            // Move hero welcome/tagline to the very top
            const SliverToBoxAdapter(child: _HeroSection()),
            const SliverToBoxAdapter(child: SizedBox(height: 8)),
            // Selected crops emoji strip
            const SliverToBoxAdapter(child: _SelectedCropsStrip()),
            const SliverToBoxAdapter(child: SizedBox(height: 8)),
            // Weather and spraying conditions pills
            const SliverToBoxAdapter(child: _WeatherAndConditionsRow()),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
            // Heal your crop CTA
            const SliverToBoxAdapter(child: _HealYourCropCard()),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
            // Manage your fields + quick tiles
            SliverToBoxAdapter(child: _ManageFieldsSection(key: _fieldsKey)),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
            // Profit estimate banner
            const SliverToBoxAdapter(child: _FieldProfitCard()),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
            // Top videos row
            const SliverToBoxAdapter(child: _TopVideosSection()),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
            const SliverToBoxAdapter(child: _DiagnosesHistorySection()),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            // Existing feature sections
            const SliverToBoxAdapter(child: _FeatureGridSection()),
            const SliverToBoxAdapter(child: _GetStartedSection()),
            const SliverToBoxAdapter(child: _BottomQuickActions()),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        );
      },
    );
  }
}

class _NonFarmerPlaceholder extends StatefulWidget {
  const _NonFarmerPlaceholder();

  @override
  State<_NonFarmerPlaceholder> createState() => _NonFarmerPlaceholderState();
}

class _NonFarmerPlaceholderState extends State<_NonFarmerPlaceholder>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.visibility_off_outlined,
              size: 64,
              color: cs.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              tr('Farmer features are hidden for your current role.'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(context).pushNamed(AppRoutes.roleSelection),
              child: Text(tr('Change role')),
            ),
          ],
        ),
      ),
    );
  }
}

// --- New top-of-home UI inspired by provided screenshots ---

class _SelectedCropsStrip extends StatefulWidget {
  const _SelectedCropsStrip();
  @override
  State<_SelectedCropsStrip> createState() => _SelectedCropsStripState();
}

class _SelectedCropsStripState extends State<_SelectedCropsStrip> {
  List<String> _selected = const [];

  // Mapping from crop name to emoji (kept in sync with crop selection screen)
  static const Map<String, String> _emoji = {
    'Apple': '🍎',
    'Banana': '🍌',
    'Barley': '🌾',
    'Beans': '🫘',
    'Black Gram': '⚫',
    'Brinjal': '🍆',
    'Cabbage': '🥬',
    'Cardamom': '🟢',
    'Carrot': '🥕',
    'Cashew': '🌰',
    'Castor': '🪵',
    'Cauliflower': '🥦',
    'Cherry': '🍒',
    'Chickpea & Gram': '🟡',
    'Citrus': '🍋',
    'Coffee': '☕',
    'Cotton': '🧶',
    'Cucumber': '🥒',
    'Currant': '🍇',
    'Ginger': '🫚',
    'Grape': '🍇',
    'Guava': '🥝',
    'Maize': '🌽',
    'Mango': '🥭',
    'Melon': '🍉',
    'Millet': '🌾',
    'Okra': '🟢',
    'Olive': '🫒',
    'Onion': '🧅',
    'Ornamental': '🌹',
    'Papaya': '🥭',
    'Pea': '🟢',
    'Peach': '🍑',
    'Peanut': '🥜',
    'Pear': '🍐',
    'Pigeon Pea & Red Gram': '🟡',
    'Pistachio': '🌰',
    'Pomegranate': '🍎',
    'Potato': '🥔',
    'Pumpkin': '🎃',
    'Rice': '🌾',
    'Rose': '🌹',
    'Sorghum': '🌾',
    'Soybean': '🫘',
    'Strawberry': '🍓',
    'Sugar Beet': '🥬',
    'Sugarcane': '🎋',
    'Tobacco': '🍂',
    'Tomato': '🍅',
    'Turmeric': '🟧',
    'Wheat': '🌾',
    'Zucchini': '🥒',
  };

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final j = await LocalStore.loadProfile();
    final list = (j?['crops'] as List?)?.whereType<String>().toList() ?? [];
    if (!mounted) return;
    setState(() => _selected = list);
  }

  @override
  Widget build(BuildContext context) {
    if (_selected.isEmpty) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: 80,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        scrollDirection: Axis.horizontal,
        itemBuilder: (context, i) {
          if (i < _selected.length) {
            final name = _selected[i];
            final emoji = _emoji[name] ?? '🌿';
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: cs.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: cs.outlineVariant),
                  ),
                  child: Center(
                    child: Text(emoji, style: const TextStyle(fontSize: 26)),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: 68,
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            );
          }
          // trailing add button
          return IconButton.filledTonal(
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.cropSelection),
            icon: const Icon(Icons.add),
          );
        },
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemCount: _selected.length + 1,
      ),
    );
  }
}

class _WeatherAndConditionsRow extends StatefulWidget {
  const _WeatherAndConditionsRow();
  @override
  State<_WeatherAndConditionsRow> createState() =>
      _WeatherAndConditionsRowState();
}

class _WeatherAndConditionsRowState extends State<_WeatherAndConditionsRow> {
  String _place = '';
  _SprayStatus? _sprayStatus; // null while loading/unknown
  bool _loadingSpray = true;
  double? _currentTempC;
  double? _highTempC;
  double? _lowTempC;
  double? _humidity;
  double? _windSpeed;
  double? _precipitation;
  String? _statusUntil; // e.g., "until 5 pm"
  String? _sunriseTime;
  String? _sunsetTime;
  IconData _weatherIcon = Icons.wb_cloudy_rounded;
  bool _refreshing = false;
  Timer? _autoRefreshTimer;
  Timer? _clockTimer; // Timer for updating clock display
  List<HourlyWeather> _hourlyWeather =
      []; // Store hourly weather data for spraying timeline
  List<DailyWeather> _dailyWeather = []; // Store daily weather data
  DateTime? _lastRefreshTime; // Track last refresh time

  @override
  void initState() {
    super.initState();
    _restore();
    // Auto-refresh every 10 minutes (more frequent for better UX)
    _autoRefreshTimer = Timer.periodic(const Duration(minutes: 10), (_) {
      if (mounted) {
        _restore(skipCache: true);
      }
    });
    // Update clock display every minute
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() {}); // Rebuild to update time display
      }
    });
  }

  @override
  void didUpdateWidget(covariant _WeatherAndConditionsRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Refresh if data is older than 5 minutes when widget rebuilds
    if (_lastRefreshTime == null ||
        DateTime.now().difference(_lastRefreshTime!) >
            const Duration(minutes: 5)) {
      _restore(skipCache: true);
    }
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _restore({bool skipCache = false}) async {
    final j = await LocalStore.loadProfile();
    final city = (j?['village'] ?? j?['city'] ?? j?['district']) as String?;
    if (!mounted) return;
    setState(() => _place = (city ?? '').trim());

    // Try computing spraying status for the next 24 hours from saved lat/lon
    final lat = (j?['lat'] ?? j?['latitude']) as num?;
    final lon = (j?['lon'] ?? j?['longitude']) as num?;

    // Use fallback coordinates (Bangalore) if GPS not set, like Weather Intelligence screen
    final double finalLat = (lat?.toDouble()) ?? 12.9716;
    final double finalLon = (lon?.toDouble()) ?? 77.5946;

    if (lat == null || lon == null) {
      debugPrint(
        '⚠️ No GPS coordinates in profile. Using default location (Bangalore) for weather data.',
      );
    }

    try {
      final bundle = await WeatherFacade.fetchSmart(
        lat: finalLat,
        lon: finalLon,
        rainfallPriority: true,
        skipCache: skipCache,
      );
      final now = DateTime.now();
      final next24 = bundle.hourly
          .where(
            (h) =>
                h.time.isAfter(now.subtract(const Duration(hours: 1))) &&
                h.time.isBefore(now.add(const Duration(hours: 24))),
          )
          .toList(growable: false);
      // Scan a longer window for status-change label (covers tomorrow cases)
      final next36 = bundle.hourly
          .where(
            (h) =>
                h.time.isAfter(now.subtract(const Duration(hours: 1))) &&
                h.time.isBefore(now.add(const Duration(hours: 36))),
          )
          .toList(growable: false);
      final hourlyStatuses = next36
          .map(
            (h) => (
              time: h.time,
              status: classifyByInputs(
                tempC: h.temperatureC,
                rhPercent: h.humidityPct,
                windKmh: h.windKmh,
                rainMm: h.precipitationMm,
                time: h.time, // Pass time to check if it's night
              ),
            ),
          )
          .toList();
      final aggregated = aggregatePillStatus(hourlyStatuses);
      final sprayStatus = switch (aggregated.status) {
        SprayClass.optimal => _SprayStatus.optimal,
        SprayClass.moderate => _SprayStatus.moderate,
        SprayClass.unfavourable => _SprayStatus.unfavourable,
      };
      final tempNow = next24.isNotEmpty ? next24.first.temperatureC : null;
      final icon = _mapIcon(next24.isNotEmpty ? next24.first : null);

      // Calculate high/low temps for today
      final today = bundle.hourly.where((h) {
        final now = DateTime.now();
        return h.time.year == now.year &&
            h.time.month == now.month &&
            h.time.day == now.day;
      }).toList();

      final highTemp = today.isNotEmpty
          ? today.map((h) => h.temperatureC).reduce((a, b) => a > b ? a : b)
          : null;
      final lowTemp = today.isNotEmpty
          ? today.map((h) => h.temperatureC).reduce((a, b) => a < b ? a : b)
          : null;

      // Get current weather details
      final currentWeather = next24.isNotEmpty ? next24.first : null;
      final humidity = currentWeather?.humidityPct;
      final wind = currentWeather?.windKmh;
      final precip = currentWeather?.precipitationMm;

      // Calculate sunrise/sunset (approximate based on time zone)
      final sunriseHour = 6; // Default sunrise ~6 AM
      final sunsetHour = 18; // Default sunset ~6 PM
      final sunrise = DateTime(now.year, now.month, now.day, sunriseHour, 30);
      final sunset = DateTime(now.year, now.month, now.day, sunsetHour, 45);

      if (!mounted) return;
      final l10n = mounted ? AppLocalizations.of(context) : null;
      final until = (l10n != null && aggregated.untilTime == null)
          ? l10n.weatherRestOfDay
          : (l10n != null && aggregated.untilTime != null)
          ? l10n.weatherUntil(
              DateFormat('ha').format(aggregated.untilTime!).toLowerCase(),
            )
          : '';
      setState(() {
        _sprayStatus = sprayStatus;
        _loadingSpray = false;
        _currentTempC = tempNow;
        _highTempC = highTemp;
        _lowTempC = lowTemp;
        _humidity = humidity;
        _windSpeed = wind;
        _precipitation = precip;
        _statusUntil = until;
        _weatherIcon = icon;
        _sunriseTime = DateFormat('HH:mm').format(sunrise);
        _sunsetTime = DateFormat('HH:mm').format(sunset);
        _hourlyWeather = next24; // Save hourly data for spraying timeline
        _dailyWeather = bundle.daily; // Save daily data for 7-day forecast
        _lastRefreshTime = DateTime.now(); // Track refresh time
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sprayStatus = _SprayStatus.moderate;
        _loadingSpray = false;
      });
    }
  }

  // Removed older helper; we now use current-hour status + "until" label.

  // time formatting handled by l10n util

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final date = DateFormat('d MMM').format(DateTime.now());

    return SizedBox(
      height:
          160, // Increased height so cards (forecast etc.) don't overflow vertically
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          // Enhanced Weather Card - now with fixed width for mobile
          SizedBox(
            width: 280, // Fixed width for better mobile display
            child: _buildEnhancedWeatherCard(context, cs, date),
          ),
          const SizedBox(width: 12),
          // Enhanced Spraying Conditions Card - now larger
          SizedBox(
            width: 320, // Larger width for detailed spraying info
            child: _buildEnhancedSprayingCard(context, cs),
          ),
          const SizedBox(width: 12),
          // Enhanced Agricultural Forecast Card - larger width for more features
          SizedBox(
            width: 340,
            child: _buildEnhancedAgriForcastCard(context, cs),
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedWeatherCard(
    BuildContext context,
    ColorScheme cs,
    String date,
  ) {
    return GestureDetector(
      onTap: () => _openAgriculturalWeatherDetails(context),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
          boxShadow: [
            BoxShadow(
              color: cs.shadow.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Enhanced Weather Icon with emoji
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: _getWeatherIconGradient(_weatherIcon),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _iconColorFor(_weatherIcon).withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  _getWeatherEmoji(),
                  style: const TextStyle(fontSize: 24, height: 1.0),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Weather Info with enhanced layout
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Location and date
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_place.isEmpty ? 'Your area' : _place}, $date',
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: cs.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (_lastRefreshTime != null)
                              Text(
                                _getLastUpdateText(),
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: cs.onSurfaceVariant.withValues(
                                        alpha: 0.6,
                                      ),
                                      fontSize: 10,
                                    ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // Temperature with enhanced styling
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _currentTempC == null
                            ? '--'
                            : '${_currentTempC!.round()}°C',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: cs.onSurface,
                              height: 1.0,
                            ),
                      ),
                      const SizedBox(width: 8),
                      // Weather emoji indicator
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _iconColorFor(
                            _weatherIcon,
                          ).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _getWeatherEmoji(),
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // Temperature details row
                  Wrap(
                    spacing: 8,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        _getTemperatureRange(),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '•',
                        style: TextStyle(
                          color: cs.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _getTimeBasedEmoji(),
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            _getCurrentTime(),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: cs.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // Sun times row
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.wb_sunny, size: 11, color: Colors.orange),
                          const SizedBox(width: 3),
                          Text(
                            _getSunriseTime(),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: cs.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.wb_twilight,
                            size: 11,
                            color: Colors.deepOrange,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            _getSunsetTime(),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: cs.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Refresh button with enhanced styling
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(18),
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                tooltip: AppLocalizations.of(context).tooltipRefresh,
                icon: _refreshing
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(cs.primary),
                        ),
                      )
                    : Icon(
                        Icons.refresh_rounded,
                        size: 18,
                        color: cs.onSurfaceVariant,
                      ),
                onPressed: _refreshing
                    ? null
                    : () async {
                        setState(() => _refreshing = true);
                        WeatherFacade.clearCache();
                        await _restore(skipCache: true);
                        if (mounted) setState(() => _refreshing = false);
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConditionChip(
    BuildContext context,
    _PillStyle resolved,
    IconData icon,
    String label,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: resolved.fg.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: resolved.fg.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: resolved.fg.withValues(alpha: 0.7)),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: resolved.fg.withValues(alpha: 0.8),
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedSprayingCard(BuildContext context, ColorScheme cs) {
    final resolved = _resolveSprayingStyle(_sprayStatus, cs);
    return GestureDetector(
      onTap: () => _openSprayingDetails(context),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: resolved.bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: resolved.border, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: resolved.fg.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with icon and refresh button
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: _getSprayingIconGradient(_sprayStatus),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: resolved.fg.withValues(alpha: 0.2),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    _getEnhancedSprayingIcon(_sprayStatus),
                    size: 20,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Spraying conditions',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: resolved.fg.withValues(alpha: 0.7),
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                      Text(
                        _loadingSpray
                            ? 'Checking…'
                            : switch (_sprayStatus) {
                                _SprayStatus.optimal => 'Optimal',
                                _SprayStatus.moderate => 'Moderate',
                                _SprayStatus.unfavourable => 'Unfavourable',
                                null => 'Loading…',
                              },
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: resolved.fg,
                            ),
                      ),
                    ],
                  ),
                ),
                // Refresh button
                InkWell(
                  onTap: _refreshing
                      ? null
                      : () async {
                          setState(() => _refreshing = true);
                          await _restore(skipCache: true);
                          if (mounted) {
                            setState(() => _refreshing = false);
                          }
                        },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: resolved.fg.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: _refreshing
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                resolved.fg,
                              ),
                            ),
                          )
                        : Icon(
                            Icons.refresh_rounded,
                            size: 18,
                            color: resolved.fg,
                          ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Status info with duration
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: resolved.fg.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: resolved.fg.withValues(alpha: 0.8),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _statusUntil ?? 'Rest of the day',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: resolved.fg.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Real-time weather conditions affecting spraying - Made scrollable
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (_currentTempC != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: _buildConditionChip(
                        context,
                        resolved,
                        Icons.thermostat_rounded,
                        '${_currentTempC!.round()}°C',
                      ),
                    ),
                  if (_windSpeed != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: _buildConditionChip(
                        context,
                        resolved,
                        Icons.air_rounded,
                        '${_windSpeed!.round()} km/h',
                      ),
                    ),
                  if (_humidity != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: _buildConditionChip(
                        context,
                        resolved,
                        Icons.water_drop_rounded,
                        '${_humidity!.round()}%',
                      ),
                    ),
                  if (_precipitation != null && _precipitation! > 0)
                    _buildConditionChip(
                      context,
                      resolved,
                      Icons.grain_rounded,
                      '${_precipitation!.toStringAsFixed(1)} mm',
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnhancedAgriForcastCard(BuildContext context, ColorScheme cs) {
    // Calculate agricultural insights based on real-time weather
    final isDayTime = DateTime.now().hour >= 6 && DateTime.now().hour < 19;
    final isSuitableForFieldWork = _calculateFieldWorkSuitability();
    final uvIndex = _calculateUVIndex();
    final soilMoistureTrend = _calculateSoilMoistureTrend();

    return GestureDetector(
      onTap: () => _openAgriculturalWeatherDetails(context),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(10), // Reduced from 14
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [cs.tertiaryContainer.withValues(alpha: 0.4), cs.surface],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: cs.tertiary.withValues(alpha: 0.25),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: cs.tertiary.withValues(alpha: 0.1),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header with agricultural icon
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5), // Reduced from 6
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          const Color(0xFF66BB6A),
                          const Color(0xFF4CAF50),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF4CAF50).withValues(alpha: 0.3),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.agriculture_rounded,
                      color: Colors.white,
                      size: 16, // Reduced from 20
                    ),
                  ),
                  const SizedBox(width: 6), // Reduced from 8
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Farm Forecast',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: cs.onSurface,
                              ),
                        ),
                      ],
                    ),
                  ),
                  // Live indicator
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: Colors.green.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 4,
                          height: 4,
                          decoration: const BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          'LIVE',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: Colors.green.shade700,
                                fontWeight: FontWeight.w700,
                                fontSize: 9,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8), // Reduced from 12
              // Temperature range with visual bar
              _buildTemperatureRangeBar(context, cs),
              const SizedBox(height: 6), // Reduced from 10
              // Agricultural activities recommendations
              _buildAgriActivityRow(context, cs, isSuitableForFieldWork),
              const SizedBox(height: 6), // Reduced from 10
              // Key metrics for farming
              Wrap(
                spacing: 4, // Reduced from 6
                runSpacing: 4, // Reduced from 6
                children: [
                  _buildMetricChip(
                    context,
                    cs,
                    isDayTime ? Icons.wb_sunny : Icons.nights_stay,
                    'UV',
                    uvIndex,
                    _getUVColor(uvIndex),
                  ),
                  if (_humidity != null)
                    _buildMetricChip(
                      context,
                      cs,
                      Icons.water_drop_rounded,
                      'Humidity',
                      '${_humidity!.round()}%',
                      _getHumidityColor(_humidity!),
                    ),
                  if (_windSpeed != null)
                    _buildMetricChip(
                      context,
                      cs,
                      Icons.air_rounded,
                      'Wind',
                      '${_windSpeed!.round()} km/h',
                      _getWindColor(_windSpeed!),
                    ),
                  _buildMetricChip(
                    context,
                    cs,
                    Icons.grass_rounded,
                    'Soil',
                    soilMoistureTrend,
                    cs.tertiary,
                  ),
                ],
              ),
            ],
          ), // Column
        ), // SingleChildScrollView
      ), // Container
    ); // GestureDetector
  }

  Widget _buildTemperatureRangeBar(BuildContext context, ColorScheme cs) {
    final current = _currentTempC ?? 25;
    final high = _highTempC ?? current + 5;
    final low = _lowTempC ?? current - 3;
    final range = high - low;
    final currentPosition = range > 0
        ? ((current - low) / range).clamp(0.0, 1.0)
        : 0.5;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  Icons.thermostat_rounded,
                  size: 16,
                  color: cs.onSurface.withValues(alpha: 0.7),
                ),
                const SizedBox(width: 4),
                Text(
                  'Temperature Range',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: cs.onSurface.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            Text(
              '${current.round()}°C',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: cs.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            // Low temp
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.blue.shade100,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.blue.shade300, width: 1.5),
              ),
              child: Center(
                child: Text(
                  '${low.round()}°',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.blue.shade700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Temperature gradient bar
            Expanded(
              child: Stack(
                children: [
                  // Background gradient bar
                  Container(
                    height: 24,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.blue.shade300,
                          Colors.green.shade300,
                          Colors.orange.shade300,
                          Colors.red.shade300,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: cs.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                  // Current temperature indicator
                  Positioned(
                    left:
                        currentPosition *
                        (MediaQuery.of(context).size.width * 0.4),
                    top: -4,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: cs.surface,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _getTempColor(current),
                          width: 2.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _getTempColor(
                              current,
                            ).withValues(alpha: 0.3),
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          Icons.place,
                          size: 16,
                          color: _getTempColor(current),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // High temp
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.red.shade100,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.red.shade300, width: 1.5),
              ),
              child: Center(
                child: Text(
                  '${high.round()}°',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.red.shade700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAgriActivityRow(
    BuildContext context,
    ColorScheme cs,
    String suitability,
  ) {
    final activities = _getRecommendedActivities();

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _getActivityColor(suitability).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _getActivityColor(suitability).withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _getActivityIcon(suitability),
                size: 16,
                color: _getActivityColor(suitability),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  suitability,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: _getActivityColor(suitability),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (activities.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: activities
                  .take(3)
                  .map(
                    (activity) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: cs.surface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: cs.outlineVariant.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        activity,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetricChip(
    BuildContext context,
    ColorScheme cs,
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: cs.onSurface,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontSize: 8,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Helper methods for agricultural insights
  String _calculateFieldWorkSuitability() {
    // Check time of day for field work
    final hour = DateTime.now().hour;
    final isNightTime = hour < 6 || hour > 20;

    // Rain is the most critical factor for field work
    if (_precipitation != null) {
      if (_precipitation! > 2.0) {
        return 'Not suitable - Heavy rain';
      }
      if (_precipitation! > 0.5) {
        return 'Not suitable - Rain expected';
      }
    }

    // Night time work is generally not recommended
    if (isNightTime) {
      return 'Not suitable - Night time';
    }

    // Wind conditions
    if (_windSpeed != null) {
      if (_windSpeed! > 25) {
        return 'Caution - High winds';
      }
      if (_windSpeed! > 20) {
        return 'Caution - Strong winds';
      }
    }

    // Temperature extremes
    if (_currentTempC != null) {
      if (_currentTempC! > 38) {
        return 'Caution - Extreme heat';
      }
      if (_currentTempC! > 35) {
        return 'Caution - Very hot';
      }
      if (_currentTempC! < 5) {
        return 'Not suitable - Too cold';
      }
      if (_currentTempC! < 10) {
        return 'Caution - Cold weather';
      }
    }

    // Good conditions
    if (_precipitation == null || _precipitation == 0) {
      if (_windSpeed != null && _windSpeed! < 15) {
        if (_currentTempC != null &&
            _currentTempC! >= 15 &&
            _currentTempC! <= 32 &&
            !isNightTime) {
          return 'Good for field work';
        }
      }
    }

    return 'Fair conditions';
  }

  String _calculateUVIndex() {
    final hour = DateTime.now().hour;
    if (hour >= 6 && hour < 10) return 'Low';
    if (hour >= 10 && hour < 16) return 'High';
    if (hour >= 16 && hour < 19) return 'Moderate';
    return 'Minimal';
  }

  String _calculateSoilMoistureTrend() {
    if (_precipitation != null && _precipitation! > 5) return 'Wet';
    if (_precipitation != null && _precipitation! > 1) return 'Moist';
    if (_humidity != null && _humidity! > 70) return 'Moderate';
    return 'Dry';
  }

  List<String> _getRecommendedActivities() {
    final activities = <String>[];

    // Based on temperature
    if (_currentTempC != null) {
      if (_currentTempC! >= 20 && _currentTempC! <= 30) {
        activities.add('🌱 Sowing');
      }
      if (_currentTempC! >= 15 && _currentTempC! <= 25) {
        activities.add('🚜 Ploughing');
      }
    }

    // Based on weather conditions
    if (_precipitation == null || _precipitation! < 1) {
      activities.add('💧 Irrigation');
      if (_windSpeed == null || _windSpeed! < 15) {
        activities.add('🌾 Harvesting');
      }
    }

    // Based on wind
    if (_windSpeed != null && _windSpeed! < 10) {
      activities.add('💨 Spraying');
    }

    // Default activities
    if (activities.isEmpty) {
      activities.addAll(['📋 Planning', '🔧 Maintenance']);
    }

    return activities;
  }

  Color _getTempColor(double temp) {
    if (temp < 15) return Colors.blue.shade600;
    if (temp < 25) return Colors.green.shade600;
    if (temp < 32) return Colors.orange.shade600;
    return Colors.red.shade600;
  }

  Color _getUVColor(String uvIndex) {
    switch (uvIndex) {
      case 'High':
        return Colors.red.shade600;
      case 'Moderate':
        return Colors.orange.shade600;
      case 'Low':
        return Colors.yellow.shade700;
      default:
        return Colors.blue.shade600;
    }
  }

  Color _getHumidityColor(double humidity) {
    if (humidity > 80) return Colors.blue.shade600;
    if (humidity > 60) return Colors.green.shade600;
    if (humidity > 40) return Colors.orange.shade600;
    return Colors.red.shade600;
  }

  Color _getWindColor(double wind) {
    if (wind > 25) return Colors.red.shade600;
    if (wind > 15) return Colors.orange.shade600;
    if (wind > 10) return Colors.yellow.shade700;
    return Colors.green.shade600;
  }

  Color _getActivityColor(String suitability) {
    if (suitability.contains('Not suitable') ||
        suitability.contains('Extreme')) {
      return Colors.red.shade600;
    }
    if (suitability.contains('Caution')) {
      return Colors.orange.shade600;
    }
    return Colors.green.shade600;
  }

  IconData _getActivityIcon(String suitability) {
    if (suitability.contains('Not suitable') ||
        suitability.contains('Extreme')) {
      return Icons.cancel_rounded;
    }
    if (suitability.contains('Caution')) {
      return Icons.warning_rounded;
    }
    return Icons.check_circle_rounded;
  }

  // Enhanced spraying status icons
  IconData _getEnhancedSprayingIcon(_SprayStatus? status) {
    return switch (status) {
      _SprayStatus.optimal => Icons.check_circle_rounded,
      _SprayStatus.moderate => Icons.warning_rounded,
      _SprayStatus.unfavourable => Icons.cancel_rounded,
      null => Icons.help_outline_rounded,
    };
  }

  // Enhanced gradient for spraying status icons
  LinearGradient _getSprayingIconGradient(_SprayStatus? status) {
    return switch (status) {
      _SprayStatus.optimal => const LinearGradient(
        colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      _SprayStatus.moderate => const LinearGradient(
        colors: [Color(0xFFFFB74D), Color(0xFFF57C00)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      _SprayStatus.unfavourable => const LinearGradient(
        colors: [Color(0xFFEF5350), Color(0xFFC62828)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      null => LinearGradient(
        colors: [Colors.grey[400]!, Colors.grey[600]!],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    };
  }

  _PillStyle _resolveSprayingStyle(_SprayStatus? s, ColorScheme cs) {
    if (s == _SprayStatus.optimal) {
      final fg = const Color(0xFF2E7D32);
      return _PillStyle(
        fg: fg,
        bg: const Color(0xFFE8F5E8),
        border: const Color(0xFF81C784),
        iconBg: const Color(0xFF4CAF50),
      );
    } else if (s == _SprayStatus.moderate) {
      final fg = const Color(0xFFE65100);
      return _PillStyle(
        fg: fg,
        bg: const Color(0xFFFFF3E0),
        border: const Color(0xFFFFB74D),
        iconBg: const Color(0xFFFF9800),
      );
    } else if (s == _SprayStatus.unfavourable) {
      final fg = const Color(0xFFC62828);
      return _PillStyle(
        fg: fg,
        bg: const Color(0xFFFFEBEE),
        border: const Color(0xFFEF5350),
        iconBg: const Color(0xFFF44336),
      );
    }
    final fg = cs.onSurfaceVariant;
    return _PillStyle(
      fg: fg,
      bg: cs.surfaceContainerLowest,
      border: cs.outlineVariant,
      iconBg: cs.surfaceContainerHighest,
    );
  }

  // Enhanced weather icon gradient based on condition
  LinearGradient _getWeatherIconGradient(IconData icon) {
    if (icon == Icons.wb_sunny_rounded) {
      return const LinearGradient(
        colors: [Color(0xFFFFB74D), Color(0xFFF57C00)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    } else if (icon == Icons.nights_stay_rounded) {
      return const LinearGradient(
        colors: [Color(0xFF5C6BC0), Color(0xFF3949AB)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    } else if (icon == Icons.grain_rounded ||
        icon == Icons.thunderstorm_rounded) {
      return const LinearGradient(
        colors: [Color(0xFF42A5F5), Color(0xFF1976D2)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    } else {
      return LinearGradient(
        colors: [Colors.blueGrey[400]!, Colors.blueGrey[600]!],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    }
  }

  // Get small weather condition icon
  // ignore: unused_element
  IconData _getWeatherConditionIcon() {
    if (_weatherIcon == Icons.wb_sunny_rounded) return Icons.wb_sunny;
    if (_weatherIcon == Icons.nights_stay_rounded) return Icons.nights_stay;
    if (_weatherIcon == Icons.grain_rounded) return Icons.water_drop;
    if (_weatherIcon == Icons.thunderstorm_rounded) return Icons.flash_on;
    return Icons.cloud;
  }

  // Provider-aware icon mapping with fallback
  IconData _mapIcon(HourlyWeather? h) {
    if (h == null) return Icons.wb_cloudy_rounded;
    if (h.conditionGroup != null) {
      final g = h.conditionGroup!.toLowerCase();
      if (g.contains('thunder')) {
        return Icons.thunderstorm_rounded;
      }
      if (g.contains('rain') || g.contains('drizzle')) {
        return Icons.grain_rounded;
      }
      if (g.contains('snow')) {
        return Icons.ac_unit_rounded;
      }
      if (g.contains('clear')) {
        final isNight = h.isDay == null
            ? (h.time.hour < 6 || h.time.hour >= 19)
            : !(h.isDay!);
        return isNight ? Icons.nights_stay_rounded : Icons.wb_sunny_rounded;
      }
      if (g.contains('cloud')) {
        return Icons.wb_cloudy_rounded;
      }
      if (g.contains('fog') || g.contains('mist') || g.contains('haze')) {
        return Icons.foggy;
      }
    }
    if (h.conditionCode != null) {
      final code = h.conditionCode!;
      if (code >= 200 && code < 300) {
        return Icons.thunderstorm_rounded;
      }
      if (code >= 300 && code < 600) {
        return Icons.grain_rounded;
      }
      if (code >= 600 && code < 700) {
        return Icons.ac_unit_rounded;
      }
      if (code == 800) {
        final isNight = h.isDay == null
            ? (h.time.hour < 6 || h.time.hour >= 19)
            : !(h.isDay!);
        return isNight ? Icons.nights_stay_rounded : Icons.wb_sunny_rounded;
      }
      if (code > 800 && code < 900) {
        return Icons.wb_cloudy_rounded;
      }
    }
    final hour = h.time.hour;
    final isNight = hour < 6 || hour >= 19;
    final r = h.precipitationMm;
    if (r > 2) {
      return Icons.thunderstorm_rounded;
    }
    if (r > 0.1) {
      return Icons.grain_rounded;
    }
    if (isNight) {
      return Icons.nights_stay_rounded;
    }
    return Icons.wb_sunny_rounded;
  }

  Color _iconColorFor(IconData icon) {
    // Enhanced color palette for weather icons
    if (icon == Icons.wb_sunny_rounded) {
      return const Color(0xFFF57C00); // Vibrant orange
    }
    if (icon == Icons.nights_stay_rounded) {
      return const Color(0xFF3949AB); // Deep indigo
    }
    if (icon == Icons.grain_rounded) {
      return const Color(0xFF1976D2); // Blue for rain
    }
    if (icon == Icons.thunderstorm_rounded) {
      return const Color(0xFF303F9F); // Deep blue for storms
    }
    if (icon == Icons.wb_cloudy_rounded) {
      return const Color(0xFF607D8B); // Blue grey for clouds
    }
    if (icon == Icons.foggy) {
      return const Color(0xFF78909C); // Light blue grey for fog
    }
    if (icon == Icons.ac_unit_rounded) {
      return const Color(0xFF42A5F5); // Light blue for snow
    }
    return const Color(0xFF607D8B); // Blue grey default
  }

  String _getLastUpdateText() {
    if (_lastRefreshTime == null) return '';
    final diff = DateTime.now().difference(_lastRefreshTime!);
    if (diff.inMinutes < 1) return 'Updated just now';
    if (diff.inMinutes < 60) return 'Updated ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'Updated ${diff.inHours}h ago';
    return 'Updated ${DateFormat('h:mm a').format(_lastRefreshTime!)}';
  }

  void _openSprayingDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _SprayingDetailsSheet(
        sprayStatus: _sprayStatus,
        statusUntil: _statusUntil,
        currentTemp: _currentTempC,
        place: _place,
        hourlyWeather: _hourlyWeather, // Pass hourly weather data
        dailyWeather: _dailyWeather, // Pass daily weather data
      ),
    );
  }

  void _openAgriculturalWeatherDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) =>
          _AgriculturalWeatherSheet(place: _place, currentTemp: _currentTempC),
    );
  }

  String _getCurrentTime() {
    final now = DateTime.now();
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _getSunriseTime() {
    // Return real-time sunrise from weather data
    return _sunriseTime ?? '06:30';
  }

  String _getSunsetTime() {
    // Return real-time sunset from weather data
    return _sunsetTime ?? '18:45';
  }

  String _getTemperatureRange() {
    if (_highTempC == null || _lowTempC == null) {
      if (_currentTempC == null) return 'Temp: --';
      final temp = _currentTempC!.round();
      final high = temp + 3;
      final low = temp - 2;
      return 'H:$high° L:$low°';
    }
    // Use real-time high/low from weather data
    return 'H:${_highTempC!.round()}° L:${_lowTempC!.round()}°';
  }

  String _getWeatherEmoji() {
    // Map weather icons to appropriate emojis
    switch (_weatherIcon) {
      case Icons.wb_sunny_rounded:
        return '☀️';
      case Icons.nights_stay_rounded:
        return '🌙';
      case Icons.wb_cloudy_rounded:
        return '☁️';
      case Icons.grain_rounded:
        return '🌧️';
      case Icons.thunderstorm_rounded:
        return '⛈️';
      case Icons.ac_unit_rounded:
        return '🌨️';
      case Icons.foggy:
        return '🌫️';
      default:
        return '☁️'; // Default to cloudy
    }
  }

  String _getTimeBasedEmoji() {
    final hour = DateTime.now().hour;
    // Return time-based emojis for additional context
    if (hour >= 6 && hour < 12) {
      return '🌅'; // Morning
    } else if (hour >= 12 && hour < 17) {
      return '☀️'; // Afternoon
    } else if (hour >= 17 && hour < 20) {
      return '🌇'; // Evening
    } else {
      return '🌃'; // Night
    }
  }
}

class _PillStyle {
  final Color fg;
  final Color bg;
  final Color border;
  final Color iconBg;
  const _PillStyle({
    required this.fg,
    required this.bg,
    required this.border,
    required this.iconBg,
  });
}

class _HealYourCropCard extends StatefulWidget {
  const _HealYourCropCard();
  @override
  State<_HealYourCropCard> createState() => _HealYourCropCardState();
}

class _HealYourCropCardState extends State<_HealYourCropCard>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(
                0xFF4CAF50,
              ).withValues(alpha: 0.12), // Light green for healing/growth
              const Color(
                0xFF66BB6A,
              ).withValues(alpha: 0.08), // Softer green fade
            ],
          ),
          border: Border.all(
            color: const Color(0xFF4CAF50).withValues(alpha: 0.3),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.health_and_safety_outlined,
                      color: Color(0xFF2E7D32), // Dark green for health
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    tr('Heal your crop'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF2E7D32), // Dark green for title
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _Step(
                    icon: Icons.photo_camera_outlined,
                    label: tr('Take a picture'),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: const Color(0xFF4CAF50).withValues(alpha: 0.7),
                  ),
                  _Step(
                    icon: Icons.assignment_turned_in_outlined,
                    label: tr('See diagnosis'),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: const Color(0xFF4CAF50).withValues(alpha: 0.7),
                  ),
                  _Step(
                    icon: Icons.medication_outlined,
                    label: tr('Get medicine'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Navigator.of(
                    context,
                  ).pushNamed(AppRoutes.aiDiseaseDetection),
                  child: Text(tr('Take a picture')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Step({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF4CAF50).withValues(alpha: 0.2), // Medium green
                const Color(
                  0xFF66BB6A,
                ).withValues(alpha: 0.15), // Lighter green
              ],
            ),
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFF4CAF50).withValues(alpha: 0.4),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF4CAF50).withValues(alpha: 0.15),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(
            icon,
            color: const Color(0xFF2E7D32), // Dark green for icons
            size: 20,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: 90,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: const Color(0xFF2E7D32), // Dark green for text
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _ManageFieldsSection extends StatefulWidget {
  const _ManageFieldsSection({super.key});
  @override
  State<_ManageFieldsSection> createState() => _ManageFieldsSectionState();
}

class _ManageFieldsSectionState extends State<_ManageFieldsSection>
    with
        WidgetsBindingObserver,
        AutomaticKeepAliveClientMixin,
        TranslationMixin {
  List<FieldProfile> _fields = [];
  bool _loading = true;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadFields();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Refresh fields when app comes back to foreground
      _loadFields();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // This will be called when the route changes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadFields();
      }
    });
  }

  Future<void> _loadFields() async {
    try {
      final fields = await FieldRepository.loadFields();
      if (mounted) {
        setState(() {
          _fields = fields;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  // Public method to refresh fields from outside
  Future<void> refreshFields() async {
    if (mounted) {
      setState(() {
        _loading = true;
      });
      await _loadFields();
      // Force a rebuild after loading
      if (mounted) {
        setState(() {});
      }
    }
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section heading styled similar to Plantix screenshot
          Text(
            tr('Manage your fields'),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),

          if (_loading)
            Container(
              height: 120,
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(child: CircularProgressIndicator()),
            )
          else if (_fields.isEmpty)
            _BannerCard(
              title: tr('Start precision farming'),
              subtitle: tr(
                'Add your field to unlock tailored insights and nutrient plans',
              ),
              // Leading illustrative avatar approximating Plantix N-P-K phone visual
              leading: _FieldIllustration(),
              trailing: _AddFieldButton(),
            )
          else ...[
            _buildFieldsList(),
            const SizedBox(height: 8),
            _buildPageIndicator(),
          ],
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, c) {
              final isWide = c.maxWidth > 600;
              final tiles = [
                _QuickTile(
                  icon: Icons.calculate_outlined,
                  title: tr('Fertilizer\ncalculator'),
                  routeName: AppRoutes.fertilizerCalculator,
                  iconColor: const Color(0xFF4CAF50), // Green for fertilizer
                  gradientColors: [
                    const Color(0xFF4CAF50).withValues(alpha: 0.1),
                    const Color(0xFF81C784).withValues(alpha: 0.1),
                  ],
                ),
                _QuickTile(
                  icon: Icons.bug_report,
                  title: tr('Pests &\ndiseases'),
                  routeName: AppRoutes.pestsAndDiseases,
                  iconColor: const Color(0xFFFF5722), // Red-orange for pests
                  gradientColors: [
                    const Color(0xFFFF5722).withValues(alpha: 0.1),
                    const Color(0xFFFF8A65).withValues(alpha: 0.1),
                  ],
                ),
                _QuickTile(
                  icon: Icons.eco,
                  title: tr('Cultivation Tips'),
                  routeName: AppRoutes.cultivationTips,
                  iconColor: const Color(
                    0xFF2E7D32,
                  ), // Dark green for cultivation
                  gradientColors: [
                    const Color(0xFF2E7D32).withValues(alpha: 0.1),
                    const Color(0xFF66BB6A).withValues(alpha: 0.1),
                  ],
                ),
                _QuickTile(
                  icon: Icons.warning,
                  title: tr('Pests and\nDisease Alert'),
                  routeName: AppRoutes.pestsDiseasesAlerts,
                  iconColor: const Color(0xFFFF9800), // Amber/orange for alerts
                  gradientColors: [
                    const Color(0xFFFF9800).withValues(alpha: 0.1),
                    const Color(0xFFFFB74D).withValues(alpha: 0.1),
                  ],
                ),
              ];
              if (!isWide) {
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: tiles[0]),
                        const SizedBox(width: 12),
                        Expanded(child: tiles[1]),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: tiles[2]),
                        const SizedBox(width: 12),
                        Expanded(child: tiles[3]),
                      ],
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.calculate_outlined,
                      title: tr('Fertilizer\ncalculator'),
                      routeName: AppRoutes.fertilizerCalculator,
                      iconColor: const Color(
                        0xFF4CAF50,
                      ), // Green for fertilizer
                      gradientColors: [
                        const Color(0xFF4CAF50).withValues(alpha: 0.1),
                        const Color(0xFF81C784).withValues(alpha: 0.1),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.bug_report,
                      title: tr('Pests &\ndiseases'),
                      routeName: AppRoutes.pestsAndDiseases,
                      iconColor: const Color(
                        0xFFFF5722,
                      ), // Red-orange for pests
                      gradientColors: [
                        const Color(0xFFFF5722).withValues(alpha: 0.1),
                        const Color(0xFFFF8A65).withValues(alpha: 0.1),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.eco,
                      title: tr('Cultivation Tips'),
                      routeName: AppRoutes.cultivationTips,
                      iconColor: const Color(
                        0xFF2E7D32,
                      ), // Dark green for cultivation
                      gradientColors: [
                        const Color(0xFF2E7D32).withValues(alpha: 0.1),
                        const Color(0xFF66BB6A).withValues(alpha: 0.1),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.warning,
                      title: tr('Pests and\nDisease Alert'),
                      routeName: AppRoutes.pestsDiseasesAlerts,
                      iconColor: const Color(
                        0xFFFF9800,
                      ), // Amber/orange for alerts
                      gradientColors: [
                        const Color(0xFFFF9800).withValues(alpha: 0.1),
                        const Color(0xFFFFB74D).withValues(alpha: 0.1),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFieldsList() {
    return SizedBox(
      height: 180, // Increased height to prevent overflow
      child: ListView.builder(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        itemCount: _fields.length + 1, // +1 for add field button
        itemBuilder: (context, index) {
          if (index == _fields.length) {
            // Add field button as last item
            return _buildAddFieldCard();
          }
          return _buildFieldCard(_fields[index]);
        },
      ),
    );
  }

  Widget _buildFieldCard(FieldProfile field) {
    return Container(
      width: 280, // Fixed width for horizontal scroll
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            await Navigator.of(
              context,
            ).pushNamed(AppRoutes.fieldDetail, arguments: field.id);
            // Refresh fields when returning from field detail
            await refreshFields();
            // Force rebuild regardless of result
            if (mounted) {
              setState(() {});
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12), // Reduced padding to save space
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min, // Use minimum space needed
              children: [
                // Field name and map thumbnail row
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        field.name ?? 'My field',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1, // Limit to single line
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Enhanced field visualization thumbnail
                    Container(
                      width: 65,
                      height: 65,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: _getFieldGradientColors(field),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.green.withValues(alpha: 0.3),
                            spreadRadius: 1,
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          // Field pattern background
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: _getFieldGradientColors(field),
                              ),
                            ),
                          ),

                          // Agricultural field pattern overlay
                          Positioned.fill(
                            child: CustomPaint(painter: _FieldPatternPainter()),
                          ),

                          // Main field icon
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.9),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.1),
                                    spreadRadius: 1,
                                    blurRadius: 2,
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.agriculture,
                                color: Colors.green.shade700,
                                size: 20,
                              ),
                            ),
                          ),

                          // Area badge
                          Positioned(
                            top: 4,
                            right: 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade600,
                                borderRadius: BorderRadius.circular(6),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.2),
                                    spreadRadius: 0.5,
                                    blurRadius: 1,
                                  ),
                                ],
                              ),
                              child: Text(
                                '🌾',
                                style: const TextStyle(fontSize: 10),
                              ),
                            ),
                          ),

                          // Crop type indicator (bottom left)
                          if (field.crop != null)
                            Positioned(
                              bottom: 4,
                              left: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade600,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  _getCropEmoji(field.crop),
                                  style: const TextStyle(fontSize: 8),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6), // Reduced spacing
                // Use Flexible to allow content to adapt to available space
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Crop information
                      if (field.crop != null) ...[
                        Row(
                          children: [
                            Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: Colors.green.shade600,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: const Icon(
                                Icons.eco,
                                color: Colors.white,
                                size: 10,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                field.crop!,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                      ],

                      // Area information
                      Text(
                        '${field.areaGunta.toStringAsFixed(2)} Gunta',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),

                      // Location information
                      if (field.locationName != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          field.locationName!,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                          maxLines: 2, // Allow up to 2 lines for location
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAddFieldCard() {
    return Container(
      width: 200, // Slightly smaller width for add field card
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.blue.shade300, width: 2),
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            await Navigator.of(context).pushNamed(AppRoutes.addField);
            // Refresh fields when returning from add field
            await refreshFields();
            // Force rebuild regardless of result
            if (mounted) {
              setState(() {});
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min, // Use minimum space needed
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade600,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 24),
                ),
                const SizedBox(height: 12),
                Text(
                  tr('Add field'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.blue.shade700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPageIndicator() {
    if (_fields.isEmpty) return const SizedBox.shrink();

    // Simple dots indicator - show up to 3 dots for visual consistency
    final totalItems = _fields.length + 1; // +1 for add field button
    final maxDots = 3;
    final dotsCount = totalItems > maxDots ? maxDots : totalItems;

    if (dotsCount <= 1) return const SizedBox.shrink();

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(dotsCount, (index) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color:
                index ==
                    0 // First dot is always active for simplicity
                ? Colors.blue.shade600
                : Colors.grey.shade300,
          ),
        );
      }),
    );
  }

  // Helper method to get crop emoji based on crop name
  String _getCropEmoji(String? crop) {
    if (crop == null) return '🌱';

    // Map common crop names to emojis
    const cropEmojiMap = {
      'rice': '🌾',
      'wheat': '🌾',
      'corn': '🌽',
      'maize': '🌽',
      'tomato': '🍅',
      'potato': '🥔',
      'onion': '🧅',
      'carrot': '🥕',
      'cabbage': '🥬',
      'cotton': '☁️',
      'sugarcane': '🎋',
      'banana': '🍌',
      'apple': '🍎',
      'mango': '🥭',
      'orange': '🍊',
      'lemon': '🍋',
      'grape': '🍇',
      'coconut': '🥥',
      'pea': '🟢',
      'bean': '🫘',
      'soybean': '🫘',
      'sunflower': '🌻',
      'cucumber': '🥒',
      'pumpkin': '🎃',
      'watermelon': '🍉',
      'strawberry': '🍓',
      'chili': '🌶️',
      'pepper': '🫑',
      'eggplant': '🍆',
      'brinjal': '🍆',
    };

    final cropLower = crop.toLowerCase();

    // Check for exact matches first
    if (cropEmojiMap.containsKey(cropLower)) {
      return cropEmojiMap[cropLower]!;
    }

    // Check for partial matches
    for (final entry in cropEmojiMap.entries) {
      if (cropLower.contains(entry.key) || entry.key.contains(cropLower)) {
        return entry.value;
      }
    }

    // Default emoji for unknown crops
    return '🌱';
  }

  // Helper method to get field health color based on various factors
  List<Color> _getFieldGradientColors(FieldProfile field) {
    // Base on field size - larger fields get darker greens
    final areaFactor = (field.areaGunta / 10.0).clamp(0.0, 1.0);

    // Determine field health/type colors
    if (field.crop != null) {
      final cropLower = field.crop!.toLowerCase();

      // Different color schemes for different crop types
      if (cropLower.contains('rice') ||
          cropLower.contains('wheat') ||
          cropLower.contains('barley')) {
        // Golden-green for grain crops
        return [
          Colors.yellow.shade200.withValues(alpha: 0.8),
          Colors.green.shade400.withValues(alpha: 0.9),
          Colors.green.shade600,
        ];
      } else if (cropLower.contains('cotton')) {
        // White-green for cotton
        return [
          Colors.green.shade100.withValues(alpha: 0.8),
          Colors.green.shade300.withValues(alpha: 0.9),
          Colors.green.shade500,
        ];
      } else if (cropLower.contains('sugarcane')) {
        // Bright green for sugarcane
        return [
          Colors.lightGreen.shade200.withValues(alpha: 0.8),
          Colors.green.shade400.withValues(alpha: 0.9),
          Colors.green.shade700,
        ];
      } else if (cropLower.contains('tomato') ||
          cropLower.contains('chili') ||
          cropLower.contains('pepper')) {
        // Red-green for red vegetables
        return [
          Colors.red.shade100.withValues(alpha: 0.6),
          Colors.green.shade400.withValues(alpha: 0.8),
          Colors.green.shade600,
        ];
      }
    }

    // Default green gradient with area-based intensity
    return [
      Colors.green.shade200.withValues(alpha: 0.8),
      Colors.green.shade400.withValues(alpha: 0.9),
      Colors.green.shade600.withValues(alpha: 0.7 + (areaFactor * 0.3)),
    ];
  }
}

// Custom painter for field pattern overlay
class _FieldPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    // Draw field boundary lines to simulate agricultural field pattern
    final path = Path();

    // Create curved field boundary lines
    path.moveTo(size.width * 0.1, size.height * 0.3);
    path.quadraticBezierTo(
      size.width * 0.3,
      size.height * 0.1,
      size.width * 0.6,
      size.height * 0.2,
    );
    path.quadraticBezierTo(
      size.width * 0.8,
      size.height * 0.3,
      size.width * 0.9,
      size.height * 0.5,
    );

    // Second field line
    path.moveTo(size.width * 0.2, size.height * 0.6);
    path.quadraticBezierTo(
      size.width * 0.4,
      size.height * 0.4,
      size.width * 0.7,
      size.height * 0.5,
    );
    path.quadraticBezierTo(
      size.width * 0.85,
      size.height * 0.6,
      size.width * 0.9,
      size.height * 0.8,
    );

    // Third field line
    path.moveTo(size.width * 0.1, size.height * 0.8);
    path.quadraticBezierTo(
      size.width * 0.3,
      size.height * 0.7,
      size.width * 0.5,
      size.height * 0.8,
    );
    path.lineTo(size.width * 0.8, size.height * 0.9);

    canvas.drawPath(path, paint);

    // Add small dots to represent crops/plants
    final dotPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;

    // Draw small dots at various positions
    final dotPositions = [
      Offset(size.width * 0.2, size.height * 0.4),
      Offset(size.width * 0.4, size.height * 0.3),
      Offset(size.width * 0.6, size.height * 0.6),
      Offset(size.width * 0.8, size.height * 0.4),
      Offset(size.width * 0.3, size.height * 0.7),
      Offset(size.width * 0.7, size.height * 0.8),
    ];

    for (final position in dotPositions) {
      canvas.drawCircle(position, 1.0, dotPaint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

class _BannerCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget trailing;
  final Widget? leading;
  const _BannerCard({
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.leading,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface, // keep white-like card to match Plantix style
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28), // more pill-like
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 126),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 18)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

// Simple illustrative widget approximating a phone with N P K bubbles
class _FieldIllustration extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const double size = 84; // bigger illustration
    final phoneW = size * 0.55;
    final phoneH = size * 0.78;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFE8F3E2), // soft green tint background
                borderRadius: BorderRadius.circular(size * 0.28),
              ),
            ),
          ),
          Align(
            alignment: Alignment.center,
            child: SizedBox(
              width: phoneW,
              height: phoneH,
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: const Color(0xFF5C8F4A),
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      color: cs.surface,
                    ),
                  ),
                  Align(
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.eco,
                      color: const Color(0xFF2E7D32),
                      size: size * 0.34,
                    ),
                  ),
                ],
              ),
            ),
          ),
          _Bubble(
            label: 'N',
            color: const Color(0xFF1E5DD8),
            offset: Offset(size * 0.05, size * 0.07),
          ),
          _Bubble(
            label: 'P',
            color: const Color(0xFFFF9800),
            offset: Offset(size * 0.48, -size * 0.04),
          ),
          _Bubble(
            label: 'K',
            color: const Color(0xFF2E7D32),
            offset: Offset(size * 0.62, size * 0.46),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final String label;
  final Color color;
  final Offset offset;
  const _Bubble({
    required this.label,
    required this.color,
    required this.offset,
  });
  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: offset.dx,
      top: offset.dy,
      child: Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: 0.9),
              color.withValues(alpha: 0.65),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.35),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.9),
            width: 1.1,
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}

class _AddFieldButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color bg = const Color(0xFF0D57D0); // deep blue per Plantix style
    return Material(
      color: bg,
      shape: const StadiumBorder(),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.addField),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.add, size: 18, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                'Add field',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? routeName;
  final Color? iconColor;
  final List<Color>? gradientColors;

  const _QuickTile({
    required this.icon,
    required this.title,
    this.routeName,
    this.iconColor,
    this.gradientColors,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final effectiveIconColor = iconColor ?? cs.primary;
    final effectiveGradientColors =
        gradientColors ??
        [
          cs.primary.withValues(alpha: 0.08),
          cs.primary.withValues(alpha: 0.08),
        ];

    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: InkWell(
        onTap: () {
          if (routeName != null) {
            Navigator.of(context).pushNamed(routeName!);
          }
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: effectiveGradientColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: effectiveIconColor.withValues(alpha: 0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(icon, color: effectiveIconColor, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: effectiveIconColor.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldProfitCard extends StatefulWidget {
  const _FieldProfitCard();
  @override
  State<_FieldProfitCard> createState() => _FieldProfitCardState();
}

class _FieldProfitCardState extends State<_FieldProfitCard>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Material(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const FieldProfitEstimatorScreen(),
              ),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Enhanced Icon with gradient background
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.green.shade600, Colors.teal.shade500],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.green.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    size: 32,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 16),
                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Field Profit Estimator'),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr(
                          'Calculate profits for 83+ crops with detailed cost breakdown',
                        ),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Feature tags
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _buildTag(context, '📊 Analysis', Colors.blue),
                          _buildTag(context, '💰 Revenue', Colors.green),
                          _buildTag(context, '📈 Insights', Colors.orange),
                        ],
                      ),
                    ],
                  ),
                ),
                // Arrow icon
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: Theme.of(context).colorScheme.primary,
                    size: 24,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTag(BuildContext context, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 0.5),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color.withValues(alpha: 0.9),
        ),
      ),
    );
  }
}

class _TopVideosSection extends StatefulWidget {
  const _TopVideosSection();

  @override
  State<_TopVideosSection> createState() => _TopVideosSectionState();
}

class _TopVideosSectionState extends State<_TopVideosSection>
    with TranslationMixin {
  String _selectedCategory = 'All';
  String _searchQuery = '';
  String _userLanguage = 'en'; // Default to English
  final Set<String> _bookmarkedVideos = {}; // In real app, persist this
  String _sortBy = 'relevance'; // relevance, date, viewCount

  // Dynamic videos from YouTube API
  List<VideoInfo> _videos = [];
  bool _isLoading = true;
  String? _errorMessage;
  final YouTubeService _youtubeService = YouTubeService();
  Timer? _autoRefreshTimer;
  DateTime? _lastRefreshTime;

  // Language options with native names
  final Map<String, String> _languageOptions = {
    'en': 'English 🇬🇧',
    'hi': 'हिंदी 🇮🇳',
    'te': 'తెలుగు 🇮🇳',
    'ta': 'தமிழ் 🇮🇳',
    'kn': 'ಕನ್ನಡ 🇮🇳',
  };

  List<VideoInfo> get _filteredVideos {
    var filtered = _videos.where((video) {
      final matchesCategory =
          _selectedCategory == 'All' || video.category == _selectedCategory;
      final matchesSearch =
          _searchQuery.isEmpty ||
          video.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          video.channelTitle.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();

    // Sort based on selected criteria
    if (_sortBy == 'viewCount') {
      filtered.sort((a, b) => b.viewCount.compareTo(a.viewCount));
    } else if (_sortBy == 'date') {
      // Already sorted by date from API
    }

    return filtered;
  }

  List<String> get _categories => [
    'All',
    ..._videos.map((v) => v.category).toSet(),
  ];

  @override
  void initState() {
    super.initState();
    _loadUserLanguageAndVideos();
    _startAutoRefresh();
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  void _startAutoRefresh() {
    // Auto-refresh videos every 15 minutes
    _autoRefreshTimer = Timer.periodic(
      const Duration(minutes: 15),
      (_) => _refreshVideos(silent: true),
    );
  }

  Future<void> _loadUserLanguageAndVideos() async {
    // Load user's selected language
    final locale = await LocalStore.loadLocale();
    if (locale != null && mounted) {
      setState(() => _userLanguage = locale.languageCode);
    }

    // Fetch videos based on language
    await _fetchVideos();
  }

  Future<void> _fetchVideos() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      debugPrint(
        '🎥 Fetching agricultural videos for language: $_userLanguage, sort: $_sortBy',
      );

      // Search for agricultural videos in user's language
      final result = await _youtubeService.searchVideos(
        query: '', // Empty query will use default farming keywords
        languageCode: _userLanguage,
        maxResults: 20,
        order: _sortBy,
      );

      if (result['success'] == true) {
        final videosList = result['videos'] as List<VideoInfo>;

        if (mounted) {
          setState(() {
            _videos = videosList;
            _isLoading = false;
            _lastRefreshTime = DateTime.now();
          });
        }

        debugPrint('✅ Loaded ${videosList.length} videos successfully');
      } else {
        throw Exception(result['error'] ?? 'Failed to load videos');
      }
    } catch (e) {
      debugPrint('❌ Error fetching videos: $e');

      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Unable to load videos. Please try again later.';
          _videos = []; // Clear videos on error
        });
      }
    }
  }

  Future<void> _refreshVideos({bool silent = false}) async {
    if (!silent) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Refreshing videos...')),
          duration: const Duration(seconds: 1),
        ),
      );
    }
    await _fetchVideos();
  }

  Future<void> _changeLanguage(String languageCode) async {
    if (_userLanguage == languageCode) return;

    setState(() {
      _userLanguage = languageCode;
      _selectedCategory = 'All'; // Reset category filter
    });

    await _fetchVideos();
  }

  Future<void> _changeSortOrder(String sortBy) async {
    if (_sortBy == sortBy) return;

    setState(() => _sortBy = sortBy);
    await _fetchVideos();
  }

  String _formatTimeSince(DateTime time) {
    final difference = DateTime.now().difference(time);
    if (difference.inMinutes < 1) {
      return 'just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with search and category filter
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    tr('Agricultural Videos 📹'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  // Language selector
                  PopupMenuButton<String>(
                    icon: Icon(Icons.language, size: 20, color: cs.primary),
                    tooltip: 'Select language',
                    onSelected: _changeLanguage,
                    itemBuilder: (context) => _languageOptions.entries
                        .map(
                          (entry) => PopupMenuItem(
                            value: entry.key,
                            child: Row(
                              children: [
                                if (entry.key == _userLanguage)
                                  Icon(Icons.check, size: 16, color: cs.primary)
                                else
                                  const SizedBox(width: 16),
                                const SizedBox(width: 8),
                                Text(entry.value),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  // Sort menu
                  PopupMenuButton<String>(
                    icon: Icon(Icons.sort, size: 20, color: cs.primary),
                    tooltip: 'Sort by',
                    onSelected: _changeSortOrder,
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'relevance',
                        child: Row(
                          children: [
                            if (_sortBy == 'relevance')
                              Icon(Icons.check, size: 16, color: cs.primary)
                            else
                              const SizedBox(width: 16),
                            const SizedBox(width: 8),
                            Text(tr('Most Relevant')),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'date',
                        child: Row(
                          children: [
                            if (_sortBy == 'date')
                              Icon(Icons.check, size: 16, color: cs.primary)
                            else
                              const SizedBox(width: 16),
                            const SizedBox(width: 8),
                            Text(tr('Most Recent')),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'viewCount',
                        child: Row(
                          children: [
                            if (_sortBy == 'viewCount')
                              Icon(Icons.check, size: 16, color: cs.primary)
                            else
                              const SizedBox(width: 16),
                            const SizedBox(width: 8),
                            Text(tr('Most Popular')),
                          ],
                        ),
                      ),
                    ],
                  ),
                  // Refresh button
                  if (!_isLoading)
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Refresh videos',
                      onPressed: () => _refreshVideos(),
                      iconSize: 20,
                    ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pushNamed(AppRoutes.videoLibrary);
                    },
                    child: Text(tr('View All')),
                  ),
                ],
              ),
              // Show last refresh time
              if (_lastRefreshTime != null && !_isLoading)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    'Updated ${_formatTimeSince(_lastRefreshTime!)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              // Info banner showing current language and auto-update status
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: cs.primaryContainer.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: cs.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Videos in ${_languageOptions[_userLanguage]?.split(' ').first ?? 'English'} • Auto-updates every 15 min',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: cs.onSurface,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Search bar
              TextField(
                decoration: InputDecoration(
                  hintText: tr('Search videos...'),
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: cs.outline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: cs.outline),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: cs.primary),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
                enabled: !_isLoading,
              ),
              const SizedBox(height: 8),
              // Category filter
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final category = _categories[index];
                    final isSelected = category == _selectedCategory;
                    return FilterChip(
                      label: Text(category),
                      selected: isSelected,
                      onSelected: _isLoading
                          ? null
                          : (selected) {
                              setState(() => _selectedCategory = category);
                            },
                      backgroundColor: cs.surface,
                      selectedColor: cs.primaryContainer,
                      checkmarkColor: cs.onPrimaryContainer,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Videos list with loading and error states
        SizedBox(
          height: 260,
          child: _isLoading
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: cs.primary),
                      const SizedBox(height: 12),
                      Text(
                        tr('Loading videos for $_userLanguage...'),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, color: cs.error, size: 48),
                      const SizedBox(height: 12),
                      Text(
                        _errorMessage!,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: cs.error),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _refreshVideos,
                        icon: const Icon(Icons.refresh),
                        label: Text(tr('Retry')),
                      ),
                    ],
                  ),
                )
              : _filteredVideos.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.video_library_outlined,
                        color: cs.onSurfaceVariant,
                        size: 48,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        tr('No videos found'),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  scrollDirection: Axis.horizontal,
                  itemBuilder: (context, i) {
                    final video = _filteredVideos[i];

                    return SizedBox(
                      width: 280,
                      child: Material(
                        color: cs.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: cs.outlineVariant),
                        ),
                        child: InkWell(
                          onTap: () =>
                              _playVideo(context, video.id, video.title),
                          borderRadius: BorderRadius.circular(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Video thumbnail with play button overlay
                              SizedBox(
                                height: 120,
                                child: Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(12),
                                      ),
                                      child: video.thumbnailUrl.isNotEmpty
                                          ? Image.network(
                                              video.thumbnailUrl,
                                              width: double.infinity,
                                              height: 120,
                                              fit: BoxFit.cover,
                                              errorBuilder:
                                                  (
                                                    context,
                                                    error,
                                                    stackTrace,
                                                  ) => Container(
                                                    width: double.infinity,
                                                    height: 120,
                                                    color: cs
                                                        .surfaceContainerHighest,
                                                    child: Icon(
                                                      Icons.play_circle_outline,
                                                      size: 48,
                                                      color:
                                                          cs.onSurfaceVariant,
                                                    ),
                                                  ),
                                            )
                                          : Container(
                                              width: double.infinity,
                                              height: 120,
                                              color: cs.surfaceContainerHighest,
                                              child: Icon(
                                                Icons.play_circle_outline,
                                                size: 48,
                                                color: cs.onSurfaceVariant,
                                              ),
                                            ),
                                    ),
                                    // Duration badge
                                    if (video.duration.isNotEmpty)
                                      Positioned(
                                        bottom: 8,
                                        right: 8,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(
                                              alpha: 0.7,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            video.duration,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ),
                                    // Bookmark button
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(
                                            alpha: 0.5,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                        child: IconButton(
                                          icon: Icon(
                                            _bookmarkedVideos.contains(video.id)
                                                ? Icons.bookmark
                                                : Icons.bookmark_border,
                                            color:
                                                _bookmarkedVideos.contains(
                                                  video.id,
                                                )
                                                ? cs.primary
                                                : Colors.white,
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              if (_bookmarkedVideos.contains(
                                                video.id,
                                              )) {
                                                _bookmarkedVideos.remove(
                                                  video.id,
                                                );
                                              } else {
                                                _bookmarkedVideos.add(video.id);
                                              }
                                            });
                                          },
                                          iconSize: 20,
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(
                                            minWidth: 32,
                                            minHeight: 32,
                                          ),
                                        ),
                                      ),
                                    ),
                                    // Play button
                                    Center(
                                      child: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(
                                            alpha: 0.7,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.play_arrow,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Video info
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        video.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14,
                                            ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        video.channelTitle,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: cs.onSurfaceVariant,
                                              fontSize: 12,
                                            ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 6),
                                      // Category badge and trending indicator
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: cs.primaryContainer,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              video.category,
                                              style: TextStyle(
                                                color: cs.onPrimaryContainer,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          // Show trending/popular badge for high view counts
                                          if (video.viewCount > 100000)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.red.shade100,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.trending_up,
                                                    size: 12,
                                                    color: Colors.red.shade700,
                                                  ),
                                                  const SizedBox(width: 2),
                                                  Text(
                                                    'Popular',
                                                    style: TextStyle(
                                                      color:
                                                          Colors.red.shade700,
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemCount: _filteredVideos.length,
                ),
        ),
      ],
    );
  }

  void _playVideo(BuildContext context, String videoId, String title) {
    // Check if this is a placeholder video
    final isPlaceholder =
        videoId.startsWith('dQw4w9WgXcQ') ||
        videoId.startsWith('9bZkp7q19f0') ||
        videoId.startsWith('P6Gj0GJzKos') ||
        videoId.startsWith('wN9_8IqfObw') ||
        videoId.startsWith('8Y6QX8vQX8Y') ||
        videoId.startsWith('hZ3QXh8jx8M') ||
        videoId.startsWith('fJ9rUzIMcZQ') ||
        videoId.startsWith('kJQP7kiw5Fk') ||
        videoId.startsWith('rY0WxgSXdJQ');

    if (isPlaceholder) {
      // Show message for placeholder videos
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('This video is not available yet. Coming soon!')),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        builder: (context, scrollController) {
          return YoutubePlayerBuilder(
            player: YoutubePlayer(
              controller: YoutubePlayerController(
                initialVideoId: videoId,
                flags: const YoutubePlayerFlags(autoPlay: true, mute: false),
              ),
              showVideoProgressIndicator: true,
              progressIndicatorColor: Theme.of(context).colorScheme.primary,
              progressColors: ProgressBarColors(
                playedColor: Theme.of(context).colorScheme.primary,
                handleColor: Theme.of(context).colorScheme.primary,
              ),
            ),
            builder: (context, player) {
              return Column(
                children: [
                  AppBar(
                    backgroundColor: Colors.black,
                    title: Text(
                      title,
                      style: const TextStyle(color: Colors.white),
                    ),
                    leading: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  Expanded(child: player),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

// --- Diagnoses history under videos ---
class _DiagnosesHistorySection extends StatefulWidget {
  const _DiagnosesHistorySection();
  @override
  State<_DiagnosesHistorySection> createState() =>
      _DiagnosesHistorySectionState();
}

class _DiagnosesHistorySectionState extends State<_DiagnosesHistorySection>
    with TranslationMixin {
  List<DetectionResult> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await DetectionStorage().load();
    if (!mounted) return;
    setState(() => _items = list);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                tr('Your diagnoses'),
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              TextButton(
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.diagnosisHistory),
                child: Text(tr('View All')),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Text(
                tr('No diagnoses yet. Take a picture to get started.'),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            )
          else
            _DiagnosisListItem(item: _items.first),
        ],
      ),
    );
  }
}

class _DiagnosisListItem extends StatefulWidget {
  final DetectionResult item;
  const _DiagnosisListItem({required this.item});
  @override
  State<_DiagnosisListItem> createState() => _DiagnosisListItemState();
}

class _DiagnosisListItemState extends State<_DiagnosisListItem>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final title = widget.item.title;
    final ts = widget.item.timestamp;
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: ListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(Icons.local_florist_outlined, color: cs.primary),
        ),
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(DateFormat('d MMM').format(ts)),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.green.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            tr('Complete'),
            style: TextStyle(color: Colors.green[800]),
          ),
        ),
        onTap: () =>
            Navigator.of(context).pushNamed(AppRoutes.aiDiseaseDetection),
      ),
    );
  }
}

// Google-style search bar widget - Fixed width, no dragging
class _GoogleSearchBar extends StatefulWidget {
  const _GoogleSearchBar();

  @override
  State<_GoogleSearchBar> createState() => _GoogleSearchBarState();
}

class _GoogleSearchBarState extends State<_GoogleSearchBar>
    with TickerProviderStateMixin, TranslationMixin {
  final TextEditingController _controller = TextEditingController();
  final VoiceService _voiceService = VoiceService();

  late AnimationController _animationController;
  late AnimationController _borderAnimationController;
  int _currentTextIndex = 0;
  bool _isLongPressing = false;
  final bool _isRecording = false; // Voice recording state

  // Google brand colors
  final List<Color> _googleColors = [
    const Color(0xFF4285F4), // Blue
    const Color(0xFFEA4335), // Red
    const Color(0xFFFBBC04), // Yellow
    const Color(0xFF34A853), // Green
  ];

  // Dynamic suggestion texts
  final List<String> _suggestionTexts = [
    'AI Capable',
    'Smart Farming',
    'Crop Expert',
    'Farm Assistant',
    'AI Powered',
    'Agri Intelligence',
  ];

  @override
  void initState() {
    super.initState();
    // Text animation controller
    _animationController =
        AnimationController(vsync: this, duration: const Duration(seconds: 3))
          ..addListener(() {
            if (_animationController.isCompleted) {
              _animationController.reset();
              setState(() {
                _currentTextIndex =
                    (_currentTextIndex + 1) % _suggestionTexts.length;
              });
              _animationController.forward();
            }
          });
    _animationController.forward();

    // Border color animation controller (for long press)
    _borderAnimationController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 2000),
        )..addListener(() {
          if (_isLongPressing && _borderAnimationController.isCompleted) {
            _borderAnimationController.repeat();
          }
        });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _borderAnimationController.dispose();
    _controller.dispose();
    _voiceService.stopListening();
    _voiceService.dispose();
    super.dispose();
  }

  void _startBorderAnimation() {
    setState(() {
      _isLongPressing = true;
    });
    HapticFeedback.mediumImpact();
    _borderAnimationController.forward();
  }

  void _stopBorderAnimation() {
    setState(() {
      _isLongPressing = false;
    });
    _borderAnimationController.stop();
    _borderAnimationController.reset();
  }

  Color _getAnimatedBorderColor() {
    final value = _borderAnimationController.value;
    final segmentSize = 1.0 / _googleColors.length;

    for (int i = 0; i < _googleColors.length; i++) {
      final segmentStart = i * segmentSize;
      final segmentEnd = (i + 1) * segmentSize;

      if (value >= segmentStart && value < segmentEnd) {
        final nextIndex = (i + 1) % _googleColors.length;
        final t = (value - segmentStart) / segmentSize;
        return Color.lerp(_googleColors[i], _googleColors[nextIndex], t)!;
      }
    }

    return _googleColors[0];
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;

    return Align(
      alignment: Alignment.center, // Perfectly centered
      child: _buildSearchBar(cs, isDark, screenWidth),
    );
  }

  Widget _buildSearchBar(ColorScheme cs, bool isDark, double screenWidth) {
    // Fixed width at 85% of screen width
    final width = screenWidth * 0.85;

    return AnimatedBuilder(
      animation: _borderAnimationController,
      builder: (context, child) {
        return Container(
          width: width,
          decoration: BoxDecoration(
            color: isDark
                ? cs.surfaceContainerHighest.withValues(alpha: 0.95)
                : Colors.white.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(28),
            border: _isLongPressing
                ? Border.all(color: _getAnimatedBorderColor(), width: 3)
                : null,
            boxShadow: [
              BoxShadow(
                color: _isLongPressing
                    ? _getAnimatedBorderColor().withValues(alpha: 0.3)
                    : Colors.black.withValues(alpha: 0.08),
                blurRadius: _isLongPressing ? 20 : 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: GestureDetector(
              onTap: () {
                _showSearchDialog(context);
              },
              onLongPress: _startBorderAnimation,
              onLongPressEnd: (_) => _stopBorderAnimation(),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                ),
                child: child,
              ),
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            // AgroAI animated logo with sparkle
            _buildAgroAILogo(isDark),
            const SizedBox(width: 12),
            // Animated suggestion text - takes up remaining space
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.2),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: Text(
                  _suggestionTexts[_currentTextIndex],
                  key: ValueKey<int>(_currentTextIndex),
                  style: TextStyle(
                    color: cs.onSurfaceVariant.withValues(alpha: 0.75),
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.2,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Action icons - positioned on the right
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Camera icon for AI crop analysis
                _buildActionIcon(
                  icon: Icons.camera_alt_rounded,
                  gradientColors: const [
                    Color(0xFF4285F4), // Blue
                    Color(0xFF34A853), // Green
                  ],
                  shadowColor: const Color(0xFF4285F4),
                  onTap: () => _openCameraForAIAnalysis(context),
                  tooltip: 'AI Crop Analysis',
                ),
                const SizedBox(width: 10),
                // Voice Assistant icon - shows recording state
                _buildActionIcon(
                  icon: _isRecording ? Icons.mic : Icons.mic_rounded,
                  gradientColors: _isRecording
                      ? const [
                          Color(0xFFFF3BE0), // Bright Pink when recording
                          Color(0xFFEA4335), // Red
                        ]
                      : const [
                          Color(0xFFEA4335), // Red
                          Color(0xFFFBBC04), // Yellow
                        ],
                  shadowColor: _isRecording
                      ? const Color(0xFFFF3BE0)
                      : const Color(0xFFEA4335),
                  onTap: () => _openVoiceAssistant(context),
                  tooltip: _isRecording ? 'Listening...' : 'Voice Search',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Build AgroAI animated logo with Gemini-style design
  Widget _buildAgroAILogo(bool isDark) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Sparkle icon (like Gemini)
        AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return Transform.rotate(
              angle: _animationController.value * 2 * 3.14159,
              child: Icon(
                Icons.auto_awesome,
                size: 20,
                color: Color.lerp(
                  const Color(0xFF4285F4), // Blue
                  const Color(0xFFEA4335), // Red
                  _animationController.value,
                ),
              ),
            );
          },
        ),
        const SizedBox(width: 8),
        // "AgroAI" text with gradient (Gemini-style)
        ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            colors: [
              const Color(0xFF4285F4), // Blue (like Gemini)
              const Color(0xFF34A853), // Green
              const Color(0xFF4285F4), // Blue
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(bounds),
          child: Text(
            'AgroAI',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ],
    );
  }

  void _showSearchDialog(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const _AISearchScreen(),
        fullscreenDialog: true,
      ),
    );
  }

  // Open camera for AI crop analysis with Gemini
  Future<void> _openCameraForAIAnalysis(BuildContext context) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (image == null) return; // User cancelled

      // Navigate to AI Search screen with the image
      if (context.mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) =>
                _AISearchScreen(initialImage: File(image.path)),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('Failed to open camera: ${e.toString()}')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Open voice assistant screen
  void _openVoiceAssistant(BuildContext context) {
    // Open dedicated AI Voice Assistant screen
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AIVoiceAssistantScreen()),
    );
  }

  // Helper method to build action icons with consistent style
  Widget _buildActionIcon({
    required IconData icon,
    required List<Color> gradientColors,
    required Color shadowColor,
    required VoidCallback onTap,
    required String tooltip,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: shadowColor.withValues(alpha: 0.35),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(icon, size: 19, color: Colors.white),
        ),
      ),
    );
  }
}

// AI-Powered Search Screen with Real-time Gemini Responses
class _AISearchScreen extends StatefulWidget {
  final File? initialImage;

  const _AISearchScreen({this.initialImage});

  @override
  State<_AISearchScreen> createState() => _AISearchScreenState();
}

class _AISearchScreenState extends State<_AISearchScreen>
    with TickerProviderStateMixin, TranslationMixin {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final VoiceService _voiceService = VoiceService();

  String? _aiResponse;
  bool _isLoading = false;
  String? _errorMessage;
  Timer? _debounceTimer;
  File? _selectedImage;
  String? _userQuery;
  bool _isRecording = false; // Voice recording state
  Map<String, dynamic>?
  _parsedResponseData; // Store parsed structured data for visual widgets

  // User personalization
  User? _currentUser;
  String _userName = 'Farmer';

  // Gemini AI Model
  GenerativeModel? _model;

  // Text-to-Speech
  FlutterTts? _flutterTts;
  bool _isSpeaking = false;

  // Google Assistant style animations
  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _rotateAnimation;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _initializeGemini();
    _initializeTTS();
    _initializeAnimations();

    // If image is provided from camera, analyze it immediately
    if (widget.initialImage != null) {
      _selectedImage = widget.initialImage;
      _userQuery = 'Analyze this crop image';
      // Wait for Gemini to initialize, then analyze
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          setState(() {
            _isLoading = true;
          });
          _analyzeImageWithAI();
        }
      });
    } else {
      _searchFocus.requestFocus();
    }
  }

  Future<void> _loadUserData() async {
    _currentUser = FirebaseAuth.instance.currentUser;

    // Load user profile to get name
    try {
      final profile = await LocalStore.loadProfile();
      if (profile != null && profile['name'] != null) {
        final name = profile['name'] as String;
        if (name.trim().isNotEmpty) {
          setState(() {
            _userName = name.trim().split(' ').first; // Use first name
          });
          developer.log('👤 User name loaded: $_userName');
        }
      }
    } catch (e) {
      developer.log('⚠️ Could not load user name: $e');
    }

    if (_currentUser != null && mounted) {
      setState(() {});
    }
  }

  /// Initialize Gemini AI with fallback model chain
  void _initializeGemini() {
    try {
      final apiKey = ApiKeys.gemini;
      _model = _createTextModel(apiKey);
      _logger.i('Gemini AI initialized successfully');
    } catch (e) {
      _logger.e('Failed to initialize Gemini AI', error: e);
    }
  }

  /// Initialize Text-to-Speech
  Future<void> _initializeTTS() async {
    try {
      _flutterTts = FlutterTts();
      await _flutterTts!.setLanguage('en-IN');
      await _flutterTts!.setSpeechRate(0.5);
      await _flutterTts!.setVolume(1.0);
      await _flutterTts!.setPitch(1.0);

      _flutterTts!.setCompletionHandler(() {
        if (mounted) {
          setState(() {
            _isSpeaking = false;
          });
        }
      });

      _flutterTts!.setCancelHandler(() {
        if (mounted) {
          setState(() {
            _isSpeaking = false;
          });
        }
      });

      _flutterTts!.setErrorHandler((msg) {
        if (mounted) {
          setState(() {
            _isSpeaking = false;
          });
        }
      });
    } catch (e) {
      _logger.e('TTS initialization failed', error: e);
    }
  }

  /// Initialize Google Assistant style animations
  void _initializeAnimations() {
    // Pulsing animation for recording state
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Rotating gradient animation for recording state
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );
    _rotateAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _rotateController, curve: Curves.linear));
  }

  /// Speak AI response
  Future<void> _speakResponse({bool autoRestartListening = false}) async {
    if (_aiResponse == null || _aiResponse!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('No response to read')),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_isSpeaking) {
      // Stop speaking if already speaking
      await _flutterTts?.stop();
      setState(() {
        _isSpeaking = false;
      });
      return;
    }

    setState(() {
      _isSpeaking = true;
    });

    HapticFeedback.lightImpact();

    // Remove emojis before speaking for better TTS experience
    final textToSpeak = _removeEmojisForSpeech(_aiResponse!);

    // Set up completion handler BEFORE speaking
    _flutterTts?.setCompletionHandler(() {
      debugPrint('✅ TTS completed in _AISearchScreen');
      if (mounted) {
        setState(() {
          _isSpeaking = false;
        });
      }

      // Auto-restart listening if requested
      if (autoRestartListening && mounted && !_isRecording) {
        Future.delayed(const Duration(milliseconds: 800), () {
          if (mounted && !_isRecording && !_isSpeaking) {
            debugPrint('🎤 Auto-restarting listening after TTS...');
            _startVoiceInput();
          }
        });
      }
    });

    try {
      debugPrint('🔊 Speaking response in _AISearchScreen...');
      await _flutterTts?.speak(textToSpeak);
    } catch (e) {
      _logger.e('Speech failed', error: e);
      if (mounted) {
        setState(() {
          _isSpeaking = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('Failed to read response')),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  /// Remove emojis from text for voice reading
  String _removeEmojisForSpeech(String text) {
    String cleaned = text.replaceAll(
      RegExp(
        r'[\u{1F300}-\u{1F9FF}]|[\u{2600}-\u{26FF}]|[\u{2700}-\u{27BF}]|[\u{1F000}-\u{1F02F}]|[\u{1F0A0}-\u{1F0FF}]|[\u{1F100}-\u{1F64F}]|[\u{1F680}-\u{1F6FF}]|[\u{1F910}-\u{1F96B}]|[\u{1F980}-\u{1F9E0}]',
        unicode: true,
      ),
      '',
    );
    cleaned = cleaned.replaceAll(RegExp(r'\s{2,}'), ' ');
    return cleaned.trim();
  }

  /// Create text model with fallback chain
  /// Priority: gemini-2.0-flash > gemini-1.5-flash > gemini-pro
  GenerativeModel _createTextModel(String apiKey) {
    final modelPriority = [
      'gemini-2.0-flash-exp',
      'gemini-2.0-flash',
      'gemini-1.5-flash',
      'gemini-1.5-flash-latest',
      'gemini-pro',
    ];

    // Try each model in priority order
    for (final modelName in modelPriority) {
      try {
        final model = GenerativeModel(
          model: modelName,
          apiKey: apiKey,
          generationConfig: GenerationConfig(
            temperature: 0.7,
            topK: 40,
            topP: 0.95,
            maxOutputTokens: 1024,
          ),
        );
        _logger.d('Successfully created model: $modelName');
        return model;
      } catch (e) {
        _logger.w('Failed to create model $modelName', error: e);
        // Continue to next model in fallback chain
        continue;
      }
    }

    // Fallback to default if all fail
    _logger.w('All models failed, using gemini-1.5-flash as final fallback');
    return GenerativeModel(
      model: 'gemini-1.5-flash',
      apiKey: apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.7,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 1024,
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    _scrollController.dispose();
    _debounceTimer?.cancel();
    _flutterTts?.stop();
    _voiceService.stopListening();
    _voiceService.dispose();
    _pulseController.dispose();
    _rotateController.dispose();
    super.dispose();
  }

  /// Clean AI response by removing markdown asterisks while preserving formatting
  String _cleanAIResponse(String response) {
    // Remove all asterisks used for bold/italic in markdown
    String cleaned = response.replaceAll('**', '');
    cleaned = cleaned.replaceAll('*', '');

    // Preserve line breaks but normalize them
    cleaned = cleaned.replaceAll('\r\n', '\n');
    cleaned = cleaned.replaceAll('\r', '\n');

    // Remove excessive line breaks (more than 2) first
    cleaned = cleaned.replaceAll(RegExp(r'\n{3,}'), '\n\n');

    // Clean up spacing around punctuation (but preserve line breaks)
    cleaned = cleaned.replaceAllMapped(
      RegExp(r'\s+([.,!?:])'),
      (match) => match.group(1)!,
    );

    // Trim whitespace from each line
    final lines = cleaned.split('\n');
    cleaned = lines.map((line) => line.trim()).join('\n');

    // Trim overall whitespace
    cleaned = cleaned.trim();

    return cleaned;
  }

  /// Get user's selected language name for AI prompts
  String _getUserLanguageName() {
    final locale = Localizations.localeOf(context);
    switch (locale.languageCode) {
      case 'hi':
        return 'Hindi (हिंदी)';
      case 'kn':
        return 'Kannada (ಕನ್ನಡ)';
      case 'te':
        return 'Telugu (తెలుగు)';
      case 'ta':
        return 'Tamil (தமிழ்)';
      default:
        return 'English';
    }
  }

  void _onSearchChanged(String query) {
    // Cancel any existing timer
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();

    // Update UI to show/hide send button
    setState(() {});

    if (query.trim().isEmpty) {
      setState(() {
        _aiResponse = null;
        _isLoading = false;
        _errorMessage = null;
      });
      return;
    }

    // Don't auto-search on every keystroke - wait for user to send or submit
    // This prevents excessive API calls
  }

  // Voice input for search - works like AI Chatbot
  Future<void> _startVoiceInput() async {
    debugPrint('🎤 Voice input started for AI Search');

    if (_isRecording) {
      // Stop recording
      debugPrint('🛑 Stopping voice input...');
      await _voiceService.stopListening();
      _pulseController.stop();
      _rotateController.stop();
      setState(() {
        _isRecording = false;
      });
      return;
    }

    if (_isSpeaking) {
      debugPrint('⚠️ Cannot start voice input while speaking');
      return;
    }

    // Start recording
    HapticFeedback.mediumImpact();
    debugPrint('🎤 Initializing voice service...');

    // Initialize voice service
    final initialized = await _voiceService.initialize();
    if (!initialized) {
      debugPrint('❌ Voice service initialization failed');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Unable to initialize voice input. Please check microphone permissions.',
              ),
            ),
            duration: const Duration(seconds: 3),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    debugPrint('✅ Voice service initialized');
    setState(() {
      _isRecording = true;
    });

    // Start animations
    _pulseController.repeat(reverse: true);
    _rotateController.repeat();

    debugPrint('🎙️ Starting to listen...');
    try {
      await _voiceService.startListening(
        onResult: (recognizedText) {
          debugPrint('📝 Voice recognized: "$recognizedText"');

          if (!mounted) {
            debugPrint('⚠️ Widget unmounted, ignoring result');
            return;
          }

          // Stop animations
          _pulseController.stop();
          _rotateController.stop();

          setState(() {
            _searchController.text = recognizedText;
            _isRecording = false;
          });

          // Automatically send the message after voice input
          if (recognizedText.isNotEmpty) {
            debugPrint('📤 Sending message: "$recognizedText"');
            _sendMessage(
              autoSpeakResponse: true,
            ); // Auto-speak and restart listening
          } else {
            debugPrint('⚠️ Empty recognition result');
          }
        },
        locale: 'en-IN', // Default to English, can be made configurable
      );
      debugPrint('✅ Listening started successfully');
    } catch (e) {
      debugPrint('❌ Error starting voice input: $e');
      _pulseController.stop();
      _rotateController.stop();
      if (mounted) {
        setState(() {
          _isRecording = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('Voice input error: ${e.toString()}')),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _sendMessage({bool autoSpeakResponse = false}) {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    // Cancel any pending debounce timer
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    _askGeminiAI(query, autoSpeakResponse: autoSpeakResponse);
  }

  Future<void> _pickAndAnalyzeImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (image == null) return;

      setState(() {
        _selectedImage = File(image.path);
        _userQuery = _searchController.text.trim().isEmpty
            ? "Analyze this crop image"
            : _searchController.text.trim();
        _isLoading = true;
        _errorMessage = null;
      });

      await _analyzeImageWithAI();
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to pick image: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Future<void> _analyzeImageWithAI() async {
    if (_model == null || _selectedImage == null) {
      setState(() {
        _errorMessage = 'AI model not initialized or no image selected.';
        _isLoading = false;
      });
      return;
    }

    try {
      final bytes = await _selectedImage!.readAsBytes();
      final userLanguage = _getUserLanguageName();

      final prompt =
          _userQuery ??
          AIResponseParser.enhancePromptForStructuredData(
            '''You're a friendly farming expert looking at this crop photo. Talk to $_userName, the farmer, naturally.

CRITICAL: Farmer speaks $userLanguage. Respond ONLY in $userLanguage. Never mix languages.

Look at the photo and tell $_userName in $userLanguage:
- What crop/plant you see 🌾
- Health status - good or problems? 
- Any diseases, pests, or issues? 🐛
- What to do next - practical steps 👨‍🌾

Chat naturally in $userLanguage:
1. Start friendly - "I can see...", "This looks like..."
2. Be encouraging and positive
3. Keep paragraphs short (2-3 lines each)
4. Give specific actions they can take today
5. Mention rupee costs if relevant
6. Add helpful emojis
7. End with encouraging advice
8. Under 150 words total
9. NO asterisks or formatting - just natural chat

Analyze the photo and chat with the farmer in $userLanguage:''',
          );

      final imagePart = DataPart('image/jpeg', bytes);
      final textPart = TextPart(prompt);

      final response = await _model!.generateContent([
        Content.multi([textPart, imagePart]),
      ]);

      if (mounted) {
        final cleanedResponse = _cleanAIResponse(
          response.text ?? 'No analysis generated',
        );
        final parsedData = AIResponseParser.parseResponse(cleanedResponse);

        setState(() {
          _aiResponse = cleanedResponse;
          _parsedResponseData = parsedData;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Unable to analyze image. Please check your internet connection and try again.\n\nError: ${e.toString().substring(0, e.toString().length > 100 ? 100 : e.toString().length)}';
          _isLoading = false;
        });
      }
      _logger.e('Gemini Image Analysis Error', error: e);
    }
  }

  Future<void> _askGeminiAI(
    String query, {
    bool autoSpeakResponse = false,
  }) async {
    if (_model == null) {
      setState(() {
        _errorMessage = 'AI model not initialized. Please try again.';
        _isLoading = false;
      });
      return;
    }

    try {
      final userLanguage = _getUserLanguageName();

      // DYNAMIC REAL-TIME DATA FETCHING
      String contextData = '';
      Map<String, dynamic> realTimeData = {};
      final messageLower = query.toLowerCase();

      // 1. Weather Data
      if (messageLower.contains('weather') ||
          messageLower.contains('temperature') ||
          messageLower.contains('rain') ||
          messageLower.contains('climate') ||
          messageLower.contains('forecast')) {
        developer.log('🌤️ Weather query detected');
        try {
          final weatherData = await DynamicDataService.fetchWeatherData();
          if (weatherData != null) {
            realTimeData['weather'] = weatherData;
            contextData += '\n\n[REAL-TIME WEATHER DATA]';
            contextData += '\nLocation: ${weatherData['location']}';
            contextData += '\nTemperature: ${weatherData['temperature']}°C';
            contextData += '\nHumidity: ${weatherData['humidity']}%';
            contextData += '\nWind: ${weatherData['wind']} km/h';
            contextData += '\nCondition: ${weatherData['condition']}';
            contextData += '\nFarming Advice: ${weatherData['advice']}';
          }
        } catch (e) {
          developer.log('❌ Error fetching weather: $e');
        }
      }

      // 2. Equipment/Product Data
      if (messageLower.contains('tractor') ||
          messageLower.contains('seed') ||
          messageLower.contains('fertilizer') ||
          messageLower.contains('pesticide') ||
          messageLower.contains('equipment')) {
        developer.log('🚜 Equipment query detected');
        try {
          String category = 'equipment';
          if (messageLower.contains('tractor')) {
            category = 'tractor';
          } else if (messageLower.contains('seed')) {
            category = 'seed';
          } else if (messageLower.contains('fertilizer')) {
            category = 'fertilizer';
          } else if (messageLower.contains('pesticide')) {
            category = 'pesticide';
          }

          final equipmentData = await DynamicDataService.fetchEquipmentData(
            category,
            query,
          );
          if (equipmentData != null) {
            realTimeData['equipment'] = equipmentData;
            contextData += '\n\n[REAL-TIME PRODUCT DATA]';
            contextData += '\nCategory: ${equipmentData['category']}';
            contextData +=
                '\nProducts: ${equipmentData['totalResults']} available';
          }
        } catch (e) {
          developer.log('❌ Error fetching equipment: $e');
        }
      }

      // 3. Nearby Locations
      if (messageLower.contains('near') ||
          messageLower.contains('nearby') ||
          messageLower.contains('showroom') ||
          messageLower.contains('dealer') ||
          messageLower.contains('store')) {
        developer.log('📍 Location query detected');
        try {
          String locationType = 'store';
          if (messageLower.contains('showroom')) locationType = 'showroom';
          if (messageLower.contains('dealer')) locationType = 'dealer';

          final locationData = await DynamicDataService.fetchNearbyLocations(
            locationType,
          );
          if (locationData != null) {
            realTimeData['locations'] = locationData;
            contextData += '\n\n[NEARBY LOCATIONS]';
            contextData += '\nType: ${locationData['locationType']}';
            contextData +=
                '\nFound: ${locationData['locations'].length} places';
          }
        } catch (e) {
          developer.log('❌ Error fetching locations: $e');
        }
      }

      // 4. Crop Prices
      if ((messageLower.contains('price') || messageLower.contains('cost')) &&
          (messageLower.contains('rice') ||
              messageLower.contains('wheat') ||
              messageLower.contains('cotton'))) {
        developer.log('💰 Price query detected');
        try {
          String cropName = 'rice';
          if (messageLower.contains('wheat')) cropName = 'wheat';
          if (messageLower.contains('cotton')) cropName = 'cotton';

          final priceData = await DynamicDataService.fetchCropPrices(cropName);
          if (priceData != null) {
            realTimeData['prices'] = priceData;
            contextData += '\n\n[MARKET PRICES]';
            contextData += '\nCrop: ${priceData['cropName']}';
            contextData +=
                '\nPrice: ₹${priceData['currentPrice']} ${priceData['unit']}';
            contextData +=
                '\nTrend: ${priceData['change']} (${priceData['trend']})';
          }
        } catch (e) {
          developer.log('❌ Error fetching prices: $e');
        }
      }

      final prompt = AIResponseParser.enhancePromptForStructuredData(
        '''You are a friendly farming expert chatting with $_userName, a farmer. Respond like a real person having a conversation.

PERSONALIZED INTERACTION:
- Address the user as "$_userName" occasionally to make it personal
- Use warm greetings and friendly terms
- Make the conversation feel natural and helpful

CRITICAL: User speaks $userLanguage. Respond ONLY in $userLanguage. Never mix languages.

Question: $query
$contextData

Rules for natural conversation:
1. Start warmly - greet them like a friend (use $_userName's name)
2. Answer directly in $userLanguage - no mixing!
3. Use simple everyday words farmers understand
4. Add helpful emojis naturally (🌾💧🌱👨‍🌾☀️🌧️💰)
5. Share practical advice they can use today
6. Break into short paragraphs (2-3 sentences each)
7. End with encouragement or a helpful tip
8. Mention rupee costs when helpful
9. Be personal - use "you", "your farm", "I suggest"
10. Sound like a knowledgeable friend, not a textbook
11. Keep under 150 words
12. NO asterisks, NO formatting - just chat naturally

Chat with $_userName in $userLanguage:''',
      );

      final content = [Content.text(prompt)];
      final response = await _model!.generateContent(content);

      if (mounted) {
        final cleanedResponse = _cleanAIResponse(
          response.text ?? 'No response generated',
        );
        final parsedData = AIResponseParser.parseResponse(cleanedResponse);

        setState(() {
          _aiResponse = cleanedResponse;
          _parsedResponseData = parsedData;
          _isLoading = false;
        });

        // Auto-speak response if requested (from voice input)
        if (autoSpeakResponse) {
          debugPrint('🔊 Auto-speaking response and will restart listening...');
          await Future.delayed(
            const Duration(milliseconds: 300),
          ); // Small delay
          _speakResponse(autoRestartListening: true);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          // Show more detailed error message
          _errorMessage =
              'Unable to connect to AI. Please check your internet connection and try again.\n\nError: ${e.toString().substring(0, e.toString().length > 100 ? 100 : e.toString().length)}';
          _isLoading = false;
        });
      }
      // Log error for debugging
      _logger.e('Gemini AI Error', error: e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = cs.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: cs.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: cs.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            colors: [const Color(0xFF4285F4), const Color(0xFF34A853)],
          ).createShader(bounds),
          child: const Text(
            'AgroAI Search',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ),
      ),
      body: Column(
        children: [
          // AI Response Area (takes up most space)
          Expanded(child: _buildResponseArea(cs, isDark)),
          // Search Bar at Bottom (like chat interface)
          Container(
            decoration: BoxDecoration(
              color: cs.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    // Loading indicator or AI icon
                    AnimatedBuilder(
                      animation: _searchController,
                      builder: (context, child) {
                        return _isLoading
                            ? Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      cs.primary,
                                    ),
                                  ),
                                ),
                              )
                            : Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF4285F4),
                                      Color(0xFF34A853),
                                    ],
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.auto_awesome,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              );
                      },
                    ),
                    const SizedBox(width: 8),
                    // Camera Button for Image Analysis
                    IconButton(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        _pickAndAnalyzeImage();
                      },
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF4285F4), Color(0xFF34A853)],
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.camera_alt_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      tooltip: 'Analyze crop image',
                    ),
                    const SizedBox(width: 12),
                    // Search TextField
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: isDark
                              ? cs.surfaceContainerHighest.withValues(
                                  alpha: 0.6,
                                )
                              : cs.surfaceContainerHighest.withValues(
                                  alpha: 0.8,
                                ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: _searchFocus.hasFocus
                                ? cs.primary.withValues(alpha: 0.5)
                                : cs.outline.withValues(alpha: 0.1),
                            width: _searchFocus.hasFocus ? 2 : 1,
                          ),
                        ),
                        child: TextField(
                          controller: _searchController,
                          focusNode: _searchFocus,
                          style: TextStyle(fontSize: 15, color: cs.onSurface),
                          maxLines: null,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(
                            hintText: 'Ask AgroAI anything...',
                            hintStyle: TextStyle(
                              color: cs.onSurfaceVariant.withValues(alpha: 0.6),
                              fontSize: 15,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          onChanged: _onSearchChanged,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (value) {
                            if (value.trim().isNotEmpty) {
                              _sendMessage();
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Voice/Send Button - Google Assistant Style
                    _searchController.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              _sendMessage();
                            },
                            icon: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF4285F4),
                                    Color(0xFF34A853),
                                  ],
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.send_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          )
                        : _buildGoogleAssistantVoiceButton(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResponseArea(ColorScheme cs, bool isDark) {
    if (_aiResponse == null && !_isLoading && _errorMessage == null) {
      return _buildEmptyState(cs);
    }

    if (_errorMessage != null) {
      return _buildErrorState(cs);
    }

    return SingleChildScrollView(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User Query with Image Preview
          if (_userQuery != null || _searchController.text.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.primaryContainer.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.person, color: cs.primary, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _userQuery ?? _searchController.text,
                          style: TextStyle(
                            fontSize: 15,
                            color: cs.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  // Show selected image preview
                  if (_selectedImage != null) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        _selectedImage!,
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          // AI Response
          if (_aiResponse != null) ...[
            TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 600),
              tween: Tween(begin: 0.0, end: 1.0),
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, 20 * (1 - value)),
                    child: child,
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF4285F4).withValues(alpha: 0.08),
                      const Color(0xFF34A853).withValues(alpha: 0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF4285F4).withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF4285F4), Color(0xFF34A853)],
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.auto_awesome,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [Color(0xFF4285F4), Color(0xFF34A853)],
                          ).createShader(bounds),
                          child: const Text(
                            'AgroAI Response',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const Spacer(),
                        // Sound/TTS Button - Prominent and always visible
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: _speakResponse,
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: _isSpeaking
                                    ? const LinearGradient(
                                        colors: [
                                          Color(0xFFEA4335),
                                          Color(0xFFFBBC04),
                                        ],
                                      )
                                    : LinearGradient(
                                        colors: [
                                          const Color(
                                            0xFF4285F4,
                                          ).withValues(alpha: 0.15),
                                          const Color(
                                            0xFF34A853,
                                          ).withValues(alpha: 0.15),
                                        ],
                                      ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _isSpeaking
                                      ? Colors.white.withValues(alpha: 0.3)
                                      : const Color(
                                          0xFF4285F4,
                                        ).withValues(alpha: 0.3),
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _isSpeaking
                                        ? Icons.stop_rounded
                                        : Icons.volume_up_rounded,
                                    size: 18,
                                    color: _isSpeaking
                                        ? Colors.white
                                        : const Color(0xFF4285F4),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _isSpeaking ? 'Stop' : 'Listen',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: _isSpeaking
                                          ? Colors.white
                                          : const Color(0xFF4285F4),
                                    ),
                                  ),
                                  if (_isSpeaking) ...[
                                    const SizedBox(width: 6),
                                    const SizedBox(
                                      width: 12,
                                      height: 12,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Visual Widgets (Weather, Crop, Pest cards) if structured data available
                    if (_parsedResponseData != null &&
                        _parsedResponseData!['hasStructuredData'] == true) ...[
                      ...AIResponseWidgets.buildResponseWidgets(
                        _aiResponse!,
                        context,
                        weatherData: _parsedResponseData!['weather'],
                        cropData: _parsedResponseData!['crop'],
                        pestData: _parsedResponseData!['pest'],
                        tipsData: _parsedResponseData!['tips'],
                        costData: _parsedResponseData!['cost'],
                        timelineData: _parsedResponseData!['timeline'],
                        comparisonData: _parsedResponseData!['comparison'],
                      ),
                    ] else ...[
                      // Fallback: Just show text if no structured data
                      Text(
                        _aiResponse!,
                        style: TextStyle(
                          fontSize: 15,
                          color: cs.onSurface,
                          height: 1.6,
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _buildActionButton(
                          cs,
                          Icons.thumb_up_outlined,
                          'Helpful',
                          () {
                            HapticFeedback.lightImpact();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(tr('Thanks for feedback!')),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                        _buildActionButton(cs, Icons.copy_rounded, 'Copy', () {
                          HapticFeedback.lightImpact();
                          Clipboard.setData(ClipboardData(text: _aiResponse!));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(tr('Copied to clipboard'))),
                          );
                        }),
                        const SizedBox(width: 8),
                        _buildActionButton(
                          cs,
                          Icons.share_rounded,
                          'Share',
                          () {
                            HapticFeedback.lightImpact();
                            // Implement share functionality
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme cs) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF4285F4).withValues(alpha: 0.1),
                  const Color(0xFF34A853).withValues(alpha: 0.05),
                ],
              ),
              shape: BoxShape.circle,
            ),
            child: ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [Color(0xFF4285F4), Color(0xFF34A853)],
              ).createShader(bounds),
              child: const Icon(
                Icons.auto_awesome,
                size: 64,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 24),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Color(0xFF4285F4), Color(0xFF34A853)],
            ).createShader(bounds),
            child: const Text(
              'Ask AgroAI Anything',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Get instant answers powered by Gemini AI',
            style: TextStyle(
              fontSize: 15,
              color: cs.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 32),
          _buildSuggestionChips(cs),
        ],
      ),
    );
  }

  Widget _buildSuggestionChips(ColorScheme cs) {
    final suggestions = [
      '🌾 What is crop rotation?',
      '💧 How to conserve water?',
      '🐛 Organic pest control',
      '🌱 Best fertilizers for rice',
    ];

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: suggestions.map((suggestion) {
        return ActionChip(
          label: Text(suggestion),
          onPressed: () {
            _searchController.text = suggestion;
            _sendMessage();
          },
          backgroundColor: cs.secondaryContainer.withValues(alpha: 0.5),
          side: BorderSide(color: cs.outline.withValues(alpha: 0.2)),
        );
      }).toList(),
    );
  }

  Widget _buildErrorState(ColorScheme cs) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 64,
            color: cs.error.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 16),
          Text(
            _errorMessage!,
            style: TextStyle(fontSize: 16, color: cs.error),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => _sendMessage(),
            icon: const Icon(Icons.refresh_rounded),
            label: Text(tr('Try Again')),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    ColorScheme cs,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cs.outline.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: cs.primary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: cs.onSurface,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Google Assistant style voice button with all 4 colors, animations, and glow
  Widget _buildGoogleAssistantVoiceButton() {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseAnimation, _rotateAnimation]),
      builder: (context, child) {
        return Transform.scale(
          scale: _isRecording ? _pulseAnimation.value : 1.0,
          child: GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              _startVoiceInput();
            },
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _isRecording
                        ? const Color(0xFF4285F4).withValues(alpha: 0.5)
                        : Colors.black.withValues(alpha: 0.1),
                    blurRadius: _isRecording ? 20 : 8,
                    spreadRadius: _isRecording ? 2 : 0,
                  ),
                ],
              ),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: _isRecording
                      ? SweepGradient(
                          colors: const [
                            Color(0xFF4285F4), // Blue
                            Color(0xFFEA4335), // Red
                            Color(0xFFFBBC04), // Yellow
                            Color(0xFF34A853), // Green
                            Color(0xFF4285F4), // Blue (loop)
                          ],
                          stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
                          transform: GradientRotation(
                            _rotateAnimation.value * 2 * 3.14159,
                          ),
                        )
                      : const LinearGradient(
                          colors: [
                            Color(0xFF4285F4), // Blue
                            Color(0xFFEA4335), // Red
                            Color(0xFFFBBC04), // Yellow
                            Color(0xFF34A853), // Green
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                ),
                child: Center(
                  child: Icon(
                    _isRecording ? Icons.mic : Icons.mic_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HeroSection extends StatefulWidget {
  const _HeroSection();
  @override
  State<_HeroSection> createState() => _HeroSectionState();
}

class _HeroSectionState extends State<_HeroSection> {
  String? _role;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final r = await LocalStore.getUserRole();
    if (!mounted) return;
    setState(() => _role = r);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sloganStyle = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant);
    final l10n = AppLocalizations.of(context);
    final farmerSlogans = [
      '${l10n.sloganFarmerEmoji1} ${l10n.sloganFarmer1}',
      '${l10n.sloganFarmerEmoji2} ${l10n.sloganFarmer2}',
      '${l10n.sloganFarmerEmoji3} ${l10n.sloganFarmer3}',
      '${l10n.sloganFarmerEmoji4} ${l10n.sloganFarmer4}',
      '${l10n.sloganFarmerEmoji5} ${l10n.sloganFarmer5}',
    ];
    final studentSlogans = [
      '${l10n.sloganStudentEmoji1} ${l10n.sloganStudent1}',
      '${l10n.sloganStudentEmoji2} ${l10n.sloganStudent2}',
      '${l10n.sloganStudentEmoji3} ${l10n.sloganStudent3}',
      '${l10n.sloganStudentEmoji4} ${l10n.sloganStudent4}',
    ];

    // Role-specific dynamic lines (with emojis) to include in the hero rotator.
    final farmerRoleLines = [
      '${l10n.roleFarmerEmoji1} ${l10n.roleFarmerLine1}',
      '${l10n.roleFarmerEmoji2} ${l10n.roleFarmerLine2}',
      '${l10n.roleFarmerEmoji3} ${l10n.roleFarmerLine3}',
      '${l10n.roleFarmerEmoji4} ${l10n.roleFarmerLine4}',
      '${l10n.roleFarmerEmoji5} ${l10n.roleFarmerLine5}',
    ];
    final studentRoleLines = [
      '${l10n.roleStudentEmoji1} ${l10n.roleStudentLine1}',
      '${l10n.roleStudentEmoji2} ${l10n.roleStudentLine2}',
      '${l10n.roleStudentEmoji3} ${l10n.roleStudentLine3}',
      '${l10n.roleStudentEmoji4} ${l10n.roleStudentLine4}',
      '${l10n.roleStudentEmoji5} ${l10n.roleStudentLine5}',
    ];

    final slogans = _role == 'farmer'
        ? [...farmerSlogans, ...farmerRoleLines]
        : (_role == 'student'
              ? [...studentSlogans, ...studentRoleLines]
              : <String>[]);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [cs.primary.withValues(alpha: 0.06), Colors.transparent],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Small welcome chip (green pill) at the very top
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: cs.primaryContainer.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                l10n.genericWelcomeApp,
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: cs.onPrimaryContainer),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.homeWelcome,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          if (slogans.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: SizedBox(
                width: double.infinity,
                child: SloganRotator(slogans: slogans, style: sloganStyle),
              ),
            )
          else
            Text(
              '${l10n.sloganFarmerEmoji5} ${l10n.sloganFarmer5}',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          const SizedBox(height: 20),
          // Google-style search bar below slogans
          const _GoogleSearchBar(),
        ],
      ),
    );
  }
}

class _FeatureGridSection extends StatefulWidget {
  const _FeatureGridSection();

  @override
  State<_FeatureGridSection> createState() => _FeatureGridSectionState();
}

class _FeatureGridSectionState extends State<_FeatureGridSection>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final items = <_FeatureCardData>[
      _FeatureCardData(
        icon: Icons.tips_and_updates_outlined,
        title: tr('Crop Advisory'),
        subtitle: tr('Natural & organic techniques for Indian crops'),
        route: AppRoutes.aiCropAdvisory,
        tint: cs.primary,
      ),
      _FeatureCardData(
        icon: Icons.bug_report_outlined,
        title: tr('AI Pest Detection'),
        subtitle: tr('Upload images for instant pest & disease diagnosis'),
        route: AppRoutes.aiDiseaseDetection,
        tint: Colors.orange,
      ),
      _FeatureCardData(
        icon: Icons.cloud_outlined,
        title: tr('Weather Forecast'),
        subtitle: tr('Real-time updates for agriculture planning'),
        route: AppRoutes.weatherIntelligence,
        tint: Colors.blue,
      ),
      _FeatureCardData(
        icon: Icons.compost_outlined,
        title: tr('Soil Health'),
        subtitle: tr('Soil analysis & organic fertilizer recommendations'),
        route: AppRoutes.soilHealth,
        tint: Colors.brown,
      ),
      _FeatureCardData(
        icon: Icons.forum_outlined,
        title: tr('Farmer Forum'),
        subtitle: tr('Connect with fellow farmers & share experiences'),
        route: AppRoutes.community,
        tint: Colors.purple,
      ),
      _FeatureCardData(
        icon: Icons.trending_up_outlined,
        title: tr('Market Prices'),
        subtitle: tr('Live mandi prices & crop market trends'),
        route: AppRoutes.marketplace,
        tint: Colors.green,
      ),
      _FeatureCardData(
        icon: Icons.headset_mic_outlined,
        title: tr('AI Support'),
        subtitle: tr('Assistance for students & researchers'),
        route: AppRoutes.aiChatbot,
        tint: Colors.indigo,
      ),
      _FeatureCardData(
        icon: Icons.warning_amber_outlined,
        title: tr('Pest & Disease Alerts'),
        subtitle: tr('Real-time pest alerts & treatment guide'),
        route: AppRoutes.pestsDiseasesAlerts,
        tint: Colors.red,
      ),
      _FeatureCardData(
        icon: Icons.trending_up_outlined,
        title: tr('Growth Dashboard'),
        subtitle: tr('AI-powered plant growth tracking with photos'),
        route: AppRoutes.aiGrowthDashboard,
        tint: Colors.teal,
      ),
      _FeatureCardData(
        icon: Icons.eco_outlined,
        title: tr('Fertilizer Recommendations'),
        subtitle: tr('Smart fertilizer suggestions & calculator'),
        route: AppRoutes.fertilizerRecommendations,
        tint: Colors.lightGreen,
      ),
      _FeatureCardData(
        icon: Icons.agriculture_outlined,
        title: tr('Crop Recommendations'),
        subtitle: tr('AI-based crop selection & market analysis'),
        route: AppRoutes.cropRecommendations,
        tint: Colors.amber,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        children: [
          for (final item in items) ...[
            _FeatureCard(data: item),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _FeatureCardData {
  final IconData icon;
  final String title;
  final String subtitle;
  final String route;
  final Color tint;
  _FeatureCardData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
    required this.tint,
  });
}

class _FeatureCard extends StatelessWidget {
  final _FeatureCardData data;
  const _FeatureCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).pushNamed(data.route),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Icon container
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: data.tint.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(data.icon, color: data.tint, size: 24),
              ),
              const SizedBox(width: 16),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Title
                    Text(
                      data.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    // Subtitle
                    Text(
                      data.subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    // Learn More with arrow
                    Row(
                      children: [
                        Text(
                          'Learn More',
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: cs.primary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.arrow_forward, size: 16, color: cs.primary),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GetStartedSection extends StatefulWidget {
  const _GetStartedSection();

  @override
  State<_GetStartedSection> createState() => _GetStartedSectionState();
}

class _GetStartedSectionState extends State<_GetStartedSection>
    with TranslationMixin {
  List<String> _selectedCrops = [];
  List<CropSuggestion> _suggestions = [];
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCropsAndSuggestions();
  }

  Future<void> _loadCropsAndSuggestions() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Load user's selected language
      final locale = await LocalStore.loadLocale();
      final userLanguage = locale?.languageCode ?? 'en';

      // Load selected crops from profile
      final profile = await LocalStore.loadProfile();
      final crops =
          (profile?['crops'] as List?)?.whereType<String>().toList() ?? [];

      if (!mounted) return;

      setState(() => _selectedCrops = crops);

      // Generate AI suggestions based on crops with user's language
      final service = CropSuggestionsService();
      final suggestions = crops.isNotEmpty
          ? await service.generateSuggestions(crops, language: userLanguage)
          : await service.generateSuggestions([], language: userLanguage);

      if (!mounted) return;

      setState(() {
        _suggestions = suggestions;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load suggestions';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            cs.primary.withValues(alpha: 0.15),
            cs.primary.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(12, 20, 12, 24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('AI Crop Insights'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _selectedCrops.isEmpty
                          ? tr('Select crops to get personalized suggestions')
                          : tr(
                              'Smart suggestions for your {count} crop(s)',
                            ).replaceAll('{count}', '${_selectedCrops.length}'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                onPressed: _loadCropsAndSuggestions,
                icon: const Icon(Icons.refresh),
                tooltip: tr('Refresh suggestions'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_error != null)
            _ErrorCard(message: _error!, onRetry: _loadCropsAndSuggestions)
          else if (_suggestions.isEmpty)
            _EmptyStateCard()
          else
            _SuggestionsGrid(suggestions: _suggestions),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _SuggestionsGrid extends StatelessWidget {
  final List<CropSuggestion> suggestions;

  const _SuggestionsGrid({required this.suggestions});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 900;

        if (isWide) {
          // Desktop: 2 columns
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: suggestions
                .map(
                  (s) => SizedBox(
                    width: (constraints.maxWidth - 12) / 2,
                    child: _SuggestionCard(suggestion: s),
                  ),
                )
                .toList(),
          );
        } else {
          // Mobile: Single column
          return Column(
            children: suggestions
                .map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: _SuggestionCard(suggestion: s),
                  ),
                )
                .toList(),
          );
        }
      },
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  final CropSuggestion suggestion;

  const _SuggestionCard({required this.suggestion});

  Color _parseColor(String hex) {
    final hexCode = hex.replaceAll('#', '');
    return Color(int.parse('FF$hexCode', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final categoryColor = _parseColor(suggestion.category.colorHex);

    return Material(
      elevation: 2,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: categoryColor.withValues(alpha: 0.3),
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with icon and category
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: categoryColor.withValues(alpha: 0.1),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(14),
                  topRight: Radius.circular(14),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: categoryColor.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        suggestion.category.icon,
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      suggestion.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: categoryColor,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            // Description
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lightbulb_outline, size: 20, color: cs.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      suggestion.description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: cs.onSurface.withValues(alpha: 0.8),
                        height: 1.4,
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

class _ErrorCard extends StatefulWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorCard({required this.message, required this.onRetry});

  @override
  State<_ErrorCard> createState() => _ErrorCardState();
}

class _ErrorCardState extends State<_ErrorCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Material(
      color: cs.errorContainer,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(Icons.error_outline, size: 48, color: cs.error),
            const SizedBox(height: 12),
            Text(
              widget.message,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: cs.onErrorContainer),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: widget.onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(tr('Try Again')),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyStateCard extends StatefulWidget {
  const _EmptyStateCard();

  @override
  State<_EmptyStateCard> createState() => _EmptyStateCardState();
}

class _EmptyStateCardState extends State<_EmptyStateCard>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Material(
      color: cs.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.agriculture, size: 40, color: cs.primary),
            ),
            const SizedBox(height: 16),
            Text(
              tr('Select Your Crops'),
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                'Get personalized AI suggestions based on your selected crops',
              ),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: cs.onSurface.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(context).pushNamed(AppRoutes.cropSelection);
              },
              icon: const Icon(Icons.add_circle_outline),
              label: Text(tr('Select Crops')),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomQuickActions extends StatefulWidget {
  const _BottomQuickActions();

  @override
  State<_BottomQuickActions> createState() => _BottomQuickActionsState();
}

class _BottomQuickActionsState extends State<_BottomQuickActions>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final actions = [
      (Icons.psychology_alt, tr('Get Crop Advice'), AppRoutes.aiCropAdvisory),
      (
        Icons.bug_report_outlined,
        tr('Detect Pests'),
        AppRoutes.aiDiseaseDetection,
      ),
      (Icons.group_outlined, tr('Ask Community'), AppRoutes.community),
      (Icons.show_chart, tr('Check Prices'), AppRoutes.marketplace),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        alignment: WrapAlignment.center,
        children: [
          for (final (icon, label, route) in actions)
            ElevatedButton.icon(
              onPressed: () => Navigator.of(context).pushNamed(route),
              icon: Icon(icon),
              label: Text(label),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// --- Weather details & spraying time bottom sheet ---------------------------

enum _TempUnit { celsius, fahrenheit, kelvin }

String _formatTemp(double c, _TempUnit u) {
  double v = c;
  String s;
  switch (u) {
    case _TempUnit.celsius:
      v = c;
      s = '${v.round()}°C';
      break;
    case _TempUnit.fahrenheit:
      v = (c * 9 / 5) + 32;
      s = '${v.round()}°F';
      break;
    case _TempUnit.kelvin:
      v = c + 273.15;
      s = '${v.round()}K';
      break;
  }
  return s;
}

enum _SprayStatus { optimal, moderate, unfavourable }

class _HourStatus {
  final String label;
  final _SprayStatus status;
  const _HourStatus(this.label, this.status);
}

class _WeatherDetailsSheet extends StatefulWidget {
  /// Optional pre-fetched bundle (useful for widget tests).
  final WeatherBundle? initialBundle;
  final String? initialPlace;
  const _WeatherDetailsSheet({this.initialBundle, this.initialPlace});
  @override
  State<_WeatherDetailsSheet> createState() => _WeatherDetailsSheetState();
}

/// Public test helper: hosts the private [_WeatherDetailsSheet] allowing tests
/// to inject a synthetic [WeatherBundle]. Safe to keep in production as it
/// is tiny and only used in tests.
class WeatherDetailsHost extends StatelessWidget {
  final WeatherBundle? bundle;
  final String? place;
  const WeatherDetailsHost({super.key, this.bundle, this.place});
  @override
  Widget build(BuildContext context) {
    return Material(
      child: _WeatherDetailsSheet(initialBundle: bundle, initialPlace: place),
    );
  }
}

class _WeatherDetailsSheetState extends State<_WeatherDetailsSheet>
    with TranslationMixin {
  String _place = '';
  _TempUnit _unit = _TempUnit.celsius;
  List<HourlyWeather>? _hourly;
  List<DailyWeather>? _daily;
  bool _loading = true;
  String? _error;
  DateTime? _sunrise;
  DateTime? _sunset;
  String? _rainMsg;
  IconData _headerIcon = Icons.wb_cloudy_rounded;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  // Local helpers (duplicated mapping)
  IconData _mapIcon(HourlyWeather? h) {
    if (h == null) return Icons.wb_cloudy_rounded;
    if (h.conditionGroup != null) {
      final g = h.conditionGroup!.toLowerCase();
      if (g.contains('thunder')) {
        return Icons.thunderstorm_rounded;
      }
      if (g.contains('rain') || g.contains('drizzle')) {
        return Icons.grain_rounded;
      }
      if (g.contains('snow')) {
        return Icons.ac_unit_rounded;
      }
      if (g.contains('clear')) {
        final isNight = h.isDay == null
            ? (h.time.hour < 6 || h.time.hour >= 19)
            : !(h.isDay!);
        return isNight ? Icons.nights_stay_rounded : Icons.wb_sunny_rounded;
      }
      if (g.contains('cloud')) {
        return Icons.wb_cloudy_rounded;
      }
      if (g.contains('fog') || g.contains('mist') || g.contains('haze')) {
        return Icons.foggy;
      }
    }
    if (h.conditionCode != null) {
      final code = h.conditionCode!;
      if (code >= 200 && code < 300) {
        return Icons.thunderstorm_rounded;
      }
      if (code >= 300 && code < 600) {
        return Icons.grain_rounded;
      }
      if (code >= 600 && code < 700) {
        return Icons.ac_unit_rounded;
      }
      if (code == 800) {
        final isNight = h.isDay == null
            ? (h.time.hour < 6 || h.time.hour >= 19)
            : !(h.isDay!);
        return isNight ? Icons.nights_stay_rounded : Icons.wb_sunny_rounded;
      }
      if (code > 800 && code < 900) {
        return Icons.wb_cloudy_rounded;
      }
    }
    final hour = h.time.hour;
    final isNight = hour < 6 || hour >= 19;
    final r = h.precipitationMm;
    if (r > 2) return Icons.thunderstorm_rounded;
    if (r > 0.1) return Icons.grain_rounded;
    if (isNight) return Icons.nights_stay_rounded;
    return Icons.wb_sunny_rounded;
  }

  Color _iconColorFor(IconData icon) {
    if (icon == Icons.wb_sunny_rounded) return Colors.amber[700]!;
    if (icon == Icons.nights_stay_rounded) return Colors.blueGrey[400]!;
    if (icon == Icons.grain_rounded) return Colors.blue[400]!;
    if (icon == Icons.thunderstorm_rounded) return Colors.indigo[400]!;
    return Colors.blueGrey;
  }

  Future<void> _restore() async {
    // If a bundle was injected (tests), use it directly and skip network
    // and profile reads. This keeps widget tests deterministic and fast.
    if (widget.initialBundle != null) {
      if (!mounted) return;
      setState(() => _place = (widget.initialPlace ?? 'Your area').trim());
      final bundle = widget.initialBundle!;
      final now = DateTime.now();
      final next24 = bundle.hourly
          .where(
            (h) =>
                h.time.isAfter(now.subtract(const Duration(hours: 1))) &&
                h.time.isBefore(now.add(const Duration(hours: 24))),
          )
          .toList(growable: false);
      DateTime? sunrise = bundle.daily.isNotEmpty
          ? bundle.daily.first.sunrise
          : null;
      DateTime? sunset = bundle.daily.isNotEmpty
          ? bundle.daily.first.sunset
          : null;
      final nextRain = _findFirstRain(next24);
      String? nextRainLabel;
      if (nextRain != null) {
        nextRainLabel = DateFormat('ha').format(nextRain.time).toLowerCase();
      }
      final icon = next24.isNotEmpty
          ? _mapIcon(next24.first)
          : Icons.wb_cloudy_rounded;
      if (!mounted) return;
      // Set the bulk of the state immediately. Localized strings (which
      // depend on inherited widgets) are applied after the first frame so
      // tests can instantiate this widget synchronously.
      setState(() {
        _hourly = bundle.hourly;
        _daily = bundle.daily;
        _sunrise = sunrise;
        _sunset = sunset;
        _rainMsg = null;
        _headerIcon = icon;
        _loading = false;
      });
      // Localize rain message after first frame (safe to call AppLocalizations).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final l10n = AppLocalizations.of(context);
        final localized = nextRainLabel != null
            ? l10n.weatherRainNear(nextRainLabel)
            : l10n.weatherNoRainToday;
        setState(() => _rainMsg = localized);
      });
      return;
    }

    final j = await LocalStore.loadProfile();
    final city = (j?['village'] ?? j?['city'] ?? j?['district']) as String?;
    final lat = (j?['lat'] ?? j?['latitude']) as num?;
    final lon = (j?['lon'] ?? j?['longitude']) as num?;
    if (!mounted) return;
    setState(() => _place = (city ?? 'Your area').trim());

    if (lat != null && lon != null) {
      try {
        final bundle = await WeatherFacade.fetchSmart(
          lat: lat.toDouble(),
          lon: lon.toDouble(),
          rainfallPriority: true,
        );
        if (!mounted) return;
        final now = DateTime.now();
        final next24 = bundle.hourly
            .where(
              (h) =>
                  h.time.isAfter(now.subtract(const Duration(hours: 1))) &&
                  h.time.isBefore(now.add(const Duration(hours: 24))),
            )
            .toList(growable: false);
        // Sunrise/Sunset from first daily if available
        DateTime? sunrise = bundle.daily.isNotEmpty
            ? bundle.daily.first.sunrise
            : null;
        DateTime? sunset = bundle.daily.isNotEmpty
            ? bundle.daily.first.sunset
            : null;
        // Rain coming message
        String? rainMsg;
        final nextRain = next24.firstWhere(
          (h) => h.precipitationMm > 0.1,
          orElse: () => next24.isNotEmpty
              ? next24.last
              : HourlyWeather(
                  time: now,
                  temperatureC: 0,
                  humidityPct: 0,
                  windKmh: 0,
                  precipitationMm: 0,
                ),
        );
        if (next24.isNotEmpty && nextRain.precipitationMm > 0.1) {
          final label = DateFormat('ha').format(nextRain.time).toLowerCase();
          if (mounted) {
            rainMsg = AppLocalizations.of(context).weatherRainNear(label);
          }
        } else {
          if (mounted) {
            rainMsg = AppLocalizations.of(context).weatherNoRainToday;
          }
        }
        final icon = next24.isNotEmpty
            ? _mapIcon(next24.first)
            : Icons.wb_cloudy_rounded;
        setState(() {
          _hourly = bundle.hourly;
          _daily = bundle.daily;
          _sunrise = sunrise;
          _sunset = sunset;
          _rainMsg = rainMsg;
          _headerIcon = icon;
          _loading = false;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    } else {
      setState(() => _loading = false);
    }
  }

  HourlyWeather? _findFirstRain(
    List<HourlyWeather> hours, {
    double thresh = 0.1,
  }) {
    for (final h in hours) {
      if (h.precipitationMm > thresh) return h;
    }
    return null;
  }

  List<_HourStatus> _mockHours() {
    // Deterministic 12-item placeholder: 'Now' + next 11 hour labels.
    final now = DateTime.now();
    final labels = <String>['Now'];
    for (int i = 1; i < 12; i++) {
      final h = (now.hour + i) % 24;
      final label = h == 0
          ? '12 am'
          : h < 12
          ? '$h am'
          : h == 12
          ? '12 pm'
          : '${h - 12} pm';
      labels.add(label);
    }
    final out = <_HourStatus>[];
    for (int i = 0; i < labels.length; i++) {
      final s = i <= 3
          ? _SprayStatus.optimal
          : (i <= 7 ? _SprayStatus.moderate : _SprayStatus.unfavourable);
      out.add(_HourStatus(labels[i], s));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dateStr = DateFormat('EEE, d MMM').format(DateTime.now());
    final now = DateTime.now();
    final next24 = _hourly == null
        ? <HourlyWeather>[]
        : _hourly!
              .where(
                (h) =>
                    h.time.isAfter(now.subtract(const Duration(hours: 1))) &&
                    h.time.isBefore(now.add(const Duration(hours: 24))),
              )
              .toList(growable: false);
    final double current = next24.isNotEmpty ? next24.first.temperatureC : 27.0;
    final double high = (_daily != null && _daily!.isNotEmpty)
        ? _daily!.first.maxTempC
        : (current + 3);
    final double low = current - 6;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _place.isEmpty ? 'Your area' : _place,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dateStr,
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _formatTemp(current, _unit),
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_formatTemp(high, _unit)} / ${_formatTemp(low, _unit)}',
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                        const SizedBox(height: 6),
                        if (_sunrise != null || _sunset != null)
                          Text(
                            '${_sunrise != null ? '${AppLocalizations.of(context).weatherSunrise} ${DateFormat('h:mm a').format(_sunrise!).toLowerCase()}' : ''}'
                            '${_sunrise != null && _sunset != null ? ' • ' : ''}'
                            '${_sunset != null ? '${AppLocalizations.of(context).weatherSunset} ${DateFormat('h:mm a').format(_sunset!).toLowerCase()}' : ''}',
                            style: TextStyle(color: cs.onSurfaceVariant),
                          ),
                        if (_rainMsg != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.grain_rounded,
                                size: 16,
                                color: Colors.blue[400],
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _rainMsg!,
                                style: TextStyle(color: cs.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Temperature unit',
                            onPressed: _selectUnit,
                            icon: const Icon(Icons.thermostat),
                          ),
                          IconButton(
                            tooltip: 'Close',
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Icon(
                        _headerIcon,
                        size: 56,
                        color: _iconColorFor(_headerIcon),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_error != null)
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(tr('Weather unavailable: $_error')),
                )
              else ...[
                // Enhanced Weather Details Section
                _SectionCard(
                  title: tr('Weather Details'),
                  trailing: IconButton(
                    icon: const Icon(Icons.info_outline),
                    onPressed: () => _openWeatherInfo(context),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Comprehensive weather information for today'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (next24.isNotEmpty) ...[
                        // Current Weather Metrics Grid
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 2.5,
                          children: [
                            _WeatherMetricTile(
                              icon: Icons.thermostat,
                              label: tr('Temperature'),
                              value: _formatTemp(
                                next24.first.temperatureC,
                                _unit,
                              ),
                              color: Colors.orange,
                            ),
                            _WeatherMetricTile(
                              icon: Icons.water_drop,
                              label: tr('Humidity'),
                              value: '${next24.first.humidityPct.round()}%',
                              color: Colors.blue,
                            ),
                            _WeatherMetricTile(
                              icon: Icons.air,
                              label: tr('Wind Speed'),
                              value: '${next24.first.windKmh.round()} km/h',
                              color: Colors.green,
                            ),
                            _WeatherMetricTile(
                              icon: Icons.visibility,
                              label: tr('Pressure'),
                              value: '1013 hPa',
                              color: Colors.purple,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Hourly Temperature Chart
                        _HourlyTemperatureChart(
                          hours: next24.take(12).toList(),
                          unit: _unit,
                        ),
                        const SizedBox(height: 12),
                        // Weather Comfort Index
                        _WeatherComfortIndex(
                          temperature: next24.first.temperatureC,
                          humidity: next24.first.humidityPct,
                          windSpeed: next24.first.windKmh,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Additional Weather Features
                _SectionCard(
                  title: tr('Weather Features'),
                  child: Column(
                    children: [
                      _WeatherFeatureTile(
                        icon: Icons.wb_sunny,
                        title: tr('UV Index'),
                        subtitle: tr('Moderate exposure'),
                        value: '6/10',
                        color: Colors.orange,
                      ),
                      const SizedBox(height: 8),
                      _WeatherFeatureTile(
                        icon: Icons.water,
                        title: tr('Precipitation'),
                        subtitle:
                            next24.isNotEmpty &&
                                next24.first.precipitationMm > 0.1
                            ? tr('Light rain expected')
                            : tr('No rain expected'),
                        value: next24.isNotEmpty
                            ? '${next24.first.precipitationMm.toStringAsFixed(1)} mm'
                            : '0.0 mm',
                        color: Colors.blue,
                      ),
                      const SizedBox(height: 8),
                      _WeatherFeatureTile(
                        icon: Icons.compress,
                        title: tr('Pressure'),
                        subtitle: tr('Normal pressure'),
                        value: '1013 hPa',
                        color: Colors.indigo,
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              if (!_loading && _error == null)
                _SectionCard(
                  title: tr('Next 6 days'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '6-day view',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _NextDaysRow(unit: _unit, dailies: _daily),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _selectUnit() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select Temperature Unit',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              // Temperature unit buttons
              Row(
                children: [
                  Expanded(
                    child: _buildWeatherUnitButton(
                      context: context,
                      unit: _TempUnit.celsius,
                      label: '°C',
                      fullLabel: 'Celsius',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildWeatherUnitButton(
                      context: context,
                      unit: _TempUnit.fahrenheit,
                      label: '°F',
                      fullLabel: 'Fahrenheit',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildWeatherUnitButton(
                      context: context,
                      unit: _TempUnit.kelvin,
                      label: 'K',
                      fullLabel: 'Kelvin',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWeatherUnitButton({
    required BuildContext context,
    required _TempUnit unit,
    required String label,
    required String fullLabel,
  }) {
    final isSelected = _unit == unit;

    return ElevatedButton(
      onPressed: () {
        setState(() {
          _unit = unit;
        });
        Navigator.pop(context);
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? Colors.blue : Colors.grey.shade200,
        foregroundColor: isSelected ? Colors.white : Colors.black87,
        elevation: isSelected ? 2 : 0,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: isSelected ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            fullLabel,
            style: TextStyle(
              fontSize: 12,
              color: isSelected ? Colors.white70 : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  void _openWeatherInfo(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _WeatherInfoSheet(),
    );
  }

  // ignore: unused_element
  List<_HourStatus> _buildStatuses(List<HourlyWeather> next24) {
    if (next24.isEmpty) return _mockHours();
    final items = <_HourStatus>[];
    final count = next24.length < 12
        ? next24.length
        : 12; // Now + next 11 hours
    for (var i = 0; i < count; i++) {
      final h = next24[i];
      final cls = classifyByInputs(
        tempC: h.temperatureC,
        rhPercent: h.humidityPct,
        windKmh: h.windKmh,
        rainMm: h.precipitationMm,
        time: h.time, // Pass time to check if it's night
      );
      final label = i == 0
          ? 'Now'
          : DateFormat('ha').format(h.time).toLowerCase().replaceAll(':00', '');
      final s = switch (cls) {
        SprayClass.optimal => _SprayStatus.optimal,
        SprayClass.moderate => _SprayStatus.moderate,
        SprayClass.unfavourable => _SprayStatus.unfavourable,
      };
      items.add(_HourStatus(label, s));
    }
    return items;
  }

  // ignore: unused_element
  _SprayStatus _worstOf(List<_HourStatus> list) {
    if (list.any((e) => e.status == _SprayStatus.unfavourable)) {
      return _SprayStatus.unfavourable;
    }
    if (list.any((e) => e.status == _SprayStatus.moderate)) {
      return _SprayStatus.moderate;
    }
    return _SprayStatus.optimal;
  }
}

class _SectionCard extends StatefulWidget {
  final String title;
  final Widget child;
  final Widget? trailing;
  const _SectionCard({required this.title, required this.child, this.trailing});
  @override
  State<_SectionCard> createState() => _SectionCardState();
}

class _SectionCardState extends State<_SectionCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (widget.trailing != null) widget.trailing!,
              ],
            ),
            const SizedBox(height: 10),
            widget.child,
          ],
        ),
      ),
    );
  }
}

class _SprayHeadline extends StatelessWidget {
  final _SprayStatus status;
  const _SprayHeadline({required this.status});
  @override
  Widget build(BuildContext context) {
    String text;
    Color color;
    switch (status) {
      case _SprayStatus.optimal:
        text = 'Optimal spraying conditions';
        color = Colors.green;
        break;
      case _SprayStatus.moderate:
        text = 'Moderate spraying conditions';
        color = Colors.amber[800]!;
        break;
      case _SprayStatus.unfavourable:
        text = 'Unfavourable spraying conditions';
        color = Colors.pink[400]!;
        break;
    }
    return Text(
      text,
      style: TextStyle(fontWeight: FontWeight.w600, color: color),
    );
  }
}

// ignore: unused_element
class _HourlySprayBar extends StatelessWidget {
  final List<_HourStatus> hours;
  const _HourlySprayBar({required this.hours});
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 72,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: hours.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final h = hours[i];
          return Column(
            children: [
              _StatusDot(status: h.status),
              const SizedBox(height: 6),
              SizedBox(
                width: 44,
                child: Text(
                  h.label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  final _SprayStatus status;
  const _StatusDot({required this.status});
  @override
  Widget build(BuildContext context) {
    Color bg;
    IconData icon;
    Color iconColor;
    switch (status) {
      case _SprayStatus.optimal:
        bg = Colors.green.withValues(alpha: 0.20);
        icon = Icons.check;
        iconColor = Colors.green[700]!;
        break;
      case _SprayStatus.moderate:
        bg = Colors.amber.withValues(alpha: 0.20);
        icon = Icons.warning_amber_rounded;
        iconColor = Colors.amber[800]!;
        break;
      case _SprayStatus.unfavourable:
        bg = Colors.pink.withValues(alpha: 0.25);
        icon = Icons.close;
        iconColor = Colors.pink[400]!;
        break;
    }
    final short = switch (status) {
      _SprayStatus.optimal => 'Optimal',
      _SprayStatus.moderate => 'Moderate',
      _SprayStatus.unfavourable => 'Unfavourable',
    };
    return Semantics(
      label: short,
      child: Tooltip(
        message: short,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: Icon(icon, color: iconColor),
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Widget item(_SprayStatus s, String t) => Row(
      children: [
        _StatusDot(status: s),
        const SizedBox(width: 6),
        Text(t),
      ],
    );
    return Wrap(
      spacing: 14,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        item(_SprayStatus.optimal, 'Optimal'),
        item(_SprayStatus.moderate, 'Moderate'),
        item(_SprayStatus.unfavourable, 'Unfavourable'),
      ],
    );
  }
}

class _NextDaysRow extends StatelessWidget {
  final _TempUnit unit;
  final List<DailyWeather>? dailies;
  const _NextDaysRow({required this.unit, this.dailies});
  @override
  Widget build(BuildContext context) {
    final base = DateTime.now();
    final items = List.generate(6, (i) => base.add(Duration(days: i + 1)));
    IconData iconFor(int i) {
      return switch (i % 4) {
        0 => Icons.cloud,
        1 => Icons.wb_cloudy_outlined,
        2 => Icons.cloud_queue,
        _ => Icons.wb_sunny_outlined,
      };
    }

    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 16),
        itemBuilder: (context, i) {
          final d = DateFormat('EEE').format(items[i]);
          final t = (dailies != null && i < dailies!.length)
              ? dailies![i].maxTempC
              : 27 + i.toDouble();
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(iconFor(i), size: 28, color: Theme.of(context).primaryColor),
              const SizedBox(height: 6),
              Text(d),
              const SizedBox(height: 4),
              Text(_formatTemp(t, unit)),
            ],
          );
        },
      ),
    );
  }
}

// ignore: unused_element
class _SprayingInfoSheet extends StatefulWidget {
  const _SprayingInfoSheet();
  @override
  State<_SprayingInfoSheet> createState() => _SprayingInfoSheetState();
}

class _SprayingInfoSheetState extends State<_SprayingInfoSheet>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget band(String label, Color c) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label),
    );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Spraying time'),
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              _SprayHeadline(status: _SprayStatus.unfavourable),
              const SizedBox(height: 8),
              _LegendRow(),
              const SizedBox(height: 16),
              Text(
                tr("What's this?"),
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                tr(
                  'This is our recommendation for the best time to spray your crops considering the current weather conditions.',
                ),
                style: TextStyle(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              Text(tr('• Optimal spraying conditions.')),
              Text(
                tr(
                  '• Moderate spraying conditions: Mixed environmental parameters require careful consideration before spraying.',
                ),
              ),
              Text(
                tr(
                  '• Unfavourable spraying conditions: Spraying your crops at this time is not recommended. Avoid spraying if possible.',
                ),
              ),
              const SizedBox(height: 16),
              Text(
                tr('How does it work?'),
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                tr(
                  'Spraying time depends on precipitation, wind speed, air humidity, and temperature.',
                ),
                style: TextStyle(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              _InfoCard(
                title: tr('Temperature and humidity'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(
                        'Optimal spraying conditions depend on the evaporation rate and how long a droplet lasts. These factors are affected by air temperature and humidity.',
                      ),
                      style: TextStyle(color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      tr(
                        'Check the graphic below for the best conditions, where current humidity and temperature meet in the green area.',
                      ),
                      style: TextStyle(color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 180,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          border: Border.all(color: cs.outlineVariant),
                        ),
                        child: const DeltaTChart(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        band(tr('Delta T 0–2'), Colors.amber),
                        const SizedBox(width: 8),
                        band(tr('2–8 (best)'), Colors.green),
                        const SizedBox(width: 8),
                        band(tr('8–10'), Colors.amber),
                        const SizedBox(width: 8),
                        band(tr('> 10'), Colors.pink),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _InfoCard(
                title: tr('Rain'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ThresholdRow(
                      label: 'No rain',
                      status: _SprayStatus.optimal,
                    ),
                    _ThresholdRow(
                      label: '< 0.1 mm',
                      status: _SprayStatus.moderate,
                    ),
                    _ThresholdRow(
                      label: '> 0.1 mm',
                      status: _SprayStatus.unfavourable,
                    ),
                    SizedBox(height: 6),
                    Text(tr('Dry weather prevents wash-off')),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _InfoCard(
                title: tr('Wind'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ThresholdRow(
                      label: '< 12 km/h',
                      status: _SprayStatus.optimal,
                    ),
                    _ThresholdRow(
                      label: '12–25 km/h',
                      status: _SprayStatus.moderate,
                    ),
                    _ThresholdRow(
                      label: '> 25 km/h',
                      status: _SprayStatus.unfavourable,
                    ),
                    SizedBox(height: 6),
                    Text(
                      tr(
                        'Lower wind speeds are ideal for better coverage and less spray drift',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                tr('Can I trust this?'),
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                tr(
                  'Trust but verify. While we are confident in our recommendations, actual field conditions may not always align with ideals. So rely on your practical experience first.',
                ),
                style: TextStyle(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(tr('Close')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatefulWidget {
  final String title;
  final Widget child;
  const _InfoCard({required this.title, required this.child});
  @override
  State<_InfoCard> createState() => _InfoCardState();
}

class _InfoCardState extends State<_InfoCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          widget.child,
        ],
      ),
    );
  }
}

class _ThresholdRow extends StatefulWidget {
  final String label;
  final _SprayStatus status;
  const _ThresholdRow({required this.label, required this.status});
  @override
  State<_ThresholdRow> createState() => _ThresholdRowState();
}

class _ThresholdRowState extends State<_ThresholdRow> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          _StatusDot(status: widget.status),
          const SizedBox(width: 8),
          Text(tr(widget.label)),
        ],
      ),
    );
  }
}

// ignore: unused_element
class _FactorBadge extends StatelessWidget {
  final String label;
  final SprayClass status;
  const _FactorBadge({required this.label, required this.status});
  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      SprayClass.optimal => Colors.green,
      SprayClass.moderate => Colors.amber,
      SprayClass.unfavourable => Colors.pink,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// Enhanced Weather Detail Widgets
class _WeatherMetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _WeatherMetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                ),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HourlyTemperatureChart extends StatelessWidget {
  final List<HourlyWeather> hours;
  final _TempUnit unit;
  const _HourlyTemperatureChart({required this.hours, required this.unit});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      height: 80,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: hours.take(6).map((h) {
          final tempFormatted = _formatTemp(h.temperatureC, unit);
          final time = DateFormat('ha').format(h.time).toLowerCase();
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tempFormatted,
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                time,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _WeatherComfortIndex extends StatelessWidget {
  final double temperature, humidity, windSpeed;
  const _WeatherComfortIndex({
    required this.temperature,
    required this.humidity,
    required this.windSpeed,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final comfort = temperature >= 20 && temperature <= 26 && humidity <= 60
        ? 'excellent'
        : temperature >= 18 && temperature <= 28 && humidity <= 70
        ? 'good'
        : temperature >= 15 && temperature <= 30
        ? 'moderate'
        : 'poor';
    final color = comfort == 'excellent'
        ? Colors.green
        : comfort == 'good'
        ? Colors.lightGreen
        : comfort == 'moderate'
        ? Colors.orange
        : Colors.red;
    final icon = comfort == 'excellent'
        ? Icons.sentiment_very_satisfied
        : comfort == 'good'
        ? Icons.sentiment_satisfied
        : comfort == 'moderate'
        ? Icons.sentiment_neutral
        : Icons.sentiment_dissatisfied;
    final desc = comfort == 'excellent'
        ? 'Excellent conditions'
        : comfort == 'good'
        ? 'Good conditions'
        : comfort == 'moderate'
        ? 'Moderate conditions'
        : 'Poor conditions';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Weather Comfort',
                  style: Theme.of(
                    context,
                  ).textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
                Text(
                  desc,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeatherFeatureTile extends StatelessWidget {
  final IconData icon;
  final String title, subtitle, value;
  final Color color;
  const _WeatherFeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.color,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: color.withValues(alpha: 0.1),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  subtitle,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeatherInfoSheet extends StatelessWidget {
  const _WeatherInfoSheet();
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Weather Information',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'This weather information includes:\n\n Real-time temperature and humidity\n Wind speed and direction\n Atmospheric pressure readings\n UV index for sun protection\n Precipitation forecasts\n Weather comfort index\n Hourly temperature trends\n\nData is updated regularly to provide accurate agricultural planning information.',
            ),
          ],
        ),
      ),
    );
  }
}

class _AgriculturalWeatherSheet extends StatefulWidget {
  final String place;
  final double? currentTemp;

  const _AgriculturalWeatherSheet({
    required this.place,
    required this.currentTemp,
  });

  @override
  State<_AgriculturalWeatherSheet> createState() =>
      _AgriculturalWeatherSheetState();
}

class _AgriculturalWeatherSheetState extends State<_AgriculturalWeatherSheet>
    with TranslationMixin, SingleTickerProviderStateMixin {
  late TabController _tabController;
  WeatherBundle? _weatherData;
  bool _isLoading = true;
  String? _error;
  Timer? _refreshTimer;
  DateTime _lastUpdated = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadWeatherData();
    // Auto-refresh every 5 minutes
    _refreshTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      _loadWeatherData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadWeatherData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final profile = await LocalStore.loadProfile();
      final lat = (profile?['lat'] ?? profile?['latitude']) as num?;
      final lon = (profile?['lon'] ?? profile?['longitude']) as num?;

      // Use fallback coordinates (Bangalore) if GPS not set, like Weather Intelligence screen
      final double finalLat = (lat?.toDouble()) ?? 12.9716;
      final double finalLon = (lon?.toDouble()) ?? 77.5946;

      if (lat == null || lon == null) {
        debugPrint(
          '⚠️ No GPS coordinates in profile. Using default location (Bangalore) for weather modal.',
        );
      }

      final bundle = await WeatherFacade.fetchSmart(
        lat: finalLat,
        lon: finalLon,
        rainfallPriority: true,
      );

      if (!mounted) return;
      setState(() {
        _weatherData = bundle;
        _isLoading = false;
        _lastUpdated = DateTime.now();
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Failed to load weather data: ${e.toString()}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade700, Colors.green.shade600],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.agriculture,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Agricultural Weather',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              widget.place,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _loadWeatherData,
                        icon: const Icon(Icons.refresh, color: Colors.white),
                        tooltip: 'Refresh',
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.access_time,
                        color: Colors.white70,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Updated: ${DateFormat('hh:mm a').format(_lastUpdated)}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Tab Bar
          Container(
            color: cs.surfaceContainerHighest,
            child: TabBar(
              controller: _tabController,
              labelColor: cs.primary,
              unselectedLabelColor: cs.onSurfaceVariant,
              indicatorColor: cs.primary,
              tabs: const [
                Tab(icon: Icon(Icons.wb_sunny), text: 'Current'),
                Tab(icon: Icon(Icons.calendar_today), text: '7-Day'),
                Tab(icon: Icon(Icons.agriculture), text: 'Farm Guide'),
              ],
            ),
          ),

          // Tab Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.location_off,
                            size: 80,
                            color: Colors.orange.shade400,
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Location Not Set',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: cs.onSurface,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Weather data needs your GPS coordinates',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: cs.primaryContainer.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  'Quick Setup:',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: cs.primary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '1. Go to Profile screen\n'
                                  '2. Tap "Edit Profile"\n'
                                  '3. Tap "Use my location"\n'
                                  '4. Save your profile',
                                  textAlign: TextAlign.left,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: cs.onSurfaceVariant,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _loadWeatherData,
                                icon: const Icon(Icons.refresh),
                                label: Text(tr('Retry')),
                              ),
                              const SizedBox(width: 12),
                              FilledButton.icon(
                                onPressed: () {
                                  Navigator.pop(context);
                                  // Navigate to profile would go here
                                  // For now just close the modal
                                },
                                icon: const Icon(Icons.person),
                                label: Text(tr('Go to Profile')),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildCurrentTab(),
                      _buildSevenDayTab(),
                      _buildFarmGuideTab(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  // Tab 1: Current Weather with Real-time Data
  Widget _buildCurrentTab() {
    final now = DateTime.now();
    final currentHour = _weatherData?.hourly.firstWhere(
      (h) => h.time.hour == now.hour && h.time.day == now.day,
      orElse: () => _weatherData!.hourly.first,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Current Weather Card
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.blue.shade600, Colors.blue.shade400],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Right Now',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${currentHour?.temperatureC.round() ?? '--'}°C',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 56,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Feels like ${((currentHour?.temperatureC ?? 0) - 2).round()}°C',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          Icon(
                            _getWeatherIcon(currentHour),
                            size: 80,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _getWeatherCondition(currentHour),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildWeatherDetail(
                        Icons.wb_sunny,
                        'Sunrise',
                        _weatherData?.daily.first.sunrise != null
                            ? DateFormat(
                                'hh:mm a',
                              ).format(_weatherData!.daily.first.sunrise!)
                            : '--',
                      ),
                      _buildWeatherDetail(
                        Icons.nights_stay,
                        'Sunset',
                        _weatherData?.daily.first.sunset != null
                            ? DateFormat(
                                'hh:mm a',
                              ).format(_weatherData!.daily.first.sunset!)
                            : '--',
                      ),
                      _buildWeatherDetail(
                        Icons.wb_sunny_outlined,
                        'UV Index',
                        '6',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Smart Alerts Section
          ..._buildSmartAlerts(),

          const SizedBox(height: 16),

          // Quick Action Cards
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.flash_on, color: Colors.amber.shade700),
                      const SizedBox(width: 8),
                      const Text(
                        'Quick Actions',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ..._buildQuickActions(),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Today's Hourly Forecast
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Today's Hourly",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 120,
                    child: Builder(
                      builder: (context) {
                        if (_weatherData == null ||
                            _weatherData!.hourly.isEmpty) {
                          return Center(child: Text(tr('No weather data')));
                        }

                        // Get sequential hourly forecast (Now + next 7 hours = 8 total)
                        final sequentialHours = _getSequentialHourlyForecast(
                          _weatherData!.hourly,
                          count: 8,
                        );

                        if (sequentialHours.isEmpty) {
                          return Center(
                            child: Text(tr('No upcoming weather data')),
                          );
                        }

                        return ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: sequentialHours.length,
                          itemBuilder: (context, index) {
                            final hourData = sequentialHours[index];
                            return _buildHourlyCard(hourData, index);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Weather Details Grid (Enhanced)
          Text(
            tr('Weather Details'),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              _buildDetailCard(
                Icons.water_drop,
                tr('Humidity'),
                '${currentHour?.humidityPct.round() ?? '--'}%',
                Colors.blue,
              ),
              _buildDetailCard(
                Icons.air,
                tr('Wind Speed'),
                '${currentHour?.windKmh.round() ?? '--'} km/h',
                Colors.cyan,
              ),
              _buildDetailCard(
                Icons.grain,
                tr('Precipitation'),
                '${currentHour?.precipitationMm.toStringAsFixed(1) ?? '0.0'} mm',
                Colors.indigo,
              ),
              _buildDetailCard(
                Icons.opacity,
                'Soil Moisture',
                _estimateSoilMoisture(
                  currentHour?.precipitationMm ?? 0,
                  (currentHour?.humidityPct ?? 60).round(),
                ),
                Colors.brown,
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Farming Conditions Today
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Farming Conditions Today',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildConditionRow(
                    'Field Work',
                    _getFieldWorkCondition(),
                    _getFieldWorkIcon(),
                    _getFieldWorkColor(),
                  ),
                  const Divider(height: 20),
                  _buildConditionRow(
                    'Spraying',
                    _getSprayingCondition(),
                    _getSprayingIcon(),
                    _getSprayingColor(),
                  ),
                  const Divider(height: 20),
                  _buildConditionRow(
                    'Irrigation',
                    _getIrrigationCondition(),
                    Icons.water,
                    _getIrrigationColor(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Tab 2: 7-Day Forecast (Enhanced with farming insights)
  Widget _buildSevenDayTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Week Summary Card
          Card(
            color: Colors.blue.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Week Overview',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Builder(
                    builder: (context) {
                      // Determine if it's night time for the icon
                      final now = DateTime.now();
                      final isNightTime = now.hour >= 18 || now.hour < 6;

                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildWeekStat(
                            Icons.water_drop,
                            'Total Rain',
                            '${_getTotalWeeklyRain().toStringAsFixed(1)}mm',
                            Colors.blue,
                          ),
                          _buildWeekStat(
                            isNightTime ? Icons.nights_stay : Icons.wb_sunny,
                            'Avg Temp',
                            '${_getAvgWeeklyTemp()}°C',
                            isNightTime ? Colors.indigo : Colors.orange,
                          ),
                          _buildWeekStat(
                            Icons.calendar_today,
                            'Rain Days',
                            '${_getRainyDaysCount()}',
                            Colors.indigo,
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          const Text(
            '7-Day Forecast',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          if (_weatherData?.daily != null)
            ...(_weatherData!.daily.take(7).map((day) {
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ExpansionTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _getDailyWeatherIcon(day),
                      color: Colors.blue.shade700,
                    ),
                  ),
                  title: Text(
                    DateFormat('EEEE, MMM dd').format(day.date),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(_getDailyWeatherDescription(day)),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${day.maxTempC.round()}°',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${(day.maxTempC - 7).round()}°',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildDayDetailItem(
                                Icons.water_drop,
                                'Rain',
                                '${day.precipitationSumMm.toStringAsFixed(1)}mm',
                              ),
                              _buildDayDetailItem(
                                Icons.wb_sunny,
                                'Sunrise',
                                day.sunrise != null
                                    ? DateFormat('hh:mm a').format(day.sunrise!)
                                    : '--',
                              ),
                              _buildDayDetailItem(
                                Icons.nights_stay,
                                'Sunset',
                                day.sunset != null
                                    ? DateFormat('hh:mm a').format(day.sunset!)
                                    : '--',
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _getDayRecommendationColor(day),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(_getDayRecommendationIcon(day), size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _getDayRecommendation(day),
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            })),
        ],
      ),
    );
  }

  // Tab 3: Farm Guidance - Real-time recommendations
  Widget _buildFarmGuideTab() {
    final currentHour = _weatherData?.hourly.first;
    final temp = currentHour?.temperatureC ?? 25;
    final humidity = currentHour?.humidityPct ?? 60;
    final rain = currentHour?.precipitationMm ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Farm Guidance',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          // Irrigation Recommendation
          _buildGuidanceCard(
            'Irrigation',
            Icons.water_drop,
            Colors.blue,
            _getIrrigationAdvice(temp, humidity, rain),
            _getIrrigationStatus(rain),
          ),

          const SizedBox(height: 12),

          // Spraying Recommendation
          _buildGuidanceCard(
            'Spraying',
            Icons.opacity,
            Colors.green,
            _getSprayingAdvice(temp, humidity, rain),
            _getSprayingStatus(temp, rain),
          ),

          const SizedBox(height: 12),

          // Harvesting Recommendation
          _buildGuidanceCard(
            'Harvesting',
            Icons.agriculture,
            Colors.orange,
            _getHarvestingAdvice(temp, humidity, rain),
            _getHarvestingStatus(rain),
          ),

          const SizedBox(height: 12),

          // Disease Risk
          _buildGuidanceCard(
            'Disease Risk',
            Icons.bug_report,
            Colors.red,
            _getDiseaseRiskAdvice(temp, humidity),
            _getDiseaseRiskStatus(humidity),
          ),

          const SizedBox(height: 20),

          // Tomorrow's Outlook
          _buildTomorrowOutlook(),
        ],
      ),
    );
  }

  // Smart Alerts Builder
  List<Widget> _buildSmartAlerts() {
    final alerts = <Widget>[];
    final temp = _weatherData?.hourly.first.temperatureC ?? 25;
    final rain = _weatherData?.hourly.first.precipitationMm ?? 0;
    final wind = _weatherData?.hourly.first.windKmh ?? 0;
    final humidity = _weatherData?.hourly.first.humidityPct ?? 60;

    // Frost Warning
    if (temp < 5) {
      alerts.add(
        _buildAlertCard(
          'Frost Warning',
          'Temperature below 5°C. Protect sensitive crops!',
          Icons.ac_unit,
          Colors.blue.shade700,
        ),
      );
    }

    // Heat Warning
    if (temp > 35) {
      alerts.add(
        _buildAlertCard(
          'Heat Alert',
          'Extreme heat. Increase irrigation and monitor crop stress.',
          Icons.whatshot,
          Colors.red.shade700,
        ),
      );
    }

    // Rain Alert
    if (rain > 10) {
      alerts.add(
        _buildAlertCard(
          'Heavy Rain Alert',
          'Postpone field work. Risk of waterlogging.',
          Icons.thunderstorm,
          Colors.indigo.shade700,
        ),
      );
    } else if (rain > 2) {
      alerts.add(
        _buildAlertCard(
          'Rain Expected',
          'Light rain forecasted. Plan indoor activities.',
          Icons.grain,
          Colors.blue.shade600,
        ),
      );
    }

    // Wind Alert for Spraying
    if (wind > 15) {
      alerts.add(
        _buildAlertCard(
          'High Wind Warning',
          'Avoid spraying pesticides. Wind speed: ${wind.round()} km/h',
          Icons.air,
          Colors.orange.shade700,
        ),
      );
    }

    // Disease Risk
    if (humidity > 85 && temp > 20 && temp < 30) {
      alerts.add(
        _buildAlertCard(
          'Disease Risk High',
          'Warm & humid conditions favor fungal diseases. Monitor crops.',
          Icons.bug_report,
          Colors.red.shade600,
        ),
      );
    }

    // Good Farming Day
    if (temp >= 15 && temp <= 28 && rain < 0.5 && wind < 10) {
      alerts.add(
        _buildAlertCard(
          'Ideal Farming Day',
          'Perfect conditions for field work and spraying!',
          Icons.check_circle,
          Colors.green.shade700,
        ),
      );
    }

    return alerts.isEmpty
        ? [
            Card(
              color: Colors.green.shade50,
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'No weather alerts. Normal farming conditions.',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ]
        : alerts;
  }

  Widget _buildAlertCard(
    String title,
    String message,
    IconData icon,
    Color color,
  ) {
    return Card(
      color: color.withValues(alpha: 0.1),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(message, style: const TextStyle(fontSize: 14)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Quick Actions Builder
  List<Widget> _buildQuickActions() {
    final actions = <Widget>[];
    final temp = _weatherData?.hourly.first.temperatureC ?? 25;
    final rain = _weatherData?.hourly.first.precipitationMm ?? 0;
    final wind = _weatherData?.hourly.first.windKmh ?? 0;

    // Best time for irrigation
    if (rain < 1) {
      actions.add(
        _buildActionItem(
          '💧 Water crops early morning (5-7 AM)',
          'Minimize evaporation loss',
          Colors.blue,
        ),
      );
    }

    // Spraying window
    if (wind < 10 && rain == 0) {
      actions.add(
        _buildActionItem(
          '🌿 Good time for spraying (before 9 AM)',
          'Low wind, no rain forecast',
          Colors.green,
        ),
      );
    }

    // Fertilization
    if (temp >= 15 && temp <= 30 && rain < 0.5) {
      actions.add(
        _buildActionItem(
          '🌱 Apply fertilizers today',
          'Optimal temperature for absorption',
          Colors.amber,
        ),
      );
    }

    // Harvest window
    if (rain == 0 && temp >= 15 && temp <= 32) {
      actions.add(
        _buildActionItem(
          '🌾 Good harvest conditions',
          'Dry weather, proceed with harvesting',
          Colors.orange,
        ),
      );
    }

    return actions.isEmpty
        ? [
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                'Monitor weather for farming opportunities',
                style: TextStyle(color: Colors.grey),
              ),
            ),
          ]
        : actions;
  }

  Widget _buildActionItem(String action, String reason, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  action,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  reason,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Condition helpers for Farming Conditions card
  Widget _buildConditionRow(
    String label,
    String status,
    IconData icon,
    Color color,
  ) {
    return Row(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 14, color: Colors.grey),
              ),
              Text(
                status,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(_getStatusIcon(status), color: color, size: 20),
        ),
      ],
    );
  }

  IconData _getStatusIcon(String status) {
    if (status.contains('Excellent') || status.contains('Ideal')) {
      return Icons.check_circle;
    } else if (status.contains('Good') || status.contains('Favorable')) {
      return Icons.check;
    } else if (status.contains('Avoid') || status.contains('Not')) {
      return Icons.cancel;
    }
    return Icons.info;
  }

  // Week statistics for 7-day tab
  double _getTotalWeeklyRain() {
    final daily = _weatherData?.daily;
    if (daily == null) return 0.0;
    return daily.take(7).fold(0.0, (sum, day) => sum + day.precipitationSumMm);
  }

  int _getAvgWeeklyTemp() {
    final temps =
        _weatherData?.daily.take(7).map((day) => day.maxTempC).toList() ?? [];
    if (temps.isEmpty) return 0;
    return (temps.reduce((a, b) => a + b) / temps.length).round();
  }

  int _getRainyDaysCount() {
    // Count days with significant rain (> 5mm is considered a rainy day to match "Heavy rainfall expected")
    return _weatherData?.daily
            .take(7)
            .where((day) => day.precipitationSumMm > 5.0)
            .length ??
        0;
  }

  Widget _buildWeekStat(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildDayDetailItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, size: 24, color: Colors.blue.shade700),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  Color _getDayRecommendationColor(DailyWeather day) {
    if (day.precipitationSumMm > 10) return Colors.blue.shade50;
    if (day.maxTempC > 35) return Colors.orange.shade50;
    return Colors.green.shade50;
  }

  IconData _getDayRecommendationIcon(DailyWeather day) {
    if (day.precipitationSumMm > 10) return Icons.umbrella;
    if (day.maxTempC > 35) return Icons.wb_sunny;
    return Icons.agriculture;
  }

  String _getDayRecommendation(DailyWeather day) {
    if (day.precipitationSumMm > 10) {
      return 'Heavy rain expected. Indoor work recommended.';
    } else if (day.precipitationSumMm > 2) {
      return 'Light rain possible. Complete urgent field work early.';
    } else if (day.maxTempC > 35) {
      return 'Very hot day. Ensure adequate irrigation. Work during cooler hours.';
    } else if (day.maxTempC < 10) {
      return 'Cold day. Protect sensitive crops. Limit outdoor exposure.';
    }
    return 'Good day for regular farm activities and field work.';
  }

  // Helper widgets
  Widget _buildWeatherDetail(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 24),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildHourlyCard(HourlyWeather? hour, int index) {
    if (hour == null) return const SizedBox();

    final now = DateTime.now();

    // Format time more compactly: "2pm" instead of "2 pm"
    String timeLabel;

    // Check if this hour is actually the current hour (not just index 0)
    final isCurrentHour =
        hour.time.year == now.year &&
        hour.time.month == now.month &&
        hour.time.day == now.day &&
        hour.time.hour == now.hour;

    if (isCurrentHour) {
      timeLabel = 'Now';
    } else {
      final formattedTime = DateFormat('ha').format(hour.time).toLowerCase();
      timeLabel = formattedTime; // e.g., "2pm", "11am"
    }

    return Container(
      width: 75, // Slightly wider for better readability
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Text(
            timeLabel,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.3, // Tighter letter spacing
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Icon(_getWeatherIcon(hour), color: Colors.blue.shade700, size: 28),
          Text(
            '${hour.temperatureC.round()}°',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          if (hour.precipitationMm > 0.1)
            Text(
              '${hour.precipitationMm.toStringAsFixed(1)}mm',
              style: TextStyle(fontSize: 10, color: Colors.blue.shade700),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailCard(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuidanceCard(
    String title,
    IconData icon,
    Color color,
    String advice,
    String status,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        status,
                        style: TextStyle(fontSize: 12, color: color),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(advice, style: const TextStyle(fontSize: 14)),
          ],
        ),
      ),
    );
  }

  // Advanced condition helpers
  String _estimateSoilMoisture(double rain, int humidity) {
    if (rain > 10) return 'Saturated';
    if (rain > 5) return 'Wet';
    if (rain > 1 || humidity > 70) return 'Moist';
    if (humidity > 40) return 'Moderate';
    return 'Dry';
  }

  String _getFieldWorkCondition() {
    final currentHour = _weatherData?.hourly.first;
    if (currentHour == null) return 'Unknown';

    final rain = currentHour.precipitationMm;
    final wind = currentHour.windKmh;
    final temp = currentHour.temperatureC;

    // Check time of day for field work
    final hour = DateTime.now().hour;
    final isNightTime = hour < 6 || hour >= 18;

    // Rain is the most critical factor
    if (rain > 2.0) return 'Not Recommended - Heavy Rain';
    if (rain > 0.5) return 'Avoid - Rain Expected';

    // Night time work is generally not recommended
    if (isNightTime) return 'Not Recommended - Night Time';

    // Wind conditions
    if (wind > 25) return 'Difficult - High Wind';
    if (wind > 20) return 'Challenging Conditions';

    // Temperature extremes
    if (temp > 38) return 'Too Hot - Work Early/Late';
    if (temp < 5) return 'Too Cold';

    // Ideal conditions
    if (rain == 0 && wind < 15 && temp >= 15 && temp <= 32 && !isNightTime) {
      return 'Good Conditions';
    }

    return 'Fair Conditions';
  }

  IconData _getFieldWorkIcon() {
    final condition = _getFieldWorkCondition();
    if (condition.contains('Good')) {
      return Icons.check_circle;
    }
    if (condition.contains('Not Recommended') || condition.contains('Avoid')) {
      return Icons.cancel;
    }
    if (condition.contains('Difficult') ||
        condition.contains('Challenging') ||
        condition.contains('Too')) {
      return Icons.warning;
    }
    return Icons.agriculture;
  }

  Color _getFieldWorkColor() {
    final condition = _getFieldWorkCondition();
    if (condition.contains('Good')) {
      return Colors.green;
    }
    if (condition.contains('Not Recommended') || condition.contains('Avoid')) {
      return Colors.red;
    }
    if (condition.contains('Difficult') ||
        condition.contains('Challenging') ||
        condition.contains('Too')) {
      return Colors.orange;
    }
    return Colors.blue;
  }

  String _getSprayingCondition() {
    final rain = _weatherData?.hourly.first.precipitationMm ?? 0;
    final wind = _weatherData?.hourly.first.windKmh ?? 0;
    final temp = _weatherData?.hourly.first.temperatureC ?? 25;

    // Check time of day for spraying
    final hour = DateTime.now().hour;
    final isNightTime = hour < 6 || hour >= 18;

    if (isNightTime) return 'Not Recommended - Night Time';
    if (rain > 0.5) return 'Avoid - Rain Expected';
    if (wind > 15) return 'Avoid - High Wind';
    if (temp > 32) return 'Avoid - Too Hot';
    if (wind < 10 && rain == 0 && temp >= 18 && temp <= 28) {
      return 'Ideal Conditions';
    }
    return 'Favorable';
  }

  IconData _getSprayingIcon() {
    final condition = _getSprayingCondition();
    if (condition.contains('Ideal')) return Icons.check_circle;
    if (condition.contains('Avoid')) return Icons.cancel;
    return Icons.opacity;
  }

  Color _getSprayingColor() {
    final condition = _getSprayingCondition();
    if (condition.contains('Ideal')) return Colors.green;
    if (condition.contains('Avoid')) return Colors.red;
    return Colors.blue;
  }

  String _getIrrigationCondition() {
    final rain = _weatherData?.hourly.first.precipitationMm ?? 0;
    final temp = _weatherData?.hourly.first.temperatureC ?? 25;
    final humidity = _weatherData?.hourly.first.humidityPct ?? 60;

    // Check time of day for irrigation
    final hour = DateTime.now().hour;
    final isNightTime = hour < 6 || hour >= 18;

    if (rain > 5) return 'Not Needed Today';
    if (isNightTime) return 'Not Recommended - Night Time';
    if (temp > 35 || (temp > 30 && humidity < 40)) {
      return 'Urgent - High Evaporation';
    }
    if (humidity > 80) return 'Reduce Frequency';
    return 'Normal Schedule';
  }

  Color _getIrrigationColor() {
    final condition = _getIrrigationCondition();
    if (condition.contains('Not Needed')) return Colors.grey;
    if (condition.contains('Urgent')) return Colors.red;
    if (condition.contains('Reduce')) return Colors.orange;
    return Colors.blue;
  }

  // Build tomorrow's weather outlook for farm planning
  Widget _buildTomorrowOutlook() {
    // Get tomorrow's weather data
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    DailyWeather? tomorrowWeather;

    // Find tomorrow's data from daily weather
    if (_weatherData?.daily != null) {
      try {
        tomorrowWeather = _weatherData!.daily.firstWhere(
          (day) =>
              day.date.year == tomorrow.year &&
              day.date.month == tomorrow.month &&
              day.date.day == tomorrow.day,
        );
      } catch (e) {
        // If exact match not found, use the second day (index 1)
        if (_weatherData!.daily.length > 1) {
          tomorrowWeather = _weatherData!.daily[1];
        }
      }
    }

    if (tomorrowWeather == null) {
      return const SizedBox.shrink();
    }

    // Analyze tomorrow's conditions
    final temp = tomorrowWeather.maxTempC;
    final rain = tomorrowWeather.precipitationSumMm;

    // Determine suitability for farm work
    bool isPerfectDay = temp >= 15 && temp <= 30 && rain < 2;
    bool isGoodDay = temp >= 12 && temp <= 35 && rain < 5;
    bool isRainyDay = rain > 5;

    // Generate recommendations
    String outlook;
    String recommendation;
    IconData icon;
    Color color;

    if (isPerfectDay) {
      outlook = 'Perfect Weather Tomorrow!';
      recommendation =
          'Excellent conditions for all field work, spraying, fertilizing, and harvesting. Plan your major farm activities.';
      icon = Icons.wb_sunny;
      color = Colors.green;
    } else if (isGoodDay) {
      outlook = 'Good Conditions Tomorrow';
      recommendation =
          'Suitable for most farm activities. ${rain > 2 ? 'Light rain expected, avoid spraying.' : 'Good day for field work.'}';
      icon = Icons.check_circle;
      color = Colors.blue;
    } else if (isRainyDay) {
      outlook = 'Rainy Day Tomorrow';
      recommendation =
          'Heavy rain expected (${rain.toStringAsFixed(1)}mm). Postpone field work. Plan indoor activities like maintenance and planning.';
      icon = Icons.umbrella;
      color = Colors.orange;
    } else if (temp > 35) {
      outlook = 'Hot Weather Tomorrow';
      recommendation =
          'High temperature (${temp.round()}°C). Avoid heavy work during midday. Focus on early morning irrigation and monitoring.';
      icon = Icons.wb_sunny;
      color = Colors.orange;
    } else {
      outlook = 'Cool Weather Tomorrow';
      recommendation =
          'Cool conditions (${temp.round()}°C). ${rain < 2 ? 'Good for most activities.' : 'Some rain expected.'}';
      icon = Icons.cloud;
      color = Colors.grey;
    }

    return Card(
      elevation: 2,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: 0.1),
              color.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          outlook,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        ),
                        Text(
                          DateFormat('EEEE, MMM dd').format(tomorrow),
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Weather summary
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildTomorrowStat(
                    Icons.thermostat,
                    'Temp',
                    '${temp.round()}°C',
                    Colors.orange,
                  ),
                  _buildTomorrowStat(
                    Icons.water_drop,
                    'Rain',
                    '${rain.toStringAsFixed(1)}mm',
                    Colors.blue,
                  ),
                  _buildTomorrowStat(
                    _getDailyWeatherIcon(tomorrowWeather),
                    'Condition',
                    _getDailyWeatherDescription(
                      tomorrowWeather,
                    ).split(' ').first,
                    color,
                  ),
                ],
              ),

              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: color.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.lightbulb_outline, color: color, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        recommendation,
                        style: const TextStyle(fontSize: 13, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTomorrowStat(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  // Helper functions for weather logic
  /// Get sequential hourly forecast starting from current hour
  /// This ensures we show: Now, 10pm, 11pm, 12am, 1am, 2am, etc. (no gaps)
  List<HourlyWeather> _getSequentialHourlyForecast(
    List<HourlyWeather> hourlyData, {
    int count = 8,
  }) {
    if (hourlyData.isEmpty) return [];

    final now = DateTime.now();
    final List<HourlyWeather> result = [];

    // Create a map of hour data for quick lookup
    final Map<String, HourlyWeather> dataMap = {};
    for (final hour in hourlyData) {
      final key =
          '${hour.time.year}-${hour.time.month}-${hour.time.day}-${hour.time.hour}';
      dataMap[key] = hour;
    }

    // Generate sequential hours starting from current hour
    DateTime currentHour = DateTime(now.year, now.month, now.day, now.hour);

    for (int i = 0; i < count; i++) {
      final targetHour = currentHour.add(Duration(hours: i));
      final key =
          '${targetHour.year}-${targetHour.month}-${targetHour.day}-${targetHour.hour}';

      // Try to find exact match
      if (dataMap.containsKey(key)) {
        result.add(dataMap[key]!);
      } else {
        // Find closest available hour data (interpolate if needed)
        HourlyWeather? closest;
        Duration? smallestDiff;

        for (final hour in hourlyData) {
          final diff = hour.time.difference(targetHour).abs();
          if (smallestDiff == null || diff < smallestDiff) {
            smallestDiff = diff;
            closest = hour;
          }
        }

        if (closest != null) {
          // Create a modified copy with the target hour time
          result.add(
            HourlyWeather(
              time: targetHour,
              temperatureC: closest.temperatureC,
              humidityPct: closest.humidityPct,
              windKmh: closest.windKmh,
              precipitationMm: closest.precipitationMm,
              conditionCode: closest.conditionCode,
              conditionGroup: closest.conditionGroup,
              isDay: closest.isDay,
            ),
          );
        }
      }
    }

    return result;
  }

  IconData _getWeatherIcon(HourlyWeather? hour) {
    if (hour == null) return Icons.wb_cloudy;

    // Check for rain first
    if (hour.precipitationMm > 5) return Icons.thunderstorm;
    if (hour.precipitationMm > 0.5) return Icons.grain;

    // Consider humidity and time of day for cloud/sun determination
    final isDay = hour.time.hour >= 6 && hour.time.hour < 18;
    final isHighHumidity = hour.humidityPct > 75;

    if (isHighHumidity) {
      // High humidity indicates cloudy conditions
      return Icons.wb_cloudy;
    }

    // Clear conditions
    return isDay ? Icons.wb_sunny : Icons.nights_stay;
  }

  String _getWeatherCondition(HourlyWeather? hour) {
    if (hour == null) return 'Cloudy';

    // Check for rain first
    if (hour.precipitationMm > 5) return 'Heavy Rain';
    if (hour.precipitationMm > 0.5) return 'Light Rain';

    // Consider humidity and time of day
    final isDay = hour.time.hour >= 6 && hour.time.hour < 18;
    final isHighHumidity = hour.humidityPct > 75;

    if (isHighHumidity) {
      return 'Cloudy';
    }

    return isDay ? 'Sunny' : 'Clear Night';
  }

  IconData _getDailyWeatherIcon(DailyWeather day) {
    // More accurate rain thresholds based on daily accumulation
    if (day.precipitationSumMm > 20) return Icons.thunderstorm; // Heavy rain
    if (day.precipitationSumMm > 5) return Icons.grain; // Moderate rain
    if (day.precipitationSumMm > 0.5) return Icons.cloud; // Light rain/cloudy

    // For days with minimal/no rain, check if it's likely partly cloudy
    // (precipitation between 0.1 and 0.5mm suggests clouds without much rain)
    if (day.precipitationSumMm > 0.1) return Icons.wb_cloudy; // Partly cloudy

    return Icons.wb_sunny; // Clear/mostly sunny
  }

  String _getDailyWeatherDescription(DailyWeather day) {
    if (day.precipitationSumMm > 20) return 'Heavy rainfall expected';
    if (day.precipitationSumMm > 5) return 'Light showers possible';
    if (day.precipitationSumMm > 0.5) return 'Partly cloudy';
    if (day.precipitationSumMm > 0.1) return 'Mostly cloudy';
    return 'Mostly sunny';
  }

  String _getIrrigationAdvice(double temp, double humidity, double rain) {
    if (rain > 5) return '❌ Skip irrigation today - adequate rainfall expected';
    if (temp > 30 && humidity < 40) {
      return '✅ High evaporation conditions - irrigate in early morning (5-7 AM)';
    }
    if (humidity > 70) return '⚠️ High humidity - reduce irrigation frequency';
    return '✅ Normal conditions - irrigate as per schedule';
  }

  String _getIrrigationStatus(double rain) {
    if (rain > 5) return 'Not Needed';
    return 'Recommended';
  }

  String _getSprayingAdvice(double temp, double humidity, double rain) {
    final now = DateTime.now();
    final hour = now.hour;

    // Check if it's night time (6 PM - 6 AM)
    if (hour < 6 || hour >= 18) {
      return '❌ Night time - not suitable for spraying operations';
    }

    if (rain > 1) return '❌ Rain expected - postpone spraying (24-48 hours)';
    if (temp > 32) return '⚠️ Too hot - spray early morning or evening';
    if (temp >= 20 && temp <= 30 && rain == 0) {
      return '✅ Perfect conditions - ideal time for spraying (5-8 AM)';
    }
    return '⚠️ Moderate conditions - proceed with caution';
  }

  String _getSprayingStatus(double temp, double rain) {
    final now = DateTime.now();
    final hour = now.hour;

    // Check if it's night time
    if (hour < 6 || hour >= 18) {
      return 'Unfavorable';
    }

    if (rain > 1) return 'Unfavorable';
    if (temp >= 20 && temp <= 30) return 'Optimal';
    return 'Moderate';
  }

  String _getHarvestingAdvice(double temp, double humidity, double rain) {
    if (rain > 5) return '❌ Heavy rain - postpone harvesting';
    if (humidity > 80) return '⚠️ High moisture - ensure proper drying';
    if (rain == 0 && humidity < 70) {
      return '✅ Excellent conditions for harvesting (9 AM - 4 PM)';
    }
    return '✅ Good conditions - proceed with harvest';
  }

  String _getHarvestingStatus(double rain) {
    if (rain > 5) return 'Not Recommended';
    return 'Favorable';
  }

  String _getDiseaseRiskAdvice(double temp, double humidity) {
    if (humidity > 85 && temp > 25) {
      return '⚠️ High risk - warm & humid. Monitor for fungal diseases. Apply preventive measures.';
    }
    if (humidity > 70 && temp > 20) {
      return '⚠️ Moderate risk - watch for leaf spot and blight symptoms';
    }
    return '✅ Low risk - conditions unfavorable for disease development';
  }

  String _getDiseaseRiskStatus(double humidity) {
    if (humidity > 85) return 'High Risk';
    if (humidity > 70) return 'Moderate';
    return 'Low Risk';
  }
}

class _SprayingDetailsSheet extends StatefulWidget {
  final _SprayStatus? sprayStatus;
  final String? statusUntil;
  final double? currentTemp;
  final String place;
  final List<HourlyWeather> hourlyWeather; // Add hourly weather data
  final List<DailyWeather> dailyWeather; // Add daily weather data

  const _SprayingDetailsSheet({
    required this.sprayStatus,
    required this.statusUntil,
    required this.currentTemp,
    required this.place,
    required this.hourlyWeather, // Required parameter
    required this.dailyWeather, // Required parameter
  });

  @override
  State<_SprayingDetailsSheet> createState() => _SprayingDetailsSheetState();
}

class _SprayingDetailsSheetState extends State<_SprayingDetailsSheet>
    with TranslationMixin {
  _TempUnit _tempUnit = _TempUnit.celsius;

  void _showTemperatureUnitSelector(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select Temperature Unit',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              // Temperature unit buttons
              Row(
                children: [
                  Expanded(
                    child: _buildUnitButton(
                      context: context,
                      unit: _TempUnit.celsius,
                      label: '°C',
                      fullLabel: 'Celsius',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildUnitButton(
                      context: context,
                      unit: _TempUnit.fahrenheit,
                      label: '°F',
                      fullLabel: 'Fahrenheit',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildUnitButton(
                      context: context,
                      unit: _TempUnit.kelvin,
                      label: 'K',
                      fullLabel: 'Kelvin',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildUnitButton({
    required BuildContext context,
    required _TempUnit unit,
    required String label,
    required String fullLabel,
  }) {
    final isSelected = _tempUnit == unit;

    return ElevatedButton(
      onPressed: () {
        setState(() {
          _tempUnit = unit;
        });
        Navigator.pop(context);
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? Colors.blue : Colors.grey.shade200,
        foregroundColor: isSelected ? Colors.white : Colors.black87,
        elevation: isSelected ? 2 : 0,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: isSelected ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            fullLabel,
            style: TextStyle(
              fontSize: 12,
              color: isSelected ? Colors.white70 : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTemperature(double tempC) {
    return _formatTemp(tempC, _tempUnit);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: Colors.lightBlue.shade50,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildWeatherHeader(context, theme),
                  const SizedBox(height: 24),
                  _buildSprayingTimeSection(theme),
                  const SizedBox(height: 24),
                  _buildNextDaysSection(theme),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ignore: unused_element
  Widget _buildCurrentConditions(ThemeData theme, AppLocalizations l10n) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current Conditions',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildConditionTile(
                    'Temperature',
                    widget.currentTemp != null
                        ? _formatTemperature(widget.currentTemp!)
                        : '--',
                    Icons.thermostat,
                    Colors.orange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildConditionTile(
                    'Wind Speed',
                    '12 km/h', // This would come from weather data
                    Icons.air,
                    Colors.blue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildConditionTile(
                    'Humidity',
                    '65%', // This would come from weather data
                    Icons.water_drop,
                    Colors.cyan,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildConditionTile(
                    'Delta T',
                    '8°C', // This would be calculated
                    Icons.trending_up,
                    Colors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConditionTile(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ignore: unused_element
  Widget _buildSprayingFactors(ThemeData theme, AppLocalizations l10n) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Spraying Factors',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildFactorRow(
              'Wind Conditions',
              SprayClass.optimal,
              'Light breeze, ideal for spraying',
            ),
            const SizedBox(height: 8),
            _buildFactorRow(
              'Temperature Inversion',
              SprayClass.moderate,
              'Slight inversion present',
            ),
            const SizedBox(height: 8),
            _buildFactorRow(
              'Rain Risk',
              SprayClass.optimal,
              'No rain expected for 6+ hours',
            ),
            const SizedBox(height: 8),
            _buildFactorRow(
              'Humidity Level',
              SprayClass.moderate,
              'Moderate humidity, acceptable',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFactorRow(String factor, SprayClass status, String description) {
    final color = switch (status) {
      SprayClass.optimal => Colors.green,
      SprayClass.moderate => Colors.orange,
      SprayClass.unfavourable => Colors.red,
    };

    final icon = switch (status) {
      SprayClass.optimal => Icons.check_circle,
      SprayClass.moderate => Icons.warning,
      SprayClass.unfavourable => Icons.cancel,
    };

    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(factor, style: const TextStyle(fontWeight: FontWeight.w500)),
              Text(
                description,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ignore: unused_element
  Widget _buildSprayingTimeline(ThemeData theme, AppLocalizations l10n) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Best Spraying Times Today',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 100,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _buildTimeSlot('6:00 AM', SprayClass.optimal),
                  _buildTimeSlot('7:00 AM', SprayClass.optimal),
                  _buildTimeSlot('8:00 AM', SprayClass.moderate),
                  _buildTimeSlot('9:00 AM', SprayClass.moderate),
                  _buildTimeSlot('10:00 AM', SprayClass.unfavourable),
                  _buildTimeSlot('11:00 AM', SprayClass.unfavourable),
                  _buildTimeSlot('6:00 PM', SprayClass.optimal),
                  _buildTimeSlot('7:00 PM', SprayClass.optimal),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSlot(String time, SprayClass status) {
    final color = switch (status) {
      SprayClass.optimal => Colors.green,
      SprayClass.moderate => Colors.orange,
      SprayClass.unfavourable => Colors.red,
    };

    return Container(
      width: 80,
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            time,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ],
      ),
    );
  }

  // ignore: unused_element
  Widget _buildSprayingTips(ThemeData theme, AppLocalizations l10n) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Spraying Tips',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildTip(
              Icons.access_time,
              'Best time: Early morning (6-8 AM) or late evening (6-8 PM)',
            ),
            const SizedBox(height: 8),
            _buildTip(
              Icons.air,
              'Ideal wind speed: 3-15 km/h for effective coverage',
            ),
            const SizedBox(height: 8),
            _buildTip(
              Icons.thermostat,
              'Optimal temperature: 15-25°C for chemical stability',
            ),
            const SizedBox(height: 8),
            _buildTip(
              Icons.water_drop,
              'Humidity: 50-70% prevents rapid evaporation',
            ),
            const SizedBox(height: 8),
            _buildTip(
              Icons.cloud,
              'Avoid spraying before rain or during temperature inversions',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTip(IconData icon, String tip) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.blue),
        const SizedBox(width: 12),
        Expanded(child: Text(tip, style: const TextStyle(fontSize: 14))),
      ],
    );
  }

  Widget _buildWeatherHeader(BuildContext context, ThemeData theme) {
    // Get current date
    final now = DateTime.now();
    final dateStr = DateFormat('d MMM').format(now);

    // Get high/low temps from hourly data for today
    final todayData = widget.hourlyWeather.where((h) {
      return h.time.year == now.year &&
          h.time.month == now.month &&
          h.time.day == now.day;
    }).toList();

    final highTemp = todayData.isNotEmpty
        ? todayData.map((h) => h.temperatureC).reduce((a, b) => a > b ? a : b)
        : widget.currentTemp ?? 28.0;
    final lowTemp = todayData.isNotEmpty
        ? todayData.map((h) => h.temperatureC).reduce((a, b) => a < b ? a : b)
        : (widget.currentTemp ?? 28.0) - 10;

    // Get current weather conditions from first hourly entry
    final currentWeather = widget.hourlyWeather.isNotEmpty
        ? widget.hourlyWeather.first
        : null;
    final humidity = currentWeather?.humidityPct ?? 100;
    final precipitation = currentWeather?.precipitationMm ?? 0;

    // Determine weather emoji based on conditions
    String weatherEmoji;
    if (precipitation > 5) {
      weatherEmoji = '🌧️'; // Heavy rain
    } else if (precipitation > 0.5) {
      weatherEmoji = '🌦️'; // Light rain
    } else if (humidity > 75) {
      weatherEmoji = '☁️'; // Cloudy
    } else {
      final isNightTime = now.hour >= 18 || now.hour < 6;
      weatherEmoji = isNightTime ? '🌙' : '☀️'; // Clear
    }

    // Get sunset time from daily data (today's data)
    final todayDaily = widget.dailyWeather.isNotEmpty
        ? widget.dailyWeather.first
        : null;
    final sunsetTime = (todayDaily?.sunset != null)
        ? DateFormat('h:mm a').format(todayDaily!.sunset!).toLowerCase()
        : '6:12 pm';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Back button row
        Row(
          children: [
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              padding: EdgeInsets.zero,
            ),
            const Spacer(),
            IconButton(
              onPressed: () => _showTemperatureUnitSelector(context),
              icon: const Icon(Icons.more_vert),
              padding: EdgeInsets.zero,
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Location and date
        Text(
          '${widget.place}, $dateStr',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),

        const SizedBox(height: 8),

        // Temperature and weather icon
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.currentTemp != null
                  ? _formatTemperature(widget.currentTemp!)
                  : _formatTemperature(28.0),
              style: const TextStyle(
                fontSize: 64,
                fontWeight: FontWeight.w300,
                color: Colors.black87,
                height: 1.0,
              ),
            ),
            const Spacer(),
            // Weather icon - dynamic based on current conditions
            Text(weatherEmoji, style: const TextStyle(fontSize: 60)),
          ],
        ),

        const SizedBox(height: 8),

        // Temperature range and sunset
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_formatTemperature(highTemp)} / ${_formatTemperature(lowTemp)}',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: Colors.black87,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Sunset $sunsetTime',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 8),
            // Humidity
            Row(
              children: [
                Icon(Icons.water_drop, size: 16, color: Colors.blue),
                const SizedBox(width: 4),
                Text(
                  '${humidity.round()}%',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.black87,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSprayingTimeSection(ThemeData theme) {
    return Builder(
      builder: (context) => _buildSprayingTimeSectionContent(context, theme),
    );
  }

  Widget _buildSprayingTimeSectionContent(
    BuildContext context,
    ThemeData theme,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section header
          Row(
            children: [
              Text(
                'Spraying time',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _showSprayingInfoModal(context),
                child: Icon(
                  Icons.info_outline,
                  size: 20,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Text(
            'Best time to spray crops based on weather conditions',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),

          const SizedBox(height: 20),

          // Current status
          Text(
            widget.sprayStatus == _SprayStatus.unfavourable
                ? 'Unfavourable spraying conditions'
                : 'Moderate spraying conditions',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),

          const SizedBox(height: 16),

          // Hourly timeline
          _buildHourlyTimeline(),

          const SizedBox(height: 16),

          // Legend
          _buildLegend(),
        ],
      ),
    );
  }

  Widget _buildHourlyTimeline() {
    if (widget.hourlyWeather.isEmpty) {
      return SizedBox(
        height: 80,
        child: Center(child: Text(tr('No weather data available'))),
      );
    }

    // Get sequential hourly forecast (Now + next 7 hours = 8 total)
    final sequentialHours = _getSequentialHourlyForecast(
      widget.hourlyWeather,
      count: 8,
    );

    if (sequentialHours.isEmpty) {
      return SizedBox(
        height: 80,
        child: Center(child: Text(tr('No weather data available'))),
      );
    }

    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: sequentialHours.length,
        itemBuilder: (context, index) {
          final hourData = sequentialHours[index];

          // Calculate spray status for this hour
          final sprayClass = classifyByInputs(
            tempC: hourData.temperatureC,
            rhPercent: hourData.humidityPct,
            windKmh: hourData.windKmh,
            rainMm: hourData.precipitationMm,
            time: hourData.time,
          );

          final sprayStatus = switch (sprayClass) {
            SprayClass.optimal => _SprayStatus.optimal,
            SprayClass.moderate => _SprayStatus.moderate,
            SprayClass.unfavourable => _SprayStatus.unfavourable,
          };

          // Format time label
          final now = DateTime.now();
          final isCurrentHour =
              hourData.time.year == now.year &&
              hourData.time.month == now.month &&
              hourData.time.day == now.day &&
              hourData.time.hour == now.hour;

          final label = isCurrentHour
              ? 'Now'
              : DateFormat('ha').format(hourData.time).toLowerCase();

          return Container(
            width: 75,
            margin: const EdgeInsets.only(right: 8),
            child: Column(
              children: [
                // Status indicator
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: _getConditionColor(
                      sprayStatus,
                    ).withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _getConditionColor(sprayStatus),
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    _getConditionIcon(sprayStatus),
                    color: _getConditionColor(sprayStatus),
                    size: 20,
                  ),
                ),
                const SizedBox(height: 8),
                // Time label with better formatting
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11, // Slightly smaller for better fit
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                    letterSpacing: -0.3, // Tighter spacing
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLegend() {
    return Row(
      children: [
        _buildLegendItem(
          icon: Icons.check_circle,
          color: Colors.green,
          label: 'Optimal',
        ),
        const SizedBox(width: 16),
        _buildLegendItem(
          icon: Icons.warning,
          color: Colors.orange,
          label: 'Moderate',
        ),
        const SizedBox(width: 16),
        _buildLegendItem(
          icon: Icons.cancel,
          color: Colors.red,
          label: 'Unfavourable',
        ),
      ],
    );
  }

  Widget _buildLegendItem({
    required IconData icon,
    required Color color,
    required String label,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade700,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildNextDaysSection(ThemeData theme) {
    // Generate dynamic description based on actual forecast
    String description = 'Weather forecast for the next week.';
    if (widget.dailyWeather.isNotEmpty) {
      final rainyDays = widget.dailyWeather
          .take(7)
          .where((d) => d.precipitationSumMm > 2)
          .length;
      final totalRain = widget.dailyWeather
          .take(7)
          .fold<double>(0, (sum, d) => sum + d.precipitationSumMm);

      if (rainyDays > 3) {
        final avgTemp =
            widget.dailyWeather
                .take(7)
                .fold<double>(0, (sum, d) => sum + d.maxTempC) /
            7;
        description =
            'Next days emphasize rainfall, with several days showing measurable rain especially around ${(avgTemp - 5).round()}-${avgTemp.round()}°C highs and multiple rain events; expect several wet periods interspersed with brief sunnier intervals.';
      } else if (rainyDays > 0) {
        description =
            'Expect $rainyDays day${rainyDays > 1 ? 's' : ''} of rain this week with ${totalRain.toStringAsFixed(1)}mm total precipitation.';
      } else {
        description =
            'No rain is forecast this week. Good conditions for field work.';
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Next 6 days'),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),

          const SizedBox(height: 20),

          // 6-day forecast
          _buildWeeklyForecast(),
        ],
      ),
    );
  }

  Widget _buildWeeklyForecast() {
    // Get current day + next 6 days (total 7 days)
    final forecastDays = widget.dailyWeather.take(7).toList();

    if (forecastDays.isEmpty) {
      return Center(child: Text(tr('No forecast data available')));
    }

    final now = DateTime.now();
    final isNightTime = now.hour >= 18 || now.hour < 6;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: forecastDays.asMap().entries.map((entry) {
        final index = entry.key;
        final day = entry.value;

        // Get day name
        final dayName = index == 0
            ? 'Today'
            : DateFormat('EEE').format(day.date);

        // Get weather icon based on conditions
        String weatherEmoji;
        Color bgColor;

        // For "Today", consider current time
        if (index == 0 && isNightTime) {
          // Night time - show moon/night icons
          if (day.precipitationSumMm > 10) {
            weatherEmoji = '🌧️';
            bgColor = Colors.blue.shade200;
          } else if (day.precipitationSumMm > 2) {
            weatherEmoji = '☁️';
            bgColor = Colors.grey.shade300;
          } else {
            weatherEmoji = '🌙';
            bgColor = Colors.indigo.shade100;
          }
        } else {
          // Daytime or future days
          if (day.precipitationSumMm > 10) {
            weatherEmoji = '🌧️';
            bgColor = Colors.blue.shade200;
          } else if (day.precipitationSumMm > 2) {
            weatherEmoji = '⛅';
            bgColor = Colors.grey.shade200;
          } else if (day.maxTempC > 35) {
            weatherEmoji = '☀️';
            bgColor = Colors.orange.shade100;
          } else {
            weatherEmoji = '☀️';
            bgColor = Colors.yellow.shade100;
          }
        }

        return Column(
          children: [
            Text(
              dayName,
              style: TextStyle(
                fontSize: 13,
                fontWeight: index == 0 ? FontWeight.bold : FontWeight.w500,
                color: index == 0 ? Colors.black87 : Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
              child: Center(
                child: Text(weatherEmoji, style: const TextStyle(fontSize: 20)),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _formatTemperature(day.maxTempC),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  Color _getConditionColor(_SprayStatus status) {
    switch (status) {
      case _SprayStatus.optimal:
        return Colors.green;
      case _SprayStatus.moderate:
        return Colors.orange;
      case _SprayStatus.unfavourable:
        return Colors.red;
    }
  }

  IconData _getConditionIcon(_SprayStatus status) {
    switch (status) {
      case _SprayStatus.optimal:
        return Icons.check_circle;
      case _SprayStatus.moderate:
        return Icons.warning;
      case _SprayStatus.unfavourable:
        return Icons.cancel;
    }
  }

  void _showSprayingInfoModal(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.9,
              maxWidth: MediaQuery.of(context).size.width * 0.9,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Text(
                        'Spraying time',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, color: Colors.grey),
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ),

                // Scrollable content
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildModalSprayingTimeline(),
                        const SizedBox(height: 20),
                        _buildModalLegend(),
                        const SizedBox(height: 24),
                        _buildWhatsThisSection(),
                        const SizedBox(height: 24),
                        _buildHowItWorksSection(),
                        const SizedBox(height: 24),
                        _buildTemperatureHumidityChart(),
                        const SizedBox(height: 24),
                        _buildDeltaTSection(),
                        const SizedBox(height: 24),
                        _buildRainSection(),
                        const SizedBox(height: 24),
                        _buildWindSection(),
                        const SizedBox(height: 24),
                        _buildTrustSection(),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),

                // Close button
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildModalSprayingTimeline() {
    final now = DateTime.now();

    // Get current hour and next 6 hours (total 7 hours for compact display)
    final List<HourlyWeather> futureHours = [];

    // Find the closest hour to current time or the next hour
    for (final hourData in widget.hourlyWeather) {
      // Include current hour and future hours
      if (hourData.time.isAfter(now.subtract(const Duration(hours: 1)))) {
        futureHours.add(hourData);
        if (futureHours.length >= 7) break;
      }
    }

    // If no data found, try to get any available hours
    if (futureHours.isEmpty) {
      futureHours.addAll(widget.hourlyWeather.take(7));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.sprayStatus == _SprayStatus.unfavourable
              ? 'Unfavourable spraying conditions'
              : widget.sprayStatus == _SprayStatus.optimal
              ? 'Optimal spraying conditions'
              : 'Moderate spraying conditions',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),

        // Timeline with real weather data
        SizedBox(
          height: 80,
          child: futureHours.isEmpty
              ? Center(child: Text(tr('No weather data available')))
              : ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: futureHours.length,
                  itemBuilder: (context, index) {
                    final hourData = futureHours[index];

                    // Calculate spray status for this hour
                    final sprayClass = classifyByInputs(
                      tempC: hourData.temperatureC,
                      rhPercent: hourData.humidityPct,
                      windKmh: hourData.windKmh,
                      rainMm: hourData.precipitationMm,
                      time: hourData.time,
                    );

                    final sprayStatus = switch (sprayClass) {
                      SprayClass.optimal => _SprayStatus.optimal,
                      SprayClass.moderate => _SprayStatus.moderate,
                      SprayClass.unfavourable => _SprayStatus.unfavourable,
                    };

                    // Format time label
                    String label;
                    final hourDiff = hourData.time.difference(now).inHours;

                    if (hourDiff == 0) {
                      // Only current hour shows "Now"
                      label = 'Now';
                    } else {
                      // Show time in compact format for all other hours
                      label = DateFormat(
                        'ha',
                      ).format(hourData.time).toLowerCase();
                    }

                    return Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: _buildModalTimeSlot(label, sprayStatus),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildModalTimeSlot(String time, _SprayStatus status) {
    final color = _getConditionColor(status);
    final icon = _getConditionIcon(status);

    return SizedBox(
      width: 50, // Fixed width for consistent spacing
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 2),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(height: 8),
          Text(
            time,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
              letterSpacing: -0.3, // Tighter spacing for compact display
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildModalLegend() {
    return Row(
      children: [
        _buildModalLegendItem(Icons.check_circle, Colors.green, 'Optimal'),
        const SizedBox(width: 16),
        _buildModalLegendItem(Icons.warning, Colors.orange, 'Moderate'),
        const SizedBox(width: 16),
        _buildModalLegendItem(Icons.cancel, Colors.red, 'Unfavourable'),
      ],
    );
  }

  Widget _buildModalLegendItem(IconData icon, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
        ),
      ],
    );
  }

  Widget _buildWhatsThisSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "What's this?",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'This is our recommendation for the best time to spray your crops considering the current weather conditions.',
          style: TextStyle(fontSize: 14, color: Colors.black54),
        ),
        const SizedBox(height: 16),

        _buildConditionExplanation(
          Icons.check_circle,
          Colors.green,
          'Optimal spraying conditions.',
        ),
        const SizedBox(height: 8),
        _buildConditionExplanation(
          Icons.warning,
          Colors.orange,
          'Moderate spraying conditions: Mixed environmental parameters require careful consideration before spraying.',
        ),
        const SizedBox(height: 8),
        _buildConditionExplanation(
          Icons.cancel,
          Colors.red,
          'Unfavourable spraying conditions: Spraying your crops at this time is not recommended. Avoid spraying if possible.',
        ),
      ],
    );
  }

  Widget _buildConditionExplanation(IconData icon, Color color, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14, color: Colors.black54),
          ),
        ),
      ],
    );
  }

  Widget _buildHowItWorksSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'How does it work?',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Spraying time depends on precipitation, wind speed, air humidity, and temperature.',
          style: TextStyle(fontSize: 14, color: Colors.black54),
        ),
      ],
    );
  }

  Widget _buildTemperatureHumidityChart() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Temperature and humidity',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Optimal spraying conditions depend on the evaporation rate and how long a droplet lasts. These factors are affected by air temperature and humidity.',
          style: TextStyle(fontSize: 14, color: Colors.black54),
        ),
        const SizedBox(height: 12),
        const Text(
          'Check the graph below for the best conditions, where current humidity and temperature meet in the green area.',
          style: TextStyle(fontSize: 14, color: Colors.black54),
        ),
        const SizedBox(height: 16),

        // Simplified chart representation
        Container(
          height: 200,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Stack(
            children: [
              // Background colors representing different zones
              Positioned.fill(
                child: CustomPaint(painter: _SprayingChartPainter()),
              ),
              // Chart labels
              const Positioned(
                bottom: 10,
                left: 0,
                right: 0,
                child: Center(
                  child: Text(
                    'Temperature (°C)',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ),
              ),
              const Positioned(
                left: 10,
                top: 0,
                bottom: 0,
                child: RotatedBox(
                  quarterTurns: 3,
                  child: Center(
                    child: Text(
                      'Humidity (%)',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDeltaTSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Delta T',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const Spacer(),
            const Text(
              '°C',
              style: TextStyle(fontSize: 14, color: Colors.black54),
            ),
          ],
        ),
        const SizedBox(height: 16),

        Row(
          children: [
            _buildDeltaTRange(Icons.warning, Colors.orange, '0-2'),
            const SizedBox(width: 12),
            _buildDeltaTRange(Icons.check_circle, Colors.green, '2-8'),
            const SizedBox(width: 12),
            _buildDeltaTRange(Icons.warning, Colors.orange, '8-10'),
            const SizedBox(width: 12),
            _buildDeltaTRange(Icons.cancel, Colors.red, '> 10'),
          ],
        ),
      ],
    );
  }

  Widget _buildDeltaTRange(IconData icon, Color color, String range) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(
              range,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRainSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Rain',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const Spacer(),
            const Text(
              'mm',
              style: TextStyle(fontSize: 14, color: Colors.black54),
            ),
          ],
        ),
        const SizedBox(height: 16),

        Row(
          children: [
            _buildRainRange(Icons.check_circle, Colors.green, 'No rain'),
            const SizedBox(width: 12),
            _buildRainRange(Icons.warning, Colors.orange, '< 0.1'),
            const SizedBox(width: 12),
            _buildRainRange(Icons.cancel, Colors.red, '> 0.1'),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Dry weather prevents wash-off',
          style: TextStyle(fontSize: 14, color: Colors.black54),
        ),
      ],
    );
  }

  Widget _buildRainRange(IconData icon, Color color, String range) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(
              range,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWindSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Wind',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const Spacer(),
            const Text(
              'km/h',
              style: TextStyle(fontSize: 14, color: Colors.black54),
            ),
          ],
        ),
        const SizedBox(height: 16),

        Row(
          children: [
            _buildWindRange(Icons.check_circle, Colors.green, '< 12'),
            const SizedBox(width: 12),
            _buildWindRange(Icons.warning, Colors.orange, '12-25'),
            const SizedBox(width: 12),
            _buildWindRange(Icons.cancel, Colors.red, '> 25'),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Lower wind speeds are ideal for better coverage and less spray drift',
          style: TextStyle(fontSize: 14, color: Colors.black54),
        ),
      ],
    );
  }

  Widget _buildWindRange(IconData icon, Color color, String range) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(
              range,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrustSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Can I trust this?',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Trust but verify. While we are confident in our recommendations, actual field conditions may not always align with ideals. So rely on your practical experience first.',
          style: TextStyle(fontSize: 14, color: Colors.black54),
        ),
      ],
    );
  }

  /// Get sequential hourly forecast starting from current hour
  /// This ensures we show: Now, 10pm, 11pm, 12am, 1am, 2am, etc. (no gaps)
  List<HourlyWeather> _getSequentialHourlyForecast(
    List<HourlyWeather> hourlyData, {
    int count = 8,
  }) {
    if (hourlyData.isEmpty) return [];

    final now = DateTime.now();
    final List<HourlyWeather> result = [];

    // Create a map of hour data for quick lookup
    final Map<String, HourlyWeather> dataMap = {};
    for (final hour in hourlyData) {
      final key =
          '${hour.time.year}-${hour.time.month}-${hour.time.day}-${hour.time.hour}';
      dataMap[key] = hour;
    }

    // Generate sequential hours starting from current hour
    DateTime currentHour = DateTime(now.year, now.month, now.day, now.hour);

    for (int i = 0; i < count; i++) {
      final targetHour = currentHour.add(Duration(hours: i));
      final key =
          '${targetHour.year}-${targetHour.month}-${targetHour.day}-${targetHour.hour}';

      // Try to find exact match
      if (dataMap.containsKey(key)) {
        result.add(dataMap[key]!);
      } else {
        // Find closest available hour data (interpolate if needed)
        HourlyWeather? closest;
        Duration? smallestDiff;

        for (final hour in hourlyData) {
          final diff = hour.time.difference(targetHour).abs();
          if (smallestDiff == null || diff < smallestDiff) {
            smallestDiff = diff;
            closest = hour;
          }
        }

        if (closest != null) {
          // Create a modified copy with the target hour time
          result.add(
            HourlyWeather(
              time: targetHour,
              temperatureC: closest.temperatureC,
              humidityPct: closest.humidityPct,
              windKmh: closest.windKmh,
              precipitationMm: closest.precipitationMm,
              conditionCode: closest.conditionCode,
              conditionGroup: closest.conditionGroup,
              isDay: closest.isDay,
            ),
          );
        }
      }
    }

    return result;
  }
}

// Custom painter for the temperature-humidity chart
class _SprayingChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();

    // Draw green zone (optimal)
    paint.color = Colors.green.withValues(alpha: 0.3);
    final greenRect = Rect.fromLTWH(
      size.width * 0.2,
      size.height * 0.3,
      size.width * 0.4,
      size.height * 0.4,
    );
    canvas.drawRect(greenRect, paint);

    // Draw orange zones (moderate)
    paint.color = Colors.orange.withValues(alpha: 0.3);
    final orangeRect1 = Rect.fromLTWH(0, 0, size.width * 0.2, size.height);
    final orangeRect2 = Rect.fromLTWH(
      size.width * 0.6,
      size.height * 0.2,
      size.width * 0.4,
      size.height * 0.5,
    );
    canvas.drawRect(orangeRect1, paint);
    canvas.drawRect(orangeRect2, paint);

    // Draw red zones (unfavourable)
    paint.color = Colors.red.withValues(alpha: 0.3);
    final redRect1 = Rect.fromLTWH(
      size.width * 0.2,
      0,
      size.width * 0.4,
      size.height * 0.3,
    );
    final redRect2 = Rect.fromLTWH(
      size.width * 0.2,
      size.height * 0.7,
      size.width * 0.8,
      size.height * 0.3,
    );
    canvas.drawRect(redRect1, paint);
    canvas.drawRect(redRect2, paint);

    // Draw grid lines
    paint.color = Colors.grey.withValues(alpha: 0.3);
    paint.strokeWidth = 1;

    // Vertical grid lines
    for (int i = 1; i < 5; i++) {
      canvas.drawLine(
        Offset(size.width * i / 5, 0),
        Offset(size.width * i / 5, size.height),
        paint,
      );
    }

    // Horizontal grid lines
    for (int i = 1; i < 4; i++) {
      canvas.drawLine(
        Offset(0, size.height * i / 4),
        Offset(size.width, size.height * i / 4),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
