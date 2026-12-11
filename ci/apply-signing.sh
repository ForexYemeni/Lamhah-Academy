#!/usr/bin/env bash
# apply-signing.sh — installs permanent signing keystore and patches android/app/build.gradle
set -x
echo "=== PWD ==="; pwd
echo "=== Files in android/app ==="; ls -la android/app/ 2>&1 | head -20

# Copy keystore and key.properties
cp -v ci/upload-keystore.p12 android/app/upload-keystore.p12 || echo "WARN: keystore copy failed"
cp -v ci/key.properties android/key.properties || echo "WARN: key.properties copy failed"

GRADLE="android/app/build.gradle"
echo "=== Original build.gradle (first 50 lines) ==="
head -50 "$GRADLE"

python3 - "$GRADLE" <<'PYEOF'
import sys, re
p = sys.argv[1]
src = open(p).read()

loader = (
    'def keystoreProperties = new Properties()\n'
    'def keystorePropertiesFile = rootProject.file("key.properties")\n'
    'if (keystorePropertiesFile.exists()) {\n'
    '    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))\n'
    '}\n\n'
)

signing = (
    '    signingConfigs {\n'
    '        release {\n'
    "            keyAlias keystoreProperties['keyAlias']\n"
    "            keyPassword keystoreProperties['keyPassword']\n"
    "            storeFile file(keystoreProperties['storeFile'])\n"
    "            storePassword keystoreProperties['storePassword']\n"
    '        }\n'
    '    }\n\n'
)

# Insert loader right before "def localProperties"
if 'keystoreProperties' not in src:
    src = src.replace('def localProperties', loader + 'def localProperties', 1)

# Insert signingConfigs before the line that starts with "buildTypes" at android block indentation
# In Flutter templates it's "    buildTypes {"
if 'signingConfigs' not in src:
    # Find any line that is exactly "    buildTypes {" or "buildTypes {" and insert before it
    src = re.sub(r'^(\s*)buildTypes\s*\{', lambda m: signing + m.group(1) + 'buildTypes {', src, count=1, flags=re.MULTILINE)

# Replace any signingConfigs.debug with signingConfigs.release (Flutter's default)
src = src.replace('signingConfigs.debug', 'signingConfigs.release')

open(p, 'w').write(src)
print("Patched OK")
PYEOF

echo ""
echo "=== After patch ==="
grep -n "keystoreProperties\|signingConfigs\|signingConfig\|storeFile" "$GRADLE"
echo "=== Exit code: $? ==="
