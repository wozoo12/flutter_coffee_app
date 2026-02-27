plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")

    // Áp dụng plugin Google Services (sẽ dùng phiên bản 4.3.15 từ tệp cấp dự án)
    id("com.google.gms.google-services")
}

android {
    namespace = "com.example.coffee_app_flutter" // <--- Đảm bảo đúng package name của bạn
    compileSdk = 35

    sourceSets {
        getByName("main") {
            java.srcDirs("src/main/kotlin")
            assets.srcDirs("src/main/assets")
        }
    }

    defaultConfig {
        applicationId = "com.example.coffee_app_flutter" // <--- Đảm bảo đúng package name của bạn
        minSdk = 23
        targetSdk = 35
        versionCode = 1
        versionName = "1.0"
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {

    source = file("../..").toString()
}

dependencies {
    implementation("org.jetbrains.kotlin:kotlin-stdlib:1.8.22")

    // Sử dụng Firebase BOM
    implementation(platform("com.google.firebase:firebase-bom:33.0.0"))

    // Thêm các dependency Firebase bạn cần ở đây (bỏ dấu // để sử dụng)
    // implementation("com.google.firebase:firebase-auth")
    // implementation("com.google.firebase:firebase-database")
}
