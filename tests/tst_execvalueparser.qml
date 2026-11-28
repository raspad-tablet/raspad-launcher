import QtQuick
import QtTest
import "../launcher/qml/execvalueparser.js" as Parser

// Exec values of desktop files: known input, expected argv.
TestCase {
    name: "ExecValueParser"

    function app(exec) {
        return {
            "appExec": exec,
            "appIcon": "gqrx",
            "displayName": "Gqrx SDR",
            "appUrl": "/usr/share/applications/gqrx.desktop"
        }
    }

    function test_parseCommandLine_data() {
        return [
            { tag: "plain", exec: "gqrx", argv: ["gqrx"] },
            { tag: "arguments", exec: "gqrx --conf  default.conf", argv: ["gqrx", "--conf", "default.conf"] },
            { tag: "file codes removed", exec: "chromium %U", argv: ["chromium"] },
            { tag: "%f %F %u removed", exec: "viewer %f %F %u --x", argv: ["viewer", "--x"] },
            { tag: "%% is a percent", exec: "printf 100%%", argv: ["printf", "100%"] },
            { tag: "%c is the name", exec: "app --title %c", argv: ["app", "--title", "Gqrx SDR"] },
            { tag: "%i is the icon", exec: "app %i", argv: ["app", "--icon", "gqrx"] },
            { tag: "%k is the directory", exec: "app %k", argv: ["app", "/usr/share/applications"] },
            { tag: "double quotes", exec: 'lxterminal --title="sdrlab · Cascata…" -e /home/u/campo.sh cascata',
              argv: ["lxterminal", "--title=sdrlab · Cascata…", "-e", "/home/u/campo.sh", "cascata"] },
            { tag: "quoted space", exec: '"/opt/my app/run" a', argv: ["/opt/my app/run", "a"] },
            { tag: "escaped quote in quotes", exec: 'sh -c "echo \\\\"hi\\\\""', argv: ["sh", "-c", 'echo "hi"'] },
            { tag: "\\s is a space", exec: "a\\sb", argv: ["a", "b"] },
            { tag: "single quotes", exec: "sh -c 'a b'", argv: ["sh", "-c", "a b"] },
            { tag: "empty", exec: "", argv: [] },
            { tag: "only blanks", exec: "   ", argv: [] },
            { tag: "unterminated quote is invalid", exec: 'sh -c "oops', argv: [""] }
        ]
    }

    function test_parseCommandLine(data) {
        compare(Parser.parseCommandLine(app(data.exec)), data.argv)
    }

    function test_firstLevelEscapes() {
        compare(Parser.doEscapingFirstLevel("a\\tb\\nc\\\\d"), "a\tb\nc\\d")
        // An unknown escape keeps its backslash.
        compare(Parser.doEscapingFirstLevel("a\\qb"), "a\\qb")
    }
}
