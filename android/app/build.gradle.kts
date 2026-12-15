import com.android.build.gradle.internal.api.ApkVariantOutputImpl
import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) {
        load(FileInputStream(keystorePropertiesFile))
    }
}

android {
    namespace = "com.example.escaner_1"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    signingConfigs {
        create("release") {
            val storeFileValue = keystoreProperties["storeFile"] as? String
            if (storeFileValue.isNullOrBlank()) {
                throw GradleException(
                    "key.properties: 'storeFile' no definido. Genera el keystore y completa android/key.properties"
                )
            }
            storeFile = file(storeFileValue)
            storePassword = keystoreProperties["storePassword"] as? String
                ?: throw GradleException("key.properties: 'storePassword' no definido")
            keyAlias = keystoreProperties["keyAlias"] as? String
                ?: throw GradleException("key.properties: 'keyAlias' no definido")
            keyPassword = keystoreProperties["keyPassword"] as? String
                ?: throw GradleException("key.properties: 'keyPassword' no definido")
        }
    }

    defaultConfig {
        applicationId = "com.example.escaner_1"
        // Android 7.0 (API 24): mínimo soportado por el APK universal.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }

    applicationVariants.configureEach {
        outputs.configureEach {
            val output = this as? ApkVariantOutputImpl ?: return@configureEach
            // Con split por ABI hay varios outputs por variante: sin el sufijo
            // se pisarían entre ellos con el mismo nombre.
            val abi = output.getFilter(com.android.build.OutputFile.ABI)
            output.outputFileName = if (abi.isNullOrEmpty()) {
                "SIGA-${buildType.name}.apk"
            } else {
                "SIGA-${buildType.name}-$abi.apk"
            }
        }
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
