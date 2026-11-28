import QtQuick
import QtQuick.Controls
import QtQuick.Window
import "desktopentry.js" as Desktop
import "execvalueparser.js" as Parser
import "xdgdirectories.js" as XDGDirs

ApplicationWindow {
    id: window

    // No x/y, no size taken from Screen: on Wayland the compositor places and sizes a
    // full screen surface, a client cannot.
    color: "white"
    visible: true
    visibility: Window.FullScreen
    flags: Qt.FramelessWindowHint
    title: "RasPad Launcher"

    // One factor for every size on screen ("scale" in launcher.conf): bigger for fingers.
    readonly property real s: config.scale

    // The launcher behaves like a menu: it goes away when another window gets the focus.
    // Wait for the first activation, a new window is not active yet when it is shown.
    property bool wasActive: false
    onActiveChanged: {
        if (active) {
            if (!wasActive && currentCategory === "Run") {
                // Started with --page Run: the window state can only change once it is mapped.
                showPage("Run", qsTr("Run"))
            }
            wasActive = true
        } else if (wasActive && config.closeOnFocusLoss) {
            Qt.quit()
        }
    }

    Shortcut {
        sequence: "Escape"
        onActivated: Qt.quit()
    }

    readonly property int iconGridWidth: Math.round(178 * s)
    readonly property int iconGridHeight: Math.round(200 * s)
    readonly property int iconWidth: Math.round(130 * s)
    readonly property int iconHeight: Math.round(130 * s)
    readonly property int iconSize: Math.round(64 * s)

    // Desktop file id -> record built by Desktop.buildApp().
    property var appData: ({})
    // Page -> list of desktop file ids.
    property var categoriedAppList: ({})
    property string currentCategory: "Home"

    // Home page when launcher.conf has no "home" key. Ids that are not installed are skipped.
    readonly property var defaultHome: [
        "chromium.desktop", "chromium-browser.desktop", "firefox.desktop", "pcmanfm.desktop",
        "lxterminal.desktop", "foot.desktop", "thonny.desktop", "org.thonny.Thonny.desktop",
        "geany.desktop", "vlc.desktop", "rp-prefapps.desktop", "rc_gui.desktop"
    ]
    // Menu categories (Desktop Menu Specification) claimed by each page.
    readonly property var categoryRule: ({
        "Radio": ["HamRadio", "X-Sdrlab"],
        "Programming": ["Development", "IDE", "ComputerScience"],
        "Education": ["Education", "Science", "Math"],
        "Office": ["Office"],
        "Internet": ["Network", "WebBrowser", "Email", "RemoteAccess"],
        "SoundNVideo": ["AudioVideo", "Player", "Recorder", "Audio", "Video", "Midi", "X-Alsa", "X-Jack"],
        "Graphics": ["Graphics", "2DGraphics", "Photography"],
        "Games": ["Game"],
        "Accessories": ["System", "Utility", "Archiving", "Compression", "ConsoleOnly", "PackageManager", "FileTools", "FileManager", "TextEditor", "None"],
        "Help": ["Help"],
        "Preferences": ["Settings"]
    })
    // Pages that win over the order of the application's own categories.
    readonly property var categoryPriority: ["Radio"]
    readonly property var blacklist: ["wolfram-language.desktop", "raspad-launcher.desktop"]

    readonly property var allPages: [
        { name: qsTr("Home"), page: "Home", image: "Home.png" },
        { name: qsTr("Radio"), page: "Radio", image: "Radio.svg" },
        { name: qsTr("Programming"), page: "Programming", image: "Programming.png" },
        { name: qsTr("Education"), page: "Education", image: "Education.png" },
        { name: qsTr("Office"), page: "Office", image: "Office.png" },
        { name: qsTr("Internet"), page: "Internet", image: "Internet.png" },
        { name: qsTr("Sound & Video"), page: "SoundNVideo", image: "SoundNVideo.png" },
        { name: qsTr("Graphics"), page: "Graphics", image: "Graphics.png" },
        { name: qsTr("Games"), page: "Games", image: "Games.png" },
        { name: qsTr("Accessories"), page: "Accessories", image: "Accessories.png" },
        { name: qsTr("Help"), page: "Help", image: "Help.png" },
        { name: qsTr("Preferences"), page: "Preferences", image: "Preferences.png" },
        { name: qsTr("Run"), page: "Run", image: "Run.png" }
    ]

    // Page shown first: --page <name> on the command line (Home, Radio, Run, ...).
    property string initialPage: Qt.application.arguments.indexOf("--page") !== -1
        ? Qt.application.arguments[Qt.application.arguments.indexOf("--page") + 1] || "Home" : "Home"

    Component.onCompleted: loadApplications()

    // Panel
    Rectangle {
        id: panel
        width: Math.round(262 * window.s)
        height: parent.height
        anchors {
            top: parent.top
            left: parent.left
        }
        color: "#f8db5e"

        Image {
            id: logo
            source: "../images/logo.png"
            width: Math.round(32 * window.s)
            height: width
            anchors {
                top: parent.top
                left: parent.left
                topMargin: 2
                leftMargin: 3
            }
            MouseArea {
                // A generous target around the small logo: tap to close.
                anchors.fill: parent
                anchors.margins: -8 * window.s
                onClicked: Qt.quit()
            }
        }

        ListModel {
            id: categoryList
        }

        ListView {
            id: listView
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            anchors {
                top: logo.bottom
                left: parent.left
                right: parent.right
                bottom: powerRow.top
                topMargin: 9 * window.s
                leftMargin: 3
                bottomMargin: 9 * window.s
            }
            ScrollBar.vertical: ScrollBar {}
            model: categoryList
            delegate: Rectangle {
                id: categoryButton

                required property string name
                required property string page
                required property string image

                width: listView.width
                height: Math.round(40 * window.s)
                color: window.currentCategory === page ? "#fdf6d0"
                     : (categoryArea.pressed ? "#fbe98f" : "transparent")
                radius: 6

                Image {
                    id: circle
                    width: Math.round(32 * window.s)
                    height: width
                    sourceSize: Qt.size(width, height)
                    anchors.left: parent.left
                    anchors.leftMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    source: "../images/" + categoryButton.image
                }
                Text {
                    text: categoryButton.name
                    font.bold: true
                    font.pointSize: 12 * window.s
                    elide: Text.ElideRight
                    anchors.left: circle.right
                    anchors.leftMargin: 10 * window.s
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                }
                MouseArea {
                    id: categoryArea
                    anchors.fill: parent
                    onClicked: window.showPage(categoryButton.page, categoryButton.name)
                }
            }
        }

        Row {
            id: powerRow
            anchors {
                bottom: parent.bottom
                left: parent.left
                margins: 18 * window.s
            }
            Rectangle {
                width: Math.round(48 * window.s)
                height: width
                radius: width / 2
                color: "#c02a49"
                opacity: powerArea.pressed ? 0.7 : 1.0
                MouseArea {
                    id: powerArea
                    anchors.fill: parent
                    onClicked: window.shutdown()
                }
                Image {
                    anchors.fill: parent
                    source: "../images/shutdown.png"
                }
            }
        }
    }

    // App Draw
    Rectangle {
        id: appDraw
        visible: window.currentCategory !== "Run"
        anchors {
            left: panel.right
            leftMargin: 2
            top: parent.top
            bottom: parent.bottom
            right: parent.right
        }

        Rectangle {
            id: appDrawLabel
            width: appDrawLabelText.width + 20 * window.s
            height: Math.round(32 * window.s)
            color: "#feda3e"
            radius: 10
            anchors {
                top: parent.top
                left: devideBar.left
                topMargin: 30 * window.s
            }
        }
        Text {
            id: appDrawLabelText
            anchors.centerIn: appDrawLabel
            font.pointSize: 10 * window.s
            font.bold: true
        }
        Rectangle {
            id: devideBar
            width: grid.width - (window.iconGridWidth - window.iconWidth)
            height: 2
            anchors {
                horizontalCenter: grid.horizontalCenter
                top: appDrawLabel.bottom
            }
            color: "#feda3e"
        }

        ListModel {
            id: appDrawList
        }
        GridView {
            id: grid
            width: Math.max(1, Math.floor((window.width - panel.width) / window.iconGridWidth))
                   * window.iconGridWidth
            cellWidth: window.iconGridWidth
            cellHeight: window.iconGridHeight
            clip: true
            anchors {
                horizontalCenter: parent.horizontalCenter
                top: appDrawLabel.bottom
                bottom: parent.bottom
                topMargin: 10 * window.s
                bottomMargin: 20 * window.s
            }
            ScrollBar.vertical: ScrollBar {}
            model: appDrawList
            delegate: Item {
                id: appButton

                required property string appName
                required property string displayName
                required property string appIcon

                width: window.iconGridWidth
                height: window.iconGridHeight

                Rectangle {
                    width: window.iconWidth
                    height: window.iconHeight
                    anchors.centerIn: parent
                    color: appArea.pressed ? "#fbe98f" : "#fdf6d0"
                    radius: 10

                    Image {
                        id: appButtonIcon
                        width: window.iconSize
                        height: window.iconSize
                        sourceSize: Qt.size(window.iconSize, window.iconSize)
                        source: "image://icon/" + encodeURIComponent(appButton.appIcon)
                        anchors {
                            horizontalCenter: parent.horizontalCenter
                            top: parent.top
                            topMargin: 15 * window.s
                        }
                    }
                    Text {
                        width: parent.width - 10
                        anchors {
                            top: appButtonIcon.bottom
                            topMargin: 2
                            bottom: parent.bottom
                            bottomMargin: 5
                            horizontalCenter: parent.horizontalCenter
                        }
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        color: "#3d3b39"
                        text: appButton.displayName
                        wrapMode: Text.WordWrap
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        font.pointSize: 10 * window.s
                    }
                    MouseArea {
                        id: appArea
                        anchors.fill: parent
                        onClicked: window.launch(appButton.appName)
                    }
                }
            }
        }
    }

    Run {
        id: runPage
        s: window.s
        visible: window.currentCategory === "Run"
        anchors {
            left: panel.right
            leftMargin: 2
            top: parent.top
            bottom: parent.bottom
            right: parent.right
        }
        onRunRequested: commandLine => window.runCommandLine(commandLine)
    }

    // Errors are shown inside the launcher's own window: a separate dialog window would
    // take the focus away and close the launcher under it.
    Dialog {
        id: messageBox
        property alias text: messageText.text
        title: window.title
        modal: true
        anchors.centerIn: parent
        width: Math.min(window.width * 0.8, 520 * window.s)
        standardButtons: Dialog.Ok
        Text {
            id: messageText
            width: parent.width
            wrapMode: Text.Wrap
            font.pointSize: 11 * window.s
        }
    }

    function showError(text) {
        messageBox.text = text
        messageBox.open()
    }

    function environmentSnapshot() {
        return {
            "HOME": environment.getenv("HOME"),
            "XDG_DATA_HOME": environment.getenv("XDG_DATA_HOME"),
            "XDG_CONFIG_HOME": environment.getenv("XDG_CONFIG_HOME"),
            "XDG_DATA_DIRS": environment.getenv("XDG_DATA_DIRS")
        }
    }

    // Read every *.desktop file of the XDG data directories. A file in a directory with
    // higher precedence (the user's) replaces, or hides, the one with the same id below.
    function loadApplications() {
        var options = {
            "desktops": environment.getenv("XDG_CURRENT_DESKTOP").split(":"),
            "locale": Qt.locale().name,
            "executableExists": function (name) { return fileinfo.exexcutableFileExists(name) },
            "blacklist": blacklist
        }
        var apps = {}
        var lists = { "Home": [] }
        for (var rule in categoryRule) {
            lists[rule] = []
        }
        var seen = {}
        var dirs = XDGDirs.dataSubdirs("applications", environmentSnapshot())
        for (var i = 0; i < dirs.length; i++) {
            if (!fileinfo.isDir(dirs[i])) {
                continue
            }
            var files = fileinfo.listDesktopFiles(dirs[i])
            for (var j = 0; j < files.length; j++) {
                var fileId = files[j]
                if (seen[fileId]) {
                    continue
                }
                seen[fileId] = true
                var path = dirs[i] + "/" + fileId
                var app = Desktop.buildApp(fileId, path, Desktop.parse(fileinfo.readText(path)), options)
                if (app === null) {
                    continue
                }
                apps[fileId] = app
                var page = Desktop.categorize(app.appCategories, categoryRule, categoryPriority)
                if (page !== "" && app.appIsShow) {
                    lists[page].push(fileId)
                }
            }
        }
        for (var name in lists) {
            lists[name].sort(Desktop.byDisplayName(apps))
        }
        // Home keeps the order of the configuration.
        var home = config.home.length > 0 ? config.home : defaultHome
        for (var k = 0; k < home.length; k++) {
            if (apps[home[k]] && apps[home[k]].appIsShow && lists["Home"].indexOf(home[k]) === -1) {
                lists["Home"].push(home[k])
            }
        }
        appData = apps
        categoriedAppList = lists

        // Only the pages that have something to show.
        categoryList.clear()
        for (var p = 0; p < allPages.length; p++) {
            var entry = allPages[p]
            if (entry.page === "Run" || entry.page === "Home" || lists[entry.page].length > 0) {
                categoryList.append(entry)
            }
        }
        var first = "Home"
        for (var q = 0; q < categoryList.count; q++) {
            if (categoryList.get(q).page === initialPage) {
                first = initialPage
                showPage(first, categoryList.get(q).name)
                return
            }
        }
        showPage("Home", qsTr("Home"))
    }

    function showPage(page, name) {
        currentCategory = page
        appDrawLabelText.text = name
        appDrawList.clear()
        if (page === "Run") {
            // A full screen window covers the on-screen keyboard (a layer shell surface), a
            // maximized one leaves room for it; the original launcher did the same. Qt asks
            // for "maximized" without leaving full screen first, so go through "normal".
            window.showNormal()
            Qt.callLater(function () {
                window.showMaximized()
                runPage.focusInput()
            })
            return
        }
        if (window.visibility !== Window.FullScreen) {
            window.showFullScreen()
        }
        var programs = categoriedAppList[page] || []
        for (var i = 0; i < programs.length; i++) {
            appDrawList.append(appData[programs[i]])
        }
        grid.positionViewAtBeginning()
    }

    // Start argv detached from the launcher and close it.
    function startDetached(argv, workingDirectory) {
        process.setProgram(argv[0])
        process.setArguments(argv.slice(1))
        if (workingDirectory) {
            process.setWorkingDirectory(workingDirectory)
        } else {
            process.setWorkingDirectoryHome()
        }
        // Detach from stdin, stdout and stderr, so that console programs do not
        // clutter the console of the launcher.
        process.setStandardFilesToNull()
        if (process.startDetached()) {
            Qt.quit()
            return true
        }
        return false
    }

    function terminalCommand() {
        if (config.terminal !== "") {
            return Parser.doEscapingSecondLevelAndSplitArguments(config.terminal)
        }
        var found = fileinfo.firstExecutable(["x-terminal-emulator", "foot", "lxterminal", "xterm"])
        return found === "" ? [] : [found]
    }

    function launch(fileId) {
        var app = appData[fileId]
        var argv = Parser.parseCommandLine(app)
        if (argv.length === 0) {
            showError(qsTr("Desktop file '%1'\ncontains no valid Exec line!").arg(app.appUrl))
            return
        }
        if (!fileinfo.exexcutableFileExists(argv[0])) {
            showError(qsTr("Invalid desktop file: '%1'").arg(app.appUrl))
            return
        }
        if (app.appInTerminal) {
            var terminal = terminalCommand()
            if (terminal.length === 0) {
                showError(qsTr("No terminal emulator found.\nSet 'terminal' in %1").arg(config.path))
                return
            }
            argv = terminal.concat(["-e"], argv)
        }
        if (!startDetached(argv, app.appPath)) {
            showError(qsTr("Error starting command of desktop file: '%1'").arg(app.appUrl))
        }
    }

    function runCommandLine(text) {
        var argv = Parser.doEscapingSecondLevelAndSplitArguments(text)
        if (argv.length === 0) {
            showError(qsTr("Text is empty (or only consists of whitespace)."))
            return
        }
        if (argv[0] === "") {
            showError(qsTr("Invalid command line!"))
            return
        }
        argv[0] = fileinfo.expandHome(argv[0])
        if (!startDetached(argv, "")) {
            showError(qsTr("Error starting command!"))
        }
    }

    function shutdown() {
        var argv = []
        if (config.shutdownCommand !== "") {
            argv = Parser.doEscapingSecondLevelAndSplitArguments(config.shutdownCommand)
            if (argv.length > 0) {
                argv[0] = fileinfo.expandHome(argv[0])
            }
        } else {
            var found = fileinfo.firstExecutable(["pishutdown", "lxde-pi-shutdown-helper", "wlogout", "nwg-bar"])
            if (found !== "") {
                argv = [found]
            }
        }
        if (argv.length === 0 || !fileinfo.exexcutableFileExists(argv[0])) {
            showError(qsTr("No shutdown command found.\nSet 'shutdown_command' in %1").arg(config.path))
            return
        }
        if (!startDetached(argv, "")) {
            showError(qsTr("Error starting command!"))
        }
    }

    // For running commands
    Process {
        id: process
    }
    // For finding commands and reading files
    FileInfo {
        id: fileinfo
    }
    // For accessing the environment
    ProcessEnvironment {
        id: environment
    }
    // launcher.conf
    LauncherConfig {
        id: config
    }
}
