import QtQuick
import QtTest
import "../launcher/qml/desktopentry.js" as Desktop

TestCase {
    name: "DesktopEntry"

    readonly property var rules: ({
        "Radio": ["HamRadio", "X-Sdrlab"],
        "Internet": ["Network", "WebBrowser"],
        "SoundNVideo": ["AudioVideo", "Audio"],
        "Accessories": ["Utility", "None"]
    })

    readonly property string gqrx: [
        "# a comment",
        "[Desktop Entry]",
        "Type=Application",
        "Name=Gqrx",
        "Name[it]=Gqrx radio",
        "GenericName=Software Defined Radio",
        "Exec=gqrx %f",
        "Icon=gqrx",
        "Terminal=false",
        "Categories=AudioVideo;Audio;HamRadio;",
        "",
        "[Desktop Action Remote]",
        "Name=Remote control",
        "Exec=gqrx-remote",
        "X-Only-In-Action=yes"
    ].join("\n")

    function options(extra) {
        var o = {
            "desktops": ["labwc", "wlroots"],
            "locale": "it_IT",
            "executableExists": function (name) { return name === "present" },
            "blacklist": ["hidden-by-list.desktop"]
        }
        for (var key in extra) {
            o[key] = extra[key]
        }
        return o
    }

    function build(lines, extra) {
        return Desktop.buildApp("x.desktop", "/apps/x.desktop", Desktop.parse(lines.join("\n")), options(extra))
    }

    function test_parse_onlyDesktopEntryGroup() {
        var map = Desktop.parse(gqrx)
        compare(map["Name"], "Gqrx")
        compare(map["Exec"], "gqrx %f")
        compare(map["Categories"], "AudioVideo;Audio;HamRadio;")
        compare(map["# a comment"], undefined)
        compare(map["X-Only-In-Action"], undefined)
    }

    function test_parse_windowsLineEndingsAndSpaces() {
        var map = Desktop.parse("[Desktop Entry]\r\nName = Foo\r\nExec=foo\r\n")
        compare(map["Name"], "Foo")
        compare(map["Exec"], "foo")
    }

    function test_buildApp_known() {
        var app = Desktop.buildApp("gqrx.desktop", "/usr/share/applications/gqrx.desktop",
                                   Desktop.parse(gqrx), options())
        compare(app.appName, "gqrx.desktop")
        compare(app.displayName, "Gqrx radio")
        compare(app.appCategories, ["AudioVideo", "Audio", "HamRadio"])
        compare(app.appIcon, "gqrx")
        compare(app.appExec, "gqrx %f")
        compare(app.appInTerminal, false)
        compare(app.appIsShow, true)
    }

    function test_buildApp_localeFallback() {
        var app = Desktop.buildApp("gqrx.desktop", "/p", Desktop.parse(gqrx), options({ "locale": "de_DE" }))
        compare(app.displayName, "Gqrx")
        var generic = build(["[Desktop Entry]", "Type=Application", "GenericName=Viewer", "Exec=v"])
        compare(generic.displayName, "Viewer")
    }

    function test_buildApp_notAnApplication() {
        compare(build(["[Desktop Entry]", "Type=Directory", "Name=Radio"]), null)
        compare(build(["[Desktop Entry]", "Name=No type"]), null)
        compare(Desktop.buildApp("x.desktop", "/p", Desktop.parse(""), options()), null)
    }

    function test_buildApp_visibility_data() {
        return [
            { tag: "plain", lines: [], show: true },
            { tag: "NoDisplay", lines: ["NoDisplay=true"], show: false },
            { tag: "Hidden", lines: ["Hidden=true"], show: false },
            { tag: "OnlyShowIn other desktop", lines: ["OnlyShowIn=GNOME;KDE;"], show: false },
            { tag: "OnlyShowIn this desktop", lines: ["OnlyShowIn=GNOME;labwc;"], show: true },
            { tag: "OnlyShowIn is not a substring match", lines: ["OnlyShowIn=labwc-extra;"], show: false },
            { tag: "NotShowIn this desktop", lines: ["NotShowIn=wlroots;"], show: false },
            { tag: "NotShowIn other desktop", lines: ["NotShowIn=KDE;"], show: true },
            { tag: "TryExec missing", lines: ["TryExec=absent"], show: false },
            { tag: "TryExec present", lines: ["TryExec=present"], show: true }
        ]
    }

    function test_buildApp_visibility(data) {
        var app = build(["[Desktop Entry]", "Type=Application", "Name=X", "Exec=x"].concat(data.lines))
        compare(app.appIsShow, data.show)
    }

    function test_buildApp_blacklistAndNoName() {
        var listed = Desktop.buildApp("hidden-by-list.desktop", "/p",
            Desktop.parse("[Desktop Entry]\nType=Application\nName=X\nExec=x"), options())
        compare(listed.appIsShow, false)
        compare(build(["[Desktop Entry]", "Type=Application", "Exec=x"]).appIsShow, false)
    }

    function test_buildApp_terminalAndNoCategories() {
        var app = build(["[Desktop Entry]", "Type=Application", "Name=Top", "Exec=top", "Terminal=true"])
        compare(app.appInTerminal, true)
        compare(app.appCategories, ["None"])
    }

    function test_categorize() {
        // Priority page wins although AudioVideo comes first.
        compare(Desktop.categorize(["AudioVideo", "Audio", "HamRadio"], rules, ["Radio"]), "Radio")
        // Without priority the first claimed category decides.
        compare(Desktop.categorize(["AudioVideo", "HamRadio"], rules, []), "SoundNVideo")
        compare(Desktop.categorize(["GTK", "Network"], rules, ["Radio"]), "Internet")
        compare(Desktop.categorize(["None"], rules, ["Radio"]), "Accessories")
        compare(Desktop.categorize(["X-Unknown"], rules, ["Radio"]), "")
    }

    function test_byDisplayName() {
        var apps = { "a": { "displayName": "zeta" }, "b": { "displayName": "Alfa" }, "c": { "displayName": "beta" } }
        compare(["a", "b", "c"].sort(Desktop.byDisplayName(apps)), ["b", "c", "a"])
    }
}
