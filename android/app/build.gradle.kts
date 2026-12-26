@file:Suppress("DEPRECATION")

import java.io.File
import java.net.URI
import java.security.KeyStore
import java.security.cert.X509Certificate
import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val qaBuild = providers.gradleProperty("NEORA_E2E").orNull == "true" ||
    providers.gradleProperty("neoraE2e").orNull == "true"
val signingPropertiesFile = providers.environmentVariable("NEORA_SIGNING_PROPERTIES").orNull
    ?.let { file(it) } ?: rootProject.file("key.properties")
val signingProperties = Properties().apply {
    if (signingPropertiesFile.isFile) signingPropertiesFile.inputStream().use { load(it) }
}
fun signingValue(env: String, property: String): String? =
    providers.environmentVariable(env).orNull?.takeIf { it.isNotBlank() }
        ?: signingProperties.getProperty(property)?.takeIf { it.isNotBlank() }
val releaseStorePath = signingValue("ANDROID_KEYSTORE_PATH", "storeFile")
val releaseStoreFile = releaseStorePath?.let { raw ->
    val candidate = file(raw)
    if (File(raw).isAbsolute) candidate else File(signingPropertiesFile.parentFile, raw)
}
val releaseStorePassword = signingValue("ANDROID_KEYSTORE_PASSWORD", "storePassword")
val releaseKeyAlias = signingValue("ANDROID_KEY_ALIAS", "keyAlias")
val releaseKeyPassword = signingValue("ANDROID_KEY_PASSWORD", "keyPassword")

fun buildDefines(): Map<String, String> = providers.gradleProperty("dart-defines").orNull
    .orEmpty().split(',').filter { it.isNotBlank() }.associate { encoded ->
        val decoded = try { String(Base64.getDecoder().decode(encoded), Charsets.UTF_8) }
            catch (_: IllegalArgumentException) { throw GradleException("Invalid dart-defines encoding.") }
        val separator = decoded.indexOf('=')
        if (separator < 1) throw GradleException("Invalid dart-define entry.")
        decoded.substring(0, separator) to decoded.substring(separator + 1)
    }

fun validateApi(environment: String, buildType: String) {
    val defines = buildDefines()
    val appEnv = defines["APP_ENV"] ?: if (environment == "dev") "dev" else ""
    if (appEnv != environment) throw GradleException("APP_ENV must match selected Android flavor: $environment.")
    if (qaBuild && (environment != "dev" || buildType != "Debug"))
        throw GradleException("QA package isolation is supported only for devDebug.")
    if (buildType == "Release" && environment == "dev")
        throw GradleException("Release requires --flavor staging or --flavor production.")
    val raw = defines["API_BASE_URL"] ?: if (environment == "dev") "http://10.0.2.2:8080/api/v1" else ""
    val uri = try { URI(raw) } catch (_: Exception) { throw GradleException("API_BASE_URL is not a valid API URL.") }
    if (raw.trim() != raw || uri.host.isNullOrBlank() || uri.scheme !in listOf("http", "https") ||
        uri.userInfo != null || uri.rawQuery != null || uri.rawFragment != null ||
        uri.path.trimEnd('/') != "/api/v1") throw GradleException("API_BASE_URL must be absolute and end in /api/v1.")
    val host = uri.host.lowercase().trim('[', ']')
    if (environment != "dev" && (uri.scheme != "https" || host == "localhost" || host.endsWith(".localhost") ||
        host.startsWith("127.") || host in listOf("::1", "0.0.0.0", "10.0.2.2", "10.0.3.2")))
        throw GradleException("Staging/production API_BASE_URL must use HTTPS outside localhost/emulator.")
}

fun validateReleaseSigning() {
    if (releaseStoreFile?.isFile != true || releaseStorePassword.isNullOrBlank() ||
        releaseKeyAlias.isNullOrBlank() || releaseKeyPassword.isNullOrBlank())
        throw GradleException("Release signing is missing. Configure android/key.properties or ANDROID_KEYSTORE_* / ANDROID_KEY_* environment variables.")
    if (releaseKeyAlias == "androiddebugkey" || releaseStoreFile.name == "debug.keystore")
        throw GradleException("Release must not use the Android debug key.")
    try {
        val store = KeyStore.getInstance(releaseStoreFile, releaseStorePassword.toCharArray())
        val certificate = store.getCertificate(releaseKeyAlias) as? X509Certificate
            ?: throw IllegalArgumentException("Missing certificate")
        if (store.getKey(releaseKeyAlias, releaseKeyPassword.toCharArray()) == null ||
            certificate.subjectX500Principal.name.contains("CN=Android Debug", ignoreCase = true))
            throw IllegalArgumentException("Invalid release identity")
    } catch (_: Exception) { throw GradleException("Release keystore, alias or passwords are invalid, or use a debug certificate.") }
}

android {
    namespace = "com.ecommerce.app.ecommerce_fe"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    defaultConfig {
        applicationId = "com.ecommerce.app.ecommerce_fe"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["usesCleartextTraffic"] = "false"
    }
    flavorDimensions += "environment"
    productFlavors {
        create("dev") {
            dimension = "environment"
            // Preserve the existing emulator app ID and its local data.
            manifestPlaceholders["appLabel"] = "NÉORA Dev"
            manifestPlaceholders["usesCleartextTraffic"] = "true"
        }
        create("staging") {
            dimension = "environment"
            applicationIdSuffix = ".staging"
            manifestPlaceholders["appLabel"] = "NÉORA Staging"
        }
        create("production") {
            dimension = "environment"
            manifestPlaceholders["appLabel"] = "NÉORA"
        }
    }
    signingConfigs {
        create("release") {
            storeFile = releaseStoreFile
            storePassword = releaseStorePassword
            keyAlias = releaseKeyAlias
            keyPassword = releaseKeyPassword
        }
    }
    buildTypes {
        debug { if (qaBuild) applicationIdSuffix = ".e2e" }
        release { signingConfig = signingConfigs.getByName("release") }
    }
}

// Validate variant-specific Flutter compile/package/sign tasks. AGP shares
// native CMake preBuild dependencies across flavors, so a preBuild hook would
// incorrectly validate production while building dev.
listOf("dev", "staging", "production").forEach { environment ->
    listOf("Debug", "Profile", "Release").forEach { buildType ->
        val variant = environment.replaceFirstChar { it.uppercase() } + buildType
        val validation = tasks.register("validate${variant}Configuration") {
            doLast { validateApi(environment, buildType); if (buildType == "Release") validateReleaseSigning() }
        }
        tasks.matching { it.name in listOf("compileFlutterBuild$variant", "package$variant", "bundle$variant", "validateSigning$variant") }
            .configureEach { dependsOn(validation) }
    }
}

kotlin { compilerOptions { jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17 } }
flutter { source = "../.." }
