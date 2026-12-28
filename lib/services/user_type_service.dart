import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../app/local_store.dart';

/// Service to manage user types and collection routing
/// Handles 3 user roles: farmer, student, gardening
class UserTypeService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get the collection name for the current user
  /// Returns 'farmers', 'students', or 'gardeners' based on role
  static Future<String> getUserCollection() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return 'users'; // Fallback to generic users

      // Check LocalStore for role first
      final role = await LocalStore.getUserRole();

      // Map role to collection
      switch (role) {
        case 'farmer':
          return 'farmers';
        case 'student':
          return 'students';
        case 'gardening':
          return 'gardeners';
        default:
          // Check all collections to find where user exists
          final collections = ['farmers', 'students', 'gardeners'];
          for (final collection in collections) {
            final doc = await _firestore
                .collection(collection)
                .doc(userId)
                .get();
            if (doc.exists) {
              return collection;
            }
          }
          return 'users'; // Fallback
      }
    } catch (e) {
      return 'users'; // Fallback on error
    }
  }

  /// Check if email or phone already exists in ANY other collection
  /// Returns error message if exists, null if available
  static Future<String?> validateCrossCollection({
    String? email,
    String? phone,
    required String targetCollection, // 'farmers', 'students', 'gardeners'
  }) async {
    try {
      // Get all collections except the target
      final allCollections = ['farmers', 'students', 'gardeners'];
      final otherCollections = allCollections
          .where((c) => c != targetCollection)
          .toList();

      final targetType = _getCollectionDisplayName(targetCollection);

      // Check email in other collections
      if (email != null && email.isNotEmpty) {
        for (final collection in otherCollections) {
          final emailQuery = await _firestore
              .collection(collection)
              .where('email', isEqualTo: email)
              .limit(1)
              .get();

          if (emailQuery.docs.isNotEmpty) {
            final otherType = _getCollectionDisplayName(collection);
            return '⚠️ This email is already registered as $otherType in AgroAI Pro.\n\n❌ You cannot login as $targetType with this email.\n\n✅ Please login as $otherType instead or use a different email.';
          }
        }
      }

      // Check phone in other collections
      if (phone != null && phone.isNotEmpty) {
        for (final collection in otherCollections) {
          final phoneQuery = await _firestore
              .collection(collection)
              .where('phone', isEqualTo: phone)
              .limit(1)
              .get();

          if (phoneQuery.docs.isNotEmpty) {
            final otherType = _getCollectionDisplayName(collection);
            return '⚠️ This phone number is already registered as $otherType in AgroAI Pro.\n\n❌ You cannot login as $targetType with this number.\n\n✅ Please login as $otherType instead or use a different number.';
          }
        }
      }

      return null; // No conflict found
    } catch (e) {
      // Log error but allow on error to not block users
      // ignore: avoid_print
      print('Error validating cross-collection: $e');
      return null; // Allow on error
    }
  }

  /// Get display name for collection
  static String _getCollectionDisplayName(String collection) {
    switch (collection) {
      case 'farmers':
        return 'Farmer';
      case 'students':
        return 'Student';
      case 'gardeners':
        return 'Home Gardener';
      default:
        return 'User';
    }
  }

  /// Save user profile to correct collection based on role
  static Future<void> saveUserProfile({
    required String userId,
    required Map<String, dynamic> profileData,
    required String userType, // 'farmer', 'student', 'gardening'
  }) async {
    // Map userType to collection
    String collection;
    switch (userType) {
      case 'farmer':
        collection = 'farmers';
        break;
      case 'student':
        collection = 'students';
        break;
      case 'gardening':
        collection = 'gardeners';
        break;
      default:
        collection = 'users'; // Fallback
    }

    await _firestore.collection(collection).doc(userId).set({
      ...profileData,
      'userType': userType,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Researcher role has been removed from the app.
  static Future<bool> isResearcher() async {
    return false;
  }

  /// Check if current user is a farmer
  static Future<bool> isFarmer() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      final role = await LocalStore.getUserRole();
      return role == 'farmer';
    } catch (e) {
      return false;
    }
  }

  /// Check if current user is a home gardener
  static Future<bool> isGardener() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      final role = await LocalStore.getUserRole();
      return role == 'gardening';
    } catch (e) {
      return false;
    }
  }

  /// Get role-specific collection for a given role string
  static String getRoleCollection(String role) {
    switch (role) {
      case 'farmer':
        return 'farmers';
      case 'student':
        return 'students';
      case 'gardening':
        return 'gardeners';
      default:
        return 'users';
    }
  }

  /// Fetch user profile from Firebase for the current user
  /// Returns the profile data if exists, null otherwise
  static Future<Map<String, dynamic>?> fetchUserProfile({
    required String userId,
    required String userType,
  }) async {
    try {
      final collection = getRoleCollection(userType);
      final doc = await _firestore.collection(collection).doc(userId).get();

      if (doc.exists) {
        return doc.data();
      }
      return null;
    } catch (e) {
      // ignore: avoid_print
      print('Error fetching user profile: $e');
      return null;
    }
  }

  /// Check if user profile has completed crop/plant selection based on role
  /// Returns true if profile setup is complete (has crops/plants selected)
  static Future<bool> hasCompletedProfileSetup({
    required String userId,
    required String userType,
  }) async {
    try {
      final profile = await fetchUserProfile(
        userId: userId,
        userType: userType,
      );

      if (profile == null) return false;

      // Check based on role
      switch (userType) {
        case 'farmer':
          // Farmer needs crops selected
          final crops = profile['crops'] as List?;
          return crops != null && crops.isNotEmpty;

        case 'student':
          // Student needs medical crops selected
          final medicalCrops = profile['medicalCrops'] as List?;
          return medicalCrops != null && medicalCrops.isNotEmpty;

        case 'gardening':
          // Gardener needs plants selected
          final plants = profile['gardeningPlants'] as List?;
          return plants != null && plants.isNotEmpty;

        default:
          return false;
      }
    } catch (e) {
      // ignore: avoid_print
      print('Error checking profile setup: $e');
      return false;
    }
  }
}
