import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'cost/cost_controls.dart';

/// Small wrapper to centralize Firebase instances and common helpers.
class FirebaseService {
  static FirebaseAuth get auth => FirebaseAuth.instance;
  static FirebaseFirestore get firestore => FirebaseFirestore.instance;

  /// Upsert minimal user profile to Firestore under `users/{uid}`.
  /// Merges provided [data] with basic fields from [user].
  static Future<void> upsertUserProfile(
    User user,
    Map<String, dynamic> data,
  ) async {
    final ref = firestore.collection('users').doc(user.uid);
    final base = <String, dynamic>{
      'uid': user.uid,
      'email': user.email,
      'phone': user.phoneNumber,
      'displayName': user.displayName,
      'photoURL': user.photoURL,
      'lastSeen': FieldValue.serverTimestamp(),
    };
    final merged = {...base, ...data};
    await ref.set(merged, SetOptions(merge: true));
  }

  /// Upload a file to storage at `users/{uid}/{path}` and return download URL.
  static Future<String> uploadUserFile({
    required String uid,
    required String path,
    required File file,
  }) async {
    if (!CostControls.cloudStorageEnabled) {
      throw UnsupportedError(
        'Cloud storage uploads are disabled to control maintenance costs.',
      );
    }
    throw UnsupportedError(
      'Cloud storage upload path is intentionally disabled in this build.',
    );
  }

  /// Sign in with Google and return the Firebase [UserCredential].
  /// Supports web, Android, and iOS platforms.
  static Future<UserCredential?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        // Web: Use GoogleAuthProvider popup directly (authenticate() not supported on web)
        final GoogleAuthProvider googleProvider = GoogleAuthProvider();
        return await auth.signInWithPopup(googleProvider);
      } else {
        // Mobile: Use google_sign_in package
        final googleSignIn = GoogleSignIn.instance;
        await googleSignIn.initialize();

        // Authenticate with Google
        final GoogleSignInAccount googleUser = await googleSignIn
            .authenticate();

        // Obtain the auth details from the request
        final GoogleSignInAuthentication googleAuth = googleUser.authentication;

        // Get access token from authorizationClient
        final authClient = googleUser.authorizationClient;
        final accessToken = await authClient.authorizationForScopes(['email']);

        // Create a new credential
        final credential = GoogleAuthProvider.credential(
          accessToken: accessToken?.accessToken,
          idToken: googleAuth.idToken,
        );

        // Once signed in, return the UserCredential
        return await auth.signInWithCredential(credential);
      }
    } catch (e) {
      // ignore: avoid_print
      print('❌ Google Sign-In error: $e');
      rethrow;
    }
  }

  /// Sign in anonymously (guest) and return the [UserCredential].
  static Future<UserCredential> signInAnonymously() async {
    return await auth.signInAnonymously();
  }

  /// Link the current (anonymous) user with an email credential.
  /// If current user is anonymous, attempt to link; otherwise sign in normally.
  static Future<UserCredential> linkWithEmail(
    String email,
    String password,
  ) async {
    final current = auth.currentUser;
    final cred = EmailAuthProvider.credential(email: email, password: password);
    if (current != null && current.isAnonymous) {
      return await current.linkWithCredential(cred);
    }
    return await auth.signInWithCredential(cred);
  }

  /// Link anonymous user with Google account. Returns UserCredential.
  static Future<UserCredential?> linkWithGoogle() async {
    try {
      final current = auth.currentUser;

      if (kIsWeb) {
        // Web: Use GoogleAuthProvider popup directly
        final GoogleAuthProvider googleProvider = GoogleAuthProvider();
        if (current != null && current.isAnonymous) {
          return await current.linkWithPopup(googleProvider);
        }
        return await auth.signInWithPopup(googleProvider);
      } else {
        // Mobile: Use google_sign_in package
        final googleSignIn = GoogleSignIn.instance;
        await googleSignIn.initialize();

        // Authenticate with Google
        final GoogleSignInAccount googleUser = await googleSignIn
            .authenticate();

        // Obtain the auth details
        final GoogleSignInAuthentication googleAuth = googleUser.authentication;

        // Get access token from authorizationClient
        final authClient = googleUser.authorizationClient;
        final accessToken = await authClient.authorizationForScopes(['email']);

        final credential = GoogleAuthProvider.credential(
          accessToken: accessToken?.accessToken,
          idToken: googleAuth.idToken,
        );

        if (current != null && current.isAnonymous) {
          return await current.linkWithCredential(credential);
        }
        return await auth.signInWithCredential(credential);
      }
    } catch (e) {
      // ignore: avoid_print
      print('❌ Google Link error: $e');
      rethrow;
    }
  }

  /// Add a photo entry to Firestore under users/{uid}/photos collection.
  static Future<void> addUserPhotoDoc({
    required String uid,
    required String url,
    Map<String, dynamic>? meta,
  }) async {
    final ref = firestore
        .collection('users')
        .doc(uid)
        .collection('photos')
        .doc();
    final doc = {
      'url': url,
      'uploadedAt': FieldValue.serverTimestamp(),
      ...?meta,
    };
    await ref.set(doc);
  }

  /// Append-only login audit under users/{uid}/login_events/{autoId}.
  /// Captures timestamp, provider, and basic device info (non-PII).
  static Future<void> addLoginEvent({
    required User user,
    required String provider,
    Map<String, dynamic>? extra,
  }) async {
    final info = await _collectDeviceInfo();
    final ref = firestore
        .collection('users')
        .doc(user.uid)
        .collection('login_events')
        .doc();
    final data = <String, dynamic>{
      'ts': FieldValue.serverTimestamp(),
      'provider': provider,
      'platform': info['platform'],
      'device': info['device'],
      'os': info['os'],
      ...?extra,
    };
    await ref.set(data, SetOptions(merge: false));
  }

  static Future<Map<String, String>> _collectDeviceInfo() async {
    final di = DeviceInfoPlugin();
    try {
      if (kIsWeb) {
        return {'platform': 'web', 'device': 'browser', 'os': 'web'};
      }
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final a = await di.androidInfo;
          return {
            'platform': 'android',
            'device': a.model,
            'os': 'Android ${a.version.release}',
          };
        case TargetPlatform.iOS:
          final i = await di.iosInfo;
          return {
            'platform': 'ios',
            'device': i.utsname.machine,
            'os': 'iOS ${i.systemVersion}',
          };
        case TargetPlatform.macOS:
          final m = await di.macOsInfo;
          return {
            'platform': 'macos',
            'device': m.model,
            'os': 'macOS ${m.osRelease}',
          };
        case TargetPlatform.windows:
          final w = await di.windowsInfo;
          return {
            'platform': 'windows',
            'device': 'windows',
            'os': 'Windows ${w.majorVersion}.${w.minorVersion}',
          };
        case TargetPlatform.linux:
          final l = await di.linuxInfo;
          return {'platform': 'linux', 'device': l.prettyName, 'os': 'Linux'};
        default:
          return {'platform': 'unknown', 'device': 'unknown', 'os': 'unknown'};
      }
    } catch (_) {
      return {'platform': 'unknown', 'device': 'unknown', 'os': 'unknown'};
    }
  }

  /// Helper: query the most recent N user photos (download URL and timestamp).
  static Future<List<Map<String, dynamic>>> listRecentUserPhotos({
    required String uid,
    int limit = 20,
  }) async {
    final snap = await firestore
        .collection('users')
        .doc(uid)
        .collection('photos')
        .orderBy('uploadedAt', descending: true)
        .limit(limit)
        .get();
    return snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
  }

  /// Verify phone number for Android/iOS using Firebase Phone Authentication.
  /// Sends SMS OTP to the provided phone number.
  static Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required PhoneVerificationCompleted verificationCompleted,
    required PhoneVerificationFailed verificationFailed,
    required PhoneCodeSent codeSent,
    required PhoneCodeAutoRetrievalTimeout codeAutoRetrievalTimeout,
    Duration timeout = const Duration(seconds: 60),
    int? forceResendingToken,
  }) async {
    try {
      // ignore: avoid_print
      print('📱 Sending SMS OTP to: $phoneNumber');

      // Firebase Phone Authentication for Android/iOS
      // Automatically sends SMS with verification code
      await auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: verificationCompleted,
        verificationFailed: verificationFailed,
        codeSent: codeSent,
        codeAutoRetrievalTimeout: codeAutoRetrievalTimeout,
        timeout: timeout,
        forceResendingToken: forceResendingToken,
      );

      // ignore: avoid_print
      print('✅ SMS verification initiated successfully');
    } catch (e) {
      // ignore: avoid_print
      print('❌ Phone verification error: $e');
      rethrow;
    }
  }
}
