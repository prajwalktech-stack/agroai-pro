import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../../../services/cost/cost_controls.dart';

/// Garden Community Service for real-time features
class GardenCommunityService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Send a post to the community
  Future<String> sendPost({
    required String author,
    required String content,
    required String userId,
    String? imageUrl,
    List<String>? mediaUrls,
    String mediaType = 'none',
    String replyPreference = 'user',
  }) async {
    try {
      debugPrint('🔥 Starting sendPost to Firestore...');
      debugPrint('   Author: $author ($userId)');
      debugPrint('   Content: $content');
      debugPrint('   MediaURLs: $mediaUrls');

      // Add post with retry logic
      DocumentReference? postRef;
      int retryCount = 0;
      const maxRetries = 3;

      while (retryCount < maxRetries) {
        try {
          final now = DateTime.now();
          postRef = await _firestore.collection('garden_community_posts').add({
            'author': author,
            'content': content,
            'imageUrl': imageUrl,
            'mediaUrls': mediaUrls ?? [],
            'mediaType': mediaType,
            'likes': 0,
            'comments': 0,
            'timestamp': Timestamp.fromDate(now),
            'userId': userId,
            'replyPreference': replyPreference,
          });
          debugPrint('✅ Post added to Firestore: ${postRef.id}');
          return postRef.id;
        } catch (e) {
          retryCount++;
          debugPrint('⚠️ Retry $retryCount/$maxRetries - Error: $e');
          if (retryCount >= maxRetries) rethrow;
          await Future.delayed(Duration(seconds: retryCount));
        }
      }

      return postRef!.id;
    } catch (e) {
      debugPrint('❌ FATAL: Error sending post: $e');
      _handleFirestoreError(e);
      rethrow;
    }
  }

  /// Send a question to the community
  Future<String> sendQuestion({
    required String author,
    required String question,
    required String category,
    required String userId,
  }) async {
    try {
      debugPrint('🔥 Starting sendQuestion to Firestore...');
      debugPrint('   Author: $author ($userId)');
      debugPrint('   Question: $question');
      debugPrint('   Category: $category');

      // Add question with retry logic
      DocumentReference? questionRef;
      int retryCount = 0;
      const maxRetries = 3;

      while (retryCount < maxRetries) {
        try {
          questionRef = await _firestore
              .collection('garden_community_questions')
              .add({
                'author': author,
                'question': question,
                'category': category,
                'comments': 0,
                'timestamp': FieldValue.serverTimestamp(),
                'userId': userId,
              });
          debugPrint('✅ Question added to Firestore: ${questionRef.id}');
          return questionRef.id;
        } catch (e) {
          retryCount++;
          debugPrint('⚠️ Retry $retryCount/$maxRetries - Error: $e');
          if (retryCount >= maxRetries) rethrow;
          await Future.delayed(Duration(seconds: retryCount));
        }
      }

      return questionRef!.id;
    } catch (e) {
      debugPrint('❌ FATAL: Error sending question: $e');
      _handleFirestoreError(e);
      rethrow;
    }
  }

  /// Handle Firestore errors with user-friendly messages
  void _handleFirestoreError(dynamic e) {
    if (e.toString().contains('unavailable') ||
        e.toString().contains('UNAVAILABLE')) {
      throw Exception(
        'Cannot connect to server. Please check your internet connection and try again.',
      );
    } else if (e.toString().contains('permission-denied') ||
        e.toString().contains('PERMISSION_DENIED')) {
      throw Exception('Access denied. Please sign in to create posts.');
    } else if (e.toString().contains('unauthenticated') ||
        e.toString().contains('UNAUTHENTICATED')) {
      throw Exception('Please sign in to create posts.');
    }
  }

  /// Send a comment/response to a post/question
  Future<void> sendComment({
    required String collectionName,
    required String itemId,
    required String userId,
    required String userName,
    required String message,
    String? imageUrl,
  }) async {
    try {
      await _firestore
          .collection(collectionName)
          .doc(itemId)
          .collection('comments')
          .add({
            'userId': userId,
            'userName': userName,
            'message': message,
            'imageUrl': imageUrl,
            'timestamp': FieldValue.serverTimestamp(),
            'isAI': false,
          });

      // Update comment count
      await _firestore.collection(collectionName).doc(itemId).update({
        'comments': FieldValue.increment(1),
      });
    } catch (e) {
      debugPrint('Error sending comment: $e');
      rethrow;
    }
  }

  /// Send AI response as a comment and return the document ID
  Future<String> sendAIComment({
    required String collectionName,
    required String itemId,
    required String message,
  }) async {
    try {
      final docRef = await _firestore
          .collection(collectionName)
          .doc(itemId)
          .collection('comments')
          .add({
            'userId': 'agroai_bot',
            'userName': 'AgroAI 🤖',
            'message': message,
            'timestamp': FieldValue.serverTimestamp(),
            'isAI': true,
          });

      // Update comment count
      await _firestore.collection(collectionName).doc(itemId).update({
        'comments': FieldValue.increment(1),
      });

      return docRef.id;
    } catch (e) {
      debugPrint('Error sending AI comment: $e');
      rethrow;
    }
  }

  /// Upload image to Firebase Storage
  Future<String> uploadImage({
    File? imageFile,
    Uint8List? imageBytes,
    required String folder,
    required String userId,
  }) async {
    if (!CostControls.cloudStorageEnabled) {
      throw Exception(
        'Image upload is disabled to reduce cloud storage costs.',
      );
    }
    throw Exception('Cloud storage uploads are disabled in this build.');
  }

  /// Get comments stream for an item
  Stream<QuerySnapshot> getCommentsStream(
    String collectionName,
    String itemId,
  ) {
    final query = _firestore
        .collection(collectionName)
        .doc(itemId)
        .collection('comments')
        .orderBy('timestamp', descending: false)
        .limit(120);

    if (!CostControls.firebaseRealtimeStreamsEnabled) {
      return query.get().asStream();
    }
    return query.snapshots();
  }

  /// Check if there are any replies after a specific time
  Future<bool> hasRepliesAfterTime({
    required String collectionName,
    required String itemId,
    required DateTime afterTime,
    required String excludeUserId,
  }) async {
    try {
      final QuerySnapshot replies = await _firestore
          .collection(collectionName)
          .doc(itemId)
          .collection('comments')
          .where('timestamp', isGreaterThan: Timestamp.fromDate(afterTime))
          .where('userId', isNotEqualTo: excludeUserId)
          .limit(1)
          .get();

      return replies.docs.isNotEmpty;
    } catch (e) {
      debugPrint('Error checking replies: $e');
      return false;
    }
  }

  /// Delete old comments (older than 14 days)
  Future<void> deleteOldComments(String collectionName, String itemId) async {
    try {
      final DateTime twoWeeksAgo = DateTime.now().subtract(
        const Duration(days: 14),
      );

      final QuerySnapshot oldComments = await _firestore
          .collection(collectionName)
          .doc(itemId)
          .collection('comments')
          .where('timestamp', isLessThan: Timestamp.fromDate(twoWeeksAgo))
          .get();

      final WriteBatch batch = _firestore.batch();
      for (var doc in oldComments.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      debugPrint(
        'Deleted ${oldComments.docs.length} old comments from $itemId',
      );
    } catch (e) {
      debugPrint('Error deleting old comments: $e');
    }
  }

  /// Clear all comments for an item
  Future<int> clearComments(String collectionName, String itemId) async {
    try {
      final QuerySnapshot comments = await _firestore
          .collection(collectionName)
          .doc(itemId)
          .collection('comments')
          .get();

      final WriteBatch batch = _firestore.batch();
      for (var doc in comments.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();

      // Reset comment count
      await _firestore.collection(collectionName).doc(itemId).update({
        'comments': 0,
      });

      return comments.docs.length;
    } catch (e) {
      debugPrint('Error clearing comments: $e');
      rethrow;
    }
  }

  /// Delete old posts (older than 14 days)
  Future<void> deleteOldPosts() async {
    try {
      final DateTime twoWeeksAgo = DateTime.now().subtract(
        const Duration(days: 14),
      );

      final QuerySnapshot oldPosts = await _firestore
          .collection('garden_community_posts')
          .where('timestamp', isLessThan: Timestamp.fromDate(twoWeeksAgo))
          .get();

      final WriteBatch batch = _firestore.batch();
      for (var doc in oldPosts.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      debugPrint('Deleted ${oldPosts.docs.length} old posts');
    } catch (e) {
      debugPrint('Error deleting old posts: $e');
    }
  }

  /// Delete old questions (older than 14 days)
  Future<void> deleteOldQuestions() async {
    try {
      final DateTime twoWeeksAgo = DateTime.now().subtract(
        const Duration(days: 14),
      );

      final QuerySnapshot oldQuestions = await _firestore
          .collection('garden_community_questions')
          .where('timestamp', isLessThan: Timestamp.fromDate(twoWeeksAgo))
          .get();

      final WriteBatch batch = _firestore.batch();
      for (var doc in oldQuestions.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      debugPrint('Deleted ${oldQuestions.docs.length} old questions');
    } catch (e) {
      debugPrint('Error deleting old questions: $e');
    }
  }

  /// Clear all posts
  Future<int> clearAllPosts() async {
    try {
      final QuerySnapshot posts = await _firestore
          .collection('garden_community_posts')
          .get();

      // Delete in batches (500 per batch - Firestore limit)
      final batches = <WriteBatch>[];
      var currentBatch = _firestore.batch();
      var operationCount = 0;

      for (final doc in posts.docs) {
        currentBatch.delete(doc.reference);
        operationCount++;

        if (operationCount == 500) {
          batches.add(currentBatch);
          currentBatch = _firestore.batch();
          operationCount = 0;
        }
      }

      if (operationCount > 0) {
        batches.add(currentBatch);
      }

      for (final batch in batches) {
        await batch.commit();
      }

      debugPrint('Cleared ${posts.docs.length} posts');
      return posts.docs.length;
    } catch (e) {
      debugPrint('Error clearing all posts: $e');
      rethrow;
    }
  }

  /// Clear all questions
  Future<int> clearAllQuestions() async {
    try {
      final QuerySnapshot questions = await _firestore
          .collection('garden_community_questions')
          .get();

      final batches = <WriteBatch>[];
      var currentBatch = _firestore.batch();
      var operationCount = 0;

      for (final doc in questions.docs) {
        currentBatch.delete(doc.reference);
        operationCount++;

        if (operationCount == 500) {
          batches.add(currentBatch);
          currentBatch = _firestore.batch();
          operationCount = 0;
        }
      }

      if (operationCount > 0) {
        batches.add(currentBatch);
      }

      for (final batch in batches) {
        await batch.commit();
      }

      debugPrint('Cleared ${questions.docs.length} questions');
      return questions.docs.length;
    } catch (e) {
      debugPrint('Error clearing all questions: $e');
      rethrow;
    }
  }

  /// Clear all tips
  Future<int> clearAllTips() async {
    try {
      final QuerySnapshot tips = await _firestore
          .collection('garden_community_tips')
          .get();

      final batches = <WriteBatch>[];
      var currentBatch = _firestore.batch();
      var operationCount = 0;

      for (final doc in tips.docs) {
        currentBatch.delete(doc.reference);
        operationCount++;

        if (operationCount == 500) {
          batches.add(currentBatch);
          currentBatch = _firestore.batch();
          operationCount = 0;
        }
      }

      if (operationCount > 0) {
        batches.add(currentBatch);
      }

      for (final batch in batches) {
        await batch.commit();
      }

      debugPrint('Cleared ${tips.docs.length} tips');
      return tips.docs.length;
    } catch (e) {
      debugPrint('Error clearing all tips: $e');
      rethrow;
    }
  }

  /// Clear all challenges
  Future<int> clearAllChallenges() async {
    try {
      final QuerySnapshot challenges = await _firestore
          .collection('garden_community_challenges')
          .get();

      final batches = <WriteBatch>[];
      var currentBatch = _firestore.batch();
      var operationCount = 0;

      for (final doc in challenges.docs) {
        currentBatch.delete(doc.reference);
        operationCount++;

        if (operationCount == 500) {
          batches.add(currentBatch);
          currentBatch = _firestore.batch();
          operationCount = 0;
        }
      }

      if (operationCount > 0) {
        batches.add(currentBatch);
      }

      for (final batch in batches) {
        await batch.commit();
      }

      debugPrint('Cleared ${challenges.docs.length} challenges');
      return challenges.docs.length;
    } catch (e) {
      debugPrint('Error clearing all challenges: $e');
      rethrow;
    }
  }
}
