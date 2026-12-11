#!/usr/bin/env bash
# apply-signing.sh — installs permanent signing keystore and patches android/app/build.gradle
# Must be run from repo root after `flutter create --platforms=android .`
set -euo pipefail

GRADLE="android/app/build.gradle"
if [ ! -f "$GRADLE" ]; then
  echo "ERROR: $GRADLE not found. Run flutter create first."
  exit 1
fi

# 1. Copy keystore and key.properties
cp -v ci/upload-keystore.p12 android/app/upload-keystore.p12
cp -v ci/key.properties android/key.properties

echo "=== Original signingConfig references ==="
grep -n "signingConfig" "$GRADLE" || true
echo ""

# 2. Insert keystoreProperties loader before "def localProperties"
#    (Using awk for precise multi-line insert without quote hell)
awk '
/^def localProperties/ && !loader_done {
  print "def keystoreProperties = new Properties()"
  print "def keystorePropertiesFile = rootProject.file(\"key.properties\")"
  print "if (keystorePropertiesFile.exists()) {"
  print "    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))"
  print "}"
  print ""
  print $0
  loader_done=1
  next
}
/^    buildTypes \{/ && !signing_done {
  print "    signingConfigs {"
  print "        release {"
  print "            keyAlias keystoreProperties[\"keyAlias\"]"
  print "            keyPassword keystoreProperties[\"keyPassword\"]"
  print "            storeFile file(keystoreProperties[\"storeFile\"])"
  print "            storePassword keystoreProperties[\"storePassword\"]"
  print "        }"
  print "    }"
  print ""
  print $0
  signing_done=1
  next
}
{ print }
' "$GRADLE" > "$GRADLE.tmp"
mv "$GRADLE.tmp" "$GRADLE"

# 3. Replace Flutter default debug signing in release block with our release config
sed -i 's/signingConfigs\.debug/signingConfigs.release/g' "$GRADLE"

echo ""
echo "=== After patch: signing references ==="
grep -n "keystoreProperties\|signingConfigs\|signingConfig" "$GRADLE"
