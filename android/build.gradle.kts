allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

// Varios plugins fijan un compileSdk viejo (file_picker 34, vibration 33, share_plus 34...)
// mientras flutter_plugin_android_lifecycle 2.0.35 exige 36, y eso rompe
// :<plugin>:checkReleaseAarMetadata. Se fuerza 36 en todo módulo Android que use
// el DSL clásico (android.newDsl=false en gradle.properties).
// Se invoca por reflexión porque AGP no está en el classpath de compilación de este script.
subprojects {
    afterEvaluate {
        val androidExtension = extensions.findByName("android") ?: return@afterEvaluate
        val setters = androidExtension.javaClass.methods.filter {
            (it.name == "compileSdkVersion" || it.name == "setCompileSdkVersion") &&
                it.parameterTypes.size == 1 &&
                it.parameterTypes[0] == Int::class.javaPrimitiveType
        }
        if (setters.isEmpty()) return@afterEvaluate
        setters.first().invoke(androidExtension, 36)
        logger.lifecycle("compileSdk forzado a 36 en ${project.path}")
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
