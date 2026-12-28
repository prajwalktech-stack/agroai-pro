import 'package:flutter/material.dart';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/services/translation/unified_translation_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import '/app/app_routes.dart';
import '/app/local_store.dart';
import '/services/translation/translation_mixin.dart';
import '/services/cost/cost_controls.dart';

class GardeningProfileSetupScreen extends StatefulWidget {
  const GardeningProfileSetupScreen({super.key});

  @override
  State<GardeningProfileSetupScreen> createState() =>
      _GardeningProfileSetupScreenState();
}

class _GardeningProfileSetupScreenState
    extends State<GardeningProfileSetupScreen>
    with TranslationMixin {
  // Firebase instances
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  final _formKey = GlobalKey<FormState>();
  String _name = '';
  String _state = '';
  String _district = '';
  String _city = '';
  String _type = 'Balcony';
  Set<String> _preferences = {};
  String _goal = 'Hobby';
  Set<String> _languages = {};
  bool _notifications = false;
  List<String> _household = [];
  bool _wasEmptyBeforeLoad = true; // Track if this is first-time setup
  String? _photoPath;
  bool _loading = false;

  final _types = ['Balcony', 'Terrace', 'Backyard', 'Indoor'];
  final _prefs = ['Vegetables', 'Fruits', 'Flowers', 'Herbs'];
  final _goals = ['Kitchen use', 'Hobby', 'Health/Air Purification'];

  // Community languages options (same as student profile)
  static const List<String> _languageOptions = [
    'English',
    'हिंदी',
    'ಕನ್ನಡ',
    'తెలుగు',
    'தமிழ்',
  ];

  // Indian states & union territories (same as student profile)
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

  @override
  void initState() {
    super.initState();
    _initializeLanguage();
    _load();
  }

  Future<void> _initializeLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final languageCode = prefs.getString('selected_language') ?? 'en';
      await UnifiedTranslationService().setTargetLanguage(languageCode);
    } catch (e) {
      // Silently fail
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    // Try loading from Firestore first
    try {
      final userId = _auth.currentUser?.uid;
      if (userId != null) {
        final doc = await _firestore.collection('gardeners').doc(userId).get();
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
          setState(() {
            _name = (data['name'] as String?) ?? '';
            _state = (data['state'] as String?) ?? '';
            _district = (data['district'] as String?) ?? '';
            _city = (data['city'] as String?) ?? '';
            _type = (data['gardeningType'] as String?) ?? _type;
            _preferences = ((data['gardeningPreferences'] as List?) ?? [])
                .whereType<String>()
                .toSet();
            _goal = (data['gardeningGoal'] as String?) ?? _goal;
            _languages = ((data['communityLanguages'] as List?) ?? [])
                .whereType<String>()
                .toSet();
            _notifications = (data['dailyCareReminders'] as bool?) ?? false;
            _household = ((data['householdMembers'] as List?) ?? [])
                .whereType<String>()
                .toList();
            _photoPath = data['avatarPath'] as String?;
            _loading = false;
          });
          return;
        }
      }
    } catch (e) {
      // Fall through to LocalStore
    }

    // Fallback to LocalStore
    final json = await LocalStore.loadProfile();
    if (json == null) {
      setState(() {
        _wasEmptyBeforeLoad = true;
        _loading = false;
      });
      return;
    }
    // Check if gardening profile fields exist
    final hasGardeningData =
        json['gardeningType'] != null ||
        json['gardeningPreferences'] != null ||
        json['gardeningGoal'] != null;
    _wasEmptyBeforeLoad = !hasGardeningData;

    setState(() {
      _name = (json['name'] as String?) ?? '';
      _state = (json['state'] as String?) ?? '';
      _district = (json['district'] as String?) ?? '';
      _city = (json['city'] as String?) ?? '';
      _type = (json['gardeningType'] as String?) ?? _type;
      _preferences = ((json['gardeningPreferences'] as List?) ?? [])
          .whereType<String>()
          .toSet();
      _goal = (json['gardeningGoal'] as String?) ?? _goal;
      _languages = ((json['communityLanguages'] as List?) ?? [])
          .whereType<String>()
          .toSet();
      _notifications = (json['dailyCareReminders'] as bool?) ?? false;
      _household = ((json['householdMembers'] as List?) ?? [])
          .whereType<String>()
          .toList();
      _photoPath = json['photo'] as String?;
      _loading = false;
    });
  }

  Future<void> _save() async {
    setState(() => _loading = true);

    // Save to Firestore
    try {
      final userId = _auth.currentUser?.uid;
      if (userId != null) {
        await _firestore.collection('gardeners').doc(userId).set({
          'uid': userId,
          'role': 'gardener',
          'name': _name,
          'country': 'India',
          'state': _state,
          'district': _district,
          'city': _city,
          'gardeningType': _type,
          'gardeningPreferences': _preferences.toList(),
          'gardeningGoal': _goal,
          'communityLanguages': _languages.toList(),
          'dailyCareReminders': _notifications,
          'householdMembers': _household,
          'avatarPath': _photoPath,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to save to cloud: $e')));
    }

    // Also save to LocalStore for offline access
    final prev = await LocalStore.loadProfile() ?? {};
    final profile = {
      ...prev,
      'name': _name,
      'country': 'India',
      'state': _state,
      'district': _district,
      'city': _city,
      'gardeningType': _type,
      'gardeningPreferences': _preferences.toList(),
      'gardeningGoal': _goal,
      'communityLanguages': _languages.toList(),
      'dailyCareReminders': _notifications,
      'householdMembers': _household,
      'photo': _photoPath,
    };
    await LocalStore.saveProfile(profile);

    if (!mounted) return;
    setState(() => _loading = false);

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Profile saved to cloud')));

    // If this is first-time setup, go to crop selection first
    if (_wasEmptyBeforeLoad) {
      Navigator.of(context).pushNamed(
        AppRoutes.gardeningCropsSelection,
        arguments: {'isFirstTimeSetup': true},
      );
    } else {
      // Existing profile - go back to home
      Navigator.of(context).pop(true);
    }
  }

  void _addHouseholdMember() async {
    final txt = await showDialog<String?>(
      context: context,
      builder: (ctx) {
        String name = '';
        return AlertDialog(
          title: const Text('Add household member'),
          content: TextField(
            onChanged: (v) => name = v,
            decoration: const InputDecoration(hintText: 'Name'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(name),
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
    if (txt == null || txt.trim().isEmpty) return;
    setState(() => _household.add(txt.trim()));
  }

  void _removeHouseholdMember(int idx) {
    setState(() => _household.removeAt(idx));
  }

  Future<void> _pickAvatar() async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (image == null) return;

      setState(() => _loading = true);

      // Upload to Firebase Storage
      final userId = _auth.currentUser?.uid;
      if (userId != null && CostControls.cloudStorageEnabled) {
        final ref = _storage.ref().child('gardeners/$userId/avatar.jpg');
        await ref.putFile(File(image.path));
        final downloadUrl = await ref.getDownloadURL();

        // Update Firestore with avatar URL
        await _firestore.collection('gardeners').doc(userId).set({
          'avatarPath': downloadUrl,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        // Update LocalStore
        final prev = await LocalStore.loadProfile() ?? {};
        prev['photo'] = downloadUrl;
        await LocalStore.saveProfile(prev);

        if (!mounted) return;
        setState(() {
          _photoPath = downloadUrl;
          _loading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile photo uploaded to cloud')),
        );
      } else if (userId != null) {
        final prev = await LocalStore.loadProfile() ?? {};
        prev['photo'] = image.path;
        await LocalStore.saveProfile(prev);

        if (!mounted) return;
        setState(() {
          _photoPath = image.path;
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to upload photo: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('Home gardening profile'),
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
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // Profile Photo Section
              Center(
                child: Column(
                  children: [
                    const SizedBox(height: 8),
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
                                if (_photoPath != null &&
                                    _photoPath!.isNotEmpty) {
                                  if (_photoPath!.startsWith('http')) {
                                    return Image.network(
                                      _photoPath!,
                                      width: 120,
                                      height: 120,
                                      fit: BoxFit.cover,
                                    );
                                  }
                                  try {
                                    final f = File(_photoPath!);
                                    if (f.existsSync()) {
                                      return Image.file(
                                        f,
                                        width: 120,
                                        height: 120,
                                        fit: BoxFit.cover,
                                      );
                                    }
                                  } catch (_) {}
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
                              onTap: _pickAvatar,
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
                    const SizedBox(height: 16),
                  ],
                ),
              ),
              TextFormField(
                initialValue: _name,
                decoration: const InputDecoration(labelText: 'Name'),
                onChanged: (v) => _name = v,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Please enter a name'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                initialValue: 'India',
                decoration: const InputDecoration(labelText: 'Country'),
                enabled: false,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _indiaStates.contains(_state) ? _state : null,
                decoration: const InputDecoration(labelText: 'State'),
                isExpanded: true,
                items: _indiaStates
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _state = v);
                },
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Please select state' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                initialValue: _district,
                decoration: const InputDecoration(labelText: 'District'),
                onChanged: (v) => _district = v,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Please enter district'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                initialValue: _city,
                decoration: const InputDecoration(labelText: 'City (optional)'),
                onChanged: (v) => _city = v,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _type,
                items: _types
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) => setState(() => _type = v ?? _type),
                decoration: const InputDecoration(
                  labelText: 'Type of Gardening',
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Plant preferences',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Wrap(
                spacing: 8,
                children: _prefs.map((p) {
                  final sel = _preferences.contains(p);
                  return FilterChip(
                    selected: sel,
                    label: Text(p),
                    onSelected: (v) => setState(
                      () => v ? _preferences.add(p) : _preferences.remove(p),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _goal,
                items: _goals
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (v) => setState(() => _goal = v ?? _goal),
                decoration: const InputDecoration(labelText: 'Gardening goal'),
              ),
              const SizedBox(height: 12),
              Text(
                'Community languages',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _languageOptions.map((lang) {
                  final sel = _languages.contains(lang);
                  return FilterChip(
                    selected: sel,
                    label: Text(lang),
                    onSelected: (v) => setState(
                      () => v ? _languages.add(lang) : _languages.remove(lang),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                value: _notifications,
                onChanged: (v) => setState(() => _notifications = v),
                title: const Text('Daily Care Reminders'),
              ),
              const SizedBox(height: 12),
              Text(
                'Household members',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ..._household.asMap().entries.map((e) {
                return ListTile(
                  title: Text(e.value),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _removeHouseholdMember(e.key),
                  ),
                );
              }),
              TextButton.icon(
                onPressed: _addHouseholdMember,
                icon: const Icon(Icons.person_add),
                label: const Text('Add household member'),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loading
                    ? null
                    : () {
                        if (_formKey.currentState?.validate() ?? false) {
                          _save();
                        }
                      },
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
