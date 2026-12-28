// Three-tier Translation System: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/app/language_selection_screen.dart' show LocaleController;
import '/app/local_store.dart';
import '/services/voice_assistant.dart';
import '/services/translation/translation_mixin.dart';
import '/services/translation/unified_translation_service.dart';
import '/services/translation/translation_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with TranslationMixin {
  // Notification toggles
  bool _notifInfoCrops = true;
  bool _notifPopular = true;
  bool _notifAnswer = true;
  bool _notifUpvote = true;
  bool _notifNewFollower = true;
  bool _notifFromFollowed = true;
  bool _notifCommentFromFollowed = false;

  // Weather
  bool _useCelsius = true;

  // Privacy
  bool _noAnalytics = false;
  bool _noCrash = false;

  // General
  Locale _language = const Locale('en');
  String _uid = '';
  bool _voiceEnabled = false;
  bool _usePlantId = true;
  bool _enableINatCv = false;
  String _inatToken = '';

  @override
  void initState() {
    super.initState();
    preloadTranslations([
      // AppBar and sections
      'Settings',
      'General',
      'Notifications',
      'AI & Integrations',
      'Weather',
      'Privacy & Security',
      'About',

      // General section
      'Voice assistant',
      'Spoken guidance across the app',
      'voice_enabled',
      'voice_disabled',
      'Select your language',
      'App country',
      'India',

      // Notification settings
      'Information about my crops',
      'Popular Posts',
      'Answer to your post',
      'Upvote to your post',
      'New Follower!',
      'Post from someone you follow',
      'Comment from someone you follow',

      // AI & Integrations
      'Use Plant.id for photo identification',
      'Enable iNaturalist CV upload',
      'iNaturalist OAuth Token',
      'Optional. Stored locally to authorize CV uploads.',

      // Weather settings
      'Weather temperature units',
      'Choose your preferred weather temperature unit. Current is',
      'Celsius',
      'Fahrenheit',

      // Privacy/Security
      'Privacy Center',
      'Manage your data & privacy settings',
      'No Google Analytics',
      'No Crash Reporting',

      // About
      'About AgroAI Pro',
      'Version, licenses & legal',
      'Version',

      // Quickstart screen
      'Quickstart',
      'Welcome to AgroAI Pro!',
      '• Capture crop photos to get instant AI analysis.',
      '• Use Pest Forecasting to plan protection in advance.',
      '• Sync when online from the Offline screen to save data.',
      'Explore the tabs to discover more features.',
    ]);
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notifInfoCrops =
          prefs.getBool(_PrefsKeys.notifInfoCrops) ?? _notifInfoCrops;
      _notifPopular = prefs.getBool(_PrefsKeys.notifPopular) ?? _notifPopular;
      _notifAnswer = prefs.getBool(_PrefsKeys.notifAnswer) ?? _notifAnswer;
      _notifUpvote = prefs.getBool(_PrefsKeys.notifUpvote) ?? _notifUpvote;
      _notifNewFollower =
          prefs.getBool(_PrefsKeys.notifNewFollower) ?? _notifNewFollower;
      _notifFromFollowed =
          prefs.getBool(_PrefsKeys.notifFromFollowed) ?? _notifFromFollowed;
      _notifCommentFromFollowed =
          prefs.getBool(_PrefsKeys.notifCommentFromFollowed) ??
          _notifCommentFromFollowed;
      _useCelsius = prefs.getBool(_PrefsKeys.useCelsius) ?? _useCelsius;
      _noAnalytics = prefs.getBool(_PrefsKeys.noAnalytics) ?? _noAnalytics;
      _noCrash = prefs.getBool(_PrefsKeys.noCrash) ?? _noCrash;
      // Use 'selected_language' key for consistency with language selection screen
      _language = Locale(
        prefs.getString('selected_language') ?? _language.languageCode,
      );
      _uid = prefs.getString(_PrefsKeys.uid) ?? '';
      _usePlantId = prefs.getBool(_PrefsKeys.usePlantId) ?? _usePlantId;
      _enableINatCv = prefs.getBool(_PrefsKeys.enableINatCv) ?? _enableINatCv;
      _inatToken = prefs.getString(_PrefsKeys.inatToken) ?? _inatToken;
      if (_uid.isEmpty) {
        _uid = _generateUid();
        prefs.setString(_PrefsKeys.uid, _uid);
      }
    });
    // Load voice setting
    _voiceEnabled = VoiceAssistant.instance.isEnabled;
  }

  String _generateUid() {
    final r = Random();
    // lightweight UID
    final parts = List.generate(5, (_) => r.nextInt(1 << 30).toRadixString(16));
    return parts.join('-');
  }

  Future<void> _persist(void Function(SharedPreferences) f) async {
    final prefs = await SharedPreferences.getInstance();
    f(prefs);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Settings'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _section(tr('General')),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(tr('Voice assistant')),
            subtitle: Text(tr('Spoken guidance across the app')),
            value: _voiceEnabled,
            onChanged: (v) async {
              setState(() => _voiceEnabled = v);
              final code = Localizations.localeOf(context).languageCode;
              await VoiceAssistant.instance.setEnabled(v);
              // Fire-and-forget speak so UI doesn't block on TTS
              VoiceAssistant.instance.speakKey(
                v ? tr('voice_enabled') : tr('voice_disabled'),
                locale: code,
              );
            },
          ),
          _languagePicker(context),
          const SizedBox(height: 16),
          _readOnly(tr('App country'), tr('India')),
          const SizedBox(height: 24),

          _section(tr('Notifications')),
          _switch(
            tr('Information about my crops'),
            _notifInfoCrops,
            (v) => setState(() {
              _notifInfoCrops = v;
              _persist((p) => p.setBool(_PrefsKeys.notifInfoCrops, v));
            }),
          ),
          _switch(
            tr('Popular Posts'),
            _notifPopular,
            (v) => setState(() {
              _notifPopular = v;
              _persist((p) => p.setBool(_PrefsKeys.notifPopular, v));
            }),
          ),
          _switch(
            tr('Answer to your post'),
            _notifAnswer,
            (v) => setState(() {
              _notifAnswer = v;
              _persist((p) => p.setBool(_PrefsKeys.notifAnswer, v));
            }),
          ),
          _switch(
            tr('Upvote to your post'),
            _notifUpvote,
            (v) => setState(() {
              _notifUpvote = v;
              _persist((p) => p.setBool(_PrefsKeys.notifUpvote, v));
            }),
          ),
          _switch(
            tr('New Follower!'),
            _notifNewFollower,
            (v) => setState(() {
              _notifNewFollower = v;
              _persist((p) => p.setBool(_PrefsKeys.notifNewFollower, v));
            }),
          ),
          _switch(
            tr('Post from someone you follow'),
            _notifFromFollowed,
            (v) => setState(() {
              _notifFromFollowed = v;
              _persist((p) => p.setBool(_PrefsKeys.notifFromFollowed, v));
            }),
          ),
          _switch(
            tr('Comment from someone you follow'),
            _notifCommentFromFollowed,
            (v) => setState(() {
              _notifCommentFromFollowed = v;
              _persist(
                (p) => p.setBool(_PrefsKeys.notifCommentFromFollowed, v),
              );
            }),
          ),

          const SizedBox(height: 24),
          _section(tr('AI & Integrations')),
          _switch(
            tr('Use Plant.id for photo identification'),
            _usePlantId,
            (v) => setState(() {
              _usePlantId = v;
              _persist((p) => p.setBool(_PrefsKeys.usePlantId, v));
            }),
          ),
          _switch(
            tr('Enable iNaturalist CV upload'),
            _enableINatCv,
            (v) => setState(() {
              _enableINatCv = v;
              _persist((p) => p.setBool(_PrefsKeys.enableINatCv, v));
            }),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: TextFormField(
              initialValue: _inatToken,
              obscureText: true,
              decoration: InputDecoration(
                labelText: tr('iNaturalist OAuth Token'),
                helperText: tr(
                  'Optional. Stored locally to authorize CV uploads.',
                ),
              ),
              onChanged: (v) {
                setState(() => _inatToken = v);
                _persist((p) => p.setString(_PrefsKeys.inatToken, v));
              },
            ),
          ),

          const SizedBox(height: 24),
          _section(tr('Weather')),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr('Weather temperature units')),
            subtitle: Text(
              '${tr("Choose your preferred weather temperature unit. Current is")} ${_useCelsius ? tr("Celsius") : tr("Fahrenheit")}',
            ),
            trailing: Switch(
              value: _useCelsius,
              onChanged: (v) => setState(() {
                _useCelsius = v;
                _persist((p) => p.setBool(_PrefsKeys.useCelsius, v));
              }),
            ),
          ),

          const SizedBox(height: 24),
          _section(tr('Privacy & Security')),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              Icons.shield_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text(tr('Privacy Center')),
            subtitle: Text(tr('Manage your data & privacy settings')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).pushNamed('/privacy-center'),
          ),
          _switch(
            tr('No Google Analytics'),
            _noAnalytics,
            (v) => setState(() {
              _noAnalytics = v;
              _persist((p) => p.setBool(_PrefsKeys.noAnalytics, v));
            }),
          ),
          _switch(
            tr('No Crash Reporting'),
            _noCrash,
            (v) => setState(() {
              _noCrash = v;
              _persist((p) => p.setBool(_PrefsKeys.noCrash, v));
            }),
          ),

          const SizedBox(height: 24),
          _section(tr('About')),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              Icons.info_outline,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text(tr('About AgroAI Pro')),
            subtitle: Text(tr('Version, licenses & legal')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).pushNamed('/about'),
          ),
          _readOnly(tr('Version'), '1.0.0'),
        ],
      ),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 4),
    child: Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w800,
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );

  Widget _readOnly(String title, String value) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(title, style: Theme.of(context).textTheme.bodySmall),
    subtitle: Text(value, style: Theme.of(context).textTheme.titleMedium),
  );

  Widget _switch(String title, bool value, ValueChanged<bool> onChanged) =>
      SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        value: value,
        onChanged: onChanged,
      );

  Widget _languagePicker(BuildContext context) {
    const appLangs = [
      ('en', 'English'),
      ('hi', 'हिंदी'),
      ('kn', 'ಕನ್ನಡ'),
      ('te', 'తెలుగు'),
      ('ta', 'தமிழ்'),
    ];
    return DropdownButtonFormField<Locale>(
      initialValue: _language,
      decoration: InputDecoration(labelText: tr('Select your language')),
      items: [
        for (final (code, label) in appLangs)
          DropdownMenuItem(value: Locale(code), child: Text(label)),
      ],
      onChanged: (loc) async {
        final locale = loc ?? _language;
        setState(() => _language = locale);
        // Capture controller before awaiting to avoid using context across async gap
        LocaleController? controller;
        try {
          controller = LocaleController.of(context);
        } catch (_) {}
        // Persist and apply immediately
        await LocalStore.saveLocale(locale);
        try {
          controller?.setLocale(locale);
        } catch (_) {}

        // Save to standard 'selected_language' key used throughout the app
        await _persist((p) {
          p.setString('selected_language', locale.languageCode);
          p.setString('app_language', locale.languageCode);
        });

        // Update Unified Translation service (Google → Azure → Fallback)
        try {
          await UnifiedTranslationService().setTargetLanguage(
            locale.languageCode,
          );
          // Clear all caches to force fresh translations in new language
          UnifiedTranslationService().clearCache();
        } catch (_) {}

        // Update Translation Service (backward compatibility)
        try {
          await TranslationService().setLanguage(locale.languageCode);
        } catch (_) {}

        // Update Voice Assistant locale
        try {
          await VoiceAssistant.instance.setLocale(locale.languageCode);
        } catch (_) {}
      },
    );
  }
}

class QuickstartScreen extends StatefulWidget {
  const QuickstartScreen({super.key});

  @override
  State<QuickstartScreen> createState() => _QuickstartScreenState();
}

class _QuickstartScreenState extends State<QuickstartScreen>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Quickstart'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(tr('Welcome to AgroAI Pro!')),
          const SizedBox(height: 8),
          Text(tr('• Capture crop photos to get instant AI analysis.')),
          Text(tr('• Use Pest Forecasting to plan protection in advance.')),
          Text(tr('• Sync when online from the Offline screen to save data.')),
          const SizedBox(height: 12),
          Text(tr('Explore the tabs to discover more features.')),
        ],
      ),
    );
  }
}

class _PrefsKeys {
  static const notifInfoCrops = 'settings.notif.infoCrops';
  static const notifPopular = 'settings.notif.popular';
  static const notifAnswer = 'settings.notif.answer';
  static const notifUpvote = 'settings.notif.upvote';
  static const notifNewFollower = 'settings.notif.newFollower';
  static const notifFromFollowed = 'settings.notif.fromFollowed';
  static const notifCommentFromFollowed = 'settings.notif.commentFromFollowed';
  static const useCelsius = 'settings.weather.celsius';
  static const noAnalytics = 'settings.privacy.noAnalytics';
  static const noCrash = 'settings.privacy.noCrash';
  // Note: Language is stored in 'selected_language' key for app-wide consistency
  static const uid = 'settings.uid';
  static const usePlantId = 'settings.ai.usePlantId';
  static const enableINatCv = 'settings.ai.enableINatCv';
  static const inatToken = 'settings.ai.inatToken';
}
