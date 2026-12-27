# Pages live in pages/; give that directory a qmldir (Qt 6.8+).
if(QT_KNOWN_POLICY_QTP0004)
    qt_policy(SET QTP0004 NEW)
endif()

qt_add_executable(liquidglass-catalog main.cpp)
qt_add_qml_module(liquidglass-catalog
    URI Catalog
    QML_FILES
        Main.qml
        CatalogPage.qml
        CatalogSection.qml
        FormRow.qml
        GlassButton.qml
        IconTile.qml
        ValueSlider.qml
        pages/MaterialsPage.qml
        pages/GlassControlsPage.qml
        pages/ButtonsPage.qml
        pages/TogglesPage.qml
        pages/SlidersPage.qml
        pages/TextFieldsPage.qml
        pages/MenusPage.qml
        pages/ListsPage.qml
        pages/AlertsPage.qml
        pages/TypographyPage.qml
        pages/ColorsPage.qml)
target_link_libraries(liquidglass-catalog PRIVATE liquidglass Qt6::Quick Qt6::QuickControls2)
add_dependencies(liquidglass-catalog liquidglassplugin liquidglasscontrols)
