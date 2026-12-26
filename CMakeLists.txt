cmake_minimum_required(VERSION 3.21)
if(NOT CMAKE_OSX_DEPLOYMENT_TARGET)
    set(CMAKE_OSX_DEPLOYMENT_TARGET 14.4 CACHE STRING "The oldest macOS it runs on (Qt 6.12's own)")
endif()
project(RocketNozzleDesigner VERSION 1.0.1 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# The 3D view draws with QRhi, which Qt ships with its private Gui headers (the API is
# stable within Qt 6 but tied to the Qt version, which is what this warning is about).
set(QT_NO_PRIVATE_MODULE_WARNING ON)
find_package(Qt6 6.9 REQUIRED COMPONENTS Quick QuickControls2 Svg GuiPrivate ShaderTools)
qt_standard_project_setup(REQUIRES 6.9)

option(BUILD_TOOLS "Build the tool that makes the README's pictures" OFF)
include(CTest)

set(SOURCES
    src/nozzle.h src/nozzle.cpp src/solid.h src/solid.cpp src/designer.h src/designer.cpp
    src/plots.h src/plots.cpp src/geom.h src/scene.h src/scene.cpp src/sceneview.h src/sceneview.cpp)
set(QML
    qml/Main.qml qml/ViewArea.qml qml/Section.qml qml/Button2.qml qml/Segments.qml
    qml/NumberSlider.qml qml/Readouts.qml qml/SectionTabs.qml qml/Theme.qml)
set_source_files_properties(qml/Theme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

# The app; and, for the README's pictures, the same app driven by tools/pictures.cpp.
function(nozzle_app target main)
    qt_add_executable(${target} ${main})
    qt_add_qml_module(${target} URI NozzleDesigner VERSION 1.0 OUTPUT_DIRECTORY ${target}-qml/NozzleDesigner
        QML_FILES ${QML} SOURCES ${SOURCES} RESOURCES icons/app-icon.svg)
    # The 3D view's shaders, compiled for every graphics API.
    qt_add_shaders(${target} "${target}_shaders" PREFIX "/"
        FILES shaders/points.vert shaders/points.frag shaders/mesh.vert shaders/mesh.frag)
    target_include_directories(${target} PRIVATE src)
    target_compile_definitions(${target} PRIVATE APP_VERSION="${PROJECT_VERSION}")
    target_link_libraries(${target} PRIVATE Qt6::Quick Qt6::QuickControls2 Qt6::Svg Qt6::GuiPrivate)
endfunction()

nozzle_app(RocketNozzleDesigner src/main.cpp)
set_target_properties(RocketNozzleDesigner PROPERTIES
    MACOSX_BUNDLE ON WIN32_EXECUTABLE ON
    MACOSX_BUNDLE_BUNDLE_NAME "Rocket Nozzle Designer"
    MACOSX_BUNDLE_GUI_IDENTIFIER io.github.deveshrai.rocketnozzledesigner
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION}
    MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
    MACOSX_BUNDLE_COPYRIGHT "MIT or Apache-2.0"
    MACOSX_BUNDLE_ICON_FILE AppIcon.icns
    QT_ANDROID_PACKAGE_NAME io.github.deveshrai.rocketnozzledesigner
    QT_ANDROID_APP_NAME "Rocket Nozzle Designer"
    QT_ANDROID_APP_ICON "@drawable/app_icon"
    QT_ANDROID_VERSION_NAME ${PROJECT_VERSION}
    QT_ANDROID_VERSION_CODE 2
    QT_ANDROID_MIN_SDK_VERSION 28
    QT_ANDROID_TARGET_SDK_VERSION 36
    QT_ANDROID_PACKAGE_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/android"
)
if(APPLE)
    set_target_properties(RocketNozzleDesigner PROPERTIES OUTPUT_NAME "Rocket Nozzle Designer")
    target_sources(RocketNozzleDesigner PRIVATE icons/AppIcon.icns)
    set_source_files_properties(icons/AppIcon.icns PROPERTIES MACOSX_PACKAGE_LOCATION Resources)
endif()

if(BUILD_TOOLS AND NOT ANDROID)
    nozzle_app(pictures tools/pictures.cpp)
endif()

if(BUILD_TESTING AND NOT ANDROID)
    find_package(Qt6 REQUIRED COMPONENTS Test)
    qt_add_executable(tst_nozzle tests/tst_nozzle.cpp src/nozzle.cpp src/solid.cpp)
    target_include_directories(tst_nozzle PRIVATE src)
    target_link_libraries(tst_nozzle PRIVATE Qt6::Core Qt6::Test)
    add_test(NAME nozzle COMMAND tst_nozzle)
endif()
