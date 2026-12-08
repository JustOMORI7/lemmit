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

// Register this before evaluationDependsOn(":app") below, otherwise the app
// (and plugin projects it configures) may be evaluated before this hook exists.
// Some Flutter plugins request a specific NDK version. Read-only Android SDKs
// (for example the Nix-provided SDK) may only ship a different NDK version. In
// that case, use the newest NDK that is actually installed instead of asking
// the SDK manager to download the missing one.
subprojects {
    afterEvaluate {
        val androidExtension = extensions.findByName("android") ?: return@afterEvaluate
        val getNdkVersion = androidExtension.javaClass.methods.firstOrNull {
            it.name == "getNdkVersion" && it.parameterCount == 0
        } ?: return@afterEvaluate
        val setNdkVersion = androidExtension.javaClass.methods.firstOrNull {
            it.name == "setNdkVersion" && it.parameterCount == 1
        } ?: return@afterEvaluate
        val requested = getNdkVersion.invoke(androidExtension) as? String
            ?: return@afterEvaluate
        val sdkRoot = System.getenv("ANDROID_HOME")
            ?: System.getenv("ANDROID_SDK_ROOT")
            ?: return@afterEvaluate
        val ndkRoot = java.io.File(sdkRoot, "ndk")
        if (java.io.File(ndkRoot, requested).isDirectory) {
            return@afterEvaluate
        }
        val available = ndkRoot.listFiles()
            ?.filter { it.isDirectory }
            ?.map { it.name }
            ?.sorted()
            .orEmpty()
        if (available.isNotEmpty()) {
            setNdkVersion.invoke(androidExtension, available.last())
            logger.lifecycle(
                "Using installed NDK ${available.last()} for ${project.name} " +
                    "instead of unavailable $requested",
            )
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
