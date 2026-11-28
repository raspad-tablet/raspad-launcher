// Reading of *.desktop files (Desktop Entry Specification), as pure functions.

.pragma library

// Key/value pairs of the [Desktop Entry] group. Other groups (desktop actions),
// comments and blank lines are skipped.
function parse(text) {
    var map = {};
    var group = "";
    var lines = text.split("\n");
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i].replace(/\r$/, "");
        if (line === "" || line.charAt(0) === "#") {
            continue;
        }
        if (line.charAt(0) === "[") {
            group = line.trim();
            continue;
        }
        if (group !== "[Desktop Entry]") {
            continue;
        }
        var equalPos = line.indexOf("=");
        if (equalPos === -1) {
            continue;
        }
        var key = line.slice(0, equalPos).trim();
        if (map[key] === undefined) {
            map[key] = line.slice(equalPos + 1).trim();
        }
    }
    return map;
}

function splitList(value) {
    var result = [];
    if (!value) {
        return result;
    }
    var parts = value.split(";");
    for (var i = 0; i < parts.length; i++) {
        if (parts[i] !== "") {
            result.push(parts[i]);
        }
    }
    return result;
}

function intersects(a, b) {
    for (var i = 0; i < a.length; i++) {
        if (b.indexOf(a[i]) !== -1) {
            return true;
        }
    }
    return false;
}

// Name[ll_CC], Name[ll], Name, then the same for GenericName.
function localizedName(map, locale) {
    var lang = locale.split("_")[0];
    var keys = ["Name", "GenericName"];
    for (var i = 0; i < keys.length; i++) {
        var candidates = [keys[i] + "[" + locale + "]", keys[i] + "[" + lang + "]", keys[i]];
        for (var j = 0; j < candidates.length; j++) {
            if (map[candidates[j]]) {
                return map[candidates[j]];
            }
        }
    }
    return "";
}

// Builds the launcher's record for one desktop file, or null when the file is not an
// application. options:
//   desktops          names in $XDG_CURRENT_DESKTOP
//   locale            e.g. "it_IT"
//   executableExists  function(name) -> bool, used for TryExec
//   blacklist         desktop file ids never shown
function buildApp(fileId, path, map, options) {
    if (map["Type"] !== "Application") {
        return null;
    }
    var desktops = options.desktops || [];
    var categories = splitList(map["Categories"]);
    if (categories.length === 0) {
        // "uncategorized"
        categories = ["None"];
    }

    var isShow = true;
    if (map["NoDisplay"] === "true" || map["Hidden"] === "true") {
        isShow = false;
    }
    if (map["OnlyShowIn"] !== undefined && !intersects(splitList(map["OnlyShowIn"]), desktops)) {
        isShow = false;
    }
    if (intersects(splitList(map["NotShowIn"]), desktops)) {
        isShow = false;
    }
    if (map["TryExec"] && options.executableExists && !options.executableExists(map["TryExec"])) {
        isShow = false;
    }
    var displayName = localizedName(map, options.locale || "");
    if (!displayName) {
        isShow = false;
    }
    if (options.blacklist && options.blacklist.indexOf(fileId) !== -1) {
        isShow = false;
    }

    return {
        "appName": fileId,
        "displayName": displayName,
        "appCategories": categories,
        "appIcon": map["Icon"] ? map["Icon"] : "",
        "appUrl": path,
        "appExec": map["Exec"] ? map["Exec"] : "",
        "appPath": map["Path"] ? map["Path"] : "",
        "appInTerminal": map["Terminal"] === "true",
        "appIsShow": isShow
    };
}

// Launcher page for an application. `priority` lists the pages that win whenever one of
// their categories is present (e.g. Radio: a receiver is also "AudioVideo"). Otherwise the
// first category of the application that a page claims decides. "" when nothing matches.
function categorize(appCategories, rules, priority) {
    var i;
    for (i = 0; priority && i < priority.length; i++) {
        if (rules[priority[i]] && intersects(appCategories, rules[priority[i]])) {
            return priority[i];
        }
    }
    for (i = 0; i < appCategories.length; i++) {
        for (var page in rules) {
            if (rules[page].indexOf(appCategories[i]) !== -1) {
                return page;
            }
        }
    }
    return "";
}

function byDisplayName(appData) {
    return function (a, b) {
        return appData[a].displayName.toLowerCase().localeCompare(appData[b].displayName.toLowerCase());
    };
}
