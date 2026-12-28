allprojects {
    repositories {
        google()
        mavenCentral()
    }
    
    // Suppress Java compiler warnings globally for all subprojects
    tasks.withType<JavaCompile>().configureEach {
        options.compilerArgs.add("-Xlint:none")
        options.isWarnings = false
        options.isDeprecation = false
    }
}

// Workaround for flutter_secure_storage plugin missing Android namespace (AGP 8+ requirement)
subprojects {
    // Suppress Java compiler warnings for all subprojects
    tasks.withType<JavaCompile>().configureEach {
        options.compilerArgs.add("-Xlint:none")
        options.isWarnings = false
    }
    
    if (name == "flutter_secure_storage") {
        // Apply after evaluation to ensure we can override plugin settings from the published module
        afterEvaluate {
            plugins.withId("com.android.library") {
                extensions.configure<com.android.build.api.dsl.LibraryExtension>("android") {
                    // Match the package declared in the plugin's AndroidManifest.xml
                    namespace = "com.it_nomads.fluttersecurestorage"
                    // Ensure the plugin module uses a modern compileSdk so Java 9+ source can be compiled
                    compileSdk = 33
                    compileOptions {
                        sourceCompatibility = JavaVersion.VERSION_11
                        targetCompatibility = JavaVersion.VERSION_11
                    }
                }
            }
            tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
                // Use the new compilerOptions DSL required by Kotlin Gradle Plugin 2.2+
                compilerOptions {
                    // Set the JVM target to 17 for plugin compilation to match project Java toolchain
                    jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
                }
            }
            tasks.withType<JavaCompile>().configureEach {
                options.compilerArgs.add("-Xlint:none")
                options.isWarnings = false
            }
        }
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
subprojects {
    project.evaluationDependsOn(":app")
}

// Workaround for plugins missing Android namespace (AGP 8+ requirement)
subprojects {
    if (name == "flutter_native_timezone") {
        afterEvaluate {
            plugins.withId("com.android.library") {
                extensions.configure<com.android.build.api.dsl.LibraryExtension>("android") {
                    namespace = "com.dexterous.flutterlocaltimezone"
                    // Ensure the plugin module uses a modern compileSdk
                    compileSdk = 33
                    compileOptions {
                        sourceCompatibility = JavaVersion.VERSION_11
                        targetCompatibility = JavaVersion.VERSION_11
                    }
                }
            }
            // Ensure Kotlin JVM target aligns with Java to avoid mismatch errors
            tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
                compilerOptions {
                    jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
                }
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

// Ensure Kotlin compiler JVM target is set to 17 project-wide for Kotlin Gradle Plugin 2.2+
gradle.projectsEvaluated {
    // Apply project-wide Kotlin JVM target after all plugins have configured tasks so it wins
    tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
        compilerOptions {
            jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
        }
    }
    
    // Suppress Java compiler warnings from third-party plugin dependencies
    allprojects {
        tasks.withType<JavaCompile>().configureEach {
            options.compilerArgs.addAll(listOf("-Xlint:none", "-nowarn"))
            options.isWarnings = false
            options.isDeprecation = false
        }
    }
}
