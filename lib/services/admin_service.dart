// ignore_for_file: avoid_print

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Admin service for managing all users across role-based collections
/// Requires admin custom claim: request.auth.token.admin == true
class AdminService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Check if current user has admin privileges
  static Future<bool> isAdmin() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      final idTokenResult = await user.getIdTokenResult();
      return idTokenResult.claims?['admin'] == true;
    } catch (e) {
      print('Error checking admin status: $e');
      return false;
    }
  }

  /// Get all farmers from Firestore
  static Future<List<Map<String, dynamic>>> getAllFarmers() async {
    try {
      final snapshot = await _firestore.collection('farmers').get();
      return snapshot.docs
          .map((doc) => {'userId': doc.id, ...doc.data()})
          .toList();
    } catch (e) {
      print('Error fetching farmers: $e');
      rethrow;
    }
  }

  /// Get all students from Firestore
  static Future<List<Map<String, dynamic>>> getAllStudents() async {
    try {
      final snapshot = await _firestore.collection('students').get();
      return snapshot.docs
          .map((doc) => {'userId': doc.id, ...doc.data()})
          .toList();
    } catch (e) {
      print('Error fetching students: $e');
      rethrow;
    }
  }

  /// Get all gardeners from Firestore
  static Future<List<Map<String, dynamic>>> getAllGardeners() async {
    try {
      final snapshot = await _firestore.collection('gardeners').get();
      return snapshot.docs
          .map((doc) => {'userId': doc.id, ...doc.data()})
          .toList();
    } catch (e) {
      print('Error fetching gardeners: $e');
      rethrow;
    }
  }

  /// Get all users by specific role
  static Future<List<Map<String, dynamic>>> getUsersByRole(String role) async {
    String collection;
    switch (role.toLowerCase()) {
      case 'farmer':
        collection = 'farmers';
        break;
      case 'student':
        collection = 'students';
        break;
      case 'gardening':
      case 'gardener':
        collection = 'gardeners';
        break;
      default:
        throw Exception('Invalid role: $role');
    }

    try {
      final snapshot = await _firestore.collection(collection).get();
      return snapshot.docs
          .map((doc) => {'userId': doc.id, 'role': collection, ...doc.data()})
          .toList();
    } catch (e) {
      print('Error fetching users by role: $e');
      rethrow;
    }
  }

  /// Get user statistics by role
  static Future<Map<String, int>> getUserStatsByRole() async {
    try {
      final farmers = await _firestore.collection('farmers').get();
      final students = await _firestore.collection('students').get();
      final gardeners = await _firestore.collection('gardeners').get();

      return {
        'farmers': farmers.size,
        'students': students.size,
        'gardeners': gardeners.size,
        'total': farmers.size + students.size + gardeners.size,
      };
    } catch (e) {
      print('Error fetching user stats: $e');
      rethrow;
    }
  }

  /// Get specific user details by userId and role
  static Future<Map<String, dynamic>?> getUserDetails(
    String userId,
    String role,
  ) async {
    String collection;
    switch (role.toLowerCase()) {
      case 'farmer':
        collection = 'farmers';
        break;
      case 'student':
        collection = 'students';
        break;
      case 'gardening':
      case 'gardener':
        collection = 'gardeners';
        break;
      default:
        throw Exception('Invalid role: $role');
    }

    try {
      final doc = await _firestore.collection(collection).doc(userId).get();
      if (doc.exists) {
        return {'userId': doc.id, 'role': collection, ...doc.data()!};
      }
      return null;
    } catch (e) {
      print('Error fetching user details: $e');
      rethrow;
    }
  }

  /// Search users by email across all role collections
  static Future<List<Map<String, dynamic>>> searchUsersByEmail(
    String email,
  ) async {
    List<Map<String, dynamic>> results = [];

    final collections = ['farmers', 'students', 'gardeners'];

    try {
      for (var collection in collections) {
        final snapshot = await _firestore
            .collection(collection)
            .where('email', isEqualTo: email)
            .get();

        results.addAll(
          snapshot.docs.map(
            (doc) => {'userId': doc.id, 'role': collection, ...doc.data()},
          ),
        );
      }

      return results;
    } catch (e) {
      print('Error searching users by email: $e');
      rethrow;
    }
  }

  /// Search users by phone across all role collections
  static Future<List<Map<String, dynamic>>> searchUsersByPhone(
    String phone,
  ) async {
    List<Map<String, dynamic>> results = [];

    final collections = ['farmers', 'students', 'gardeners'];

    try {
      for (var collection in collections) {
        final snapshot = await _firestore
            .collection(collection)
            .where('phone', isEqualTo: phone)
            .get();

        results.addAll(
          snapshot.docs.map(
            (doc) => {'userId': doc.id, 'role': collection, ...doc.data()},
          ),
        );
      }

      return results;
    } catch (e) {
      print('Error searching users by phone: $e');
      rethrow;
    }
  }

  /// Update user profile (admin only)
  static Future<void> updateUserProfile(
    String userId,
    String role,
    Map<String, dynamic> updates,
  ) async {
    String collection;
    switch (role.toLowerCase()) {
      case 'farmer':
      case 'farmers':
        collection = 'farmers';
        break;
      case 'student':
      case 'students':
        collection = 'students';
        break;
      case 'gardening':
      case 'gardener':
      case 'gardeners':
        collection = 'gardeners';
        break;
      default:
        throw Exception('Invalid role: $role');
    }

    try {
      await _firestore.collection(collection).doc(userId).update({
        ...updates,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating user profile: $e');
      rethrow;
    }
  }

  /// Delete user document (admin only - does not delete Firebase Auth account)
  static Future<void> deleteUserDocument(String userId, String role) async {
    String collection;
    switch (role.toLowerCase()) {
      case 'farmer':
      case 'farmers':
        collection = 'farmers';
        break;
      case 'student':
      case 'students':
        collection = 'students';
        break;
      case 'gardening':
      case 'gardener':
      case 'gardeners':
        collection = 'gardeners';
        break;
      default:
        throw Exception('Invalid role: $role');
    }

    try {
      await _firestore.collection(collection).doc(userId).delete();
    } catch (e) {
      print('Error deleting user document: $e');
      rethrow;
    }
  }

  /// Get user login events
  static Future<List<Map<String, dynamic>>> getUserLoginEvents(
    String userId,
    String role,
  ) async {
    String collection;
    switch (role.toLowerCase()) {
      case 'farmer':
      case 'farmers':
        collection = 'farmers';
        break;
      case 'student':
      case 'students':
        collection = 'students';
        break;
      case 'gardening':
      case 'gardener':
      case 'gardeners':
        collection = 'gardeners';
        break;
      default:
        throw Exception('Invalid role: $role');
    }

    try {
      final snapshot = await _firestore
          .collection(collection)
          .doc(userId)
          .collection('login_events')
          .orderBy('timestamp', descending: true)
          .limit(50)
          .get();

      return snapshot.docs
          .map((doc) => {'eventId': doc.id, ...doc.data()})
          .toList();
    } catch (e) {
      print('Error fetching login events: $e');
      rethrow;
    }
  }

  /// Get all users across all collections (for admin dashboard)
  static Future<List<Map<String, dynamic>>> getAllUsers() async {
    List<Map<String, dynamic>> allUsers = [];

    try {
      final farmers = await getAllFarmers();
      final students = await getAllStudents();
      final gardeners = await getAllGardeners();

      allUsers.addAll(farmers.map((user) => {...user, 'role': 'farmer'}));
      allUsers.addAll(students.map((user) => {...user, 'role': 'student'}));
      allUsers.addAll(gardeners.map((user) => {...user, 'role': 'gardener'}));

      // Sort by creation date (most recent first)
      allUsers.sort((a, b) {
        final aTime = a['createdAt'] as Timestamp?;
        final bTime = b['createdAt'] as Timestamp?;
        if (aTime == null || bTime == null) return 0;
        return bTime.compareTo(aTime);
      });

      return allUsers;
    } catch (e) {
      print('Error fetching all users: $e');
      rethrow;
    }
  }

  /// Stream all users of a specific role (real-time updates)
  static Stream<List<Map<String, dynamic>>> streamUsersByRole(String role) {
    String collection;
    switch (role.toLowerCase()) {
      case 'farmer':
        collection = 'farmers';
        break;
      case 'student':
        collection = 'students';
        break;
      case 'gardening':
      case 'gardener':
        collection = 'gardeners';
        break;
      default:
        throw Exception('Invalid role: $role');
    }

    return _firestore
        .collection(collection)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => {'userId': doc.id, 'role': collection, ...doc.data()},
              )
              .toList(),
        );
  }
}
