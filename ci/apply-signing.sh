#!/usr/bin/env bash
set -euo pipefail
#
# apply-signing.sh
# Patches android/app/build.gradle after `flutter create` to add release signing config.
# Must be run from repo root (where android/ lives after flutter create).
#

GRADLE="android/app/build.gradle"

if [ ! -f "$GRADLE" ]; then
  echo "ERROR: $GRADLE not found. Run 'flutter create --platforms=android .' first."
  exit 1
fi

# Copy keystore and key.properties into place
cp ci/upload-keystore.p12 android/app/upload-keystore.p12
cp ci/key.properties android/key.properties

# If keystoreProperties block already exists, skip patching
if grep -q 'keystoreProperties' "$GRADLE"; then
  echo "Signing config already applied, skipping."
  exit 0
fi

# Write a new build.gradle by replacing lines around the key sections
python3 - "$GRADLE" <<'PYEOF'
import sys, re
path = sys.argv[1]
text = open(path).read()

loader = """
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}
"""

signing = """    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
            storePassword keystoreProperties['storePassword']
        }
    }
"""

# Insert loader before "android {"
text = text.replace("android {\n", loader + "\nandroid {\n", 1)

# Insert signingConfigs block before buildTypes
text = text.replace("    buildTypes {", signing + "\n    buildTypes {", 1)

# Add signingConfig to release buildType (inside buildTypes { release { ... } })
# Insert after the first "release {" inside buildTypes
def insert_release_signing(m):
    return m.group(0) + "\n            signingConfig signingConfigs.release"
text = re.sub(r"(buildTypes\s*\{[^}]*?release\s*\{)", insert_release_signing, text, count=1, flags=re.DOTALL)

open(path, 'w').write(text)
print("Patched build.gradle successfully")
PYEOF

echo "--- key.properties ---"
cat android/key.properties
echo ""
echo "--- signing block in build.gradle ---"
grep -A 8 "signingConfigs" "$GRADLE"
