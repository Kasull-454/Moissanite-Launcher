import QtQuick
import org.kde.kirigami as Kirigami
import "lib"

// Column 1: favorites and folders at the top; Settings and the session
// controls at the bottom.
Rectangle {
    id: rail

    // Where the dragged app would land, -1 while nothing is over the rail
    property int dropIndex: -1

    readonly property int step: Metrics.rowHeight + Metrics.rowSpacing
    readonly property var favorites: launcher.favorites

    // What the favorites and the folders share, and what each would like
    // Between the top and the bottom there is always room for the divider
    readonly property int bottomGap: 1 + 2 * Metrics.rowSpacing
    readonly property int free: height - systemStack.height - sessionStack.height - Metrics.stackPadding - bottomGap
    // While an app is dragged in, one more row makes room where it can land
    readonly property bool receiving: menu.dragging && menu.dragInfo.source !== "favorites"
    readonly property int favoritesWanted: Math.max(0, (favoriteList.count + (receiving ? 1 : 0)) * step - Metrics.rowSpacing)
    readonly property int foldersWanted: Math.max(0, folderList.count * step - Metrics.rowSpacing)
    readonly property int dividerSpace: favoritesWanted > 0 && folderList.count > 0 ? 1 + 2 * Metrics.rowSpacing : 0
    // Both whole when they fit; otherwise the folders get half, or what the favorites leave
    readonly property int foldersHeight: Math.max(0, Math.min(foldersWanted,
        Math.max(free - favoritesWanted - dividerSpace, Math.floor((free - dividerSpace) / 2))))

    color: Qt.alpha(menu.railColor, menu.surfaceOpacity)
    radius: Metrics.railRadius

    // The buttons in keyboard order
    function buttons() {
        const list = [];
        for (const view of [favoriteList, folderList]) {
            for (let i = 0; i < view.count; ++i) {
                list.push(view.itemAtIndex(i));
            }
        }
        for (const stack of [systemStack, sessionStack]) {
            for (let i = 0; i < stack.count; ++i) {
                list.push(stack.buttonAt(i));
            }
        }
        return list.filter(button => button && button.enabled);
    }

    // `position` is in this item's coordinates
    function dragOver(position, fromIndex) {
        if (!contains(position) || position.y > favoriteList.y + favoriteList.height + Metrics.rowSpacing) {
            dropIndex = -1;
            return;
        }
        const p = mapToItem(favoriteList, position.x, position.y);
        const along = p.y + favoriteList.contentY;
        // A new app can go in any gap; moving one swaps it with the others
        const last = fromIndex >= 0 ? favoriteList.count - 1 : favoriteList.count;
        const at = fromIndex >= 0 ? Math.floor(along / step) : Math.round(along / step);
        dropIndex = Math.max(0, Math.min(at, last));
    }

    ListView {
        id: favoriteList

        anchors.top: parent.top
        anchors.topMargin: Metrics.stackPadding
        anchors.horizontalCenter: parent.horizontalCenter
        width: Metrics.rowHeight
        // What the folders leave; the space left over is below the folders
        height: Math.max(0, Math.min(rail.favoritesWanted, rail.free - rail.foldersHeight - rail.dividerSpace))
        spacing: Metrics.rowSpacing
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        // Dragging with the mouse moves a favorite, it doesn't scroll
        acceptedButtons: Qt.NoButton
        interactive: contentHeight > height
        // All of them have to exist, for the keyboard
        cacheBuffer: 10000
        model: rail.favorites
        activeFocusOnTab: false
        Accessible.role: Accessible.List
        Accessible.name: i18n("Favorites")

        delegate: IconButton {
            id: favorite

            required property int index
            required property var model

            readonly property var info: ({
                appId: launcher.appId(model.favoriteId),
                favoriteId: model.favoriteId,
                source: "favorites",
                row: index,
                icon: model.decoration
            })

            width: Metrics.rowHeight
            height: Metrics.rowHeight
            text: model.display || ""
            source: model.decoration
            symbolic: false
            iconSize: Metrics.favoriteIcon
            opacity: menu.dragging && menu.dragInfo.source === "favorites" && menu.dragInfo.row === index ? 0.4 : 1
            onActiveFocusChanged: {
                if (activeFocus) {
                    favoriteList.positionViewAtIndex(index, ListView.Contain);
                }
            }
            onClicked: {
                menu.closeRequested();
                launcher.favorites.trigger(index, "", null);
            }
            onContextRequested: position => menu.openItemMenu(favorite, position, info)

            DragSource {
                info: favorite.info
            }
        }
    }

    Rectangle {
        id: folderDivider

        visible: rail.dividerSpace > 0
        anchors.top: favoriteList.bottom
        anchors.topMargin: visible ? Metrics.rowSpacing : 0
        anchors.horizontalCenter: parent.horizontalCenter
        width: Metrics.px(28)
        height: visible ? 1 : 0
        color: menu.separatorColor
    }

    ListView {
        id: folderList

        anchors.top: folderDivider.bottom
        anchors.topMargin: folderDivider.visible ? Metrics.rowSpacing : 0
        anchors.horizontalCenter: parent.horizontalCenter
        width: Metrics.rowHeight
        height: rail.foldersHeight
        spacing: Metrics.rowSpacing
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        acceptedButtons: Qt.NoButton
        interactive: contentHeight > height
        cacheBuffer: 10000
        activeFocusOnTab: false
        model: launcher.folders
        Accessible.role: Accessible.List
        Accessible.name: i18nc("Title of the list of folders", "Folders")

        delegate: IconButton {
            required property int index
            required property var modelData

            width: Metrics.rowHeight
            height: Metrics.rowHeight
            text: modelData.name
            source: modelData.icon || "folder-symbolic"
            symbolic: String(source).endsWith("-symbolic")
            iconColor: Kirigami.Theme.highlightColor
            onActiveFocusChanged: {
                if (activeFocus) {
                    folderList.positionViewAtIndex(index, ListView.Contain);
                }
            }
            onClicked: {
                menu.closeRequested();
                Qt.openUrlExternally(modelData.url);
            }
        }
    }

    Rectangle {
        // Halfway between what is at the top and Settings, however much room there is
        readonly property real topEnd: folderList.count > 0 ? folderList.y + folderList.height
            : favoriteList.y + favoriteList.height

        visible: favoriteList.count > 0 || folderList.count > 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round((topEnd + systemStack.y) / 2)
        width: Metrics.px(28)
        height: 1
        color: menu.separatorColor
    }

    Rectangle {
        // Where the dragged app will be
        readonly property bool inserting: menu.dragging && menu.dragInfo.source !== "favorites"
        readonly property real along: rail.dropIndex * rail.step - favoriteList.contentY
            - (inserting ? Metrics.rowSpacing / 2 + 1 : 0)

        visible: rail.dropIndex >= 0
        x: favoriteList.x
        y: favoriteList.y + along
        width: Metrics.rowHeight
        height: inserting ? 2 : Metrics.rowHeight
        radius: inserting ? 1 : Metrics.controlRadius
        color: inserting ? Kirigami.Theme.highlightColor : "transparent"
        border.width: inserting ? 0 : 2
        border.color: Kirigami.Theme.highlightColor
    }

    ButtonStack {
        id: systemStack

        anchors.bottom: sessionStack.visible ? sessionStack.top : parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: Metrics.rowHeight
        // Its divider is the one above, centered in the free room
        showDivider: false
        model: launcher.systemEntries
        delegate: IconButton {
            required property var modelData

            width: Metrics.rowHeight
            height: Metrics.rowHeight
            text: modelData.name
            source: modelData.icon
            iconColor: menu.mutedText
            onClicked: {
                menu.closeRequested();
                launcher.openApp(modelData.app, modelData.fallback);
            }
        }
    }

    ButtonStack {
        id: sessionStack

        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: Metrics.rowHeight
        // Right below Settings, with no divider in between
        showDivider: false
        model: launcher.sessionModel
        delegate: SessionButton {}
    }
}
