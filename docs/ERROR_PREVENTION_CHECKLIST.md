# Error Prevention Checklist & Toolchain Audit

This document records the verified toolchain state on this machine, lessons learned from previous Flutter/Android projects in `/root` (`academia-cameroon`, `ladybird_app`, `cfpmi_app`, `greenhills_app`), and a concrete prevention checklist for building a clean release ARM64 APK for **Google Pixel 6** via:

```bash
flutter build apk --release --target-platform android-arm64 --split-per-abi
```

---

## 1. Local Machine Toolchain Inspection

**Host Environment**: `Linux localhost 6.17.0-PRoot-Distro aarch64` — **Ubuntu 26.04.1 LTS** running inside Termux `proot-distro` on Android.

| Component | Local Status | Details |
| :--- | :--- | :--- |
| **Flutter** | **Not installed** | `flutter` not found in `PATH` or `/opt`, `/usr/local`, `/root`. |
| **Dart** | **Not installed** | `dart` not found. |
| **Java / JDK** | **Not installed** | `java` / `javac` / `keytool` not found; `JAVA_HOME` unset. |
| **Android SDK** | **Not installed** | `ANDROID_HOME` / `ANDROID_SDK_ROOT` unset; no platforms, build-tools, NDK, cmdline-tools, `aapt2`, `apksigner`, or `bundletool`. |
| **ADB / Emulators** | **None available** | `adb` and `emulator` not installed; no attached devices or AVDs. |
| **Installed Tools** | **Available** | `node` (`v22.22.1`), `npm`, `pnpm`, `python3`, `git`, `gh` (GitHub CLI), `curl`, `unzip`. |

> **Critical Takeaway**: Local Flutter/Android compilation is **not possible** directly inside this Termux `proot-distro` container. All previous Flutter projects (`academia-cameroon`, `ladybird_app`, `cfpmi_app`, `greenhills_app`) are built and packaged on **GitHub Actions (`ubuntu-latest`)** using `gh` / GitHub Workflows, with verified APK/AAB artifacts published to GitHub Releases or Actions Artifacts.

---

## 2. Verified Working CI Toolchain Versions

The following exact toolchain matrix is proven across `academia-cameroon`, `ladybird_app`, `cfpmi_app`, and `greenhills_app` on GitHub Actions (`ubuntu-latest`):

| Layer | Verified Version | Source / Configuration |
| :--- | :--- | :--- |
| **Runner OS** | `ubuntu-latest` | GitHub Actions (free disk space step required before build) |
| **Flutter** | `3.47.6` (`stable`) | `subosito/flutter-action@v2` |
| **Dart SDK** | `>=3.0.0 <4.0.0` | `pubspec.yaml` `environment.sdk` |
| **Java (JDK)** | Temurin `17` | `actions/setup-java@v5`, `JavaVersion.VERSION_17` |
| **Kotlin JVM Target** | `JVM_17` | `kotlin { compilerOptions { jvmTarget.set(JvmTarget.JVM_17) } }` |
| **Gradle Wrapper** | `8.14` (recommended) or `9.1.0` | `gradle-8.14-all.zip` (`academia-cameroon`) / `gradle-9.1.0-all.zip` (`ladybird_app`) |
| **Android Gradle Plugin (AGP)** | `8.11.1` | `id("com.android.application") version "8.11.1"` in `android/settings.gradle.kts` |
| **Kotlin Android Plugin** | `2.2.20` | `id("org.jetbrains.kotlin.android") version "2.2.20"` in `android/settings.gradle.kts` |
| **Flutter Plugin Loader** | `1.0.0` | `id("dev.flutter.flutter-plugin-loader") version "1.0.0"` |
| **Android `compileSdk` / `targetSdk`** | `36` | Explicit in `android/app/build.gradle.kts` (Play Store 2026 compliance) |
| **Android `minSdk`** | `21` (or `24`) | `defaultConfig.minSdk` |
| **Android NDK** | `28.2.13676358` | Explicit `ndkVersion = "28.2.13676358"` (required by `jni` transitive plugins; backward-compatible) |
| **Core Library Desugaring** | `2.1.4` | `com.android.tools:desugar_jdk_libs:2.1.4` (required if using `flutter_local_notifications` or Java 8+ APIs) |
| **Gradle JVM Args** | `-Xmx4G -XX:MaxMetaspaceSize=512m -XX:ReservedCodeCacheSize=256m` | `android/gradle.properties` |

---

## 3. Historical Failure Audit (`academia-cameroon`, `ladybird_app`, `cfpmi_app`, `greenhills_app`)

1. **"Package is Invalid" on Pixel 6 / Android 14–16 Sideload** (`academia-cameroon` `405a1c8`, `ladybird_app` `c19cbe3`, `greenhills_app` `2fea874`)
   - **Root Cause**: Modern AGP defaults to `useLegacyPackaging = false` for `jniLibs`, and missing explicit v2/v3 APK signing schemes caused Android package installer rejection on Pixel devices.
   - **Fix**: Add `packaging { jniLibs { useLegacyPackaging = true } }` and explicitly set `enableV1Signing = true`, `enableV2Signing = true`, `enableV3Signing = true` in `signingConfigs.release`.

2. **Gradle "Conflicting Configuration" with `--split-per-abi`** (`ladybird_app` `build.gradle.kts`)
   - **Root Cause**: Defining `ndk { abiFilters ... }` inside `defaultConfig` conflicts with Flutter's `--split-per-abi` flag, which injects its own `splits { abi { ... } }` block.
   - **Fix**: Never define `ndk.abiFilters` in `build.gradle.kts`. Control ABI via CLI: `--target-platform android-arm64 --split-per-abi`.

3. **AGP 8.11+ / Kotlin Compatibility Flags** (`academia-cameroon` `gradle.properties`)
   - **Root Cause**: Newer AGP built-in Kotlin / new DSL defaults can break third-party Flutter plugins.
   - **Fix**: Keep `android.builtInKotlin=false` and `android.newDsl=false` in `android/gradle.properties`.

4. **Bloated ~80MB Release APKs & R8 Stripping Crashes** (`ladybird_app` `build.gradle.kts`, `academia-cameroon` `proguard-rules.pro`)
   - **Root Cause**: Leaving `isMinifyEnabled` / `isShrinkResources` unset produced ~80MB APKs; enabling R8 without keep rules stripped reflection-based classes (`io.flutter.**`, `com.dexterous.**`, `com.google.gson.**`).
   - **Fix**: Enable `isMinifyEnabled = true` and `isShrinkResources = true` in `buildTypes.release` with a complete `android/app/proguard-rules.pro`.

5. **Signature Conflict (`INSTALL_FAILED_UPDATE_INCOMPATIBLE`) on Sideload Updates** (`ladybird_app` `build-apk.yml`, `academia-cameroon` `b18c1a6`)
   - **Root Cause**: Ephemeral CI debug keystores change certificate on every run; using `com.example.*` package IDs also risks collisions.
   - **Fix**: Use a unique `applicationId` (e.g., `com.biblestudy.app` — never `com.example.*`), and sign with a persistent release keystore (from GitHub Secrets) or cached keystore.

6. **Missing Gradle Wrapper Files** (`greenhills_app` `4e0d9a5`)
   - **Root Cause**: Missing `android/gradle/wrapper/gradle-wrapper.properties` or `gradlew` broke automated CI builds.
   - **Fix**: Commit `android/gradle/wrapper/gradle-wrapper.properties`, `android/gradlew`, and `android/gradlew.bat`.

7. **Lint Resource Failures & `jarsigner -strict`** (`academia-cameroon` `44cd6e7`)
   - **Root Cause**: Missing base `res/values/colors.xml` entry referenced by night/v31 styles failed release lint; `jarsigner -strict` failed on AAB verification.
   - **Fix**: Define all referenced colors/drawables in default `res/values/`; verify APKs with `apksigner verify` and AABs with `jarsigner -verify` (no `-strict`).

8. **Android 12+ Splash Screen Cropping** (`ladybird_app` `build-apk.yml`)
   - **Root Cause**: `flutter_native_splash:create` overwrites `values-v31/styles.xml` and `values-night-v31/styles.xml`, causing zoomed/cropped launcher icons on Pixel 6.
   - **Fix**: Ensure adaptive icon foreground has proper safe-zone padding or use an inset drawable (`@drawable/android12splash_inset`) in `values-v31`.

9. **Dependency / Dart SDK Constraint Mismatches** (`greenhills_app` `db03c7f`, `ladybird_app` `pdfrx` patch)
   - **Root Cause**: Unpinned `sqflite` bumped Dart SDK requirements; `pdfrx_engine` had null-safety compile issues.
   - **Fix**: Pin `sqflite: ^2.4.2` (if SQLite is used) and run `flutter analyze --no-fatal-warnings --no-fatal-infos` + `flutter test` in CI before building.

10. **CI Runner Disk Space Exhaustion** (`academia-cameroon` & `ladybird_app` `build-apk.yml`)
    - **Root Cause**: `ubuntu-latest` runners run out of disk space while downloading NDK + Gradle caches.
    - **Fix**: Include a disk cleanup step (`sudo rm -rf /usr/share/dotnet /opt/ghc /usr/local/share/boost`) at the start of the GitHub Actions job.

---

## 4. Pre-Build Prevention Checklist (Google Pixel 6 ARM64 Release APK)

### A. Gradle & Kotlin Configuration
- [ ] `android/settings.gradle.kts` pins:
  - `dev.flutter.flutter-plugin-loader` `1.0.0`
  - `com.android.application` `8.11.1`
  - `org.jetbrains.kotlin.android` `2.2.20`
- [ ] `android/gradle/wrapper/gradle-wrapper.properties` uses `gradle-8.14-all.zip` (or `gradle-9.1.0-all.zip`) and is committed to git.
- [ ] `android/gradle.properties` includes:
  - `org.gradle.jvmargs=-Xmx4G -XX:MaxMetaspaceSize=512m -XX:ReservedCodeCacheSize=256m`
  - `android.useAndroidX=true`
  - `android.ndkVersion=28.2.13676358`
  - `android.builtInKotlin=false`
  - `android.newDsl=false`
- [ ] `android/app/build.gradle.kts` sets:
  - `compileSdk = 36`, `targetSdk = 36`, `minSdk = 21` (or `24`)
  - `ndkVersion = "28.2.13676358"`
  - `JavaVersion.VERSION_17` and Kotlin `JvmTarget.JVM_17`
  - `packaging { jniLibs { useLegacyPackaging = true } }`
  - **No** `ndk.abiFilters` in `defaultConfig`
  - `isMinifyEnabled = true` and `isShrinkResources = true` with `proguard-rules.pro`
  - Unique `namespace` and `applicationId` (not `com.example.*`)

### B. Android Manifest & Resources
- [ ] `android:exported="true"` on `MainActivity` (required for Android 12+ / Pixel 6).
- [ ] `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, `android:enableOnBackInvokedCallback="true"`.
- [ ] Only request permissions actually used by the app (no unused `AD_ID` or invasive permissions).
- [ ] All `@color/*` and `@drawable/*` referenced in `values-v31` / `values-night` exist in base `res/values/`.
- [ ] No duplicate resources across `res/` directories.

### C. Signing & Packaging
- [ ] Release signing config enables `enableV1Signing = true`, `enableV2Signing = true`, `enableV3Signing = true`.
- [ ] Keystore is either loaded from GitHub Secrets (`ANDROID_KEYSTORE_BASE64`, etc.) or cached consistently so Pixel 6 updates install in-place without signature conflicts.
- [ ] `versionCode` increments monotonically for every release in `pubspec.yaml` (`version: X.Y.Z+N`).

### D. CI Build & Verification Command
- [ ] CI workflow runs on `ubuntu-latest` with disk cleanup, Temurin Java 17, and Flutter `3.47.6` (`stable`).
- [ ] Run `flutter pub get`, `flutter analyze --no-fatal-warnings --no-fatal-infos`, and `flutter test` before building.
- [ ] Build command:
  ```bash
  flutter build apk --release --target-platform android-arm64 --split-per-abi
  ```
- [ ] Expected output artifact:
  `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`
- [ ] Post-build verification in CI:
  - `unzip -t -q build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`
  - `$ANDROID_HOME/build-tools/*/apksigner verify --verbose build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (confirm v2/v3 verified)
  - `$ANDROID_HOME/build-tools/*/aapt2 dump badging build/app/outputs/flutter-apk/app-arm64-v8a-release.apk | head -n 5` (confirm `package`, `versionCode`, `sdkVersion`, `targetSdkVersion`, `native-code: 'arm64-v8a'`).
