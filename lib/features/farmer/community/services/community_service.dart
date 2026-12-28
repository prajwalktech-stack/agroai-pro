import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../../../services/cost/cost_controls.dart';

/// Community Service for real-time chat with Firebase
/// - Stores messages in Firestore
/// - Auto-deletes messages older than 2 weeks
/// - Supports image uploads to Firebase Storage
class CommunityService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection names
  static const String _groupsCollection = 'community_groups';
  static const String _messagesCollection = 'messages';

  /// Send a text message to a group
  Future<void> sendMessage({
    required String groupId,
    required String userId,
    required String userName,
    required String message,
    String? imageUrl,
  }) async {
    try {
      debugPrint('🔥 Starting sendMessage to Firestore...');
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
      debugPrint('🔍 Checking if group exists: $groupId');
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

  /// Send AI response to a group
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
            'userId': 'agroai_bot',
            'userName': 'AgroAI 🤖',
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

  /// Get messages stream for a group (real-time updates)
  /// Only retrieves messages from last 2 weeks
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

  /// Delete messages older than 2 weeks (run periodically)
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

  /// Initialize community groups (run once)
  Future<void> initializeGroups() async {
    final groups = [
      {
        'id': 'agricultural_advice',
        'name': 'Agricultural Advice 🌱',
        'icon': 'eco',
        'color': 'lightGreen',
        'members': 890,
        'lastMessage': 'Welcome to Agricultural Advice group!',
        'lastMessageTime': FieldValue.serverTimestamp(),
      },
      {
        'id': 'pest_control',
        'name': 'Pest Control Experts 🐛',
        'icon': 'bug_report',
        'color': 'purple',
        'members': 456,
        'lastMessage': 'Welcome to Pest Control group!',
        'lastMessageTime': FieldValue.serverTimestamp(),
      },
      {
        'id': 'weather_updates',
        'name': 'Weather Updates 🌦️',
        'icon': 'cloud',
        'color': 'blue',
        'members': 2100,
        'lastMessage': 'Welcome to Weather Updates group!',
        'lastMessageTime': FieldValue.serverTimestamp(),
      },
      {
        'id': 'market_prices',
        'name': 'Market Prices 💰',
        'icon': 'currency_rupee',
        'color': 'amber',
        'members': 1540,
        'lastMessage': 'Welcome to Market Prices group!',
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

  /// Check if there are any replies after user's message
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
