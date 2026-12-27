// A catalog of Apple Human Interface Guidelines components in Liquid Glass:
// the LiquidGlass module and the LiquidGlass.Controls style, page by page.
//
//   liquidglass-catalog [--page NAME] [--appearance auto|light|dark]
//                       [--open alert|sheet|popover|menu] [--image FILE]
//                       [--grab FILE] [--delay MS]

#include <QCommandLineParser>
#include <QFileInfo>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQuickWindow>
#include <QTimer>
#include <QUrl>

#include <LiquidGlass/liquidglass.h>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName("Liquid Glass Catalog");
    QGuiApplication::setDesktopFileName("liquidglass-catalog");
    if (QIcon::themeName().isEmpty() || QIcon::themeName() == "hicolor")
        QIcon::setThemeName("breeze");

    QCommandLineParser parser;
    parser.setApplicationDescription("Apple HIG components in Liquid Glass");
    parser.addHelpOption();
    QCommandLineOption pageOpt("page",
        "Page to show: materials, glass, buttons, toggles, sliders, text, menus, lists, alerts, "
        "typography, color.", "name", "materials");
    QCommandLineOption appearanceOpt("appearance", "Appearance: auto, light or dark.", "name", "auto");
    QCommandLineOption openOpt("open", "Open a presentation: alert, sheet, popover or menu.", "name");
    QCommandLineOption imageOpt("image", "Backdrop image.", "file",
                                "/usr/share/wallpapers/Cascade/contents/images/3840x2160.png");
    QCommandLineOption grabOpt("grab", "Save a screenshot and quit.", "file");
    QCommandLineOption delayOpt("delay", "Delay before the screenshot, in ms.", "ms", "1500");
    parser.addOptions({pageOpt, appearanceOpt, openOpt, imageOpt, grabOpt, delayOpt});
    parser.process(app);

    QQmlApplicationEngine engine;
    LiquidGlass::setup(&engine);
    const QString image = parser.value(imageOpt);
    engine.setInitialProperties({
        {"startPage", parser.value(pageOpt)},
        {"appearance", parser.value(appearanceOpt)},
        {"openOnStart", parser.value(openOpt)},
        {"image", QFileInfo::exists(image) ? QUrl::fromLocalFile(image) : QUrl()},
    });
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.loadFromModule("Catalog", "Main");
    if (engine.rootObjects().isEmpty())
        return 1;

    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().constFirst());
    if (window && parser.isSet(grabOpt)) {
        const QString file = parser.value(grabOpt);
        QTimer::singleShot(parser.value(delayOpt).toInt(), window, [window, file] {
            const QImage img = window->grabWindow();
            if (img.isNull() || !img.save(file)) {
                qCritical("Failed to save screenshot: %s", qPrintable(file));
                QCoreApplication::exit(1);
                return;
            }
            QCoreApplication::quit();
        });
    }
    return app.exec();
}
