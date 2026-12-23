plugins { id("com.android.application") }

// The native library (libmain.so and its libraries) is built apart by CMake in D:\jak-android\build and
// copied, stripped, into src/main/jniLibs by D:\oasis-tools\android\build-jak.sh: Gradle only packages it.
android {
    namespace = "com.oasis.jak"
    compileSdk = 37
    defaultConfig {
        applicationId = "com.oasis.jak"
        minSdk = 29
        targetSdk = 37
        versionCode = 1
        versionName = "0.1"
        ndk { abiFilters += "arm64-v8a" }
    }
    buildTypes { getByName("debug") { isJniDebuggable = false } }
    compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
    packaging { jniLibs { useLegacyPackaging = true; keepDebugSymbols += "**/*.so" } }
}
