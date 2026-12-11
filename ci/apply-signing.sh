#!/usr/bin/env bash
# apply-signing.sh — copies signing keystore and injects release signing into android/app/build.gradle
set -e
cd "$(dirname "$0")/.."  # ensure we're at repo root

echo "PWD=$(pwd)"
ls -la android/app/ 2>&1 | head -10 || echo "android/app not found"

# Copy keystore into place
cp -v ci/upload-keystore.p12 android/app/upload-keystore.p12
cp -v ci/key.properties android/key.properties

GRADLE=android/app/build.gradle
echo "=== Current build.gradle (head) ==="
head -30 "$GRADLE"
echo ""

# Check if already patched
if grep -q 'signingConfigs.release' "$GRADLE"; then
  echo "Already patched."
  exit 0
fi

# Use awk to insert blocks cleanly
awk '
/^android \{/ && !loaded {
  print "def keystoreProperties = new Properties()";
  print "def keystorePropertiesFile = rootProject.file(\"key.properties\")";
  print "if (keystorePropertiesFile.exists()) {";
  print "    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))";
  print "}";
  print "";
  loaded=1;
}
/^    buildTypes \{/ && !signed {
  print "    signingConfigs {";
  print "        release {";
  print "            keyAlias keystoreProperties[\047keyAlias\047]";
  print "            keyPassword keystoreProperties[\047keyPassword\047]";
  print "            storeFile keystoreProperties[\047storeFile\047] ? file(keystoreProperties[\047storeFile\047]) : null";
  print "            storePassword keystoreProperties[\047storePassword\047]";
  print "        }";
  print "    }";
  print "";
  signed=1;
}
{ print }
/^[[:space:]]+release[[:space:]]*\{/ && !releasepatched {
  print "            signingConfig signingConfigs.release";
  releasepatched=1;
}
' "$GRADLE" > "$GRADLE.tmp"
mv "$GRADLE.tmp" "$GRADLE"

echo "=== After patch ==="
grep -n "keystoreProperties\|signingConfigs\|signingConfig" "$GRADLE"
