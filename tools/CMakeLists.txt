# The liquid-glass tool, configured twice: for the build tree (fonts and
# templates from the sources) and for the installation.
set(LG_PLUGIN_DIR ${CMAKE_BINARY_DIR}/plugins)
set(LG_FONT_DIR ${PROJECT_SOURCE_DIR}/src/LiquidGlass/fonts)
set(LG_COLOR_DIR ${PROJECT_SOURCE_DIR}/config/color-schemes)
set(LG_TEMPLATE_DIR ${PROJECT_SOURCE_DIR}/templates)
set(LG_CMAKE_PREFIX "")
set(LG_PREFIX "")
configure_file(liquid-glass.in ${CMAKE_RUNTIME_OUTPUT_DIRECTORY}/liquid-glass
    @ONLY FILE_PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE
                           GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE)

# The installed copy finds its files relative to its own location, so the
# installation can be moved (`cmake --install --prefix`, DESTDIR, packaging).
if(IS_ABSOLUTE "${CMAKE_INSTALL_BINDIR}")
    set(LG_PREFIX ${CMAKE_INSTALL_PREFIX})
else()
    file(RELATIVE_PATH LG_PREFIX ${CMAKE_INSTALL_PREFIX}/${CMAKE_INSTALL_BINDIR} ${CMAKE_INSTALL_PREFIX})
    if(LG_PREFIX STREQUAL "")
        set(LG_PREFIX .)
    endif()
endif()
function(lg_install_path var dir)
    if(IS_ABSOLUTE "${dir}")
        set(${var} "${dir}" PARENT_SCOPE)
    else()
        set(${var} "\${PREFIX}/${dir}" PARENT_SCOPE)
    endif()
endfunction()
lg_install_path(LG_PLUGIN_DIR ${LIQUIDGLASS_INSTALL_PLUGINDIR})
lg_install_path(LG_FONT_DIR ${LIQUIDGLASS_INSTALL_DATADIR}/fonts)
lg_install_path(LG_COLOR_DIR ${LIQUIDGLASS_INSTALL_DATADIR}/color-schemes)
lg_install_path(LG_TEMPLATE_DIR ${LIQUIDGLASS_INSTALL_DATADIR}/templates)
set(LG_CMAKE_PREFIX "\${PREFIX}")
configure_file(liquid-glass.in ${CMAKE_CURRENT_BINARY_DIR}/install/liquid-glass @ONLY)
install(PROGRAMS ${CMAKE_CURRENT_BINARY_DIR}/install/liquid-glass
    DESTINATION ${CMAKE_INSTALL_BINDIR})
install(DIRECTORY ${PROJECT_SOURCE_DIR}/config/color-schemes
    DESTINATION ${LIQUIDGLASS_INSTALL_DATADIR})
