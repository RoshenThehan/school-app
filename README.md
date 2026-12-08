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
