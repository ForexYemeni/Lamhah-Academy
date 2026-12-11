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
echo "=== Before patch (buildTypes/signing lines) ==="
grep -n "buildTypes\|signingConfig\|signingConfigs" "$GRADLE" || true

python3 - "$GRADLE" <<'PYEOF'
import sys, re
p = sys.argv[1]
with open(p) as f:
    lines = f.readlines()

out = []
loader_added = False
signing_added = False
i = 0
while i < len(lines):
    line = lines[i]

    # Insert keystoreProperties loader before def localProperties
    if not loader_added and 'def localProperties' in line:
        out.append('def keystoreProperties = new Properties()\n')
        out.append('def keystorePropertiesFile = rootProject.file("key.properties")\n')
        out.append('if (keystorePropertiesFile.exists()) {\n')
        out.append('    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))\n')
        out.append('}\n')
        out.append('\n')
        loader_added = True

    # Insert signingConfigs block right before buildTypes line
    if not signing_added and re.match(r'^\s*buildTypes\s*\{', line):
        indent_match = re.match(r'^(\s*)', line)
        indent = indent_match.group(1) if indent_match else '    '
        out.append(indent + 'signingConfigs {\n')
        out.append(indent + '    release {\n')
        out.append(indent + "        keyAlias keystoreProperties['keyAlias']\n")
        out.append(indent + "        keyPassword keystoreProperties['keyPassword']\n")
        out.append(indent + "        storeFile file(keystoreProperties['storeFile'])\n")
        out.append(indent + "        storePassword keystoreProperties['storePassword']\n")
        out.append(indent + '    }\n')
        out.append(indent + '}\n')
        out.append('\n')
        signing_added = True

    # Detect "release {" line and inject signingConfig inside
    if re.match(r'^\s+release\s*\{', line):
        indent_match = re.match(r'^(\s*)', line)
        rel_indent = indent_match.group(1) if indent_match else '        '
        out.append(line)
        # Check next non-empty lines for existing signingConfig
        j = i + 1
        already = False
        while j < len(lines):
            nxt = lines[j]
            if nxt.strip() == '}':
                break
            if 'signingConfig' in nxt:
                already = True
                break
            if nxt.strip() != '':
                break
            j += 1
        if not already:
            out.append(rel_indent + '    signingConfig signingConfigs.release\n')
        i += 1
        continue

    out.append(line)
    i += 1

with open(p, 'w') as f:
    f.writelines(out)
print("Patched OK")
PYEOF

echo ""
echo "=== After patch ==="
grep -n "keystoreProperties\|signingConfigs\|signingConfig\|storeFile" "$GRADLE" || true
echo ""
echo "=== key.properties ==="
cat android/key.properties
echo ""
echo "=== Verify files ==="
ls -la android/app/upload-keystore.p12 android/key.properties
