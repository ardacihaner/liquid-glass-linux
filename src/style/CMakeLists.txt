# Qt Widgets style: QT_STYLE_OVERRIDE=liquidglass. Loaded by `liquid-glass run`
# from its plugin directory, so it doesn't change other applications.
find_package(Qt6 REQUIRED COMPONENTS Widgets)

qt_add_plugin(liquidglass-style
    SHARED
    PLUGIN_TYPE styles
    CLASS_NAME LiquidGlassStylePlugin
    liquidglassstyle.cpp)
target_link_libraries(liquidglass-style PRIVATE Qt6::Widgets)
set_target_properties(liquidglass-style PROPERTIES
    LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/plugins/styles)

install(TARGETS liquidglass-style
    LIBRARY DESTINATION ${LIQUIDGLASS_INSTALL_PLUGINDIR}/styles)
