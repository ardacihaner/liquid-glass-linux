cmake_minimum_required(VERSION 3.21)
project(@NAME@ VERSION 0.1.0 LANGUAGES CXX)

find_package(Qt6 6.5 REQUIRED COMPONENTS Quick QuickControls2)
find_package(LiquidGlass REQUIRED)
qt_standard_project_setup(REQUIRES 6.5)

qt_add_executable(@NAME@ main.cpp)
qt_add_qml_module(@NAME@
    URI App
    QML_FILES Main.qml
    IMPORT_PATH ${LiquidGlass_QML_IMPORT_DIR})
target_link_libraries(@NAME@ PRIVATE
    Qt6::Quick Qt6::QuickControls2 LiquidGlass::LiquidGlass)

include(GNUInstallDirs)
set_target_properties(@NAME@ PROPERTIES INSTALL_RPATH_USE_LINK_PATH TRUE)
install(TARGETS @NAME@ RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
