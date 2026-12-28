// Gradle init script to force Java 17 toolchain semantics across all modules
// Usage options:
// 1) Copy this file to %USERPROFILE%/.gradle/init.d/ on Windows (or ~/.gradle/init.d/ on Unix)
//    Name can be anything ending with .gradle.kts
//    Gradle will auto-apply it to all builds.
// 2) Or pass explicitly to Gradle: -I android/gradle-init/force-java17.init.gradle.kts
//
// Notes:
// - This config sets JavaCompile release to 17 and Kotlin jvmTarget to 17 for all subprojects.
// - Some third-party Android plugins compiled for older bytecode may still print warnings.
// - If you hit compatibility issues, remove the init script or lower the Kotlin jvmTarget here.

import org.gradle.api.tasks.compile.JavaCompile

// We do not import Kotlin at top-level to avoid script load failures when Kotlin plugin isn't on classpath yet.

gradle.settingsEvaluated {
    rootProject.allprojects {
        // Unify Java compilation to release 17 (avoids source/target 8 obsolete warnings)
        tasks.withType(JavaCompile::class.java).configureEach {
            // Prefer --release to keep semantics coherent without juggling source/target
            options.release.set(17)
            // Reduce noise from obsolete option warnings in third-party plugins
            options.compilerArgs.add("-Xlint:-options")
        }

        // Unify Kotlin compilation to JVM 17 where applicable
        plugins.withId("org.jetbrains.kotlin.android") {
            tasks.withType(org.jetbrains.kotlin.gradle.tasks.KotlinCompile::class.java).configureEach {
                kotlinOptions.jvmTarget = "17"
            }
        }
        plugins.withId("org.jetbrains.kotlin.jvm") {
            tasks.withType(org.jetbrains.kotlin.gradle.tasks.KotlinCompile::class.java).configureEach {
                kotlinOptions.jvmTarget = "17"
            }
        }
    }
}
