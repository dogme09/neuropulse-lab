#!/usr/bin/env bash
set -euo pipefail

# Kuralgames — NeuroPulse Lab Google Play Store Release Helper
# Generates an RSA-2048 upload keystore and prints exact GitHub Secrets setup steps.

KEYSTORE_FILE="${1:-kuralgames-upload-keystore.jks}"
KEY_ALIAS="${2:-kuralgames}"

echo "=== NeuroPulse Lab (Kuralgames) — Play Store Keystore Generator ==="
if [ -f "$KEYSTORE_FILE" ]; then
  echo "Keystore already exists at: $KEYSTORE_FILE (not overwriting)."
else
  keytool -genkey -v \
    -keystore "$KEYSTORE_FILE" \
    -keyalg RSA -keysize 2048 -validity 10000 \
    -alias "$KEY_ALIAS"
fi

echo ""
echo "=== SHA-1 & SHA-256 Fingerprints (add to Firebase Console -> Android App) ==="
keytool -list -v -keystore "$KEYSTORE_FILE" -alias "$KEY_ALIAS" | grep -E "SHA1:|SHA256:" || true

echo ""
echo "=== Base64 for GitHub Secret KEYSTORE_BASE64 ==="
echo "Run: base64 -w 0 \"$KEYSTORE_FILE\""
echo ""
echo "=== Required GitHub Repository Secrets for Signed Production Play Store AAB ==="
echo "  1. KEYSTORE_BASE64         (base64 output of $KEYSTORE_FILE)"
echo "  2. KEYSTORE_PASSWORD       (keystore password)"
echo "  3. KEY_PASSWORD            (key password)"
echo "  4. KEY_ALIAS               ($KEY_ALIAS)"
echo "  5. ADMOB_APP_ID            (ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY)"
echo "  6. ADMOB_BANNER_ID         (ca-app-pub-XXXXXXXXXXXXXXXX/1111111111)"
echo "  7. ADMOB_INTERSTITIAL_ID   (ca-app-pub-XXXXXXXXXXXXXXXX/2222222222)"
echo "  8. ADMOB_REWARDED_ID       (ca-app-pub-XXXXXXXXXXXXXXXX/3333333333)"
echo ""
echo "Once added in GitHub -> Settings -> Secrets and variables -> Actions,"
echo "trigger 'Build Android Play Store AAB & APK' to download your signed production .aab!"
