#!/usr/bin/env bash
set -euo pipefail
echo "=== PWD ==="; pwd

cp -v ci/upload-keystore.p12 android/app/upload-keystore.p12

cat > android/key.properties <<'KEYEOF'
storePassword=lamhah2026
keyPassword=lamhah2026
keyAlias=upload
storeFile=app/upload-keystore.p12
KEYEOF

GRADLE="android/app/build.gradle"
echo "=== Before patch ==="
grep -n "buildTypes\|signingConfig\|signingConfigs" "$GRADLE" || true

python3 ci/patch_gradle.py "$GRADLE"

echo "=== After patch ==="
grep -n "keystoreProperties\|signingConfigs\|signingConfig\|storeFile\|buildTypes" "$GRADLE" || true
echo ""
echo "=== key.properties ==="
cat android/key.properties
ls -la android/app/upload-keystore.p12 android/key.properties
