#!/usr/bin/env bash
set -euo pipefail

# Android signing from GitHub Secrets (the keystore is NO LONGER committed).
#
# Required repository secrets (Settings -> Secrets and actions -> Actions):
#   ANDROID_KEYSTORE_BASE64   : base64 of the NEW .p12 keystore
#                               (generate: base64 -w0 upload-keystore.p12)
#   ANDROID_KEYSTORE_PASSWORD : keystore password
#   ANDROID_KEY_ALIAS         : key alias (e.g. upload)
#   ANDROID_KEY_PASSWORD      : key password
#
# IMPORTANT: the previously committed keystore + passwords are COMPROMISED
# (they were public in this repository's history). A brand-new keystore MUST
# be generated and provided via the secrets above. Users will need to
# uninstall + reinstall the app once when the signing key changes.

echo "=== Signing setup (secrets-based) ==="

if [ -z "${ANDROID_KEYSTORE_BASE64:-}" ]; then
  echo "::error::Missing secret ANDROID_KEYSTORE_BASE64 (Settings > Secrets and actions > Actions). See ci/README.md."
  exit 1
fi
if [ -z "${ANDROID_KEYSTORE_PASSWORD:-}" ] || [ -z "${ANDROID_KEY_ALIAS:-}" ] || [ -z "${ANDROID_KEY_PASSWORD:-}" ]; then
  echo "::error::Missing ANDROID_KEYSTORE_PASSWORD / ANDROID_KEY_ALIAS / ANDROID_KEY_PASSWORD secrets. See ci/README.md."
  exit 1
fi

mkdir -p android/app
echo "$ANDROID_KEYSTORE_BASE64" | base64 -d > android/app/upload-keystore.p12
ls -la android/app/upload-keystore.p12

cat > android/key.properties <<KEYEOF
storePassword=${ANDROID_KEYSTORE_PASSWORD}
keyPassword=${ANDROID_KEY_PASSWORD}
keyAlias=${ANDROID_KEY_ALIAS}
storeFile=app/upload-keystore.p12
KEYEOF
echo "=== key.properties written (alias: ${ANDROID_KEY_ALIAS}) ==="

python3 ci/patch_gradle.py "android/app/build.gradle"
echo "=== Gradle signing config patched ==="
grep -nE "keystoreProperties|signingConfigs|signingConfig|buildTypes|release" android/app/build.gradle | head -20
echo "=== DONE ==="
