# Releasing Utilz Hub to Google Play

## 1. Upload key

Play uses **Play App Signing**: Google holds the real app-signing key, and you sign each upload with your own *upload key*.

The v3.0.0 bundle was signed with an upload key that was generated for you (`upload-keystore.jks`, alias `upload`). Its passwords are stored next to it in `upload-keystore-credentials.txt`.

- **Back up both files** in a password manager or a private drive. Never commit them; `.gitignore` already blocks `*.jks` and `key.properties`.
- If the key is ever lost, Play Console → *Setup → App signing → Request upload key reset* lets you register a new one, so it isn't catastrophic.

To make your own key instead:

```bash
keytool -genkeypair -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 4096 \
        -validity 10000 -alias upload
```

## 2. Build locally (optional; CI already does this)

Create `android/key.properties` (git-ignored):

```properties
storePassword=…
keyPassword=…
keyAlias=upload
storeFile=/absolute/path/to/upload-keystore.jks
```

Then:

```bash
flutter build appbundle --release     # → build/app/outputs/bundle/release/app-release.aab
flutter build apk --release           # → sideloadable APK
```

**Signing a CI-built bundle:** CI builds an *unsigned* AAB (`UNSIGNED_RELEASE=1`). Sign it with the JDK:

```bash
jarsigner -keystore upload-keystore.jks -sigalg SHA256withRSA -digestalg SHA-256 \
          app-release-unsigned.aab upload
jarsigner -verify app-release-unsigned.aab
```

## 3. Bump the version for every upload

In `pubspec.yaml`, `version: 3.0.0+3` means versionName 3.0.0 and versionCode 3. **The number after `+` must increase with every upload.** Also update `lib/app/app_info.dart`; a test checks that the two match.

## 4. Play Console steps (first release)

1. **Create app** → name *Utilz Hub: Student Calculator*, App, Free, and accept the declarations.
2. **Store listing**: paste the text from `store/PLAY_STORE_LISTING.md`, then upload `store/icon-512.png`, `store/feature-graphic-1024x500.png` and the screenshots in `store/screenshots/phone/`.
3. **App content**: fill in every section using the answers in `store/PLAY_STORE_LISTING.md` (privacy policy, ads, data safety, content rating, target audience and so on).
4. **Testing → Closed testing** → create a track and upload `utilz-hub-3.0.0-play-upload.aab`. Accept Play App Signing when prompted.
   - *New personal developer accounts* (created after 13 Nov 2023) must keep **at least 12 testers opted in for 14 continuous days** before they can apply for production. Organisation accounts are exempt.
5. After the closed test, go to **Production → Create release**, upload the same or a newer AAB, add the release notes, and roll out.

## 5. Checks before each release

- [ ] CI is green: analyze, unit/widget tests, emulator integration test, release smoke and monkey tests (`ci-builds/emulator/RESULT.txt`)
- [ ] versionCode has been bumped
- [ ] `jarsigner -verify` passes on the AAB you upload
- [ ] Screenshots still match the UI
