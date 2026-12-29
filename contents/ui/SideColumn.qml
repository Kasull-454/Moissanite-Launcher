import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import "lib"

// Column 2: All Apps, the app categories and the entries around them
// (favorites, recent apps, recent files). Choosing one changes column 3.
Item {
    id: side

    property bool compact: false
    // An entry opens when the pointer rests on it, unless the setting asks for a click
    readonly property bool onHover: Plasmoid.configuration.categoryOnClick !== true
    property string hoveredKey: ""

    // A short wait, so that crossing the column on the way to the list doesn't change it
    Timer {
        id: hoverTimer

        interval: 120
        onTriggered: {
            if (side.hoveredKey && !menu.dragging) {
                menu.category = side.hoveredKey;
            }
        }
    }

    // The rows' own heights; the spacer gets what is left of the column
    readonly property int rowHeight: Metrics.folderRowHeight + 2 * Metrics.folderRowInset
    readonly property int fixedHeight: {
        let height = 0;
        for (const entry of menu.categoryEntries) {
            height += entry.spacer ? 0 : entry.divider ? Metrics.dividerHeight : rowHeight;
        }
        return height;
    }
    readonly property int spacerHeight: Math.max(Metrics.dividerHeight, entryList.height - fixedHeight)

    function buttons() {
        const list = [collapseButton];
        for (let i = 0; i < entryList.count; ++i) {
            list.push(entryList.itemAtIndex(i));
        }
        return list.filter(button => button && button.enabled && button.isEntry !== false);
    }

    Text {
        visible: !side.compact
        anchors.left: parent.left
        anchors.leftMargin: Metrics.px(8)
        anchors.right: collapseButton.left
        anchors.verticalCenter: collapseButton.verticalCenter
        text: i18nc("Title of the list of app categories", "Categories")
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: menu.mutedText
        font.family: Kirigami.Theme.defaultFont.family
        font.pixelSize: Metrics.titleFont
        font.weight: Font.DemiBold
        font.capitalization: Font.AllUppercase
        font.letterSpacing: 1
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }

    IconButton {
        id: collapseButton

        // It looks 32 px big, but 40 px of it can be clicked
        anchors.right: parent.right
        anchors.rightMargin: side.compact ? (side.width - width) / 2 : 0
        anchors.top: parent.top
        anchors.topMargin: -Metrics.px(3)
        visualInset: Metrics.px(4)
        iconSize: Metrics.px(16)
        text: side.compact ? i18n("Expand Column") : i18n("Collapse Column")
        source: side.compact ? "go-next-symbolic" : "go-previous-symbolic"
        onClicked: Plasmoid.configuration.columnMode = side.compact ? 0 : 1
    }

    ListView {
        id: entryList

        anchors {
            left: parent.left
            right: parent.right
            top: collapseButton.bottom
            bottom: parent.bottom
        }
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        acceptedButtons: Qt.NoButton
        interactive: contentHeight > height
        cacheBuffer: 10000
        activeFocusOnTab: false
        model: menu.categoryEntries
        Accessible.role: Accessible.List
        Accessible.name: i18nc("Title of the list of app categories", "Categories")

        delegate: SideRow {
            id: entry

            required property int index
            required property var modelData

            readonly property bool isEntry: !modelData.divider

            width: ListView.view.width
            height: modelData.spacer ? side.spacerHeight
                : modelData.divider ? Metrics.dividerHeight : side.rowHeight
            verticalInset: Metrics.folderRowInset
            enabled: isEntry
            compact: side.compact
            text: modelData.name || ""
            source: modelData.icon || ""
            on: isEntry && menu.category === modelData.key
            Accessible.role: Accessible.RadioButton
            Accessible.checkable: true
            Accessible.checked: on
            onActiveFocusChanged: {
                if (activeFocus) {
                    entryList.positionViewAtIndex(index, ListView.Contain);
                    // With the arrows too, as with the pointer
                    if (side.onHover && isEntry) {
                        menu.category = modelData.key;
                    }
                }
            }
            onClicked: menu.category = modelData.key
            onHoveredChanged: {
                if (hovered && isEntry && side.onHover) {
                    side.hoveredKey = modelData.key;
                    hoverTimer.restart();
                } else if (!hovered && side.hoveredKey === modelData.key) {
                    side.hoveredKey = "";
                    hoverTimer.stop();
                }
            }

            // Between the entries and the app categories
            Rectangle {
                visible: entry.modelData.divider === true
                anchors.centerIn: parent
                width: parent.width - 2 * Metrics.px(8)
                height: 1
                color: menu.separatorColor
            }
        }
    }
}
