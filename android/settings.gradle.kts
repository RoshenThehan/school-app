pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.3.1" apply false
}

// These plugins still apply kotlin-android, which conflicts with AGP 9 built-in Kotlin.
listOf(
    ":appwrite" to "gradle/plugin-builds/appwrite.gradle",
    ":flutter_web_auth_2" to "gradle/plugin-builds/flutter_web_auth_2.gradle",
).forEach { (projectPath, buildScript) ->
    val pluginProject = project(projectPath)
    pluginProject.buildFileName =
        pluginProject.projectDir.toPath().relativize(file(buildScript).toPath()).toString()
}

include(":app")
