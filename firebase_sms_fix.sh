#!/bin/bash

echo "=========================================="
echo "🔥 AGROAI PRO - FIREBASE SMS AUTH FIXER 🔥"
echo "=========================================="

# 1. Get SHA-256 Fingerprint
echo ""
echo "1️⃣  GETTING SHA-256 FINGERPRINT (REQUIRED FOR SMS)..."
echo "------------------------------------------"
# Try standard debug keystore location
SHA_OUTPUT=$(keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android 2>/dev/null)

if [ -z "$SHA_OUTPUT" ]; then
    echo "❌ Error: Could not find debug.keystore. Ensure Android Studio is installed."
else
    SHA256=$(echo "$SHA_OUTPUT" | grep "SHA256:")
    echo "✅ FOUND SHA-256:"
    echo "$SHA256"
    echo ""
    echo "⚠️  ACTION REQUIRED:"
    echo "   1. Copy the SHA256 code above (e.g., 5E:8F:AA:...)"
    echo "   2. Go to Firebase Console: https://console.firebase.google.com/"
    echo "   3. Project Settings > Your Apps (Android) > Add Fingerprint"
    echo "   4. Paste the code and click Save."
fi

# 2. Check google-services.json
echo ""
echo "2️⃣  CHECKING CONFIGURATION FILE..."
echo "------------------------------------------"
if [ -f "android/app/google-services.json" ]; then
    echo "✅ android/app/google-services.json exists."
else
    echo "❌ MISSING: android/app/google-services.json"
    echo "   ACTION: Download updated file from Firebase Console and place in android/app/"
fi

echo ""
echo "=========================================="
echo "✅ NEXT STEP: Run this command to sync Firebase:"
echo "   flutterfire configure --project=agroai-pro-89475"
echo "=========================================="