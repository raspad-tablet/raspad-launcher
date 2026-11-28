#pragma once

#include <QFileInfo>
#include <QIcon>
#include <QQuickImageProvider>
#include <QUrl>

// image://icon/<name-or-absolute-path>: resolves the Icon= value of a desktop file the way
// the desktop does (current icon theme, its parents, hicolor, then /usr/share/pixmaps).
class IconProvider : public QQuickImageProvider
{
public:
    IconProvider() : QQuickImageProvider(QQuickImageProvider::Pixmap) {}

    QPixmap requestPixmap(const QString &id, QSize *size, const QSize &requestedSize) override
    {
        const int side = requestedSize.width() > 0 ? requestedSize.width() : 64;
        const QSize wanted(side, side);
        const QString name = QUrl::fromPercentEncoding(id.toUtf8());

        QPixmap pixmap = lookup(name).pixmap(wanted);
        if (pixmap.isNull())
            pixmap = QIcon::fromTheme(QStringLiteral("application-x-executable")).pixmap(wanted);
        if (pixmap.isNull()) {
            // Nothing at all (no theme installed): a neutral tile instead of a hole.
            pixmap = QPixmap(wanted);
            pixmap.fill(QColor(0xdd, 0xd6, 0xb0));
        }
        if (size)
            *size = pixmap.size();
        return pixmap;
    }

private:
    static QIcon lookup(const QString &name)
    {
        if (name.isEmpty())
            return {};
        if (name.startsWith(QLatin1Char('/')))
            return QFileInfo(name).isFile() ? QIcon(name) : QIcon();

        QIcon icon = QIcon::fromTheme(name);
        if (!icon.isNull())
            return icon;

        // "Icon=foo.png" without a path is wrong but common: try without the extension.
        static const QStringList extensions = {QStringLiteral(".png"), QStringLiteral(".svg"),
                                               QStringLiteral(".xpm")};
        for (const QString &ext : extensions) {
            if (name.endsWith(ext, Qt::CaseInsensitive)) {
                icon = QIcon::fromTheme(name.chopped(ext.size()));
                if (!icon.isNull())
                    return icon;
            }
        }
        static const QStringList candidates = {QString(), QStringLiteral(".png"),
                                               QStringLiteral(".svg"), QStringLiteral(".xpm")};
        for (const QString &ext : candidates) {
            const QString path = QStringLiteral("/usr/share/pixmaps/") + name + ext;
            if (QFileInfo(path).isFile())
                return QIcon(path);
        }
        return {};
    }
};
