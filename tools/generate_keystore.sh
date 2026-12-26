#!/usr/bin/env bash
# NeuroPulse Lab (Kuralgames) — Safe Google Play Upload Keystore Generator
# Run this script locally on your trusted machine. NEVER commit the generated .jks file!
set -euo pipefail

KEYSTORE_FILE="${1:-upload-keystore.jks}"
KEY_ALIAS="${2:-upload}"

if [ -f "$KEYSTORE_FILE" ]; then
  echo "Error: $KEYSTORE_FILE already exists. Move or back it up first so you never overwrite your Play upload key!" >&2
  exit 1
fi

echo "=== NeuroPulse Lab (com.kuralgames.neuropulselab) Upload Keystore Generator ==="
echo "Output keystore: $KEYSTORE_FILE (alias: $KEY_ALIAS)"
echo "Keep this file and its passwords in a secure offline backup / password manager."
echo

keytool -genkey -v \
  -keystore "$KEYSTORE_FILE" \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias "$KEY_ALIAS" \
  -dname "CN=Kuralgames, OU=NeuroPulse Lab, O=Kuralgames, L=Istanbul, ST=Istanbul, C=TR"

echo
echo "=== 1. Certificate Fingerprints (Add SHA-1 & SHA-256 to Firebase Console) ==="
keytool -list -v -keystore "$KEYSTORE_FILE" -alias "$KEY_ALIAS" | grep -E "SHA1:|SHA256:"

echo
echo "=== 2. Base64 value for GitHub Actions Secret: KEYSTORE_BASE64 ==="
if base64 --help 2>&1 | grep -q -- "-w"; then
  base64 -w 0 "$KEYSTORE_FILE"
  echo
else
  base64 -i "$KEYSTORE_FILE" | tr -d '\n'
  echo
fi

echo
echo "Done! Add KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_PASSWORD, and KEY_ALIAS to GitHub Repo Secrets."
