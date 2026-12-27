// SPDX-License-Identifier: MIT
#pragma once

#include <QList>
#include <QMetaObject>
#include <QObject>
#include <QPointer>
#include <QQuickItem>
#include <QRectF>
#include <qqmlintegration.h>

// The rectangle of `item`, grown by `margin` on every side, in the
// coordinates of `target`. Unlike a binding on Item.mapToItem(), it follows
// moves and resizes of every ancestor of both items.
class GlassRegion : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QQuickItem *item READ item WRITE setItem NOTIFY itemChanged)
    Q_PROPERTY(QQuickItem *target READ target WRITE setTarget NOTIFY targetChanged)
    Q_PROPERTY(qreal margin READ margin WRITE setMargin NOTIFY marginChanged)
    Q_PROPERTY(QRectF rect READ rect NOTIFY rectChanged)

public:
    explicit GlassRegion(QObject *parent = nullptr);

    QQuickItem *item() const { return m_item; }
    void setItem(QQuickItem *item);
    QQuickItem *target() const { return m_target; }
    void setTarget(QQuickItem *target);
    qreal margin() const { return m_margin; }
    void setMargin(qreal margin);
    QRectF rect() const { return m_rect; }

Q_SIGNALS:
    void itemChanged();
    void targetChanged();
    void marginChanged();
    void rectChanged();

private:
    void rewatch();
    void watchChain(QQuickItem *item);
    void update();

    QPointer<QQuickItem> m_item;
    QPointer<QQuickItem> m_target;
    qreal m_margin = 0;
    QRectF m_rect;
    QList<QMetaObject::Connection> m_connections;
};
