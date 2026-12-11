#!/usr/bin/env python3
"""Patches android/app/build.gradle after `flutter create` to enable release signing."""
import re
from pathlib import Path

gradle = Path('android/app/build.gradle')
text = gradle.read_text()

# 1. Add keystoreProperties loading right after "plugins {" block or at top of android {}
load_block = '''
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}
'''

# Insert before "android {"
if 'keystoreProperties' not in text:
    text = text.replace('android {\n', load_block + '\nandroid {\n', 1)

# 2. Add signingConfigs block before buildTypes
signing_block = '''
    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
            storePassword keystoreProperties['storePassword']
        }
    }
'''

if 'signingConfigs' not in text:
    text = text.replace('    buildTypes {', signing_block + '\n    buildTypes {', 1)

# 3. Make release buildType use signingConfigs.release
text = re.sub(
    r'(buildTypes\s*\{\s*release\s*\{[^}]*?)',
    r'\1\n            signingConfig signingConfigs.release',
    text,
    count=1,
)

gradle.write_text(text)
print('Patched build.gradle for release signing')
