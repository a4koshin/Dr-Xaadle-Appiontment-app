allprojects {
    repositories {
        google()
        mavenCentral()
    }
    // Plugins like agora_rtc_engine / flutter_webrtc default to compileSdk 31.
    extra["compileSdkVersion"] = 36
    extra["targetSdkVersion"] = 36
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
subprojects {
    project.evaluationDependsOn(":app")
}

// flutter_webrtc hardcodes compileSdk 31. evaluationDependsOn(":app") above may
// already have evaluated :app, so afterEvaluate is only used when needed.
subprojects {
    fun bumpCompileSdk() {
        extensions.findByType(com.android.build.api.dsl.LibraryExtension::class.java)?.apply {
            if ((compileSdk ?: 0) < 36) {
                compileSdk = 36
            }
        }
        extensions.findByType(com.android.build.api.dsl.ApplicationExtension::class.java)?.apply {
            if ((compileSdk ?: 0) < 36) {
                compileSdk = 36
            }
        }
    }
    if (state.executed) {
        bumpCompileSdk()
    } else {
        afterEvaluate { bumpCompileSdk() }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
