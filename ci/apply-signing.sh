#!/usr/bin/env bash
# Robust signing setup for Android release builds
echo "=== PWD: $(pwd) ==="
echo "=== ls ci/ ==="
ls -la ci/ || echo "ci/ not found"
echo "=== ls android/app/ ==="
ls -la android/app/ || echo "android/app/ not found"

set -x
cp -v ci/upload-keystore.p12 android/app/upload-keystore.p12 || { echo "ERROR: cp keystore failed"; exit 1; }

cat > android/key.properties <<'KEYEOF'
storePassword=lamhah2026
keyPassword=lamhah2026
keyAlias=upload
storeFile=app/upload-keystore.p12
KEYEOF
echo "=== key.properties written ==="
cat android/key.properties

GRADLE="android/app/build.gradle"
echo "=== build.gradle exists? ==="
ls -la "$GRADLE"
echo "=== buildTypes/signing refs before patch ==="
grep -n "buildTypes\|signingConfig\|signingConfigs\|release {" "$GRADLE" || echo "(none yet)"

# Run the Python patcher — script dir is ci/ regardless of cwd
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
python3 "$SCRIPT_DIR/patch_gradle.py" "$GRADLE" || { echo "ERROR: python patch failed"; exit 1; }

echo "=== After patch ==="
grep -n "keystoreProperties\|signingConfigs\|signingConfig\|storeFile\|buildTypes" "$GRADLE" || true
echo "=== Keystore file ==="
ls -la android/app/upload-keystore.p12
