# Firebase rules and deployment

This folder contains example Firestore and Storage security rules for the AgroAI Pro project.

Files
- `firestore.rules.dev` - permissive rules suitable for local development and testing (requires authenticated users).
- `firestore.rules` - example production rules that restrict access to `users/{uid}` and `users/{uid}/photos`.
- `storage.rules` - example Storage rules that restrict access to `users/{uid}/...`.

Deploying rules with Firebase CLI
1. Install Firebase CLI if not already: `npm install -g firebase-tools`
2. Login and select project:
   firebase login
   firebase use --add
3. Deploy rules:
   firebase deploy --only firestore:rules,storage

Notes
- Update rules to reflect your exact data model and admin claims. Test with the Firebase emulator locally before deploying to production.
- Add SHA-1/SHA-256 fingerprints for Android in the Firebase console for Phone Auth to work reliably on Android.
- For web support (Google sign-in), configure OAuth client IDs in Firebase console and `firebase_options.dart`.
