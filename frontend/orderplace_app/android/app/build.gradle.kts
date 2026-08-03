plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

import java.io.FileInputStream
import java.util.Properties

val companyPropsFile = rootProject.file("company_build.properties")
val companyProps = Properties()
if (companyPropsFile.exists()) {
    companyProps.load(FileInputStream(companyPropsFile))
}

val brandedPackageName = companyProps.getProperty("PACKAGE_NAME", "com.orderplace.orderplace_app")
val brandedAppName = companyProps.getProperty("APP_NAME", "OrderPlace")

android {
    namespace = "com.orderplace.orderplace_app"
    compileSdk = 36
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = brandedPackageName
        minSdk = 23
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        resValue("string", "company_app_name", brandedAppName)
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
