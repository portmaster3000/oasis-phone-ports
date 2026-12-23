plugins { id("com.android.application") }

// The native library (liboasissimpsons.so) is built apart by CMake in D:\oasis-ffx-android\build (see native\CMakeLists.txt) and
// copied, stripped, into src/main/jniLibs by D:\oasis-tools\android\build-ffx.sh: Gradle only packages it.
android {
    namespace = "com.oasis.simpsons"
    compileSdk = 37
    defaultConfig {
        applicationId = "com.oasis.simpsons"
        minSdk = 29
        targetSdk = 37
        versionCode = 1
        versionName = "0.1"
        ndk { abiFilters += "arm64-v8a" }
    }
    androidResources { noCompress += listOf("oasisdata") }   // a full build's game data is stored as it is
    buildTypes { getByName("debug") { isJniDebuggable = false } }
    compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
    packaging { jniLibs { useLegacyPackaging = true; keepDebugSymbols += "**/*.so" } }
}
