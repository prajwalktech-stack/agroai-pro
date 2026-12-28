# AgroAI Pro - Project Details

## Overview

AgroAI Pro is a cross-platform Flutter application for agriculture and gardening. It brings farmer tools, plant and crop information, AI-assisted analysis, learning resources, and home-gardening workflows into one app. The application has separate experiences for farmers, students/researchers, and home gardeners.

The main Flutter application is in `lib/`. Firebase is used for authentication and cloud data features; integrations such as maps, translation, speech, weather, and AI also depend on service configuration and platform permissions.

## Technology

- **Application:** Flutter and Dart (`sdk: ^3.9.2`), Material 3.
- **Authentication and cloud data:** Firebase Core, Firebase Authentication, Cloud Firestore, Firebase Storage, Firebase App Check, and Firebase Data Connect client dependencies.
- **AI and image analysis:** Google Generative AI integration and a bundled TensorFlow Lite plant-disease model (`assets/models/plant_disease_model.tflite`).
- **Device capabilities:** Camera and image picker, speech recognition and text-to-speech, geolocation, local authentication, notifications, file selection, and sharing.
- **Maps and media:** Google Maps, Flutter Map, geocoding, YouTube player, and URL launching.
- **Local persistence:** Shared Preferences and secure-storage/encryption services.
- **Cloud functions:** Firebase Functions project in TypeScript, with Genkit dependencies.
- **Localization:** Flutter `gen_l10n` with ARB resources for English, Hindi, Tamil, and Kannada.

Dependency versions and SDK constraints are maintained in `pubspec.yaml`; Functions dependencies and scripts are in `functions/package.json`.

## User Experiences and Features

### Farmer

- **Farm dashboard and profile:** Farmer home, profile management, crop selection, and onboarding.
- **Plant disease diagnosis:** Capture or select a plant image, run available model/AI analysis, view diagnosis results, and access diagnosis history. There are also nearby-species and map-related screens.
- **Crop advisory and health:** Crop recommendations, crop advisory/detail screens, crop-health information, and growth dashboard.
- **Farm and field management:** Add fields, inspect field details, measure field area, and view spray-advisory support.
- **Soil and weather:** Soil-health information, weather intelligence, forecast details, farming-condition guidance, and weather-related recommendations.
- **Pests and diseases:** Pest forecasting, pest/disease reference information, detail screens, and alerts.
- **Inputs and planning:** Fertilizer calculator and recommendations, cultivation tips, crop suggestions, and reminders.
- **Marketplace:** Product/catalog browsing, search, product details, store inventory, wishlist and order-related screens, plus map and route/navigation support.
- **Finance and public resources:** Finance/insurance information, market-price data integration, and government schemes/resources.
- **Community:** Community feed and question-posting screens.
- **AI and voice assistant:** Agricultural chatbot, voice assistant screens and commands, speech recognition, and spoken responses.
- **Other tools:** Smart notifications, video library, offline-mode screen, privacy center, settings, and app information.

### Student and Researcher

- Student profile and role-specific dashboard.
- Plant Doctor flow for plant analysis and medicinal-crop selection.
- Plant encyclopedia and enhanced knowledge hub.
- Pest and disease database.
- Educational video library.
- Study groups and community entry points.
- Internship and scholarship information screens.
- Researcher-oriented UI entry points are present; individual advanced research tools may still be marked as coming soon in the interface.

### Home Gardening

- Gardening profile, plant/crop selection, and garden dashboard.
- My-garden plant tracking and plant library.
- Watering planner, smart reminders, and resource calculators.
- Growing guides, beginner wizard, and advanced techniques.
- Garden journal, harvest management, and recipe garden.
- Shopping assistant and garden integrations.
- Plant Doctor and gardening community screens.
- Offline-mode support screen.
- The feature hub subscribes to Firestore data for garden activity, reminders, community activity, feature badges, weather alerts, and presence statistics.

## Shared Application Capabilities

- **Role-based navigation:** On sign-in, the stored role selects the farmer, student, or gardening root experience.
- **Authentication:** Firebase Auth integration, with shared onboarding and profile flows.
- **Localization:** App-localized strings plus translation services with a Google/Azure/fallback strategy. Runtime translation providers require appropriate configuration and network access.
- **Voice:** Speech-to-text, text-to-speech, voice navigation, and voice assistant entry points. Availability varies by operating system, locale, permission, and configured provider.
- **Location and maps:** Geolocation, geocoding, map display/search, and routing-related modules. These depend on location permissions and valid map/service configuration.
- **Local data:** Locale, profile, role, and preferences can be persisted locally. Profile storage uses the project's encryption and secure-storage services.
- **Firebase data:** Several screens and services read or write Firestore and Storage. Their behavior depends on Firebase setup, security rules, network access, and expected collection data.

## Architecture and Important Paths

| Path                               | Purpose                                                                                                         |
| ---------------------------------- | --------------------------------------------------------------------------------------------------------------- |
| `lib/main.dart`                    | App initialization, Firebase/security/translation setup, global theme, locale handling, and route registration. |
| `lib/app/`                         | Authentication flow, app routes, role scaffolds, onboarding, and local persistence.                             |
| `lib/features/farmer/`             | Farmer-facing screens and feature-specific services/data.                                                       |
| `lib/features/student&researcher/` | Student and researcher experience.                                                                              |
| `lib/features/home_gardening/`     | Home-gardening dashboards and workflows.                                                                        |
| `lib/services/`                    | Shared AI, Firebase, maps, weather, translation, speech, security, and other services.                          |
| `lib/l10n/`                        | ARB translation resources and generated localization code.                                                      |
| `assets/`                          | Images, data, and on-device model assets.                                                                       |
| `functions/`                       | TypeScript Firebase Functions project.                                                                          |
| `dataconnect/`                     | Firebase Data Connect schema, seed/example resources, and project configuration.                                |
| `firebase/`                        | Firestore and Storage rules.                                                                                    |
| `test/`                            | Flutter unit and widget tests.                                                                                  |

## Setup and Development

Prerequisites: Flutter/Dart compatible with the constraints in `pubspec.yaml`; platform-specific SDKs for the target device; and Firebase project configuration for cloud-backed features.

```bash
flutter pub get
flutter run
```

Useful checks:

```bash
flutter analyze
flutter test
```

The repository includes `build.sh` for web, APK, and Android App Bundle builds:

```bash
./build.sh web
./build.sh apk
./build.sh appbundle
```

`build_secure.sh` provides release build options for APK, App Bundle, and iOS, including Dart obfuscation and split debug information. Preserve the generated symbol files for crash diagnosis.

For Functions, use Node.js 24 as declared by the package configuration:

```bash
cd functions
npm install
npm run build
```

## Configuration and Runtime Requirements

- FlutterFire configuration is represented by `lib/firebase_options.dart`; native Firebase configuration files are referenced by `firebase.json`.
- Configure required API credentials and build-time values locally. Do not commit private credentials. The build script can pass `APP_CHECK_RECAPTCHA_KEY` as a Dart define for web builds.
- Enable the required Firebase Authentication providers and configure Firestore/Storage rules for the application's data model before using cloud features.
- Configure platform permissions and service keys for camera, microphone, location, notifications, maps, and any external AI, translation, weather, or media providers.
- On-device model inference depends on the bundled model and supported platform implementation; web and native implementations may differ.
- Some screens can render without remote data, but live data, authentication, and provider-backed responses require a reachable and correctly configured backend.

## Backend Status

The repository contains Firestore and Storage rules, a Data Connect project, and a Firebase Functions TypeScript project. At the time this document was prepared, `functions/src/index.ts` contains global Functions configuration and a commented example handler, rather than deployed application-specific HTTP/callable functions. Do not assume a production Functions API exists based only on the presence of the Functions folder or Genkit dependencies.

## Verification Notes

This document is based on the source tree, route registrations, package configuration, and available tests. A screen or service being present in the repository does not by itself prove that every external integration is configured, deployed, or working on every platform. Run the analyzer and relevant tests, then verify cloud/device integrations using the target Firebase project and devices before release.
