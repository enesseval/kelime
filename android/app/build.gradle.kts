import java.util.Properties

plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.kotlin.compose)
    alias(libs.plugins.kotlin.serialization)
}

val localProps = Properties().apply {
    val file = rootProject.file("local.properties")
    if (file.exists()) file.inputStream().use(::load)
}
fun local(key: String): String = localProps.getProperty(key) ?: ""

// Shared, platform-free assets live at the repository root. They are copied into generated
// asset and resource folders on every build, never by hand.
val repoRoot = rootProject.projectDir.parentFile
val generatedAssets = layout.buildDirectory.dir("generated/kelime/assets")
val generatedRes = layout.buildDirectory.dir("generated/kelime/res")

// Sync, not Copy: a file that is gone from Content/ must not stay in the assets.
val copyContent by tasks.registering(Sync::class) {
    description = "Copies Content/cards.json (and the language files and puzzles if present) into the app assets."
    from(File(repoRoot, "Content/cards.json")) { into("content") }
    // The other languages' words: one line per row of core's Languages. Not in the repo (docs/V1_5_PLAN.md §1);
    // without its file a language is not there at all.
    listOf("almanca.json", "ispanyolca.json", "fransizca.json", "rusca.json", "arapca.json").forEach { from(File(repoRoot, "Content/$it")) { into("content") } }
    from(File(repoRoot, "Content/puzzles")) {
        include("*.json")
        into("content/puzzles")
    }
    into(generatedAssets)
}

val copyFonts by tasks.registering(Copy::class) {
    description = "Copies Fonts/*.ttf into res/font with Android resource names."
    from(File(repoRoot, "Fonts")) {
        include("*.ttf")
        rename { name -> name.removeSuffix(".ttf").replace("-", "_").lowercase() + ".ttf" }
    }
    into(generatedRes.map { it.dir("font") })
}

android {
    namespace = "com.enesseval.kilitkelime"
    compileSdk = 36

    defaultConfig {
        applicationId = "com.enesseval.kilitkelime"
        minSdk = 26
        targetSdk = 36
        versionCode = 21
        versionName = "1.5"
        // RevenueCat's public Android SDK key (Play Store app in the "Kelime Widget" project). Public,
        // like the OAuth client id below; local.properties `revenuecat.androidKey` can override it.
        val revenueCatKey = local("revenuecat.androidKey").ifEmpty { "goog_wAWHTSsguZehSEAiNjhzwDVAAfz" }
        buildConfigField("String", "REVENUECAT_KEY", "\"$revenueCatKey\"")
        // The Google web OAuth client (Supabase's Google provider). A client id is public, so it is
        // kept here; local.properties `google.webClientId` can still override it.
        val googleWebClientId = local("google.webClientId").ifEmpty { "232922246061-kirln0ssb8i4eqe3ull4rdj7roc91369.apps.googleusercontent.com" }
        buildConfigField("String", "GOOGLE_WEB_CLIENT_ID", "\"$googleWebClientId\"")
    }

    signingConfigs {
        create("release") {
            val store = local("kelime.keystore")
            if (store.isNotEmpty()) {
                storeFile = file(store)
                storePassword = local("kelime.keystorePassword")
                keyAlias = local("kelime.keyAlias")
                keyPassword = local("kelime.keyPassword")
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            if (local("kelime.keystore").isNotEmpty()) signingConfig = signingConfigs.getByName("release")
            buildConfigField("Boolean", "DEV_TOOLS", "false")
        }
        debug {
            applicationIdSuffix = ".debug"
            buildConfigField("Boolean", "DEV_TOOLS", "true")
        }
    }

    sourceSets["main"].assets.srcDir(generatedAssets)
    sourceSets["main"].res.srcDir(generatedRes)

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    buildFeatures {
        compose = true
        buildConfig = true
    }
    packaging {
        resources.excludes += listOf("/META-INF/{AL2.0,LGPL2.1}", "META-INF/versions/9/previous-compilation-data.bin")
    }
}

kotlin {
    compilerOptions { jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17) }
}

tasks.named("preBuild") { dependsOn(copyContent, copyFonts) }

// Supabase 3.2 needs kotlinx-datetime 0.7 (Clock/Instant moved to kotlin.time); TelemetryDeck 6.2
// is built against 0.6 and calls kotlinx.datetime.Clock, which 0.7 removed, so the app crashed
// on the first signal. The "-0.6.x-compat" build is 0.7.1 plus the old classes; serve it to both.
configurations.configureEach {
    resolutionStrategy.eachDependency {
        if (requested.group == "org.jetbrains.kotlinx" && requested.name.startsWith("kotlinx-datetime")) {
            useVersion("0.7.1-0.6.x-compat")
            because("TelemetryDeck uses kotlinx.datetime.Clock, removed in 0.7")
        }
    }
}

dependencies {
    implementation(project(":core"))
    implementation(libs.kotlinx.coroutines.android)
    implementation(libs.kotlinx.serialization.json)

    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.navigation.compose)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(libs.androidx.lifecycle.viewmodel.compose)
    implementation(libs.androidx.lifecycle.process)
    implementation(platform(libs.compose.bom))
    implementation(libs.compose.ui)
    implementation(libs.compose.ui.graphics)
    implementation(libs.compose.ui.tooling.preview)
    implementation(libs.compose.foundation)
    implementation(libs.compose.material3)
    implementation(libs.compose.material.icons)
    debugImplementation(libs.compose.ui.tooling)
    implementation(libs.splashscreen)

    implementation(libs.glance.appwidget)
    implementation(libs.glance.material3)
    implementation(libs.work.runtime)
    implementation(libs.datastore.preferences)

    implementation(libs.credentials)
    implementation(libs.credentials.play)
    implementation(libs.googleid)
    implementation(platform(libs.supabase.bom))
    implementation(libs.supabase.auth)
    implementation(libs.supabase.postgrest)
    implementation(libs.ktor.client.okhttp)

    implementation(libs.revenuecat)
    implementation(libs.play.review)
    implementation(libs.installreferrer)
    implementation(libs.telemetrydeck)

    testImplementation(libs.junit)
}
