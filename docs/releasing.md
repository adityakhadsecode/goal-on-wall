# Releasing

Android only installs an update when it is signed with the same key as the copy already on the phone. Lose the key, or build with another one, and everyone has to uninstall first, which deletes their calendars. So releases need one permanent key.

Commands below are for a terminal in the project folder. `keytool` comes with Java (Android Studio has a copy in `jbr/bin`). `apksigner` is in your Android SDK, under `build-tools/<version>`; on Windows it is `apksigner.bat`.

## Once: make the key

```bash
keytool -genkeypair -v -keystore android/release.jks -alias goalonwall -keyalg RSA -keysize 4096 -validity 10000
```

Then create `android/key.properties`. The path is relative to `android/`. Use forward slashes, on Windows too.

```properties
storeFile=release.jks
storePassword=your password
keyAlias=goalonwall
keyPassword=your password
```

Git ignores both files. **Back both up somewhere safe, away from this computer.** Nobody can recreate them.

With them in place, `flutter build apk --release` uses the permanent key. Without them it uses the computer's debug key and says so.

## Once: bring 1.11 along

Version 1.11 was signed with a debug key. A release can carry proof that the old key handed over to the new one, and then it installs over 1.11 with the calendars intact. This needs the debug key that signed 1.11, which is `.android/debug.keystore` in the home folder of the computer that built it. Check that it is the right one:

```bash
keytool -list -v -keystore path/to/debug.keystore -storepass android
```

The SHA-256 fingerprint must start with `5F:51:BB:16`. (Versions 1.7 to 1.10 used another key, starting `6D:32:1C:BA`. Anyone still on those has to uninstall first.)

Record the handover. The file it makes holds no secrets, so commit it:

```bash
apksigner rotate --out android/signing-lineage --old-signer --ks path/to/debug.keystore --new-signer --ks android/release.jks
```

The debug key's password is `android`.

## Every release

1. Raise the version in `pubspec.yaml`, including the number after the `+`.
2. Build:

   ```bash
   flutter build apk --release
   ```

3. For as long as someone may still have 1.11, sign the result with both keys:

   ```bash
   apksigner sign --ks path/to/debug.keystore --next-signer --ks android/release.jks --lineage android/signing-lineage --rotation-min-sdk-version 28 build/app/outputs/flutter-apk/app-release.apk
   ```

   Android 9 and later move to the new key for good. Android 7 and 8 cannot, and stay on the old one.

4. Check who signed it. It should name your new key:

   ```bash
   apksigner verify --print-certs --min-sdk-version 28 build/app/outputs/flutter-apk/app-release.apk
   ```

5. Install it over the previous version on a real phone:

   ```bash
   adb install -r build/app/outputs/flutter-apk/app-release.apk
   ```

   Do not use `flutter install` or `flutter run` for this. When the keys do not match, they uninstall the old app, and its data, without asking.

6. Publish the APK as a GitHub release. APKs do not belong in the repository.
