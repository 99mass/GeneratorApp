import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Signature de la version release.
// La clé d'upload est décrite dans android/key.properties, hors dépôt :
// voir apps/__app___app/README.md, « Publier sur le Play Store ».
// - key.properties présent : la release est signée avec la clé d'upload.
// - key.properties absent : la release est signée avec la clé debug, pour
//   les essais locaux seulement, et le journal de Gradle le dit.
// - -P__appCamel__StoreRelease=true (construction pour le store) sans
//   key.properties : la construction échoue.
val releaseKeyFile = rootProject.file("key.properties")
val storeRelease = providers.gradleProperty("__appCamel__StoreRelease").orNull.toBoolean()
val releaseKey: Properties? =
    if (releaseKeyFile.exists()) {
        Properties().apply { releaseKeyFile.reader(Charsets.UTF_8).use { load(it) } }
    } else {
        null
    }

if (releaseKey == null) {
    if (storeRelease) {
        throw GradleException(
            "Construction pour le store (__appCamel__StoreRelease=true) sans " +
                "${releaseKeyFile.path} : la release serait signée avec la clé debug, " +
                "que le Play Store refuse. Créez key.properties à partir de " +
                "key.properties.example (voir apps/__app___app/README.md).",
        )
    }
    if (gradle.startParameter.taskNames.any { it.contains("Release") }) {
        // quiet : Flutter lance Gradle avec -q, un simple warn serait masqué.
        logger.quiet(
            "AVERTISSEMENT : ${releaseKeyFile.path} est absent. La release est " +
                "signée avec la clé debug : bonne pour les essais locaux, refusée " +
                "par le Play Store. Voir apps/__app___app/README.md.",
        )
    }
}

fun releaseKeyProperty(name: String): String {
    val value = releaseKey?.getProperty(name)
    if (value.isNullOrBlank()) {
        throw GradleException(
            "${releaseKeyFile.path} : « $name » manque ou est vide " +
                "(voir key.properties.example).",
        )
    }
    return value
}

android {
    namespace = "__BUNDLE_ID__"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "__BUNDLE_ID__"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (releaseKey != null) {
            create("release") {
                // Chemin absolu, ou relatif au dossier android/.
                storeFile = releaseKeyFile.parentFile.resolve(releaseKeyProperty("storeFile"))
                storePassword = releaseKeyProperty("storePassword")
                keyAlias = releaseKeyProperty("keyAlias")
                keyPassword = releaseKeyProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig =
                if (releaseKey != null) {
                    signingConfigs.getByName("release")
                } else {
                    signingConfigs.getByName("debug")
                }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
