#pragma once

#include <QDir>
#include <QFile>
#include <QHash>
#include <QObject>
#include <QtQml/qqmlregistration.h>

// Reads ~/.config/raspad-launcher/launcher.conf (or the file named by
// $RASPAD_LAUNCHER_CONFIG). Every key is optional; see packaging/launcher.conf.example.
//
// The format is "key = value", one per line, "#" starts a comment line. Values are taken
// as they are (QSettings would eat the quotes of a command line).
class LauncherConfig : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QStringList home READ home CONSTANT)
    Q_PROPERTY(QString shutdownCommand READ shutdownCommand CONSTANT)
    Q_PROPERTY(QString terminal READ terminal CONSTANT)
    Q_PROPERTY(QString iconTheme READ iconTheme CONSTANT)
    Q_PROPERTY(qreal scale READ scale CONSTANT)
    Q_PROPERTY(bool closeOnFocusLoss READ closeOnFocusLoss CONSTANT)
    Q_PROPERTY(QString path READ path CONSTANT)

public:
    explicit LauncherConfig(QObject *parent = nullptr) : QObject(parent), m_path(configPath())
    {
        QFile file(m_path);
        if (!file.open(QIODevice::ReadOnly))
            return;
        const QStringList lines = QString::fromUtf8(file.read(256 * 1024)).split(QLatin1Char('\n'));
        for (const QString &raw : lines) {
            const QString line = raw.trimmed();
            if (line.isEmpty() || line.startsWith(QLatin1Char('#')) || line.startsWith(QLatin1Char('[')))
                continue;
            const int equal = line.indexOf(QLatin1Char('='));
            if (equal <= 0)
                continue;
            m_values.insert(line.left(equal).trimmed().toLower(), line.mid(equal + 1).trimmed());
        }
    }

    static QString configPath()
    {
        const QString forced = QString::fromLocal8Bit(qgetenv("RASPAD_LAUNCHER_CONFIG"));
        if (!forced.isEmpty())
            return forced;
        QString configHome = QString::fromLocal8Bit(qgetenv("XDG_CONFIG_HOME"));
        if (configHome.isEmpty())
            configHome = QDir::homePath() + QLatin1String("/.config");
        return configHome + QLatin1String("/raspad-launcher/launcher.conf");
    }

    QString path() const { return m_path; }

    // Desktop file ids shown on the Home page, in this order (comma separated).
    QStringList home() const
    {
        QStringList ids;
        const QStringList raw = m_values.value(QStringLiteral("home")).split(QLatin1Char(','));
        for (const QString &entry : raw) {
            const QString id = entry.trimmed();
            if (!id.isEmpty())
                ids << id;
        }
        return ids;
    }

    QString shutdownCommand() const { return m_values.value(QStringLiteral("shutdown_command")); }
    QString terminal() const { return m_values.value(QStringLiteral("terminal")); }
    QString iconTheme() const { return m_values.value(QStringLiteral("icon_theme")); }

    qreal scale() const
    {
        bool ok = false;
        const qreal value = m_values.value(QStringLiteral("scale")).toDouble(&ok);
        return (ok && value >= 0.5 && value <= 4.0) ? value : 1.0;
    }

    bool closeOnFocusLoss() const
    {
        const QString value = m_values.value(QStringLiteral("close_on_focus_loss")).toLower();
        return !(value == QLatin1String("false") || value == QLatin1String("no") || value == QLatin1String("0"));
    }

private:
    QString m_path;
    QHash<QString, QString> m_values;
};
