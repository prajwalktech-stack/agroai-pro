#!/bin/bash

# AgroAI Pro - Build Script with Environment Variables
# This script builds the app with proper environment configuration

set -e  # Exit on error

echo "🚀 AgroAI Pro Build Script"
echo "=========================="
echo ""

# Values accepted by the Flutter app through String.fromEnvironment.
DART_DEFINE_KEYS=(
    APP_CHECK_RECAPTCHA_KEY
    AGMARKNET_RESOURCE_ID
    AGROMONITORING_API_KEY
    AZURE_TRANSLATOR_KEY
    AZURE_TRANSLATOR_REGION
    DATA_GOV_IN_API_KEY
    DETECTION_API_BASE_URL
    DETECTION_API_KEY
    FAO_FPMA_BASE_URL
    FAO_SOIL_TOKEN
    FAST2SMS_API_KEY
    FX_USD_INR
    GENAI_API_KEY
    GOOGLE_MAPS_API_KEY
    GOOGLE_STT_API_KEY
    GOOGLE_TRANSLATE_API_KEY
    GOOGLE_TTS_API_KEY
    MAP_DATA_SOURCE
    MAP_PROVIDER
    MSG91_API_KEY
    MSG91_TEMPLATE_ID
    OPENAI_API_KEY
    OPENLANDMAP_TOKEN
    OPENWEATHER_API_KEY
    OSM_TILE_URL
    OSRM_BASE_URL
    OVERPASS_API_URL
    PLANT_ID_API_BASE_URL
    PLANT_ID_API_KEY
    QWEN_API_BASE_URL
    QWEN_API_KEY
    QWEN_MODEL
    SENTINEL_HUB_TOKEN
    SPOONACULAR_API_KEY
    TWILIO_ACCOUNT_SID
    TWILIO_AUTH_TOKEN
    TWILIO_PHONE_NUMBER
    WEATHERAPI_API_KEY
    WEATHER_PROVIDER
    YOUTUBE_API_KEY
)
LEGACY_ENV_KEYS=(GEMINI_API_KEY GOOGLE_CLOUD_TTS_API_KEY)
DART_DEFINE_ARGS=()

# Parse simple KEY=value entries without evaluating the file as shell code.
if [ -f ".env" ]; then
    echo "✅ Loading environment variables from .env"
    while IFS= read -r line || [ -n "$line" ]; do
        [[ "$line" =~ ^[[:space:]]*# || "$line" =~ ^[[:space:]]*$ ]] && continue
        if [[ "$line" =~ ^[[:space:]]*([A-Za-z_][A-Za-z0-9_]*)=(.*)$ ]]; then
            key="${BASH_REMATCH[1]}"
            value="${BASH_REMATCH[2]}"
            if [[ "$value" == \"*\" && ${#value} -ge 2 ]]; then
                value="${value:1:-1}"
            elif [[ "$value" == \'*\' && ${#value} -ge 2 ]]; then
                value="${value:1:-1}"
            fi
            case " ${DART_DEFINE_KEYS[*]} ${LEGACY_ENV_KEYS[*]} " in
                *" $key "*) printf -v "$key" '%s' "$value"; export "$key" ;;
                *) echo "⚠️  Ignoring unsupported .env key: $key" ;;
            esac
        else
            echo "⚠️  Ignoring malformed .env entry"
        fi
    done < ".env"
else
    echo "⚠️  .env file not found. Using defaults."
fi

# Keep older local .env files working while favoring current app define names.
if [ -z "${GENAI_API_KEY:-}" ]; then
    GENAI_API_KEY="${GEMINI_API_KEY:-}"
fi
if [ -z "${GOOGLE_TTS_API_KEY:-}" ]; then
    GOOGLE_TTS_API_KEY="${GOOGLE_CLOUD_TTS_API_KEY:-}"
fi

for key in "${DART_DEFINE_KEYS[@]}"; do
    value="${!key:-}"
    if [ -n "$value" ]; then
        DART_DEFINE_ARGS+=("--dart-define=$key=$value")
    fi
done

# Function to build for web
build_web() {
    echo ""
    echo "🌐 Building for Web..."
    
    flutter build web "${DART_DEFINE_ARGS[@]}"
    
    echo "✅ Web build complete: build/web/"
}

# Function to run on web
run_web() {
    echo ""
    echo "🌐 Running on Web..."
    
    flutter run -d chrome --web-renderer html "${DART_DEFINE_ARGS[@]}"
}

# Function to build APK
build_apk() {
    echo ""
    echo "📱 Building APK..."
    
    flutter clean
    flutter pub get
    
    flutter build apk --release "${DART_DEFINE_ARGS[@]}"
    
    echo "✅ APK build complete: build/app/outputs/flutter-apk/app-release.apk"
}

# Function to build App Bundle
build_appbundle() {
    echo ""
    echo "📦 Building App Bundle..."
    
    flutter clean
    flutter pub get
    
    flutter build appbundle --release "${DART_DEFINE_ARGS[@]}"
    
    echo "✅ App Bundle complete: build/app/outputs/bundle/release/app-release.aab"
}

# Main menu
case "$1" in
    web)
        build_web
        ;;
    run)
        run_web
        ;;
    apk)
        build_apk
        ;;
    appbundle|aab)
        build_appbundle
        ;;
    *)
        echo "Usage: $0 {web|run|apk|appbundle}"
        echo ""
        echo "Commands:"
        echo "  web        - Build for web deployment"
        echo "  run        - Run on Chrome with environment variables"
        echo "  apk        - Build Android APK"
        echo "  appbundle  - Build Android App Bundle (for Play Store)"
        echo ""
        echo "Example:"
        echo "  ./build.sh run         # Run on web"
        echo "  ./build.sh apk         # Build APK"
        exit 1
        ;;
esac

echo ""
echo "✅ Done!"
