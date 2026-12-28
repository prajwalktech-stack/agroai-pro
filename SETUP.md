# AgroAI Pro Setup Guide

This guide covers local development, role-based authentication, Firebase services, environment variables, native permissions, testing, and release builds.

## 1. Prerequisites

### Development tools

- Flutter SDK compatible with Dart `^3.9.2`
- Git
- Android Studio or Android Command-line Tools
- Xcode and CocoaPods for iOS/macOS builds
- Chrome for web builds
- Node.js 24 for Firebase Functions
- A Firebase project for authentication and cloud-backed features

Confirm the tools:

```bash
flutter --version
dart --version
flutter doctor
node --version
npm --version
```

## 2. Install the project

```bash
cd "/Users/prithish/AgroAI Pro/agroai_pro"
flutter clean
flutter pub get
```

Run an analyzer and test before connecting external services:

```bash
flutter analyze
flutter test
```

## 3. Run the app

```bash
flutter run
```

Choose a target with:

```bash
flutter devices
flutter run -d chrome
flutter run -d macos
flutter run -d <device-id>
```

## 4. Configure environment variables

The Flutter app reads compile-time values with `String.fromEnvironment`.

Create the local file:

```bash
cp .env.example .env
```

Fill in only the services you use. The current template includes:

- `GENAI_API_KEY`
- `GOOGLE_MAPS_API_KEY`
- `YOUTUBE_API_KEY`
- `GOOGLE_TTS_API_KEY`
- `GOOGLE_STT_API_KEY`
- `GOOGLE_TRANSLATE_API_KEY`
- `OPENAI_API_KEY`
- `AZURE_TRANSLATOR_KEY`
- `AZURE_TRANSLATOR_REGION`
- `WEATHER_PROVIDER`, `OPENWEATHER_API_KEY`, `WEATHERAPI_API_KEY`
- `DATA_GOV_IN_API_KEY`, `AGMARKNET_RESOURCE_ID`
- `DETECTION_API_BASE_URL`, `DETECTION_API_KEY`
- `PLANT_ID_API_KEY`, `PLANT_ID_API_BASE_URL`
- `MSG91_API_KEY`, `MSG91_TEMPLATE_ID`
- `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, `TWILIO_PHONE_NUMBER`
- `FAST2SMS_API_KEY`
- Mapping, OSRM, Overpass, finance, and recipe configuration

Run or build with the repository script:

```bash
./build.sh run
./build.sh web
./build.sh apk
./build.sh appbundle
```

You can also pass values directly:

```bash
flutter run --dart-define=GENAI_API_KEY=your_key
flutter build apk --release --dart-define=GENAI_API_KEY=your_key
```

The `build.sh` script forwards non-empty `.env` values and supports legacy names:

- `GEMINI_API_KEY` maps to `GENAI_API_KEY`
- `GOOGLE_CLOUD_TTS_API_KEY` maps to `GOOGLE_TTS_API_KEY`

> **Security:** `--dart-define` values are compiled into the client application. Do not place privileged secrets, SMS provider tokens, or Firebase Admin credentials in `.env`. Restrict client keys, move sensitive operations to a trusted backend, and use Firebase Secret Manager for Functions secrets.

## 5. Firebase setup

### FlutterFire configuration

The repository already contains FlutterFire configuration in:

- `lib/firebase_options.dart`
- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`
- `macos/Runner/GoogleService-Info.plist`
- `firebase.json`

To reconfigure for a different Firebase project:

```bash
flutterfire configure
```

Verify the selected project and rebuild native configuration before testing authentication.

### Firebase services

Enable in the Firebase console:

1. Authentication
2. Email/password provider
3. Google provider
4. Phone provider
5. Cloud Firestore
6. Firebase Storage
7. Firebase App Check

For phone authentication:

- Android: configure Play Integrity and the SHA certificates used by Google Sign-In
- iOS: configure reCAPTCHA, push capabilities, and App Check settings
- Web: provide `APP_CHECK_RECAPTCHA_KEY`

Google Sign-In also requires platform OAuth configuration and matching app package/bundle identifiers.

## 6. Firestore and Storage

The project includes:

```text
firestore.rules
firebase/firestore.rules
firebase/storage.rules
firebase/firestore.indexes.json
firebase/storage.rules
```

Review and deploy rules for the project you use:

```bash
firebase login
firebase use --add
firebase deploy --only firestore:rules,storage
firebase deploy --only firestore:indexes
```

If a role, profile, marketplace, or community screen is empty, verify:

- The user is signed in
- The selected role is saved in `LocalStore`
- Security rules allow the collection/document
- The expected collection and field names exist
- The emulator or production project matches the app configuration

## 7. Platform permissions

### Android

Add or verify permissions for the features you enable:

- Internet
- Camera
- Microphone and speech recognition
- Location and background location only if required
- Notifications
- Storage/file access where required
- Biometric authentication

Run:

```bash
flutter build apk --release
flutter install
```

Phone authentication and Google Sign-In require provider configuration and valid signing certificates.

### iOS

Open `ios/Runner.xcworkspace` and verify:

- Bundle identifier
- Signing and capabilities
- Camera and photo usage descriptions
- Microphone usage description
- Location usage descriptions
- Notification and background capability settings
- Firebase Google Sign-In URL scheme

Build:

```bash
flutter build ios --release
```

A development or distribution certificate is required for entitlements and release signing.

### macOS

The macOS target uses an app sandbox and CocoaPods. The project should include:

- `com.apple.security.network.client` for outbound API requests
- `keychain-access-groups` when using signed Keychain Sharing
- macOS deployment target 11.0 or higher for current plugins

Run:

```bash
flutter run -d macos
```

Debug ad-hoc builds can run with the sandbox; release builds and Keychain Sharing require a compatible Apple development certificate and signing configuration.

### Web

For Chrome:

```bash
flutter run -d chrome
```

Browser permission prompts govern camera, microphone, geolocation, and notifications. External APIs may require CORS support or a backend proxy.

## 8. API configuration

### Google Gemini / Generative AI

Set:

```text
GENAI_API_KEY
```

Restrict and rotate the key according to provider policies. A client key may be visible in web builds and extracted from binaries.

### Google Maps

Set:

```text
GOOGLE_MAPS_API_KEY
```

Enable required APIs and restrict the key by Android package/signing certificate, iOS bundle, or web domain.

### Google TTS / STT / Translation

Set:

```text
GOOGLE_TTS_API_KEY
GOOGLE_STT_API_KEY
GOOGLE_TRANSLATE_API_KEY
```

Enable each corresponding Google Cloud API and restrict usage to the required platform/service.

### YouTube

Set:

```text
YOUTUBE_API_KEY
```

Enable YouTube Data API v3 and apply quota and application restrictions.

### Weather

Choose:

```text
WEATHER_PROVIDER=open_meteo
WEATHER_PROVIDER=openweather
WEATHER_PROVIDER=weatherapi
```

Add `OPENWEATHER_API_KEY` or `WEATHERAPI_API_KEY` for providers that require them.

### SMS backup providers

The app supports MSG91, Twilio, and Fast2SMS. SMS credentials should remain server-side for production. If used only for development, configure:

```text
MSG91_API_KEY
MSG91_TEMPLATE_ID
TWILIO_ACCOUNT_SID
TWILIO_AUTH_TOKEN
TWILIO_PHONE_NUMBER
FAST2SMS_API_KEY
```

## 9. AI and model assets

The application includes a bundled TensorFlow Lite model at:

```text
assets/models/
```

If replacing the model or labels:

1. Keep model input/output dimensions compatible with the detection service.
2. Update the label file and model metadata.
3. Run the diagnosis tests and a real image through the target device.
4. Test web/native model behavior separately because plugin support differs.

## 10. Firebase Functions

Functions require Node.js 24.

```bash
cd functions
npm install
npm run build
npm run serve
```

Firebase Genkit secret:

```bash
firebase functions:secrets:set GOOGLE_GENAI_API_KEY
firebase deploy --only functions
```

The repository contains a Genkit example project. Application-specific endpoints should be verified before connecting the Flutter app to a deployed callable or HTTP function.

## 11. Testing

Run all tests:

```bash
flutter test
```

Run a focused test:

```bash
flutter test test/gps_state_guard_test.dart
flutter test test/heal_your_crop_colors_test.dart
flutter test test/video_section_test.dart
```

Before a release, test:

- Role selection
- Guest/demo access
- Google, phone, and email sign-in
- Sign-out and account cleanup
- Farmer, student, and gardening navigation
- Camera and gallery permissions
- Speech recognition and text-to-speech
- Location and map permissions
- Firebase offline and denied-network behavior
- Language switching
- Small, tall, and wide layouts

## 12. Build commands

### Android APK

```bash
./build.sh apk
```

Output:

```text
build/app/outputs/flutter-apk/app-release.apk
```

### Android App Bundle

```bash
./build.sh appbundle
```

Output:

```text
build/app/outputs/bundle/release/app-release.aab
```

### Web

```bash
./build.sh web
```

Output:

```text
build/web/
```

### Obfuscated APK

```bash
./build_secure.sh apk
```

### Obfuscated App Bundle

```bash
./build_secure.sh appbundle
```

### iOS archive build

```bash
./build_secure.sh ios
```

Keep generated split-debug-symbol files if obfuscation is enabled.

## 13. Troubleshooting

### Flutter cannot find Firebase configuration

- Run `flutterfire configure`
- Confirm `firebase_options.dart` matches the native files
- Verify package/bundle identifiers

### macOS pod deployment-target error

Raise the macOS deployment target to at least 11.0 in:

```text
macos/Podfile
macos/Runner.xcodeproj/project.pbxproj
```

### Keychain entitlement error

Add a matching `keychain-access-groups` entitlement and development signing certificate, or remove signed Keychain-only behavior for local ad-hoc testing.

### Network request denied on macOS

Add:

```xml
<key>com.apple.security.network.client</key>
<true/>
```

in the applicable macOS entitlements file.

### Google Sign-In fails

- Confirm SHA-1/SHA-256 certificates
- Confirm OAuth client configuration
- Verify package name or bundle identifier
- Rebuild after changing native configuration

### Phone authentication fails

- Confirm Firebase Phone provider is enabled
- Configure reCAPTCHA/App Check for the platform
- Verify test and production number rules
- Test a provider in a native target, not only the simulator

### API key missing or restricted

- Confirm the key name matches `String.fromEnvironment`
- Pass it with `--dart-define` or through `build.sh`
- Rebuild completely after changing compile-time values
- Verify API enablement and restrictions

### Layout overflow

Run the app at small and large desktop heights. Use `ListView` or `SingleChildScrollView` for long role/settings screens instead of fixed-height `Column` layouts.

## 14. Production checklist

- Rotate any keys previously committed to Git
- Add real `.gitignore` coverage for `.env` and signing files
- Review Firebase rules and indexes
- Restrict client API keys
- Move SMS and privileged API operations server-side
- Configure App Check
- Verify privacy and account-deletion flows
- Test all role routes
- Run analyze and tests on CI
- Archive split-debug information
- Verify store package identifiers and signing
