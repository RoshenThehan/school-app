import java.security.KeyStore
import java.security.MessageDigest
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseKeyPropertiesFile = rootProject.file("key.properties")
val releaseKeyProperties = Properties().apply {
    if (releaseKeyPropertiesFile.exists()) {
        releaseKeyPropertiesFile.inputStream().use { load(it) }
    }
}
val requiredReleaseKeyProperties = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
val missingReleaseKeyProperties =
    requiredReleaseKeyProperties.filter { releaseKeyProperties.getProperty(it).isNullOrBlank() }
val expectedReleaseCertificateSha256 =
    "7ed2cd9bfc2c303aafbda856239adb8b65fdc1ae8b0c9274074e622e4ef71029"
val releaseBuildRequested = gradle.startParameter.taskNames.any {
    it.contains("release", ignoreCase = true)
}

if (releaseBuildRequested && !releaseKeyPropertiesFile.exists()) {
    throw GradleException(
        "Release signing requires android/key.properties with the existing app signing key. " +
            "See android/key.properties.example; do not generate a replacement key."
    )
}

if (releaseKeyPropertiesFile.exists() && missingReleaseKeyProperties.isNotEmpty()) {
    throw GradleException(
        "Android release signing properties are incomplete in ${releaseKeyPropertiesFile.path}: " +
            missingReleaseKeyProperties.joinToString()
    )
}

if (releaseKeyPropertiesFile.exists()) {
    val releaseStoreFile = file(releaseKeyProperties.getProperty("storeFile"))
    if (!releaseStoreFile.isFile) {
        throw GradleException("Android release keystore does not exist: ${releaseStoreFile.path}")
    }

    val releaseKeyStore = KeyStore.getInstance(KeyStore.getDefaultType())
    releaseStoreFile.inputStream().use {
        releaseKeyStore.load(
            it,
            releaseKeyProperties.getProperty("storePassword").toCharArray()
        )
    }
    val releaseCertificate = releaseKeyStore.getCertificate(
        releaseKeyProperties.getProperty("keyAlias")
    ) ?: throw GradleException("Android release key alias is missing from the keystore.")
    val releaseCertificateSha256 = MessageDigest.getInstance("SHA-256")
        .digest(releaseCertificate.encoded)
        .joinToString("") { "%02x".format(it.toInt() and 0xff) }

    if (!releaseCertificateSha256.equals(expectedReleaseCertificateSha256, ignoreCase = true)) {
        throw GradleException(
            "Android release keystore certificate does not match the previously distributed app. " +
                "Expected SHA-256 $expectedReleaseCertificateSha256, " +
                "found $releaseCertificateSha256."
        )
    }
}

android {
    namespace = "com.schoolapp.mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.schoolapp.mobile"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the -P force-version-code-ignoring-abi=true flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (releaseKeyPropertiesFile.exists()) {
                keyAlias = releaseKeyProperties.getProperty("keyAlias")
                keyPassword = releaseKeyProperties.getProperty("keyPassword")
                storeFile = file(releaseKeyProperties.getProperty("storeFile"))
                storePassword = releaseKeyProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            isDebuggable = false
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
