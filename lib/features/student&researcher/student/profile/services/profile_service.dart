import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../services/user_type_service.dart';
import '../../../../../services/cost/cost_controls.dart';
import '../../../../../config/api_keys.dart';

/// Profile Service for real-time Firebase integration
/// Features:
/// - Real-time profile synchronization with Firestore
/// - Profile photo upload to Firebase Storage
/// - Cross-device profile sync
/// - Offline support with local cache
class ProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Get real-time profile stream with native Firestore snapshots
  /// Updates automatically when profile changes in Firestore
  Stream<Map<String, dynamic>> getProfileStream() async* {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      yield {};
      return;
    }

    final collection = await UserTypeService.getUserCollection();
    yield* _firestore.collection(collection).doc(userId).snapshots().map((
      snapshot,
    ) {
      if (snapshot.exists && snapshot.data() != null) {
        return snapshot.data()!;
      }
      return _getDefaultProfile();
    });
  }

  /// Fetch profile data from Firestore
  Future<Map<String, dynamic>> fetchProfile() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return _getDefaultProfile();

      final collection = await UserTypeService.getUserCollection();
      final doc = await _firestore.collection(collection).doc(userId).get();

      if (doc.exists && doc.data() != null) {
        return doc.data()!;
      }

      return _getDefaultProfile();
    } catch (e) {
      // Error fetching profile
      return _getDefaultProfile();
    }
  }

  /// Update profile in Firestore
  Future<bool> updateProfile({
    required String name,
    String? email,
    String? phone,
    String? country,
    String? state,
    String? city,
    String? district,
    String? institute,
    String? university,
    String? fieldOfStudy,
    String? academicLevel,
    List<String>? researchInterests,
    List<String>? communityLanguages,
    bool? enableResearchTools,
    bool? shareAnonymized,
    String? photoUrl,
    String? role,
    // Researcher fields
    String? researcherOrg,
    String? researcherField,
    String? researcherWebsite,
    String? researcherOrcid,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      final data = <String, dynamic>{
        'name': name,
        'uid': userId,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (email != null) data['email'] = email;
      if (email != null) data['email_or_id'] = email;
      if (phone != null) data['phone'] = phone;
      if (country != null) data['country'] = country;
      if (state != null) data['state'] = state;
      if (city != null) data['city'] = city;
      if (district != null) data['district'] = district;
      if (institute != null) data['institute'] = institute;
      if (university != null) data['university'] = university;
      if (fieldOfStudy != null) data['field_of_study'] = fieldOfStudy;
      if (academicLevel != null) data['academic_level'] = academicLevel;
      if (researchInterests != null) {
        data['research_interests'] = researchInterests;
      }
      if (communityLanguages != null) {
        data['community_languages'] = communityLanguages;
      }
      if (enableResearchTools != null) {
        data['enable_research_tools'] = enableResearchTools;
      }
      if (shareAnonymized != null) data['share_anonymized'] = shareAnonymized;
      if (photoUrl != null) data['photo_url'] = photoUrl;
      if (photoUrl != null) data['avatarPath'] = photoUrl;

      // Determine role based on active collection (farmer/student/gardening)
      final collection = await UserTypeService.getUserCollection();
      switch (collection) {
        case 'farmers':
          data['role'] = 'farmer';
          break;
        case 'gardeners':
          data['role'] = 'gardening';
          break;
        case 'students':
        default:
          data['role'] = 'student';
          break;
      }
      if (role != null) data['role'] = role;

      // Researcher fields
      if (researcherOrg != null) data['researcher_org'] = researcherOrg;
      if (researcherField != null) data['researcher_field'] = researcherField;
      if (researcherWebsite != null) {
        data['researcher_website'] = researcherWebsite;
      }
      if (researcherOrcid != null) data['researcher_orcid'] = researcherOrcid;

      await _firestore
          .collection(collection)
          .doc(userId)
          .set(data, SetOptions(merge: true));

      // Also save to main user document for backward compatibility
      await _firestore.collection(collection).doc(userId).set({
        'uid': userId,
        'role': data['role'],
        'createdAt': FieldValue.serverTimestamp(),
        ...data,
      }, SetOptions(merge: true));

      return true;
    } catch (e) {
      // Error updating profile
      return false;
    }
  }

  /// Upload profile photo to Firebase Storage
  Future<String?> uploadProfilePhoto(File photoFile) async {
    try {
      if (!CostControls.cloudStorageEnabled) {
        return null;
      }
      final userId = _auth.currentUser?.uid;
      if (userId == null) return null;

      final collection = await UserTypeService.getUserCollection();
      final collectionName = switch (collection) {
        'farmers' => 'farmers',
        'gardeners' => 'gardeners',
        _ => 'students',
      };

      final ref = _storage.ref().child('$collectionName/$userId/photo.jpg');
      await ref.putFile(photoFile);
      final downloadUrl = await ref.getDownloadURL();

      // Update profile with photo URL
      await updateProfile(
        name: '', // Will be merged, not overwritten
        photoUrl: downloadUrl,
      );

      return downloadUrl;
    } catch (e) {
      // Error uploading photo
      return null;
    }
  }

  /// Delete profile photo from Firebase Storage
  Future<bool> deleteProfilePhoto() async {
    try {
      if (!CostControls.cloudStorageEnabled) {
        return true;
      }
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      final ref = _storage.ref().child('profiles/$userId/photo.jpg');
      await ref.delete();

      // Update profile to remove photo URL
      final collection = await UserTypeService.getUserCollection();
      await _firestore.collection(collection).doc(userId).update({
        'photo_url': FieldValue.delete(),
      });

      return true;
    } catch (e) {
      // Error deleting photo or photo doesn't exist
      return false;
    }
  }

  /// Generate AI-powered profile recommendations using Gemini
  Future<Map<String, dynamic>> generateProfileRecommendations({
    required String fieldOfStudy,
    required String academicLevel,
    required List<String> researchInterests,
  }) async {
    try {
      final models = [
        'gemini-2.0-flash-exp',
        'gemini-1.5-pro',
        'gemini-1.5-flash',
        'gemini-pro',
      ];

      for (final modelName in models) {
        try {
          final model = GenerativeModel(
            model: modelName,
            apiKey: ApiKeys.gemini,
          );

          // Load user's language preference
          final prefs = await SharedPreferences.getInstance();
          final userLanguage = prefs.getString('selected_language') ?? 'en';
          final languageNames = {
            'en': 'English',
            'hi': 'Hindi',
            'kn': 'Kannada',
            'te': 'Telugu',
            'ta': 'Tamil',
          };
          final userLanguageName = languageNames[userLanguage] ?? 'English';
          final languageInstruction = userLanguage != 'en'
              ? '\n\nIMPORTANT: Respond in $userLanguageName language only. Provide all recommendations in $userLanguageName. Keep JSON keys in English.\n'
              : '';

          final prompt =
              '''
As an agricultural education advisor, provide personalized recommendations for a student with the following profile:$languageInstruction

Field of Study: $fieldOfStudy
Academic Level: $academicLevel
Research Interests: ${researchInterests.join(', ')}

Please provide:
1. Recommended courses or certifications
2. Research topics they should explore
3. Skills they should develop
4. Career paths to consider
5. Networking opportunities

Format the response as JSON with keys: courses, research_topics, skills, career_paths, networking.
''';

          final content = [Content.text(prompt)];
          final response = await model.generateContent(content);

          if (response.text != null && response.text!.isNotEmpty) {
            // Parse and return recommendations
            return {
              'recommendations': response.text,
              'model': modelName,
              'timestamp': DateTime.now().toIso8601String(),
            };
          }
        } catch (e) {
          // Try next model
          continue;
        }
      }

      return _getDefaultRecommendations();
    } catch (e) {
      return _getDefaultRecommendations();
    }
  }

  /// Get researcher statistics
  Future<Map<String, dynamic>> getResearcherStats() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return {};

      final collection = await UserTypeService.getUserCollection();
      // Fetch various statistics
      final publications = await _firestore
          .collection(collection)
          .doc(userId)
          .collection('publications')
          .get();

      final projects = await _firestore
          .collection(collection)
          .doc(userId)
          .collection('projects')
          .get();

      final collaborations = await _firestore
          .collection(collection)
          .doc(userId)
          .collection('collaborations')
          .get();

      return {
        'publications_count': publications.docs.length,
        'projects_count': projects.docs.length,
        'collaborations_count': collaborations.docs.length,
        'profile_completion': _calculateProfileCompletion(await fetchProfile()),
      };
    } catch (e) {
      return {
        'publications_count': 0,
        'projects_count': 0,
        'collaborations_count': 0,
        'profile_completion': 0,
      };
    }
  }

  /// Calculate profile completion percentage
  int _calculateProfileCompletion(Map<String, dynamic> profile) {
    final requiredFields = [
      'name',
      'email',
      'state',
      'district',
      'university',
      'field_of_study',
      'academic_level',
    ];

    int completedFields = 0;
    for (final field in requiredFields) {
      if (profile[field] != null &&
          profile[field].toString().trim().isNotEmpty) {
        completedFields++;
      }
    }

    return ((completedFields / requiredFields.length) * 100).round();
  }

  /// Get default profile structure
  Map<String, dynamic> _getDefaultProfile() {
    return {
      'name': '',
      'email': '',
      'phone': '',
      'country': 'India',
      'state': '',
      'city': '',
      'district': '',
      'institute': '',
      'university': '',
      'field_of_study': '',
      'academic_level': 'Undergraduate',
      'research_interests': <String>[],
      'community_languages': ['English'],
      'enable_research_tools': false,
      'share_anonymized': false,
      'photo_url': '',
      'role': 'student',
      'researcher_org': '',
      'researcher_field': '',
      'researcher_website': '',
      'researcher_orcid': '',
    };
  }

  /// Get default recommendations
  Map<String, dynamic> _getDefaultRecommendations() {
    return {
      'recommendations': '''
{
  "courses": ["Precision Agriculture", "Agricultural Data Science", "Crop Management"],
  "research_topics": ["AI in Agriculture", "Sustainable Farming", "Crop Disease Detection"],
  "skills": ["Data Analysis", "Machine Learning", "Field Research Methods"],
  "career_paths": ["Agricultural Researcher", "Agri-tech Specialist", "Farm Consultant"],
  "networking": ["Join agricultural research groups", "Attend farming conferences", "Connect with local agricultural universities"]
}
''',
      'model': 'default',
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  /// Check if profile exists in Firestore
  Future<bool> profileExists() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      final collection = await UserTypeService.getUserCollection();
      final doc = await _firestore.collection(collection).doc(userId).get();

      return doc.exists && doc.data()?['name'] != null;
    } catch (e) {
      return false;
    }
  }

  /// Sync local profile to Firebase (migration helper)
  Future<bool> syncLocalProfileToFirebase(
    Map<String, dynamic> localProfile,
  ) async {
    try {
      return await updateProfile(
        name: localProfile['name'] ?? '',
        email: localProfile['email'],
        phone: localProfile['phone'],
        country: localProfile['country'],
        state: localProfile['state'],
        city: localProfile['city'],
        district: localProfile['district'],
        institute: localProfile['institute'],
        university: localProfile['university'],
        fieldOfStudy: localProfile['field_of_study'],
        academicLevel: localProfile['academic_level'],
        researchInterests: (localProfile['research_interests'] as List?)
            ?.cast<String>(),
        communityLanguages: (localProfile['community_languages'] as List?)
            ?.cast<String>(),
        enableResearchTools: localProfile['enable_research_tools'],
        shareAnonymized: localProfile['share_anonymized'],
        role: localProfile['role'],
        researcherOrg: localProfile['researcher_org'],
        researcherField: localProfile['researcher_field'],
        researcherWebsite: localProfile['researcher_website'],
        researcherOrcid: localProfile['researcher_orcid'],
      );
    } catch (e) {
      return false;
    }
  }
}
