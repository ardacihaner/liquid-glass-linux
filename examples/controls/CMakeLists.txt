qt_add_executable(liquidglass-controls main.cpp)
qt_add_qml_module(liquidglass-controls
    URI ControlsGallery
    QML_FILES Main.qml)
target_link_libraries(liquidglass-controls PRIVATE liquidglass Qt6::Quick Qt6::QuickControls2)
add_dependencies(liquidglass-controls liquidglassplugin liquidglasscontrols)
