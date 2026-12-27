// SPDX-License-Identifier: MIT
#pragma once

#include <QCoreApplication>
#include <QFont>
#include <QString>
#include <QtGlobal>

#include <algorithm>

#ifdef QT_WIDGETS_LIB
#include <QApplication>
#endif
#ifdef QT_QUICKCONTROLS2_LIB
#include <QQuickStyle>
#endif

class QQmlEngine;

#if defined(LIQUIDGLASS_BUILDING)
#define LIQUIDGLASS_EXPORT Q_DECL_EXPORT
#else
#define LIQUIDGLASS_EXPORT Q_DECL_IMPORT
#endif

namespace LiquidGlass {

struct SetupOptions
{
    // The bundled Inter (or SF Pro, when installed) as the application font.
    bool font = true;
    // Point size of the application font; 0 keeps the platform's size.
    qreal pointSize = 0;
    // No hinting and greyscale antialiasing, as on macOS.
    bool appleRendering = true;
    // Qt Quick text with the glyph rasterizer instead of distance fields:
    // crisp at UI sizes, and needed for clean adaptive content on glass.
    bool nativeTextRendering = true;
    // The LiquidGlass.Controls style for Qt Quick Controls, unless the user
    // picks one (QT_QUICK_CONTROLS_STYLE, -style). Needs Qt6::QuickControls2.
    bool controlsStyle = true;
};

// The family of the UI font: "SF Pro" when installed, otherwise the bundled
// Inter. Registers the bundled font on first use.
LIQUIDGLASS_EXPORT QString fontFamily();

// The part of setup() that needs no Qt Widgets; returns the application font.
LIQUIDGLASS_EXPORT QFont setupGui(QQmlEngine *engine, const SetupOptions &options);

// Sets up an application for Liquid Glass. Call it once, after creating the
// Q(Gui)Application and before loading QML:
//
//     QGuiApplication app(argc, argv);
//     QQmlApplicationEngine engine;
//     LiquidGlass::setup(&engine);
//     engine.loadFromModule("App", "Main");
//
// With an engine, it also adds the import path of an installed LiquidGlass
// module, when that is outside Qt's own QML directory. Applications linked to
// Qt Quick Controls get the LiquidGlass.Controls style.
inline void setup(QQmlEngine *engine = nullptr, const SetupOptions &options = {})
{
    const QFont font = setupGui(engine, options);
#ifdef QT_WIDGETS_LIB
    // QApplication::setFont() also drops the per-class fonts (menus, tool
    // buttons, ...) that the platform theme set, so they follow too.
    if (options.font && qobject_cast<QApplication *>(QCoreApplication::instance()))
        QApplication::setFont(font);
#else
    Q_UNUSED(font)
#endif
#ifdef QT_QUICKCONTROLS2_LIB
    // `liquid-glass run` sets org.kde.desktop for Kirigami applications;
    // that isn't the user's choice.
    const bool userStyle = !qEnvironmentVariableIsEmpty("QT_QUICK_CONTROLS_STYLE")
        && !(qEnvironmentVariable("QT_QUICK_CONTROLS_STYLE") == QLatin1String("org.kde.desktop")
             && !qEnvironmentVariableIsEmpty("LIQUID_GLASS_WIDGET_STYLE"));
    if (options.controlsStyle && !userStyle) {
        const QStringList args = QCoreApplication::arguments();
        const bool styleArgument = std::any_of(args.cbegin(), args.cend(), [](const QString &arg) {
            return arg == QLatin1String("-style") || arg.startsWith(QLatin1String("-style="))
                || arg == QLatin1String("--style") || arg.startsWith(QLatin1String("--style="));
        });
        if (!styleArgument)
            QQuickStyle::setStyle(QStringLiteral("LiquidGlass.Controls"));
    }
#endif
}

inline void setup(const SetupOptions &options)
{
    setup(nullptr, options);
}

} // namespace LiquidGlass
