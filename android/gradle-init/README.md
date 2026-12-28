# Gradle Init Script: Force Java 17

This optional init script enforces Java 17 (and Kotlin JVM 17) across all modules without modifying plugin/build files.

## Where it lives
- Script: `android/gradle-init/force-java17.init.gradle.kts`

## How to enable

Option A — User-level (persistent across builds):
1. Copy the file to your Gradle user init directory:
   - Windows: `%USERPROFILE%\.gradle\init.d\force-java17.init.gradle.kts`
   - macOS/Linux: `~/.gradle/init.d/force-java17.init.gradle.kts`
2. Build normally.

Option B — Per-invocation:
- Pass the init script explicitly to Gradle:

```
./gradlew assembleRelease -I android/gradle-init/force-java17.init.gradle.kts
```

For Flutter builds:

```
# Windows PowerShell
$env:GRADLE_OPTS="-I `"$PWD/android/gradle-init/force-java17.init.gradle.kts`""; flutter build apk --release
```

## How to disable
- Remove the file from the Gradle user `init.d` folder, or
- Omit the `-I` flag when invoking Gradle.

## Notes
- This sets Java `--release 17` on JavaCompile tasks and `jvmTarget=17` for Kotlin.
- Some third-party plugins may still log warnings compiled for older source levels.
- If a plugin fails with JVM target validation, consider lowering `jvmTarget` in the script or updating the plugin.
