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

// Contournement AGP 9 : geocoding_android 3.3.1 (geocoding ^3.0.0) déclare
// compileSdk 33, alors que ses dépendances AndroidX exigent compileSdk >= 34
// (échec de :geocoding_android:checkReleaseAarMetadata). On relève le
// compileSdk des sous-projets bibliothèque trop anciens à 36, aligné sur
// flutter.compileSdkVersion. À retirer quand geocoding sera mis à jour.
subprojects {
    afterEvaluate {
        val androidExt = extensions.findByName("android") ?: return@afterEvaluate
        try {
            val current = androidExt.javaClass.getMethod("getCompileSdk").invoke(androidExt) as? Int
            if (current != null && current < 36) {
                androidExt.javaClass
                    .getMethod("setCompileSdk", Int::class.javaObjectType)
                    .invoke(androidExt, 36)
            }
        } catch (e: Exception) {
            logger.warn("compileSdk workaround skipped for ${project.name}: ${e.message}")
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}


tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
