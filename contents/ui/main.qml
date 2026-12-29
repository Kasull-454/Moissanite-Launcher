import QtCore
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kitemmodels as KItemModels
import org.kde.milou as Milou
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.private.kicker as Kicker
import org.kde.plasma.private.sessions as Sessions
import "../code/defaults.js" as Defaults
import "../code/logic.js" as Logic

PlasmoidItem {
    id: launcher

    // --- What the menu shows ------------------------------------------------

    readonly property var favorites: rootModel.favoritesModel
    readonly property alias results: resultsModel
    readonly property alias session: sessionManagement

    // Ids are normalized, see Logic.appId()
    property var apps: []
    property var appsById: ({})
    property var favoriteIds: []
    property var frecency: []
    property var recentFiles: []
    // The same, with what the "Recent Files" entry shows: { url, title, icon }
    property var recentFileItems: []
    property var recentAppIds: []
    // The app categories of column 2: { row, name, icon, ids }
    property var categories: []
    property var places: []

    readonly property string homePath: {
        const url = StandardPaths.writableLocation(StandardPaths.HomeLocation).toString();
        return Logic.tidyPath(url, "");
    }

    readonly property var sessionModel: {
        const wanted = Array.from(Plasmoid.configuration.sessionControls);
        return Defaults.sessionControls(i18n).filter(control => wanted.indexOf(control.id) >= 0);
    }

    // Settings, in column 1
    readonly property var systemEntries: Defaults.systemEntries(i18n)

    readonly property var standardFolders: {
        const folder = (location, name, icon) => ({
            name: name, icon: icon, url: StandardPaths.writableLocation(location).toString()
        });
        return [
            folder(StandardPaths.HomeLocation, i18nc("The home folder", "Home"), "user-home-symbolic"),
            folder(StandardPaths.DocumentsLocation, i18n("Documents"), "folder-documents-symbolic"),
            folder(StandardPaths.DownloadLocation, i18n("Downloads"), "folder-download-symbolic"),
            folder(StandardPaths.PicturesLocation, i18n("Pictures"), "folder-pictures-symbolic")
        ];
    }

    readonly property var folders: {
        const list = Defaults.parseList(Plasmoid.configuration.folders, standardFolders).filter(f => f.url);
        if (!Plasmoid.configuration.showPlaces) {
            return list;
        }
        const key = url => Logic.tidyPath(url, "");
        // Dolphin's places include the standard folders: only the user's own are added
        const known = list.map(f => key(f.url)).concat([
            StandardPaths.HomeLocation, StandardPaths.DesktopLocation, StandardPaths.DocumentsLocation,
            StandardPaths.DownloadLocation, StandardPaths.PicturesLocation, StandardPaths.MusicLocation,
            StandardPaths.MoviesLocation
        ].map(location => key(StandardPaths.writableLocation(location))));
        return list.concat(places.filter(place => known.indexOf(key(place.url)) < 0));
    }

    function appId(id) {
        return Logic.appId(id);
    }

    function readModel(model, names, callback) {
        const roles = names.map(name => model.KItemModels.KRoleNames.role(name));
        for (let row = 0; row < model.rowCount(); ++row) {
            const index = model.index(row, 0);
            const values = {};
            names.forEach((name, i) => values[name] = model.data(index, roles[i]));
            callback(values, row);
        }
    }

    function readApps() {
        const model = rootModel.count > 0 ? rootModel.modelForRow(0) : null;
        appsModel = model;
        const list = [];
        const byId = {};
        if (model) {
            readModel(model, ["display", "description", "decoration", "favoriteId", "isSeparator", "url"], (values, row) => {
                const id = Logic.appId(values.favoriteId);
                if (values.isSeparator || !id || byId[id]) {
                    return;
                }
                byId[id] = {
                    uid: "app:" + id, source: "apps", row: row, appId: id,
                    favoriteId: String(values.favoriteId), url: String(values.url || ""),
                    title: String(values.display || ""), subtitle: String(values.description || ""),
                    icon: values.decoration, badge: ""
                };
                list.push(byId[id]);
            });
        }
        appsById = byId;
        apps = list;
        readCategories();
    }

    // The rows after "All applications" that have apps in them
    function readCategories() {
        const list = [];
        for (let row = 1; row < rootModel.count; ++row) {
            const model = rootModel.modelForRow(row);
            if (!model) {
                continue;
            }
            const ids = [];
            readModel(model, ["favoriteId", "isSeparator"], values => {
                const id = Logic.appId(values.favoriteId);
                if (!values.isSeparator && id && ids.indexOf(id) < 0) {
                    ids.push(id);
                }
            });
            if (ids.length) {
                const index = rootModel.index(row, 0);
                list.push({
                    row: row, ids: ids,
                    name: String(rootModel.data(index, Qt.DisplayRole) || ""),
                    icon: rootModel.data(index, Qt.DecorationRole)
                });
            }
        }
        categories = list;
    }

    function readFavorites() {
        const ids = [];
        readModel(favorites, ["favoriteId"], values => ids.push(Logic.appId(values.favoriteId)));
        favoriteIds = ids;
    }

    function readUsage() {
        const ids = [];
        readModel(usageModel, ["favoriteId"], values => {
            const id = Logic.appId(values.favoriteId);
            if (id) {
                ids.push(id);
            }
        });
        frecency = ids;
    }

    function readRecentFiles() {
        const items = [];
        readModel(recentFilesModel, ["url", "display", "decoration"], values => {
            const url = String(values.url || "");
            if (url) {
                items.push({ url: url, title: String(values.display || ""), icon: values.decoration });
            }
        });
        recentFileItems = items;
        recentFiles = items.map(item => item.url);
    }

    function readRecentApps() {
        const ids = [];
        readModel(recentAppsModel, ["favoriteId"], values => {
            const id = Logic.appId(values.favoriteId);
            if (id && ids.indexOf(id) < 0) {
                ids.push(id);
            }
        });
        recentAppIds = ids;
    }

    function readPlaces() {
        const home = StandardPaths.writableLocation(StandardPaths.HomeLocation).toString();
        const all = [];
        readModel(computerModel, ["display", "url", "group", "decoration"], values => {
            all.push({ name: String(values.display || ""), url: String(values.url || ""), group: String(values.group || "") });
        });
        // Group names are translated: the places are the group that has the home folder in it
        const first = all.find(place => Logic.tidyPath(place.url, "") === Logic.tidyPath(home, ""));
        places = first ? all.filter(place => place.group === first.group && place.url.startsWith("file://"))
            .map(place => ({ name: place.name, url: place.url, icon: "folder-symbolic" })) : [];
    }

    // Called when the menu is about to open
    function refresh() {
    }

    // --- What the menu does ---------------------------------------------------

    function run(command, delay) {
        commands.run(command, delay);
    }

    function runSession(id) {
        switch (id) {
        case "lock": sessionManagement.lock(); break;
        case "suspend": sessionManagement.suspend(); break;
        case "logout": sessionManagement.requestLogout(); break;
        case "reboot": sessionManagement.requestReboot(); break;
        case "shutdown": sessionManagement.requestShutdown(); break;
        }
    }

    // An application by its .desktop id, through Kicker so it counts as used;
    // the fallback command when it isn't installed
    function openApp(id, fallback) {
        const row = id ? appRow(id) : -1;
        if (row >= 0) {
            appsModel.trigger(row, "", null);
        } else if (fallback) {
            run(fallback);
        }
    }

    function hideFromMostUsed(id, hide) {
        const list = Array.from(Plasmoid.configuration.hiddenFromMostUsed).filter(other => other && other !== id);
        Plasmoid.configuration.hiddenFromMostUsed = hide ? list.concat([id]) : list;
    }

    // Rows may have moved since the item was made: finds its current one
    function appRow(id) {
        const app = appsById[id];
        return app && appsModel ? app.row : -1;
    }

    function resultRow(info) {
        const role = resultsModel.KItemModels.KRoleNames.role("matchId");
        const same = row => String(resultsModel.data(resultsModel.index(row, 0), role)) === info.matchId
            && String(resultsModel.data(resultsModel.index(row, 0), Qt.DisplayRole)) === info.title;
        if (info.row < resultsModel.rowCount() && same(info.row)) {
            return info.row;
        }
        for (let row = 0; row < resultsModel.rowCount(); ++row) {
            if (same(row)) {
                return row;
            }
        }
        return -1;
    }

    // Both return whether the menu should close
    function openItem(info) {
        if (info.source === "command") {
            return runTyped(info.mode, info.command);
        }
        if (info.source === "file") {
            Qt.openUrlExternally(info.url);
            return true;
        }
        if (info.source === "results") {
            const row = resultRow(info);
            return row >= 0 && resultsModel.run(resultsModel.index(row, 0));
        }
        const row = appRow(info.appId);
        if (row < 0) {
            return false;
        }
        appsModel.trigger(row, "", null);
        return true;
    }

    // A command typed after t: or : in the search field
    function runTyped(mode, command) {
        if (!command) {
            return false;
        }
        const shell = Plasmoid.configuration.commandShell;
        commands.run(mode === "terminal"
            ? Logic.inTerminal(Plasmoid.configuration.commandTerminal, shell, command,
                i18nc("Shown in the terminal after a command has finished", "[Press Enter to close]"))
            : Logic.withoutTerminal(shell, command));
        return true;
    }

    function triggerAction(info, actionId, argument) {
        if (actionId.startsWith("bb_match_")) {
            const row = resultRow(info);
            return row >= 0 && resultsModel.runAction(resultsModel.index(row, 0), Number(actionId.substring(9)));
        }
        if (actionId === "bb_pin") {
            const manager = taskManager();
            if (manager) {
                const url = "applications:" + info.appId;
                argument ? manager.addLauncher(url) : manager.removeLauncher(url);
            }
            return false;
        }
        const row = appRow(info.appId);
        return row >= 0 && appsModel.trigger(row, actionId, argument) === true;
    }

    // --- Task manager --------------------------------------------------------
    // Kicker offers "Pin to Task Manager" only for the task managers it knows by
    // name. This finds any task manager in the same panel that can take
    // launchers (Fancy Tasks NG among them), the way Kicker talks to it.

    function taskManager() {
        let containmentItem = launcher.parent;
        while (containmentItem && typeof containmentItem.itemFor !== "function") {
            containmentItem = containmentItem.parent;
        }
        if (!containmentItem || !Plasmoid.containment) {
            return null;
        }
        for (const applet of Array.from(Plasmoid.containment.applets || [])) {
            const item = applet === Plasmoid ? null : containmentItem.itemFor(applet);
            if (item && typeof item.addLauncher === "function" && typeof item.removeLauncher === "function") {
                return item;
            }
        }
        return null;
    }

    function isPinned(manager, url) {
        if (typeof manager.hasLauncher === "function") {
            return manager.hasLauncher(url) === true;
        }
        const model = manager.tasksModel;
        return !!model && typeof model.launcherPosition === "function" && model.launcherPosition(url) >= 0;
    }

    function pinAction(appId) {
        const manager = taskManager();
        if (!manager) {
            return null;
        }
        const pinned = isPinned(manager, "applications:" + appId);
        return {
            text: pinned ? i18n("Unpin from Task Manager") : i18n("Pin to Task Manager"),
            icon: pinned ? "window-unpin" : "pin",
            actionId: "bb_pin", actionArgument: !pinned
        };
    }

    function actionsFor(info) {
        let list = [];
        if (info.source === "results") {
            const row = resultRow(info);
            const role = resultsModel.KItemModels.KRoleNames.role("actions");
            const actions = row >= 0 ? resultsModel.data(resultsModel.index(row, 0), role) : null;
            list = Array.from(actions || []).map((action, i) => ({
                text: action.text, icon: action.iconSource || action.iconName, actionId: "bb_match_" + i
            }));
        }
        const row = appRow(info.appId);
        if (row >= 0) {
            const role = appsModel.KItemModels.KRoleNames.role("actionList");
            let actions = Array.from(appsModel.data(appsModel.index(row, 0), role) || []);
            // Ours replaces Kicker's, which can't unpin and misses other task managers
            const kickerPin = actions.findIndex(action => action.actionId === "addToTaskManager");
            const pin = pinAction(info.appId);
            if (kickerPin >= 0) {
                actions.splice(kickerPin, 1);
            }
            if (pin) {
                const after = actions.findIndex(action => action.actionId === "addToPanel");
                const at = kickerPin >= 0 ? kickerPin : (after >= 0 ? after + 1 : actions.length);
                actions.splice(at, 0, pin);
            }
            list = list.concat(actions);
        }
        return list;
    }

    // --- Models ---------------------------------------------------------------

    property var appsModel: null

    preferredRepresentation: fullRepresentation
    compactRepresentation: null
    fullRepresentation: CompactRepresentation {}

    Plasmoid.icon: Plasmoid.configuration.icon
    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Edit Applications…")
            icon.name: "kmenuedit"
            visible: Plasmoid.immutability !== PlasmaCore.Types.SystemImmutable
            onTriggered: processRunner.runMenuEditor()
        }
    ]

    Component.onCompleted: {
        // Favorites are the same in all launchers; the id is only for their order.
        // It keeps the launcher's old name (BlackBird), so the order survives the rename.
        favorites.initForClient("org.moissanite.blackbird.launcher.favorites.instance-" + Plasmoid.id);
        rootModel.refresh();
        readApps();
        readFavorites();
        readUsage();
        readRecentFiles();
        readRecentApps();
        readPlaces();
    }

    Kicker.RootModel {
        id: rootModel

        autoPopulate: false
        appletInterface: launcher
        appNameFormat: 0
        flat: true
        sorted: true
        showSeparators: false
        showTopLevelItems: true
        // "All applications" is the first and only row that's used
        showAllApps: true
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false

        onRefreshed: appsTimer.start()
    }

    Timer {
        id: appsTimer

        interval: 50
        onTriggered: launcher.readApps()
    }

    ModelWatcher {
        model: launcher.appsModel
        onChanged: appsTimer.start()
    }

    ModelWatcher {
        model: launcher.favorites
        onChanged: launcher.readFavorites()
    }

    Kicker.RecentUsageModel {
        id: usageModel

        shownItems: Kicker.RecentUsageModel.OnlyApps
        ordering: Kicker.RecentUsageModel.Popular
    }

    ModelWatcher {
        model: usageModel
        onChanged: launcher.readUsage()
    }

    Kicker.RecentUsageModel {
        id: recentAppsModel

        shownItems: Kicker.RecentUsageModel.OnlyApps
        ordering: Kicker.RecentUsageModel.Recent
    }

    ModelWatcher {
        model: recentAppsModel
        onChanged: launcher.readRecentApps()
    }

    Kicker.RecentUsageModel {
        id: recentFilesModel

        shownItems: Kicker.RecentUsageModel.OnlyDocs
        ordering: Kicker.RecentUsageModel.Recent
    }

    ModelWatcher {
        model: recentFilesModel
        onChanged: launcher.readRecentFiles()
    }

    Kicker.ComputerModel {
        id: computerModel

        appletInterface: launcher
        systemApplications: []
    }

    ModelWatcher {
        model: computerModel
        onChanged: launcher.readPlaces()
    }

    Milou.ResultsModel {
        id: resultsModel

        limit: 24
    }

    Sessions.SessionManagement {
        id: sessionManagement
    }

    Kicker.ProcessRunner {
        id: processRunner
    }

    Commands {
        id: commands
    }
}
