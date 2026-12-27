// SPDX-License-Identifier: MIT
#include "LiquidGlass/liquidglass.h"

#include <QDir>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QQmlEngine>
#include <QQuickWindow>

namespace LiquidGlass {

QString fontFamily()
{
    static const QString family = [] {
        const QStringList families = QFontDatabase::families();
        for (const char *sf : {"SF Pro", "SF Pro Text"}) {
            if (families.contains(QLatin1String(sf)))
                return QString::fromLatin1(sf);
        }
        const int id = QFontDatabase::addApplicationFont(
            QStringLiteral(":/qt/qml/LiquidGlass/fonts/InterVariable.ttf"));
        QFontDatabase::addApplicationFont(
            QStringLiteral(":/qt/qml/LiquidGlass/fonts/InterVariable-Italic.ttf"));
        const QStringList loaded = QFontDatabase::applicationFontFamilies(id);
        if (loaded.isEmpty()) {
            qWarning("LiquidGlass: Failed to load the bundled font");
            return QGuiApplication::font().family();
        }
        return loaded.constFirst();
    }();
    return family;
}

QFont setupGui(QQmlEngine *engine, const SetupOptions &options)
{
    if (!qobject_cast<QGuiApplication *>(QCoreApplication::instance()))
        qWarning("LiquidGlass::setup(): Create the QGuiApplication first");

    if (options.nativeTextRendering)
        QQuickWindow::setTextRenderType(QQuickWindow::NativeTextRendering);

    QFont font = QGuiApplication::font();
    if (options.font) {
        font.setFamilies({fontFamily()});
        if (options.pointSize > 0)
            font.setPointSizeF(options.pointSize);
        if (options.appleRendering) {
            font.setHintingPreference(QFont::PreferNoHinting);
            font.setStyleStrategy(QFont::StyleStrategy(font.styleStrategy() | QFont::NoSubpixelAntialias));
        }
        QGuiApplication::setFont(font);
    }

#ifdef LIQUIDGLASS_QML_IMPORT_DIR
    if (engine && QDir(QStringLiteral(LIQUIDGLASS_QML_IMPORT_DIR "/LiquidGlass")).exists())
        engine->addImportPath(QStringLiteral(LIQUIDGLASS_QML_IMPORT_DIR));
#else
    Q_UNUSED(engine)
#endif
    return font;
}

} // namespace LiquidGlass
