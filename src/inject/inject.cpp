// SPDX-License-Identifier: MIT
//
// Generic Qt plugin that gives any Qt application the Liquid Glass typography
// and, optionally, widget style:
//
//     QT_PLUGIN_PATH=<plugins> QT_QPA_GENERIC_PLUGINS=liquidglass app
//
// It sets the application font to SF Pro (when installed) or the bundled Inter,
// without hinting and with greyscale antialiasing, and Qt Quick text to native
// rendering. It needs only Qt GUI: Qt Widgets and Qt Quick are used when the
// application has already loaded them.
//
// Environment:
//   LIQUID_GLASS_FONT_DIR     directory with InterVariable*.ttf
//   LIQUID_GLASS_FONT_SIZE    point size of the application font (default:
//                             the platform's)
//   LIQUID_GLASS_NATIVE_TEXT  0 keeps Qt Quick's default text rendering
//   LIQUID_GLASS_WIDGET_STYLE Qt Widgets style to set, such as liquidglass.
//                             Unlike QT_STYLE_OVERRIDE, KDE applications don't
//                             take it as their Qt Quick Controls style too.
//   LIQUID_GLASS_COLOR_SCHEMES directory with LiquidGlassLight.colors and
//                             LiquidGlassDark.colors, the KDE colour schemes
//                             for KDE applications (light or dark following
//                             the system's)

#include <QDir>
#include <QFileInfo>
#include <QEvent>
#include <QFont>
#include <QFontDatabase>
#include <QGenericPlugin>
#include <QGuiApplication>
#include <QPalette>
#include <QStyleHints>
#include <QLoggingCategory>
#include <QPointer>
#include <QTimer>

#include <dlfcn.h>

Q_LOGGING_CATEGORY(lcInject, "liquidglass.inject")

namespace {

// QApplication::setFont(const QFont &, const char *)
using SetWidgetFont = void (*)(const QFont &, const char *);
// QQuickWindow::setTextRenderType(QQuickWindow::TextRenderType)
using SetTextRenderType = void (*)(int);
// QApplication::setStyle(const QString &)
using SetWidgetStyle = QObject *(*)(const QString &);

template <typename F>
F resolve(const char *symbol)
{
    // Only from libraries the application has loaded already.
    return reinterpret_cast<F>(dlsym(RTLD_DEFAULT, symbol));
}

QString registerFonts()
{
    const QStringList families = QFontDatabase::families();
    for (const char *sf : {"SF Pro", "SF Pro Text"}) {
        if (families.contains(QLatin1String(sf)))
            return QString::fromLatin1(sf);
    }
    // Present already when fontconfig is set up by `liquid-glass run`.
    if (families.contains(QLatin1String("Inter Variable")))
        return QStringLiteral("Inter Variable");

    QString dir = qEnvironmentVariable("LIQUID_GLASS_FONT_DIR");
    if (dir.isEmpty())
        dir = QStringLiteral(LIQUIDGLASS_FONT_DIR);
    QString family;
    for (const char *file : {"InterVariable.ttf", "InterVariable-Italic.ttf"}) {
        const int id = QFontDatabase::addApplicationFont(dir + u'/' + QLatin1String(file));
        const QStringList loaded = QFontDatabase::applicationFontFamilies(id);
        if (family.isEmpty() && !loaded.isEmpty())
            family = loaded.constFirst();
    }
    if (family.isEmpty())
        qCWarning(lcInject, "Failed to load fonts: %s", qPrintable(dir));
    return family;
}

class Injector : public QObject
{
public:
    explicit Injector(const QString &family)
        : m_family(family)
    {
        m_size = qEnvironmentVariable("LIQUID_GLASS_FONT_SIZE").toDouble();
        m_style = qEnvironmentVariable("LIQUID_GLASS_WIDGET_STYLE");
        if (!m_family.isEmpty())
            apply();
        // QApplication builds its per-class fonts (menus, title bars, ...)
        // after the generic plugins load, and applications set their style
        // during startup; replace both once it is done.
        QTimer::singleShot(0, this, [this] {
            applyStyle();
            if (!m_family.isEmpty())
                apply();
        });
        // Platform themes reset the font when the system font changes.
        qGuiApp->installEventFilter(this);
    }

protected:
    bool eventFilter(QObject *watched, QEvent *event) override
    {
        if (watched == qGuiApp && event->type() == QEvent::ApplicationFontChange && !m_family.isEmpty()
            && !m_applying && !matches(QGuiApplication::font())) {
            QTimer::singleShot(0, this, &Injector::apply);
        }
        return false;
    }

private:
    bool matches(const QFont &font) const
    {
        return font.families().value(0, font.family()) == m_family
            && font.hintingPreference() == QFont::PreferNoHinting;
    }

    void apply()
    {
        QFont font = QGuiApplication::font();
        font.setFamilies({m_family});
        if (m_size > 0)
            font.setPointSizeF(m_size);
        font.setHintingPreference(QFont::PreferNoHinting);
        font.setStyleStrategy(QFont::StyleStrategy(font.styleStrategy() | QFont::NoSubpixelAntialias));

        m_applying = true;
        static const auto setWidgetFont = resolve<SetWidgetFont>("_ZN12QApplication7setFontERK5QFontPKc");
        if (setWidgetFont && qGuiApp->inherits("QApplication"))
            setWidgetFont(font, nullptr); // also clears the per-class fonts
        else
            QGuiApplication::setFont(font);
        m_applying = false;
    }

    void applyStyle()
    {
        if (m_style.isEmpty() || !qGuiApp->inherits("QApplication"))
            return;
        static const auto setWidgetStyle = resolve<SetWidgetStyle>("_ZN12QApplication8setStyleERK7QString");
        if (!setWidgetStyle || !setWidgetStyle(m_style))
            qCWarning(lcInject, "Failed to set widget style: %s", qPrintable(m_style));
    }

    QString m_family;
    QString m_style;
    qreal m_size = 0;
    bool m_applying = false;
};

} // namespace

class LiquidGlassInjectPlugin : public QGenericPlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QGenericPluginFactoryInterface_iid FILE "inject.json")

public:
    QObject *create(const QString &key, const QString &) override
    {
        if (key.compare(QLatin1String("liquidglass"), Qt::CaseInsensitive) != 0)
            return nullptr;

        if (qEnvironmentVariable("LIQUID_GLASS_NATIVE_TEXT") != QLatin1String("0")) {
            static const auto setTextRenderType =
                resolve<SetTextRenderType>("_ZN12QQuickWindow17setTextRenderTypeENS_14TextRenderTypeE");
            if (setTextRenderType)
                setTextRenderType(1); // QQuickWindow::NativeTextRendering
        }

        // KColorScheme reads the scheme from this property, so KDE
        // applications and Kirigami take the Apple colours too.
        const QString schemes = qEnvironmentVariable("LIQUID_GLASS_COLOR_SCHEMES");
        if (!schemes.isEmpty() && qGuiApp->property("KDE_COLOR_SCHEME_PATH").toString().isEmpty()) {
            const bool dark = QGuiApplication::styleHints()->colorScheme() == Qt::ColorScheme::Dark
                || QGuiApplication::palette().color(QPalette::Window).lightness() < 128;
            const QString path = schemes + QLatin1String(dark ? "/LiquidGlassDark.colors" : "/LiquidGlassLight.colors");
            if (QFileInfo::exists(path))
                qGuiApp->setProperty("KDE_COLOR_SCHEME_PATH", path);
            else
                qCWarning(lcInject, "Failed to load colour scheme: %s", qPrintable(path));
        }

        const QString family = registerFonts();
        qCDebug(lcInject, "Font: %s", qPrintable(family));
        return new Injector(family); // Qt deletes it with the application
    }
};

#include "inject.moc"
