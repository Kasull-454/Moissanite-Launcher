.pragma library

function parseList(json, fallback) {
    if (!json) {
        return fallback;
    }
    try {
        const list = JSON.parse(json);
        return Array.isArray(list) ? list.filter(entry => entry && typeof entry === "object") : fallback;
    } catch (e) {
        return fallback;
    }
}

// Settings, at the bottom of column 1, above the session controls
function systemEntries(i18n) {
    return [
        { id: "settings", name: i18n("Settings"), icon: "preferences-system-symbolic",
            app: "systemsettings.desktop", fallback: "systemsettings" }
    ];
}

// The entries of column 2 that aren't app categories
function specialEntries(i18n) {
    return {
        favorites: { name: i18n("Favorite Apps"), icon: "starred-symbolic" },
        recentApps: { name: i18n("Recent Apps"), icon: "document-open-recent-symbolic" },
        recentFiles: { name: i18n("Recent Files"), icon: "folder-recent-symbolic" },
        categories: { name: i18n("App Categories"), icon: "applications-all-symbolic" }
    };
}

function sessionControls(i18n) {
    return [
        { id: "lock", name: i18n("Lock"), icon: "system-lock-screen-symbolic", can: "canLock" },
        { id: "suspend", name: i18n("Sleep"), icon: "system-suspend-symbolic", can: "canSuspend" },
        { id: "logout", name: i18n("Log Out"), icon: "system-log-out-symbolic", can: "canLogout" },
        { id: "reboot", name: i18n("Restart"), icon: "system-reboot-symbolic", can: "canReboot" },
        { id: "shutdown", name: i18n("Shut Down"), icon: "system-shutdown-symbolic", can: "canShutdown" }
    ];
}
