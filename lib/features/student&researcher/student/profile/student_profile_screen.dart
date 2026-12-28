// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations
import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import '/app/local_store.dart';
import '/services/translation/unified_translation_service.dart';
import '/app/app_routes.dart';
import '/widgets/role_pill.dart';
import '/app/auth_service.dart';
import 'services/profile_service.dart';
import '/services/translation/translation_mixin.dart';

class StudentProfileScreen extends StatefulWidget {
  const StudentProfileScreen({super.key});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen>
    with TranslationMixin {
  // Real-time Firebase integration
  final ProfileService _profileService = ProfileService();
  StreamSubscription? _profileSubscription;
  bool _loading = true;

  // whether we're showing the read-only profile view or the editable form
  bool _editing = false;
  // if the profile appeared empty when the screen was opened (used to preserve
  // original setup behavior which navigates onward after initial save)
  bool _wasEmptyBeforeLoad = true;
  // phone is stored in LocalStore profile.v1 (auth flow). Load it for display.
  String _phone = '';
  String? _role;
  String? _photoPath;
  String? _photoThumbPath;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  // role is persisted to LocalStore; no local cached field required here
  final TextEditingController _name = TextEditingController();
  final TextEditingController _emailOrId = TextEditingController();
  final TextEditingController _country = TextEditingController(text: 'India');
  final TextEditingController _state = TextEditingController();
  final TextEditingController _city = TextEditingController();
  final TextEditingController _district = TextEditingController();
  final TextEditingController _institute = TextEditingController();
  final TextEditingController _university = TextEditingController();
  final TextEditingController _fieldOfStudy = TextEditingController();
  // researcher editable controllers (also edited from researcher screen)
  final TextEditingController _researcherOrgCtrl = TextEditingController();
  final TextEditingController _researcherFieldCtrl = TextEditingController();
  final TextEditingController _researcherWebsiteCtrl = TextEditingController();
  final TextEditingController _researcherOrcidCtrl = TextEditingController();
  String _academicLevel = 'Undergraduate';
  final Set<String> _researchInterests = {};
  final Set<String> _communityLangs = {'English'};
  // researcher fields (optional)
  String _researcherOrg = '';
  String _researcherField = '';
  String _researcherWebsite = '';
  String _researcherOrcid = '';
  bool _enableResearchTools = false;
  bool _shareAnonymized = false;
  // If navigation passed an argument to force edit mode, record it here.
  bool _forceEdit = false;

  Future<void> _initializeLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final languageCode = prefs.getString('selected_language') ?? 'en';
      await UnifiedTranslationService().setTargetLanguage(languageCode);
    } catch (e) {
      // Silently fail
    }
  }

  static const List<String> _interestOptions = [
    'AI in Agri',
    'Crop Disease',
    'Precision Farming',
    'Soil Science',
    'Remote Sensing',
    'Data Science',
  ];

  static const List<String> _languageOptions = [
    'English',
    'हिंदी',
    'ಕನ್ನಡ',
    'తెలుగు',
    'தமிழ்',
  ];

  // Indian states & union territories (short list)
  static const List<String> _indiaStates = [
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
    'Delhi',
    'Jammu and Kashmir',
    'Ladakh',
    'Puducherry',
    'Chandigarh',
  ];

  static const List<String> _levels = [
    'Undergraduate',
    'Postgraduate',
    'Research Scholar',
    'PhD',
  ];

  @override
  void initState() {
    super.initState();
    _preloadStudentProfileTranslations();
    _initializeLanguage();
    // Start real-time Firebase updates
    _startRealTimeUpdates();
    // Defer loading profile until after initial route arguments are available
    // via didChangeDependencies which runs shortly after initState.
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProfile());
  }

  void _preloadStudentProfileTranslations() {
    // Screen title and header
    tr('My profile');
    tr('Student Profile');
    tr('Profile');

    // Role selection
    tr('Student');
    tr('Researcher');

    // Profile sections
    tr('Education');
    tr('Contact');
    tr('Address');

    // Personal information fields
    tr('Full name');
    tr('Email');
    tr('Phone');
    tr('Country');
    tr('State');
    tr('City');
    tr('District');

    // Education fields
    tr('Institution');
    tr('University');
    tr('Field of Study');
    tr('Field of study');
    tr('Academic Level');
    tr('Academic level');

    // Academic levels
    tr('Undergraduate');
    tr('Postgraduate');
    tr('Research Scholar');
    tr('PhD');

    // Research interests
    tr('Research Interests');
    tr('Research interests');
    tr('AI in Agri');
    tr('Crop Disease');
    tr('Precision Farming');
    tr('Soil Science');
    tr('Remote Sensing');
    tr('Data Science');

    // Community languages
    tr('Community languages');
    tr('English');
    tr('हिंदी');
    tr('ಕನ್ನಡ');
    tr('తెలుగు');
    tr('தமிழ்');

    // Indian states
    tr('Andhra Pradesh');
    tr('Karnataka');
    tr('Kerala');
    tr('Tamil Nadu');
    tr('Telangana');
    tr('Maharashtra');
    tr('Gujarat');
    tr('Rajasthan');
    tr('Punjab');
    tr('Haryana');
    tr('Uttar Pradesh');
    tr('Bihar');
    tr('West Bengal');
    tr('Madhya Pradesh');
    tr('Delhi');

    // Researcher features
    tr('Enable Research Tools');
    tr('Enable researcher features?');
    tr(
      'Enabling researcher features will allow you to add researcher-specific details and access research tools. Continue?',
    );
    tr('Yes, enable');
    tr('Switch to Student?');
    tr(
      'Switching back to Student will remove researcher-specific details from your profile. Do you want to continue?',
    );
    tr('Yes, remove');
    tr('Simulation, dataset upload and analysis tools');
    tr('I agree to share anonymized research data for collaboration');

    // Photo actions
    tr('Take Photo');
    tr('Choose from Gallery');
    tr('Remove Photo');
    tr('Remove photo?');
    tr('Are you sure you want to remove your profile photo?');
    tr('Remove');
    tr('Profile photo uploaded to cloud');
    tr('Profile photo removed');
    tr('Failed to upload photo');
    tr('Failed to pick photo: {error}');

    // Actions
    tr('Edit profile');
    tr('Save');
    tr('Clear');
    tr('Cancel');
    tr('Sign out');
    tr('Sign out?');
    tr('You will be returned to the sign-in screen.');

    // Validation messages
    tr('Please enter your name');
    tr('Please enter district');
    tr('Please enter university');
    tr('Please select a state');
    tr('Please enter a district');
    tr('Please enter a university');

    // Status messages
    tr('Profile saved');
    tr('Profile cleared');
    tr('Failed to save profile. Please try again.');
    tr('Loading...');
    tr('Processing...');

    // Indian states (additional)
    tr('Arunachal Pradesh');
    tr('Assam');
    tr('Chhattisgarh');
    tr('Goa');
    tr('Himachal Pradesh');
    tr('Jharkhand');
    tr('Manipur');
    tr('Meghalaya');
    tr('Mizoram');
    tr('Nagaland');
    tr('Odisha');
    tr('Sikkim');
    tr('Tripura');
    tr('Uttarakhand');
    tr('Jammu and Kashmir');
    tr('Ladakh');
    tr('Puducherry');
    tr('Chandigarh');

    // Additional UI elements
    tr('India');
    tr('Select');
    tr('Choose');
    tr('Update');
    tr('Submit');
    tr('Close');
    tr('Back');
    tr('Next');
    tr('Done');

    debugPrint('✅ Student Profile Screen: All translations preloaded');
  }

  void _startRealTimeUpdates() {
    _profileSubscription = _profileService.getProfileStream().listen((profile) {
      if (mounted) {
        setState(() {
          // Update from Firebase real-time data
          _name.text = profile['name'] ?? '';
          _emailOrId.text = profile['email_or_id'] ?? '';
          _phone = profile['phone'] ?? '';
          _country.text = profile['country'] ?? 'India';
          _state.text = profile['state'] ?? '';
          _city.text = profile['city'] ?? '';
          _district.text = profile['district'] ?? '';
          _institute.text = profile['institute'] ?? '';
          _university.text = profile['university'] ?? '';
          _fieldOfStudy.text = profile['field_of_study'] ?? '';
          _academicLevel = profile['academic_level'] ?? 'Undergraduate';

          // Update photo URL from Firebase
          if (profile['photo_url'] != null &&
              profile['photo_url'].toString().isNotEmpty) {
            _photoPath = profile['photo_url'];
          }

          // Update research interests
          final interests = profile['research_interests'] as List<dynamic>?;
          if (interests != null) {
            _researchInterests.clear();
            _researchInterests.addAll(interests.cast<String>());
          }

          // Update community languages
          final langs = profile['community_languages'] as List<dynamic>?;
          if (langs != null) {
            _communityLangs.clear();
            _communityLangs.addAll(langs.cast<String>());
          }

          // Update researcher fields
          _researcherOrg = profile['researcher_org'] ?? '';
          _researcherField = profile['researcher_field'] ?? '';
          _researcherWebsite = profile['researcher_website'] ?? '';
          _researcherOrcid = profile['researcher_orcid'] ?? '';
          _researcherOrgCtrl.text = _researcherOrg;
          _researcherFieldCtrl.text = _researcherField;
          _researcherWebsiteCtrl.text = _researcherWebsite;
          _researcherOrcidCtrl.text = _researcherOrcid;

          _enableResearchTools = false;
          _shareAnonymized = profile['share_anonymized'] ?? false;

          _loading = false;
        });
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments as Map?;
    if (args != null && args['forceEdit'] == true) {
      _forceEdit = true;
    }
  }

  @override
  void dispose() {
    _profileSubscription?.cancel();
    _name.dispose();
    _emailOrId.dispose();
    _country.dispose();
    _state.dispose();
    _city.dispose();
    _district.dispose();
    _institute.dispose();
    _university.dispose();
    _fieldOfStudy.dispose();
    _researcherOrgCtrl.dispose();
    _researcherFieldCtrl.dispose();
    _researcherWebsiteCtrl.dispose();
    _researcherOrcidCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    // Also load profile.v1 from LocalStore to get phone/contact and detect
    // whether a profile already existed (initial setup flow).
    final profile = await LocalStore.loadProfile();
    if (profile != null && profile.isNotEmpty) {
      _phone = (profile['phone'] as String?) ?? '';
      // Check if this is a complete profile (has name) vs just auth data (phone/email only)
      final hasName =
          profile['name'] != null &&
          (profile['name'] as String).trim().isNotEmpty;
      final existingStudentName = prefs.getString(_Prefs.studentName) ?? '';
      _wasEmptyBeforeLoad = !hasName && existingStudentName.isEmpty;

      // Load photo from profile if available (priority over prefs)
      final profilePhoto = profile['photo'] as String?;
      if (profilePhoto != null && profilePhoto.isNotEmpty) {
        _photoPath = profilePhoto;
      }
    }

    // load persisted role from LocalStore (RoleSelector persists there)
    final savedRole = await LocalStore.getUserRole();
    if (!mounted) return;
    setState(() {
      _role = savedRole;
      // Load photo from prefs only if not already loaded from profile
      _photoPath ??= prefs.getString(_Prefs.studentPhoto);
      _photoThumbPath = prefs.getString(_Prefs.studentPhotoThumb);
      _name.text = prefs.getString(_Prefs.studentName) ?? '';
      _emailOrId.text = prefs.getString(_Prefs.studentEmailOrId) ?? '';
      _country.text = prefs.getString(_Prefs.studentCountry) ?? 'India';
      _state.text = prefs.getString(_Prefs.studentState) ?? '';
      _city.text = prefs.getString(_Prefs.studentCity) ?? '';
      _district.text = prefs.getString(_Prefs.studentDistrict) ?? '';
      _institute.text = prefs.getString(_Prefs.studentInstitute) ?? '';
      _university.text = prefs.getString(_Prefs.studentUniversity) ?? '';
      _fieldOfStudy.text = prefs.getString(_Prefs.studentFieldOfStudy) ?? '';
      _academicLevel =
          prefs.getString(_Prefs.studentAcademicLevel) ?? _academicLevel;
      final interests =
          prefs.getStringList(_Prefs.studentResearchInterests) ?? [];
      _researchInterests.clear();
      _researchInterests.addAll(interests);
      final langs = prefs.getStringList(_Prefs.studentCommunityLangs) ?? [];
      _communityLangs.clear();
      if (langs.isEmpty) _communityLangs.add('English');
      _communityLangs.addAll(langs);
      _enableResearchTools =
          prefs.getBool(_Prefs.studentEnableResearchTools) ?? false;
      _shareAnonymized = prefs.getBool(_Prefs.studentShareAnonymized) ?? false;
      // load any researcher fields that might be stored in the central profile
      // prefer central profile values, fall back to prefs
      _researcherOrg =
          (profile?['researcher_org'] as String?) ??
          prefs.getString('researcher_org') ??
          '';
      _researcherField =
          (profile?['researcher_field'] as String?) ??
          prefs.getString('researcher_field') ??
          '';
      _researcherWebsite =
          (profile?['researcher_website'] as String?) ??
          prefs.getString('researcher_website') ??
          '';
      _researcherOrcid =
          (profile?['researcher_orcid'] as String?) ??
          prefs.getString('researcher_orcid') ??
          '';
      _researcherOrgCtrl.text = _researcherOrg;
      _researcherFieldCtrl.text = _researcherField;
      _researcherWebsiteCtrl.text = _researcherWebsite;
      _researcherOrcidCtrl.text = _researcherOrcid;
      // If the profile was empty when this screen opened, switch into
      // editing mode so the user completes setup (name, contact, etc.).
      // This ensures the post-auth flow shows the editable profile form
      // and then continues to medical crop selection and home.
      _editing = _wasEmptyBeforeLoad || _forceEdit;
    });

    // Migrate local profile to Firebase if exists
    _migrateLocalProfile(prefs);
  }

  Future<void> _migrateLocalProfile(SharedPreferences prefs) async {
    try {
      final name = prefs.getString(_Prefs.studentName) ?? '';
      if (name.isNotEmpty) {
        // Check if profile already exists in Firebase
        final exists = await _profileService.profileExists();
        if (!exists) {
          // Build local profile map for migration
          final localProfile = <String, dynamic>{
            'name': name,
            'email': prefs.getString(_Prefs.studentEmailOrId),
            'phone': _phone,
            'country': prefs.getString(_Prefs.studentCountry),
            'state': prefs.getString(_Prefs.studentState),
            'city': prefs.getString(_Prefs.studentCity),
            'district': prefs.getString(_Prefs.studentDistrict),
            'institute': prefs.getString(_Prefs.studentInstitute),
            'university': prefs.getString(_Prefs.studentUniversity),
            'field_of_study': prefs.getString(_Prefs.studentFieldOfStudy),
            'academic_level': prefs.getString(_Prefs.studentAcademicLevel),
            'research_interests': prefs.getStringList(
              _Prefs.studentResearchInterests,
            ),
            'community_languages': prefs.getStringList(
              _Prefs.studentCommunityLangs,
            ),
            'enable_research_tools': prefs.getBool(
              _Prefs.studentEnableResearchTools,
            ),
            'share_anonymized': prefs.getBool(_Prefs.studentShareAnonymized),
            'researcher_org': prefs.getString('researcher_org'),
            'researcher_field': prefs.getString('researcher_field'),
            'researcher_website': prefs.getString('researcher_website'),
            'researcher_orcid': prefs.getString('researcher_orcid'),
          };

          // Migrate to Firebase
          await _profileService.syncLocalProfileToFirebase(localProfile);
        }
      }
    } catch (_) {
      // Silent migration - don't interrupt user experience
    }
  }

  Future<void> _setRole(String newRole) async {
    await LocalStore.setUserRole('student');
    if (!mounted) return;
    setState(() => _role = 'student');
  }

  Future<void> _toggleRole() async {
    await _setRole('student');
  }

  Future<void> _save() async {
    // Basic validation before saving
    if (_state.text.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('Please select a state'))));
      return;
    }
    if (_district.text.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('Please enter a district'))));
      return;
    }
    if (_university.text.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('Please enter a university'))));
      return;
    }

    // Show loading indicator
    setState(() => _loading = true);

    // Save to Firebase with ProfileService
    final success = await _profileService.updateProfile(
      name: _name.text.trim(),
      email: _emailOrId.text.trim(),
      phone: _phone,
      country: _country.text.trim(),
      state: _state.text.trim(),
      city: _city.text.trim(),
      district: _district.text.trim(),
      institute: _institute.text.trim(),
      university: _university.text.trim(),
      fieldOfStudy: _fieldOfStudy.text.trim(),
      academicLevel: _academicLevel,
      researchInterests: _researchInterests.toList(),
      communityLanguages: _communityLangs.toList(),
      enableResearchTools: false,
      shareAnonymized: _shareAnonymized,
      photoUrl: _photoPath,
      researcherOrg: _researcherOrgCtrl.text.trim(),
      researcherField: _researcherFieldCtrl.text.trim(),
      researcherWebsite: _researcherWebsiteCtrl.text.trim(),
      researcherOrcid: _researcherOrcidCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Failed to save profile. Please try again.')),
        ),
      );
      return;
    }

    // Also save to SharedPreferences for backward compatibility
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_Prefs.studentName, _name.text.trim());
    await prefs.setString(_Prefs.studentEmailOrId, _emailOrId.text.trim());
    await prefs.setString(_Prefs.studentCountry, _country.text.trim());
    await prefs.setString(_Prefs.studentState, _state.text.trim());
    await prefs.setString(_Prefs.studentCity, _city.text.trim());
    await prefs.setString(_Prefs.studentDistrict, _district.text.trim());
    await prefs.setString(_Prefs.studentInstitute, _institute.text.trim());
    await prefs.setString(_Prefs.studentUniversity, _university.text.trim());
    await prefs.setString(
      _Prefs.studentFieldOfStudy,
      _fieldOfStudy.text.trim(),
    );
    await prefs.setString(_Prefs.studentAcademicLevel, _academicLevel);
    await prefs.setStringList(
      _Prefs.studentResearchInterests,
      _researchInterests.toList(),
    );
    await prefs.setStringList(
      _Prefs.studentCommunityLangs,
      _communityLangs.toList(),
    );
    await prefs.setBool(_Prefs.studentEnableResearchTools, false);
    await prefs.setBool(_Prefs.studentShareAnonymized, _shareAnonymized);

    // Clear dashboard data when switching modes to ensure fresh start
    if (_enableResearchTools) {
      // Switching to researcher mode - clear student dashboard data
      await prefs.remove('student_recent_papers.v1');
      await prefs.remove('student_saved_datasets.v1');
      await prefs.remove('student_experiments.v1');
      await prefs.remove('student_notifications.v1');
      await prefs.remove('student_research_challenges.v1');
      await prefs.remove('student_upcoming_events.v1');
      await prefs.remove('student_daily_insights.v1');
      await prefs.remove('student_theme_mode.v1');
      await prefs.remove('student_saved_workspace.v1');
    } else {
      // Switching to student mode - clear researcher dashboard data
      await prefs.remove('researcher_publications.v1');
      await prefs.remove('researcher_projects.v1');
      await prefs.remove('researcher_grants.v1');
      await prefs.remove('researcher_collaborations.v1');
      await prefs.remove('researcher_field_trials.v1');
      await prefs.remove('researcher_notifications.v1');
      await prefs.remove('researcher_conferences.v1');
    }

    // persist photo path if present
    if (_photoPath != null) {
      await prefs.setString(_Prefs.studentPhoto, _photoPath!);
    }
    // persist researcher fields into prefs when present
    final rOrg = _researcherOrgCtrl.text.trim();
    final rField = _researcherFieldCtrl.text.trim();
    final rWebsite = _researcherWebsiteCtrl.text.trim();
    if (rOrg.isNotEmpty) {
      await prefs.setString('researcher_org', rOrg);
    } else {
      await prefs.remove('researcher_org');
    }
    // ORCID
    final rOrcid = _researcherOrcidCtrl.text.trim();
    if (rOrcid.isNotEmpty) {
      await prefs.setString('researcher_orcid', rOrcid);
    } else {
      await prefs.remove('researcher_orcid');
    }
    if (rField.isNotEmpty) {
      await prefs.setString('researcher_field', rField);
    } else {
      await prefs.remove('researcher_field');
    }
    if (rWebsite.isNotEmpty) {
      await prefs.setString('researcher_website', rWebsite);
    } else {
      await prefs.remove('researcher_website');
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr('Profile saved'))));
    // Update central profile store so other UI (drawer, app bar) updates
    // reactively. Merge with any existing profile.v1 so we don't drop auth
    // contact info.
    try {
      final existing = await LocalStore.loadProfile() ?? <String, dynamic>{};
      // Merge meaningful student fields so the central profile store
      // reflects the saved values immediately for listeners (drawer, app bar)
      existing['name'] = _name.text.trim();
      // emailOrId is stored as the contact/email field in the student prefs
      final emailOrId = _emailOrId.text.trim();
      if (emailOrId.isNotEmpty) existing['email'] = emailOrId;
      // If we have a photo path from the student screen, include it
      if (_photoPath != null && _photoPath!.isNotEmpty) {
        existing['photo'] = _photoPath;
      } else if (_photoThumbPath != null && _photoThumbPath!.isNotEmpty) {
        existing['photo'] = _photoThumbPath;
      }
      // Merge researcher fields too
      if (rOrg.isNotEmpty) {
        existing['researcher_org'] = rOrg;
      } else {
        existing.remove('researcher_org');
      }
      if (rField.isNotEmpty) {
        existing['researcher_field'] = rField;
      } else {
        existing.remove('researcher_field');
      }
      if (rWebsite.isNotEmpty) {
        existing['researcher_website'] = rWebsite;
      } else {
        existing.remove('researcher_website');
      }
      // Keep any existing phone (auth) value if present; don't overwrite with empty
      if ((existing['phone'] as String?)?.isNotEmpty != true) {
        // if prefs had a phone field saved locally (unlikely) prefer it
        // otherwise leave phone as-is (auth data)
        // no-op here
      }
      await LocalStore.saveProfile(existing);
    } catch (_) {}
    // Guard the use of context after awaiting async work above.
    if (!mounted) return;
    if (_wasEmptyBeforeLoad) {
      Navigator.of(context).pushNamed(AppRoutes.medicalCropSelection);
    } else {
      // Pop back to previous screen with a flag to indicate profile was updated
      setState(() => _editing = false);
      // Notify that settings may have changed
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _clearProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_Prefs.studentName);
    await prefs.remove(_Prefs.studentEmailOrId);
    await prefs.remove(_Prefs.studentCountry);
    await prefs.remove(_Prefs.studentState);
    await prefs.remove(_Prefs.studentCity);
    await prefs.remove(_Prefs.studentDistrict);
    await prefs.remove(_Prefs.studentInstitute);
    await prefs.remove(_Prefs.studentUniversity);
    await prefs.remove(_Prefs.studentFieldOfStudy);
    await prefs.remove(_Prefs.studentAcademicLevel);
    await prefs.remove(_Prefs.studentResearchInterests);
    await prefs.remove(_Prefs.studentCommunityLangs);
    await prefs.remove(_Prefs.studentEnableResearchTools);
    await prefs.remove(_Prefs.studentShareAnonymized);
    await prefs.remove(_Prefs.studentPhoto);
    await prefs.remove('researcher_org');
    await prefs.remove('researcher_field');
    await prefs.remove('researcher_website');
    if (!mounted) return;
    setState(() {
      _name.clear();
      _emailOrId.clear();
      _country.text = 'India';
      _state.clear();
      _city.clear();
      _district.clear();
      _institute.clear();
      _university.clear();
      _fieldOfStudy.clear();
      _academicLevel = 'Undergraduate';
      _researchInterests.clear();
      _communityLangs
        ..clear()
        ..add('English');
      _enableResearchTools = false;
      _shareAnonymized = false;
      _photoPath = null;
      _researcherOrgCtrl.clear();
      _researcherFieldCtrl.clear();
      _researcherWebsiteCtrl.clear();
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr('Profile cleared'))));
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: source,
        maxWidth: 1200,
        imageQuality: 85,
      );
      if (image == null) return;

      if (!mounted) return;
      setState(() => _loading = true);

      // Upload to Firebase Storage
      final photoUrl = await _profileService.uploadProfilePhoto(
        File(image.path),
      );

      if (photoUrl != null) {
        // Update profile with new photo URL
        await _profileService.updateProfile(
          name: _name.text.trim(),
          photoUrl: photoUrl,
        );

        // Also save to SharedPreferences for backward compatibility
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_Prefs.studentPhoto, photoUrl);

        // Update LocalStore profile immediately so it reflects in the drawer/app bar
        try {
          final existing =
              await LocalStore.loadProfile() ?? <String, dynamic>{};
          existing['photo'] = photoUrl;
          await LocalStore.saveProfile(existing);
        } catch (_) {}

        if (!mounted) return;
        setState(() {
          _photoPath = photoUrl;
          _loading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('Profile photo uploaded to cloud'))),
        );
      } else {
        if (!mounted) return;
        setState(() => _loading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('Failed to upload photo'))));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Failed to pick photo: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
        ),
      );
    }
  }

  Future<void> _removePhoto() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Remove photo?')),
        content: Text(
          tr('Are you sure you want to remove your profile photo?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Remove')),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _loading = true);

    // Delete from Firebase Storage
    await _profileService.deleteProfilePhoto();

    // Also remove from SharedPreferences for backward compatibility
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_Prefs.studentPhoto);
    await prefs.remove(_Prefs.studentPhotoThumb);

    // Update LocalStore profile to remove photo
    try {
      final existing = await LocalStore.loadProfile() ?? <String, dynamic>{};
      existing.remove('photo');
      await LocalStore.saveProfile(existing);
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _loading = false;
      _photoPath = null;
      _photoThumbPath = null;
    });

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr('Profile photo removed'))));
  }

  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: Text(tr('Take Photo')),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text(tr('Choose from Gallery')),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.gallery);
              },
            ),
            if (_photoPath != null && _photoPath!.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: Text(
                  tr('Remove Photo'),
                  style: const TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _removePhoto();
                },
              ),
            ListTile(
              leading: const Icon(Icons.close),
              title: Text(tr('Cancel')),
              onTap: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          children: [
            Text(tr('My profile')),
            if (_loading) ...[
              const SizedBox(width: 12),
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ],
          ],
        ),
        actions: [
          if (_role != null)
            Padding(
              padding: const EdgeInsets.only(right: 12.0),
              child: RolePill(
                roleKey: _role ?? 'student',
                label: tr('Student'),
                icon: Icons.school_outlined,
                selected: true,
                onTap: _toggleRole,
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!_editing) ...[
              Center(
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    // Profile avatar with camera button
                    Stack(
                      children: [
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: Colors.green.shade100,
                            shape: BoxShape.circle,
                          ),
                          child: ClipOval(
                            child: Builder(
                              builder: (context) {
                                final thumb = _photoThumbPath ?? _photoPath;
                                if (thumb is String && thumb.isNotEmpty) {
                                  try {
                                    final f = File(thumb);
                                    if (f.existsSync()) {
                                      return Image.file(
                                        f,
                                        width: 120,
                                        height: 120,
                                        fit: BoxFit.cover,
                                      );
                                    }
                                  } catch (_) {}
                                  if (thumb.startsWith('http')) {
                                    return Image.network(
                                      thumb,
                                      width: 120,
                                      height: 120,
                                      fit: BoxFit.cover,
                                    );
                                  }
                                }
                                return const Center(
                                  child: Icon(Icons.person, size: 56),
                                );
                              },
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Material(
                            color: Colors.green,
                            shape: const CircleBorder(),
                            child: InkWell(
                              onTap: _showPhotoOptions,
                              customBorder: const CircleBorder(),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                child: const Icon(
                                  Icons.camera_alt,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      (_name.text.isNotEmpty) ? _name.text : 'puneeth',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _phone.isNotEmpty ? _phone : '',
                      style: const TextStyle(color: Colors.black54),
                    ),
                    // ...existing code...
                    const SizedBox(height: 20),
                    // Sign out button
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: FilledButton.icon(
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(tr('Sign out?')),
                              content: Text(
                                tr(
                                  'You will be returned to the sign-in screen.',
                                ),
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
                          // Guard immediately after awaiting dialog
                          if (!context.mounted) return;
                          if (ok == true) {
                            await AuthService.signOut(context);
                          }
                        },
                        icon: const Icon(Icons.logout_outlined),
                        label: Text(tr('Sign out')),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Education card
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Education'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: Text(tr('Institution'))),
                          Text(
                            _institute.text.isNotEmpty ? _institute.text : '-',
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(child: Text(tr('University'))),
                          Text(
                            _university.text.isNotEmpty
                                ? _university.text
                                : '-',
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(child: Text(tr('Field of study'))),
                          Text(
                            _fieldOfStudy.text.isNotEmpty
                                ? _fieldOfStudy.text
                                : '-',
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(child: Text(tr('Academic level'))),
                          Text(
                            _academicLevel.isNotEmpty ? _academicLevel : '-',
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: Text(tr('Research interests'))),
                          Expanded(
                            child: Text(
                              _researchInterests.isNotEmpty
                                  ? _researchInterests.join(', ')
                                  : '-',
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: Text(tr('Community languages'))),
                          Expanded(
                            child: Text(
                              _communityLangs.isNotEmpty
                                  ? _communityLangs.join(', ')
                                  : '-',
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              // Contact comes next
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Contact'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.email_outlined, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            _emailOrId.text.isNotEmpty ? _emailOrId.text : '-',
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.phone, size: 18),
                          const SizedBox(width: 8),
                          Text(_phone.isNotEmpty ? _phone : ''),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Address shown after contact
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Address'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: Text(tr('State'))),
                          Text(_state.text.isNotEmpty ? _state.text : ''),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(child: Text(tr('District'))),
                          Text(_district.text.isNotEmpty ? _district.text : ''),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(child: Text(tr('City'))),
                          Text(_city.text.isNotEmpty ? _city.text : ''),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => setState(() => _editing = true),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(tr('Edit profile')),
                ),
              ),
            ] else ...[
              // Existing editable form (unchanged except minor header)
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Role selection (editable)
                    RoleSelector(
                      roles: [
                        {
                          'roleKey': 'student',
                          'label': tr('Student'),
                          'icon': Icons.school_outlined,
                        },
                      ],
                      onChanged: (r) {
                        final newRole = r ?? 'student';
                        // call our handler so enabling researcher goes through
                        // the confirmation -> info -> setup flow
                        _setRole(newRole);
                      },
                    ),
                    const SizedBox(height: 12),
                    // Researcher profile edited from the dedicated researcher screen.
                    TextFormField(
                      controller: _name,
                      decoration: InputDecoration(labelText: tr('Full name')),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? tr('Please enter your name')
                          : null,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _emailOrId,
                      decoration: InputDecoration(labelText: tr('Email')),
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        // Country fixed to India
                        Expanded(
                          child: TextFormField(
                            initialValue: 'India',
                            enabled: false,
                            decoration: InputDecoration(
                              labelText: tr('Country'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          fit: FlexFit.loose,
                          child: DropdownButtonFormField<String>(
                            // Only set initialValue when the saved state matches one of the
                            // available items. This prevents the Dropdown assertion when a
                            // previously saved arbitrary string exists.
                            initialValue: _indiaStates.contains(_state.text)
                                ? _state.text
                                : null,
                            decoration: InputDecoration(labelText: tr('State')),
                            isExpanded: true,
                            items: _indiaStates
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(s),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v == null) return;
                              setState(() => _state.text = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _city,
                            decoration: InputDecoration(labelText: tr('City')),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _district,
                            decoration: InputDecoration(
                              labelText: tr('District'),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? tr('Please enter district')
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _institute,
                      decoration: InputDecoration(labelText: tr('Institution')),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _university,
                      decoration: InputDecoration(labelText: tr('University')),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? tr('Please enter university')
                          : null,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _fieldOfStudy,
                      decoration: InputDecoration(
                        labelText: tr('Field of Study'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Photo change/remove buttons removed per UX request.
                    const SizedBox.shrink(),
                    const SizedBox(height: 8),
                    InputDecorator(
                      decoration: InputDecoration(
                        labelText: tr('Academic Level'),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _academicLevel,
                          items: _levels
                              .map(
                                (l) =>
                                    DropdownMenuItem(value: l, child: Text(l)),
                              )
                              .toList(),
                          onChanged: (v) => setState(() {
                            if (v != null) _academicLevel = v;
                          }),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tr('Research Interests'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final opt in _interestOptions)
                          FilterChip(
                            label: Text(opt),
                            selected: _researchInterests.contains(opt),
                            onSelected: (s) => setState(() {
                              if (s) {
                                _researchInterests.add(opt);
                              } else {
                                _researchInterests.remove(opt);
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tr('Community languages'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final lang in _languageOptions)
                          FilterChip(
                            label: Text(lang),
                            selected: _communityLangs.contains(lang),
                            onSelected: (s) => setState(() {
                              if (s) {
                                _communityLangs.add(lang);
                              } else {
                                _communityLangs.remove(lang);
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const SizedBox.shrink(),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _save,
                            child: Text(tr('Save')),
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton(
                          onPressed: _clearProfile,
                          child: Text(tr('Clear')),
                        ),
                      ],
                    ),
                  ], // end children of Column inside Form
                ), // end Column (child of Form)
              ), // end Form
            ], // end else ...[ list
          ], // end outer Column children
        ), // end Column
      ), // end SingleChildScrollView
    );
  }
}

class _Prefs {
  static const studentName = 'student_profile_name';
  static const studentEmailOrId = 'student_profile_email_or_id';
  static const studentCountry = 'student_profile_country';
  static const studentState = 'student_profile_state';
  static const studentCity = 'student_profile_city';
  static const studentDistrict = 'student_profile_district';
  static const studentInstitute = 'student_profile_institute';
  static const studentUniversity = 'student_profile_university';
  static const studentFieldOfStudy = 'student_profile_field_of_study';
  static const studentAcademicLevel = 'student_profile_academic_level';
  static const studentResearchInterests = 'student_profile_research_interests';
  static const studentCommunityLangs = 'student_profile_community_langs';
  static const studentEnableResearchTools =
      'student_profile_enable_research_tools';
  static const studentShareAnonymized = 'student_profile_share_anonymized';
  static const studentPhoto = 'student_profile_photo_path';
  static const studentPhotoThumb = 'student_profile_photo_thumb_path';
}
