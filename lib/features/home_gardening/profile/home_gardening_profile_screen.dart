import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/app/app_routes.dart';
import '/app/local_store.dart';
import '/app/auth_service.dart';
import '/services/translation/translation_mixin.dart';
import '/services/cost/cost_controls.dart';

class HomeGardeningProfileScreen extends StatefulWidget {
  const HomeGardeningProfileScreen({super.key});

  @override
  State<HomeGardeningProfileScreen> createState() =>
      _HomeGardeningProfileScreenState();
}

class _HomeGardeningProfileScreenState extends State<HomeGardeningProfileScreen>
    with TranslationMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final String _profileCollection = 'home_gardening_profiles';

  // Helper method to get current user ID (with guest fallback)
  String get _userId {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      return user.uid;
    } else {
      // Guest mode: generate a consistent guest ID based on local storage
      return 'guest_gardener_${DateTime.now().millisecondsSinceEpoch}';
    }
  }

  bool get _isAuthenticated {
    return FirebaseAuth.instance.currentUser != null;
  }

  bool _editing = false;
  bool _wasEmptyBeforeLoad = true;
  String _phone = '';
  String? _photoPath;
  String? _photoUrl;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _name = TextEditingController();
  final TextEditingController _state = TextEditingController();
  final TextEditingController _district = TextEditingController();
  final TextEditingController _city = TextEditingController();

  String _type = 'Balcony';
  Set<String> _preferences = {};
  String _goal = 'Hobby';
  Set<String> _languages = {};
  bool _notifications = false;
  List<String> _household = [];

  // Real-time stats
  Map<String, dynamic> _stats = {
    'totalPlants': 0,
    'totalDiagnoses': 0,
    'totalHarvests': 0,
    'totalPosts': 0,
    'streak': 0,
    'level': 1,
    'experience': 0,
  };

  // Achievements
  List<Map<String, dynamic>> _achievements = [];
  List<Map<String, dynamic>> _earnedAchievements = [];

  // Activity feed
  List<Map<String, dynamic>> _recentActivity = [];

  // Loading states
  bool _loadingAchievements = true;
  bool _loadingActivity = true;

  static const List<String> _types = [
    'Balcony',
    'Terrace',
    'Backyard',
    'Indoor',
  ];
  static const List<String> _prefs = [
    'Vegetables',
    'Fruits',
    'Flowers',
    'Herbs',
  ];
  static const List<String> _goals = [
    'Kitchen use',
    'Hobby',
    'Health/Air Purification',
  ];
  static const List<String> _languageOptions = [
    'English',
    'हिंदी',
    'ಕನ್ನಡ',
    'తెలుగు',
    'தமிழ்',
  ];

  // Indian states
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProfile();
      _setupRealtimeStreams();
      _initializeAchievements();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _state.dispose();
    _district.dispose();
    _city.dispose();
    super.dispose();
  }

  void _setupRealtimeStreams() {
    final userId = _userId;

    // Listen to user profile
    _firestore.collection(_profileCollection).doc(userId).snapshots().listen((
      snapshot,
    ) {
      if (snapshot.exists) {
        final data = snapshot.data()!;
        setState(() {
          _photoUrl = data['personalInfo']?['photoUrl'];
          if (data['lastActive'] != null) {
            _updateStreak(data['lastActive']);
          }
        });
      }
    });

    // Listen to user stats
    _firestore.collection(_profileCollection).doc(userId).snapshots().listen((
      snapshot,
    ) {
      if (snapshot.exists && snapshot.data()?['stats'] != null) {
        setState(() {
          _stats = Map<String, dynamic>.from(snapshot.data()!['stats']);
        });
        // Check for new achievements
        _checkAndAwardAchievements();
      }
    });

    // Listen to activity feed
    _firestore
        .collection('home_gardening_activity')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .limit(20)
        .snapshots()
        .listen((snapshot) {
          setState(() {
            _recentActivity = snapshot.docs.map((doc) {
              final data = doc.data();
              data['id'] = doc.id;
              return data;
            }).toList();
            _loadingActivity = false;
          });
        });

    // Listen to achievements
    _firestore
        .collection(_profileCollection)
        .doc(userId)
        .collection('achievements')
        .snapshots()
        .listen((snapshot) {
          setState(() {
            _earnedAchievements = snapshot.docs.map((doc) {
              final data = doc.data();
              data['id'] = doc.id;
              return data;
            }).toList();
            _loadingAchievements = false;
          });
        });
  }

  void _updateStreak(dynamic lastActive) {
    DateTime lastActiveDate;
    if (lastActive is Timestamp) {
      lastActiveDate = lastActive.toDate();
    } else if (lastActive is String) {
      lastActiveDate = DateTime.parse(lastActive);
    } else {
      return;
    }

    final now = DateTime.now();
    final difference = now.difference(lastActiveDate).inDays;

    if (difference == 0) {
      // Same day, keep streak
    } else if (difference == 1) {
      // Yesterday, increment streak
      _incrementStreak();
    } else if (difference > 1) {
      // Streak broken, reset
      _resetStreak();
    }
  }

  Future<void> _incrementStreak() async {
    final userId = _userId;
    await _firestore.collection(_profileCollection).doc(userId).update({
      'stats.streak': FieldValue.increment(1),
      'lastActive': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _resetStreak() async {
    final userId = _userId;
    await _firestore.collection(_profileCollection).doc(userId).update({
      'stats.streak': 1,
      'lastActive': FieldValue.serverTimestamp(),
    });
  }

  void _initializeAchievements() {
    _achievements = [
      {
        'id': 'first_plant',
        'name': 'First Plant',
        'description': 'Added your first plant',
        'icon': Icons.eco,
        'requirement': 1,
        'type': 'plants',
        'color': Colors.green,
      },
      {
        'id': 'green_thumb',
        'name': 'Green Thumb',
        'description': 'Grow 10+ healthy plants',
        'icon': Icons.thumb_up,
        'requirement': 10,
        'type': 'plants',
        'color': Colors.lightGreen,
      },
      {
        'id': 'harvest_hero',
        'name': 'Harvest Hero',
        'description': 'Record 50+ harvests',
        'icon': Icons.agriculture,
        'requirement': 50,
        'type': 'harvests',
        'color': Colors.orange,
      },
      {
        'id': 'plant_doctor',
        'name': 'Plant Doctor',
        'description': 'Perform 20+ diagnoses',
        'icon': Icons.medical_services,
        'requirement': 20,
        'type': 'diagnoses',
        'color': Colors.red,
      },
      {
        'id': 'community_helper',
        'name': 'Community Helper',
        'description': 'Make 10+ community posts',
        'icon': Icons.people,
        'requirement': 10,
        'type': 'posts',
        'color': Colors.blue,
      },
      {
        'id': 'streak_master',
        'name': 'Streak Master',
        'description': 'Maintain 30-day active streak',
        'icon': Icons.local_fire_department,
        'requirement': 30,
        'type': 'streak',
        'color': Colors.deepOrange,
      },
      {
        'id': 'expert_gardener',
        'name': 'Expert Gardener',
        'description': 'Reach level 10',
        'icon': Icons.stars,
        'requirement': 10,
        'type': 'level',
        'color': Colors.amber,
      },
    ];
  }

  Future<void> _loadProfile() async {
    // First, load from local storage (always available)
    final profile = await LocalStore.loadProfile();
    if (profile != null && profile.isNotEmpty) {
      _phone = (profile['phone'] as String?) ?? '';
      final hasName =
          profile['name'] != null &&
          (profile['name'] as String).trim().isNotEmpty;
      final hasGardeningData =
          profile['gardeningType'] != null ||
          profile['gardeningPreferences'] != null ||
          profile['gardeningGoal'] != null;
      _wasEmptyBeforeLoad = !hasName && !hasGardeningData;

      final profilePhoto = profile['photo'] as String?;
      if (profilePhoto != null && profilePhoto.isNotEmpty) {
        _photoPath = profilePhoto;
      }
    }

    // If authenticated, try to sync from Firebase
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null && _isAuthenticated) {
      try {
        debugPrint('🔄 Loading profile from Firebase...');
        final doc = await _firestore
            .collection(_profileCollection)
            .doc(_userId)
            .get();

        if (doc.exists) {
          final firebaseData = doc.data()!;
          debugPrint('✅ Profile loaded from Firebase');

          // Merge with local data (Firebase takes precedence)
          final mergedProfile = {
            ...?profile,
            'name': firebaseData['personalInfo']?['name'] ?? profile?['name'],
            'phone':
                firebaseData['personalInfo']?['phone'] ?? profile?['phone'],
            'state': firebaseData['location']?['state'] ?? profile?['state'],
            'district':
                firebaseData['location']?['district'] ?? profile?['district'],
            'city': firebaseData['location']?['city'] ?? profile?['city'],
            'gardeningType':
                firebaseData['gardeningInfo']?['type'] ??
                profile?['gardeningType'],
            'gardeningPreferences':
                firebaseData['gardeningInfo']?['preferences'] ??
                profile?['gardeningPreferences'],
            'gardeningGoal':
                firebaseData['gardeningInfo']?['goal'] ??
                profile?['gardeningGoal'],
            'communityLanguages':
                firebaseData['gardeningInfo']?['languages'] ??
                profile?['communityLanguages'],
            'householdMembers':
                firebaseData['gardeningInfo']?['householdMembers'] ??
                profile?['householdMembers'],
            'dailyCareReminders':
                firebaseData['settings']?['notifications'] ??
                profile?['dailyCareReminders'],
            'photo':
                firebaseData['personalInfo']?['photoUrl'] ?? profile?['photo'],
          };

          // Save merged profile back to local storage
          await LocalStore.saveProfile(mergedProfile);

          // Update state with Firebase data
          if (mounted) {
            setState(() {
              _name.text = mergedProfile['name'] as String? ?? '';
              _state.text = mergedProfile['state'] as String? ?? '';
              _district.text = mergedProfile['district'] as String? ?? '';
              _city.text = mergedProfile['city'] as String? ?? '';
              _type = mergedProfile['gardeningType'] as String? ?? _type;
              _preferences =
                  ((mergedProfile['gardeningPreferences'] as List?) ?? [])
                      .whereType<String>()
                      .toSet();
              _goal = mergedProfile['gardeningGoal'] as String? ?? _goal;
              _languages =
                  ((mergedProfile['communityLanguages'] as List?) ?? [])
                      .whereType<String>()
                      .toSet();
              _notifications =
                  mergedProfile['dailyCareReminders'] as bool? ?? false;
              _household = ((mergedProfile['householdMembers'] as List?) ?? [])
                  .whereType<String>()
                  .toList();
              _photoPath = mergedProfile['photo'] as String?;
              _photoUrl = firebaseData['personalInfo']?['photoUrl'];
            });
          }
          return;
        } else {
          debugPrint('ℹ️ No profile found in Firebase, using local data');
        }
      } catch (e) {
        debugPrint('⚠️ Error loading from Firebase: $e');
        // Fall back to local data
      }
    }

    // Use local data (if Firebase is not available or failed)
    if (!mounted) return;
    setState(() {
      _name.text = (profile?['name'] as String?) ?? '';
      _state.text = (profile?['state'] as String?) ?? '';
      _district.text = (profile?['district'] as String?) ?? '';
      _city.text = (profile?['city'] as String?) ?? '';
      _type = (profile?['gardeningType'] as String?) ?? _type;
      _preferences = ((profile?['gardeningPreferences'] as List?) ?? [])
          .whereType<String>()
          .toSet();
      _goal = (profile?['gardeningGoal'] as String?) ?? _goal;
      _languages = ((profile?['communityLanguages'] as List?) ?? [])
          .whereType<String>()
          .toSet();
      _notifications = (profile?['dailyCareReminders'] as bool?) ?? false;
      _household = ((profile?['householdMembers'] as List?) ?? [])
          .whereType<String>()
          .toList();
      _editing = _wasEmptyBeforeLoad;
    });
  }

  Future<void> _save() async {
    if (_state.text.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a state')));
      return;
    }
    if (_district.text.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter a district')));
      return;
    }

    // Check if user is authenticated
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.warning_amber, color: Colors.white),
              const SizedBox(width: 12),
              const Expanded(
                child: Text('Please sign in to save your profile to cloud'),
              ),
            ],
          ),
          backgroundColor: Colors.orange.shade700,
          duration: const Duration(seconds: 3),
        ),
      );
    }

    final userId = _userId;

    // Save to local storage
    final prev = await LocalStore.loadProfile() ?? {};
    final profile = {
      ...prev,
      'name': _name.text.trim(),
      'country': 'India',
      'state': _state.text.trim(),
      'district': _district.text.trim(),
      'city': _city.text.trim(),
      'gardeningType': _type,
      'gardeningPreferences': _preferences.toList(),
      'gardeningGoal': _goal,
      'communityLanguages': _languages.toList(),
      'dailyCareReminders': _notifications,
      'householdMembers': _household,
    };

    if (_photoPath != null && _photoPath!.isNotEmpty) {
      profile['photo'] = _photoPath!;
    }

    await LocalStore.saveProfile(profile);

    // Save to Firestore (only if authenticated)
    if (currentUser != null) {
      try {
        await _firestore.collection(_profileCollection).doc(userId).set({
          'personalInfo': {
            'name': _name.text.trim(),
            'phone': _phone,
            'photoUrl': _photoUrl,
          },
          'location': {
            'country': 'India',
            'state': _state.text.trim(),
            'district': _district.text.trim(),
            'city': _city.text.trim(),
          },
          'gardeningInfo': {
            'type': _type,
            'preferences': _preferences.toList(),
            'goal': _goal,
            'languages': _languages.toList(),
            'householdMembers': _household,
          },
          'settings': {'notifications': _notifications},
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        // Update last active
        await _firestore.collection(_profileCollection).doc(userId).update({
          'lastActive': FieldValue.serverTimestamp(),
        });

        // Log activity
        await _logActivity('profile_updated', {
          'description': 'Updated profile information',
        });
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error saving to cloud: $e')));
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Profile saved')));

    if (_wasEmptyBeforeLoad) {
      Navigator.of(context).pushNamed(
        AppRoutes.gardeningCropsSelection,
        arguments: {'isFirstTimeSetup': true},
      );
    } else {
      setState(() => _editing = false);
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _clearProfile() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear profile?'),
        content: const Text(
          'This will remove all your gardening profile data. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final prev = await LocalStore.loadProfile() ?? {};
    prev.remove('gardeningType');
    prev.remove('gardeningPreferences');
    prev.remove('gardeningGoal');
    prev.remove('communityLanguages');
    prev.remove('dailyCareReminders');
    prev.remove('householdMembers');
    prev.remove('state');
    prev.remove('district');
    prev.remove('city');
    await LocalStore.saveProfile(prev);

    if (!mounted) return;
    setState(() {
      _name.clear();
      _state.clear();
      _district.clear();
      _city.clear();
      _type = 'Balcony';
      _preferences.clear();
      _goal = 'Hobby';
      _languages.clear();
      _notifications = false;
      _household.clear();
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Profile cleared')));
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

      final userId = _userId;
      String? photoUrl;

      if (CostControls.cloudStorageEnabled) {
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final storageRef = _storage.ref().child(
          'home_gardening_profiles/photos/${userId}_$timestamp.jpg',
        );
        await storageRef.putFile(File(image.path));
        photoUrl = await storageRef.getDownloadURL();

        // Update Firestore
        await _firestore.collection(_profileCollection).doc(userId).update({
          'personalInfo.photoUrl': photoUrl,
        });
      }

      // Save to local storage
      final profile = await LocalStore.loadProfile() ?? {};
      profile['photo'] = image.path;
      if (photoUrl != null) {
        profile['photoUrl'] = photoUrl;
      }
      await LocalStore.saveProfile(profile);

      if (!mounted) return;
      setState(() {
        _photoPath = image.path;
        if (photoUrl != null) {
          _photoUrl = photoUrl;
        }
      });

      // Log activity
      await _logActivity('photo_updated', {
        'description': 'Updated profile photo',
      });

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile photo updated')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to pick photo: $e')));
    }
  }

  Future<void> _removePhoto() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove photo?'),
        content: const Text(
          'Are you sure you want to remove your profile photo?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final profile = await LocalStore.loadProfile() ?? {};
    profile.remove('photo');
    await LocalStore.saveProfile(profile);

    if (!mounted) return;
    setState(() {
      _photoPath = null;
    });

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Profile photo removed')));
  }

  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.gallery);
              },
            ),
            if (_photoPath != null && _photoPath!.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text(
                  'Remove Photo',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _removePhoto();
                },
              ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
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

  Future<void> _logActivity(String type, Map<String, dynamic> data) async {
    final userId = _userId;
    try {
      await _firestore.collection('home_gardening_activity').add({
        'userId': userId,
        'userName': _name.text.isNotEmpty ? _name.text : 'Gardener',
        'userPhoto': _photoUrl,
        'type': type,
        'data': data,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Silent fail for activity logging
      // Error: $e
    }
  }

  Future<void> _checkAndAwardAchievements() async {
    for (final achievement in _achievements) {
      final isEarned = _earnedAchievements.any(
        (e) => e['badgeId'] == achievement['id'],
      );
      if (isEarned) continue;

      bool shouldAward = false;
      final type = achievement['type'];
      final requirement = achievement['requirement'];

      switch (type) {
        case 'plants':
          shouldAward = _stats['totalPlants'] >= requirement;
          break;
        case 'harvests':
          shouldAward = _stats['totalHarvests'] >= requirement;
          break;
        case 'diagnoses':
          shouldAward = _stats['totalDiagnoses'] >= requirement;
          break;
        case 'posts':
          shouldAward = _stats['totalPosts'] >= requirement;
          break;
        case 'streak':
          shouldAward = _stats['streak'] >= requirement;
          break;
        case 'level':
          shouldAward = _stats['level'] >= requirement;
          break;
      }

      if (shouldAward) {
        await _awardAchievement(achievement);
      }
    }
  }

  Future<void> _awardAchievement(Map<String, dynamic> achievement) async {
    final userId = _userId;

    await _firestore
        .collection(_profileCollection)
        .doc(userId)
        .collection('achievements')
        .doc(achievement['id'])
        .set({
          'badgeId': achievement['id'],
          'name': achievement['name'],
          'description': achievement['description'],
          'earnedAt': FieldValue.serverTimestamp(),
          'progress': achievement['requirement'],
        });

    // Log activity
    await _logActivity('achievement_earned', {
      'achievementName': achievement['name'],
      'description': 'Earned ${achievement['name']} badge!',
    });

    // Add experience points
    await _firestore.collection(_profileCollection).doc(userId).update({
      'stats.experience': FieldValue.increment(100),
    });

    // Show notification
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('🏆 Achievement Unlocked: ${achievement['name']}!'),
        backgroundColor: Colors.amber,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // Social features - ready for future UI implementation
  // ignore: unused_element
  Future<void> _followUser(String targetUserId) async {
    final userId = _userId;

    await _firestore
        .collection('home_gardening_user_connections')
        .doc(userId)
        .set({
          'following': FieldValue.arrayUnion([targetUserId]),
        }, SetOptions(merge: true));

    await _firestore
        .collection('home_gardening_user_connections')
        .doc(targetUserId)
        .set({
          'followers': FieldValue.arrayUnion([userId]),
        }, SetOptions(merge: true));

    await _logActivity('followed_user', {
      'targetUserId': targetUserId,
      'description': 'Started following a gardener',
    });
  }

  // ignore: unused_element
  Future<void> _unfollowUser(String targetUserId) async {
    final userId = _userId;

    await _firestore
        .collection('home_gardening_user_connections')
        .doc(userId)
        .update({
          'following': FieldValue.arrayRemove([targetUserId]),
        });

    await _firestore
        .collection('home_gardening_user_connections')
        .doc(targetUserId)
        .update({
          'followers': FieldValue.arrayRemove([userId]),
        });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('My Profile'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!_editing) ...[
              // READ-ONLY VIEW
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
                            child: _photoPath != null && _photoPath!.isNotEmpty
                                ? Image.file(
                                    File(_photoPath!),
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return const Icon(
                                        Icons.person,
                                        size: 60,
                                        color: Colors.green,
                                      );
                                    },
                                  )
                                : const Icon(
                                    Icons.person,
                                    size: 60,
                                    color: Colors.green,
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
                                  size: 20,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _name.text.isNotEmpty ? _name.text : 'Gardener',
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
                    const SizedBox(height: 20),
                    // Sign out button
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: FilledButton.icon(
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Sign out?'),
                              content: const Text(
                                'You will be returned to the sign-in screen.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('Sign out'),
                                ),
                              ],
                            ),
                          );
                          if (!context.mounted) return;
                          if (ok == true) {
                            await AuthService.signOut(context);
                          }
                        },
                        icon: const Icon(Icons.logout_outlined),
                        label: const Text('Sign out'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Achievements Section
              if (!_loadingAchievements) ...[
                Row(
                  children: [
                    const Icon(Icons.emoji_events, color: Colors.amber),
                    const SizedBox(width: 8),
                    const Text(
                      'Achievements',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${_earnedAchievements.length}/${_achievements.length}',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 100,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _achievements.length,
                    itemBuilder: (context, i) {
                      final achievement = _achievements[i];
                      final isEarned = _earnedAchievements.any(
                        (e) => e['badgeId'] == achievement['id'],
                      );
                      return _buildAchievementBadge(achievement, isEarned);
                    },
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // Recent Activity
              if (!_loadingActivity && _recentActivity.isNotEmpty) ...[
                Row(
                  children: [
                    const Icon(Icons.history, color: Colors.blue),
                    const SizedBox(width: 8),
                    const Text(
                      'Recent Activity',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...List.generate(
                  _recentActivity.length > 5 ? 5 : _recentActivity.length,
                  (i) => _buildActivityItem(_recentActivity[i]),
                ),
                if (_recentActivity.length > 5)
                  TextButton(
                    onPressed: () => _showAllActivity(),
                    child: const Text('View All Activity'),
                  ),
                const SizedBox(height: 24),
              ],

              // Gardening Details Card
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Gardening Details',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildReadOnlyRow('Type', _type),
                      const SizedBox(height: 6),
                      _buildReadOnlyRow(
                        'Preferences',
                        _preferences.isNotEmpty ? _preferences.join(', ') : '-',
                      ),
                      const SizedBox(height: 6),
                      _buildReadOnlyRow('Goal', _goal),
                      const SizedBox(height: 6),
                      _buildReadOnlyRow(
                        'Languages',
                        _languages.isNotEmpty ? _languages.join(', ') : '-',
                      ),
                      const SizedBox(height: 6),
                      _buildReadOnlyRow(
                        'Daily Reminders',
                        _notifications ? 'Enabled' : 'Disabled',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Address Card
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Address',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildReadOnlyRow('Country', 'India'),
                      const SizedBox(height: 6),
                      _buildReadOnlyRow(
                        'State',
                        _state.text.isNotEmpty ? _state.text : '-',
                      ),
                      const SizedBox(height: 6),
                      _buildReadOnlyRow(
                        'District',
                        _district.text.isNotEmpty ? _district.text : '-',
                      ),
                      const SizedBox(height: 6),
                      _buildReadOnlyRow(
                        'City',
                        _city.text.isNotEmpty ? _city.text : '-',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Household Members Card
              if (_household.isNotEmpty)
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Household Members',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ..._household.map(
                          (member) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.person_outline,
                                  size: 18,
                                  color: Colors.grey,
                                ),
                                const SizedBox(width: 8),
                                Text(member),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 24),

              // Edit Profile Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => setState(() => _editing = true),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit profile'),
                ),
              ),
            ] else ...[
              // EDIT MODE
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(labelText: 'Full name'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Please enter your name'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: 'India',
                      enabled: false,
                      decoration: const InputDecoration(labelText: 'Country'),
                      style: const TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _indiaStates.contains(_state.text)
                          ? _state.text
                          : null,
                      decoration: const InputDecoration(labelText: 'State'),
                      isExpanded: true,
                      items: _indiaStates
                          .map(
                            (s) => DropdownMenuItem(value: s, child: Text(s)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _state.text = v);
                      },
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Please select state'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _district,
                            decoration: const InputDecoration(
                              labelText: 'District',
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Please enter district'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _city,
                            decoration: const InputDecoration(
                              labelText: 'City (optional)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _type,
                      items: _types
                          .map(
                            (t) => DropdownMenuItem(value: t, child: Text(t)),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _type = v ?? _type),
                      decoration: const InputDecoration(
                        labelText: 'Type of Gardening',
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Plant preferences',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _prefs.map((p) {
                        final sel = _preferences.contains(p);
                        return FilterChip(
                          selected: sel,
                          label: Text(p),
                          onSelected: (v) => setState(
                            () => v
                                ? _preferences.add(p)
                                : _preferences.remove(p),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _goal,
                      items: _goals
                          .map(
                            (g) => DropdownMenuItem(value: g, child: Text(g)),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _goal = v ?? _goal),
                      decoration: const InputDecoration(
                        labelText: 'Gardening goal',
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Community languages',
                      style: TextStyle(fontWeight: FontWeight.w600),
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
                          onSelected: (v) => setState(() {
                            if (v) {
                              _languages.add(lang);
                            } else {
                              _languages.remove(lang);
                            }
                          }),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      value: _notifications,
                      onChanged: (v) => setState(() => _notifications = v),
                      title: const Text('Daily Care Reminders'),
                      subtitle: const Text('Get notifications for plant care'),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Household members',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    ..._household.asMap().entries.map((e) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.person_outline),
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
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              if (_formKey.currentState?.validate() ?? false) {
                                _save();
                              }
                            },
                            child: const Text('Save'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton(
                          onPressed: _clearProfile,
                          child: const Text('Clear'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildReadOnlyRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(label, style: const TextStyle(color: Colors.black87)),
        ),
        Expanded(
          flex: 3,
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  Widget _buildAchievementBadge(
    Map<String, dynamic> achievement,
    bool isEarned,
  ) {
    return Container(
      width: 80,
      margin: const EdgeInsets.only(right: 12),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: isEarned
                  ? achievement['color'].withValues(alpha: 0.2)
                  : Colors.grey[200],
              shape: BoxShape.circle,
            ),
            child: Icon(
              achievement['icon'],
              color: isEarned ? achievement['color'] : Colors.grey[400],
              size: 30,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            achievement['name'],
            style: TextStyle(
              fontSize: 10,
              fontWeight: isEarned ? FontWeight.bold : FontWeight.normal,
              color: isEarned ? Colors.black : Colors.grey[600],
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> activity) {
    IconData icon;
    Color color;

    switch (activity['type']) {
      case 'plant_added':
        icon = Icons.add_circle;
        color = Colors.green;
        break;
      case 'diagnosis':
        icon = Icons.medical_services;
        color = Colors.red;
        break;
      case 'harvest':
        icon = Icons.agriculture;
        color = Colors.orange;
        break;
      case 'post':
        icon = Icons.post_add;
        color = Colors.blue;
        break;
      case 'achievement_earned':
        icon = Icons.emoji_events;
        color = Colors.amber;
        break;
      case 'photo_updated':
        icon = Icons.photo_camera;
        color = Colors.purple;
        break;
      default:
        icon = Icons.circle;
        color = Colors.grey;
    }

    String timeAgo = 'Unknown';
    if (activity['timestamp'] != null) {
      DateTime timestamp;
      if (activity['timestamp'] is Timestamp) {
        timestamp = (activity['timestamp'] as Timestamp).toDate();
      } else {
        timestamp = DateTime.parse(activity['timestamp']);
      }
      final difference = DateTime.now().difference(timestamp);
      if (difference.inDays > 0) {
        timeAgo = '${difference.inDays}d ago';
      } else if (difference.inHours > 0) {
        timeAgo = '${difference.inHours}h ago';
      } else if (difference.inMinutes > 0) {
        timeAgo = '${difference.inMinutes}m ago';
      } else {
        timeAgo = 'Just now';
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity['data']?['description'] ?? activity['type'],
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Text(
                  timeAgo,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAllActivity() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'All Activity',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: _recentActivity.length,
                  itemBuilder: (context, i) =>
                      _buildActivityItem(_recentActivity[i]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
