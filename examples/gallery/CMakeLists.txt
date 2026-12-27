qt_add_executable(liquidglass-gallery main.cpp)

qt_add_qml_module(liquidglass-gallery
    URI Gallery
    VERSION 1.0
    QML_FILES Main.qml
)

target_link_libraries(liquidglass-gallery PRIVATE liquidglass Qt6::Quick Qt6::QuickControls2)
add_dependencies(liquidglass-gallery liquidglassplugin)
