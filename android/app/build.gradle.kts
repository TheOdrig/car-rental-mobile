import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreKeys = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) keystorePropertiesFile.inputStream().use { load(it) }
}
val keystoreComplete = keystorePropertiesFile.exists() &&
    keystoreKeys.all { !keystoreProperties.getProperty(it).isNullOrBlank() }

android {
    namespace = "com.akif.car_rental_mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.akif.car_rental_mobile"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keystoreComplete) {
            create("release") {
                storeFile = rootProject.file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfigs.findByName("release")?.let { signingConfig = it }
            proguardFiles("proguard-rules.pro")
        }
        matching { it.name == "debug" || it.name == "profile" }.configureEach {
            applicationIdSuffix = ".dev"
        }
    }
}

gradle.taskGraph.whenReady {
    val releaseRequested = allTasks.any {
        it.project == project &&
            it.name.contains("Release", ignoreCase = true) &&
            listOf("assemble", "bundle", "package", "sign", "validateSigning").any { prefix -> it.name.startsWith(prefix) }
    }
    if (releaseRequested && !keystoreComplete) {
        throw GradleException(
            "android/key.properties is missing or incomplete. Release builds are signed with the upload key; " +
                "create the keystore and key.properties (storeFile, storePassword, keyAlias, keyPassword). " +
                "Debug and profile builds do not need it."
        )
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
