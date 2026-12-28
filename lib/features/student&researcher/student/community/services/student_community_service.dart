import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../../../../services/cost/cost_controls.dart';

/// Student Community Service for real-time academic chat with Firebase
/// - Stores messages in Firestore (student_community_groups collection)
/// - Auto-deletes messages older than 14 days
/// - Supports image uploads to Firebase Storage
class StudentCommunityService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection names
  static const String _groupsCollection = 'student_community_groups';
  static const String _messagesCollection = 'messages';

  /// Send a text message to a study group
  Future<void> sendMessage({
    required String groupId,
    required String userId,
    required String userName,
    required String message,
    String? imageUrl,
  }) async {
    try {
      debugPrint('🔥 Starting sendMessage to Student Firestore...');
      debugPrint('   Group: $groupId');
      debugPrint('   User: $userName ($userId)');
      debugPrint('   Message: $message');
      debugPrint('   ImageURL: $imageUrl');

      // Ensure group document exists before adding message
      await _ensureGroupExists(groupId);
      debugPrint('✅ Group document verified/created');

      // Add message to subcollection with retry logic
      DocumentReference? messageRef;
      int retryCount = 0;
      const maxRetries = 3;

      while (retryCount < maxRetries) {
        try {
          messageRef = await _firestore
              .collection(_groupsCollection)
              .doc(groupId)
              .collection(_messagesCollection)
              .add({
                'userId': userId,
                'userName': userName,
                'message': message,
                'imageUrl': imageUrl,
                'timestamp': FieldValue.serverTimestamp(),
                'isAI': false,
              });
          debugPrint('✅ Message added to Firestore: ${messageRef.id}');
          break; // Success, exit retry loop
        } catch (e) {
          retryCount++;
          debugPrint('⚠️ Retry $retryCount/$maxRetries - Error: $e');
          if (retryCount >= maxRetries) rethrow;
          await Future.delayed(
            Duration(seconds: retryCount),
          ); // Exponential backoff
        }
      }

      // Update last message in group
      await _firestore.collection(_groupsCollection).doc(groupId).set({
        'lastMessage': message.isEmpty ? '📷 Photo' : message,
        'lastMessageTime': FieldValue.serverTimestamp(),
        'groupId': groupId,
      }, SetOptions(merge: true));
      debugPrint('✅ Group last message updated successfully');
    } catch (e) {
      debugPrint('❌ FATAL: Error sending message: $e');
      debugPrint('   Error type: ${e.runtimeType}');

      // Provide user-friendly error message
      if (e.toString().contains('unavailable') ||
          e.toString().contains('UNAVAILABLE')) {
        throw Exception(
          'Cannot connect to server. Please check your internet connection and try again.',
        );
      } else if (e.toString().contains('permission-denied') ||
          e.toString().contains('PERMISSION_DENIED')) {
        throw Exception(
          'Access denied. The Firestore rules have been updated. Please restart the app.',
        );
      } else if (e.toString().contains('unauthenticated') ||
          e.toString().contains('UNAUTHENTICATED')) {
        throw Exception('Please sign in to send messages.');
      } else {
        throw Exception(
          'Failed to send message: ${e.toString().split('\n').first}',
        );
      }
    }
  }

  /// Ensure group document exists
  Future<void> _ensureGroupExists(String groupId) async {
    try {
      debugPrint('🔍 Checking if student group exists: $groupId');
      final groupDoc = await _firestore
          .collection(_groupsCollection)
          .doc(groupId)
          .get();

      if (!groupDoc.exists) {
        debugPrint('📝 Group does not exist, creating: $groupId');
        // Create group document if it doesn't exist
        await _firestore.collection(_groupsCollection).doc(groupId).set({
          'groupId': groupId,
          'createdAt': FieldValue.serverTimestamp(),
          'lastMessage': '',
          'lastMessageTime': FieldValue.serverTimestamp(),
        });
        debugPrint('✅ Group created successfully: $groupId');
      } else {
        debugPrint('✅ Group already exists: $groupId');
      }
    } catch (e) {
      debugPrint('❌ Error in _ensureGroupExists: $e');
      rethrow;
    }
  }

  /// Send AI response to a study group
  Future<void> sendAIResponse({
    required String groupId,
    required String message,
  }) async {
    try {
      // Ensure group document exists
      await _ensureGroupExists(groupId);

      await _firestore
          .collection(_groupsCollection)
          .doc(groupId)
          .collection(_messagesCollection)
          .add({
            'userId': 'agroai_tutor',
            'userName': 'AgroAI Tutor 🎓',
            'message': message,
            'timestamp': FieldValue.serverTimestamp(),
            'isAI': true,
          });

      // Update last message in group using set with merge
      await _firestore.collection(_groupsCollection).doc(groupId).set({
        'lastMessage':
            'AgroAI: ${message.substring(0, message.length > 50 ? 50 : message.length)}...',
        'lastMessageTime': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error sending AI response: $e');
      rethrow;
    }
  }

  /// Upload image to Firebase Storage and return download URL
  /// Works on both web and mobile platforms
  Future<String> uploadImage({
    File? imageFile,
    Uint8List? imageBytes,
    required String groupId,
    required String userId,
  }) async {
    if (!CostControls.cloudStorageEnabled) {
      throw Exception(
        'Image upload is disabled to reduce cloud storage costs.',
      );
    }
    throw Exception('Cloud storage uploads are disabled in this build.');
  }

  /// Get messages stream for a study group (real-time updates)
  /// Only retrieves messages from last 14 days
  Stream<QuerySnapshot> getMessagesStream(String groupId) {
    final DateTime twoWeeksAgo = DateTime.now().subtract(
      const Duration(days: 14),
    );

    final query = _firestore
        .collection(_groupsCollection)
        .doc(groupId)
        .collection(_messagesCollection)
        .where('timestamp', isGreaterThan: Timestamp.fromDate(twoWeeksAgo))
        .orderBy('timestamp', descending: false)
        .limit(120);

    if (!CostControls.firebaseRealtimeStreamsEnabled) {
      return query.get().asStream();
    }
    return query.snapshots();
  }

  /// Delete messages older than 14 days (run periodically)
  Future<void> deleteOldMessages(String groupId) async {
    try {
      final DateTime twoWeeksAgo = DateTime.now().subtract(
        const Duration(days: 14),
      );

      final QuerySnapshot oldMessages = await _firestore
          .collection(_groupsCollection)
          .doc(groupId)
          .collection(_messagesCollection)
          .where('timestamp', isLessThan: Timestamp.fromDate(twoWeeksAgo))
          .get();

      // Delete in batches
      final WriteBatch batch = _firestore.batch();
      for (var doc in oldMessages.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      debugPrint(
        'Deleted ${oldMessages.docs.length} old messages from $groupId',
      );
    } catch (e) {
      debugPrint('Error deleting old messages: $e');
    }
  }

  /// Initialize student community groups (run once)
  Future<void> initializeGroups() async {
    final groups = [
      {
        'id': 'crop_science_study',
        'name': 'Crop Science Study Group 🌾',
        'icon': 'agriculture',
        'color': 'green',
        'members': 245,
        'lastMessage': 'Welcome to Crop Science Study Group!',
        'lastMessageTime': FieldValue.serverTimestamp(),
      },
      {
        'id': 'plant_breeding_research',
        'name': 'Plant Breeding Research 🌱',
        'icon': 'yard',
        'color': 'teal',
        'members': 187,
        'lastMessage': 'Welcome to Plant Breeding Research!',
        'lastMessageTime': FieldValue.serverTimestamp(),
      },
      {
        'id': 'soil_science_forum',
        'name': 'Soil Science Forum 🌍',
        'icon': 'landscape',
        'color': 'brown',
        'members': 156,
        'lastMessage': 'Welcome to Soil Science Forum!',
        'lastMessageTime': FieldValue.serverTimestamp(),
      },
      {
        'id': 'agri_economics',
        'name': 'Agricultural Economics 💰',
        'icon': 'attach_money',
        'color': 'orange',
        'members': 203,
        'lastMessage': 'Welcome to Agricultural Economics!',
        'lastMessageTime': FieldValue.serverTimestamp(),
      },
    ];

    for (var group in groups) {
      await _firestore
          .collection(_groupsCollection)
          .doc(group['id'] as String)
          .set(group, SetOptions(merge: true));
    }
  }

  /// Get last message timestamp for AI response timer
  Future<DateTime?> getLastMessageTime(String groupId, String userId) async {
    try {
      final QuerySnapshot lastMessage = await _firestore
          .collection(_groupsCollection)
          .doc(groupId)
          .collection(_messagesCollection)
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .limit(1)
          .get();

      if (lastMessage.docs.isNotEmpty) {
        final Timestamp? timestamp = lastMessage.docs.first['timestamp'];
        return timestamp?.toDate();
      }
      return null;
    } catch (e) {
      debugPrint('Error getting last message time: $e');
      return null;
    }
  }

  /// Check if there are any replies after student's message
  Future<bool> hasRepliesAfterMessage({
    required String groupId,
    required DateTime messageTime,
    required String userId,
  }) async {
    try {
      final QuerySnapshot replies = await _firestore
          .collection(_groupsCollection)
          .doc(groupId)
          .collection(_messagesCollection)
          .where('timestamp', isGreaterThan: Timestamp.fromDate(messageTime))
          .where('userId', isNotEqualTo: userId)
          .limit(1)
          .get();

      return replies.docs.isNotEmpty;
    } catch (e) {
      debugPrint('Error checking replies: $e');
      return false;
    }
  }
}
