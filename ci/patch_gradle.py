#!/usr/bin/env python3
"""Patch the generated Android gradle build file to sign release builds
with android/key.properties (written by ci/apply-signing.sh).

Flutter 3.29+ generates android/app/build.gradle.kts (Kotlin DSL); older
versions generated android/app/build.gradle (Groovy). Both are handled.
Auto-detects which file exists and fails loudly if neither does.
"""
import os
import re
import sys

APP = os.path.join('android', 'app')
KTS = os.path.join(APP, 'build.gradle.kts')
GROOVY = os.path.join(APP, 'build.gradle')

KTS_LOADER = (
    'val keystoreProperties = Properties()\n'
    'val keystorePropertiesFile = rootProject.file("key.properties")\n'
    'if (keystorePropertiesFile.exists()) {\n'
    '    keystoreProperties.load(FileInputStream(keystorePropertiesFile))\n'
    '}\n'
    '\n'
)

KTS_SIGNING = (
    '    signingConfigs {\n'
    '        create("release") {\n'
    '            keyAlias = keystoreProperties["keyAlias"] as String?\n'
    '            keyPassword = keystoreProperties["keyPassword"] as String?\n'
    '            storeFile = keystoreProperties["storeFile"]?.let { file(it) }\n'
    '            storePassword = keystoreProperties["storePassword"] as String?\n'
    '        }\n'
    '    }\n'
    '\n'
)

KTS_SIGNING_LINE = (
    'signingConfig = if (keystorePropertiesFile.exists()) '
    'signingConfigs.getByName("release") else signingConfigs.getByName("debug")'
)


def patch_kts(path):
    src = open(path).read()
    if 'keystoreProperties' in src:
        print('KTS already patched, skipping')
        return
    lines = src.splitlines(True)
    out = []
    if 'import java.util.Properties' not in src:
        out.append('import java.util.Properties\n')
        out.append('import java.io.FileInputStream\n')
        out.append('\n')
    inserted_loader = False
    inserted_sign = False
    for line in lines:
        if not inserted_loader and re.match(r'^android\s*\{', line):
            out.append(KTS_LOADER)
            inserted_loader = True
        if inserted_loader and not inserted_sign and re.match(r'^\s*buildTypes\s*\{', line):
            out.append(KTS_SIGNING)
            inserted_sign = True
        out.append(line)
    if not inserted_loader or not inserted_sign:
        sys.exit('KTS patch failed: anchors "android {" / "buildTypes {" not found')
    text = ''.join(out)
    if 'signingConfig = signingConfigs.getByName("debug")' in text:
        text = text.replace(
            'signingConfig = signingConfigs.getByName("debug")', KTS_SIGNING_LINE)
    elif re.search(r'buildTypes\s*\{\s*\n\s*release\s*\{\n', text):
        text = re.sub(
            r'(buildTypes\s*\{\s*\n\s*release\s*\{\n)',
            '\\1        ' + KTS_SIGNING_LINE + '\n',
            text, count=1)
    else:
        sys.exit('KTS patch failed: release buildType anchor not found')
    open(path, 'w').write(text)
    print('Patched KTS OK:', path)


def patch_groovy(path):
    src = open(path).read()
    if 'keystoreProperties' in src:
        print('Groovy already patched, skipping')
        return
    lines = src.splitlines(True)
    out = []
    inserted_loader = False
    inserted_sign = False
    for line in lines:
        if not inserted_loader and 'def localProperties' in line:
            out.append('def keystoreProperties = new Properties()\n')
            out.append('def keystorePropertiesFile = rootProject.file("key.properties")\n')
            out.append('if (keystorePropertiesFile.exists()) {\n')
            out.append('    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))\n')
            out.append('}\n')
            out.append('\n')
            inserted_loader = True
        if inserted_loader and not inserted_sign and re.match(r'^\s*buildTypes\s*\{', line):
            ind = re.match(r'^(\s*)', line).group(1)
            out.append(ind + 'signingConfigs {\n')
            out.append(ind + '    release {\n')
            out.append(ind + "        keyAlias keystoreProperties['keyAlias']\n")
            out.append(ind + "        keyPassword keystoreProperties['keyPassword']\n")
            out.append(ind + "        storeFile file(keystoreProperties['storeFile'])\n")
            out.append(ind + "        storePassword keystoreProperties['storePassword']\n")
            out.append(ind + '    }\n')
            out.append(ind + '}\n')
            out.append('\n')
            inserted_sign = True
        out.append(line)
    if not inserted_loader or not inserted_sign:
        sys.exit('Groovy patch failed: anchors "def localProperties" / "buildTypes {" not found')
    text = ''.join(out)
    if 'signingConfig signingConfigs.debug' in text:
        text = text.replace(
            'signingConfig signingConfigs.debug', 'signingConfig signingConfigs.release')
    elif re.search(r'buildTypes\s*\{\s*\n(\s*)release\s*\{\n', text):
        m = re.search(r'buildTypes\s*\{\s*\n(\s*)release\s*\{\n', text)
        text = re.sub(
            r'(buildTypes\s*\{\s*\n\s*release\s*\{\n)',
            '\\1' + m.group(1) + '    signingConfig signingConfigs.release\n',
            text, count=1)
    else:
        sys.exit('Groovy patch failed: release buildType anchor not found')
    open(path, 'w').write(text)
    print('Patched Groovy OK:', path)


def main():
    if os.path.exists(KTS):
        patch_kts(KTS)
    elif os.path.exists(GROOVY):
        patch_groovy(GROOVY)
    else:
        sys.exit('No android/app/build.gradle(.kts) found — android platform missing?')
    target = KTS if os.path.exists(KTS) else GROOVY
    for i, line in enumerate(open(target).read().splitlines()):
        if re.search(r'keystoreProperties|signingConfig', line):
            print(f'{i + 1}: {line}')


if __name__ == '__main__':
    main()
