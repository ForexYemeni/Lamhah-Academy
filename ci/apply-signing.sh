#!/usr/bin/env bash
set -euo pipefail

# Android signing from GitHub Secrets (the keystore is NO LONGER committed).
#
# Required repository secrets (Settings -> Secrets and actions -> Actions):
#   ANDROID_KEYSTORE_BASE64   : base64 of the .p12 keystore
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

: "${ANDROID_KEYSTORE_BASE64:?::error::Missing secret ANDROID_KEYSTORE_BASE64 (Settings > Secrets and actions > Actions). See ci/README.md.}"
: "${ANDROID_KEYSTORE_PASSWORD:?::error::Missing secret ANDROID_KEYSTORE_PASSWORD. See ci/README.md.}"
: "${ANDROID_KEY_ALIAS:?::error::Missing secret ANDROID_KEY_ALIAS. See ci/README.md.}"
: "${ANDROID_KEY_PASSWORD:?::error::Missing secret ANDROID_KEY_PASSWORD. See ci/README.md.}"

mkdir -p android/app
# tr makes decoding tolerant of newlines/spacing pasted into the secret
printf '%s' "$ANDROID_KEYSTORE_BASE64" | tr -d '\r\n ' | base64 -d > android/app/upload-keystore.p12
ls -la android/app/upload-keystore.p12

# Fail fast with a clear message if the secrets don't fit the keystore
keytool -list -alias "$ANDROID_KEY_ALIAS" -keystore android/app/upload-keystore.p12 \
  -storepass "$ANDROID_KEYSTORE_PASSWORD" > /dev/null 2>&1 \
  || { echo "::error::Keystore unusable: wrong ANDROID_KEYSTORE_PASSWORD or ANDROID_KEY_ALIAS. Re-check the 4 signing secrets. See ci/README.md."; exit 1; }
echo "=== Keystore verified (alias: ${ANDROID_KEY_ALIAS}) ==="

cat > android/key.properties <<KEYEOF
storePassword=${ANDROID_KEYSTORE_PASSWORD}
keyPassword=${ANDROID_KEY_PASSWORD}
keyAlias=${ANDROID_KEY_ALIAS}
storeFile=app/upload-keystore.p12
KEYEOF
echo "=== key.properties written (alias: ${ANDROID_KEY_ALIAS}) ==="

# patch_gradle.py auto-detects build.gradle.kts (Flutter 3.29+) or build.gradle
python3 ci/patch_gradle.py
f=android/app/build.gradle.kts
[ -f "$f" ] || f=android/app/build.gradle
echo "=== Gradle signing config patched (${f}) ==="
grep -nE "keystoreProperties|signingConfigs|signingConfig" "$f" | head -20
echo "=== DONE ==="
