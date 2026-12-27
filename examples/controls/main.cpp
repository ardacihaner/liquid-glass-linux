// Every control of the LiquidGlass.Controls style.
//
//   liquidglass-controls [--dark] [--open menu|combo|dialog] [--image FILE]
//                        [--grab FILE] [--delay MS]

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
    QGuiApplication::setApplicationName("Liquid Glass Controls");
    QGuiApplication::setDesktopFileName("liquidglass-controls");
    if (QIcon::themeName().isEmpty() || QIcon::themeName() == "hicolor")
        QIcon::setThemeName("breeze");

    QCommandLineParser parser;
    parser.addHelpOption();
    QCommandLineOption darkOpt("dark", "Dark appearance.");
    QCommandLineOption openOpt("open", "Open a pop-up: menu, combo or dialog.", "name");
    QCommandLineOption imageOpt("image", "Banner image.", "file",
                                "/usr/share/wallpapers/Cascade/contents/images/3840x2160.png");
    QCommandLineOption grabOpt("grab", "Save a screenshot and quit.", "file");
    QCommandLineOption delayOpt("delay", "Delay before the screenshot, in ms.", "ms", "1200");
    parser.addOptions({darkOpt, openOpt, imageOpt, grabOpt, delayOpt});
    parser.process(app);

    QQmlApplicationEngine engine;
    LiquidGlass::setup(&engine);
    const QString image = parser.value(imageOpt);
    engine.setInitialProperties({
        {"dark", parser.isSet(darkOpt)},
        {"openOnStart", parser.value(openOpt)},
        {"image", QFileInfo::exists(image) ? QUrl::fromLocalFile(image) : QUrl()},
    });
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.loadFromModule("ControlsGallery", "Main");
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
