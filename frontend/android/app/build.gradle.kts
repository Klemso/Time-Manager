plugins {
    id("com.android.application")
    kotlin("android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.timemanager_frontend"
    compileSdk = 34
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_1_8
    }

    kotlinOptions {
        jvmTarget = "1.8"
    }

    sourceSets {
        getByName("main") {
            java.srcDirs("src/main/kotlin")
        }
    }

    defaultConfig {
        applicationId = "com.example.timemanager_frontend"
        // 👇 MODIFICATION IMPORTANTE ICI
        minSdk = flutter.minSdkVersion 
        targetSdk = 34
        // On met les versions en dur pour contourner l'erreur de lecture de fichier.
        versionCode = 1
        versionName = "1.0.0"
    }

    buildTypes {
        getByName("debug") {
            applicationIdSuffix = ".debug"
            resValue("string", "app_name", "TimeManager (Debug)")
        }
        getByName("release") {
            // Pour une vraie app, il faudrait une vraie signature ici.
            // Pour le build, on se contente de la signature de debug.
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    // --- CONFIGURATION DES FLAVORS EN SYNTAXE KOTLIN ---
    flavorDimensions += "environment"

    productFlavors {
        create("dev") {
            dimension = "environment"
            applicationIdSuffix = ".dev"
            resValue("string", "app_name", "TimeManager Dev")
        }
        create("prod") {
            dimension = "environment"
            resValue("string", "app_name", "TimeManager")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {}
