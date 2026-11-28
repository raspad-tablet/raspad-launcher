// XDG Base Directory lookups, as pure functions: the caller passes the environment
// ({HOME, XDG_DATA_HOME, XDG_CONFIG_HOME, XDG_DATA_DIRS}; missing or empty values get
// the defaults of the "XDG Base Directory Specification").

.pragma library

function homeDir(env) {
    return env.HOME ? env.HOME : "/";
}

function dataHomeDir(env) {
    return env.XDG_DATA_HOME ? env.XDG_DATA_HOME : joinPath(homeDir(env), ".local/share");
}

function configHomeDir(env) {
    return env.XDG_CONFIG_HOME ? env.XDG_CONFIG_HOME : joinPath(homeDir(env), ".config");
}

function dataDirs(env) {
    return env.XDG_DATA_DIRS ? env.XDG_DATA_DIRS : "/usr/local/share:/usr/share";
}

function joinPath(dir, name) {
    return dir.replace(/\/+$/, "") + "/" + name;
}

// $XDG_DATA_HOME/subdir and every $XDG_DATA_DIRS/subdir, in order of preference, without
// duplicates. Relative and empty entries are ignored, as the specification asks.
// The directories are not checked for existence.
function dataSubdirs(subdir, env) {
    var baseDirs = [dataHomeDir(env)].concat(dataDirs(env).split(":"));
    var subdirs = [];
    for (var i = 0; i < baseDirs.length; i++) {
        if (baseDirs[i].charAt(0) !== "/") {
            continue;
        }
        var dir = joinPath(baseDirs[i], subdir);
        if (subdirs.indexOf(dir) === -1) {
            subdirs.push(dir);
        }
    }
    return subdirs;
}
