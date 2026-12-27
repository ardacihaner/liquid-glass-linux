#include <QCommandLineParser>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQuickWindow>
#include <QTimer>

#include <LiquidGlass/liquidglass.h>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName("@TITLE@");
    // Desktops without an icon theme setting
    if (QIcon::themeName().isEmpty() || QIcon::themeName() == "hicolor")
        QIcon::setThemeName("breeze");

    QCommandLineParser parser;
    parser.addHelpOption();
    QCommandLineOption grabOpt("grab", "Save a screenshot and quit.", "file");
    QCommandLineOption delayOpt("delay", "Delay before the screenshot, in ms.", "ms", "1500");
    parser.addOptions({grabOpt, delayOpt});
    parser.process(app);

    QQmlApplicationEngine engine;
    // Apple-like typography, native text rendering, the LiquidGlass.Controls
    // style and the module's import path.
    LiquidGlass::setup(&engine);

    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.loadFromModule("App", "Main");
    if (engine.rootObjects().isEmpty())
        return 1;

    // --grab: screenshots for tests (scripts/screenshot.sh in liquid-glass-linux)
    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().constFirst());
    if (window && parser.isSet(grabOpt)) {
        const QString file = parser.value(grabOpt);
        QTimer::singleShot(parser.value(delayOpt).toInt(), window, [window, file] {
            if (!window->grabWindow().save(file)) {
                qCritical("Failed to save screenshot: %s", qPrintable(file));
                QCoreApplication::exit(1);
                return;
            }
            QCoreApplication::quit();
        });
    }
    return app.exec();
}
