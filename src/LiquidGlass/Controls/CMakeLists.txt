# Qt Quick Controls style: QQuickStyle::setStyle("LiquidGlass.Controls") or
# QT_QUICK_CONTROLS_STYLE=LiquidGlass.Controls. Controls it doesn't define
# fall back to Basic.
find_package(Qt6 REQUIRED COMPONENTS Quick QuickControls2)

set_source_files_properties(Theme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

# The plugin is the backing target too: one self-contained library that
# applications load by style name.
qt_add_qml_module(liquidglasscontrols
    URI LiquidGlass.Controls
    VERSION 1.0
    PLUGIN_TARGET liquidglasscontrols
    IMPORTS
        QtQuick.Controls.Basic
    DEPENDENCIES
        QtQuick
        QtQuick.Templates
        LiquidGlass
    QML_FILES
        Theme.qml
        FocusRing.qml
        Checkmark.qml
        Chevron.qml
        GlassPanel.qml
        ApplicationWindow.qml
        Button.qml
        RoundButton.qml
        ToolButton.qml
        CheckBox.qml
        RadioButton.qml
        Switch.qml
        Slider.qml
        ProgressBar.qml
        TextField.qml
        TextArea.qml
        ComboBox.qml
        ItemDelegate.qml
        Menu.qml
        MenuItem.qml
        MenuSeparator.qml
        ToolTip.qml
        Popup.qml
        Dialog.qml
        DialogButtonBox.qml
        TabBar.qml
        TabButton.qml
        ScrollBar.qml
        ScrollIndicator.qml
        Frame.qml
        GroupBox.qml
        Label.qml
        Pane.qml
        Page.qml
        ToolBar.qml
        ToolSeparator.qml
)
target_link_libraries(liquidglasscontrols PRIVATE Qt6::Quick Qt6::QuickControls2)
add_dependencies(liquidglasscontrols liquidglassplugin)

install(TARGETS liquidglasscontrols
    LIBRARY DESTINATION ${LIQUIDGLASS_INSTALL_QMLDIR}/LiquidGlass/Controls)
install(FILES
        ${QT_QML_OUTPUT_DIRECTORY}/LiquidGlass/Controls/qmldir
        ${QT_QML_OUTPUT_DIRECTORY}/LiquidGlass/Controls/liquidglasscontrols.qmltypes
    DESTINATION ${LIQUIDGLASS_INSTALL_QMLDIR}/LiquidGlass/Controls)
# The QML sources too, for qmllint, qmlcachegen and Qt Creator in applications;
# at run time the plugin's compiled copies are used.
file(GLOB _qml_sources ${CMAKE_CURRENT_SOURCE_DIR}/*.qml)
install(FILES ${_qml_sources}
    DESTINATION ${LIQUIDGLASS_INSTALL_QMLDIR}/LiquidGlass/Controls)
