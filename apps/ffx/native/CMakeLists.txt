# OASiS FFX for Android: one shared library = the PC port's own start-up code (host/main.cpp, unchanged) + our phone window
# (android_window.cpp) + the game code and runtime already built for arm64 in D:/oasis-tools/android/port-probe.
cmake_minimum_required(VERSION 3.22)
project(oasisffx CXX)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(R D:/ratchet-sources/ps2-native-recomp)
set(P D:/oasis-tools/android/port-probe)
add_library(oasisffx SHARED android_window.cpp ${R}/host/main.cpp ${R}/host/crash.cpp ${R}/host/switch_file.cpp
    # his in-game "Mods" page inside FFX's own main menu (cutscene skip, scene selector ...) and the gore it lists; PC builds them only with PS2_RINGGATE
    ${R}/host/ffxmenu/ffxmenu.cpp ${R}/host/gore/gore.cpp)
# main -> ps2_main: on the phone the port is started by Java_com_oasis_ffx_Port_run, not by the system.
set_source_files_properties(${R}/host/main.cpp PROPERTIES COMPILE_DEFINITIONS "main=ps2_main")
target_compile_definitions(oasisffx PRIVATE PS2_WINDOW PS2_GPU)
target_include_directories(oasisffx PRIVATE ${R}/runtime/include ${R}/host D:/oasis-tools/android/port-shim)
target_link_libraries(oasisffx PRIVATE ${P}/libps2game.a ${P}/libps2runtime.a D:/oasis-tools/android/wgpu-android/x/lib/libwgpu_native.a android log aaudio m dl)

target_include_directories(oasisffx PRIVATE ${R}/host)
