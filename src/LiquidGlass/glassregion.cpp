// SPDX-License-Identifier: MIT
#include "glassregion.h"

GlassRegion::GlassRegion(QObject *parent)
    : QObject(parent)
{
}

void GlassRegion::setItem(QQuickItem *item)
{
    if (m_item == item)
        return;
    m_item = item;
    rewatch();
    Q_EMIT itemChanged();
}

void GlassRegion::setTarget(QQuickItem *target)
{
    if (m_target == target)
        return;
    m_target = target;
    rewatch();
    Q_EMIT targetChanged();
}

void GlassRegion::setMargin(qreal margin)
{
    if (qFuzzyCompare(m_margin, margin))
        return;
    m_margin = margin;
    update();
    Q_EMIT marginChanged();
}

void GlassRegion::rewatch()
{
    for (const auto &c : std::as_const(m_connections))
        disconnect(c);
    m_connections.clear();
    watchChain(m_item);
    watchChain(m_target);
    update();
}

void GlassRegion::watchChain(QQuickItem *item)
{
    for (QQuickItem *it = item; it; it = it->parentItem()) {
        auto onChange = [this] { update(); };
        m_connections << connect(it, &QQuickItem::xChanged, this, onChange)
                      << connect(it, &QQuickItem::yChanged, this, onChange)
                      << connect(it, &QQuickItem::widthChanged, this, onChange)
                      << connect(it, &QQuickItem::heightChanged, this, onChange)
                      << connect(it, &QQuickItem::scaleChanged, this, onChange)
                      << connect(it, &QQuickItem::rotationChanged, this, onChange)
                      // A new parent means a new chain of ancestors.
                      << connect(it, &QQuickItem::parentChanged, this, &GlassRegion::rewatch,
                                 Qt::QueuedConnection)
                      << connect(it, &QObject::destroyed, this, &GlassRegion::rewatch,
                                 Qt::QueuedConnection);
    }
}

void GlassRegion::update()
{
    QRectF r;
    if (m_item && m_target) {
        const QRectF local(-m_margin, -m_margin, m_item->width() + 2 * m_margin,
                           m_item->height() + 2 * m_margin);
        r = m_item->mapRectToItem(m_target, local);
    }
    if (r == m_rect)
        return;
    m_rect = r;
    Q_EMIT rectChanged();
}
