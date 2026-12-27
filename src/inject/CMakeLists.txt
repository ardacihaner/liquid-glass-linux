# Generic Qt plugin: QT_QPA_GENERIC_PLUGINS=liquidglass. Kept out of Qt's
# plugin directory, so it loads only when asked for.
qt_add_plugin(liquidglass-inject
    SHARED
    PLUGIN_TYPE generic
    CLASS_NAME LiquidGlassInjectPlugin
    inject.cpp)
target_link_libraries(liquidglass-inject PRIVATE Qt6::Gui ${CMAKE_DL_LIBS})

set(_plugin_build_dir ${CMAKE_BINARY_DIR}/plugins)
set_target_properties(liquidglass-inject PROPERTIES
    LIBRARY_OUTPUT_DIRECTORY ${_plugin_build_dir}/generic)

# The installed plugin uses the installed fonts; the build-tree one the sources.
target_compile_definitions(liquidglass-inject PRIVATE
    LIQUIDGLASS_FONT_DIR="${CMAKE_INSTALL_PREFIX}/${LIQUIDGLASS_INSTALL_DATADIR}/fonts")

install(TARGETS liquidglass-inject
    LIBRARY DESTINATION ${LIQUIDGLASS_INSTALL_PLUGINDIR}/generic)
