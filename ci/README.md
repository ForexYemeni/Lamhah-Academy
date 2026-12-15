# CI helpers

## Android signing (secrets-based — the keystore is NOT in the repository anymore)

The keystore and its passwords were previously committed to this public
repository, which means they are **permanently compromised**. They have been
removed from the repository entirely. A brand-new keystore must be generated and
distributed through GitHub Actions secrets.

> **Note:** the old committed `ci/upload-keystore.p12` and `ci/key.properties`
> were permanently compromised (the password was publicly viewable). Their
> removal from the working tree is only half the fix — see **Rotation
> checklist** below.

### Rotation checklist (owner, required after past compromise)

1. Generate the NEW keystore (step 1 below) — never commit it.
2. Set the four secrets (step 3 below) and verify the next APK build passes.
3. Users who installed the old build must **uninstall and reinstall** once —
   the new key cannot update builds signed with the compromised key.
4. Revoke/clear anything that may have seen the old keystore (e.g. any
   third-party forks, local clones, CI caches).
5. Keep the old keystore out of backups and archives.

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
