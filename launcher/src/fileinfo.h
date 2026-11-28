#pragma once

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QObject>
#include <QtQml/qqmlregistration.h>

// Class used as a QML type: file system queries the QML side cannot do by itself.

class FileInfo : public QObject {
    Q_OBJECT
    QML_ELEMENT

public:
    // If file is not an absolute path, look for file in $PATH.
    // file must be an executable and must not have a relative path.
    // Returns true if found, false otherwise.
    Q_INVOKABLE bool exexcutableFileExists(const QString &file) {
        char fileSeparator = '/';

        if (file.isEmpty()) {
            return false;
        }
        QFileInfo finfo;
        if (file[0] == fileSeparator) {
            // absolute path.
            finfo.setFile(file);
            return finfo.exists() && finfo.isFile() && finfo.isExecutable();
        }
        else if (file.indexOf(QChar(fileSeparator)) == -1) {
            // no relative path.
            QString envPath = QString::fromLocal8Bit(qgetenv("PATH"));
            QStringList paths;
            if (!envPath.isEmpty()) {
                paths = envPath.split(QChar(':'));
            }
            for (const QString &path : std::as_const(paths)) {
                if (path.isEmpty()) {
                    finfo.setFile(file);
                }
                else {
                    finfo.setFile(path + fileSeparator + file);
                }
                if (finfo.exists() && finfo.isFile() && finfo.isExecutable()) {
                    return true;
                }
            }
        }
        return false;
    }

    // Checks, if path exists and is a file, not a directory.
    Q_INVOKABLE bool isFile(const QString &path) {
        QFileInfo finfo(path);
        return finfo.isFile();
    }

    // Checks, if path exists and is a directory.
    Q_INVOKABLE bool isDir(const QString &path) {
        QFileInfo finfo(path);
        return finfo.isDir();
    }

    // Checks, if path is absolute.
    Q_INVOKABLE bool isAbsolute(const QString &path) {
        QFileInfo finfo(path);
        return finfo.isAbsolute();
    }

    // Checks, if path is relative.
    Q_INVOKABLE bool isRelative(const QString &path) {
        QFileInfo finfo(path);
        return finfo.isRelative();
    }

    // First of the given commands that exists as an executable ("" if none).
    Q_INVOKABLE QString firstExecutable(const QStringList &candidates) {
        for (const QString &candidate : candidates) {
            const QString file = expandHome(candidate);
            if (exexcutableFileExists(file)) {
                return file;
            }
        }
        return QString();
    }

    // "~/bin/x" -> "/home/user/bin/x".
    Q_INVOKABLE QString expandHome(const QString &path) {
        if (path == QLatin1String("~")) {
            return QDir::homePath();
        }
        if (path.startsWith(QLatin1String("~/"))) {
            return QDir::homePath() + path.mid(1);
        }
        return path;
    }

    // Names of the *.desktop files in dir, sorted. Sub directories are not visited.
    Q_INVOKABLE QStringList listDesktopFiles(const QString &dir) {
        return QDir(dir).entryList({QStringLiteral("*.desktop")}, QDir::Files, QDir::Name);
    }

    // Whole content of a (small) text file as UTF-8; an empty string if it cannot be read.
    Q_INVOKABLE QString readText(const QString &path) {
        QFile file(path);
        if (!file.open(QIODevice::ReadOnly)) {
            return QString();
        }
        return QString::fromUtf8(file.read(1024 * 1024));
    }
};
