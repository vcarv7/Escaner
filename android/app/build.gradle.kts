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

val requiredSigningKeys = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
val missingSigningKeys = requiredSigningKeys.filter {
    (keystoreProperties[it] as? String).isNullOrBlank()
}
val releaseSigningError: String? = when {
    !keystorePropertiesFile.exists() ->
        "No existe android/key.properties: el build de release necesita la firma " +
            "de producción. Configúrala según el README."
    missingSigningKeys.isNotEmpty() ->
        "key.properties: ${missingSigningKeys.joinToString(", ") { "'$it' no definido" }}. " +
            "Completa android/key.properties con la firma de producción."
    else -> null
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
        if (releaseSigningError == null) {
            create("release") {
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
            }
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
            if (releaseSigningError == null) {
                signingConfig = signingConfigs.getByName("release")
            }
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

// Los builds de release (APK, AAB, instalación, etc.) deben fallar de forma
// explícita si falta la firma de producción; nunca deben salir sin firmar ni
// firmados con la clave de debug. Los builds debug no se bloquean.
gradle.taskGraph.whenReady {
    if (releaseSigningError != null && allTasks.any { it.name.contains("Release") }) {
        throw GradleException(releaseSigningError)
    }
}
