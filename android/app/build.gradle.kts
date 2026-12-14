// Pomo Oppo for Android: a small native shell around the same engine, screens and art as the Windows app
// (windows/app), so all three versions behave the same.
plugins {
    id("com.android.application")
}

val keystore: String? = System.getenv("POMO_KEYSTORE")

// One version number for every platform: the Windows app's package.json.
val appVersion: String = Regex("\"version\"\\s*:\\s*\"([0-9.]+)\"")
    .find(rootProject.file("../windows/package.json").readText())!!.groupValues[1]
val appVersionCode: Int = appVersion.split(".").map { it.toInt() }.let { (a, b, c) -> a * 10000 + b * 100 + c }

android {
    namespace = "app.pomooppo"
    compileSdk = 36

    defaultConfig {
        applicationId = "app.pomooppo.PomoOppo"
        minSdk = 30  // Android 11: edge-to-edge window insets
        targetSdk = 36
        versionCode = appVersionCode
        versionName = appVersion
    }

    signingConfigs {
        if (keystore != null) {
            create("release") {
                storeFile = file(keystore)
                storePassword = System.getenv("POMO_KEYSTORE_PASSWORD")
                keyAlias = "pomooppo"
                keyPassword = System.getenv("POMO_KEYSTORE_PASSWORD")
            }
        }
    }

    buildTypes {
        // The test build installs next to the real app ("Pomo Oppo TEST"), so trying it never touches your data.
        debug {
            applicationIdSuffix = ".test"
            // Signed with the release key when there is one (in CI), so each new test build installs over the last.
            signingConfigs.findByName("release")?.let { signingConfig = it }
        }
        release {
            isMinifyEnabled = false
            // Without the release key (on a developer machine or in a pull request) the APK is signed with the debug key.
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    // The screens, engine, art and sounds come straight from the Windows app.
    sourceSets {
        getByName("main") {
            assets.srcDir("../../windows/app")
        }
    }
    androidResources {
        // Leave out the Windows-only files (its window code, test driver and page).
        ignoreAssetsPattern = "!.svn:!.git:!.ds_store:!*.scc:.*:!CVS:!thumbs.db:!picasa.ini:!*~:!main.js:!preload.js:!smoke.js:!index.html:!icon.png"
    }
}

dependencies {
    // Premium: the one purchase in Google Play (Premium.java).
    implementation("com.android.billingclient:billing:8.0.0")
}
