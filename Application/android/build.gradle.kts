allprojects {
    repositories {
        google()
        mavenCentral()
    }
    // Plugins like agora_rtc_engine default to compileSdk 31; align with Flutter (36).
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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
