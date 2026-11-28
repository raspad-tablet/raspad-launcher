import QtQuick
import QtTest
import "../launcher/qml/xdgdirectories.js" as XDGDirs

TestCase {
    name: "XDGDirectories"

    function test_defaults() {
        var env = { "HOME": "/home/u" }
        compare(XDGDirs.dataHomeDir(env), "/home/u/.local/share")
        compare(XDGDirs.configHomeDir(env), "/home/u/.config")
        compare(XDGDirs.dataSubdirs("applications", env),
                ["/home/u/.local/share/applications", "/usr/local/share/applications", "/usr/share/applications"])
    }

    function test_environmentWins() {
        var env = { "HOME": "/home/u", "XDG_DATA_HOME": "/data/home", "XDG_DATA_DIRS": "/a:/b/" }
        compare(XDGDirs.dataSubdirs("icons", env), ["/data/home/icons", "/a/icons", "/b/icons"])
    }

    function test_relativeEmptyAndDuplicateEntriesIgnored() {
        var env = { "HOME": "/home/u", "XDG_DATA_DIRS": "relative/dir::/usr/share:/usr/share/:/home/u/.local/share" }
        compare(XDGDirs.dataSubdirs("applications", env),
                ["/home/u/.local/share/applications", "/usr/share/applications"])
    }
}
