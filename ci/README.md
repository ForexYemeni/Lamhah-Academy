# CI helpers

## Android signing (secrets-based — the keystore is NOT in the repository anymore)

The keystore and its passwords were previously committed to this public
repository, which means they are **permanently compromised**. They have been
removed from the working tree, and a brand-new keystore must be generated and
distributed through GitHub Actions secrets.

### One-time setup (owner)

1. Generate a NEW keystore:

   ```bash
   keytool -genkeypair -v \
     -keystore upload-keystore.p12 -storetype PKCS12 \
     -alias upload -keyalg RSA -keysize 2048 -validity 10000
   ```

2. Base64-encode it:

   ```bash
   base64 -w0 upload-keystore.p12 > keystore.b64
   ```

3. In GitHub: **Settings → Secrets and actions → Actions → New repository
   secret**, add:

   | Secret name | Value |
   | --- | --- |
   | `ANDROID_KEYSTORE_BASE64` | contents of `keystore.b64` |
   | `ANDROID_KEYSTORE_PASSWORD` | the keystore password you chose |
   | `ANDROID_KEY_ALIAS` | `upload` |
   | `ANDROID_KEY_PASSWORD` | the key password you chose |

4. Note: APK updates signed with the new key will not install on top of
   builds signed with the old (compromised) key — users must uninstall and
   reinstall once. After this one-time switch, updates stay consistent again.

### How it works

`.github/workflows/build-apk.yml` passes the secrets to `ci/apply-signing.sh`,
which decodes the keystore into `android/app/upload-keystore.p12`, writes
`android/key.properties`, and patches the Gradle signing config via
`ci/patch_gradle.py`. If any secret is missing, the build fails fast with a
clear error message instead of silently producing an unsigned/untrusted APK.
