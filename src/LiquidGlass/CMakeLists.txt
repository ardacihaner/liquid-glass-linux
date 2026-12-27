find_package(Qt6 REQUIRED COMPONENTS Quick)

set_source_files_properties(Typography.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(liquidglass
    URI LiquidGlass
    VERSION 1.0
    QML_FILES
        GlassMaterial.qml
        GlassEffect.qml
        LiquidGlass.qml
        GlassContainer.qml
        GlassShape.qml
        GlassContentEffect.qml
        Typography.qml
    RESOURCES
        fonts/InterVariable.ttf
        fonts/InterVariable-Italic.ttf
        fonts/Inter-LICENSE.txt
    SOURCES
        glassregion.h glassregion.cpp
        include/LiquidGlass/liquidglass.h liquidglass.cpp
)

target_link_libraries(liquidglass PUBLIC Qt6::Gui PRIVATE Qt6::Quick)
target_compile_definitions(liquidglass PRIVATE
    LIQUIDGLASS_BUILDING
    LIQUIDGLASS_QML_IMPORT_DIR="${CMAKE_INSTALL_PREFIX}/${LIQUIDGLASS_INSTALL_QMLDIR}")
target_include_directories(liquidglass PUBLIC
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
    $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>)
set_target_properties(liquidglass PROPERTIES
    VERSION ${PROJECT_VERSION}
    SOVERSION ${PROJECT_VERSION_MAJOR})

# Shaders. Qt6ShaderTools' CMake API isn't always packaged (Fedora ships only
# the qsb tool), so call qsb directly.
find_program(QSB_EXECUTABLE qsb
    HINTS "${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS}" /usr/lib64/qt6/bin /usr/lib/qt6/bin
    REQUIRED)

set(_shaders glass.frag blur.frag content.frag)
set(_qsb_files)
foreach(_shader IN LISTS _shaders)
    set(_in  ${CMAKE_CURRENT_SOURCE_DIR}/shaders/${_shader})
    set(_out ${CMAKE_CURRENT_BINARY_DIR}/shaders/${_shader}.qsb)
    add_custom_command(
        OUTPUT ${_out}
        COMMAND ${CMAKE_COMMAND} -E make_directory ${CMAKE_CURRENT_BINARY_DIR}/shaders
        COMMAND ${QSB_EXECUTABLE} --glsl "300 es,330" --hlsl 50 --msl 12 -o ${_out} ${_in}
        DEPENDS ${_in}
        COMMENT "Compiling shader ${_shader}"
        VERBATIM)
    list(APPEND _qsb_files ${_out})
endforeach()

qt_add_resources(liquidglass liquidglass_shaders
    PREFIX /qt/qml/LiquidGlass/shaders
    BASE ${CMAKE_CURRENT_BINARY_DIR}/shaders
    FILES ${_qsb_files})

# Installation: the backing library, the QML module directory, the header and
# the fonts (also used by the liquid-glass tool, outside of the module).
install(TARGETS liquidglass
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR})
install(TARGETS liquidglassplugin
    LIBRARY DESTINATION ${LIQUIDGLASS_INSTALL_QMLDIR}/LiquidGlass)
install(FILES
        ${QT_QML_OUTPUT_DIRECTORY}/LiquidGlass/qmldir
        ${QT_QML_OUTPUT_DIRECTORY}/LiquidGlass/liquidglass.qmltypes
    DESTINATION ${LIQUIDGLASS_INSTALL_QMLDIR}/LiquidGlass)
# The QML sources too, for qmllint, qmlcachegen and Qt Creator in applications;
# at run time the plugin's compiled copies are used.
file(GLOB _qml_sources ${CMAKE_CURRENT_SOURCE_DIR}/*.qml)
install(FILES ${_qml_sources}
    DESTINATION ${LIQUIDGLASS_INSTALL_QMLDIR}/LiquidGlass)
install(DIRECTORY include/LiquidGlass
    DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})
install(FILES fonts/InterVariable.ttf fonts/InterVariable-Italic.ttf fonts/Inter-LICENSE.txt
    DESTINATION ${LIQUIDGLASS_INSTALL_DATADIR}/fonts)

# The plugin finds the backing library next to Qt's, or in our lib directory.
file(RELATIVE_PATH _plugin_to_lib
    /${LIQUIDGLASS_INSTALL_QMLDIR}/LiquidGlass /${CMAKE_INSTALL_LIBDIR})
set_target_properties(liquidglassplugin PROPERTIES
    INSTALL_RPATH "$ORIGIN/${_plugin_to_lib}")
add_subdirectory(Controls)
