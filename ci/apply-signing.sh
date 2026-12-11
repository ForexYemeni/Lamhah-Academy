#!/usr/bin/env bash
# apply-signing.sh — installs permanent signing keystore and patches android/app/build.gradle
set -euo pipefail
echo "=== PWD ==="; pwd

# Copy keystore to android/app/
cp -v ci/upload-keystore.p12 android/app/upload-keystore.p12
cat > android/key.properties <<'EOF'
storePassword=lamhah2026
keyPassword=lamhah2026
keyAlias=upload
storeFile=app/upload-keystore.p12
EOF

GRADLE="android/app/build.gradle"
echo "=== Before patch (buildTypes block) ==="
grep -n "buildTypes\|signingConfig\|signingConfigs" "$GRADLE" || true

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

signing_block = (
    '    signingConfigs {\n'
    '        release {\n'
    "            keyAlias keystoreProperties['keyAlias']\n"
    "            keyPassword keystoreProperties['keyPassword']\n"
    "            storeFile file(keystoreProperties['storeFile'])\n"
    "            storePassword keystoreProperties['storePassword']\n"
    '        }\n'
    '    }\n'
)

# 1. Insert keystoreProperties loader before localProperties if not present
if 'keystoreProperties' not in src:
    src = src.replace('def localProperties', loader + 'def localProperties', 1)

# 2. Remove any stale signingConfigs block to avoid duplicate definitions
src = re.sub(
    r'[ \t]*signingConfigs\s*\{[^{}]*(\{[^{}]*\}[^{}]*)*\}\n?',
    '',
    src,
    count=1,
    flags=re.DOTALL,
)

# 3. Insert signingConfigs { release { ... } } right before buildTypes
src = re.sub(
    r'^([ \t]*buildTypes\s*\{)',
    signing_block + r'\1',
    src,
    count=1,
    flags=re.MULTILINE,
)

# 4. Make sure buildTypes.release uses signingConfigs.release
#    Find the release block and inject signingConfig if not already there
def inject_release_signing(m):
    block = m.group(0)
    # Remove any pre-existing signingConfig line inside this block
    block = re.sub(r'[ \t]*signingConfig[^\n]*\n', '', block)
    # Add signingConfigs.release right after the opening brace of release {
    block = block.replace('{', '{\n            signingConfig signingConfigs.release', 1)
    return block

src = re.sub(
    r'[ \t]*release\s*\{(?:[^{}]|\{[^{}]*\})*\}',
    inject_release_signing,
    src,
    count=1,
    flags=re.DOTALL,
)

open(p, 'w').write(src)
print("Patched OK")
PYEOF

echo ""
echo "=== After patch ==="
grep -n "keystoreProperties\|signingConfigs\|signingConfig\|storeFile" "$GRADLE" || true
echo ""
echo "=== key.properties ==="
cat android/key.properties
