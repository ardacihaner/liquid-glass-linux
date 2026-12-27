// Gallery for the LiquidGlass QML module.
//
//   liquidglass-gallery [--images DIR] [--grab FILE] [--delay MS] [--scroll PX]
//                       [--gap PX] [--animate] [--preset NAME] [--lens X,Y]
//                       [--lens-size PX] [--no-panel]
//
// --grab renders the window, saves it to FILE after --delay milliseconds and
// quits; with QT_QPA_PLATFORM=offscreen this needs no display.

#include <QCommandLineParser>
#include <QDirIterator>
#include <QElapsedTimer>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QSGRendererInterface>
#include <QTimer>
#include <QUrl>

#include <LiquidGlass/liquidglass.h>

static QStringList findImages(const QString &dir)
{
    QStringList images;
    QDirIterator it(dir, {"*.jpg", "*.jpeg", "*.png", "*.webp"}, QDir::Files,
                    QDirIterator::Subdirectories | QDirIterator::FollowSymlinks);
    while (it.hasNext() && images.size() < 48) {
        const QString path = it.next();
        // Skip small variants (KDE wallpapers ship many sizes of one image).
        const QFileInfo fi(path);
        if (fi.size() < 150 * 1024)
            continue;
        if (path.contains("/contents/images_dark/"))
            continue;
        images << QUrl::fromLocalFile(path).toString();
    }
    images.sort();
    // One image per wallpaper package.
    QStringList unique;
    QString lastPackage;
    for (const QString &img : std::as_const(images)) {
        const int idx = img.indexOf("/contents/");
        const QString package = idx > 0 ? img.left(idx) : img;
        if (package == lastPackage)
            continue;
        lastPackage = package;
        unique << img;
    }
    return unique;
}

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName("Liquid Glass Gallery");
    QGuiApplication::setDesktopFileName("liquidglass-gallery");
    QQuickStyle::setStyle("Basic");
    if (QIcon::themeName().isEmpty() || QIcon::themeName() == "hicolor")
        QIcon::setThemeName("breeze");

    QCommandLineParser parser;
    parser.addHelpOption();
    QCommandLineOption imagesOpt("images", "Image folder.", "dir", "/usr/share/wallpapers");
    QCommandLineOption grabOpt("grab", "Save a screenshot and quit.", "file");
    QCommandLineOption delayOpt("delay", "Delay before the screenshot, in ms.", "ms", "1500");
    QCommandLineOption scrollOpt("scroll", "Initial scroll position, in px.", "px", "0");
    QCommandLineOption gapOpt("gap", "Gap between the tab bar and the search button, in px.", "px", "12");
    QCommandLineOption animateOpt("animate", "Animate the merging of the tab bar and the search button.");
    QCommandLineOption presetOpt("preset", "Material: regular, clear, frosted, strong or dark.", "name", "regular");
    QCommandLineOption lensOpt("lens", "Lens position.", "x,y");
    QCommandLineOption lensSizeOpt("lens-size", "Lens diameter, in px.", "px", "150");
    QCommandLineOption noPanelOpt("no-panel", "Hide the material panel.");
    parser.addOptions({imagesOpt, grabOpt, delayOpt, scrollOpt, gapOpt, animateOpt,
                       presetOpt, lensOpt, lensSizeOpt, noPanelOpt});
    parser.process(app);

    QQmlApplicationEngine engine;
    LiquidGlass::SetupOptions setupOptions;
    setupOptions.controlsStyle = false; // the gallery draws its own controls on Basic
    LiquidGlass::setup(&engine, setupOptions);
    engine.setInitialProperties({
        {"images", findImages(parser.value(imagesOpt))},
        {"initialScroll", parser.value(scrollOpt).toDouble()},
        {"initialGap", parser.value(gapOpt).toDouble()},
        {"animateMerging", parser.isSet(animateOpt)},
        {"preset", parser.value(presetOpt)},
        {"lensPos", parser.value(lensOpt)},
        {"lensSize", parser.value(lensSizeOpt).toDouble()},
        {"showPanel", !parser.isSet(noPanelOpt)},
    });
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.loadFromModule("Gallery", "Main");
    if (engine.rootObjects().isEmpty())
        return 1;

    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().constFirst());
    if (window && parser.isSet(grabOpt)) {
        const QString file = parser.value(grabOpt);
        QObject::connect(window, &QQuickWindow::sceneGraphInitialized, window, [window] {
            const auto api = window->rendererInterface()->graphicsApi();
            qInfo("Graphics API: %d", int(api));
        }, Qt::DirectConnection);
        QTimer::singleShot(parser.value(delayOpt).toInt(), window, [window, file] {
            const QImage img = window->grabWindow();
            if (img.isNull() || !img.save(file)) {
                qCritical("Failed to save screenshot: %s", qPrintable(file));
                QCoreApplication::exit(1);
                return;
            }
            qInfo("Saved %s (%dx%d)", qPrintable(file), img.width(), img.height());
            QCoreApplication::quit();
        });
    }
    return app.exec();
}
