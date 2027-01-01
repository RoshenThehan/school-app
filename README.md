# school-app
School App – Android term test results system

## Android release signing

Release APKs must use the same signing key as previously distributed APKs. The
repository's earlier APK uses certificate SHA-256
`7ed2cd9bfc2c303aafbda856239adb8b65fdc1ae8b0c9274074e622e4ef71029`.
The private key is not stored in Git. Copy `android/key.properties.example` to
`android/key.properties` and set its values to the existing signing keystore.
Keep both the properties file and keystore private and backed up; do not create
a replacement key, because Android will reject updates signed with a different
certificate. Release builds fail when the local signing properties are missing.

The Android `versionCode` comes from the build number in `pubspec.yaml` and
must increase with every distributed APK.

## Android release versioning

The Android release workflow runs on pushes to `main` and can also be started
manually from `main`. Before building, it increments the patch version and
Android build number in `pubspec.yaml`. It checks all reachable Git history so
a reverted version cannot reuse an earlier patch or build number. For example,
the current `1.0.2+2003` becomes `1.0.3+2004` on the next successful release.

Flutter supplies both `versionName` and Android `versionCode` from this single
`pubspec.yaml` value. The workflow checks that the APK matches it and verifies
the existing package ID and release certificate before committing the version
bump and uploading the APK. The workflow's `GITHUB_TOKEN` needs permission to
push the version commit to `main`; branch protection must allow that bot push.
The release signing key and signing configuration are unchanged.
