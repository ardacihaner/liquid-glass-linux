// SPDX-License-Identifier: MIT
//
// Liquid Glass widget style: QT_STYLE_OVERRIDE=liquidglass, or
// QApplication::setStyle("liquidglass"). A proxy over Fusion that draws the
// elements file managers and settings dialogs show most in the macOS 26 look:
// Apple system colours, capsule buttons, rounded fields and selections,
// overlay-like scroll bars and rounded menus.

#include <QAbstractButton>
#include <QAbstractItemView>
#include <QAbstractScrollArea>
#include <QAbstractSpinBox>
#include <tuple>
#include <QApplication>
#include <QComboBox>
#include <QMenu>
#include <QPainter>
#include <QPainterPath>
#include <QProxyStyle>
#include <QStyleFactory>
#include <QStyleOption>
#include <QStylePlugin>
#include <QDialogButtonBox>
#include <QHeaderView>
#include <QGraphicsView>
#include <QTreeView>

namespace {

QColor rgba(int r, int g, int b, qreal a)
{
    QColor c(r, g, b);
    c.setAlphaF(a);
    return c;
}

// Apple system colours, as in LiquidGlass.Controls' Theme.
struct Colors
{
    bool dark;
    QColor accent, accentPressed, accentText;
    QColor label, secondaryLabel, tertiaryLabel;
    QColor fill, secondaryFill, tertiaryFill, quaternaryFill;
    QColor separator, border, control, raised, menu, focusRing, inactiveSelection;

    static Colors of(const QPalette &pal)
    {
        Colors c;
        c.dark = pal.color(QPalette::Window).lightness() < 128;
        const bool d = c.dark;
        c.accent = pal.color(QPalette::Active, QPalette::Highlight);
        c.accentPressed = c.accent.darker(118);
        c.accentText = Qt::white;
        c.label = d ? rgba(255, 255, 255, 0.88) : rgba(0, 0, 0, 0.86);
        c.secondaryLabel = d ? rgba(235, 235, 245, 0.6) : rgba(60, 60, 67, 0.6);
        c.tertiaryLabel = d ? rgba(235, 235, 245, 0.3) : rgba(60, 60, 67, 0.3);
        c.fill = rgba(120, 120, 128, d ? 0.36 : 0.2);
        c.secondaryFill = rgba(120, 120, 128, d ? 0.32 : 0.16);
        c.tertiaryFill = rgba(118, 118, 128, d ? 0.24 : 0.12);
        c.quaternaryFill = rgba(116, 116, 128, d ? 0.18 : 0.08);
        c.separator = d ? rgba(255, 255, 255, 0.12) : rgba(0, 0, 0, 0.1);
        c.border = d ? rgba(255, 255, 255, 0.16) : rgba(0, 0, 0, 0.16);
        c.control = d ? QColor(0x2c, 0x2c, 0x2e) : QColor(Qt::white);
        c.raised = d ? QColor(0x63, 0x63, 0x66) : QColor(Qt::white);
        c.menu = d ? QColor(0x28, 0x28, 0x2b) : QColor(0xfa, 0xfa, 0xfc);
        c.focusRing = c.accent;
        c.focusRing.setAlphaF(0.45);
        c.inactiveSelection = d ? QColor(0x46, 0x46, 0x49) : QColor(0xdc, 0xdc, 0xe0);
        return c;
    }
};

void roundedRect(QPainter *p, const QRectF &r, qreal radius, const QBrush &brush, const QPen &pen = Qt::NoPen)
{
    p->save();
    p->setRenderHint(QPainter::Antialiasing);
    p->setPen(pen);
    p->setBrush(brush);
    p->drawRoundedRect(r, radius, radius);
    p->restore();
}

void checkMark(QPainter *p, const QRectF &r, const QColor &color, qreal width = 1.8)
{
    p->save();
    p->setRenderHint(QPainter::Antialiasing);
    p->setPen(QPen(color, width, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    p->setBrush(Qt::NoBrush);
    QPainterPath path;
    path.moveTo(r.left() + r.width() * 0.12, r.top() + r.height() * 0.55);
    path.lineTo(r.left() + r.width() * 0.4, r.top() + r.height() * 0.83);
    path.lineTo(r.left() + r.width() * 0.9, r.top() + r.height() * 0.17);
    p->drawPath(path);
    p->restore();
}

// A thin chevron centred in r.
void chevron(QPainter *p, const QRectF &r, Qt::ArrowType dir, const QColor &color, qreal size = 4.0, qreal width = 1.5)
{
    p->save();
    p->setRenderHint(QPainter::Antialiasing);
    p->setPen(QPen(color, width, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    const QPointF c = r.center();
    const qreal s = size, h = size / 2;
    QPolygonF poly;
    switch (dir) {
    case Qt::DownArrow: poly << QPointF(c.x() - s, c.y() - h) << QPointF(c.x(), c.y() + h) << QPointF(c.x() + s, c.y() - h); break;
    case Qt::UpArrow: poly << QPointF(c.x() - s, c.y() + h) << QPointF(c.x(), c.y() - h) << QPointF(c.x() + s, c.y() + h); break;
    case Qt::LeftArrow: poly << QPointF(c.x() + h, c.y() - s) << QPointF(c.x() - h, c.y()) << QPointF(c.x() + h, c.y() + s); break;
    default: poly << QPointF(c.x() - h, c.y() - s) << QPointF(c.x() + h, c.y()) << QPointF(c.x() - h, c.y() + s); break;
    }
    p->drawPolyline(poly);
    p->restore();
}

bool isInDock(const QWidget *w)
{
    for (const QWidget *p = w; p && !p->isWindow(); p = p->parentWidget())
        if (p->inherits("QDockWidget"))
            return true;
    return false;
}

bool isInMenu(const QWidget *w)
{
    return qobject_cast<const QMenu *>(w);
}

class LiquidGlassStyle : public QProxyStyle
{
public:
    LiquidGlassStyle()
        : QProxyStyle(QStyleFactory::create(QStringLiteral("Fusion")))
    {
        setObjectName(QStringLiteral("liquidglass"));
    }

    QString name() const { return QStringLiteral("liquidglass"); }

    // ------------------------------------------------------------- palette

    QPalette standardPalette() const override
    {
        QPalette pal = QProxyStyle::standardPalette();
        const_cast<LiquidGlassStyle *>(this)->polish(pal);
        return pal;
    }

    void polish(QPalette &pal) override
    {
        const bool dark = pal.color(QPalette::Window).lightness() < 128;
        const QColor accent = dark ? QColor(0x0a, 0x84, 0xff) : QColor(0x00, 0x7a, 0xff);
        const QColor text = dark ? QColor(0xe4, 0xe4, 0xe6) : QColor(0x1d, 0x1d, 0x1f);
        const QColor disabledText = dark ? QColor(0x6e, 0x6e, 0x73) : QColor(0xb0, 0xb0, 0xb5);
        auto set = [&](QPalette::ColorRole role, const QColor &c, const QColor &disabled = QColor()) {
            pal.setColor(QPalette::Active, role, c);
            pal.setColor(QPalette::Inactive, role, c);
            pal.setColor(QPalette::Disabled, role, disabled.isValid() ? disabled : c);
        };
        set(QPalette::Window, dark ? QColor(0x1c, 0x1c, 0x1e) : QColor(0xf5, 0xf5, 0xf7));
        set(QPalette::WindowText, text, disabledText);
        set(QPalette::Base, dark ? QColor(0x1e, 0x1e, 0x20) : QColor(Qt::white));
        set(QPalette::AlternateBase, dark ? QColor(0x25, 0x25, 0x27) : QColor(0xf5, 0xf5, 0xf7));
        set(QPalette::Text, text, disabledText);
        set(QPalette::Button, dark ? QColor(0x3a, 0x3a, 0x3c) : QColor(Qt::white));
        set(QPalette::ButtonText, text, disabledText);
        set(QPalette::BrightText, Qt::white);
        set(QPalette::Highlight, accent, dark ? QColor(0x46, 0x46, 0x49) : QColor(0xdc, 0xdc, 0xe0));
        set(QPalette::HighlightedText, Qt::white, disabledText);
        // Unfocused windows: grey selection, as on macOS
        pal.setColor(QPalette::Inactive, QPalette::Highlight, dark ? QColor(0x46, 0x46, 0x49) : QColor(0xdc, 0xdc, 0xe0));
        pal.setColor(QPalette::Inactive, QPalette::HighlightedText, text);
        set(QPalette::Link, accent);
        set(QPalette::LinkVisited, accent.darker(130));
        set(QPalette::PlaceholderText, dark ? QColor(0x8e, 0x8e, 0x93) : QColor(0xa1, 0xa1, 0xa6));
        set(QPalette::ToolTipBase, dark ? QColor(0x2c, 0x2c, 0x2e) : QColor(Qt::white));
        set(QPalette::ToolTipText, text);
        set(QPalette::Light, dark ? QColor(0x48, 0x48, 0x4a) : QColor(Qt::white));
        set(QPalette::Midlight, dark ? QColor(0x3a, 0x3a, 0x3c) : QColor(0xec, 0xec, 0xf0));
        set(QPalette::Mid, dark ? QColor(0x63, 0x63, 0x66) : QColor(0xc7, 0xc7, 0xcc));
        set(QPalette::Dark, QColor(0x8e, 0x8e, 0x93));
        set(QPalette::Shadow, Qt::black);
        set(QPalette::Accent, accent);
    }

    // KDE applications set their colour scheme as an explicit application
    // palette, which styles never polish. Apply the Apple colours on top,
    // keeping light or dark from the colour scheme.
    void polish(QApplication *app) override
    {
        QProxyStyle::polish(app);
        app->installEventFilter(this);
        applyApplicationPalette();
    }

    void unpolish(QApplication *app) override
    {
        app->removeEventFilter(this);
        QProxyStyle::unpolish(app);
    }

    bool eventFilter(QObject *o, QEvent *e) override
    {
        if (o == qApp && e->type() == QEvent::ApplicationPaletteChange && !m_applyingPalette)
            QMetaObject::invokeMethod(this, [this] { applyApplicationPalette(); }, Qt::QueuedConnection);
        if (e->type() == QEvent::PaletteChange && o->inherits("KItemListContainerViewport"))
            tintSelection(static_cast<QWidget *>(o));
        return QProxyStyle::eventFilter(o, e);
    }

    void applyApplicationPalette()
    {
        if (!qApp || QApplication::style() != this && QApplication::style()->proxy() != this)
            return;
        QPalette pal = QApplication::palette();
        polish(pal);
        if (pal == QApplication::palette())
            return;
        m_applyingPalette = true;
        QApplication::setPalette(pal);
        m_applyingPalette = false;
    }

    static void tintSelection(QWidget *view)
    {
        QPalette pal = view->palette();
        if (pal.color(QPalette::Active, QPalette::HighlightedText) == pal.color(QPalette::Active, QPalette::Text))
            return; // already tinted
        const QColor accent = QApplication::palette().color(QPalette::Active, QPalette::Highlight);
        for (auto group : {QPalette::Active, QPalette::Inactive}) {
            const QColor base = pal.color(group, QPalette::Base);
            const qreal a = (group == QPalette::Active ? 0.25 : 0.12) * (base.lightness() < 128 ? 1.5 : 1.0);
            pal.setColor(group, QPalette::Highlight,
                         QColor::fromRgbF(base.redF() + (accent.redF() - base.redF()) * a,
                                          base.greenF() + (accent.greenF() - base.greenF()) * a,
                                          base.blueF() + (accent.blueF() - base.blueF()) * a));
            pal.setColor(group, QPalette::HighlightedText, pal.color(group, QPalette::Text));
        }
        view->setPalette(pal);
    }

    void polish(QWidget *w) override
    {
        QProxyStyle::polish(w);
        // Rounded corners need a transparent window behind them.
        if (w->isWindow() && (qobject_cast<QMenu *>(w) || w->inherits("QTipLabel")
                              || w->inherits("QComboBoxPrivateContainer"))) {
            w->setAttribute(Qt::WA_TranslucentBackground);
        }
        if (auto *view = qobject_cast<QAbstractItemView *>(w)) {
            if (view->parentWidget() && view->parentWidget()->inherits("QComboBoxPrivateContainer")) {
                view->viewport()->setAutoFillBackground(false);
                view->setFrameShape(QFrame::NoFrame);
            }
        }
        if (qobject_cast<QAbstractButton *>(w) || qobject_cast<QComboBox *>(w) || w->inherits("QTabBar")
            || w->inherits("QScrollBar") || w->inherits("QSlider") || w->inherits("QMenuBar")
            || w->inherits("QLineEdit") || w->inherits("QHeaderView")) {
            w->setAttribute(Qt::WA_Hover);
        }
        // Sidebars (item views in dock widgets, such as Places) blend with the window.
        if (auto *view = qobject_cast<QAbstractItemView *>(w); view && isInDock(view)) {
            view->viewport()->setBackgroundRole(QPalette::Window);
            view->setFrameShape(QFrame::NoFrame);
        }
        // Dolphin's file views (a QGraphicsScene): a tinted selection with
        // normal text, so blue folder icons stay visible in icon mode.
        // KItemListView takes its palette from the scene's first view, and
        // Dolphin replaces that view's palette, so keep it tinted.
        if (qobject_cast<QGraphicsView *>(w) && w->inherits("KItemListContainerViewport")) {
            w->installEventFilter(this);
            tintSelection(w);
        }
        if (w->inherits("QHeaderView"))
            w->setBackgroundRole(QPalette::Base);
        if (auto *area = qobject_cast<QAbstractItemView *>(w))
            area->viewport()->setAttribute(Qt::WA_Hover);
    }

    // ---------------------------------------------------------- primitives

    void drawPrimitive(PrimitiveElement pe, const QStyleOption *opt, QPainter *p, const QWidget *w) const override
    {
        const Colors c = Colors::of(opt->palette);
        const bool enabled = opt->state & State_Enabled;
        const bool hover = enabled && (opt->state & State_MouseOver);
        const bool sunken = opt->state & (State_Sunken | State_On);
        const QRectF r = QRectF(opt->rect);

        switch (pe) {
        case PE_PanelButtonCommand: {
            const auto *b = qstyleoption_cast<const QStyleOptionButton *>(opt);
            const bool isDefault = b && (b->features & QStyleOptionButton::DefaultButton);
            const bool flat = b && (b->features & QStyleOptionButton::Flat);
            const QRectF br = r.adjusted(1, 1.5, -1, -1.5);
            QColor fill = isDefault && enabled ? ((opt->state & State_Sunken) ? c.accentPressed : c.accent)
                : (opt->state & State_Sunken) ? c.fill
                : (opt->state & State_On) ? c.fill
                : flat ? (hover ? c.quaternaryFill : QColor(Qt::transparent))
                : hover ? blend(c.secondaryFill, c.quaternaryFill) : c.secondaryFill;
            if (!enabled && !flat)
                fill.setAlphaF(fill.alphaF() * 0.6);
            // Capsules at control height; larger buttons (calculator keys) get
            // rounded rectangles instead of ovals.
            const qreal radius = br.height() <= 36 ? qMin(br.height(), br.width()) / 2 : 12.0;
            roundedRect(p, br, radius, fill);
            if ((opt->state & State_HasFocus) && (opt->state & State_KeyboardFocusChange))
                roundedRect(p, br.adjusted(-0.5, -0.5, 0.5, 0.5), radius, Qt::NoBrush, QPen(c.focusRing, 2.5));
            return;
        }
        case PE_FrameDefaultButton:
        case PE_FrameFocusRect:
        case PE_FrameButtonBevel:
        case PE_FrameButtonTool:
        case PE_PanelToolBar:
        case PE_PanelMenuBar:
        case PE_PanelStatusBar:
        case PE_FrameStatusBarItem:
        case PE_FrameTabBarBase:
        case PE_IndicatorToolBarHandle:
        case PE_FrameDockWidget:
        case PE_FrameMenu:
            return;
        case PE_PanelButtonTool: {
            if ((opt->state & State_AutoRaise) && !hover && !sunken)
                return;
            const QRectF br = r.adjusted(1, 1, -1, -1);
            const QColor fill = (opt->state & State_Sunken) ? c.fill : (opt->state & State_On) ? c.secondaryFill : c.quaternaryFill;
            roundedRect(p, br, qMin(qMin(br.height(), br.width()) / 2, 9.0), fill);
            return;
        }
        case PE_IndicatorCheckBox:
        case PE_IndicatorItemViewItemCheck: {
            const bool on = opt->state & State_On;
            const bool partial = opt->state & State_NoChange;
            if (isInMenu(w)) {
                // Menus show a bare check mark
                if (on)
                    checkMark(p, centered(r, 10, 9), opt->palette.color(QPalette::ButtonText), 1.6);
                return;
            }
            const QRectF box = centered(r, 16, 16).adjusted(0.5, 0.5, -0.5, -0.5);
            if (on || partial) {
                roundedRect(p, box, 4.5, (opt->state & State_Sunken) ? c.accentPressed : c.accent);
                if (partial)
                    roundedRect(p, centered(box, 8, 2), 1, Qt::white);
                else
                    checkMark(p, centered(box, 10, 9), Qt::white);
            } else {
                roundedRect(p, box, 4.5, (opt->state & State_Sunken) ? c.fill : c.control, QPen(c.border, 1));
            }
            if (!enabled)
                roundedRect(p, box, 4.5, withAlpha(opt->palette.color(QPalette::Window), 0.45));
            return;
        }
        case PE_IndicatorRadioButton: {
            const bool on = opt->state & State_On;
            if (isInMenu(w)) {
                if (on)
                    roundedRect(p, centered(r, 6, 6), 3, opt->palette.color(QPalette::ButtonText));
                return;
            }
            const QRectF box = centered(r, 16, 16).adjusted(0.5, 0.5, -0.5, -0.5);
            if (on) {
                roundedRect(p, box, 8, (opt->state & State_Sunken) ? c.accentPressed : c.accent);
                roundedRect(p, centered(box, 6, 6), 3, Qt::white);
            } else {
                roundedRect(p, box, 8, (opt->state & State_Sunken) ? c.fill : c.control, QPen(c.border, 1));
            }
            return;
        }
        case PE_IndicatorMenuCheckMark:
            checkMark(p, centered(r, 10, 9), opt->palette.color(QPalette::ButtonText), 1.6);
            return;
        case PE_PanelLineEdit: {
            const auto *f = qstyleoption_cast<const QStyleOptionFrame *>(opt);
            if (f && f->lineWidth <= 0) { // inside a combo or spin box
                return;
            }
            const QRectF fr = r.adjusted(1.5, 1.5, -1.5, -1.5);
            const bool focus = opt->state & State_HasFocus;
            if (focus)
                roundedRect(p, fr, 8, Qt::NoBrush, QPen(c.focusRing, 3));
            roundedRect(p, fr, 7, opt->palette.brush(QPalette::Base), QPen(focus ? c.accent : c.border, 1));
            return;
        }
        case PE_FrameLineEdit:
            return;
        case PE_PanelItemViewRow: {
            const auto *v = qstyleoption_cast<const QStyleOptionViewItem *>(opt);
            if (v && (v->features & QStyleOptionViewItem::Alternate))
                p->fillRect(opt->rect, opt->palette.brush(QPalette::AlternateBase));
            // Tree views draw the branch area separately: start the selection pill there.
            if ((opt->state & State_Selected) && qobject_cast<const QTreeView *>(w)
                && proxy()->styleHint(SH_ItemView_ShowDecorationSelected, opt, w)) {
                p->save();
                p->setClipRect(opt->rect);
                drawSelection(p, QRectF(opt->rect), QStyleOptionViewItem::Beginning, selectionColor(opt, c));
                p->restore();
            }
            return;
        }
        case PE_PanelItemViewItem: {
            const auto *v = qstyleoption_cast<const QStyleOptionViewItem *>(opt);
            const bool selected = opt->state & State_Selected;
            if (v && v->backgroundBrush.style() != Qt::NoBrush)
                p->fillRect(opt->rect, v->backgroundBrush);
            if (!selected && !hover)
                return;
            auto pos = v ? v->viewItemPosition : QStyleOptionViewItem::OnlyOne;
            // Continues the pill started in the branch area (see PE_PanelItemViewRow)
            if (selected && v) {
                if (const auto *tree = qobject_cast<const QTreeView *>(w)) {
                    if (v->index.column() == tree->header()->logicalIndex(0)
                        && opt->rect.left() > tree->columnViewportPosition(v->index.column()) + 1
                        && proxy()->styleHint(SH_ItemView_ShowDecorationSelected, opt, w)) {
                        if (pos == QStyleOptionViewItem::OnlyOne)
                            pos = QStyleOptionViewItem::End;
                        else if (pos == QStyleOptionViewItem::Beginning)
                            pos = QStyleOptionViewItem::Middle;
                    }
                }
            }
            p->save();
            p->setClipRect(opt->rect);
            QColor fill = selected ? selectionColor(opt, c) : c.quaternaryFill;
            // Dolphin passes the viewport; the tinted palette is on its parent view.
            if (selected && w && w->parentWidget() && w->parentWidget()->inherits("KItemListContainerViewport"))
                fill = w->parentWidget()->palette().color((opt->state & State_Active) ? QPalette::Active : QPalette::Inactive, QPalette::Highlight);
            drawSelection(p, QRectF(opt->rect), pos, fill);
            p->restore();
            return;
        }
        case PE_PanelMenu: {
            const bool rounded = w && w->testAttribute(Qt::WA_TranslucentBackground);
            const QRectF mr = r.adjusted(0.5, 0.5, -0.5, -0.5);
            roundedRect(p, mr, rounded ? 11 : 0, c.menu, QPen(c.border, 1));
            return;
        }
        case PE_PanelTipLabel: {
            const bool rounded = w && w->testAttribute(Qt::WA_TranslucentBackground);
            roundedRect(p, r.adjusted(0.5, 0.5, -0.5, -0.5), rounded ? 7 : 0, opt->palette.brush(QPalette::ToolTipBase), QPen(c.border, 1));
            return;
        }
        case PE_FrameGroupBox:
            roundedRect(p, r.adjusted(0.5, 0.5, -0.5, -0.5), 10, c.dark ? rgba(255, 255, 255, 0.04) : rgba(255, 255, 255, 0.6), QPen(c.separator, 1));
            return;
        case PE_FrameTabWidget:
            roundedRect(p, r.adjusted(0.5, 0.5, -0.5, -0.5), 10, Qt::NoBrush, QPen(c.separator, 1));
            return;
        case PE_Frame:
        case PE_FrameWindow: {
            p->save();
            p->setPen(c.separator);
            p->setBrush(Qt::NoBrush);
            p->drawRect(opt->rect.adjusted(0, 0, -1, -1));
            p->restore();
            return;
        }
        case PE_IndicatorToolBarSeparator: {
            p->save();
            p->setPen(c.separator);
            if (opt->state & State_Horizontal) {
                const int x = opt->rect.center().x();
                p->drawLine(x, opt->rect.top() + opt->rect.height() / 4, x, opt->rect.bottom() - opt->rect.height() / 4);
            } else {
                const int y = opt->rect.center().y();
                p->drawLine(opt->rect.left() + 4, y, opt->rect.right() - 4, y);
            }
            p->restore();
            return;
        }
        case PE_IndicatorArrowDown:
        case PE_IndicatorArrowUp:
        case PE_IndicatorArrowLeft:
        case PE_IndicatorArrowRight: {
            const Qt::ArrowType dir = pe == PE_IndicatorArrowDown ? Qt::DownArrow : pe == PE_IndicatorArrowUp ? Qt::UpArrow
                : pe == PE_IndicatorArrowLeft ? Qt::LeftArrow : Qt::RightArrow;
            QColor col = opt->palette.color(enabled ? QPalette::Active : QPalette::Disabled, QPalette::ButtonText);
            chevron(p, r, dir, col, qBound(2.5, qMin(r.width(), r.height()) / 4, 4.0));
            return;
        }
        case PE_IndicatorBranch: {
            if (!(opt->state & State_Children))
                return;
            const QColor col = (opt->state & State_Selected) && (opt->state & State_Active)
                ? opt->palette.color(QPalette::HighlightedText) : c.secondaryLabel;
            chevron(p, r, (opt->state & State_Open) ? Qt::DownArrow : (opt->direction == Qt::RightToLeft ? Qt::LeftArrow : Qt::RightArrow), col, 3.5);
            return;
        }
        case PE_IndicatorHeaderArrow:
            if (const auto *h = qstyleoption_cast<const QStyleOptionHeader *>(opt)) {
                chevron(p, r, h->sortIndicator == QStyleOptionHeader::SortUp ? Qt::UpArrow : Qt::DownArrow, c.secondaryLabel, 3.5);
                return;
            }
            break;
        case PE_PanelScrollAreaCorner:
            p->fillRect(opt->rect, opt->palette.brush(QPalette::Base));
            return;
        default:
            break;
        }
        QProxyStyle::drawPrimitive(pe, opt, p, w);
    }

    // ------------------------------------------------------------ controls

    void drawControl(ControlElement ce, const QStyleOption *opt, QPainter *p, const QWidget *w) const override
    {
        const Colors c = Colors::of(opt->palette);
        const bool enabled = opt->state & State_Enabled;
        const bool hover = enabled && (opt->state & State_MouseOver);

        switch (ce) {
        case CE_PushButtonLabel:
            if (const auto *b = qstyleoption_cast<const QStyleOptionButton *>(opt)) {
                QStyleOptionButton copy(*b);
                if ((b->features & QStyleOptionButton::DefaultButton) && enabled)
                    copy.palette.setColor(QPalette::ButtonText, Qt::white);
                copy.state &= ~(State_Sunken | State_On); // no shifted label
                QProxyStyle::drawControl(ce, &copy, p, w);
                return;
            }
            break;
        case CE_MenuItem:
            if (const auto *mi = qstyleoption_cast<const QStyleOptionMenuItem *>(opt)) {
                if (mi->menuItemType == QStyleOptionMenuItem::Separator && mi->text.isEmpty()) {
                    const int y = mi->rect.center().y();
                    p->fillRect(QRect(mi->rect.left() + 10, y, mi->rect.width() - 20, 1), c.separator);
                    return;
                }
                QStyleOptionMenuItem copy(*mi);
                if ((mi->state & State_Selected) && enabled) {
                    roundedRect(p, QRectF(mi->rect).adjusted(0, 0.5, 0, -0.5), 5.5, c.accent);
                    copy.state &= ~State_Selected;
                    for (auto role : {QPalette::Text, QPalette::WindowText, QPalette::ButtonText, QPalette::HighlightedText})
                        copy.palette.setColor(role, Qt::white);
                }
                QProxyStyle::drawControl(ce, &copy, p, w);
                return;
            }
            break;
        case CE_MenuBarItem:
            if (const auto *mi = qstyleoption_cast<const QStyleOptionMenuItem *>(opt)) {
                if (mi->state & (State_Selected | State_Sunken))
                    roundedRect(p, QRectF(mi->rect).adjusted(1, 2, -1, -2), 6, (mi->state & State_Sunken) ? c.fill : c.quaternaryFill);
                const int flags = Qt::AlignCenter | Qt::TextShowMnemonic | Qt::TextDontClip | Qt::TextSingleLine
                    | (proxy()->styleHint(SH_UnderlineShortcut, mi, w) ? 0 : Qt::TextHideMnemonic);
                proxy()->drawItemText(p, mi->rect, flags, mi->palette, enabled, mi->text, QPalette::WindowText);
                return;
            }
            break;
        case CE_MenuBarEmptyArea:
        case CE_ToolBar:
            return;
        case CE_TabBarTabShape:
            if (const auto *tab = qstyleoption_cast<const QStyleOptionTab *>(opt)) {
                const QRectF tr = QRectF(tab->rect).adjusted(2, 3, -2, -3);
                if (tab->state & State_Selected)
                    roundedRect(p, tr, 7, c.dark ? c.fill : c.raised, QPen(c.separator, 1));
                else if (hover)
                    roundedRect(p, tr, 7, c.quaternaryFill);
                return;
            }
            break;
        case CE_HeaderSection: {
            // A short separator on the trailing edge only
            p->save();
            p->setPen(c.separator);
            const QRect hr = opt->rect;
            p->drawLine(hr.right(), hr.top() + 4, hr.right(), hr.bottom() - 4);
            p->restore();
            return;
        }
        case CE_HeaderEmptyArea:
            return;
        case CE_Splitter: {
            p->save();
            p->setPen(c.separator);
            const QRect sr = opt->rect;
            if (opt->state & State_Horizontal)
                p->drawLine(sr.center().x(), sr.top(), sr.center().x(), sr.bottom());
            else
                p->drawLine(sr.left(), sr.center().y(), sr.right(), sr.center().y());
            p->restore();
            return;
        }
        case CE_ProgressBarGroove: {
            const QRectF g = centeredBar(opt);
            roundedRect(p, g, g.height() / 2, c.fill);
            return;
        }
        case CE_ProgressBarContents:
            if (const auto *pb = qstyleoption_cast<const QStyleOptionProgressBar *>(opt)) {
                if (pb->minimum >= pb->maximum)
                    break; // busy: Fusion's animation
                const QRectF g = centeredBar(opt);
                const qreal f = qreal(pb->progress - pb->minimum) / (pb->maximum - pb->minimum);
                QRectF fr = g;
                fr.setWidth(g.width() * qBound(0.0, f, 1.0));
                if (pb->invertedAppearance)
                    fr.moveRight(g.right());
                if (fr.width() > 0)
                    roundedRect(p, fr, g.height() / 2, c.accent);
                return;
            }
            break;
        case CE_ScrollBarAddLine:
        case CE_ScrollBarSubLine:
        case CE_ScrollBarAddPage:
        case CE_ScrollBarSubPage:
            return;
        default:
            break;
        }
        QProxyStyle::drawControl(ce, opt, p, w);
    }

    void drawComplexControl(ComplexControl cc, const QStyleOptionComplex *opt, QPainter *p, const QWidget *w) const override
    {
        const Colors c = Colors::of(opt->palette);
        const bool enabled = opt->state & State_Enabled;
        const bool hover = enabled && (opt->state & State_MouseOver);

        switch (cc) {
        case CC_ComboBox:
            if (const auto *cb = qstyleoption_cast<const QStyleOptionComboBox *>(opt)) {
                const QRectF br = QRectF(cb->rect).adjusted(1, 1.5, -1, -1.5);
                const bool down = cb->state & State_Sunken;
                if (cb->editable) {
                    const bool focus = cb->state & State_HasFocus;
                    if (focus)
                        roundedRect(p, br.adjusted(0.5, 0, -0.5, 0), 8, Qt::NoBrush, QPen(c.focusRing, 3));
                    roundedRect(p, br.adjusted(0.5, 0, -0.5, 0), 7, cb->palette.brush(QPalette::Base), QPen(focus ? c.accent : c.border, 1));
                } else if (cb->frame) {
                    roundedRect(p, br, br.height() / 2, down ? c.fill : hover ? blend(c.secondaryFill, c.quaternaryFill) : c.secondaryFill);
                }
                const QRect ar = proxy()->subControlRect(CC_ComboBox, cb, SC_ComboBoxArrow, w);
                const QColor col = cb->palette.color(enabled ? QPalette::Active : QPalette::Disabled, QPalette::ButtonText);
                if (cb->editable) {
                    chevron(p, ar, Qt::DownArrow, col, 3.5);
                } else {
                    const QPointF ctr = QRectF(ar).center();
                    chevron(p, QRectF(ctr.x() - 5, ctr.y() - 6.5, 10, 6), Qt::UpArrow, col, 3.2, 1.4);
                    chevron(p, QRectF(ctr.x() - 5, ctr.y() + 0.5, 10, 6), Qt::DownArrow, col, 3.2, 1.4);
                }
                return;
            }
            break;
        case CC_ToolButton:
            if (const auto *tb = qstyleoption_cast<const QStyleOptionToolButton *>(opt); tb && isToolBarButton(w)) {
                // macOS 26 toolbars: every item sits on a raised glass capsule
                const bool down = (tb->state & (State_Sunken | State_On)) && enabled;
                const QRectF br = QRectF(tb->rect).adjusted(1.5, 2, -1.5, -2);
                const qreal radius = br.height() / 2;
                roundedRect(p, br.translated(0, 1), radius, rgba(0, 0, 0, c.dark ? 0.35 : 0.07));
                QColor fill = c.dark ? QColor(0x3a, 0x3a, 0x3c) : QColor(Qt::white);
                if (down)
                    fill = c.dark ? QColor(0x55, 0x55, 0x58) : QColor(0xe2, 0xe2, 0xe6);
                else if (hover)
                    fill = c.dark ? QColor(0x46, 0x46, 0x49) : QColor(0xf0, 0xf0, 0xf3);
                roundedRect(p, br, radius, fill, QPen(c.dark ? rgba(255, 255, 255, 0.1) : rgba(0, 0, 0, 0.07), 1));
                QStyleOptionToolButton copy(*tb);
                copy.state &= ~(State_MouseOver | State_Sunken | State_On | State_Raised);
                copy.state |= State_AutoRaise;
                copy.activeSubControls = SC_None;
                QProxyStyle::drawComplexControl(cc, &copy, p, w);
                return;
            }
            break;
        case CC_SpinBox:
            if (const auto *sb = qstyleoption_cast<const QStyleOptionSpinBox *>(opt)) {
                const QRectF fr = QRectF(sb->rect).adjusted(1.5, 1.5, -1.5, -1.5);
                const bool focus = sb->state & State_HasFocus;
                if (sb->frame) {
                    if (focus)
                        roundedRect(p, fr, 8, Qt::NoBrush, QPen(c.focusRing, 3));
                    roundedRect(p, fr, 7, sb->palette.brush(QPalette::Base), QPen(focus ? c.accent : c.border, 1));
                }
                if (sb->buttonSymbols == QAbstractSpinBox::NoButtons)
                    return;
                for (auto [sc, dir, flag] : {std::tuple{SC_SpinBoxUp, Qt::UpArrow, QAbstractSpinBox::StepUpEnabled},
                                             std::tuple{SC_SpinBoxDown, Qt::DownArrow, QAbstractSpinBox::StepDownEnabled}}) {
                    const QRect br = proxy()->subControlRect(CC_SpinBox, sb, sc, w);
                    const bool on = enabled && (sb->stepEnabled & flag);
                    if (on && (sb->activeSubControls & sc) && (sb->state & State_Sunken))
                        roundedRect(p, QRectF(br).adjusted(1, 0.5, -1, -0.5), 4, c.fill);
                    const QColor col = sb->palette.color(on ? QPalette::Active : QPalette::Disabled, QPalette::ButtonText);
                    chevron(p, QRectF(br).translated(0, dir == Qt::UpArrow ? 1 : -1), dir, col, 3.2, 1.4);
                }
                return;
            }
            break;
        case CC_Slider:
            if (const auto *s = qstyleoption_cast<const QStyleOptionSlider *>(opt)) {
                const QRect groove = proxy()->subControlRect(CC_Slider, s, SC_SliderGroove, w);
                const QRect handle = proxy()->subControlRect(CC_Slider, s, SC_SliderHandle, w);
                const bool horizontal = s->orientation == Qt::Horizontal;
                const QRectF track = horizontal ? QRectF(groove.left() + 2, groove.center().y() - 1.5, groove.width() - 4, 4)
                                                : QRectF(groove.center().x() - 1.5, groove.top() + 2, 4, groove.height() - 4);
                roundedRect(p, track, 2, c.fill);
                const QPointF hc = QRectF(handle).center();
                QRectF filled = track;
                if (horizontal) {
                    if (s->upsideDown) filled.setLeft(hc.x()); else filled.setRight(hc.x());
                } else {
                    if (s->upsideDown) filled.setTop(hc.y()); else filled.setBottom(hc.y());
                }
                roundedRect(p, filled, 2, enabled ? c.accent : c.fill);
                // Knob: a white capsule with a soft shadow
                const QRectF knob = horizontal ? QRectF(hc.x() - 11, hc.y() - 8, 22, 16) : QRectF(hc.x() - 8, hc.y() - 11, 16, 22);
                roundedRect(p, knob.translated(0, 1), 8, rgba(0, 0, 0, 0.12));
                roundedRect(p, knob, 8, c.dark ? QColor(0xe5, 0xe5, 0xea) : QColor(Qt::white), QPen(rgba(0, 0, 0, c.dark ? 0.3 : 0.14), 0.8));
                if ((s->state & State_HasFocus) && (s->state & State_KeyboardFocusChange))
                    roundedRect(p, knob.adjusted(-2, -2, 2, 2), 10, Qt::NoBrush, QPen(c.focusRing, 2.5));
                return;
            }
            break;
        case CC_ScrollBar:
            if (const auto *sb = qstyleoption_cast<const QStyleOptionSlider *>(opt)) {
                p->fillRect(sb->rect, sb->palette.brush(QPalette::Base));
                if (sb->minimum >= sb->maximum)
                    return;
                const QRect slider = proxy()->subControlRect(CC_ScrollBar, sb, SC_ScrollBarSlider, w);
                const bool pressed = (sb->activeSubControls & SC_ScrollBarSlider) && (sb->state & State_Sunken);
                const qreal t = hover || pressed ? 8 : 6;
                const bool horizontal = sb->orientation == Qt::Horizontal;
                QRectF hr = QRectF(slider);
                if (horizontal)
                    hr = QRectF(hr.left() + 2, hr.center().y() - t / 2, hr.width() - 4, t);
                else
                    hr = QRectF(hr.center().x() - t / 2, hr.top() + 2, t, hr.height() - 4);
                const QColor col = c.dark ? rgba(255, 255, 255, pressed ? 0.6 : hover ? 0.5 : 0.38)
                                          : rgba(0, 0, 0, pressed ? 0.55 : hover ? 0.45 : 0.32);
                roundedRect(p, hr, t / 2, col);
                return;
            }
            break;
        default:
            break;
        }
        QProxyStyle::drawComplexControl(cc, opt, p, w);
    }

    QRect subControlRect(ComplexControl cc, const QStyleOptionComplex *opt, SubControl sc, const QWidget *w) const override
    {
        switch (cc) {
        case CC_ComboBox:
            if (const auto *cb = qstyleoption_cast<const QStyleOptionComboBox *>(opt)) {
                const QRect r = cb->rect;
                const int arrow = 24;
                switch (sc) {
                case SC_ComboBoxArrow:
                    return visualRect(cb->direction, r, QRect(r.right() - arrow - 2, r.top(), arrow, r.height()));
                case SC_ComboBoxEditField:
                    return visualRect(cb->direction, r, cb->editable ? QRect(r.left() + 6, r.top() + 3, r.width() - arrow - 10, r.height() - 6)
                                                                     : QRect(r.left() + 12, r.top() + 2, r.width() - arrow - 14, r.height() - 4));
                case SC_ComboBoxFrame:
                case SC_ComboBoxListBoxPopup:
                    return r;
                default:
                    break;
                }
            }
            break;
        case CC_SpinBox:
            if (const auto *sb = qstyleoption_cast<const QStyleOptionSpinBox *>(opt)) {
                const QRect r = sb->rect;
                const int bw = sb->buttonSymbols == QAbstractSpinBox::NoButtons ? 0 : 20;
                const int mid = r.top() + r.height() / 2;
                switch (sc) {
                case SC_SpinBoxUp:
                    return bw ? visualRect(sb->direction, r, QRect(r.right() - bw - 2, r.top() + 3, bw, mid - r.top() - 3)) : QRect();
                case SC_SpinBoxDown:
                    return bw ? visualRect(sb->direction, r, QRect(r.right() - bw - 2, mid, bw, r.bottom() - mid - 2)) : QRect();
                case SC_SpinBoxEditField:
                    return visualRect(sb->direction, r, QRect(r.left() + 8, r.top() + 3, r.width() - bw - 14, r.height() - 6));
                case SC_SpinBoxFrame:
                    return r;
                default:
                    break;
                }
            }
            break;
        case CC_ScrollBar:
            if (const auto *sb = qstyleoption_cast<const QStyleOptionSlider *>(opt)) {
                const QRect r = sb->rect;
                const bool horizontal = sb->orientation == Qt::Horizontal;
                const int length = horizontal ? r.width() : r.height();
                int sliderLength = length;
                if (sb->maximum > sb->minimum) {
                    const qint64 range = qint64(sb->maximum) - sb->minimum;
                    sliderLength = int((qint64(sb->pageStep) * length) / (range + sb->pageStep));
                    sliderLength = qBound(qMin(proxy()->pixelMetric(PM_ScrollBarSliderMin, sb, w), length), sliderLength, length);
                }
                const int start = sliderPositionFromValue(sb->minimum, sb->maximum, sb->sliderPosition, length - sliderLength, sb->upsideDown);
                auto along = [&](int from, int size) {
                    return horizontal ? QRect(r.left() + from, r.top(), size, r.height()) : QRect(r.left(), r.top() + from, r.width(), size);
                };
                switch (sc) {
                case SC_ScrollBarSlider: return along(start, sliderLength);
                case SC_ScrollBarSubPage: return along(0, start);
                case SC_ScrollBarAddPage: return along(start + sliderLength, length - start - sliderLength);
                case SC_ScrollBarGroove: return r;
                case SC_ScrollBarAddLine:
                case SC_ScrollBarSubLine:
                case SC_ScrollBarFirst:
                case SC_ScrollBarLast: return QRect();
                default: break;
                }
            }
            break;
        default:
            break;
        }
        return QProxyStyle::subControlRect(cc, opt, sc, w);
    }

    QRect subElementRect(SubElement se, const QStyleOption *opt, const QWidget *w) const override
    {
        switch (se) {
        case SE_LineEditContents:
            return QProxyStyle::subElementRect(se, opt, w).adjusted(5, 0, -5, 0);
        case SE_PushButtonFocusRect:
            return QRect();
        default:
            break;
        }
        return QProxyStyle::subElementRect(se, opt, w);
    }

    QSize sizeFromContents(ContentsType ct, const QStyleOption *opt, const QSize &size, const QWidget *w) const override
    {
        QSize s = QProxyStyle::sizeFromContents(ct, opt, size, w);
        switch (ct) {
        case CT_PushButton:
            return QSize(qMax(s.width() + 10, 76), qMax(s.height(), 30));
        case CT_ComboBox:
            return QSize(s.width() + 16, qMax(s.height(), 30));
        case CT_LineEdit:
            return QSize(s.width() + 10, qMax(s.height(), 30));
        case CT_TabBarTab:
            return QSize(s.width() + 8, qMax(s.height(), 30));
        case CT_MenuItem:
            if (const auto *mi = qstyleoption_cast<const QStyleOptionMenuItem *>(opt)) {
                if (mi->menuItemType == QStyleOptionMenuItem::Separator && mi->text.isEmpty())
                    return QSize(s.width(), 9);
                return QSize(s.width() + 8, qMax(s.height(), 26));
            }
            break;
        case CT_ItemViewItem:
            return QSize(s.width(), s.height() + 6);
        case CT_ToolButton:
            if (isToolBarButton(w))
                return QSize(qMax(s.width() + 10, 36), qMax(s.height() + 4, 34));
            break;
        case CT_SpinBox:
            return QSize(s.width() + 8, qMax(s.height(), 30));
        case CT_MenuBarItem:
            return QSize(s.width() + 8, s.height() + 4);
        default:
            break;
        }
        return s;
    }

    int pixelMetric(PixelMetric pm, const QStyleOption *opt, const QWidget *w) const override
    {
        switch (pm) {
        case PM_ScrollBarExtent: return 13;
        case PM_ScrollBarSliderMin: return 36;
        case PM_ButtonShiftHorizontal:
        case PM_ButtonShiftVertical: return 0;
        case PM_ButtonMargin: return 10;
        case PM_MenuHMargin:
        case PM_MenuVMargin: return 5;
        case PM_MenuPanelWidth: return 0;
        case PM_ToolBarFrameWidth: return 0;
        case PM_ToolBarHandleExtent: return 6;
        case PM_ToolBarItemSpacing: return 4;
        case PM_ToolBarSeparatorExtent: return 12;
        case PM_IndicatorWidth:
        case PM_IndicatorHeight:
        case PM_ExclusiveIndicatorWidth:
        case PM_ExclusiveIndicatorHeight: return 16;
        case PM_CheckBoxLabelSpacing:
        case PM_RadioButtonLabelSpacing: return 7;
        case PM_SliderThickness: return 22;
        case PM_SliderLength: return 22;
        case PM_SliderControlThickness: return 16;
        case PM_SplitterWidth: return 1;
        case PM_TabBarTabHSpace: return 26;
        case PM_TabBarTabVSpace: return 12;
        case PM_TabBarBaseOverlap: return 0;
        case PM_MenuBarItemSpacing: return 2;
        case PM_MenuBarPanelWidth: return 0;
        case PM_ToolTipLabelFrameWidth: return 6;
        case PM_DefaultFrameWidth:
            if (w && w->inherits("QComboBoxPrivateContainer"))
                return 5; // room for the rounded corners
            break;
        default:
            break;
        }
        return QProxyStyle::pixelMetric(pm, opt, w);
    }

    int styleHint(StyleHint sh, const QStyleOption *opt, const QWidget *w, QStyleHintReturn *ret) const override
    {
        switch (sh) {
        case SH_UnderlineShortcut: return 0;
        case SH_ComboBox_Popup: return 1; // a menu over the button, as on macOS
        case SH_DialogButtonLayout: return QDialogButtonBox::MacLayout;
        case SH_EtchDisabledText:
        case SH_DitherDisabledText: return 0;
        case SH_Menu_SupportsSections: return 1;
        case SH_ItemView_ShowDecorationSelected: return 1;
        case SH_ToolBox_SelectedPageTitleBold: return 1;
        default: break;
        }
        return QProxyStyle::styleHint(sh, opt, w, ret);
    }

private:
    bool m_applyingPalette = false;

    static bool isToolBarButton(const QWidget *w)
    {
        return w && w->parentWidget() && w->parentWidget()->inherits("QToolBar");
    }
    static QColor selectionColor(const QStyleOption *opt, const Colors &c)
    {
        return (opt->state & State_Active) ? c.accent : c.inactiveSelection;
    }
    static void drawSelection(QPainter *p, QRectF r, QStyleOptionViewItem::ViewItemPosition pos, const QColor &fill)
    {
        const qreal radius = 6;
        r.adjust(0, 1, 0, -1);
        switch (pos) {
        case QStyleOptionViewItem::Beginning: r.adjust(3, 0, radius * 2, 0); break;
        case QStyleOptionViewItem::Middle: r.adjust(-radius * 2, 0, radius * 2, 0); break;
        case QStyleOptionViewItem::End: r.adjust(-radius * 2, 0, -3, 0); break;
        default: r.adjust(3, 0, -3, 0); break;
        }
        roundedRect(p, r, radius, fill);
    }
    static QColor blend(const QColor &a, const QColor &b)
    {
        // a over b, both translucent: rough "a little stronger" fill
        QColor c = a;
        c.setAlphaF(qMin(1.0, a.alphaF() + b.alphaF() * 0.6));
        return c;
    }
    static QColor withAlpha(QColor c, qreal a)
    {
        c.setAlphaF(a);
        return c;
    }
    static QRectF centered(const QRectF &r, qreal w, qreal h)
    {
        return QRectF(r.center().x() - w / 2, r.center().y() - h / 2, w, h);
    }
    static QRectF centeredBar(const QStyleOption *opt)
    {
        const QRectF r = QRectF(opt->rect);
        const qreal h = qMin<qreal>(6, r.height());
        return QRectF(r.left() + 1, r.center().y() - h / 2, r.width() - 2, h);
    }
};

} // namespace

class LiquidGlassStylePlugin : public QStylePlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QStyleFactoryInterface_iid FILE "style.json")

public:
    QStyle *create(const QString &key) override
    {
        if (key.compare(QLatin1String("liquidglass"), Qt::CaseInsensitive) == 0)
            return new LiquidGlassStyle;
        return nullptr;
    }
};

#include "liquidglassstyle.moc"
