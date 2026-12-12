#!/usr/bin/env python3
"""Patch android/app/build.gradle to add signing config for release builds."""
import re
import sys

p = sys.argv[1]
with open(p) as f:
    lines = f.readlines()

out_lines = []
added_loader = False
added_signing = False
in_android = False
in_buildtypes = False
android_depth = 0
bt_depth = 0

for i, line in enumerate(lines):
    # 1) Inject keystore loader before 'def localProperties'
    if not added_loader and 'def localProperties' in line:
        out_lines.append('def keystoreProperties = new Properties()\n')
        out_lines.append('def keystorePropertiesFile = rootProject.file("key.properties")\n')
        out_lines.append('if (keystorePropertiesFile.exists()) {\n')
        out_lines.append('    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))\n')
        out_lines.append('}\n')
        out_lines.append('\n')
        added_loader = True

    # 2) Track android { } depth
    if re.match(r'^\s*android\s*\{', line):
        in_android = True
        android_depth = line.count('{') - line.count('}')
    elif in_android:
        android_depth += line.count('{') - line.count('}')
        if android_depth <= 0:
            in_android = False

    # 3) Insert signingConfigs { release { ... } } before buildTypes {
    if in_android and not added_signing and re.match(r'^\s*buildTypes\s*\{', line):
        ind = re.match(r'^(\s*)', line).group(1)
        out_lines.append(ind + 'signingConfigs {\n')
        out_lines.append(ind + '    release {\n')
        out_lines.append(ind + "        keyAlias keystoreProperties['keyAlias']\n")
        out_lines.append(ind + "        keyPassword keystoreProperties['keyPassword']\n")
        out_lines.append(ind + "        storeFile file(keystoreProperties['storeFile'])\n")
        out_lines.append(ind + "        storePassword keystoreProperties['storePassword']\n")
        out_lines.append(ind + '    }\n')
        out_lines.append(ind + '}\n')
        out_lines.append('\n')
        added_signing = True

    # 4) Track buildTypes { } depth
    if in_android and re.match(r'^\s*buildTypes\s*\{', line):
        in_buildtypes = True
        bt_depth = line.count('{') - line.count('}')
    elif in_buildtypes:
        bt_depth += line.count('{') - line.count('}')
        if bt_depth <= 0:
            in_buildtypes = False

    # 5) When we see 'release {' inside buildTypes, inject signingConfig line
    if in_buildtypes and re.match(r'^\s+release\s*\{', line):
        rel_ind = re.match(r'^(\s*)', line).group(1)
        out_lines.append(line)
        # Check if signingConfig already present
        has = False
        ahead = 0
        for j in range(i+1, min(i+10, len(lines))):
            nxt = lines[j]
            ahead += nxt.count('{') - nxt.count('}')
            if 'signingConfig' in nxt:
                has = True
                break
            stripped = nxt.strip()
            if stripped and not stripped.startswith('//') and 'signingConfig' not in stripped:
                break
            if ahead < 0:
                break
        if not has:
            out_lines.append(rel_ind + '    signingConfig signingConfigs.release\n')
        continue

    out_lines.append(line)

with open(p, 'w') as f:
    f.writelines(out_lines)

print('Patched OK')
