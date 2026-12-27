cmake_minimum_required(VERSION 3.21)
project(liquid-glass VERSION 0.1.0 LANGUAGES CXX)

find_package(Qt6 6.5 REQUIRED COMPONENTS Quick QuickControls2)
qt_standard_project_setup(REQUIRES 6.5)
include(GNUInstallDirs)

# Qt's own QML directory when installing into Qt's prefix, so `import
# LiquidGlass` works without an import path.
if(CMAKE_INSTALL_PREFIX STREQUAL QT6_INSTALL_PREFIX)
    set(_default_qmldir ${QT6_INSTALL_QML})
else()
    set(_default_qmldir ${CMAKE_INSTALL_LIBDIR}/qt6/qml)
endif()
set(LIQUIDGLASS_INSTALL_QMLDIR ${_default_qmldir} CACHE STRING
    "Install directory of the LiquidGlass QML module, relative to the prefix")
set(LIQUIDGLASS_INSTALL_DATADIR ${CMAKE_INSTALL_DATADIR}/liquid-glass)
set(LIQUIDGLASS_INSTALL_PLUGINDIR ${CMAKE_INSTALL_LIBDIR}/liquid-glass/plugins)
set(LIQUIDGLASS_INSTALL_CMAKEDIR ${CMAKE_INSTALL_LIBDIR}/cmake/LiquidGlass)

option(LIQUIDGLASS_BUILD_EXAMPLES "Build the gallery" ON)
option(LIQUIDGLASS_BUILD_INJECT "Build the font injection plugin and tool" ON)

# The QML module and the examples land next to each other, so the examples
# find `import LiquidGlass` without an import path.
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/bin)
set(QT_QML_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/bin)

add_subdirectory(src/LiquidGlass)
if(LIQUIDGLASS_BUILD_INJECT)
    add_subdirectory(src/inject)
    add_subdirectory(src/style)
endif()
add_subdirectory(tools)
if(LIQUIDGLASS_BUILD_EXAMPLES)
    add_subdirectory(examples/gallery)
    add_subdirectory(examples/controls)
    add_subdirectory(examples/catalog)
endif()

# CMake package: find_package(LiquidGlass) gives LiquidGlass::LiquidGlass.
include(CMakePackageConfigHelpers)
configure_package_config_file(cmake/LiquidGlassConfig.cmake.in
    ${CMAKE_CURRENT_BINARY_DIR}/LiquidGlassConfig.cmake
    INSTALL_DESTINATION ${LIQUIDGLASS_INSTALL_CMAKEDIR}
    PATH_VARS CMAKE_INSTALL_LIBDIR CMAKE_INSTALL_INCLUDEDIR LIQUIDGLASS_INSTALL_QMLDIR
              LIQUIDGLASS_INSTALL_DATADIR)
write_basic_package_version_file(${CMAKE_CURRENT_BINARY_DIR}/LiquidGlassConfigVersion.cmake
    COMPATIBILITY SameMinorVersion)
install(FILES
        ${CMAKE_CURRENT_BINARY_DIR}/LiquidGlassConfig.cmake
        ${CMAKE_CURRENT_BINARY_DIR}/LiquidGlassConfigVersion.cmake
    DESTINATION ${LIQUIDGLASS_INSTALL_CMAKEDIR})
install(DIRECTORY templates/
    DESTINATION ${LIQUIDGLASS_INSTALL_DATADIR}/templates)
