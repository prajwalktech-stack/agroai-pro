/// User Profiles Screen with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This screen uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Local fallback translations provide instant UI
/// rendering for 50+ profile-related phrases across all 5 languages.
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../app/auth_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart' as geocoding;
import '/app/local_store.dart';
import '/app/language_selection_screen.dart'
    show LocaleController; // for runtime locale
import '../settings/settings_screen.dart';
import '/services/voice_assistant.dart';
import '/services/google_geocoding_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/services/translation/translation_mixin.dart';
import '/services/translation/unified_translation_service.dart';
import '/services/user_type_service.dart';
import '/services/cost/cost_controls.dart';

class UserProfile {
  final String name;
  final String email;
  final String phone;
  final String pincode;
  final String state;
  final String district;
  final String taluka;
  final String village;
  final String? bio;
  final Locale language;
  final String country;
  final Set<String> communityLanguages;
  final String? avatarPath;

  const UserProfile({
    required this.name,
    this.email = '',
    required this.phone,
    required this.pincode,
    required this.state,
    required this.district,
    required this.taluka,
    required this.village,
    required this.language,
    required this.country,
    this.bio,
    this.communityLanguages = const {},
    this.avatarPath,
  });

  UserProfile copyWith({
    String? name,
    String? email,
    String? phone,
    String? pincode,
    String? state,
    String? district,
    String? taluka,
    String? village,
    String? bio,
    Locale? language,
    String? country,
    Set<String>? communityLanguages,
    String? avatarPath,
  }) => UserProfile(
    name: name ?? this.name,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    pincode: pincode ?? this.pincode,
    state: state ?? this.state,
    district: district ?? this.district,
    taluka: taluka ?? this.taluka,
    village: village ?? this.village,
    bio: bio ?? this.bio,
    language: language ?? this.language,
    country: country ?? this.country,
    communityLanguages: communityLanguages ?? this.communityLanguages,
    avatarPath: avatarPath ?? this.avatarPath,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'phone': phone,
    'pincode': pincode,
    'state': state,
    'district': district,
    'taluka': taluka,
    'village': village,
    'bio': bio,
    'language': language.languageCode,
    'country': country,
    'communityLanguages': communityLanguages.toList(),
    'avatarPath': avatarPath,
  };

  static UserProfile fromJson(Map<String, dynamic> j) => UserProfile(
    name: (j['name'] as String?) ?? 'My name',
    email: (j['email'] as String?) ?? '',
    phone: (j['phone'] as String?) ?? '',
    pincode: (j['pincode'] as String?) ?? '',
    state: (j['state'] as String?) ?? '',
    district: (j['district'] as String?) ?? '',
    taluka: (j['taluka'] as String?) ?? '',
    village: (j['village'] as String?) ?? '',
    bio: j['bio'] as String?,
    language: Locale(((j['language'] as String?) ?? 'en')),
    country: (j['country'] as String?) ?? 'India',
    communityLanguages: ((j['communityLanguages'] as List?) ?? const [])
        .whereType<String>()
        .toSet(),
    avatarPath: j['avatarPath'] as String?,
  );
}

class UserProfilesScreen extends StatefulWidget {
  const UserProfilesScreen({super.key});

  @override
  State<UserProfilesScreen> createState() => _UserProfilesScreenState();
}

class _UserProfilesScreenState extends State<UserProfilesScreen>
    with TranslationMixin {
  late UserProfile _profile;
  File? _avatarFile;
  final _picker = ImagePicker();
  bool _voiceEnabled = false;
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  final _storage = FirebaseStorage.instance;

  Future<void> _initializeLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final languageCode = prefs.getString('selected_language') ?? 'en';
      await UnifiedTranslationService().setTargetLanguage(languageCode);
    } catch (e) {
      debugPrint('Failed to initialize language: $e');
    }
  }

  /// Preloads all translations for user profiles screen using the three-tier system.
  ///
  /// This method initializes UnifiedTranslationService and preloads all UI strings
  /// that will be displayed in this screen. The service automatically:
  /// 1. Attempts Google Cloud Translation API first
  /// 2. Falls back to Azure Translator API if Google fails
  /// 3. Uses offline static translations if both APIs fail
  ///
  /// Preloading ensures smooth UI rendering and reduces translation latency for
  /// all profile-related content across 5 languages.
  Future<void> _preloadProfileTranslations() async {
    try {
      final context = this.context;
      if (!mounted) return;
      final locale = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
      if (locale == 'en') return; // Skip for English

      // Get the singleton instance and initialize the three-tier translation service
      final translationService = UnifiedTranslationService();
      await translationService.initialize();

      // Comprehensive phrase list for user profiles screen (50+ phrases)
      final phrasesToPreload = [
        // AppBar & Menu
        'My profile',
        'Voice assistant',
        'Settings',
        'Give Feedback',
        'Recommend AgroAI Pro',
        'Contact & Social',
        'Thanks',
        'Thanks to our community and contributors!',
        'Legal Notices',
        'Quickstart',

        // Profile Cards
        'Address.',
        'Pin code',
        'State',
        'District',
        'City',
        'Village',
        'Contact',

        // Edit Profile Actions
        'Edit profile',
        'Take photo',
        'Choose from gallery',

        // General Section
        'General',
        'Enter your name',
        'Required',
        'Email',
        'Phone',
        'Describe yourself to others',

        // Language & Country
        'Language & Country',
        'Select app language',
        'App country',
        'India',

        // Address Section
        'Address',
        'Where are you located?',
        'Use my location',
        'Detect again',
        'Taluka (optional)',
        'Enter a valid 6-digit PIN code',

        // Community Languages
        'Your Community languages',

        // Account Section
        'Account',
        'Sign out',
        'Sign out?',
        'You will be returned to the sign-in screen.',
        'Cancel',
        'Save',

        // Status Messages
        'Location permission denied',
        'Error saving to cloud:',
        'Unable to fetch location:',
        '📍 Location detected via',
        'GPS:',
        'Primary location for weather & nearby stores',

        // Additional profile-related phrases
        'Profile updated',
        'Loading profile',
        'Update',
        'Back',
        'Done',
        'Continue',
        'Close',
      ];

      // Batch translate using three-tier system
      await translationService.translateBatch(
        phrasesToPreload,
        targetLang: locale,
      );

      debugPrint(
        '✅ User profile translations preloaded for $locale (${phrasesToPreload.length} phrases)',
      );
    } catch (e) {
      debugPrint('⚠️ User profile translation preload error: $e');
      // Graceful degradation: local fallbacks will be used
    }
  }

  @override
  void initState() {
    super.initState();
    _profile = const UserProfile(
      name: 'My name',
      email: '',
      phone: '',
      pincode: '',
      state: '',
      district: '',
      taluka: '',
      village: '',
      language: Locale('en'),
      country: 'India',
    );
    // Initialize language first, then preload translations
    _initializeLanguage().then((_) {
      _preloadProfileTranslations();
    });
    _restoreProfile();
    // Initialize voice state after first frame so we can read current locale
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final localeCode = Localizations.localeOf(context).languageCode;
      await VoiceAssistant.instance.init(locale: localeCode);
      if (!mounted) return;
      setState(() {
        _voiceEnabled = VoiceAssistant.instance.isEnabled;
      });
    });
  }

  Future<void> _restoreProfile() async {
    // First try to load from Firestore
    final userId = _auth.currentUser?.uid;
    if (userId != null) {
      try {
        final collection = await UserTypeService.getUserCollection();
        final doc = await _firestore.collection(collection).doc(userId).get();
        if (doc.exists && mounted) {
          final data = doc.data()!;
          final loaded = UserProfile.fromJson(data);
          setState(() {
            _profile = loaded;
            if (loaded.avatarPath != null && loaded.avatarPath!.isNotEmpty) {
              _avatarFile = File(loaded.avatarPath!);
            }
          });
          // Also save to local storage for offline access
          await LocalStore.saveProfile(data);
          return;
        }
      } catch (e) {
        debugPrint('Error loading profile from Firestore: $e');
      }
    }

    // Fallback to local storage
    final json = await LocalStore.loadProfile();
    if (!mounted) return;
    if (json != null) {
      final loaded = UserProfile.fromJson(json);
      setState(() {
        _profile = loaded;
        if (loaded.avatarPath != null && loaded.avatarPath!.isNotEmpty) {
          _avatarFile = File(loaded.avatarPath!);
        }
      });
    }
  }

  void _openSettings() {
    VoiceAssistant.instance.speakKey(
      'open_settings',
      locale: Localizations.localeOf(context).languageCode,
    );
    // Use post-frame callback to avoid navigation during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
      }
    });
  }

  Future<void> _onMenuSelected(_ProfileMenu m) async {
    switch (m) {
      case _ProfileMenu.settings:
        VoiceAssistant.instance.speakKey(
          'open_settings',
          locale: Localizations.localeOf(context).languageCode,
        );
        _openSettings();
        break;
      case _ProfileMenu.feedback:
        VoiceAssistant.instance.speak('Opening email');
        _sendEmail('feedback@agroai.app', 'Feedback for AgroAI Pro');
        break;
      case _ProfileMenu.recommend:
        VoiceAssistant.instance.speak('Share app');
        await SharePlus.instance.share(
          ShareParams(text: 'Try AgroAI Pro — smart farming assistant.'),
        );
        break;
      case _ProfileMenu.contact:
        VoiceAssistant.instance.speak('Opening links');
        _openUrl(Uri.parse('https://example.com/contact'));
        break;
      case _ProfileMenu.thanks:
        if (!mounted) return;
        VoiceAssistant.instance.speak('About and licenses');
        showAboutDialog(
          context: context,
          applicationName: 'AgroAI Pro',
          applicationVersion: '1.0.0',
          children: [Text(tr('Thanks to our community and contributors!'))],
        );
        break;
      case _ProfileMenu.legal:
        if (!mounted) return;
        VoiceAssistant.instance.speak('Licenses');
        showLicensePage(context: context);
        break;
      case _ProfileMenu.quickstart:
        VoiceAssistant.instance.speak('Quickstart');
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const QuickstartScreen()));
        break;
    }
  }

  Future<void> _sendEmail(String to, String subject) async {
    final uri = Uri(
      scheme: 'mailto',
      path: to,
      queryParameters: {'subject': subject},
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openUrl(Uri uri) async {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final size = MediaQuery.of(context).size;
    final double headerH = (size.width * 0.44).clamp(180.0, 240.0);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('My profile')),
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        actions: [
          IconButton(
            tooltip: tr('Voice assistant'),
            icon: Icon(_voiceEnabled ? Icons.volume_up : Icons.volume_off),
            onPressed: () async {
              final v = !_voiceEnabled;
              setState(() => _voiceEnabled = v);
              final code = Localizations.localeOf(context).languageCode;
              // Set without awaiting before using code to avoid context-after-await warnings
              VoiceAssistant.instance.setEnabled(v);
              // Fire-and-forget speak; no need to await before UI continues
              VoiceAssistant.instance.speakKey(
                v ? 'voice_enabled' : 'voice_disabled',
                locale: code,
              );
            },
          ),
          // Voice assistant help removed (feature deprecated)
          IconButton(
            key: const Key('profile_settings_btn'),
            tooltip: tr('Settings'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: _openSettings,
          ),
          PopupMenuButton<_ProfileMenu>(
            key: const Key('profile_overflow_menu'),
            onSelected: _onMenuSelected,
            itemBuilder: (ctx) => [
              PopupMenuItem(
                value: _ProfileMenu.settings,
                child: Text(tr('Settings')),
              ),
              PopupMenuItem(
                value: _ProfileMenu.feedback,
                child: Text(tr('Give Feedback')),
              ),
              PopupMenuItem(
                value: _ProfileMenu.recommend,
                child: Text(tr('Recommend AgroAI Pro')),
              ),
              PopupMenuItem(
                value: _ProfileMenu.contact,
                child: Text(tr('Contact & Social')),
              ),
              PopupMenuItem(
                value: _ProfileMenu.thanks,
                child: Text(tr('Thanks')),
              ),
              PopupMenuItem(
                value: _ProfileMenu.legal,
                child: Text(tr('Legal Notices')),
              ),
              PopupMenuItem(
                value: _ProfileMenu.quickstart,
                child: Text(tr('Quickstart')),
              ),
            ],
          ),
        ],
      ),
      body: Stack(
        children: [
          // Decorative header gradient
          Container(
            height: headerH,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [cs.primary, cs.primaryContainer],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          // Bottom scrim to ensure text contrast
          IgnorePointer(
            child: Container(
              height: headerH,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.15),
                  ],
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 28),
                GestureDetector(
                  onTap: _pickAvatar,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      CircleAvatar(
                        radius: 56,
                        backgroundColor: cs.primaryContainer,
                        foregroundImage: _avatarFile != null
                            ? FileImage(_avatarFile!)
                            : null,
                        child: _avatarFile == null
                            ? Icon(
                                Icons.person,
                                size: 44,
                                color: cs.onPrimaryContainer,
                              )
                            : null,
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: cs.secondaryContainer,
                          child: Icon(
                            Icons.camera_alt,
                            size: 16,
                            color: cs.onSecondaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  _profile.name,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: cs.onPrimary,
                    fontWeight: FontWeight.w800,
                    shadows: const [
                      Shadow(
                        color: Colors.black26,
                        offset: Offset(0, 1),
                        blurRadius: 3,
                      ),
                      Shadow(
                        color: Colors.black12,
                        offset: Offset(0, 0),
                        blurRadius: 1,
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                ),
                const SizedBox(height: 6),
                Text(
                  _profile.email.isNotEmpty ? _profile.email : _profile.phone,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: cs.onPrimary.withValues(alpha: 0.96),
                    shadows: const [
                      Shadow(
                        color: Colors.black26,
                        offset: Offset(0, 1),
                        blurRadius: 3,
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                ),
                _AddressCard(profile: _profile),
                const SizedBox(height: 16),
                _ContactCard(profile: _profile),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: SizedBox(
          height: 56,
          child: FilledButton.icon(
            key: const Key('edit_profile_btn'),
            style: FilledButton.styleFrom(shape: const StadiumBorder()),
            onPressed: () async {
              final navigator = Navigator.of(context);
              // Capture controller before async gap
              LocaleController? localeController;
              try {
                localeController = LocaleController.of(context);
              } catch (_) {}
              final updated = await navigator.push<UserProfile>(
                MaterialPageRoute(
                  builder: (_) => _EditProfileScreen(profile: _profile),
                ),
              );
              if (!mounted) return;
              if (updated != null) {
                setState(() => _profile = updated);
                final profileData = updated.toJson();

                // Save to local storage
                await LocalStore.saveProfile(profileData);

                // Save to Firestore
                final userId = _auth.currentUser?.uid;
                if (userId != null) {
                  try {
                    final collection =
                        await UserTypeService.getUserCollection();
                    final role = await LocalStore.getUserRole();
                    await _firestore.collection(collection).doc(userId).set({
                      ...profileData,
                      'uid': userId,
                      'role': role ?? 'farmer',
                      'updatedAt': FieldValue.serverTimestamp(),
                    }, SetOptions(merge: true));
                  } catch (e) {
                    debugPrint('Error saving to Firestore: $e');
                  }
                }

                // Apply language change immediately
                try {
                  localeController?.setLocale(updated.language);
                } catch (_) {}
              }
            },
            icon: const Icon(Icons.edit),
            label: Text(tr('Edit profile')),
          ),
        ),
      ),
    );
  }

  Future<void> _pickAvatar() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: Text(tr('Take photo')),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text(tr('Choose from gallery')),
              onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked == null) return;
    if (!mounted) return;

    final file = File(picked.path);
    setState(() => _avatarFile = file);

    // Upload to Firebase Storage
    final userId = _auth.currentUser?.uid;
    String? downloadUrl;
    if (userId != null && CostControls.cloudStorageEnabled) {
      try {
        final ref = _storage
            .ref()
            .child('farmers')
            .child(userId)
            .child('avatar.jpg');
        await ref.putFile(file);
        downloadUrl = await ref.getDownloadURL();
      } catch (e) {
        debugPrint('Error uploading avatar: $e');
      }
    }

    // Persist avatar path into profile
    final updated = _profile.copyWith(avatarPath: downloadUrl ?? file.path);
    setState(() => _profile = updated);
    final profileData = updated.toJson();
    await LocalStore.saveProfile(profileData);

    // Save to Firestore
    if (userId != null && downloadUrl != null) {
      try {
        final collection = await UserTypeService.getUserCollection();
        await _firestore.collection(collection).doc(userId).set({
          'avatarPath': downloadUrl,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Error saving avatar to Firestore: $e');
      }
    }
  }
}

enum _ProfileMenu {
  settings,
  feedback,
  recommend,
  contact,
  thanks,
  legal,
  quickstart,
}

class _AddressCard extends StatefulWidget {
  final UserProfile profile;
  const _AddressCard({required this.profile});

  @override
  State<_AddressCard> createState() => _AddressCardState();
}

class _AddressCardState extends State<_AddressCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final titleStyle = Theme.of(
      context,
    ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800);
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w700),
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('Address.'), style: titleStyle),
          const SizedBox(height: 8),
          row(tr('Pin code'), widget.profile.pincode),
          row(tr('State'), widget.profile.state),
          row(tr('District'), widget.profile.district),
          row(tr('City'), widget.profile.taluka),
          row(tr('Village'), widget.profile.village),
        ],
      ),
    );
  }
}

class _ContactCard extends StatefulWidget {
  final UserProfile profile;
  const _ContactCard({required this.profile});

  @override
  State<_ContactCard> createState() => _ContactCardState();
}

class _ContactCardState extends State<_ContactCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget row(IconData icon, String label) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: cs.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label.isEmpty ? '-' : label,
              style: const TextStyle(fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Contact'),
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          row(Icons.email_outlined, widget.profile.email),
          row(Icons.phone_outlined, widget.profile.phone),
        ],
      ),
    );
  }
}

class _EditProfileScreen extends StatefulWidget {
  final UserProfile profile;
  const _EditProfileScreen({required this.profile});

  @override
  State<_EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<_EditProfileScreen>
    with TranslationMixin {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _bio;
  late TextEditingController _email;
  late TextEditingController _phone;
  late TextEditingController _stateCtrl;
  late TextEditingController _districtCtrl;
  late TextEditingController _cityCtrl;
  late TextEditingController _villageCtrl;
  late TextEditingController _pincodeCtrl;
  late TextEditingController _talukaCtrl;
  late Locale _language;
  late Set<String> _communityLangs;
  double? _latitude;
  double? _longitude;
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  static const _appLangs = [
    ('en', 'English'),
    ('hi', 'हिंदी'),
    ('kn', 'ಕನ್ನಡ'),
    ('te', 'తెలుగు'),
    ('ta', 'தமிழ்'),
  ];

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

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.profile.name);
    _bio = TextEditingController(text: widget.profile.bio ?? '');
    _email = TextEditingController(text: widget.profile.email);
    _phone = TextEditingController(text: widget.profile.phone);
    _stateCtrl = TextEditingController(text: widget.profile.state);
    _districtCtrl = TextEditingController(text: widget.profile.district);
    _cityCtrl = TextEditingController(
      text: widget.profile.taluka,
    ); // City field
    _villageCtrl = TextEditingController(
      text: widget.profile.village,
    ); // Village field
    _pincodeCtrl = TextEditingController(text: widget.profile.pincode);
    _talukaCtrl = TextEditingController(text: widget.profile.taluka);
    _language = widget.profile.language;
    _communityLangs = {...widget.profile.communityLanguages};
    _loadExistingCoordinates();
  }

  Future<void> _loadExistingCoordinates() async {
    final profile = await LocalStore.loadProfile();
    if (profile != null && mounted) {
      setState(() {
        _latitude = (profile['lat'] ?? profile['latitude']) as double?;
        _longitude = (profile['lon'] ?? profile['longitude']) as double?;
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _email.dispose();
    _phone.dispose();
    _stateCtrl.dispose();
    _districtCtrl.dispose();
    _cityCtrl.dispose();
    _villageCtrl.dispose();
    _pincodeCtrl.dispose();
    _talukaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Edit profile')),
        actions: [
          // Voice assistant help removed (feature deprecated)
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _save,
            tooltip: tr('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            // Avatar placeholder
            Center(
              child: CircleAvatar(
                radius: 40,
                backgroundColor: cs.primaryContainer,
                child: Icon(Icons.person, color: cs.onPrimaryContainer),
              ),
            ),
            const SizedBox(height: 20),
            _sectionTitle(context, tr('General')),
            TextFormField(
              controller: _name,
              decoration: InputDecoration(labelText: tr('Enter your name')),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? tr('Required') : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              decoration: InputDecoration(labelText: tr('Email')),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              decoration: InputDecoration(labelText: tr('Phone')),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bio,
              decoration: InputDecoration(
                labelText: tr('Describe yourself to others'),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 20),
            _sectionTitle(context, tr('Language & Country')),
            DropdownButtonFormField<Locale>(
              initialValue: _language,
              decoration: InputDecoration(labelText: tr('Select app language')),
              items: [
                for (final (code, label) in _appLangs)
                  DropdownMenuItem(value: Locale(code), child: Text(label)),
              ],
              onChanged: (loc) => setState(() => _language = loc ?? _language),
            ),
            const SizedBox(height: 12),
            _ReadOnlyTile(title: tr('App country'), value: tr('India')),
            const SizedBox(height: 20),
            _sectionTitle(context, tr('Address')),
            LayoutBuilder(
              builder: (context, c) {
                final narrow = c.maxWidth < 360;
                return Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: narrow ? c.maxWidth : 160,
                        maxWidth: narrow ? c.maxWidth : c.maxWidth - 200,
                      ),
                      child: Text(
                        tr('Where are you located?'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _useMyLocation,
                      icon: const Icon(Icons.my_location, size: 18),
                      label: Text(tr('Use my location')),
                    ),
                    TextButton(
                      key: const Key('detect_again_btn'),
                      onPressed: _useMyLocation,
                      child: Text(tr('Detect again')),
                    ),
                  ],
                );
              },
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
              decoration: InputDecoration(labelText: tr('State')),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? tr('Required') : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _districtCtrl,
              decoration: InputDecoration(labelText: tr('District')),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? tr('Required') : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cityCtrl,
              decoration: InputDecoration(labelText: tr('City')),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? tr('Required') : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _villageCtrl,
              decoration: InputDecoration(
                labelText: tr('Village'),
                helperText: tr('Primary location for weather & nearby stores'),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? tr('Required') : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _talukaCtrl,
              decoration: InputDecoration(labelText: tr('Taluka (optional)')),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _pincodeCtrl,
              decoration: InputDecoration(labelText: tr('Pin code')),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (v) {
                final value = (v ?? '').trim();
                if (value.isEmpty) return tr('Enter a valid 6-digit PIN code');
                final isValid = RegExp(r'^\d{6}$').hasMatch(value);
                return isValid ? null : tr('Enter a valid 6-digit PIN code');
              },
            ),
            const SizedBox(height: 20),
            _sectionTitle(context, tr('Your Community languages')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (code, label) in _appLangs)
                  FilterChip(
                    label: Text(label),
                    selected: _communityLangs.contains(code),
                    onSelected: (sel) => setState(() {
                      if (sel) {
                        _communityLangs.add(code);
                      } else {
                        _communityLangs.remove(code);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            _sectionTitle(context, tr('Account')),
            ListTile(
              leading: const Icon(Icons.logout),
              title: Text(tr('Sign out')),
              onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(tr('Sign out?')),
                    content: Text(
                      tr('You will be returned to the sign-in screen.'),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text(tr('Cancel')),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(tr('Sign out')),
                      ),
                    ],
                  ),
                );
                // Guard immediately after awaiting the dialog
                if (!context.mounted) return;
                if (ok == true) {
                  await AuthService.signOut(context);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 4),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w800,
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );

  void _save() async {
    if (!_formKey.currentState!.validate()) return;
    final updated = widget.profile.copyWith(
      name: _name.text.trim(),
      email: _email.text.trim(),
      phone: _phone.text.trim(),
      bio: _bio.text.trim().isEmpty ? null : _bio.text.trim(),
      pincode: _pincodeCtrl.text.trim(),
      state: _stateCtrl.text.trim(),
      district: _districtCtrl.text.trim(),
      taluka: _cityCtrl.text.trim(), // City
      village: _villageCtrl.text.trim(), // Village (primary location)
      language: _language,
      communityLanguages: _communityLangs,
    );

    final jsonData = updated.toJson();

    // Add GPS coordinates if available
    if (_latitude != null && _longitude != null) {
      jsonData['lat'] = _latitude;
      jsonData['lon'] = _longitude;
      jsonData['latitude'] = _latitude;
      jsonData['longitude'] = _longitude;
    }

    // Save to local storage
    await LocalStore.saveProfile(jsonData);

    // Save to Firestore
    final userId = _auth.currentUser?.uid;
    if (userId != null) {
      try {
        final collection = await UserTypeService.getUserCollection();
        final role = await LocalStore.getUserRole();
        await _firestore.collection(collection).doc(userId).set({
          ...jsonData,
          'uid': userId,
          'role': role ?? 'farmer',
          'updatedAt': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Error saving profile to Firestore: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${tr('Error saving to cloud:')} $e')),
          );
        }
      }
    }

    if (!mounted) return;
    Navigator.of(context).pop(updated);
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
          SnackBar(content: Text(tr('Location permission denied'))),
        );
        return;
      }

      // Get GPS position with high accuracy
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy
              .high, // Changed from medium to high for better accuracy
        ),
      );

      // Try Google Maps Geocoding first (more accurate and detailed)
      Map<String, dynamic>? locationData;
      String locationSource = 'Google Maps';

      try {
        locationData = await GoogleGeocodingService.reverseGeocode(
          lat: pos.latitude,
          lon: pos.longitude,
        );
      } catch (e) {
        // Fallback to local geocoding package if Google Maps fails
        debugPrint('Google Geocoding failed, using fallback: $e');
        locationSource = 'Device Geocoding';

        final places = await geocoding.placemarkFromCoordinates(
          pos.latitude,
          pos.longitude,
        );

        if (places.isNotEmpty) {
          final p = places.first;
          locationData = {
            'village': p.subLocality ?? p.locality ?? '',
            'city': p.locality ?? '',
            'district': p.subAdministrativeArea ?? '',
            'state': p.administrativeArea ?? '',
            'postalCode': p.postalCode ?? '',
          };
        }
      }

      if (locationData != null && mounted) {
        setState(() {
          // Save GPS coordinates
          _latitude = pos.latitude;
          _longitude = pos.longitude;

          final gpsState = locationData!['state'] as String?;
          if (gpsState != null && _indianStates.contains(gpsState)) {
            _stateCtrl.text = gpsState;
          }
          _districtCtrl.text =
              locationData['district'] as String? ?? _districtCtrl.text;
          _cityCtrl.text = locationData['city'] as String? ?? _cityCtrl.text;
          _villageCtrl.text =
              locationData['village'] as String? ?? _villageCtrl.text;
          _pincodeCtrl.text =
              locationData['postalCode'] as String? ?? _pincodeCtrl.text;
        });

        messenger.showSnackBar(
          SnackBar(
            content: Text(
              '${tr('📍 Location detected via')} $locationSource\n'
              '${tr('GPS:')} ${pos.latitude.toStringAsFixed(6)}, ${pos.longitude.toStringAsFixed(6)}',
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('${tr('Unable to fetch location:')} ${e.toString()}'),
        ),
      );
    }
  }
}

class _ReadOnlyTile extends StatelessWidget {
  final String title;
  final String value;
  const _ReadOnlyTile({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: Theme.of(context).textTheme.bodySmall),
      subtitle: Text(value, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
