#include <QDir>
#include <QFileInfo>
#include <QGuiApplication>
#include <QIcon>
#include <QLocale>
#include <QQmlApplicationEngine>
#include <QSettings>
#include <QTranslator>

#include "iconprovider.h"
#include "launcherconfig.h"

// Qt only follows the desktop icon theme when a platform theme plugin tells it which one
// to use. Under labwc there is none, so pick it ourselves: launcher.conf, then the GTK
// setting, then Raspberry Pi OS' own theme.
static void selectIconTheme(const QString &configured)
{
    if (!configured.isEmpty()) {
        QIcon::setThemeName(configured);
        return;
    }
    const QString current = QIcon::themeName();
    if (!current.isEmpty() && current != QLatin1String("hicolor"))
        return;

    QString configHome = QString::fromLocal8Bit(qgetenv("XDG_CONFIG_HOME"));
    if (configHome.isEmpty())
        configHome = QDir::homePath() + QLatin1String("/.config");
    const QSettings gtk(configHome + QLatin1String("/gtk-3.0/settings.ini"), QSettings::IniFormat);
    const QString gtkTheme = gtk.value(QStringLiteral("Settings/gtk-icon-theme-name")).toString();
    if (!gtkTheme.isEmpty()) {
        QIcon::setThemeName(gtkTheme);
        return;
    }
    for (const char *name : {"PiXflat", "PiXtrix", "Adwaita"}) {
        if (QFileInfo::exists(QStringLiteral("/usr/share/icons/%1/index.theme").arg(QLatin1String(name)))) {
            QIcon::setThemeName(QLatin1String(name));
            return;
        }
    }
}

int main(int argc, char **argv)
{
    // Native Wayland whenever a compositor is there, also when started from a shell
    // (ssh, a panel launcher) where XDG_SESSION_TYPE is not set. X11 stays as fallback.
    if (qEnvironmentVariableIsEmpty("QT_QPA_PLATFORM") && !qEnvironmentVariableIsEmpty("WAYLAND_DISPLAY"))
        qputenv("QT_QPA_PLATFORM", "wayland;xcb");
    if (qEnvironmentVariableIsEmpty("QT_QUICK_CONTROLS_STYLE"))
        qputenv("QT_QUICK_CONTROLS_STYLE", "Basic");

    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName(QStringLiteral("raspad-launcher"));
    QGuiApplication::setApplicationDisplayName(QStringLiteral("RasPad Launcher"));
    // The Wayland app_id: lets the compositor (labwc window rules) recognise the launcher.
    QGuiApplication::setDesktopFileName(QStringLiteral("raspad-launcher"));

    selectIconTheme(LauncherConfig().iconTheme());

    QTranslator translator;
    if (translator.load(QLocale(), QStringLiteral("raspad-launcher"), QStringLiteral("_"),
                        QStringLiteral(":/i18n")))
        QCoreApplication::installTranslator(&translator);

    QQmlApplicationEngine engine;
    engine.addImageProvider(QStringLiteral("icon"), new IconProvider);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.loadFromModule("RaspadLauncher", "Main");

    return app.exec();
}
