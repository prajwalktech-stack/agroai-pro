<div align="center">

<img src="assets/images/logo.jpg" alt="AgroAI Pro logo" width="220">

# AgroAI Pro

**AI-powered farming, agricultural research, and home-gardening platform**

AgroAI Pro combines crop intelligence, plant disease detection, voice assistance, weather, field management, marketplace tools, AI chat, and role-specific dashboards for **farmers, students/researchers, and home gardeners**.

[![Flutter](https://img.shields.io/badge/Flutter-Cross%20Platform-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Authentication%20%26%20Data-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![Google Cloud](https://img.shields.io/badge/Google%20Cloud-APIs%20%26%20Infrastructure-4285F4?logo=googlecloud&logoColor=white)](https://cloud.google.com)
[![Dart](https://img.shields.io/badge/Dart-3.9.2-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Platform](https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20Web%20%7C%20Desktop-2E7D32)](#-supported-platforms)

[Features](#-feature-gallery) · [Role Experiences](#-role-experiences) · [Architecture](#-architecture) · [Quick Start](#-quick-start) · [Setup Guide](SETUP.md)

</div>

---

## 🌱 About

**AgroAI Pro** is a cross-platform Flutter application powered by Firebase and Google Cloud. It brings farming decisions, plant and crop intelligence, marketplace tools, research resources, AI assistance, and home-gardening workflows into one role-based experience.

The app supports three distinct audiences:

- **Farmer:** Field operations, crop health, weather, marketplace, advisory, finance, and AI assistance.
- **Student / Researcher:** Learning resources, plant knowledge, community, research tools, and agricultural education.
- **Home Gardener:** Garden planning, plant tracking, watering, reminders, community, and plant care.

## ✨ Feature Gallery

| Area | Feature                     | Visual capability                                                                              |
| :--- | :-------------------------- | :--------------------------------------------------------------------------------------------- |
| 🤖   | **AgroAI chatbot**          | Conversational agriculture support, suggested prompts, voice input, image upload, chat history |
| 🌿   | **Plant disease diagnosis** | Camera/gallery analysis, diagnosis results, medicine guidance, history                         |
| 🧠   | **AI crop insights**        | Crop recommendations, cultivar guidance, actionable advisory cards                             |
| ☁️   | **Weather intelligence**    | Forecasts, location-aware conditions, agricultural planning support                            |
| 🧪   | **Soil health**             | Soil information, health guidance, fertilizer and nutrient recommendations                     |
| 🗺️   | **Field management**        | Field creation, mapping, area tracking, location and spray advice                              |
| 🐛   | **Pest forecasting**        | Pest and disease alerts, scouting guides, regional risk information                            |
| 🌾   | **Crop advisory**           | Cultivation guidance, crop detail views, category-based recommendations                        |
| 🧮   | **Calculators**             | Fertilizer, crop, and field planning calculations                                              |
| 🛒   | **Marketplace**             | Product discovery, store search, orders, wishlist, map and route support                       |
| 💰   | **Finance & insurance**     | Agricultural finance, insurance, schemes, and resource discovery                               |
| 🏛️   | **Government schemes**      | Searchable public-resource and scheme information                                              |
| 👥   | **Communities**             | Farmer and gardener discussions, posts, questions, and shared knowledge                        |
| 🎓   | **Learning**                | Knowledge hubs, educational videos, internships, scholarships, and research resources          |
| 🪴   | **Home gardening**          | My Garden, watering, reminders, journal, harvest tracking, recipes, shopping and integrations  |
| 🌐   | **Five languages**          | English, Hindi, Kannada, Telugu, and Tamil                                                     |
| 🔐   | **Account and privacy**     | Firebase/Google authentication, role profiles, secure storage, privacy center, sign-out        |

## 👤 Role Experiences

### Farmer

- Voice-enabled dashboard
- Plant Doctor and diagnosis history
- Crop recommendations and advisory
- Field mapping and growth tracking
- Soil, weather, pests, and smart notifications
- Marketplace, store map, finance, and government schemes
- Community and AI chatbot

### Student / Researcher

- Student profile and dashboard
- Agricultural learning and knowledge hub
- Plant Doctor and plant knowledge
- Educational video library
- Scholarships and internship discovery
- Student community and research-oriented tools

### Home Gardener

- Gardening profile and setup wizard
- My Garden plant tracking
- Watering and smart reminders
- Garden journal and harvest tools
- Recipes and shopping assistant
- Plant Doctor and gardener community

## 🔐 Authentication

AgroAI Pro includes a shared, role-aware authentication flow:

- Google sign-in
- Mobile phone OTP
- Email sign-in
- Email registration
- Role-based account routing
- Local profile persistence
- Guest/demo access for each role

Guest access provides a route into the selected role experience without creating a Firebase account. Cloud-backed features may remain unavailable until a signed-in account is configured.

## 🧭 Navigation Overview

```mermaid
flowchart LR
    Start[Language Selection] --> Roles[Choose Role]
    Roles --> Auth[Shared Authentication]
    Auth --> Guest[Continue as Guest]
    Auth --> Account[Google / Phone / Email]

    Guest --> Farmer[Farmer Home]
    Guest --> Student[Student Home]
    Guest --> Gardener[Gardening Home]

    Account --> Profiles[Profile and Onboarding]
    Profiles --> Farmer
    Profiles --> Student
    Profiles --> Gardener

    Farmer --> Tools[AI, Field, Market, Weather]
    Student --> Learning[Knowledge, Videos, Community]
    Gardener --> Garden[My Garden, Journal, Care]
```

## 🏗️ Architecture

```mermaid
flowchart TD
    UI[Flutter Material UI] --> App[Role and Route Controllers]
    App --> Services[Shared Services]

    Services --> GCP[Google Cloud]
    GCP --> Gemini[Gemini / Vertex AI]
    GCP --> Maps[Google Maps Platform]
    GCP --> Speech[Cloud Speech-to-Text]
    GCP --> TTS[Cloud Text-to-Speech]
    GCP --> Translate[Cloud Translation]
    GCP --> YouTube[YouTube Data API]
    GCP --> SecretManager[Secret Manager]

    Services --> Firebase[Firebase Auth / Firestore / Storage / App Check]
    Firebase --> Functions[Firebase Functions / Genkit]
    Functions --> SecretManager

    Services --> AI[OpenAI / Qwen / Local ML]
    Services --> Weather[Weather Providers]
    Services --> OSM[OpenStreetMap / OSRM]
    Services --> Voice[Device Speech / Voice Services]
    Services --> Local[Preferences / Secure Storage]
    Firebase --> Rules[Firestore and Storage Rules]
```

### Google Cloud integrations

| Google Cloud capability  | AgroAI Pro usage                                                         |
| :----------------------- | :----------------------------------------------------------------------- |
| **Gemini / Vertex AI**   | Agricultural AI chat, advisory, diagnosis support, and Genkit flows      |
| **Google Maps Platform** | Maps, field location, nearby stores, geocoding, and routing              |
| **Cloud Text-to-Speech** | Natural voice responses and agricultural guidance                        |
| **Cloud Speech-to-Text** | Voice commands and chatbot voice input                                   |
| **Cloud Translation**    | Multi-language interface and translated agricultural content             |
| **YouTube Data API**     | Agricultural learning video discovery                                    |
| **Firebase App Check**   | Protection for supported Firebase and web application traffic            |
| **Firebase Functions**   | Server-side functions and Genkit integration                             |
| **Secret Manager**       | Privileged Firebase Functions credentials such as `GOOGLE_GENAI_API_KEY` |
| **Cloud Observability**  | Optional Firebase/Genkit telemetry and function diagnostics              |

### Important directories

| Path                               | Purpose                                                                           |
| :--------------------------------- | :-------------------------------------------------------------------------------- |
| `lib/main.dart`                    | Initialization, themes, locale setup, security setup, and route registration      |
| `lib/app/`                         | Authentication, role selection, root scaffolds, routes, onboarding, local storage |
| `lib/features/farmer/`             | Farmer tools, marketplace, field, AI, weather, community, and profile features    |
| `lib/features/student&researcher/` | Student and researcher dashboards, education, and community                       |
| `lib/features/home_gardening/`     | Garden planning, plant care, journal, shopping, and community                     |
| `lib/services/`                    | Firebase, AI, maps, weather, translation, voice, security, and persistence        |
| `assets/images/`                   | App logo, launcher, and onboarding images                                         |
| `assets/models/`                   | TensorFlow Lite plant-disease model assets                                        |
| `assets/data/`                     | Local marketplace and supporting data                                             |
| `functions/`                       | Firebase Functions and Genkit TypeScript project                                  |
| `dataconnect/`                     | Firebase Data Connect schema and examples                                         |
| `test/`                            | Unit and widget tests                                                             |

## 📱 Supported Platforms

| Platform | Status                                                                          |
| :------- | :------------------------------------------------------------------------------ |
| Android  | Supported target                                                                |
| iOS      | Supported target; Apple signing, entitlements, and permissions required         |
| Web      | Supported target; browser permissions and web credentials required              |
| macOS    | Supported desktop target; network and Keychain entitlements may require signing |
| Windows  | Project structure present                                                       |
| Linux    | Project structure present                                                       |

Actual feature availability depends on platform permissions and provider configuration. For example, speech recognition and secure storage behave differently on web, desktop, and mobile.

## ⚡ Quick Start

### Requirements

- Flutter SDK compatible with Dart `^3.9.2`
- Android Studio or Xcode for native targets
- Firebase project for authentication and cloud features
- Google Cloud project for Maps, Gemini, translation, speech, TTS, YouTube, and other enabled APIs
- API keys only for services you use

### Run locally

```bash
flutter pub get
flutter analyze
flutter run
```

Choose Android, iOS, Chrome, macOS, Windows, or Linux from the available devices.

### Run the macOS desktop app

```bash
flutter run -d macos
```

macOS deployment and signing are documented in [SETUP.md](SETUP.md).

### Run with environment configuration

```bash
cp .env.example .env
./build.sh run
```

The template contains non-secret client configuration names. Some API credentials should be restricted to the service and platform and must never be treated as secrets stored inside the Flutter binary.

## 🧪 Quality Checks

```bash
flutter analyze
flutter test
flutter test test/widget_test.dart
```

For the complete setup, build, Firebase, permission, and deployment workflow, see [SETUP.md](SETUP.md).

## 🔒 Security and Configuration

- Never commit real `.env` values or signing keys.
- Treat client API keys and `String.fromEnvironment` values as public runtime configuration.
- Keep privileged provider credentials in a trusted backend or Firebase Secret Manager.
- Enable Google Cloud APIs explicitly and restrict Google client keys by service and application platform.
- Configure Firebase App Check for supported environments.
- Add restricted API keys where providers support application and service restrictions.
- Configure `android/app/google-services.json`, iOS, macOS, and web Firebase options for the target project.
- Review Firestore and Storage rules before production release.

## 🧰 Useful Build Commands

```bash
# Web
./build.sh web

# Android APK
./build.sh apk

# Android App Bundle
./build.sh appbundle

# Obfuscated release APK
./build_secure.sh apk

# Obfuscated Android App Bundle
./build_secure.sh appbundle

# iOS release build
./build_secure.sh ios
```

## 📚 Documentation

- [Setup and Configuration Guide](SETUP.md)
- [Project Details](PROJECT_DETAILS.md)
- [.env.example](.env.example)
- [Firebase Documentation](firebase/README.md)
- [Google Cloud Console](https://console.cloud.google.com)
- [Google Cloud credentials](https://console.cloud.google.com/apis/credentials)
- [Functions package](functions/package.json)

---

<div align="center">

<img src="assets/images/app_icon.jpg" alt="AgroAI Pro app icon" width="96">

**AgroAI Pro — empowering farmers and growers with intelligence**

</div>
