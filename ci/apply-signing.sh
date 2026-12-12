#!/usr/bin/env bash
echo "=== Signing setup starting ==="
echo "PWD=$(pwd)"
echo "Files in ci/:"
ls -la ci/
echo "Files in android/app/:"
ls -la android/app/

echo "=== Copying keystore ==="
cp -v ci/upload-keystore.p12 android/app/upload-keystore.p12

echo "=== Writing key.properties ==="
cat > android/key.properties <<'KEYEOF'
storePassword=lamhah2026
keyPassword=lamhah2026
keyAlias=upload
storeFile=app/upload-keystore.p12
KEYEOF
cat android/key.properties

echo "=== Running Python patch ==="
python3 ci/patch_gradle.py "android/app/build.gradle"
echo "=== Python patch exit: $? ==="

echo "=== Result ==="
grep -nE "keystoreProperties|signingConfigs|signingConfig|buildTypes|release" android/app/build.gradle | head -20
echo "=== Keystore file ==="
ls -la android/app/upload-keystore.p12
echo "=== DONE ==="
